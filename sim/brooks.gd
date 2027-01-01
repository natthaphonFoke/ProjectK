class_name Brooks
extends RefCounted
## ลำธารเล็กที่ก้าวข้ามได้ ไหลจากน้ำตกหรือตาน้ำไปลงแม่น้ำหรือบ่อ คนตักน้ำไปใช้ได้ (Water)
## หาครั้งเดียวตอนได้แผนที่ใหม่ จากน้ำ ผา และหิน ผู้เล่นปรับที่ดินทับแล้วสายนั้นหายไป มีของมาสร้างทับแล้วลอดหายไปใต้ของนั้น

## กลางแผนที่เว้นไว้ตั้งเมือง
const CLEARING := 6.0
const FALLS := 4
const SPRINGS := 4
const APART := 9.0
const SHORTEST := 4
## โลกใบใหญ่มีลำธารหนึ่งสายต่อกี่ช่อง และห่างกันกี่ช่อง
const BROOK_SHARE := 3600
const WIDE_APART := 16
const LONGEST := 34
## จุดของลำธารห่างกันกี่ช่อง
const BEAT := 0.25
const SHORTEST_RUN := 6
## ปรับที่ดินใกล้กว่านี้แล้วสายนั้นหายไป
const LOST_WITHIN := 1.8
## คุ้งน้ำ: แกว่งออกข้างกี่ช่อง คุ้งหนึ่งยาวกี่ช่อง และเฉลี่ยแนวกับช่องข้างหน้าข้างหลังกี่ช่อง
const SWING := 1.15
const BEND := Vector2(7.0, 11.0)
const BLEND := 3


class Brook:
	## จากต้นน้ำถึงปลาย หน่วยเป็นช่อง
	var points := PackedVector2Array()
	var covered: Array[bool] = []
	## จุดที่ตกผา -1 คือไม่มีน้ำตก
	var fall := -1
	## ทิศที่น้ำตกออกไป
	var out := Vector2.ZERO

	## ต้นน้ำเพิ่งผุดจากดิน ร่องยังตื้นและแคบ
	func strength(i: int) -> float:
		return smoothstep(0.0, 7.0, i + 1)


var all: Array[Brook] = []
var world: WorldMap


## ผู้เล่นปรับที่ดินตรง changed สายที่โดนหายไปทั้งสาย
func lose_near(changed: Array[Vector2i]) -> void:
	for brook: Brook in all.duplicate():
		if Array(brook.points).any(func(point: Vector2) -> bool:
				return changed.any(func(cell: Vector2i) -> bool: return point.distance_to(cell) < LOST_WITHIN)):
			all.erase(brook)


## เรียกเมื่อเมืองเปลี่ยน ท่อนไหนถูกทับอยู่บ้าง
func cover(town: Town) -> void:
	var built := built_cells(town)
	for brook in all:
		_cover(town, brook, built)


func to_data() -> Array[Dictionary]:
	var saved: Array[Dictionary] = []
	for brook in all:
		saved.append({"points": brook.points, "fall": brook.fall, "out": brook.out, "bent": true})
	return saved


## เมืองที่บันทึกก่อนลำธารเป็นของจริงไม่มีค่านี้ หาใหม่จากแผนที่
func load_data(data: Dictionary, on: WorldMap) -> void:
	if not data.has("brooks"):
		find(on)
		return
	world = on
	all.clear()
	for saved: Dictionary in data.brooks:
		var brook := Brook.new()
		brook.points = saved.points
		brook.fall = saved.fall
		brook.out = saved.out
		if not saved.has("bent"):
			_bend_old(brook)
		brook.covered.resize(brook.points.size())
		all.append(brook)


