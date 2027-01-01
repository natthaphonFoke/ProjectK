class_name Pathfinder
extends RefCounted
## หาเส้นทางบนแผนที่ อ้อมน้ำและอาคาร และเลือกถนนเมื่อเร็วกว่า

## เวลาเดินผ่านหนึ่งช่องเทียบกับถนน ห้ามมีค่าต่ำกว่า 1 ไม่อย่างนั้น A* จะไม่ได้ทางที่เร็วที่สุด
const ROAD_COST := 1.0
## เดินอ้อมกองไฟและของตกแต่ง เว้นแต่ไม่มีทางอื่น
const YARD_COST := 4.0
const IN_TOWN_TRIES := 400
const STAIRS_COST := 1.6
const TERRAIN_COSTS: Dictionary[int, float] = {
	WorldMap.Terrain.GRASS: 1.6,
	WorldMap.Terrain.FOREST: 2.5,
	WorldMap.Terrain.ROCK: 2.5,
	WorldMap.Terrain.SLOPE: 2.0,
}
## รอยเท้าที่คนเดินซ้ำจนเป็นดิน เดินง่ายกว่าหญ้าแต่สู้ถนนไม่ได้
const TRAIL_COST := 1.35
## ถนนหินเดินเร็วกว่าทางไม้ และทางดินช้ากว่าเล็กน้อย ใช้เมื่อ feels_ways เปิด ทางไม้เท่ากับ ROAD_COST เสมอ
const STONE_COST := 0.85
const DIRT_COST := 1.15
## ว่ายน้ำหรือปีนออกจากที่ที่ปกติเดินไม่ได้
const BARRIER_COST := 2.5

## ผิวทางต่างกันเดินเร็วไม่เท่ากัน ปิดในเมืองทดสอบ เปิดในเกมจริง
var feels_ways := false:
	set(on):
		if on != feels_ways:
			feels_ways = on
			forget()
## เดินลัดที่โล่งได้ทุกมุมและเลี้ยวโค้ง ไม่ตามช่อง รั้วกั้นคนจริง ปิดในเมืองทดสอบ เปิดในเกมจริง
var walks_free := false:
	set(on):
		if on != walks_free:
			walks_free = on
			forget()
## รั้วที่ล้อมครบวงเปิดประตูให้เองช่องหนึ่ง ไม่มีใครถูกขังในรั้ว
var gates: Dictionary[Vector2i, bool] = {}
## ตัวคนกว้างข้างละเท่านี้ มองทางลัดไกลสุดเท่านี้ และดูทีละช่วงเท่านี้
const BODY := 0.3
const SIGHT := 7.0
const LOOK_STEP := 0.3
var _fences: Dictionary[Vector2i, bool] = {}
var _grid := AStarGrid2D.new()
## หมายเลขพื้นที่ที่เดินถึงกันได้ ใช้ตอบว่าไปถึงไหมโดยไม่ต้องหาเส้นทาง
var _area_of: Dictionary[Vector2i, int] = {}
## พื้นที่ใหญ่ที่สุดที่ติดศาลากลาง คนที่อยู่นอกนี้คือถูกล้อมไว้
var _main_area := 0
var _area_size: Dictionary[int, int] = {}
## โลกใบใหญ่ที่ยังไม่มีคนเดินไม่ต้องคิดทางเดิน ตื่นเมื่อคนแรกมาถึง (Simulation.welcome_stranger)
var is_asleep := false
## ช่องที่เมืองใช้เมื่อคิดครั้งก่อน
var _used: Array[Vector2i] = []


