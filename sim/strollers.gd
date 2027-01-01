class_name Strollers
extends RefCounted
## คนของแปลงบ้าน (SimpleTown.has_strollers) บ้านละ PER_HOME คน เดินเล่นแถวบ้าน ตามทาง และแวะเข้าประตูโรงตัดไม้กับโรงหิน ยังไม่ทำงาน ไม่หิว ไม่เหนื่อย
## หาทางเองในกรอบเล็กรอบตัว ไม่ใช้ Pathfinder ของทั้งแผนที่ แผนที่ใหญ่จึงวางของได้ไม่ค้าง

const PER_HOME := 4
## คนใหม่ออกมาจากบ้านห่างกันกี่วินาที
const ARRIVAL_SECONDS := 0.6
## ช่องต่อวินาที
const PACE := 1.15
const PAUSE := Vector2(1.5, 6.0)
## ไปไกลจากบ้านได้กี่ช่อง และหาทางในกรอบกว้างข้างละเท่านี้รอบตัว
const ROAM := 9
const REACH := 12
const ROAD_CHANCE := 0.5
const VISIT_CHANCE := 0.3
## เดินง่ายบนทาง
const GRASS_COST := 1.6
## ตัวคนกว้างข้างละเท่านี้ (ช่อง) และดูทางลัดทีละเท่านี้
const BODY := 0.3
const LOOK_STEP := 0.25
## ด้านหน้าของแปลงตาม Building.facing
const FRONTS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]

var _sim: Simulation
var _until_arrival := 0.0
var _town_version := -1


func _init(sim: Simulation) -> void:
	_sim = sim


## คนที่ควรมีทั้งเมือง
func places() -> int:
	return mini(_homes().size() * PER_HOME, SimpleTown.MOST_PEOPLE)


func tick(delta: float) -> void:
	if _town_version != _sim.town.version:
		_town_version = _sim.town.version
		_see_off_homeless()
		_make_way()
	_until_arrival -= delta
	if _until_arrival <= 0.0:
		_until_arrival = ARRIVAL_SECONDS
		_welcome_next()
	for villager in _sim.villagers:
		villager.previous_position = villager.position
		if villager.is_walking():
			_step(villager, PACE * delta)
			continue
		villager.rest_time -= delta
		if villager.rest_time <= 0.0:
			villager.rest_time = _sim.random_between(PAUSE)
			_set_off(villager)


## ช่องหน้าประตูในแปลงของโรง คนเดินเข้ามาถึงช่องนี้ได้
static func gate_of(plot: Building) -> Vector2i:
	return Vector2i(plot.middle().round()) + FRONTS[plot.facing] * (plot.size / 2)


func is_open(cell: Vector2i) -> bool:
	var town := _sim.town
	if not _sim.world.in_bounds(cell):
		return false
	var building := town.building_at(cell)
	if building:
		return building.type in [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD] and cell == gate_of(building)
	if town.is_crossed(cell):
		return true
	return not _sim.world.is_barrier(cell) and _sim.world.terrain_at(cell) not in [WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK]


func _homes() -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.HOMESTEAD:
			found.append(building)
	return found


## บ้านที่สร้างก่อนเต็มก่อน เดินออกมาจากหน้าบ้าน
func _welcome_next() -> void:
	if _sim.villagers.size() >= SimpleTown.MOST_PEOPLE:
		return
	var living: Dictionary[int, int] = {}
	for villager in _sim.villagers:
		living[villager.home] = living.get(villager.home, 0) + 1
	for home in _homes():
		if living.get(home.id, 0) >= PER_HOME:
			continue
		var cell := _open_near(gate_of(home) + FRONTS[home.facing], 3)
		if cell != Town.NOWHERE:
			_sim.add_stroller(home, cell)
			return


## บ้านถูกรื้อ คนของบ้านนั้นไปด้วย
func _see_off_homeless() -> void:
	for villager: Villager in _sim.villagers.duplicate():
		var home: Building = _sim.town.buildings.get(villager.home)
		if home == null or home.type != BuildingTypes.HOMESTEAD:
			_sim.villagers.erase(villager)
			_sim.villager_left.emit(villager)


