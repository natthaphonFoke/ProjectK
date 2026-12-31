class_name PavingView
extends Node3D
## หญ้าสองข้างทางดิน ทางหินฝังหญ้า และขอบของถนนหินเมือง ปูเป็นผืนจาก PathArea ทางที่ทับหรือชิดกันจึงเป็นทางเดียว
## หญ้าริมทางและขอบหินอยู่เฉพาะขอบนอกของผืน ทางเก่าที่วางตามช่องใช้ตัวปูเดียวกัน หน้าถนนหินเมืองวาดใน ground.gdshader

const MADE: Array[Streets.Way] = [Streets.Way.PATH, Streets.Way.LOGS, Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.BRICK, Streets.Way.GRAVEL, Streets.Way.COBBLE]
## ทางที่วางตามช่องแล้วต้องปูของ ถนนหินตามช่องของเมืองเก่ายาวเป็นร้อยช่อง มีแค่หน้าถนน
const ON_GRID: Array[Streets.Way] = [Streets.Way.PATH, Streets.Way.LOGS, Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.GRAVEL]
## ทางที่มีของแค่ที่ขอบ
const EDGED: Array[Streets.Way] = [Streets.Way.PATH, Streets.Way.LOGS, Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.GRAVEL, Streets.Way.COBBLE, Streets.Way.BRICK]
const SEEN := 260.0
## หญ้าริมทางดิน: ร่นจากขอบเส้นเข้ามา กระจายออกไป ระยะระหว่างกอ (ช่อง) และความสูง (เมตร)
const VERGE_IN := 0.04
const VERGE_OUT := Vector2(-0.16, 0.10)
const VERGE_STEP := Vector2(0.07, 0.15)
const VERGE_HIGH := Vector2(0.15, 0.34)
const VERGE_DEEP := Color(0.42, 1.02, 0.22)
const VERGE_LIGHT := Color(0.70, 1.42, 0.30)
## หินฝังหญ้า: รัศมีก้อนใหญ่กับก้อนแทรก (เมตร) และระยะระหว่างแถวที่ลองวาง
const SLAB_BIG := Vector2(0.27, 0.40)
const SLAB_SMALL := Vector2(0.15, 0.22)
const SLAB_STEP := 0.13
## หินขอบถนนยาวกี่ช่อง
const CURB_LONG := Vector2(0.21, 0.33)
const CURB_SIDES := 8
const GRASS := Color(0.52, 1.02, 0.20)
const STONE_TINTS: Array[Color] = [Color(1.06, 1.06, 1.06), Color(1.00, 1.00, 1.08), Color(1.05, 1.07, 1.10), Color(0.98, 1.02, 1.10)]
const STONE_MOSS := Color(0.74, 0.80, 0.66)

var _sim: Simulation
var _patches: Dictionary[String, MeshInstance3D] = {}
## ผืนที่แต่ละเส้นอยู่
var _patch_at: Dictionary[RoadLine, MeshInstance3D] = {}
var _grid_lines: Array[RoadLine] = []
var _grid_key := 0


func setup(sim: Simulation) -> void:
	_sim = sim


func clear() -> void:
	for patch: MeshInstance3D in _patches.values():
		if patch:
			patch.queue_free()
	_patches.clear()


## เรียกเมื่อเมืองเปลี่ยน ปูใหม่เฉพาะผืนที่เส้น ของข้างๆ หรือทางที่ทับเปลี่ยน
func refresh() -> void:
	var all := _old_lines() + _sim.town.lines
	var made := all.filter(func(line: RoadLine) -> bool: return line.way in MADE)
	var wanted: Dictionary[String, bool] = {}
	_patch_at.clear()
	# ทางที่มีแต่ขอบปูทีละเส้น เว้นตรงที่เส้นอื่นทับ ลากทางใหม่จึงปูใหม่แค่เส้นที่แตะกัน
	var edged := made.filter(func(line: RoadLine) -> bool: return line.way in EDGED)
	var groups := PathArea.groups_of(made.filter(func(line: RoadLine) -> bool: return line.way not in EDGED))
	for line: RoadLine in edged:
		groups.append([line] as Array[RoadLine])
	for group: Array[RoadLine] in groups:
		var over: Array[RoadLine] = []
		var last := all.find(group.reduce(func(best: RoadLine, line: RoadLine) -> RoadLine: return line if all.find(line) > all.find(best) else best))
		var box := group[0].box
		for line in group:
			box = box.merge(line.box)
		for i in all.size():
			if group[0].way in EDGED and _shares_edge(group[0], all[i]):
				over.append(all[i])
			elif all[i].way != group[0].way and all[i].box.intersects(box) and (i > last or all[i].way not in MADE or i > all.find(_nearest_of(group, all[i]))):
				over.append(all[i])
		var key := str(group.map(_name_of), over.map(_name_of), _blocks_in(box, group))
		wanted[key] = true
		if not _patches.has(key):
			_patches[key] = _pave(PathArea.new(group, over))
		for line in group:
			_patch_at[line] = _patches[key]
	for key: String in _patches.keys():
		if not wanted.has(key):
			if _patches[key]:
				_patches[key].queue_free()
			_patches.erase(key)


