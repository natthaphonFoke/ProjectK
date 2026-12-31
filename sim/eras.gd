class_name Eras
extends RefCounted
## ยุคของเมือง: ค่าย (Town.is_camp) > หมู่บ้าน > เมือง > นคร แต่ละยุคปลดล็อกอาคารใหม่ เป้าหมายใหญ่คือสร้างปราสาท
## ยุคปัจจุบันอยู่ใน Town.era เพราะเมืองต้องรู้ว่าสร้างอะไรได้

signal advanced(era: int)
## ปราสาทสร้างเสร็จครั้งแรก
signal won

enum Era { VILLAGE, TOWN, CITY }

const NAMES: Array[String] = ["หมู่บ้าน", "เมือง", "นคร"]
const LAST := Era.CITY
## สิ่งที่ต้องมีก่อนขึ้นยุคนั้น เหรียญถูกใช้ไปตอนประกาศ
const PEOPLE: Array[int] = [0, 35, 75]
## บ้านที่ยกระดับถึงขั้นนี้ และจำนวนที่ต้องมี
const HOME_TIER: Array[int] = [0, 1, 2]
const HOMES: Array[int] = [0, 3, 6]
const COINS: Array[int] = [0, 300, 900]
const TOOLS: Array[int] = [0, 0, 20]
## คนมากสุดที่ยังมีคนย้ายเข้ามา หมู่บ้านเล็กดึงดูดคนได้จำกัด
const CROWD: Array[int] = [50, 100, 150]
const CHECK_TICKS := 10
## ก่อนค่ายเป็นหมู่บ้าน ไม้กับหินใช้เปลี่ยนศาลากลางเป็นเรือนไม้ (BuildingLevels.HALL_RAISES)
const CAMP_NAME := "ค่าย"
## คนใหม่พักในกระโจมใหญ่ก่อนเสมอ จึงนับแค่คนกลุ่มแรก
const CAMP_TENTS := 12
const CAMP_DAYS := 2
const CAMP_WOOD := 60
const CAMP_STONE := 10
## บ้านไม้ที่ต้องมีก่อนหมู่บ้านเป็นเมือง ใช้แทนบ้านงามเมื่อเมืองมีเลเวล
const WOODEN_HOMES := 6

## วันที่ปราสาทเสร็จ 0 คือยัง
var won_day := 0
## โลกไม่มีจุดจบ ปราสาทไม่ใช่เงื่อนไขชนะ เป็นของเมืองใหญ่เมืองอื่น
var is_endless := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## สิ่งที่ต้องทำก่อนถึงขั้นถัดไป แต่ละข้อมี id text have need
func goals() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var town := _sim.town
	if town.is_camp:
		return _camp_goals()
	if town.era >= LAST and is_endless:
		return found
	if town.era >= LAST:
		var keep := castle()
		if won_day == 0:
			found.append({"id": &"castle", "text": "วางปราสาท", "have": 0 if keep == null else 1, "need": 1})
			found.append({"id": &"build", "text": "ช่วยกันสร้างให้เสร็จ", "have": 0 if keep == null else floori(keep.progress() * 100.0), "need": 100})
			if not _sim.raids.peaceful:
				var due := " (วันที่ %d %d:00)" % [_sim.siege.day(), int(Siege.HOUR)] if _sim.siege.state == Siege.State.COMING else ""
				found.append({"id": &"siege", "text": "รับศึกใหญ่" + due, "have": int(_sim.siege.is_over()), "need": 1})
		return found
	var next := town.era + 1
	found.append({"id": &"people", "text": "ชาวเมือง", "have": _sim.residents().size(), "need": PEOPLE[next]})
	found.append({"id": &"tavern", "text": "โรงเตี๊ยม", "have": mini(town.count_of(BuildingTypes.TAVERN), 1), "need": 1} if next == Era.TOWN
		else {"id": &"tools", "text": "เครื่องมือในคลัง", "have": town.stock.amount(Goods.Kind.TOOLS), "need": TOOLS[next]})
	if town.has_levels and next == Era.TOWN:
		found.append({"id": &"homes", "text": "บ้านไม้", "have": town.houses(), "need": WOODEN_HOMES})
	else:
		found.append({"id": &"homes", "text": BuildingTypes.TIER_NAMES[HOME_TIER[next]], "have": town.homes_of_tier(HOME_TIER[next]), "need": HOMES[next]})
	found.append({"id": &"coins", "text": "เหรียญ", "have": _sim.trade.coins, "need": COINS[next]})
	return found


