class_name PavingView
extends Node3D
## หญ้าสองข้างทางทุกแบบ และกระดานของทางไม้ ทางที่ทับหรือชิดกันเป็นทางเดียว หญ้าอยู่เฉพาะขอบนอก
## ทางดินมีขอบหญ้านูนกับหญ้ากลางทาง (DirtTurf)
## หน้าทางดินกับทางหินวาดใน ground.gdshader

const SEEN := 260.0
## ไกลกว่านี้ใบหญ้าริมทางดินเล็กกว่าจุดบนจอ เห็นแค่ขอบนูน
const BLADES_SEEN := 110.0
## ครึ่งความกว้างของดินที่ต่อไปหาทางแบบอื่น (ช่อง)
const JOINT := 0.36
## หญ้าริมทาง: ร่นจากขอบเส้นเข้ามา กระจายออกไป ระยะระหว่างกอ (ช่อง) และความสูง (เมตร)
const VERGE_IN := 0.04
const VERGE_OUT := Vector2(0.0, 0.12)
const VERGE_STEP := Vector2(0.07, 0.15)
const VERGE_HIGH := Vector2(0.15, 0.34)
const VERGE_DEEP := Color(0.42, 1.02, 0.22)
const VERGE_LIGHT := Color(0.70, 1.42, 0.30)

var _sim: Simulation
var _entrances: Entrances
var _patches: Dictionary[String, MeshInstance3D] = {}
## บันไดของแต่ละผืน
var _flights: Dictionary[String, Array] = {}
## ผืนที่แต่ละเส้นอยู่
var _patch_at: Dictionary[RoadLine, MeshInstance3D] = {}
## เวลาปูต่อเฟรม (ไมโครวินาที) เมื่อ is_patient ที่เหลือรอใน _jobs
const PAVE_TIME := 4000
var is_patient := false
var _jobs: Array[Array] = []
## ผืนที่กำลังปูค้างข้ามเฟรม
var _running := ""
var _clock := WorkClock.new()
var _wanted: Dictionary[String, bool] = {}
var _grid_lines: Array[RoadLine] = []
var _grid_key := 0
## ช่องของทางไม้
var _boards: Dictionary[Vector2i, bool] = {}
## ช่องของทางไม้ที่ซ่อนไว้ (BridgesView.cover)
var covered: Dictionary[Vector2i, bool] = {}


func setup(sim: Simulation) -> void:
	_sim = sim
	_entrances = Entrances.new(sim.town)


func clear() -> void:
	for patch: MeshInstance3D in _patches.values():
		if patch:
			patch.queue_free()
	_patches.clear()
	_flights.clear()
	Grid3D.flights.clear()


## เรียกเมื่อเมืองเปลี่ยน ปูใหม่เฉพาะผืนที่เส้น ของข้างๆ หรือทางที่ทับเปลี่ยน
func refresh() -> void:
	_jobs.clear()
	var all := _old_lines() + _sim.town.lines + _entrances.lines()
	var wanted: Dictionary[String, bool] = {}
	_patch_at.clear()
	# ปูทีละเส้น เว้นตรงที่เส้นอื่นทับ ลากทางใหม่จึงปูใหม่แค่เส้นที่แตะกัน
	for i in all.size():
		var line := all[i]
		if _is_dirt(line):
			_refresh_dirt(line, all, wanted)
			continue
		if _sim.town.is_simple and StreetPaint.is_street(line.way):
			_refresh_street(line, wanted)
			continue
		var over: Array[RoadLine] = []
		for k in all.size():
			if _shares_edge(line, all[k]) or all[k].way != line.way and k > i and all[k].box.intersects(line.box):
				over.append(all[k])
		var group: Array[RoadLine] = [line]
		var key := str(_name_of(line), over.map(_name_of), _blocks_in(line.box, group), _ground_under(line.points))
		wanted[key] = true
		_order(key, line, func(_c: WorkClock) -> MeshInstance3D: return _pave(PathArea.new(group, over)))
	var boards := _boards
	if not covered.is_empty():
		boards = _boards.duplicate()
		for cell in covered:
			boards.erase(cell)
	for piece in Boardwalk.pieces_of(boards, _sim.town.road_shape(), _sim.town.has_road):
		var key := "boards %d %d" % [piece.key(), hash(piece.lays.map(func(lay: Array) -> int: return _ground_under(lay[0])))]
		wanted[key] = true
		_order(key, null, func(_c: WorkClock) -> MeshInstance3D: return _show(Boardwalk.build(piece)))
	_wanted = wanted
	if not is_patient:
		while carry_on():
			pass
	elif _jobs.is_empty() and not _running:
		_clear_old()