func _init(town: Town) -> void:
	_grid.region = Rect2i(Vector2i.ZERO, town.world.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	is_asleep = town.world.is_vast()
	rebuild(town)


## เรียกหลังเปลี่ยนแผนที่ทั้งแผ่น ครั้งต่อไปจะคิดใหม่ทุกช่อง
func forget() -> void:
	_area_of.clear()


## ที่ดินช่องเหล่านี้เปลี่ยน rebuild ครั้งต่อไปดูช่องเหล่านี้กับช่องติดกันใหม่ด้วย
func look_again(cells: Array[Vector2i]) -> void:
	for cell in cells:
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
			if _grid.region.has_point(near):
				_used.append(near)


## คิดใหม่เฉพาะช่องที่เมืองใช้อยู่ตอนนี้หรือเคยใช้ครั้งก่อน พื้นที่เปลี่ยนเองผ่าน refresh_cost แล้ว
func rebuild(town: Town) -> void:
	if is_asleep:
		return
	var fences: Dictionary[Vector2i, bool] = {}
	if walks_free:
		for cell in town.decor_cells():
			if town.decor_at(cell) in Decor.FENCES and not town.has_road(cell):
				fences[cell] = true
	var is_moved := _area_of.is_empty() or fences != _fences
	var world := town.world
	var cells: Array[Vector2i] = Town.cells_in(_grid.region) if _area_of.is_empty() else _used
	_used = town.used_cells()
	if not _area_of.is_empty():
		cells.append_array(_used)
	_fences = fences
	for cell in cells:
		var terrain := world.terrain_at(cell)
		var solid := (world.is_barrier(cell) and not town.is_crossed(cell)) or (town.building_at(cell) != null and not town.is_wooded_cell(cell) and not town.is_arena_floor(cell)) or (fences.has(cell) and not gates.has(cell))
		if solid != _grid.is_point_solid(cell):
			_grid.set_point_solid(cell, solid)
			is_moved = true
		# ช่องที่กั้นก็ต้องมีค่า คนที่เบียดออกจากวงล้อมเดินผ่านช่องพวกนี้
		_grid.set_point_weight_scale(cell, _weight(STAIRS_COST if terrain == WorldMap.Terrain.CLIFF and not town.has_ramps else road_cost(town, cell) if town.is_crossed(cell) else _ground_cost(town, cell)))
	for cell in town.decor_cells():
		_grid.set_point_weight_scale(cell, _weight(YARD_COST))
	for cell in town.street_things():
		_grid.set_point_weight_scale(cell, _weight(YARD_COST))
	for yard in town.yards:
		_grid.set_point_weight_scale(yard.cell, _weight(YARD_COST))
	for cell in town.courts().in_the_way():
		_grid.set_point_weight_scale(cell, _weight(YARD_COST))
	# ถนนบนพื้นดินไม่กั้นทาง พื้นที่ที่เดินถึงกันจึงเหมือนเดิม
	if is_moved:
		_label_areas()
		if fences or gates:
			_open_gates(town, fences)
	_main_area = 0
	var largest := 0
	for cell in town.hall_cells():
		var area: int = _area_of.get(cell, 0)
		if area > 0 and area != _main_area and _area_size[area] > largest:
			_main_area = area
			largest = _area_size[area]


## ที่ในรั้วที่ออกไปไหนไม่ได้ เปิดรั้วช่องที่ใกล้ศาลากลางที่สุดเป็นประตู
func _open_gates(town: Town, fences: Dictionary[Vector2i, bool]) -> void:
	for cell: Vector2i in gates:
		if fences.has(cell):
			_grid.set_point_solid(cell, true)
	gates.clear()
	_label_areas()
	var closed: Array[Vector2i] = fences.keys()
	var heart := Vector2(town.world.heart)
	closed.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var far_a := heart.distance_squared_to(a)
		var far_b := heart.distance_squared_to(b)
		return far_a < far_b if far_a != far_b else a < b)
	# พื้นที่ที่ต่อถึงกันผ่านประตูแล้ว
	var joined: Dictionary[int, int] = {}
	for cell in closed:
		var sides: Dictionary[int, bool] = {}
		for step in Town.NEIGHBORS:
			var area: int = _area_of.get(cell + step, 0)
			while joined.has(area):
				area = joined[area]
			if area > 0:
				sides[area] = true
		if sides.size() > 1:
			var first: int = sides.keys()[0]
			for area: int in sides.keys().slice(1):
				joined[area] = first
			gates[cell] = true
			_grid.set_point_solid(cell, false)
	if gates:
		_label_areas()


## เดินตรงจากจุดหนึ่งไปอีกจุดใช้เวลาเท่าไรเทียบกับถนน INF ถ้าตัวคนจะชนอาคาร รั้ว หรือน้ำ
func straight_cost(from: Vector2, to: Vector2) -> float:
	var far := from.distance_to(to)
	if far < 0.001:
		return 0.0
	var fwd := (to - from) / far
	var side := fwd.orthogonal() * BODY
	var steps := ceili(far / LOOK_STEP)
	var cost := 0.0
	var last := Vector2i.MIN
	var here := 0.0
	for i in steps + 1:
		var at := from + fwd * far * (float(i) / steps)
		if is_shut(at + side) or is_shut(at - side):
			return INF
		var cell := Vector2i(at.round())
		if cell != last:
			last = cell
			if _grid.is_point_solid(cell):
				return INF
			here = cost_at(cell)
		cost += here * (0.5 if i == 0 or i == steps else 1.0)
	return cost * far / steps


func is_shut(at: Vector2) -> bool:
	var cell := Vector2i(at.round())
	return not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell)


## ใช้เมื่อพื้นเปลี่ยนชนิดแต่ยังเดินได้เหมือนเดิม
func refresh_cost(town: Town, cell: Vector2i) -> void:
	_grid.set_point_weight_scale(cell,
		_weight(road_cost(town, cell) if town.has_road(cell) else _ground_cost(town, cell)))


## A* รับค่าต่ำสุดที่ 1 ผิวที่เร็วที่สุดจึงเป็น 1 แล้วที่เหลือขยายตาม
func _weight(cost: float) -> float:
	return cost / STONE_COST if feels_ways else cost


func way_cost(way: Streets.Way) -> float:
	if not feels_ways:
		return ROAD_COST
	return STONE_COST if Streets.look_of(way) == Streets.Way.COBBLE else DIRT_COST if way == Streets.Way.PATH else ROAD_COST


func road_cost(town: Town, cell: Vector2i) -> float:
	return way_cost(town.way_of(cell)) if town.has_road(cell) and not town.is_water(cell) else ROAD_COST


