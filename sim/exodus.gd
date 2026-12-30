class_name Exodus
extends RefCounted
## อพยพตั้งเมืองใหม่: เมื่อเมืองล่มหรืออยู่ต่อไม่ไหว ผู้นำพาคนที่เหลือกับเกวียนเสบียงไปเริ่มที่อื่น
## คน ความสัมพันธ์ ความทรงจำ และพงศาวดารไปด้วยกัน เมืองเก่าทิ้งไว้ข้างหลัง

## คนเหลือน้อยเกินกว่าจะอยู่ต่อ
signal fallen(left: int)
signal parked

## เคยมีคนถึงเท่านี้แล้วเหลือไม่เกินส่วนนี้ ถือว่าเมืองล่ม
const ONCE := 8
const FALLEN := 0.35
const CHECK_TICKS := 100
## ของที่แต่ละคนแบกได้ และที่เกวียนบรรทุกได้
const PER_PERSON := 6
const WAGON := 60
const COINS_KEPT := 0.6
## ระหว่างทางมีคนร่วมทางมาจนครบเท่านี้
const LEAST := 6
## ของที่ขนก่อน อาหารมาก่อนเสมอ
const ORDER: Array[Goods.Kind] = [Goods.Kind.BREAD, Goods.Kind.CROPS, Goods.Kind.MEAT, Goods.Kind.FISH, Goods.Kind.FRUIT,
	Goods.Kind.PELT, Goods.Kind.TOOLS, Goods.Kind.WOOD, Goods.Kind.CLOTH, Goods.Kind.STONE, Goods.Kind.ALE, Goods.Kind.WOOL, Goods.Kind.ORE]
const WAGON_REACH := 9

var enabled := false
## เมืองที่จากมา เรียงตามเวลา แต่ละเมืองมี name days people
var past: Array[Dictionary] = []
## ที่จอดเกวียนอพยพ NOWHERE ถ้าไม่มี
var wagon := Town.NOWHERE
var _peak := 0
var _told := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0:
		return
	var left := _sim.residents().size()
	_peak = maxi(_peak, left)
	if is_fallen():
		if not _told:
			_told = true
			fallen.emit(left)
	elif left > _peak * FALLEN * 1.5:
		_told = false


func is_fallen() -> bool:
	return _peak >= ONCE and _sim.residents().size() <= _peak * FALLEN


## คนที่ไปด้วยได้ คณะที่ขาดการติดต่ออยู่ตามไปไม่ได้
func survivors() -> Array[Villager]:
	var gone: Array[Villager] = []
	for mission in _sim.fog.lost_missions():
		gone.append_array(mission.people)
	return _sim.residents().filter(func(who: Villager) -> bool: return who not in gone)


## ของที่ขนไปได้
func load_of(people: int) -> Dictionary[int, int]:
	var room := WAGON + people * PER_PERSON
	var goods: Dictionary[int, int] = {}
	for kind in ORDER:
		# แต่ละอย่างไม่เกินครึ่งของที่ว่าง จึงได้หลายอย่าง
		var amount := mini(_sim.town.stock.amount(kind), ceili(room / 2.0))
		if amount > 0:
			goods[kind] = amount
			room -= amount
	return goods


func coins_kept() -> int:
	return int(maxi(_sim.trade.coins, 0) * COINS_KEPT)