## ของใหม่วางทับที่ยืนอยู่ก็ขยับออกมา ทางที่กำลังเดินถูกขวางก็หยุดแล้วเลือกใหม่
func _make_way() -> void:
	for villager in _sim.villagers:
		if not is_open(villager.cell()):
			var cell := _open_near(villager.cell(), 5)
			if cell != Town.NOWHERE:
				villager.position = Vector2(cell)
				villager.previous_position = villager.position
			villager.path.clear()
		var from := villager.position
		for step in villager.path:
			if not _is_clear(from, Vector2(step)):
				villager.path.clear()
				break
			from = Vector2(step)


func _open_near(cell: Vector2i, reach: int) -> Vector2i:
	for ring in reach + 1:
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(ring)):
			if maxi(absi(near.x - cell.x), absi(near.y - cell.y)) == ring and is_open(near):
				return near
	return Town.NOWHERE


func _step(villager: Villager, far: float) -> void:
	while far > 0.0 and villager.is_walking():
		var goal := Vector2(villager.path[0])
		var gap := villager.position.distance_to(goal)
		villager.position = villager.position.move_toward(goal, far)
		far -= gap
		if far >= 0.0:
			villager.path.pop_front()


func _set_off(villager: Villager) -> void:
	var home: Building = _sim.town.buildings.get(villager.home)
	if home == null:
		return
	var goal := _pick_goal(Vector2i(home.middle().round()))
	if goal != Town.NOWHERE and goal != villager.cell():
		villager.path = _way(villager.cell(), goal)


func _pick_goal(middle: Vector2i) -> Vector2i:
	var around := Rect2i(middle, Vector2i.ONE).grow(ROAM)
	var roll := _sim.random_between(Vector2(0.0, 1.0))
	var goals: Array[Vector2i] = []
	if roll < VISIT_CHANCE:
		for building: Building in _sim.town.buildings.values():
			if building.type in [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD] and around.has_point(gate_of(building)):
				goals.append(gate_of(building))
	elif roll < VISIT_CHANCE + ROAD_CHANCE:
		goals = _sim.town.roads_in(around).filter(is_open)
	if not goals.is_empty():
		return goals[int(_sim.random_between(Vector2(0.0, goals.size() - 0.01)))]
	for i in 8:
		var cell := middle + Vector2i(roundi(_sim.random_between(Vector2(-ROAM, ROAM))), roundi(_sim.random_between(Vector2(-ROAM, ROAM))))
		if is_open(cell):
			return cell
	return Town.NOWHERE


## ทางเดินในกรอบรอบตัว เหลือเฉพาะจุดที่ต้องเลี้ยว ว่างถ้าไปไม่ถึง
func _way(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var area := Rect2i(from, Vector2i.ONE).grow(REACH)
	area = area.merge(Rect2i(to, Vector2i.ONE).grow(2))
	var grid := AStarGrid2D.new()
	grid.region = area
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in Town.cells_in(area):
		if not is_open(cell):
			grid.set_point_solid(cell)
		elif not _sim.town.has_road(cell):
			grid.set_point_weight_scale(cell, GRASS_COST)
	var turns: Array[Vector2i] = []
	if grid.is_point_solid(from) or grid.is_point_solid(to):
		return turns
	var cells := grid.get_id_path(from, to)
	var at := 0
	while at < cells.size() - 1:
		var next := at + 1
		# บนทางเดินตามทาง บนหญ้าตัดตรง
		while next + 1 < cells.size() and _sim.town.has_road(cells[next + 1]) == _sim.town.has_road(cells[at]) and _is_clear(Vector2(cells[at]), Vector2(cells[next + 1])):
			next += 1
		turns.append(cells[next])
		at = next
	return turns


func _is_clear(from: Vector2, to: Vector2) -> bool:
	var side := from.direction_to(to).orthogonal() * BODY
	var steps := maxi(ceili(from.distance_to(to) / LOOK_STEP), 1)
	for i in steps + 1:
		var spot := from.lerp(to, float(i) / steps)
		if not is_open(Vector2i((spot + side).round())) or not is_open(Vector2i((spot - side).round())):
			return false
	return true
