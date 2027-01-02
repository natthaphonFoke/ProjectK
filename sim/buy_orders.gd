class_name BuyOrders
extends RefCounted
## ใบสั่งซื้อของเมือง (T167): ผู้เล่นสั่งก่อนว่าจะเอาอะไรเท่าไร ชาวบ้านจึงออกไปเก็บ ส่งแล้วของเข้าคลังใช้ได้ทันที และชาวบ้านได้เช็คเมือง (ChequeManager)
## สั่งซ้อนกันได้ แต่ของในคลังรวมกับที่ยังส่งไม่ครบต้องไม่เกินที่เก็บ ราคาคิดตอนส่งของทีละหน่วย (ResourceRegistry)

signal changed
signal issued(order: BuyOrder)
signal completed(order: BuyOrder)
signal delivered(who: Villager, order: BuyOrder, units: int, copper: int)

## ใบที่จบแล้วเก็บไว้กี่ใบ
const KEPT := 20

var orders: Array[BuyOrder] = []
var cheques: ChequeManager
var _stock: Stockpile
var _days: DayManager
var _next_id := 1


func _init(stock: Stockpile, days: DayManager, cheque_manager: ChequeManager) -> void:
	_stock = stock
	_days = days
	cheques = cheque_manager
	_stock.changed.connect(changed.emit)


func active(id := &"") -> Array[BuyOrder]:
	return orders.filter(func(order: BuyOrder) -> bool: return order.status == BuyOrder.Status.ACTIVE and (id == &"" or order.resource_id == id))


## ใบที่เปิดอยู่ยังขาดของชนิดนี้อีกเท่าไร
func needs(kind: Goods.Kind) -> int:
	return active(ResourceRegistry.id_of(kind)).reduce(func(sum: int, order: BuyOrder) -> int: return sum + order.remaining(), 0)


## คนออกไปเก็บเพิ่มได้อีกเท่าไรตอนนี้ หยุดงานอยู่คือศูนย์
func wanted(kind: Goods.Kind) -> int:
	return 0 if cheques.is_on_strike else mini(needs(kind), _stock.free_space(kind))


# ===== สั่งซื้อ

func stock_of(id: StringName) -> int:
	return _stock.amount(ResourceRegistry.kind_of(id))


func cap_of(id: StringName) -> int:
	return _stock.capacity_of(ResourceRegistry.kind_of(id))


## สั่งเพิ่มได้อีกไม่เกินเท่านี้
func room_to_order(id: StringName) -> int:
	return maxi(cap_of(id) - stock_of(id) - needs(ResourceRegistry.kind_of(id)), 0)


## ระดับราคาของหน่วยถัดไปที่จะซื้อ
func tier_of(id: StringName) -> int:
	return ResourceRegistry.tier_at(mini(stock_of(id) + 1, cap_of(id)), cap_of(id))


func unit_price(id: StringName) -> int:
	return ResourceRegistry.price_at(id, tier_of(id))


## ราคาโดยประมาณของใบใหม่ นับของที่ใบเก่ายังส่งไม่ครบว่าเข้าคลังก่อน
func estimate(id: StringName, amount: int) -> int:
	return ResourceRegistry.calculate_marginal_cost(id, stock_of(id) + needs(ResourceRegistry.kind_of(id)), amount, cap_of(id))


## ราคาโดยประมาณของที่ใบที่เปิดอยู่ยังส่งไม่ครบทั้งหมด
func estimate_open() -> int:
	return ResourceRegistry.ids().reduce(func(sum: int, id: StringName) -> int:
		return sum + ResourceRegistry.calculate_marginal_cost(id, stock_of(id), needs(ResourceRegistry.kind_of(id)), cap_of(id)), 0)


## คืน null ถ้าสั่งไม่ได้: หยุดงานอยู่ ไม่มีที่เก็บ หรือจำนวนไม่ถูกต้อง
func issue(id: StringName, amount: int) -> BuyOrder:
	if cheques.is_on_strike or amount <= 0 or amount > room_to_order(id):
		return null
	var order := BuyOrder.new()
	order.order_id = _next_id
	order.resource_id = id
	order.target_amount = amount
	order.created_day = _days.day
	order.due_day = _days.day + EconomyConfig.CHEQUE_DAYS
	_next_id += 1
	orders.append(order)
	issued.emit(order)
	changed.emit()
	return order


## เลิกส่วนที่ยังไม่ได้ส่ง ของที่ส่งแล้วและเช็คยังอยู่
func cancel(order: BuyOrder) -> void:
	if order.status == BuyOrder.Status.ACTIVE:
		order.status = BuyOrder.Status.CANCELLED
		_tidy()
		changed.emit()


# ===== ส่งของ

## ใบเก่าได้ของก่อน คืนจำนวนที่รับไว้ ไม่เกินที่สั่งและที่ว่างในคลัง
func deliver(who: Villager, kind: Goods.Kind, count: int) -> int:
	var id := ResourceRegistry.id_of(kind)
	var accepted := 0
	for order in active(id):
		var part := mini(mini(order.remaining(), count - accepted), _stock.free_space(kind))
		if part <= 0:
			continue
		var copper := ResourceRegistry.calculate_marginal_cost(id, stock_of(id), part, cap_of(id))
		accepted += part
		order.delivered_amount += part
		if order.delivered_amount >= order.target_amount:
			order.status = BuyOrder.Status.COMPLETED
		cheques.credit(order, who.id, part, copper)
		_stock.add(kind, part)
		delivered.emit(who, order, part, copper)
		if order.status == BuyOrder.Status.COMPLETED:
			completed.emit(order)
	if accepted > 0:
		_tidy()
		changed.emit()
	return accepted


func _tidy() -> void:
	var closed := orders.filter(func(order: BuyOrder) -> bool: return order.status != BuyOrder.Status.ACTIVE)
	if closed.size() > KEPT:
		orders.erase(closed[0])


func to_data() -> Dictionary:
	return {"orders": orders.map(func(order: BuyOrder) -> Dictionary: return order.to_data()), "next": _next_id}


func load_data(data: Dictionary) -> void:
	orders.assign(data.get("orders", []).map(BuyOrder.from_data))
	_next_id = data.get("next", 1)
	changed.emit()
