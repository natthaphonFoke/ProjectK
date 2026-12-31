class_name PavingView
extends Node3D
## ทางขอบไม้ ทางขอนไม้ผ่าครึ่ง ทางหินฝังหญ้า และขอบของถนนหินเมือง ปูเป็นผืนจาก PathArea ทางที่ทับหรือชิดกันจึงเป็นทางเดียว
## หลักไม้ ขอนไม้ และขอบหินอยู่เฉพาะขอบนอกของผืน ทางเก่าที่วางตามช่องใช้ตัวปูเดียวกัน หน้าถนนหินเมืองวาดใน ground.gdshader

const MADE: Array[Streets.Way] = [Streets.Way.LOGS, Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.BRICK, Streets.Way.GRAVEL, Streets.Way.COBBLE]
## ทางที่วางตามช่องแล้วต้องปูของ ถนนหินตามช่องของเมืองเก่ายาวเป็นร้อยช่อง มีแค่หน้าถนน
const ON_GRID: Array[Streets.Way] = [Streets.Way.PLANKS, Streets.Way.STEPS, Streets.Way.GRAVEL]
## ทางที่มีของแค่ที่ขอบ
const EDGED: Array[Streets.Way] = [Streets.Way.LOGS, Streets.Way.COBBLE, Streets.Way.BRICK]
const SEEN := 260.0
## ทางขอนไม้: ระยะระหว่างท่อน (หน่วยเป็นช่อง) ความหนา หน้าไม้พ้นดิน ท่อนยาวไม่เกินกี่ช่อง และร่นจากขอบทาง
const PLANK_STEP := 0.165
const PLANK_THICK := 0.12
const PLANK_LIFT := 0.075
const PLANK_LONG := 1.25
const PLANK_IN := 0.06
const JOINTS: Array[float] = [-0.34, 0.30, 0.02]
## หลักไม้ห่างกันราวกี่ช่อง
## หลักไม้อยู่นอกขอบทางเท่านี้
const OUTSIDE := 0.06
const STAKE_EVERY := 0.46
## ขอนริมทางดินยาวกี่ช่อง ร่นจากขอบเท่าไร และช่องเว้นที่มีบ้าง
const LOG_LONG := Vector2(0.38, 0.80)
const LOG_IN := 0.04
const LOG_GAP := Vector2(0.10, 0.20)
## หินฝังหญ้า: รัศมีก้อนใหญ่กับก้อนแทรก (เมตร) และระยะระหว่างแถวที่ลองวาง
const SLAB_BIG := Vector2(0.27, 0.40)
const SLAB_SMALL := Vector2(0.15, 0.22)
const SLAB_STEP := 0.13
## หินขอบถนนยาวกี่ช่อง
const CURB_LONG := Vector2(0.21, 0.33)
const CURB_SIDES := 8
const WOOD := Color(1.12, 0.94, 0.62)
const OLD := Color(1.00, 0.93, 0.78)
const BARK := Color(0.62, 0.45, 0.27)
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
	var out := OUTSIDE if group[0].way == Streets.Way.PLANKS else -0.02
	for building: Building in _sim.town.buildings.values():
		var plot := Rect2(building.footprint())
		plot.position -= Vector2(0.5, 0.5)
		if box.intersects(plot) and group.any(func(line: RoadLine) -> bool: return _crosses(line, plot.grow(line.width / 2.0 + out))):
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


## ทางที่วางตามช่องแบบเดิม แปลงเป็นเส้นตามแนวตรงยาวสุดของแต่ละช่อง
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
	match Streets.look_of(area.lines[0].way as Streets.Way):
		Streets.Way.PLANKS:
			_planks(work, area)
			_stakes(work, area)
		Streets.Way.LOGS:
			_logs(work, area)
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
	var lift := Vector3.UP * (PLANK_LIFT + bump + rng.randf_range(-0.008, 0.012))
	# หัวไม้ยื่นไม่เท่ากันและท่อนเอียงนิดหน่อย
	var skew := Vector3(row.fwd.x, 0, row.fwd.y) * rng.randf_range(-0.03, 0.03)
	work.half_log(a + lift - skew - side * rng.randf_range(-0.04, 0.09), b + lift + skew + side * rng.randf_range(-0.04, 0.09), up,
		clampf(deep * Grid3D.CELL * rng.randf_range(0.47, 0.54), 0.05, 0.24), PLANK_THICK, rng.randf_range(0.90, 1.06), WOOD.lerp(OLD, rng.randf_range(0.0, 0.5)), BARK)


