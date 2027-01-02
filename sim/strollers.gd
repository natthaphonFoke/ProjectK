class_name Strollers
extends RefCounted
## คนของแปลงบ้าน (SimpleTown.has_strollers) บ้านละ PER_HOME คน เดินเล่นแถวบ้าน ตามทาง และแวะเข้าประตูโรง งานของคนอยู่ที่ PlotCrew คนที่ไม่มีงานเดินเล่น ไม่หิว ไม่เหนื่อย
## หาทางเองในกรอบเล็กรอบตัว ไม่ใช้ Pathfinder ของทั้งแผนที่ แผนที่ใหญ่จึงวางของได้ไม่ค้าง

const PER_HOME := 4
## บ้านเลเวล 2 อยู่เพิ่มได้อีกกี่คน (T160)
const MORE_PER_TIER := 2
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
## แทรกผ่านป่าและกองหินได้เฉพาะคนที่ไปตัดต้นข้างในซึ่งไม่มีทางอื่น (T171) อ้อมได้ก็อ้อม
const THICKET_COST := 6.0
## ตัวคนกว้างข้างละเท่านี้ (ช่อง) และดูทางลัดทีละเท่านี้
const BODY := 0.3
const LOOK_STEP := 0.25
## ด้านหน้าของแปลงตาม Building.facing
const FRONTS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]

## งานของคน null คือเดินเล่นอย่างเดียว (SimpleTown.has_works)
var crew: PlotCrew
## ตลาดที่คนว่างแวะซื้อของ null คือไม่มีใครซื้ออะไร
var market: MarketVisits
var _sim: Simulation
var _until_arrival := 0.0
var _town_version := -1


func _init(sim: Simulation) -> void:
	_sim = sim


## ต้นไม้หรือหินเปลี่ยน คนที่ยืนอยู่ตรงที่ต้นไม้งอกต้องขยับ
func land_changed() -> void:
	_town_version = -1
	if crew:
		crew.forget()


## คนที่ควรมีทั้งเมือง
func places() -> int:
	var room := 0
	for home in _homes():
		room += places_at(home.tier)
	return mini(room, SimpleTown.MOST_PEOPLE)


## บ้านเลเวลนี้อยู่ได้กี่คน
static func places_at(tier: int) -> int:
	return PER_HOME + MORE_PER_TIER * tier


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
			_step(villager, (crew.pace_of(villager) if crew and PlotCrew.is_busy(villager) else PACE) * delta)
			continue
		if crew and crew.act(villager, delta):
			continue
		villager.rest_time -= delta
		if villager.rest_time <= 0.0:
			villager.rest_time = _sim.random_between(PAUSE)
			if crew and crew.start(villager):
				continue
			_set_off(villager)


## ช่องหน้าประตูในแปลงของโรง คนเดินเข้ามาถึงช่องนี้ได้ แปลงกว้างเลขคู่ประตูอยู่ระหว่างสองช่อง ได้ช่องแรก
static func gate_of(plot: Building) -> Vector2i:
	return gates_of(plot)[0]


## front คือด้านไหนของแปลง ไม่ใส่คือด้านหน้า
static func gates_of(plot: Building, front := Vector2i.ZERO) -> Array[Vector2i]:
	if front == Vector2i.ZERO:
		front = FRONTS[plot.facing]
	var across := Vector2(absi(front.y), absi(front.x)) * 0.5 * float(1 - plot.size % 2)
	var middle := plot.middle() + Vector2(front) * (plot.size - 1) / 2.0
	var found: Array[Vector2i] = [Vector2i((middle - across).round())]
	if across:
		found.append(Vector2i((middle + across).round()))
	return found


## ด้านที่มีทางเข้า ตลาดกับศาลากลางเข้าได้ทุกด้าน
static func sides_of(plot: Building) -> Array[Vector2i]:
	if plot.type in BuildingTypes.OPEN_PLOTS:
		return FRONTS
	return [FRONTS[plot.facing]]


## ประตูที่เดินเข้าได้และใกล้ตัวที่สุด NOWHERE ถ้าทุกด้านถูกขวาง
func nearest_gate(plot: Building, from: Vector2) -> Vector2i:
	var best := Town.NOWHERE
	for front in sides_of(plot):
		var gate := gates_of(plot, front)[0]
		if is_reachable(plot, front) and (best == Town.NOWHERE or from.distance_squared_to(gate) < from.distance_squared_to(best)):
			best = gate
	return best


## แปลงที่คนเดินเข้าประตูไปได้
static func is_workplace(building: Building) -> bool:
	return building != null and building.type in [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD, BuildingTypes.WAREHOUSE, BuildingTypes.MARKET_SQUARE, BuildingTypes.MEETING_HALL, BuildingTypes.ORE_MINE]