## ผืนที่ยังไม่มีเข้าคิวไว้ ผืนที่มีแล้วใช้ของเดิม
func _order(key: String, line: RoadLine, make: Callable) -> void:
	if not _patches.has(key):
		if key != _running:
			_jobs.append([key, line, make])
	elif line:
		_patch_at[line] = _patches[key]


## ปูผืนที่รออยู่จนหมดเวลาของเฟรมนี้ ผืนเดิมอยู่จนกว่าผืนใหม่จะครบ คืนจริงเมื่อยังเหลือ
func carry_on() -> bool:
	if _jobs.is_empty() and not _running:
		return false
	var clock := _clock if is_patient else null
	if clock:
		clock.give(PAVE_TIME)
	if _running:
		clock.went_on.emit()
	while not _running and not _jobs.is_empty() and not (clock and clock.is_over()):
		_do(_jobs.pop_front(), clock)
	if _jobs.is_empty() and not _running:
		_clear_old()
	return not _jobs.is_empty() or _running != ""


func _do(job: Array, clock: WorkClock) -> void:
	_running = job[0]
	if not _patches.has(job[0]):
		_patches[job[0]] = await (job[2] as Callable).call(clock)
	_running = ""
	if job[1]:
		_patch_at[job[1]] = _patches[job[0]]


func _clear_old() -> void:
	for key: String in _patches.keys():
		if not _wanted.has(key):
			if _patches[key]:
				_patches[key].queue_free()
			_patches.erase(key)
			_flights.erase(key)
	_tell_flights()


## บอกคนเดินว่าช่องไหนมีขั้นบันได
func _tell_flights() -> void:
	Grid3D.flights.clear()
	for key in _flights:
		for flight: PathStairs.Flight in _flights[key]:
			for point in flight.points:
				var here: Array = Grid3D.flights.get_or_add(Vector2i(point.round()), [])
				if flight not in here:
					here.append(flight)


static func _is_dirt(line: RoadLine) -> bool:
	return Look.painted and Streets.look_of(line.way as Streets.Way) == Streets.Way.PATH


func _refresh_dirt(line: RoadLine, all: Array[RoadLine], wanted: Dictionary[String, bool]) -> void:
	var near: Array[RoadLine] = []
	for other in all:
		if other != line and other.box.intersects(line.box):
			near.append(other)
	var group: Array[RoadLine] = [line]
	var key := str("dirt ", _name_of(line), near.map(_name_of), _blocks_in(line.box, group), _ground_under(line.points))
	wanted[key] = true
	_order(key, line, func(clock: WorkClock) -> MeshInstance3D:
		var flights := PathStairs.flights_of(DirtTurf.core(line, line in _grid_lines).points)
		if flights:
			_flights[key] = flights
		return await _pave_dirt(line, near, flights, clock))


## ทางหินวาดบนพื้นทั้งหมด (StreetPaint) ที่ปั้นมีแต่บันไดหิน ทางเท้าสองข้างขึ้นเป็นขั้นไปด้วยกัน
func _refresh_street(line: RoadLine, wanted: Dictionary[String, bool]) -> void:
	var group: Array[RoadLine] = [line]
	var key := str("street ", _name_of(line), _blocks_in(line.box, group), _ground_under(line.points))
	wanted[key] = true
	_order(key, line, func(_c: WorkClock) -> MeshInstance3D:
		var flights := PathStairs.flights_of(line.points)
		if flights:
			_flights[key] = flights
		var patch := _show(PathStairs.treads(flights))
		if patch:
			patch.material_override = Look.street_steps()
		return patch)


