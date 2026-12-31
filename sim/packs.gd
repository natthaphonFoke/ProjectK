class_name Packs
extends RefCounted
## ก่อนบุก ผู้บุกรุกมาพักนอกหมู่บ้านราวหนึ่งวัน มีคนเห็นแล้วผู้เล่นเลือกได้ว่าจะยกพวกไปสู้ก่อนหรือรอรับมือ
## ไล่ได้ก็ไม่มีการบุกครั้งนั้น ไล่ได้บางส่วนก็มากันน้อยลง ไม่ไปเลยก็มาครบตามเวลาเดิม

signal changed
## มีคนเห็นเป็นครั้งแรก
signal spotted(pack: Pack, who: Villager)
## เก็บของออกไปบุกเมืองแล้ว
signal marched(pack: Pack)

const CHECK_TICKS := 10
## มาก่อนบุกกี่วัน
const LEAD := 0.9
## ยังไม่มีใครเห็นนานเท่านี้ ก็มีคนเจอรอยเท้า (วัน)
const TRACKS := 0.25
const SIGHT := 11.0
## ห่างจากอาคาร จากที่ทำงาน และจากกลางเมืองไม่เกินเท่าใด
const FROM_HOMES := 12
const FROM_WORK := 6
const FARTHEST := 46.0
const TRIES := 160
## ที่พักที่ไม่ได้อยู่หน้ากำแพงดูไกลกว่าจริงเท่านี้ เมื่อฝูงตั้งใจมาทางหน้ากำแพง
const OFF_FRONT := 100.0
## บุกไม่ได้ระหว่างสู้กันอยู่ รออีกเท่านี้ (tick)
const WAIT := 200
## ของที่เก็บได้ต่อหนึ่งตัว หนังขนหาทางอื่นไม่ได้
const COINS: Array[int] = [3, 12, 0, 6, 80]
const LOOT: Array[Dictionary] = [{Goods.Kind.PELT: 2, Goods.Kind.MEAT: 3}, {Goods.Kind.ALE: 2, Goods.Kind.CLOTH: 1}, {}, {Goods.Kind.PELT: 1}, {Goods.Kind.PELT: 8}]

var packs: Array[Pack] = []
## tick ของการบุกครั้งที่ฝูงล่าสุดมารอ
var _raid := -1
var _next_id := 1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.packs = self


func find(id: int) -> Pack:
	for found in packs:
		if found.id == id:
			return found
	return null


func seen() -> Array[Pack]:
	return packs.filter(func(pack: Pack) -> bool: return pack.seen)


func tick(now: int) -> void:
	if now % CHECK_TICKS != 0:
		return
	if _sim.raids.peaceful:
		if not packs.is_empty():
			packs.clear()
			changed.emit()
		return
	var raids := _sim.raids
	var day := Simulation.DAY_SECONDS / Simulation.STEP
	if packs.is_empty() and raids.is_calm() and raids.next_tick != _raid and now < raids.next_tick and now >= raids.next_tick - LEAD * day:
		_raid = raids.next_tick
		_arrive(now)
	for pack in packs:
		if not pack.seen:
			_look(pack, now - pack.came > TRACKS * day)


## วันที่เหลือก่อนบุก
func days_left(now: int) -> float:
	return maxf(_sim.raids.next_tick - now, 0.0) * Simulation.STEP / Simulation.DAY_SECONDS


## เรียกโดย Raids เมื่อถึงเวลาบุก คืน true ถ้าฝูงจัดการแล้ว
func march(now: int) -> bool:
	if packs.is_empty():
		return false
	var pack := packs[0]
	if _sim.expeditions.is_fighting(pack):
		_sim.raids.next_tick = now + WAIT
		return true
	packs.erase(pack)
	_sim.raids.send(pack.kind, pack.count, pack.spot)
	_sim.raids.plan(now)
	marched.emit(pack)
	changed.emit()
	return true


## เรียกโดย Expeditions เมื่อสู้จบ left คือจำนวนที่ยังอยู่
func beaten(pack: Pack, left: int, now: int) -> void:
	pack.count = left
	if left <= 0:
		packs.erase(pack)
		_sim.raids.plan(now)
	changed.emit()


static func coins_of(kind: Foe.Kind, count: int) -> int:
	return COINS[kind] * count