## คนยืนตรงไหนของช่องนี้ ปกติคือกลางช่อง ที่ประตูกว้างสองช่องและหน้าประตูคือตรงกลางระหว่างสองช่อง จะได้ไม่ชนเสา
func spot_of(cell: Vector2i) -> Vector2:
	var town := _sim.town
	var inside := town.building_at(cell)
	if is_workplace(inside) and not inside.awaits_ground:
		var spot := Yards.spot_at(inside, cell)
		if spot:
			return spot.at
		for front in sides_of(inside):
			if cell in gates_of(inside, front):
				return _between(inside, front)
		return Vector2(cell)
	for front in FRONTS:
		var plot := town.building_at(cell - front)
		if is_workplace(plot) and front in sides_of(plot) and cell - front in gates_of(plot, front) and is_reachable(plot, front):
			return _between(plot, front) + Vector2(front)
	return Vector2(cell)


static func _between(plot: Building, front: Vector2i) -> Vector2:
	var gates := gates_of(plot, front)
	return (Vector2(gates[0]) + Vector2(gates[-1])) / 2.0


## หน้าประตูว่างทั้งสองช่อง เดินเข้าตรงกลางได้
func is_reachable(plot: Building, front := Vector2i.ZERO) -> bool:
	var out := front if front else FRONTS[plot.facing]
	return gates_of(plot, out).all(func(gate: Vector2i) -> bool: return is_open(gate + out))


func is_open(cell: Vector2i) -> bool:
	var town := _sim.town
	if not _sim.world.in_bounds(cell):
		return false
	var building := town.building_at(cell)
	# ที่ก่อสร้างที่ยังมีต้นไม้ เดินเข้าไปตัดต้นข้างในได้
	if building and not building.awaits_ground:
		return is_workplace(building) and building.is_open() and sides_of(building).any(func(front: Vector2i) -> bool: return cell in gates_of(building, front))
	if town.is_crossed(cell):
		return true
	return not _sim.world.is_barrier(cell) and _sim.world.terrain_at(cell) not in [WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK]


## ช่องที่แทรกตัวผ่านได้ นับป่ากับหินด้วย
func is_passable(cell: Vector2i) -> bool:
	if is_open(cell):
		return true
	var building := _sim.town.building_at(cell) if _sim.world.in_bounds(cell) else null
	return _sim.world.in_bounds(cell) and (building == null or building.awaits_ground) and _sim.town.can_clear(cell)


func _homes() -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.HOMESTEAD and building.is_open():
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
		if living.get(home.id, 0) >= places_at(home.tier):
			continue
		var cell := open_near(gate_of(home) + FRONTS[home.facing], 3)
		if cell != Town.NOWHERE:
			_sim.add_stroller(home, cell)
			# ออกเดินเลย คนถัดไปจะได้ไม่ออกมายืนทับ
			_sim.villagers[-1].rest_time = 0.0
			return


## บ้านถูกรื้อ คนของบ้านนั้นไปด้วย คนเริ่มเกมพักที่ศาลากลาง
func _see_off_homeless() -> void:
	for villager: Villager in _sim.villagers.duplicate():
		var home: Building = _sim.town.buildings.get(villager.home)
		if home == null or home.type not in [BuildingTypes.HOMESTEAD, BuildingTypes.MEETING_HALL]:
			_sim.villagers.erase(villager)
			_sim.villager_left.emit(villager)


## บ้านย้ายไปแล้ว คนที่ว่างและอยู่ไกลหรือเดินไปไม่ถึงไปโผล่หน้าบ้านใหม่ ที่เหลือเดินกลับเอง คนที่ทำงานอยู่ทำต่อ
func follow_home(home: Building) -> void:
	var door := gate_of(home) + FRONTS[home.facing]
	var spots := Town.cells_in(Rect2i(door, Vector2i.ONE).grow(4)).filter(func(cell: Vector2i) -> bool: return is_open(cell) and _sim.town.building_at(cell) == null)
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.distance_squared_to(door) < b.distance_squared_to(door))
	for villager in _sim.villagers:
		if villager.home != home.id or spots.is_empty() or PlotCrew.is_busy(villager):
			continue
		var is_near: bool = villager.position.distance_to(door) <= REACH and (villager.cell() == spots[0] or not _way(villager.cell(), spots[0]).is_empty())
		if is_near:
			continue
		villager.position = spot_of(spots.pop_front())
		villager.previous_position = villager.position
		villager.path.clear()
		villager.rest_time = _sim.random_between(PAUSE)