func _pave_dirt(line: RoadLine, near: Array[RoadLine], flights: Array[PathStairs.Flight], clock: WorkClock) -> MeshInstance3D:
	var dirt: Array[RoadLine] = []
	var rest: Array[RoadLine] = []
	for other in near:
		(dirt if _is_dirt(other) else rest).append(DirtTurf.core(other, other in _grid_lines))
	var turf := DirtTurf.new(DirtTurf.core(line, line in _grid_lines), dirt, rest, func(spot: Vector2) -> bool: return _is_joint(spot) or _is_blocked(spot) or _is_on_street(spot), _is_square, func(spot: Vector2) -> bool: return flights.any(func(flight: PathStairs.Flight) -> bool: return flight.is_near(spot)))
	await turf.grow(clock)
	var patch := _show(turf.mesh())
	if patch == null:
		return null
	patch.material_override = Look.turf()
	# ความสูงของพื้นบวกใน shader กรอบจึงต้องเผื่อเอง
	var box := patch.mesh.get_aabb()
	var low := INF
	var high := -INF
	for point in line.points:
		low = minf(low, Grid3D.height_at(point))
		high = maxf(high, Grid3D.height_at(point))
	box.position.y = low - 2.0
	box.size.y = high - low + 4.0
	patch.custom_aabb = box
	var many := turf.blades()
	if many:
		var blades := MultiMeshInstance3D.new()
		blades.multimesh = many
		blades.material_override = Look.turf()
		blades.custom_aabb = box
		blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blades.visibility_range_end = BLADES_SEEN
		WaterMirror.hide_from(blades)
		patch.add_child(blades)
	var work := Carpentry.new()
	await PathStairs.raise(work, flights, _is_square, clock)
	if not work.is_empty():
		var stairs := MeshInstance3D.new()
		stairs.mesh = work.mesh()
		stairs.material_override = BuildingModels.thing_material()
		stairs.visibility_range_end = SEEN
		WaterMirror.hide_from(stairs)
		patch.add_child(stairs)
	return patch


## ดินที่ยื่นไปหาทางแบบอื่นหรือหัวสะพานในช่องถัดไป คนเดินผ่านตรงนี้ จึงไม่มีขอบหญ้ากั้น
func _is_joint(spot: Vector2) -> bool:
	var town := _sim.town
	var corner := Vector2i(spot.floor())
	for pair: Array in [[Vector2i.ZERO, Vector2i.RIGHT], [Vector2i.DOWN, Vector2i.ONE], [Vector2i.ZERO, Vector2i.DOWN], [Vector2i.RIGHT, Vector2i.ONE]]:
		var a: Vector2i = corner + pair[0]
		var b: Vector2i = corner + pair[1]
		if not town.has_road(a) or not town.has_road(b) or Streets.look_of(town.way_of(a)) == Streets.look_of(town.way_of(b)) and town.is_water(a) == town.is_water(b):
			continue
		if Geometry2D.get_closest_point_to_segment(spot, a, b).distance_to(spot) < JOINT:
			return true
	return false


## ทางหินเต็มช่อง หญ้าของทางดินที่มาชนไม่ล้ำขึ้นไป
func _is_on_street(spot: Vector2) -> bool:
	var cell := Vector2i(spot.round())
	return _sim.town.is_simple and _sim.town.has_road(cell) and StreetPaint.is_street(_sim.town.way_of(cell))


## กลางลานที่ทั้งสี่มุมเป็นทาง ดินเต็มไม่มีขอบ (RoadPaint._fill)
func _is_square(spot: Vector2) -> bool:
	var corner := Vector2i(spot.floor())
	for step: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		if not _sim.town.has_road(corner + step) or _sim.town.is_drawn(corner + step):
			return false
	return true


## ทางแบบเดียวกันที่ต่อกับเส้นนี้ ขอบที่อยู่ในกันและกันไม่มี
static func _shares_edge(line: RoadLine, other: RoadLine) -> bool:
	return other != line and Streets.look_of(other.way as Streets.Way) == Streets.look_of(line.way as Streets.Way) and line.box.intersects(other.box)


func patch_of(line: RoadLine) -> MeshInstance3D:
	return _patch_at.get(line)


## ผืนแรกของทางที่วางตามช่อง
func old_patch() -> MeshInstance3D:
	return null if _grid_lines.is_empty() else _patch_at.get(_grid_lines[0])


