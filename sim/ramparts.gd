class_name Ramparts
extends RefCounted
## กำแพงหน้าเมือง: แนวเดียวกันด้านหน้าเหมือนโล่ ไม่ล้อมเมือง ประตูอยู่กลาง หอคอยสังเกตปลายหนึ่ง หอธนูอีกปลาย
## พวกที่มาทางหน้ากำแพงต้องพังประตูก่อน ศึกจบแล้วชาวบ้านมาช่วยกันซ่อม เมืองที่ไม่มีกำแพงเหมือนเดิมทุกอย่าง

## บานประตูเปลี่ยน หรือความแข็งแรงของประตูเปลี่ยน
signal changed
signal gate_struck(enemy: Foe)
signal gate_fell
signal mended

enum Gate { OPEN, SHUT, BROKEN }

const CHECK_TICKS := 10
## ผู้บุกรุกเลือกมาทางหน้ากำแพงกี่ส่วน ที่เหลือยังอ้อมมาทางอื่น
const DRAW := 0.75
## นับว่ามาทางหน้ากำแพงเมื่ออยู่เลยปลายกำแพงออกไปไม่เกินเท่านี้ และเผื่อกว้างขึ้นตามระยะที่ไกลออกไป
const SPREAD := 0.9
const EDGE := 2.0
## ความทนของประตูตามเลเวล เทียบกับแรงโจมตีของผู้บุกรุก (Foe.DAMAGE) ช่องแรกไม่ใช้
const STRENGTH: Array[float] = [0.0, 14.0, 22.0, 34.0]
## ยักษ์พังประตูเก่งกว่าตีคน
const BASH: Dictionary[Foe.Kind, float] = {Foe.Kind.OGRE: 3.5}
## หอคอยสังเกตมองไกลเท่านี้ (ช่อง) ไกลกว่าหอยาม และเปิดหมอกรอบหอ
const LOOK_SIGHT := 26.0
const LOOK_REVEAL := 18
## หอธนูตามเลเวล
const BOW_REACH := 13.0
const BOW_TIME := 1.8
const BOW_DAMAGE: Array[float] = [0.0, 0.16, 0.20, 0.25]
## ซ่อมประตูที่พังหมดใช้ไม้และแรงงานเท่านี้ เสียหายน้อยก็ใช้น้อยลง
const MEND_WOOD := 12.0
const MEND_LABOR := 60.0
## ครึ่งความกว้างของปลายกำแพงที่เป็นหอ หน่วยเป็นช่อง
const LOOK_HALF := 0.55
const ARCHER_HALF := 0.8

## ความแข็งแรงที่เหลือของประตู 0 ถึง 1
var gate := 1.0
## งานล่าสุดที่กำแพงคือการซ่อม ไม่ใช่การสร้างหรือเปลี่ยนเลเวล
var was_mended := false
var _shown := Gate.OPEN
var _is_mending := false
## หมายเลขกำแพงที่เปิดหมอกรอบหอคอยแล้ว
var _lit := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.walls = self
	sim.battle.walls = self
	sim.construction.finished.connect(_on_finished)


## กำแพงที่สร้างเสร็จแล้ว รวมตอนกำลังเปลี่ยนเลเวลหรือซ่อม null ถ้ายังไม่มี
func wall() -> Building:
	var found := _sim.town.rampart()
	return found if found and found.is_open() else null


## ประตูยังกันได้
func is_standing() -> bool:
	return gate > 0.0 and wall() != null


func gate_state() -> Gate:
	return Gate.BROKEN if gate <= 0.0 else Gate.SHUT if not _sim.raids.is_calm() and _sim.raids.is_sighted else Gate.OPEN


## จุดในกรอบของกำแพง x ไปทางหอธนู y ออกนอกเมือง
static func inside(building: Building, point: Vector2) -> Vector2:
	return Plot.inside(point, building.spot, building.heading)


static func place_of(building: Building, at: Vector2) -> Vector2:
	return building.spot + Plot.side_of(building.heading) * at.x + Plot.front_of(building.heading) * at.y


static func lookout_of(building: Building) -> Vector2:
	return place_of(building, Vector2(-building.front().x / 2.0 + LOOK_HALF, 0.0))


static func archers_of(building: Building) -> Vector2:
	return place_of(building, Vector2(building.front().x / 2.0 - ARCHER_HALF, 0.0))


## จุดนี้อยู่ด้านนอกกำแพงในแนวที่กำแพงบังอยู่
func faces(point: Vector2) -> bool:
	var building := wall()
	if building == null:
		return false
	var at := inside(building, point)
	return at.y > 0.0 and absf(at.x) <= building.front().x / 2.0 + EDGE + at.y * SPREAD


