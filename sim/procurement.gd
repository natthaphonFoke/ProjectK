class_name Procurement
extends RefCounted
## ของที่ชาวบ้านขนมากองหน้าศาลากลางและยังไม่ได้จ่ายเงิน (T164) ผู้เล่นจ่ายแล้วของจึงเข้าคลังและเงินเข้ากระเป๋าคนที่ขนมา
## ราคาต่อหน่วยขึ้นกับว่าคลังเต็มแค่ไหน (EconomyConfig.PRICE_TIERS) คิดแยกไม้กับหิน ของที่ยังไม่จ่ายไม่นับเป็นของในคลัง แต่กินที่

signal changed
signal delivered(who: Villager, kind: Goods.Kind, amount: int)
signal paid(kind: Goods.Kind, amount: int, copper: int)
## คลังกับของที่รอจ่ายรวมกันเต็มแล้ว คนหยุดหาของชนิดนี้ บอกครั้งเดียวจนกว่าจะมีที่ว่างอีก
signal filled(kind: Goods.Kind)

const KINDS: Array[Goods.Kind] = [Goods.Kind.WOOD, Goods.Kind.STONE]

var treasury: Treasury
## ตามลำดับที่มาส่ง คนละหนึ่งรายการต่อชนิด: {villager_id, resource_type, amount} villager_id 0 คือของคนที่ย้ายออกไปแล้ว ไม่ต้องจ่าย
var queue: Array[Dictionary] = []
var _sim: Simulation
var _stock: Stockpile
var _told_full: Dictionary[int, bool] = {}


func _init(sim: Simulation, money: Treasury) -> void:
	_sim = sim
	_stock = sim.town.stock
	treasury = money
	sim.villager_left.connect(_forget)
	_stock.changed.connect(changed.emit)


# ===== ที่เก็บ

func pending(kind: Goods.Kind) -> int:
	var sum := 0
	for entry in queue:
		if entry.resource_type == kind:
			sum += entry.amount
	return sum


## รับของมากองได้อีกเท่าไร
func room(kind: Goods.Kind) -> int:
	return maxi(_stock.free_space(kind) - pending(kind), 0)


func is_full(kind: Goods.Kind) -> bool:
	return room(kind) == 0


## ของในคลังเป็นกี่ % ของที่เก็บได้ ไม่รวมของที่รอจ่าย
func fill_percent(kind: Goods.Kind) -> int:
	return _stock.amount(kind) * 100 / maxi(_stock.capacity_of(kind), 1)


## คนมาส่งของ คืนจำนวนที่รับไว้ ที่เหลือคนนั้นยังถืออยู่
func deliver(who: Villager, kind: Goods.Kind, count: int) -> int:
	var accepted := mini(count, room(kind))
	if accepted <= 0:
		return 0
	var mine: Dictionary = {}
	for entry in queue:
		if entry.villager_id == who.id and entry.resource_type == kind:
			mine = entry
	if mine.is_empty():
		mine = {"villager_id": who.id, "resource_type": kind, "amount": 0}
		queue.append(mine)
	mine.amount += accepted
	delivered.emit(who, kind, accepted)
	changed.emit()
	return accepted


## คนงานเรียกทุกครั้งที่อยากไปหาของแต่เต็มแล้ว
func note_full(kind: Goods.Kind) -> void:
	if is_full(kind) and not _told_full.has(kind):
		_told_full[kind] = true
		filled.emit(kind)


func note_room(kind: Goods.Kind) -> void:
	_told_full.erase(kind)


# ===== ราคา

## ระดับราคาของคลังที่มีของ amount จาก capacity ลำดับใน EconomyConfig.PRICE_TIERS
static func tier_at(amount: int, capacity: int) -> int:
	for i in EconomyConfig.PRICE_TIERS.size():
		if amount * 100 <= int(EconomyConfig.PRICE_TIERS[i][0]) * capacity:
			return i
	return EconomyConfig.PRICE_TIERS.size() - 1


## ทองแดงต่อหน่วยของระดับนั้น ปัดเศษเป็นจำนวนเต็ม ไม่ต่ำกว่า LEAST_PRICE
static func price_at(kind: Goods.Kind, tier: int) -> int:
	return maxi((EconomyConfig.BASE_PRICES[kind] * int(EconomyConfig.PRICE_TIERS[tier][1]) + 50) / 100, EconomyConfig.LEAST_PRICE)


