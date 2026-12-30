class_name PavingView
extends Node3D
## ทางเดินไม้ ทางดินขอบไม้ ทางแผ่นหิน และถนนหินแผ่น ปูเป็นผืนจาก PathArea ทางที่ทับหรือชิดกันจึงเป็นทางเดียว
## ตอไม้ ขอนไม้ และขอบหินอยู่เฉพาะขอบนอกของผืน ทางเก่าที่วางตามช่องใช้ตัวปูเดียวกัน

const MADE: Array[Streets.Way] = [Streets.Way.LOGS, Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.BRICK]
const SEEN := 260.0
## ทางเดินไม้: ระยะระหว่างแถว (หน่วยเป็นช่อง) ความหนาแผ่น ผิวไม้พ้นดิน แผ่นยาวไม่เกินกี่ช่อง และร่นจากขอบทาง
const PLANK_STEP := 0.15
const PLANK_THICK := 0.12
const PLANK_LIFT := 0.075
const PLANK_LONG := 1.25
const PLANK_IN := 0.08
const JOINTS: Array[float] = [-0.34, 0.30, 0.02]
## ตอไม้ห่างกันราวกี่ช่อง
const STUMP_EVERY := 0.68
## ขอนริมทางดินยาวกี่ช่อง และร่นจากขอบเท่าไร
const LOG_LONG := Vector2(0.45, 0.85)
const LOG_IN := 0.20
## แผ่นหิน: ระยะระหว่างแถวและระหว่างแผ่น
const SLAB_STEP := 0.36
const SLAB_GAP := 0.345
const CURB_LONG := Vector2(0.24, 0.38)
const STONE_POST_EVERY := 1.7
const WOOD := Color(0.84, 0.84, 0.86)
const OLD := Color(0.88, 0.96, 0.96)
const STONE_TINTS: Array[Color] = [Color(1.14, 1.11, 1.03), Color(1.10, 1.06, 0.96), Color(1.06, 1.07, 1.05), Color(1.01, 1.05, 1.10)]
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
	for group: Array[RoadLine] in PathArea.groups_of(made):
		var over: Array[RoadLine] = []
		var last := all.find(group.reduce(func(best: RoadLine, line: RoadLine) -> RoadLine: return line if all.find(line) > all.find(best) else best))
		var box := group[0].box
		for line in group:
			box = box.merge(line.box)
		for i in all.size():
			if all[i].way != group[0].way and all[i].box.intersects(box) and (i > last or all[i].way not in MADE or i > all.find(_nearest_of(group, all[i]))):
				over.append(all[i])
		var key := str(group.map(_name_of), over.map(_name_of), _blocks_in(box))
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


## อาคารในบริเวณนี้ เปลี่ยนแล้วขอบทางเปิดหรือปิดใหม่
func _blocks_in(box: Rect2) -> int:
	var found := PackedInt32Array()
	for building: Building in _sim.town.buildings.values():
		if box.intersects(Rect2(building.footprint())):
			found.append(building.id)
			found.append(building.origin.x * 1000 + building.origin.y)
	return hash(found)


## ทางที่วางตามช่องแบบเดิม แปลงเป็นเส้นตามแนวตรงยาวสุดของแต่ละช่อง
func _old_lines() -> Array[RoadLine]:
	var town := _sim.town
	var by_way: Dictionary[int, Dictionary] = {}
	for cell in town.road_cells():
		var way := town.way_of(cell)
		if way in [Streets.Way.PLANKS, Streets.Way.STEPS] and not town.is_drawn(cell) and not town.is_water(cell) and not town.is_stairs(cell):
			by_way.get_or_add(way, {})[cell] = true
	var key := hash(by_way)
	if key == _grid_key:
		return _grid_lines
	_grid_key = key
	_grid_lines = []
	var shape := town.road_shape()
	for way: int in by_way:
		var cells: Dictionary = by_way[way]
		for cell: Vector2i in cells:
			var is_alone := true
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				is_alone = is_alone and not cells.has(cell + step) and not cells.has(cell - step)
				if cells.has(cell - step) or not cells.has(cell + step):
					continue
				var points := PackedVector2Array()
				var at := cell
				while cells.has(at):
					points.append(shape.spot(at))
					at += step
				# ปลายที่ไม่ต่อกับทางอื่นยื่นเต็มช่อง
				points[0] -= (points[1] - points[0]).normalized() * 0.45
				points[-1] += (points[-1] - points[-2]).normalized() * 0.45
				_grid_lines.append(RoadLine.of(points, way, 1.0))
			if is_alone:
				var spot := shape.spot(cell)
				_grid_lines.append(RoadLine.of(PackedVector2Array([spot - Vector2(0.45, 0), spot + Vector2(0.45, 0)]), way, 1.0))
	return _grid_lines