func find(on: WorldMap) -> void:
	all.clear()
	world = on
	if world.is_vast():
		_find_wide()
		return
	var size := world.size
	var patches := FastNoiseLite.new()
	patches.seed = 41
	patches.frequency = 0.085
	patches.fractal_octaves = 2
	var to_water := PackedFloat32Array()
	to_water.resize(size.x * size.y)
	measure(to_water, size, Rect2i(Vector2i.ZERO, size), func(cell: Vector2i) -> bool: return world.is_water(cell) and world.level_at(cell) == 0, true)
	var center := world.middle()
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for cell in Town.cells_in(grid.region):
		var is_wet := world.is_water(cell)
		if not is_wet and (world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] or Vector2(cell).distance_to(center) < CLEARING):
			grid.set_point_solid(cell)
		# อ้อมไปตามที่ต่ำ จึงคดเคี้ยว
		grid.set_point_weight_scale(cell, 1.0 + absf(patches.get_noise_2d(cell.x * 2.6 + 500.0, cell.y * 2.6)) * 14.0)
	var starts: Array[Array] = []
	for cell in Town.cells_in(grid.region):
		if world.terrain_at(cell) == WorldMap.Terrain.CLIFF:
			var up := world.uphill(cell)
			if up != Vector2i.ZERO and world.is_plain(cell + up * 2) and world.level_at(cell + up * 2) == world.level_at(cell) + 1 and not grid.is_point_solid(cell - up) \
					and [Vector2i(up.y, up.x), -Vector2i(up.y, up.x)].all(func(side: Vector2i) -> bool: return world.terrain_at(cell + side) == WorldMap.Terrain.CLIFF):
				starts.append([cell - up, up, hash(cell) % 1000])
		elif not grid.is_point_solid(cell) and not world.is_water(cell) and to_water[cell.y * size.x + cell.x] > SHORTEST + 1 \
				and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return world.terrain_at(cell + step) == WorldMap.Terrain.ROCK and world.in_bounds(cell + step)):
			starts.append([cell, Vector2i.ZERO, hash(cell) % 1000])
	# น้ำตกก่อน แล้วค่อยตาน้ำข้างโขดหิน
	starts.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2] if (a[1] == Vector2i.ZERO) == (b[1] == Vector2i.ZERO) else b[1] == Vector2i.ZERO)
	var made: Array[Vector2i] = []
	var falls := 0
	var springs := 0
	var tries := 0
	# แผนที่ใหญ่มีลำธารมากกว่า
	var more := 3 if world.has_zones() else 1
	for start in starts:
		var is_fall: bool = start[1] != Vector2i.ZERO
		if (falls >= FALLS * more if is_fall else springs >= SPRINGS * more) or tries > 60 * more:
			continue
		var from: Vector2i = start[0]
		if made.any(func(other: Vector2i) -> bool: return Vector2(other - from).length() < APART):
			continue
		tries += 1
		var way := _way_to_water(grid, from)
		if way.size() < SHORTEST or way.size() > LONGEST:
			continue
		made.append(from)
		_add_brook(way, start[1])
		for point in all[-1].points:
			if not world.is_water(Vector2i(point.round())):
				grid.set_point_solid(Vector2i(point.round()))
		if is_fall:
			falls += 1
		else:
			springs += 1
		# ลำธารอื่นไม่ไหลทับ
		for cell in way:
			if not world.is_water(cell):
				grid.set_point_solid(cell)