## พื้นใต้แนวนี้เปลี่ยนแล้วต้องปูใหม่
static func _ground_under(points: PackedVector2Array) -> int:
	var heights := PackedInt32Array()
	for point in points:
		heights.append(roundi(Grid3D.height_at(point) * 50.0))
	return hash(heights)


static func _name_of(line: RoadLine) -> int:
	return hash([line.way, line.width, line.points])


## อาคารที่ล้ำแนวทาง เปลี่ยนแล้วขอบทางเปิดหรือปิดใหม่ อาคารที่แค่อยู่ริมทางไม่นับ จึงไม่ปูใหม่ทุกครั้งที่สร้างบ้าน
func _blocks_in(box: Rect2, group: Array[RoadLine]) -> int:
	var found := PackedInt32Array()
	for building: Building in _sim.town.buildings.values():
		var plot := Rect2(building.footprint())
		plot.position -= Vector2(0.5, 0.5)
		if box.intersects(plot) and group.any(func(line: RoadLine) -> bool: return _crosses(line, plot.grow(line.width / 2.0 - 0.02))):
			found.append(building.id)
			found.append(building.origin.x * 1000 + building.origin.y)
	return hash(found)


static func _crosses(line: RoadLine, plot: Rect2) -> bool:
	if not line.box.intersects(plot):
		return false
	for point in line.points:
		if plot.has_point(point):
			return true
	return false


## ทางที่วางตามช่อง แปลงเป็นเส้นตามแนวตรงยาวสุดของแต่ละช่อง หัวมุมโค้งต่อเป็นเส้นเดียวกัน
func _old_lines() -> Array[RoadLine]:
	var town := _sim.town
	var by_way: Dictionary[int, Dictionary] = {}
	for cell in town.road_cells():
		var way := town.way_of(cell)
		if not town.is_drawn(cell) and not town.is_water(cell) and (town.has_ramps or not town.is_stairs(cell)):
			by_way.get_or_add(Streets.look_of(way), {})[cell] = true
	var key := hash(by_way)
	if key == _grid_key:
		return _grid_lines
	_grid_key = key
	_grid_lines = []
	_boards.assign(by_way.get(Streets.Way.BOARDS, {}))
	var shape := town.road_shape()
	for way: int in by_way:
		for points in strips_of(by_way[way], shape):
			_grid_lines.append(RoadLine.of(points, way, 1.0))
	return _grid_lines


## เส้นของทางแบบเดียวกัน เริ่มและจบที่ทางแยกหรือปลายทาง
static func strips_of(cells: Dictionary, shape: RoadShape) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	var done: Dictionary[Vector2i, bool] = {}
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		for cell: Vector2i in cells:
			var before := cell - step
			if cells.has(before) and shape.turn(cell).is_empty() or done.has(Vector2i(cell.x * 2 + step.x, cell.y * 2 + step.y)) or not cells.has(cell + step) or not shape.turn(cell).is_empty():
				continue
			found.append(_follow(cell, step, cells, shape, done))
	# วงที่มีแต่หัวมุมและทางตรง ไม่มีปลาย
	for cell: Vector2i in cells:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if cells.has(cell + step) and not done.has(cell * 2 + step):
				found.append(_follow(cell, step, cells, shape, done))
	for cell: Vector2i in cells:
		if not Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return cells.has(cell + step)):
			var spot := shape.spot(cell)
			found.append(PackedVector2Array([spot - Vector2(0.45, 0), spot + Vector2(0.45, 0)]))
	return found


static func _follow(from: Vector2i, step: Vector2i, cells: Dictionary, shape: RoadShape, done: Dictionary[Vector2i, bool]) -> PackedVector2Array:
	var points := PackedVector2Array()
	var at := from
	var way := step
	if shape.turn(from).is_empty():
		points.append(Vector2(from) - Vector2(way) * 0.45)
		points.append(shape.spot(from))
	else:
		points.append(Vector2(from) + Vector2(way) * 0.5)
	while cells.has(at + way) and not done.has(at * 2 + way):
		done[at * 2 + way] = true
		at += way
		var bow := shape.turn(at)
		if bow.is_empty():
			points.append(shape.spot(at))
			continue
		if not bow[0].is_equal_approx(Vector2(at) - Vector2(way) * 0.5):
			bow.reverse()
		points.append_array(bow)
		way = Vector2i(((bow[-1] - Vector2(at)) * 2.0).round())
	if shape.turn(at).is_empty():
		points.append(Vector2(at) + Vector2(way) * 0.45)
	return points