## ทางแบบเดียวกันที่ต่อกับเส้นนี้ ขอบที่อยู่ในกันและกันไม่มี
static func _shares_edge(line: RoadLine, other: RoadLine) -> bool:
	return other != line and Streets.look_of(other.way as Streets.Way) == Streets.look_of(line.way as Streets.Way) and line.box.intersects(other.box)


func patch_of(line: RoadLine) -> MeshInstance3D:
	return _patch_at.get(line)


## ผืนแรกของทางที่วางตามช่อง
func old_patch() -> MeshInstance3D:
	return null if _grid_lines.is_empty() else _patch_at.get(_grid_lines[0])


static func _nearest_of(group: Array[RoadLine], other: RoadLine) -> RoadLine:
	var middle := other.points[other.points.size() / 2]
	var best := group[0]
	for line in group:
		if line.nearest(middle).distance_squared_to(middle) < best.nearest(middle).distance_squared_to(middle):
			best = line
	return best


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
		if way in ON_GRID and not town.is_drawn(cell) and not town.is_water(cell) and not town.is_stairs(cell):
			by_way.get_or_add(Streets.look_of(way), {})[cell] = true
	var key := hash(by_way)
	if key == _grid_key:
		return _grid_lines
	_grid_key = key
	_grid_lines = []
	var shape := town.road_shape()
	for way: int in by_way:
		for points in _strips(by_way[way], shape):
			_grid_lines.append(RoadLine.of(points, way, 1.0))
	return _grid_lines


## เส้นของทางแบบเดียวกัน เริ่มและจบที่ทางแยกหรือปลายทาง
static func _strips(cells: Dictionary, shape: RoadShape) -> Array[PackedVector2Array]:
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
	match Streets.look_of(area.lines[0].way as Streets.Way):
		Streets.Way.PATH:
			_verge(work, area)
		Streets.Way.STEPS:
			_slabs(work, area)
		Streets.Way.COBBLE:
			_curbs(work, area)
	if work.is_empty():
		return null
	var patch := MeshInstance3D.new()
	patch.mesh = work.mesh()
	patch.material_override = BuildingModels.thing_material()
	patch.visibility_range_end = SEEN
	WaterMirror.hide_from(patch)
	add_child(patch)
	return patch


## ปูตรงนี้ไม่ได้: น้ำ บันได อาคาร และพื้นสะพาน
func _is_blocked(spot: Vector2) -> bool:
	var cell := Vector2i(spot.round())
	return _sim.town.is_water(cell) or _sim.town.is_stairs(cell) or _is_built(spot, cell) or _on_deck(spot, cell)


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


## กอหญ้าสองข้างทางดิน ขึ้นเป็นหย่อมหนาบางสลับกัน สูงต่ำไม่เท่ากัน บางกอล้ำเข้าทางนิดเดียว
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


## หินแบนก้อนใหญ่เล็กเรียงชิดกันแบบสุ่ม ก้อนใหญ่ลงก่อนแล้วก้อนเล็กแทรกช่อง หญ้าขึ้นระหว่างก้อน
func _slabs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	var placed: Dictionary[Vector2i, Array] = {}
	var rows := area.rows(SLAB_STEP, 0.06)
	for sizes: Vector2 in [SLAB_BIG, SLAB_SMALL]:
		for row in rows:
			for span in row.spans:
				var tries := ceili((span.y - span.x) * (3.0 if sizes == SLAB_BIG else 7.0))
				for i in tries:
					var radius := rng.randf_range(sizes.x, sizes.y)
					var reach := minf(radius / Grid3D.CELL * 0.8, (span.y - span.x) / 2.0)
					var spot := row.at + row.across * rng.randf_range(span.x + reach, span.y - reach) + row.fwd * rng.randf_range(-0.06, 0.06)
					if not _has_room(placed, spot, radius / Grid3D.CELL) or _is_blocked(spot) or area.is_covered(spot):
						continue
					placed.get_or_add(Vector2i(spot.floor()), []).append([spot, radius / Grid3D.CELL])
					_slab(work, spot, radius, rng.randf_range(0.045, 0.075))
					if rng.randf() < 0.22:
						work.tuft(_on_ground(spot + Vector2.from_angle(rng.randf() * TAU) * radius * 1.06 / Grid3D.CELL, 0.0), 0.11, GRASS)