## โลกใบใหญ่: เหมือน find() แต่หาทางน้ำในกรอบเล็กรอบต้นน้ำ ไม่กางตารางทั้งโลก
func _find_wide() -> void:
	var size := world.size
	var patches := FastNoiseLite.new()
	patches.seed = 41
	patches.frequency = 0.085
	patches.fractal_octaves = 2
	var codes := world.codes()
	var to_water := WideFields.far_from(codes, WideFields.table(func(terrain: int, level: int) -> bool: return terrain == WorldMap.Terrain.WATER and level == 0), size)
	var starts: Array[Array] = []
	for i in range(size.x * 2, codes.size() - size.x * 2):
		var terrain := codes[i] & 7
		if terrain == WorldMap.Terrain.CLIFF:
			var cell := Vector2i(i % size.x, i / size.x)
			var up := world.uphill(cell)
			if up != Vector2i.ZERO and world.is_plain(cell + up * 2) and world.level_at(cell + up * 2) == world.level_at(cell) + 1 and _may_run(cell - up) \
					and [Vector2i(up.y, up.x), -Vector2i(up.y, up.x)].all(func(side: Vector2i) -> bool: return world.terrain_at(cell + side) == WorldMap.Terrain.CLIFF):
				starts.append([cell - up, up, hash(cell) % 100000])
		elif terrain == WorldMap.Terrain.ROCK:
			for step in Town.NEIGHBORS:
				var near := Vector2i(i % size.x, i / size.x) + step
				if _may_run(near) and to_water[near.y * size.x + near.x] > SHORTEST + 1:
					starts.append([near, Vector2i.ZERO, hash(near) % 100000])
	starts.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var taken: Dictionary[Vector2i, bool] = {}
	var made: Array[Vector2i] = []
	var tries := 0
	var most := size.x * size.y / BROOK_SHARE
	for start in starts:
		if made.size() >= most or tries >= most * 3:
			break
		var from: Vector2i = start[0]
		if to_water[from.y * size.x + from.x] > WideFields.MOST - 1 or taken.has(from) or made.any(func(other: Vector2i) -> bool: return (other - from).length_squared() < WIDE_APART * WIDE_APART):
			continue
		tries += 1
		var grid := AStarGrid2D.new()
		grid.region = Rect2i(from, Vector2i.ONE).grow(20).intersection(Rect2i(Vector2i.ZERO, size))
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.update()
		for cell in Town.cells_in(grid.region):
			if taken.has(cell) or not world.is_water(cell) and not _may_run(cell):
				grid.set_point_solid(cell)
			grid.set_point_weight_scale(cell, 1.0 + absf(patches.get_noise_2d(cell.x * 2.6 + 500.0, cell.y * 2.6)) * 14.0)
		var way := _way_to_water(grid, from)
		if way.size() < SHORTEST or way.size() > LONGEST:
			continue
		made.append(from)
		_add_brook(way, start[1])
		for point in all[-1].points:
			taken[Vector2i(point.round())] = true
		for cell in way:
			if not world.is_water(cell):
				taken[cell] = true


func _may_run(cell: Vector2i) -> bool:
	return world.in_bounds(cell) and world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] and Vector2(cell).distance_to(world.middle()) >= CLEARING


## ถึงน้ำที่ใกล้ที่สุดในระดับเดียวกัน ช่องสุดท้ายเป็นน้ำ
func _way_to_water(grid: AStarGrid2D, from: Vector2i) -> Array[Vector2i]:
	var goals: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(from, Vector2i.ONE).grow(20)):
		if world.is_water(cell) and world.level_at(cell) == world.level_at(from) and not world.is_fall(cell):
			goals.append(cell)
	goals.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - from).length_squared() < (b - from).length_squared() if (a - from).length_squared() != (b - from).length_squared() else a < b)
	for goal in goals.slice(0, 3):
		var way := grid.get_id_path(from, goal)
		if way.is_empty() or way.any(func(cell: Vector2i) -> bool: return world.level_at(cell) != world.level_at(from)):
			continue
		var wet := 0
		while not world.is_water(way[wet]):
			wet += 1
		return way.slice(0, wet + 1)
	return []