## หลักไม้ปักสลับสองข้าง สูงไม่เท่ากัน มีหญ้าที่โคน
func _stakes(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(OUTSIDE, _is_open.bind(area)):
		for spot in _along(rim, STAKE_EVERY, 0.10):
			_stake(work, spot + Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)), rng.randf_range(0.36, 0.50), rng.randf_range(0.075, 0.095))


func _stake(work: Carpentry, spot: Vector2, high: float, thick: float) -> void:
	var rng := work.rng
	var foot := _on_ground(spot, -0.16)
	work.pole(foot, foot + Vector3(rng.randf_range(-0.04, 0.04), high + 0.16, rng.randf_range(-0.04, 0.04)), thick, Carpentry.Tone.WOOD, rng.randf_range(0.90, 1.04), BARK.lerp(WOOD, 0.65), thick * 0.92)
	if rng.randf() < 0.6:
		work.tuft(_on_ground(spot + Vector2.from_angle(rng.randf() * TAU) * 0.06, 0.0), 0.15, GRASS)


## ขอนผ่าครึ่งวางตามขอบนอก ยาวไม่เท่ากัน ไม่ตรงนัก มีช่องเว้น บางช่วงซ้อนสองชั้น มีหลักเตี้ยตอกกัน
func _logs(work: Carpentry, area: PathArea) -> void:
	var rng := work.rng
	for rim in area.rims(-LOG_IN, _is_open.bind(area)):
		var long := RoadLine.length_of(rim)
		var far := 0.0
		while far < long - 0.12:
			var to := minf(far + rng.randf_range(LOG_LONG.x, LOG_LONG.y), long)
			if long - to < 0.2:
				to = long
			# ขอนตรง โค้งแคบใช้ท่อนสั้นลง
			if _bow(rim, far, to) > 0.06:
				to = (far + to) / 2.0
			var a := _point(rim, far)
			var b := _point(rim, to)
			var out := _outward(a, b, area)
			a += out * rng.randf_range(-0.03, 0.03)
			b += out * rng.randf_range(-0.03, 0.03)
			_edge_log(work, a, b, rng.randf_range(0.13, 0.17), rng.randf_range(0.10, 0.15))
			if rng.randf() < 0.36:
				var from := rng.randf_range(0.0, 0.4)
				_edge_log(work, a.lerp(b, from) + out * 0.13, a.lerp(b, from + rng.randf_range(0.4, 0.6)) + out * rng.randf_range(0.11, 0.15), 0.10, 0.07)
			for part: float in ([0.12] if rng.randf() < 0.55 else [0.12, 0.88]):
				_stake(work, a.lerp(b, part) + out * 0.10, rng.randf_range(0.17, 0.32), rng.randf_range(0.055, 0.070))
			far = to + (rng.randf_range(0.01, 0.04) if rng.randf() < 0.8 else rng.randf_range(LOG_GAP.x, LOG_GAP.y))


func _edge_log(work: Carpentry, a: Vector2, b: Vector2, half: float, high: float) -> void:
	var rng := work.rng
	var from := _on_ground(a, high + rng.randf_range(-0.02, 0.02))
	var to := _on_ground(b, high + rng.randf_range(-0.02, 0.02))
	# ดินที่นูนกลางท่อนไม่โผล่พ้นหน้าไม้
	var bump := maxf(0.0, _on_ground((a + b) / 2.0, high * 0.6).y - (from.y + to.y) / 2.0)
	work.half_log(from + Vector3.UP * bump, to + Vector3.UP * bump, Vector3.UP, half, high + 0.10, rng.randf_range(0.90, 1.06), WOOD.lerp(OLD, rng.randf_range(0.0, 0.5)), BARK)


## ทิศออกนอกทางของขอบช่วงนี้
static func _outward(a: Vector2, b: Vector2, area: PathArea) -> Vector2:
	var out := (b - a).orthogonal().normalized()
	return -out if area.has((a + b) / 2.0 + out * (LOG_IN + 0.05)) else out


## เส้นโค้งห่างจากแนวตรงระหว่างสองจุดเท่าไร
static func _bow(rim: PackedVector2Array, from: float, to: float) -> float:
	var middle := _point(rim, (from + to) / 2.0)
	return Geometry2D.get_closest_point_to_segment(middle, _point(rim, from), _point(rim, to)).distance_to(middle)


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