## ของใหม่วางทับที่ยืนอยู่ก็ขยับออกมา ทางที่กำลังเดินถูกขวางก็หยุดแล้วเลือกใหม่
func _make_way() -> void:
	for villager in _sim.villagers:
		if is_in_yard(villager):
			continue
		if not is_passable(villager.cell()):
			var cell := open_near(villager.cell(), 5)
			if cell == Town.NOWHERE:
				cell = open_near(villager.cell(), 5, is_passable)
			if cell != Town.NOWHERE:
				villager.position = spot_of(cell)
				villager.previous_position = villager.position
			villager.path.clear()
		var from := villager.position
		for step in villager.path:
			if not _spot_in(step) and not _is_clear(from, spot_of(step), is_passable if from.distance_to(step) < 1.6 else is_open):
				villager.path.clear()
				break
			from = spot_of(step)


func _spot_in(cell: Vector2i) -> Yards.Spot:
	return Yards.spot_at(_sim.town.building_at(cell), cell)


## อยู่ในลาน (T169): ยืนที่จุดของลานนี้ หรือกำลังเดินเข้าออกระหว่างจุดกับประตู ลานเปลี่ยนเลเวลแล้วจุดเดิมหายไปจึงไม่นับ
func is_in_yard(villager: Villager) -> bool:
	var plot := _sim.town.building_at(villager.cell())
	if plot == null or not plot.is_open() or not Yards.SPOTS.has(plot.type):
		return false
	if not villager.is_walking():
		return _spot_in(villager.cell()) != null
	# ก้าวถัดไปเป็นจุดในลาน หรือเป็นประตูของลานนี้
	var step := villager.path[0]
	return _spot_in(step) != null or _sim.town.building_at(step) == plot and is_open(step)


## จุดยืนว่างที่ทำงานอย่างหนึ่งในนี้ได้ และเดินเข้าประตูของจุดนั้นได้ ใกล้ตัวก่อนหรือสุ่ม NOWHERE ถ้าไม่มี
func free_spot(plot: Building, works: Array[Yards.Work], villager: Villager, is_nearest := false) -> Vector2i:
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _sim.villagers:
		if other != villager:
			taken[other.path[-1] if other.is_walking() else other.cell()] = true
	var open := Yards.spots_of(plot).filter(func(spot: Yards.Spot) -> bool: return spot.work in works and not taken.has(spot.cell) and is_reachable(plot, spot.front))
	if open.is_empty():
		return Town.NOWHERE
	if is_nearest:
		open.sort_custom(func(a: Yards.Spot, b: Yards.Spot) -> bool: return villager.position.distance_squared_to(a.at) < villager.position.distance_squared_to(b.at))
		return (open[0] as Yards.Spot).cell
	return (open[int(_sim.random_between(Vector2(0.0, open.size() - 0.01)))] as Yards.Spot).cell


func open_near(cell: Vector2i, reach: int, fits := is_open) -> Vector2i:
	for ring in reach + 1:
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(ring)):
			if maxi(absi(near.x - cell.x), absi(near.y - cell.y)) == ring and fits.call(near):
				return near
	return Town.NOWHERE


## เดินไปช่องนี้ คืน false ถ้าไปไม่ถึง อยู่ตรงนั้นแล้วก็นับว่าถึง is_wading คือแทรกผ่านป่าไปได้
func walk_to(villager: Villager, goal: Vector2i, is_wading := false) -> bool:
	var from := villager.cell()
	if goal != from and villager.is_walking() and not is_open(from) and is_in_yard(villager):
		# ยังเดินไม่ถึงประตูหรือจุดยืนในลาน เดินให้ถึงก่อนแล้วค่อยเลี้ยว
		var next := villager.path[0]
		var on := [] as Array[Vector2i] if next == goal else _way(next, goal)
		if next == goal or not on.is_empty():
			on.push_front(next)
		villager.path = on
		return villager.is_walking()
	villager.path = [] as Array[Vector2i] if goal == from else _way(from, goal, is_wading)
	return goal == villager.cell() or villager.is_walking()


func _step(villager: Villager, far: float) -> void:
	while far > 0.0 and villager.is_walking():
		var goal := spot_of(villager.path[0])
		var gap := villager.position.distance_to(goal)
		villager.position = villager.position.move_toward(goal, far)
		far -= gap
		if far >= 0.0:
			villager.path.pop_front()
	if market and not villager.is_walking():
		market.arrived(villager)


func _set_off(villager: Villager) -> void:
	var home: Building = _sim.town.buildings.get(villager.home)
	if home == null:
		return
	var stall := market.goal_for(villager) if market else Town.NOWHERE
	if stall != Town.NOWHERE and walk_to(villager, stall) and villager.is_walking():
		return
	var goal := _pick_goal(Vector2i(home.middle().round()), _stood_on(villager))
	if goal != Town.NOWHERE and goal != villager.cell():
		villager.path = _way(villager.cell(), goal)
	if villager.is_walking():
		return
	# ตัดไม้เสร็จแล้วอยู่ในที่โล่งที่ป่าล้อมไว้ แทรกกลับออกมาหน้าบ้าน
	var door := gate_of(home) + FRONTS[home.facing]
	if door != villager.cell() and is_open(door) and _way(villager.cell(), door).is_empty():
		villager.path = _way(villager.cell(), door, true)