func tier_of(kind: Goods.Kind) -> int:
	return tier_at(_stock.amount(kind), _stock.capacity_of(kind))


func unit_price(kind: Goods.Kind) -> int:
	return price_at(kind, tier_of(kind))


## เท่าที่ใส่คลังได้ตอนนี้ ปกติคือทั้งหมด
func payable(kind: Goods.Kind) -> int:
	return mini(pending(kind), _stock.free_space(kind))


func cost_of(kind: Goods.Kind) -> int:
	return _deal(kind, payable(kind), false).copper


func total_cost() -> int:
	return KINDS.reduce(func(sum: int, kind: Goods.Kind) -> int: return sum + cost_of(kind), 0)


## ซื้อได้กี่หน่วยด้วยเงินที่มี
func affordable(kind: Goods.Kind) -> int:
	return _deal(kind, payable(kind), false).units


func can_pay_all() -> bool:
	return KINDS.any(func(kind: Goods.Kind) -> bool: return payable(kind) > 0) and treasury.can_afford(total_cost())


# ===== จ่าย

## จ่ายของชนิดนี้ตามลำดับที่มาส่ง เงินไม่พอก็ซื้อเท่าที่จ่ายไหว คืนจำนวนที่ได้เข้าคลัง
func pay(kind: Goods.Kind) -> int:
	return _deal(kind, payable(kind), true).units


## จ่ายทุกอย่างหรือไม่จ่ายเลย
func pay_all() -> bool:
	if not can_pay_all():
		return false
	for kind in KINDS:
		pay(kind)
	return true


## ซื้อไม่เกิน most หน่วยด้วยราคาตอนนี้ราคาเดียวทั้งรอบ for_real เป็น false คือคิดราคาเฉยๆ
## cost_of ต้องบอกราคาเต็มแม้เงินไม่พอ จึงตัดตามเงินเฉพาะใน units
func _deal(kind: Goods.Kind, most: int, for_real: bool) -> Dictionary[StringName, int]:
	var price := unit_price(kind)
	var copper := 0
	var units := 0
	var left := most
	var money := treasury.total_copper
	var wages: Dictionary[int, int] = {}
	for entry in queue:
		if entry.resource_type != kind or left == 0:
			continue
		var each: int = price if entry.villager_id != 0 else 0
		var wanted := mini(entry.amount, left)
		left -= wanted
		copper += wanted * each
		var bought := wanted if each == 0 else mini(wanted, money / each)
		money -= bought * each
		units += bought
		if for_real:
			entry.amount -= bought
			wages[entry.villager_id] = wages.get(entry.villager_id, 0) + bought * each
	if for_real and units > 0:
		var spent: int = wages.values().reduce(func(sum: int, wage: int) -> int: return sum + wage, 0)
		treasury.spend(spent)
		for villager in _sim.villagers:
			villager.wallet_copper += wages.get(villager.id, 0)
		queue.assign(queue.filter(func(entry: Dictionary) -> bool: return entry.amount > 0))
		# ใส่คลังหลังสุด ราคาและหน้าจอจึงคิดใหม่จากของที่เข้าแล้ว
		_stock.add(kind, units)
		paid.emit(kind, units, spent)
		changed.emit()
	return {&"copper": copper, &"units": units}


## ใครขนมาเท่าไร ของคนที่ย้ายออกไปแล้ว who เป็น null
func shares() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var rows: Dictionary[int, Dictionary] = {}
	for entry in queue:
		if not rows.has(entry.villager_id):
			rows[entry.villager_id] = {"who": null, "amounts": {} as Dictionary[int, int]}
			found.append(rows[entry.villager_id])
		var amounts: Dictionary[int, int] = rows[entry.villager_id].amounts
		amounts[entry.resource_type] = amounts.get(entry.resource_type, 0) + entry.amount
	for villager in _sim.villagers:
		if rows.has(villager.id):
			rows[villager.id].who = villager
	return found


## คนย้ายออกไปแล้ว ของที่ขนมายังอยู่แต่ไม่มีใครรับเงิน
func _forget(who: Villager) -> void:
	var is_changed := false
	for entry in queue:
		if entry.villager_id == who.id:
			entry.villager_id = 0
			is_changed = true
	if is_changed:
		changed.emit()


func to_data() -> Array:
	return queue.duplicate(true)


func load_data(data: Array) -> void:
	queue.assign(data.duplicate(true))
	changed.emit()