func _pave(area: PathArea) -> MeshInstance3D:
	var work := Carpentry.new()
	work.rng.seed = hash(area.lines[0].points[0])
	match area.lines[0].way:
		Streets.Way.PLANKS:
			_planks(work, area)
			_stumps(work, area)
		Streets.Way.LOGS:
			_logs(work, area)
		Streets.Way.STEPS:
			_slabs(work, area)
		Streets.Way.BRICK:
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


## แต่ละแถวเป็นไม้ต่อกันหลายแผ่น รอยต่อสลับ เอียงตามพื้นจากปลายถึงปลายและยกพ้นดินที่นูนใต้แผ่น
func _planks(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	var number := 0
	for row in area.rows(PLANK_STEP, PLANK_IN):
		number += 1
		for span in row.spans:
			var wide := span.y - span.x
			var parts := maxi(1, roundi(wide / PLANK_LONG + 0.35))
			var from := span.x - rng.randf_range(-0.01, 0.02)
			for i in parts:
				var to := span.y + rng.randf_range(-0.01, 0.02)
				if i < parts - 1:
					to = span.x + wide * (i + 1 + JOINTS[number % 3] * 0.8) / parts
				_plank(work, row, from, to - (0.012 if i < parts - 1 else 0.0))
				from = to


func _plank(work: Carpentry, row: PathArea.Row, from: float, to: float) -> void:
	if to - from < 0.08:
		return
	var deep := row.gap_at((from + to) / 2.0)
	if _is_blocked(row.at + row.across * (from + to) / 2.0):
		return
	var a := Grid3D.to_world(row.at + row.across * from)
	var b := Grid3D.to_world(row.at + row.across * to)
	var bump := 0.0
	for part: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		for ahead: float in [-0.4, 0.0, 0.4]:
			var under := row.at + row.across * lerpf(from, to, part) + row.fwd * deep * ahead
			bump = maxf(bump, Grid3D.height_at(under) - lerpf(a.y, b.y, part))
	var rng := work.rng
	var side := (b - a).normalized()
	var up := Vector3(row.fwd.x, 0, row.fwd.y).cross(side)
	if up.y < 0.0:
		up = -up
	up = up.normalized()
	var basis := Basis(side, up, side.cross(up)).rotated(up, rng.randf_range(-0.012, 0.012))
	work.box((a + b) / 2.0 + Vector3.UP * (PLANK_LIFT - PLANK_THICK / 2.0 + bump + rng.randf_range(-0.005, 0.007)), basis,
		Vector3(a.distance_to(b), PLANK_THICK, clampf(deep * Grid3D.CELL * 0.93, 0.08, 0.42)), Carpentry.Tone.WOOD, rng.randf_range(0.84, 1.05), WOOD.lerp(OLD, rng.randf_range(0.0, 0.35)))


## ท่อนไม้ขอบกับตอไม้เตี้ยเรียงตามขอบนอก
func _stumps(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-PLANK_IN + 0.01, _is_open.bind(area)):
		var long := RoadLine.length_of(rim)
		if long < 0.3:
			continue
		var pieces := maxi(1, roundi(long / 0.35))
		for i in pieces:
			work.pole(_on_ground(_point(rim, long * i / pieces), 0.09), _on_ground(_point(rim, long * (i + 1) / pieces), 0.09), 0.075, Carpentry.Tone.WOOD, 0.92, WOOD, 0.075)
	for rim in area.rims(-0.01, _is_open.bind(area)):
		var number := rng.randi() % 3
		for spot in _along(rim, STUMP_EVERY, 0.10):
			number += 1
			var foot := _on_ground(spot, -0.24)
			var thick := rng.randf_range(0.14, 0.165)
			work.pole(foot, foot + Vector3.UP * [0.55, 0.66, 0.60][number % 3], thick, Carpentry.Tone.WOOD, rng.randf_range(0.94, 1.08), WOOD.lerp(OLD, 0.18), thick * 0.92)


## ขอนวางต่อกันตามขอบนอก ยาวไม่เท่ากันและไม่ตรงนัก
func _logs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-LOG_IN, _is_open.bind(area)):
		var long := RoadLine.length_of(rim)
		var far := 0.0
		while far < long - 0.12:
			var to := minf(far + rng.randf_range(LOG_LONG.x, LOG_LONG.y), long)
			if long - to < 0.25:
				to = long
			var thick := rng.randf_range(0.065, 0.095)
			var a := _point(rim, far) + Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02))
			var b := _point(rim, to)
			# ขอนตรง โค้งแคบใช้ท่อนสั้นลง
			if _bow(rim, far, to) > 0.07:
				to = (far + to) / 2.0
				b = _point(rim, to)
			work.pole(_on_ground(a, rng.randf_range(0.03, 0.06)), _on_ground(b, rng.randf_range(0.03, 0.06)), thick, Carpentry.Tone.WOOD, rng.randf_range(0.86, 1.04), WOOD, thick * rng.randf_range(0.8, 1.0))
			far = to + rng.randf_range(0.01, 0.04)