func _pave(area: PathArea) -> MeshInstance3D:
	var work := Carpentry.new()
	work.rng.seed = hash(area.lines[0].points[0])
	_verge(work, area)
	return _show(null if work.is_empty() else work.mesh())


func _show(mesh: ArrayMesh) -> MeshInstance3D:
	if mesh == null:
		return null
	var patch := MeshInstance3D.new()
	patch.mesh = mesh
	patch.material_override = BuildingModels.thing_material()
	patch.visibility_range_end = SEEN
	WaterMirror.hide_from(patch)
	add_child(patch)
	return patch


## ปูตรงนี้ไม่ได้: น้ำ บันได อาคาร และพื้นสะพาน
func _is_blocked(spot: Vector2) -> bool:
	var cell := Vector2i(spot.round())
	return _sim.town.is_water(cell) or (_sim.town.is_stairs(cell) and not _sim.town.has_ramps) or _is_built(spot, cell) or _on_deck(spot, cell)


## อาคารที่วางเอียงกินไม่เต็มช่อง
func _is_built(spot: Vector2, cell: Vector2i) -> bool:
	var building := _sim.town.building_at(cell)
	return building != null and (not building.is_free or Geometry2D.is_point_in_polygon(spot, Plot.corners(building.middle(), Vector2(building.front()), building.yaw())))


static func _on_deck(spot: Vector2, cell: Vector2i) -> bool:
	for deck: BridgesView.Deck in Grid3D.decks.get(cell, []):
		if deck.height_at(spot * Grid3D.CELL) > -INF:
			return true
	return false


## ขอบทางเปิดตรงนี้: ของขวาง หรือทางที่วางตามช่องมาต่อ
func _is_open(spot: Vector2, area: PathArea) -> bool:
	if _is_blocked(spot):
		return true
	var cell := Vector2i(spot.round())
	return _sim.town.has_road(cell) and not _sim.town.is_drawn(cell) and not area.has(Vector2(cell), 0.05) and not area.has(spot, -0.05)


## กอหญ้าสองข้างทางดิน ขึ้นเป็นหย่อมหนาบางสลับกัน สูงต่ำไม่เท่ากัน ไม่ขึ้นบนเนื้อดิน
func _verge(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-VERGE_IN, _is_open.bind(area)):
		var long := RoadLine.length_of(rim)
		var far := rng.randf_range(0.0, VERGE_STEP.y)
		while far < long:
			var here := _point(rim, far)
			var out := _outward(here, _point(rim, minf(far + 0.05, long)) if far + 0.05 < long else here * 2.0 - _point(rim, far - 0.05), area)
			for i in rng.randi_range(1, 3):
				var spot := here + out * rng.randf_range(VERGE_OUT.x, VERGE_OUT.y) + Vector2(rng.randf_range(-0.07, 0.07), rng.randf_range(-0.07, 0.07))
				if not _is_blocked(spot):
					work.tuft(_on_ground(spot, -0.01), rng.randf_range(VERGE_HIGH.x, VERGE_HIGH.y), VERGE_DEEP.lerp(VERGE_LIGHT, rng.randf()))
			far += rng.randf_range(VERGE_STEP.x, VERGE_STEP.y) if rng.randf() < 0.85 else VERGE_STEP.y * 2.5


## ทิศออกนอกทางของขอบช่วงนี้
static func _outward(a: Vector2, b: Vector2, area: PathArea) -> Vector2:
	var out := (b - a).orthogonal().normalized()
	return -out if area.has((a + b) / 2.0 + out * 0.09) else out


static func _point(line: PackedVector2Array, far: float) -> Vector2:
	return BridgesView._sample(line, far)[0]


static func _on_ground(spot: Vector2, high: float) -> Vector3:
	return Grid3D.to_world(spot) + Vector3.UP * high