static func loot_of(kind: Foe.Kind, count: int) -> Dictionary[int, int]:
	var loot: Dictionary[int, int] = {}
	for goods: int in LOOT[kind]:
		loot[goods] = LOOT[kind][goods] * count
	return loot


func to_data() -> Dictionary:
	return {"packs": packs.map(func(pack: Pack) -> Dictionary: return pack.to_data()), "raid": _raid, "next_id": _next_id}


func load_data(data: Dictionary) -> void:
	packs.clear()
	for saved: Dictionary in data.get("packs", []):
		var pack := Pack.new()
		pack.load_data(saved)
		packs.append(pack)
	_raid = data.get("raid", -1)
	_next_id = data.get("next_id", 1)


## ใช้เลขสุ่มของตัวเองจากเวลาบุก ลำดับสุ่มของทั้งเมืองจึงไม่เปลี่ยน
func _arrive(now: int) -> void:
	var raids := _sim.raids
	# หัวขโมยมาคนเดียวเงียบๆ ไม่พักให้ใครเห็น
	if raids.next_kind == Foe.Kind.THIEF or not raids.will_come(raids.next_kind, raids.next_tick):
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_sim.world.size, raids.next_tick, raids.next_kind])
	var spot := _choose_spot(rng)
	if spot == Town.NOWHERE:
		return
	var pack := Pack.new()
	pack.id = _next_id
	_next_id += 1
	pack.kind = raids.next_kind
	pack.count = raids.size_of(raids.next_kind, raids.next_tick, rng.randf_range(0.8, 1.25))
	pack.spot = spot
	pack.came = now
	packs.append(pack)
	changed.emit()


## ที่โล่งนอกหมู่บ้านซึ่งเดินถึงกันได้ ใกล้ต้นไม้ยิ่งดี
func _choose_spot(rng: RandomNumberGenerator) -> Vector2i:
	var size := _sim.world.size
	var middle := _sim.pathfinder.in_town(_sim.world.heart + Vector2i(3, 3))
	var homes: Array[Vector2] = []
	for building: Building in _sim.town.buildings.values():
		homes.append(building.middle())
	var work := _sim.zones.cells()
	var walls := _sim.raids.walls
	var wants_front := walls != null and walls.wall() != null and rng.randf() < Ramparts.DRAW
	var best := Town.NOWHERE
	var best_score := INF
	for i in TRIES:
		var cell := Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3))
		if not _sim.pathfinder.is_walkable(cell) or cell.distance_to(middle) > FARTHEST or not _sim.pathfinder.is_reachable(middle, cell):
			continue
		var nearest := INF
		for home in homes:
			nearest = minf(nearest, home.distance_to(cell))
		if nearest < FROM_HOMES or work.any(func(other: Vector2i) -> bool: return other.distance_squared_to(cell) < FROM_WORK * FROM_WORK):
			continue
		var open := 0
		for near in Town.cells_in(Rect2i(cell - Vector2i.ONE * 2, Vector2i.ONE * 5)):
			open += int(_sim.pathfinder.is_walkable(near))
		var score := absf(nearest - FROM_HOMES * 1.5) + (25 - open) * 0.8 + (OFF_FRONT if wants_front and not walls.faces(cell) else 0.0)
		if score < best_score:
			best = cell
			best_score = score
	return best


## คณะสำรวจกลับมารายงานว่าเจอฝูงนี้
func report(id: int, who: Villager) -> void:
	var pack := find(id)
	if pack and not pack.seen:
		_notice(pack, who)


func _notice(pack: Pack, who: Villager) -> void:
	pack.seen = true
	pack.witness = who.id
	spotted.emit(pack, who)
	changed.emit()


func _look(pack: Pack, has_tracks: bool) -> void:
	# คนที่เห็นต้องกลับมาบอกหัวหน้าก่อน (Lookouts)
	if _sim.lookouts.enabled:
		return
	# ฝูงที่อยู่ในหมอกต้องรอรายงานของคณะสำรวจ
	if not _sim.fog.is_explored(pack.spot):
		return
	var nearest: Villager = null
	var gap := INF
	for who in _sim.villagers:
		if who.indoors or who.task in [Villager.Task.SLEEP, Villager.Task.DOWN]:
			continue
		var distance := who.position.distance_to(pack.spot)
		if distance < gap:
			nearest = who
			gap = distance
	if nearest and (gap <= SIGHT or has_tracks):
		_notice(pack, nearest)
