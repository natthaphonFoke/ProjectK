class_name Festival
extends RefCounted
## งานเทศกาล: ตอนเย็นทั้งเมืองมารวมกันที่ลานหน้าศาลากลาง กิน ดื่ม และเต้นรำ แล้วสนิทกันมากขึ้น

signal planned
signal began
signal ended(guests: int)

enum HoldError { OK, ALREADY, TOO_SOON, DANGER, NO_GOODS }

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_FESTIVAL, Villager.Task.CELEBRATE]
const OPEN := 17.0
const CLOSE := 22.5
## จัดครั้งถัดไปได้หลังจากนี้กี่วัน
const GAP_DAYS := 3
## เอลหนึ่งถังต่อกี่คน อาหารคนละหนึ่ง
const PEOPLE_PER_ALE := 2
## อยู่ตรงที่เดิมนานเท่าใดก่อนย้ายไปคุยกับคนอื่น
const SECONDS := Vector2(9.0, 18.0)
const MOVE_CHANCE := 0.4
const TOGETHER := 1.8
const BOND := 0.05
const SECONDS_TO_FILL := 12.0
## คนแรกๆ ที่มาถึงเล่นดนตรี
const MUSICIANS := 4
## ช่องที่ตั้งโต๊ะอาหาร นับจากเสา ไม่มีใครยืนตรงนั้น
const TABLES: Array[Vector2i] = [Vector2i(-2, 1), Vector2i(2, 1), Vector2i(0, -2)]

## วันที่จะจัด เป็น 0 ถ้ายังไม่มี
var on_day := 0
var is_on := false
## จัดครั้งล่าสุดวันไหน
var last_day := -99
## ช่องที่ตั้งเสา
var pole := Town.NOWHERE
## ที่ยืนรอบเสา เรียงจากใกล้ไปไกล
var spots: Array[Vector2i] = []
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories
var _bonds: Bonds


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator, memories: Memories, bonds: Bonds) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_memories = memories
	_bonds = bonds


## ของที่ใช้เลี้ยงคนทั้งเมือง อาหารเลือกชนิดที่มีมากที่สุด
func cost() -> Dictionary[int, int]:
	var food: int = Goods.FOODS[0]
	for kind in Goods.FOODS:
		if _town.stock.amount(kind) > _town.stock.amount(food):
			food = kind
	return {Goods.Kind.ALE: ceili(_villagers.size() / float(PEOPLE_PER_ALE)), food: _villagers.size()}


func check_hold(day: int, is_calm: bool) -> HoldError:
	if on_day != 0:
		return HoldError.ALREADY
	if day - last_day < GAP_DAYS:
		return HoldError.TOO_SOON
	if not is_calm:
		return HoldError.DANGER
	return HoldError.OK if _town.stock.missing(cost()).is_empty() else HoldError.NO_GOODS


## สั่งจัดงาน จ่ายของทันที คืน false ถ้ายังจัดไม่ได้
func hold(day: int, hour: float, is_calm: bool) -> bool:
	if check_hold(day, is_calm) != HoldError.OK:
		return false
	_town.stock.spend(cost())
	plan(day, hour)
	return true


## งานที่มีคนอื่นออกของให้ เริ่มเย็นนี้ ถ้าเย็นเกินไปแล้วเป็นพรุ่งนี้
func plan(day: int, hour: float) -> void:
	on_day = day if hour < OPEN else day + 1
	pole = Town.NOWHERE
	_choose_spots()
	planned.emit()


func tick(day: int, hour: float, is_calm: bool) -> void:
	if on_day == 0:
		return
	if is_on:
		if not is_calm or day != on_day or hour >= CLOSE:
			_end(day)
	elif day > on_day or (day == on_day and hour >= OPEN):
		if is_calm and day == on_day and hour < CLOSE - 1.0:
			_begin()
		else:
			# มีภัยอยู่ เลื่อนไปพรุ่งนี้
			on_day = day + 1