static func _has_room(placed: Dictionary[Vector2i, Array], spot: Vector2, radius: float) -> bool:
	for cell in Town.cells_in(Rect2i(Vector2i(spot.floor()), Vector2i.ONE).grow(1)):
		for other: Array in placed.get(cell, []):
			if spot.distance_to(other[0]) < (radius + other[1]) * 0.97:
				return false
	return true


func _slab(work: Carpentry, spot: Vector2, radius: float, high: float) -> void:
	var rng := work.rng
	var probe := maxf(radius / Grid3D.CELL, 0.12)
	var along := (Grid3D.to_world(spot + Vector2(probe, 0)) - Grid3D.to_world(spot - Vector2(probe, 0))).normalized()
	var ahead := (Grid3D.to_world(spot + Vector2(0, probe)) - Grid3D.to_world(spot - Vector2(0, probe))).normalized()
	var up := ahead.cross(along).normalized()
	var basis := Basis(along, up, along.cross(up)).rotated(up, rng.randf_range(0.0, TAU))
	var sides := rng.randi_range(7, 8)
	var stretch := rng.randf_range(0.88, 1.14)
	var radii := PackedFloat32Array()
	for i in sides:
		var angle := TAU * i / sides
		radii.append(radius * Vector2(cos(angle) * stretch, sin(angle) / stretch).length() * rng.randf_range(0.88, 1.08))
	var tint: Color = STONE_TINTS[rng.randi() % STONE_TINTS.size()]
	work.slab(Grid3D.to_world(spot), basis, radii, high, 0.16, Carpentry.Tone.SAND if rng.randf() < 0.36 else Carpentry.Tone.STONE, rng.randf_range(0.96, 1.10), tint, STONE_MOSS)


## หินก้อนมนยาวเรียงเป็นขอบถนน ใหญ่กว่าหินปูกลางทาง
func _curbs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-0.06, _is_open.bind(area)):
		var long := RoadLine.length_of(rim)
		var far := 0.0
		while far < long - 0.08:
			var to := minf(far + rng.randf_range(CURB_LONG.x, CURB_LONG.y), long)
			if long - to < 0.12:
				to = long
			var a := _on_ground(_point(rim, far), 0.0)
			var b := _on_ground(_point(rim, to), 0.0)
			var fwd := (b - a).normalized()
			var across := fwd.cross(Vector3.UP).normalized()
			var basis := Basis(fwd, across.cross(fwd).normalized(), across).rotated(Vector3.UP, rng.randf_range(-0.10, 0.10))
			var half := Vector2(a.distance_to(b) * 0.50, rng.randf_range(0.13, 0.17))
			var radii := PackedFloat32Array()
			for i in CURB_SIDES:
				var way := Vector2.from_angle(TAU * i / CURB_SIDES)
				radii.append(half.x * half.y / Vector2(way.x * half.y, way.y * half.x).length() * rng.randf_range(0.95, 1.06))
			work.slab((a + b) / 2.0, basis, radii, rng.randf_range(0.085, 0.125), 0.12, Carpentry.Tone.SAND if rng.randf() < 0.45 else Carpentry.Tone.STONE, rng.randf_range(0.98, 1.10), STONE_TINTS[rng.randi() % STONE_TINTS.size()], STONE_MOSS)
			if rng.randf() < 0.12:
				work.tuft(_on_ground(_point(rim, far) + _outward(_point(rim, far), _point(rim, to), area) * 0.10, 0.0), 0.13, GRASS)
			far = to + 0.008


static func _point(line: PackedVector2Array, far: float) -> Vector2:
	return BridgesView._sample(line, far)[0]


static func _on_ground(spot: Vector2, high: float) -> Vector3:
	return Grid3D.to_world(spot) + Vector3.UP * high