static func _ground_cost(town: Town, cell: Vector2i) -> float:
	var cost: float = TERRAIN_COSTS.get(town.world.terrain_at(cell), BARRIER_COST)
	return minf(cost, TRAIL_COST) if town.trails.is_trodden(cell) else cost


## ช่องหญ้าที่เพิ่งเป็นรอยหรือรอยเพิ่งหาย ช่องที่มีของให้เดินอ้อมยังแพงเหมือนเดิม
func refresh_trails(town: Town, cells: Array[Vector2i]) -> void:
	for cell in cells:
		if town.is_soft(cell) and cost_at(cell) < YARD_COST:
			_grid.set_point_weight_scale(cell, _weight(_ground_cost(town, cell)))


func is_reachable(from: Vector2i, to: Vector2i) -> bool:
	return _area_of.has(from) and _area_of.get(to, -1) == _area_of[from]


## เดินไปมาระหว่างช่องนี้กับศาลากลางได้
func reaches_town(cell: Vector2i) -> bool:
	return _area_of.has(cell) and not is_cut_off(cell)


## ถูกอาคารล้อมจนเดินไปศาลากลางไม่ได้
func is_cut_off(cell: Vector2i) -> bool:
	return _main_area > 0 and _area_of.get(cell, _main_area) != _main_area


## ทางเบียดผ่านระหว่างอาคารออกไปที่ใกล้ที่สุด ถ้ามีน้ำกั้น (สะพานถูกรื้อ) ก็ว่ายน้ำ
func way_out(from: Vector2i, town: Town) -> Array[Vector2i]:
	var way := _way_out(from, town, false)
	return way if way else _way_out(from, town, true)


func _way_out(from: Vector2i, town: Town, swims: bool) -> Array[Vector2i]:
	var came: Dictionary[Vector2i, Vector2i] = {from: from}
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		if _area_of.get(cell, 0) == _main_area:
			var way: Array[Vector2i] = []
			while cell != from:
				way.append(cell)
				cell = came[cell]
			way.reverse()
			return way
		for step in Town.NEIGHBORS:
			var next := cell + step
			if not came.has(next) and _grid.is_in_boundsv(next) and (swims or not town.world.is_barrier(next) or town.is_crossed(next)):
				came[next] = cell
				queue.append(next)
	return []


func is_walkable(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func cost_at(cell: Vector2i) -> float:
	return _grid.get_point_weight_scale(cell) * (STONE_COST if feels_ways else 1.0)


## รวมช่องเริ่มและช่องจบ ว่างเปล่าถ้าไปไม่ถึง
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_walkable(from) or not is_walkable(to):
		return []
	return _grid.get_id_path(from, to)


## เปลี่ยนที่หมายระหว่างเดิน เริ่มจากช่องที่กำลังจะถึง จึงไม่เดินย้อนกลับทุกครั้งที่เปลี่ยนใจ
func redirect(path: Array[Vector2i], from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not path.is_empty():
		var next := find_path(path[0], to)
		if not next.is_empty():
			return next
	return find_path(from, to)


## ช่องเดินได้ที่ใกล้ที่สุดจำนวน count ช่อง เรียงจากใกล้ไปไกล
func nearest_walkable(center: Vector2i, count := 1) -> Array[Vector2i]:
	# ขยายวงไปจนพอ จะได้ไม่ต้องเรียงทั้งแผนที่
	var reach := 4
	var cells: Array[Vector2i] = []
	while cells.size() < count and reach < _grid.region.size.length() * 2.0:
		reach *= 2
		cells = Town.cells_in(Rect2i(center, Vector2i.ONE).grow(reach).intersection(_grid.region)).filter(func(cell: Vector2i) -> bool:
			return cell.distance_squared_to(center) <= reach * reach and is_walkable(cell))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := a.distance_squared_to(center)
		var db := b.distance_squared_to(center)
		return da < db if da != db else a < b)
	return cells.slice(0, count)


## ช่องใกล้จุดนี้ที่เดินถึงศาลากลางได้ จุดนั้นอาจกลายเป็นเนินที่ไม่มีบันไดหรืออยู่ในวงล้อม
func in_town(near: Vector2i) -> Vector2i:
	var first := nearest_walkable(near)[0]
	if not is_cut_off(first):
		return first
	for cell in nearest_walkable(near, IN_TOWN_TRIES):
		if not is_cut_off(cell):
			return cell
	return first


## เดินทแยงได้เฉพาะเมื่อสองข้างว่าง ดังนั้นไล่แค่สี่ทิศก็ครบ
func _label_areas() -> void:
	_area_of.clear()
	_area_size.clear()
	var area := 0
	for start in Town.cells_in(_grid.region):
		if _area_of.has(start) or _grid.is_point_solid(start):
			continue
		area += 1
		_area_of[start] = area
		_area_size[area] = 1
		var frontier: Array[Vector2i] = [start]
		while not frontier.is_empty():
			var cell: Vector2i = frontier.pop_back()
			for step in Town.NEIGHBORS:
				var next := cell + step
				if not _area_of.has(next) and is_walkable(next):
					_area_of[next] = area
					_area_size[area] += 1
					frontier.append(next)