func _add_brook(way: Array[Vector2i], up: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(way[0])
	var line := PackedVector2Array()
	var foot := Vector2.ZERO
	if up != Vector2i.ZERO:
		# บนเนินมีลำธารสั้นๆ จากตาน้ำมาถึงปากผา
		var side := Vector2(up.y, up.x)
		var back := Vector2(way[0] + up)
		var length := 1
		while length < 5 and _is_dry(way[0] + up * (length + 2), world.level_at(way[0]) + 1):
			length += 1
		var bend := rng.randf_range(0.7, 1.1) * (1.0 if rng.randf() < 0.5 else -1.0)
		for i in range(length, 0, -1):
			var at := back + Vector2(up) * i
			var out := side * bend * sin((i - 1) * 1.15)
			line.append(at + out if _can_run(at + out, world.level_at(way[0]) + 1) else at)
		# ตกที่ปากผาด้านบน แล้วไหลในร่องที่เว้าเข้าไปในไหล่ผา
		foot = back + Vector2(up) * 0.26
	line.append_array(_meander(way, rng))
	for i in 3:
		line = _soften(line)
	var brook := Brook.new()
	brook.points = even(line)
	brook.covered.resize(brook.points.size())
	if up != Vector2i.ZERO:
		brook.out = -Vector2(up)
		var best := INF
		for i in brook.points.size():
			if brook.points[i].distance_to(foot) < best:
				best = brook.points[i].distance_to(foot)
				brook.fall = i
	all.append(brook)


## แนวตามช่องกลายเป็นคุ้งตัว S: เฉลี่ยให้มุมฉากหาย แล้วแกว่งซ้ายขวาเป็นคลื่นที่ยาวไม่เท่ากัน
## จุดไหนแกว่งแล้วไปโดนผา หิน หรือน้ำ ก็แกว่งน้อยลงจนลงได้
func _meander(way: Array[Vector2i], rng: RandomNumberGenerator) -> PackedVector2Array:
	var last := way.size() - 1
	var level := world.level_at(way[0])
	var line := PackedVector2Array([Vector2(way[0])])
	var phase := rng.randf() * TAU
	var turn := TAU / rng.randf_range(BEND.x, BEND.y)
	for i in range(1, last):
		# ใกล้ปลายสองข้างเฉลี่ยแคบลง ต้นน้ำกับปากน้ำจึงอยู่ที่เดิม
		var reach := mini(BLEND, mini(i, last - i))
		var middle := Vector2.ZERO
		for k in range(i - reach, i + reach + 1):
			middle += Vector2(way[k]) / (reach * 2 + 1)
		var along := Vector2(way[i + reach] - way[i - reach]).normalized()
		phase += turn * rng.randf_range(0.75, 1.25)
		var out := Vector2(-along.y, along.x) * sin(phase) * SWING * smoothstep(0.0, 4.0, minf(i, last - i))
		var at := Vector2(way[i])
		for part: float in [1.0, 0.65, 0.35, 0.0]:
			if _can_run(middle + out * part, level):
				at = middle + out * part
				break
		line.append(at)
	if last > 0:
		line.append(Vector2(way[last]))
	return line


## ลำธารผ่านจุดนี้ได้ไหม ริมตลิ่งต้องไม่ชนผาหรือหินด้วย
func _can_run(at: Vector2, level: int) -> bool:
	for side: Vector2 in [Vector2.ZERO, Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
		var cell := Vector2i((at + side).round())
		if not world.in_bounds(cell) or world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] or world.level_at(cell) != level:
			return false
	return at.distance_to(world.middle()) >= CLEARING


## ลำธารของเมืองที่บันทึกก่อนมีคุ้งน้ำยังหักมุมตามช่อง ดัดให้โค้งตอนโหลด
func _bend_old(brook: Brook) -> void:
	var from := brook.fall + 5 if brook.fall >= 0 else 0
	if brook.points.size() - from < SHORTEST * 4:
		return
	var way: Array[Vector2i] = []
	for i in range(from, brook.points.size(), 4):
		var cell := Vector2i(brook.points[i].round())
		if cell not in way:
			way.append(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(way[0])
	var line := _meander(way, rng)
	line[0] = brook.points[from]
	line[-1] = brook.points[-1]
	for i in 3:
		line = _soften(line)
	brook.points = brook.points.slice(0, from) + even(line)
	# ลบมุมตรงรอยต่อของท่อนเดิมกับท่อนที่ดัดใหม่
	for turn in 3:
		var eased := brook.points.duplicate()
		for i in range(maxi(brook.fall + 3, 2), brook.points.size() - 2):
			eased[i] = (brook.points[i - 2] + brook.points[i - 1] + brook.points[i] + brook.points[i + 1] + brook.points[i + 2]) / 5.0
		brook.points = eased
	brook.points = brook.points.slice(0, maxi(brook.fall + 1, 0)) + even(brook.points.slice(maxi(brook.fall + 1, 0)))


func _is_dry(cell: Vector2i, level: int) -> bool:
	return world.is_plain(cell) and world.level_at(cell) == level and world.terrain_at(cell) != WorldMap.Terrain.ROCK


## ตัดมุมให้โค้ง ปลายสองข้างอยู่ที่เดิม
static func _soften(line: PackedVector2Array) -> PackedVector2Array:
	var smooth := PackedVector2Array([line[0]])
	for i in line.size() - 1:
		smooth.append(line[i].lerp(line[i + 1], 0.25))
		smooth.append(line[i].lerp(line[i + 1], 0.75))
	smooth.append(line[-1])
	return smooth


## จุดที่ห่างกันเท่าๆ กันไปตามเส้น
static func even(line: PackedVector2Array, beat := BEAT) -> PackedVector2Array:
	var points := PackedVector2Array([line[0]])
	var left := beat
	for i in line.size() - 1:
		var from := line[i]
		var gap := from.distance_to(line[i + 1])
		while gap >= left:
			from = from.move_toward(line[i + 1], left)
			gap -= left
			points.append(from)
			left = beat
		left -= gap
	return points


## ช่องที่มีอาคาร ซอย หรือลาน หมู่บ้านที่ซอยยังเป็นทางดินลำธารไหลผ่านให้เห็น ไม่ขาดหายกลางทุ่ง
static func built_cells(town: Town) -> Dictionary[Vector2i, bool]:
	var built: Dictionary[Vector2i, bool] = {}
	for building: Building in town.buildings.values():
		for cell in building.cells():
			built[cell] = true
	if town.quarter.plan and town.era > 0:
		built.merge(town.quarter.plan.lanes)
		built.merge(town.quarter.plan.greens)
	for court in town.courts().courts:
		for cell in court.cells:
			built[cell] = true
	for yard in town.yards:
		built[yard.cell] = true
	for cell in town.decor_cells():
		built[cell] = true
	return built


## ใต้ถนนน้ำลอดท่อ ท่อนสั้นๆ ที่เหลืออยู่ดูเหมือนแอ่งน้ำขังจึงซ่อนด้วย
static func _cover(town: Town, brook: Brook, built: Dictionary[Vector2i, bool]) -> void:
	var count := brook.points.size()
	brook.covered.resize(count)
	for i in count:
		var cell := Vector2i(brook.points[i].round())
		brook.covered[i] = built.has(cell) or town.has_road(cell)
	var from := 0
	while from < count:
		var to := from
		while to < count and brook.covered[to] == brook.covered[from]:
			to += 1
		if not brook.covered[from] and to - from < SHORTEST_RUN:
			for i in range(from, to):
				brook.covered[i] = true
		from = to


## ใส่ระยะถึงช่องที่ is_source ใกล้ที่สุดลงใน far เฉพาะใน area from_edge ให้ขอบแผนที่เป็นชายทะเล
static func measure(far: PackedFloat32Array, size: Vector2i, area: Rect2i, is_source: Callable, from_edge: bool) -> void:
	const DIAGONAL := 1.414
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var edge := mini(mini(x, y), mini(size.x - 1 - x, size.y - 1 - y)) + 2.6
			far[y * size.x + x] = 0.0 if is_source.call(Vector2i(x, y)) else edge if from_edge else 99.0
	for way: int in [1, -1]:
		for j in area.size.y:
			var y := area.position.y + j if way == 1 else area.end.y - 1 - j
			for i in area.size.x:
				var x := area.position.x + i if way == 1 else area.end.x - 1 - i
				var index := y * size.x + x
				var best := far[index]
				if x - way >= 0 and x - way < size.x:
					best = minf(best, far[index - way] + 1.0)
				if y - way >= 0 and y - way < size.y:
					best = minf(best, far[index - way * size.x] + 1.0)
					if x - 1 >= 0:
						best = minf(best, far[index - way * size.x - 1] + DIAGONAL)
					if x + 1 < size.x:
						best = minf(best, far[index - way * size.x + 1] + DIAGONAL)
				far[index] = best