## เส้นโค้งห่างจากแนวตรงระหว่างสองจุดเท่าไร
static func _bow(rim: PackedVector2Array, from: float, to: float) -> float:
	var middle := _point(rim, (from + to) / 2.0)
	return Geometry2D.get_closest_point_to_segment(middle, _point(rim, from), _point(rim, to)).distance_to(middle)


## แผ่นหินห่างกันเท่าๆ กันทั้งผืน ก้อนใหญ่สลับก้อนเล็ก มีหญ้าแทรก
func _slabs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	var placed: Dictionary[Vector2i, Array] = {}
	var number := 0
	for row in area.rows(SLAB_STEP, 0.10):
		number += 1
		for span in row.spans:
			var wide := span.y - span.x
			var count := maxi(1, roundi(wide / SLAB_GAP))
			for i in count:
				var is_big := (i + number) % 2 == 0
				var radius := rng.randf_range(0.25, 0.31) if is_big else rng.randf_range(0.15, 0.21)
				var off := span.x + wide * (i + 0.5 + (0.18 if number % 2 else -0.18)) / count
				var spot := row.at + row.across * clampf(off, span.x + radius * 0.4, span.y - radius * 0.4) + row.fwd * rng.randf_range(-0.05, 0.05)
				if _is_blocked(spot) or area.is_covered(spot) or not _has_room(placed, spot, radius / Grid3D.CELL):
					continue
				placed.get_or_add(Vector2i(spot.floor()), []).append([spot, radius / Grid3D.CELL])
				_slab(work, spot, radius, 0.075 if is_big else 0.055)


static func _has_room(placed: Dictionary[Vector2i, Array], spot: Vector2, radius: float) -> bool:
	for cell in Town.cells_in(Rect2i(Vector2i(spot.floor()), Vector2i.ONE).grow(1)):
		for other: Array in placed.get(cell, []):
			if spot.distance_to(other[0]) < (radius + other[1]) * 1.04:
				return false
	return true