## ผู้บุกรุกตัวนี้ยังติดอยู่หน้าประตู หัวขโมยปีนเข้าไปเงียบๆ
func holds(enemy: Foe) -> bool:
	return is_standing() and enemy.kind != Foe.Kind.THIEF and enemy.mode != Foe.Mode.LEAVING and faces(enemy.position)


## ช่องหน้าประตูที่ผู้บุกรุกยืนทุบ แต่ละตัวได้คนละช่อง NOWHERE ถ้าไปไม่ถึง
func strike_spot(enemy: Foe) -> Vector2i:
	var building := wall()
	var spots: Array[Vector2i] = []
	for cell in Plot.cells_of(place_of(building, Vector2(0.0, building.front().y / 2.0 + 0.9)), Vector2(4.0, 1.6), building.heading):
		if inside(building, cell).y > building.front().y / 2.0 and _sim.pathfinder.is_walkable(cell) and _sim.pathfinder.is_reachable(enemy.cell(), cell):
			spots.append(cell)
	return spots[enemy.id % spots.size()] if spots else Town.NOWHERE


## เรียกโดย Raids เมื่อผู้บุกรุกทุบประตูหนึ่งครั้ง
func hit(enemy: Foe, force: float) -> void:
	gate = maxf(gate - Foe.DAMAGE[enemy.kind] * BASH.get(enemy.kind, 1.0) * force / STRENGTH[wall().level], 0.0)
	gate_struck.emit(enemy)
	if gate <= 0.0:
		gate_fell.emit()
	_show()


func tick(now: int) -> void:
	if now % CHECK_TICKS != 0:
		return
	var building := wall()
	if building == null:
		# รื้อกำแพงแล้วสร้างใหม่ ประตูใหม่แข็งแรงเต็มที่
		if _sim.town.rampart() == null:
			gate = 1.0
		return
	if _lit != building.id:
		_lit = building.id
		if _sim.fog.enabled:
			_sim.fog.open_at({Vector2i(lookout_of(building).round()): LOOK_REVEAL} as Dictionary[Vector2i, int])
	_show()
	if gate < 1.0 and _sim.raids.is_calm() and building.is_done():
		_mend(building)
	_watch(building)


## ฝูงที่มาพักในระยะมองของหอคอย รู้ทันทีไม่ต้องรอคนเดินไปเจอ ฝูงในหมอกยังต้องรอคนสำรวจ
func _watch(building: Building) -> void:
	var top := lookout_of(building)
	for pack in _sim.packs.packs:
		if not pack.seen and top.distance_to(pack.spot) <= LOOK_SIGHT and not _sim.fog.is_hidden(pack.spot):
			var who := _keeper(top)
			if who:
				_sim.packs.report(pack.id, who)


## คนที่อยู่ใกล้หอที่สุดเป็นคนบอกข่าว
func _keeper(top: Vector2) -> Villager:
	var best: Villager = null
	for who in _sim.villagers:
		if who.task != Villager.Task.DOWN and (best == null or top.distance_squared_to(who.position) < top.distance_squared_to(best.position)):
			best = who
	return best


## หอคอยสังเกตเห็นจุดนี้ไหม
func sees(point: Vector2) -> bool:
	var building := wall()
	return building != null and lookout_of(building).distance_to(point) <= LOOK_SIGHT


func mend_cost() -> Dictionary[int, int]:
	return {Goods.Kind.WOOD: ceili(MEND_WOOD * (1.0 - gate))} as Dictionary[int, int]


func _mend(building: Building) -> void:
	var cost := mend_cost()
	if not _sim.gather_for(cost).is_empty():
		return
	_is_mending = true
	_sim.town.start_mending(building, cost, MEND_LABOR * (1.0 - gate))
	_sim.call_builders()


func _on_finished(building: Building) -> void:
	if building.type != BuildingTypes.RAMPART:
		return
	was_mended = _is_mending
	_is_mending = false
	# เลเวลใหม่ได้ประตูใหม่ด้วย
	gate = 1.0
	_show()
	if was_mended:
		mended.emit()


func _show() -> void:
	var state := gate_state()
	if state != _shown or gate < 1.0:
		_shown = state
		changed.emit()


func to_data() -> Dictionary:
	return {"gate": gate, "lit": _lit, "is_mending": _is_mending}


func load_data(data: Dictionary) -> void:
	gate = data.get("gate", 1.0)
	_lit = data.get("lit", 0)
	_is_mending = data.get("is_mending", false)
	_shown = gate_state()