func seek(villager: Villager) -> bool:
	if not is_on or villager.tiredness >= 1.0:
		return false
	return _go(villager)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float, hour: float) -> void:
	if not is_on:
		villager.drop_task()
		return
	if villager.task == Villager.Task.GO_TO_FESTIVAL:
		if villager.cell() != villager.work_cell:
			villager.drop_task()
			return
		villager.task = Villager.Task.CELEBRATE
		villager.work_left = _rng.randf_range(SECONDS.x, SECONDS.y)
		return
	villager.work_left -= delta
	villager.hunger = maxf(villager.hunger - delta / SECONDS_TO_FILL, 0.0)
	villager.starving_time = 0.0
	villager.loneliness = maxf(villager.loneliness - delta / SECONDS.x, 0.0)
	if villager.work_left > 0.0:
		return
	_memories.record(villager, Memories.Kind.FESTIVAL)
	for other in _villagers:
		if other != villager and other.task == Villager.Task.CELEBRATE and other.position.distance_to(villager.position) <= TOGETHER:
			_bonds.meet(villager, other, BOND)
	if villager.tiredness >= 1.0 or Rest.is_night_for(villager, hour) and hour >= CLOSE - 1.0:
		villager.drop_task()
	elif is_musician(villager) or _rng.randf() >= MOVE_CHANCE or not _go(villager):
		villager.work_left = _rng.randf_range(SECONDS.x, SECONDS.y)


## คนที่ยืนใกล้เสาที่สุดเล่นดนตรีให้คนอื่นเต้น เล่นจนกว่าจะง่วง
func is_musician(villager: Villager) -> bool:
	return villager.task == Villager.Task.CELEBRATE and spots.find(villager.work_cell) in range(MUSICIANS)


## เล่นเครื่องที่เท่าไรของวง ตามที่ยืน จึงไม่ซ้ำกัน -1 ถ้าไม่ได้เล่น
func instrument(villager: Villager) -> int:
	return spots.find(villager.work_cell) if is_musician(villager) else -1


## ที่ตั้งเสา NOWHERE ถ้าวันนี้ไม่มีงาน
func stage(day: int) -> Vector2i:
	return pole if on_day == day else Town.NOWHERE


func drop_cancelled() -> void:
	if on_day == 0:
		return
	_choose_spots()
	for villager in _villagers:
		if villager.task in TASKS and villager.work_cell not in spots:
			villager.drop_task()


func to_data() -> Dictionary:
	return {"on_day": on_day, "is_on": is_on, "last_day": last_day, "pole": pole, "spots": spots.duplicate()}


func load_data(data: Dictionary) -> void:
	on_day = data.get("on_day", 0)
	is_on = data.get("is_on", false)
	last_day = data.get("last_day", -99)
	pole = data.get("pole", Town.NOWHERE)
	spots.assign(data.get("spots", []))


func _begin() -> void:
	is_on = true
	_choose_spots()
	# คนที่ว่างอยู่มาทันที คนที่ทำงานค้างมาเมื่อเสร็จ
	for villager in _villagers:
		if villager.task == Villager.Task.NONE or villager.task in Leisure.TASKS or villager.task in Neighbors.TASKS:
			villager.drop_task()
	began.emit()


func _end(day: int) -> void:
	is_on = false
	on_day = 0
	last_day = day
	var guests := 0
	for villager in _villagers:
		if villager.task in TASKS:
			guests += 1
			villager.drop_task()
	ended.emit(guests)


func _choose_spots() -> void:
	spots.clear()
	var halls := _town.hall_cells().filter(_pathfinder.is_walkable)
	if halls.is_empty():
		return
	var center := _town.world.heart + Vector2i(0, 4)
	var cells := _pathfinder.nearest_walkable(center, _villagers.size() + 40).filter(
		func(cell: Vector2i) -> bool: return _pathfinder.is_reachable(halls[0], cell) and not _town.decor_at(cell))
	if pole == Town.NOWHERE or not _pathfinder.is_walkable(pole):
		pole = cells[0]
	cells.erase(pole)
	for step in TABLES:
		cells.erase(pole + step)
	spots.assign(cells.slice(0, _villagers.size() + 12))


func _go(villager: Villager) -> bool:
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _villagers:
		if other != villager and other.task in TASKS:
			taken[other.work_cell] = true
	var free := spots.filter(func(cell: Vector2i) -> bool:
		return not taken.has(cell) and cell != villager.work_cell and _pathfinder.is_reachable(villager.cell(), cell))
	if free.is_empty():
		return false
	villager.task = Villager.Task.GO_TO_FESTIVAL
	# คนที่มาถึงก่อนเข้าวงให้ครบก่อน คนต่อๆ มาเต้นรอบๆ
	var is_band_short := spots.find(free[0]) < MUSICIANS
	villager.work_cell = free[0] if is_band_short else free[_rng.randi_range(0, mini(free.size(), 6) - 1)]
	villager.rest_time = 0.0
	villager.walk_to(villager.work_cell, _pathfinder)
	return true