func _slab(work: Carpentry, spot: Vector2, radius: float, high: float) -> void:
	var rng := work.rng
	var probe := maxf(radius / Grid3D.CELL, 0.12)
	var along := (Grid3D.to_world(spot + Vector2(probe, 0)) - Grid3D.to_world(spot - Vector2(probe, 0))).normalized()
	var ahead := (Grid3D.to_world(spot + Vector2(0, probe)) - Grid3D.to_world(spot - Vector2(0, probe))).normalized()
	var up := ahead.cross(along).normalized()
	var basis := Basis(along, up, along.cross(up)).rotated(up, rng.randf_range(0.0, TAU))
	var sides := rng.randi_range(5, 7)
	var stretch := rng.randf_range(0.88, 1.14)
	var radii := PackedFloat32Array()
	for i in sides:
		var angle := TAU * i / sides
		radii.append(radius * Vector2(cos(angle) * stretch, sin(angle) / stretch).length() * rng.randf_range(0.88, 1.08))
	var tint: Color = STONE_TINTS[rng.randi() % STONE_TINTS.size()]
	work.slab(Grid3D.to_world(spot), basis, radii, high, 0.16, Carpentry.Tone.SAND if rng.randf() < 0.52 else Carpentry.Tone.STONE, rng.randf_range(0.96, 1.10), tint, STONE_MOSS)


## ขอบหินเตี้ยต่อกันตามขอบนอก และเสาหินมีหัวเสาห่างเท่ากัน
func _curbs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-0.10, _is_open.bind(area)):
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
			var basis := Basis(across, across.cross(fwd).normalized(), -fwd).rotated(Vector3.UP, rng.randf_range(-0.03, 0.03))
			var high := rng.randf_range(0.17, 0.22)
			work.box((a + b) / 2.0 + Vector3.UP * (high - (high + 0.16) / 2.0), basis, Vector3(rng.randf_range(0.18, 0.22), high + 0.16, a.distance_to(b)),
				Carpentry.Tone.SAND if rng.randf() < 0.55 else Carpentry.Tone.STONE, rng.randf_range(0.95, 1.09), STONE_TINTS[rng.randi() % STONE_TINTS.size()], STONE_MOSS)
			far = to + 0.02
		var number := 0
		for spot in _along(rim, STONE_POST_EVERY, 0.08):
			number += 1
			var near := rim[0]
			var next := rim[-1]
			for i in range(1, rim.size()):
				if rim[i].distance_squared_to(spot) < near.distance_squared_to(spot):
					near = rim[i]
					next = rim[i - 1]
			var basis := Basis(Vector3.UP, -(next - near).angle() + rng.randf_range(-0.04, 0.04))
			var ground := _on_ground(spot, 0.0)
			var high := rng.randf_range(0.46, 0.54)
			var wide := rng.randf_range(0.23, 0.27)
			var tint: Color = STONE_TINTS[rng.randi() % STONE_TINTS.size()]
			work.box(ground + Vector3.UP * (high - (high + 0.22) / 2.0), basis, Vector3(wide, high + 0.22, wide), Carpentry.Tone.SAND if number % 2 else Carpentry.Tone.STONE, rng.randf_range(0.94, 1.06), tint, STONE_MOSS)
			work.box(ground + Vector3.UP * (high + 0.04), basis, Vector3(wide + 0.07, 0.085, wide + 0.07), Carpentry.Tone.STONE, rng.randf_range(1.06, 1.14), tint)


## จุดห่างเท่ากันตามขอบ เริ่มและจบห่างปลาย edge ขอบสั้นมีจุดเดียวตรงกลางหรือไม่มีเลย
static func _along(rim: PackedVector2Array, every: float, edge: float) -> PackedVector2Array:
	var found := PackedVector2Array()
	var long := RoadLine.length_of(rim) - edge * 2.0
	if long < 0.0:
		return found
	var is_loop := rim[0].distance_to(rim[-1]) < 0.15
	var count := maxi(1, roundi(long / every))
	for i in count + (0 if is_loop else 1):
		found.append(_point(rim, edge + long * i / count))
	return found


static func _point(line: PackedVector2Array, far: float) -> Vector2:
	return BridgesView._sample(line, far)[0]


static func _on_ground(spot: Vector2, high: float) -> Vector3:
	return Grid3D.to_world(spot) + Vector3.UP * high