## จุดที่คนอื่นยืนอยู่หรือกำลังเดินไป จะได้ไม่ไปยืนซ้อนกัน
func _stood_on(villager: Villager) -> Dictionary[Vector2, bool]:
	var taken: Dictionary[Vector2, bool] = {}
	for other in _sim.villagers:
		if other != villager:
			taken[spot_of(other.path[-1]) if other.is_walking() else other.position] = true
	return taken


func _pick_goal(middle: Vector2i, taken: Dictionary[Vector2, bool]) -> Vector2i:
	var around := Rect2i(middle, Vector2i.ONE).grow(ROAM)
	var roll := _sim.random_between(Vector2(0.0, 1.0))
	var goals: Array[Vector2i] = []
	if roll < VISIT_CHANCE:
		for building: Building in _sim.town.buildings.values():
			if not is_workplace(building) or not building.is_open():
				continue
			for front in sides_of(building):
				var gate := gates_of(building, front)[0]
				if around.has_point(gate) and is_reachable(building, front):
					goals.append(gate)
	elif roll < VISIT_CHANCE + ROAD_CHANCE:
		goals = _sim.town.roads_in(around).filter(is_open)
	goals = goals.filter(func(cell: Vector2i) -> bool: return not taken.has(spot_of(cell)))
	if not goals.is_empty():
		return goals[int(_sim.random_between(Vector2(0.0, goals.size() - 0.01)))]
	for i in 8:
		var cell := middle + Vector2i(roundi(_sim.random_between(Vector2(-ROAM, ROAM))), roundi(_sim.random_between(Vector2(-ROAM, ROAM))))
		if is_open(cell) and _sim.town.building_at(cell) == null and not taken.has(spot_of(cell)):
			return cell
	return Town.NOWHERE


## ทางเดินไปช่องนี้ ว่างถ้าไปไม่ถึง อยู่ในลานก็ออกทางประตูของจุดนั้นก่อน ไปจุดในลานก็เข้าทางประตูของจุดนั้น
func _way(from: Vector2i, to: Vector2i, is_wading := false) -> Array[Vector2i]:
	var start := _spot_in(from)
	var end := _spot_in(to)
	var out := gates_of(_sim.town.building_at(from), start.front)[0] if start else from
	var into := gates_of(_sim.town.building_at(to), end.front)[0] if end else to
	var way: Array[Vector2i] = []
	if out != into:
		way = _way_outside(out, into, is_wading)
		if way.is_empty():
			return way
	if start:
		way.push_front(out)
	if end:
		way.append(to)
	return way


## ทางเดินในกรอบรอบตัว เหลือเฉพาะจุดที่ต้องเลี้ยว ว่างถ้าไปไม่ถึง คนที่ยืนอยู่ในป่าแล้วแทรกออกมาได้เสมอ
func _way_outside(from: Vector2i, to: Vector2i, is_wading := false) -> Array[Vector2i]:
	is_wading = is_wading or not is_open(from)
	var area := Rect2i(from, Vector2i.ONE).grow(REACH)
	area = area.merge(Rect2i(to, Vector2i.ONE).grow(2))
	var grid := AStarGrid2D.new()
	grid.region = area
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in Town.cells_in(area):
		if not is_open(cell):
			if is_wading and is_passable(cell):
				grid.set_point_weight_scale(cell, THICKET_COST)
			else:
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
		# บนทางเดินตามทาง บนหญ้าตัดตรง เข้าออกประตูโรงตรงๆ ไม่เฉียงชนเสา
		while next + 1 < cells.size() and _sim.town.building_at(cells[at]) == null and _sim.town.building_at(cells[next + 1]) == null and _sim.town.has_road(cells[next + 1]) == _sim.town.has_road(cells[at]) and _is_clear(spot_of(cells[at]), spot_of(cells[next + 1])):
			next += 1
		turns.append(cells[next])
		at = next
	return turns


func _is_clear(from: Vector2, to: Vector2, fits := is_open) -> bool:
	var side := from.direction_to(to).orthogonal() * BODY
	var steps := maxi(ceili(from.distance_to(to) / LOOK_STEP), 1)
	for i in steps + 1:
		var spot := from.lerp(to, float(i) / steps)
		if not fits.call(Vector2i((spot + side).round())) or not fits.call(Vector2i((spot - side).round())):
			return false
	return true
