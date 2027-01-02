class_name ChequeManager
extends RefCounted
## เช็คเมือง (T167): ชาวบ้านส่งของแล้วได้เช็คอายุ EconomyConfig.CHEQUE_DAYS วัน ผู้เล่นจ่ายเต็มยอดที่ออกไว้เสมอ
## ชาวบ้านใช้เช็คซื้อของที่ร้านของเมืองก่อนได้ (ShopLedger) ตอนจ่ายจึงได้เงินสดเฉพาะส่วนที่ยังไม่ใช้ ส่วนที่ใช้แล้วหายไปเท่ากับที่ผู้เล่นรับจากร้าน เงินรวมจึงไม่เพิ่มไม่หาย
## เกินกำหนดแล้วหยุดงาน (is_on_strike): สั่งซื้อไม่ได้ คนไม่ออกไปเก็บของ และความไว้ใจลดทุกวันจนกว่าจะจ่าย

signal changed
signal settled(batch: ChequeBatch)
signal strike_changed(is_on: bool)

const KEPT := 20

## เรียงตามที่ออก ใบที่จ่ายแล้วเก็บไว้ KEPT ใบล่าสุด
var batches: Array[ChequeBatch] = []
var is_on_strike := false
## ความไว้ใจที่ชาวบ้านมีต่อเมือง 0 ถึง 100
var town_trust := EconomyConfig.TRUST_START
var _sim: Simulation
var _treasury: Treasury
var _days: DayManager
var _next_id := 1


func _init(sim: Simulation, treasury: Treasury, days: DayManager) -> void:
	_sim = sim
	_treasury = treasury
	_days = days
	days.day_changed.connect(_on_day)


## ใบที่ยังไม่จ่าย ครบกำหนดก่อนอยู่ก่อน
func unpaid() -> Array[ChequeBatch]:
	var found := batches.filter(func(batch: ChequeBatch) -> bool: return batch.is_due())
	found.sort_custom(func(a: ChequeBatch, b: ChequeBatch) -> bool: return a.due_day < b.due_day or a.due_day == b.due_day and a.batch_id < b.batch_id)
	return found


func total_unpaid() -> int:
	return unpaid().reduce(func(sum: int, batch: ChequeBatch) -> int: return sum + batch.total_issued_copper, 0)


func get_total_cheque_copper(villager_id: int) -> int:
	return unpaid().reduce(func(sum: int, batch: ChequeBatch) -> int: return sum + batch.villager_remaining_cheques.get(villager_id, 0), 0)


## คนส่งของของใบสั่งนี้ จ่ายเช็คชุดเก่าไปแล้วจึงขึ้นชุดใหม่
func credit(order: BuyOrder, villager_id: int, units: int, copper: int) -> void:
	var batch: ChequeBatch = null
	for other in unpaid():
		if other.order_id == order.order_id:
			batch = other
	if batch == null:
		batch = ChequeBatch.new()
		batch.batch_id = _next_id
		batch.order_id = order.order_id
		batch.resource_id = order.resource_id
		batch.issued_day = _days.day
		batch.due_day = _days.day + EconomyConfig.CHEQUE_DAYS
		_next_id += 1
		batches.append(batch)
	batch.units += units
	batch.total_issued_copper += copper
	batch.villager_remaining_cheques[villager_id] = batch.villager_remaining_cheques.get(villager_id, 0) + copper
	changed.emit()


## ชาวบ้านใช้เช็คที่ร้านของเมือง ใบที่ครบกำหนดก่อนใช้ก่อน คืนยอดที่ใช้ได้ไม่เกิน most
func spend(villager_id: int, most: int) -> int:
	var spent := 0
	for batch in unpaid():
		var part := mini(batch.villager_remaining_cheques.get(villager_id, 0), most - spent)
		if part > 0:
			batch.villager_remaining_cheques[villager_id] -= part
			batch.redeemed_at_shops_copper += part
			spent += part
	if spent > 0:
		changed.emit()
	return spent


# ===== จ่าย

func pay(batch: ChequeBatch) -> bool:
	if batch == null or not batch.is_due() or not _treasury.spend(batch.total_issued_copper):
		return false
	# คนที่ย้ายออกไปแล้วเอาส่วนของเขาไปด้วย
	for villager in _sim.villagers:
		villager.wallet_copper += batch.villager_remaining_cheques.get(villager.id, 0)
	batch.villager_remaining_cheques.clear()
	batch.status = ChequeBatch.Status.PAID
	var paid := batches.filter(func(other: ChequeBatch) -> bool: return not other.is_due())
	if paid.size() > KEPT:
		batches.erase(paid[0])
	_set_strike()
	settled.emit(batch)
	changed.emit()
	return true


func can_pay_all() -> bool:
	return not unpaid().is_empty() and _treasury.can_afford(total_unpaid())


## จ่ายทุกใบหรือไม่จ่ายเลย
func pay_all() -> bool:
	if not can_pay_all():
		return false
	for batch in unpaid():
		pay(batch)
	return true


# ===== กำหนดจ่าย

## เหลืออีกกี่วัน 0 คือวันสุดท้าย ติดลบคือเกินกำหนด
func days_left(batch: ChequeBatch) -> int:
	return batch.due_day - _days.day


func _on_day(_day: int) -> void:
	for batch in batches:
		if batch.status == ChequeBatch.Status.UNPAID and days_left(batch) < 0:
			batch.status = ChequeBatch.Status.OVERDUE
	_set_strike()
	town_trust = clampi(town_trust + (-EconomyConfig.TRUST_LOSS if is_on_strike else EconomyConfig.TRUST_GAIN), 0, 100)
	changed.emit()


func _set_strike() -> void:
	var is_on := batches.any(func(batch: ChequeBatch) -> bool: return batch.status == ChequeBatch.Status.OVERDUE)
	if is_on != is_on_strike:
		is_on_strike = is_on
		strike_changed.emit(is_on)


func to_data() -> Dictionary:
	return {"batches": batches.map(func(batch: ChequeBatch) -> Dictionary: return batch.to_data()), "trust": town_trust, "next": _next_id}


func load_data(data: Dictionary) -> void:
	batches.assign(data.get("batches", []).map(ChequeBatch.from_data))
	town_trust = data.get("trust", EconomyConfig.TRUST_START)
	_next_id = data.get("next", 1)
	_set_strike()
	changed.emit()