## เมืองใหม่ที่คนกลุ่มนี้ไปถึง เริ่มวันแรกใหม่ เรื่องเก่าทุกเรื่องย้อนไปอยู่ก่อนวันแรก
func found(map_size: Vector2i, map_seed: int) -> Simulation:
	var fresh := Simulation.new(map_size, map_seed, true, true)
	var people := survivors()
	var goods := load_of(people.size())
	var spots := fresh.pathfinder.nearest_walkable(fresh.world.heart + Vector2i(3, 3), maxi(people.size(), 1))
	var locals := fresh.villagers.duplicate()
	fresh.villagers.clear()
	var highest := 0
	for i in people.size():
		var who := Villager.new()
		who.load_data(people[i].to_data())
		_settle(who, spots[mini(i, spots.size() - 1)] if spots else fresh.world.heart)
		highest = maxi(highest, who.id)
		fresh.villagers.append(who)
	fresh.memories.now = 0
	for who: Villager in locals.slice(0, maxi(LEAST - people.size(), 0)):
		highest += 1
		who.id = highest
		fresh.villagers.append(who)
		people.append(who)
	fresh._next_villager_id = highest + 1
	fresh.bonds.load_data(_sim.bonds.to_data())
	for kind in goods:
		fresh.town.stock.add(kind as Goods.Kind, maxi(goods[kind] - fresh.town.stock.amount(kind as Goods.Kind), 0))
	fresh.trade.coins = maxi(coins_kept(), Wages.START_COINS)
	fresh.heroes.fame = _sim.heroes.fame
	fresh.heroes.settled = _sim.heroes.settled
	fresh.sagas.remember(_sim.sagas.met())
	fresh.raids.level = _sim.raids.level
	fresh.raids.peaceful = _sim.raids.peaceful
	fresh.migration.auto_accept = _sim.migration.auto_accept
	var name := _sim.world.place_name()
	fresh.exodus.past.assign(past.duplicate(true))
	fresh.exodus.past.append({"name": name, "days": _sim.day(), "people": survivors().size()})
	# เรื่องเก่าย้อนไปก่อนวันแรกของเมืองใหม่
	var entries := _sim.chronicle.entries.duplicate(true)
	for entry: Dictionary in entries:
		entry.tick -= _sim.ticks + 1
	fresh.chronicle.entries.assign(entries)
	fresh.chronicle.now = 0
	fresh.chronicle.add(Chronicle.Kind.EXODUS, "%s %d คน" % [name, survivors().size()])
	for who in fresh.villagers:
		fresh.memories.record(who, Memories.Kind.LEFT_HOME if who.id in _ids() else Memories.Kind.FOUNDED, name if who.id in _ids() else "")
	Housing.settle(fresh.town, fresh.villagers)
	return fresh


func _ids() -> Array:
	return survivors().map(func(who: Villager) -> int: return who.id)


## เดินทางมาถึงแล้วพักจนหายดี ทิ้งบ้าน งาน และของที่ถืออยู่
func _settle(who: Villager, spot: Vector2i) -> void:
	for memory in who.memories:
		memory.tick -= _sim.ticks + 1
	for event in who.history:
		event.tick -= _sim.ticks + 1
	who.position = Vector2(spot)
	who.previous_position = who.position
	who.path.clear()
	who.carried = 0
	who.task = Villager.Task.NONE
	who.rest_time = 0.0
	who.indoors = false
	who.partner = 0
	who.target = 0
	who.work_building = 0
	who.home = 0
	who.post = &""
	who.post_days = 0
	who.trade = -1
	who.trade_days = 0
	who.unpaid = 0
	who.shame = 0.0
	who.health = maxf(who.health, 0.6)
	who.down_time = 0.0
	who.hunger = minf(who.hunger, 0.4)
	who.starving_time = 0.0
	who.tiredness = 0.2
	who.misery_time = 0.0


## จอดเกวียนที่ว่างใกล้ค่าย เรียกหลังกางเต็นท์
func park_wagon() -> void:
	if past.is_empty():
		return
	var nearest := INF
	for cell in Town.cells_in(Rect2i(_sim.world.heart, Vector2i.ONE).grow(WAGON_REACH)):
		var far := cell.distance_to(_sim.world.heart)
		if far < nearest and far > 4.0 and _is_clear(cell):
			nearest = far
			wagon = cell
	parked.emit()


## ที่จอดยังว่างอยู่ไหม สร้างอะไรทับแล้วเกวียนหายไป
func has_wagon() -> bool:
	return wagon != Town.NOWHERE and _sim.town.check_cell(wagon) == Town.BuildError.OK and not _sim.town.has_road(wagon)


func _is_clear(at: Vector2i) -> bool:
	return Town.cells_in(Rect2i(at, Vector2i.ONE).grow(2)).all(func(cell: Vector2i) -> bool:
		return _sim.town.check_cell(cell) == Town.BuildError.OK and not _sim.town.has_road(cell) and not _sim.town.quarter.has(cell))


func to_data() -> Dictionary:
	return {"past": past.duplicate(true), "wagon": wagon, "peak": _peak, "told": _told}


func load_data(data: Dictionary) -> void:
	past.assign(data.get("past", []).duplicate(true))
	wagon = data.get("wagon", Town.NOWHERE)
	_peak = data.get("peak", 0)
	_told = data.get("told", false)