func _camp_goals() -> Array[Dictionary]:
	var town := _sim.town
	var people := _sim.residents()
	var housed := people.filter(func(who: Villager) -> bool: return town.buildings.has(who.home) and town.buildings[who.home].type == BuildingTypes.COTTAGE).size()
	return [
		{"id": &"tents", "text": "คนที่มีเต็นท์นอน", "have": housed, "need": clampi(people.size(), 1, CAMP_TENTS)},
		{"id": &"store", "text": "เพิงคลัง", "have": mini(town.count_of(BuildingTypes.STOREHOUSE), 1), "need": 1},
		{"id": &"woodcutter", "text": "เพิงตัดไม้", "have": mini(town.count_of(BuildingTypes.WOODCUTTER), 1), "need": 1},
		{"id": &"food", "text": "อาหารพอ %d วัน" % CAMP_DAYS, "have": mini(floori(_sim.counsel.food_days()), CAMP_DAYS), "need": CAMP_DAYS},
		{"id": &"wood", "text": "ไม้ในคลัง", "have": town.stock.amount(Goods.Kind.WOOD), "need": CAMP_WOOD},
		{"id": &"stone", "text": "หินในคลัง", "have": town.stock.amount(Goods.Kind.STONE), "need": CAMP_STONE},
	]


## ชื่อขั้นตอนนี้และขั้นถัดไป
func stage_name() -> String:
	return CAMP_NAME if _sim.town.is_camp else NAMES[_sim.town.era]


func next_name() -> String:
	return NAMES[0] if _sim.town.is_camp else NAMES[mini(_sim.town.era + 1, LAST)]


func can_advance() -> bool:
	return _sim.town.era < LAST and goals().all(func(goal: Dictionary) -> bool: return goal.have >= goal.need)


## ประกาศขึ้นยุคใหม่ คืน false ถ้ายังไม่พร้อม
func advance() -> bool:
	if not can_advance():
		return false
	var era := 0 if _sim.town.is_camp else _sim.town.era + 1
	if _sim.town.is_camp:
		_sim.town.leave_camp()
	else:
		_sim.trade.earn(-COINS[era])
		_sim.town.stock.spend({Goods.Kind.TOOLS: TOOLS[era]})
		_sim.town.set_era(era)
	_sim.chronicle.add(Chronicle.Kind.ERA, NAMES[era])
	for villager in _sim.residents():
		_sim.memories.record(villager, Memories.Kind.NEW_ERA, NAMES[era])
	advanced.emit(era)
	return true


func tick(now: int) -> void:
	if is_endless or won_day > 0 or now % CHECK_TICKS != 0 or _sim.town.era < LAST:
		return
	var keep := castle()
	if keep == null or not keep.connected or not _sim.siege.is_over():
		return
	won_day = _sim.day()
	_sim.chronicle.add(Chronicle.Kind.CASTLE)
	for villager in _sim.residents():
		_sim.memories.record(villager, Memories.Kind.CASTLE)
	if not _sim.festival.is_on:
		_sim.festival.plan(_sim.day(), _sim.hour())
	won.emit()


func to_data() -> Dictionary:
	return {"won_day": won_day}


func load_data(data: Dictionary) -> void:
	won_day = data.get("won_day", 0)


## ปราสาทของเมือง ทั้งที่กำลังสร้างและที่เสร็จแล้ว
func castle() -> Building:
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.CASTLE:
			return building
	return null
