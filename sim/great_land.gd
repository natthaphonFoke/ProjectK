class_name GreatLand
extends Land
## ปั้นแผนที่ใหญ่ที่แบ่งโซน (Biomes): ที่ราบลุ่มอยู่กลาง โซนอื่นเป็นผืนๆ ล้อมรอบ สุ่มตำแหน่งใหม่ทุกหมายเลขแผนที่
## แม่น้ำเริ่มจากภูเขาหิมะ ตกผาลงมาทีละชั้น ไหลผ่านที่ราบลุ่ม แล้วลงทะเลสาบหรือผ่านที่ชุ่มน้ำออกขอบแผนที่

## ผืนรอบๆ มีกี่ผืน ห่างกลางแผนที่กี่ส่วนของความกว้าง ผืนตรงมุมห่างกว่า
const AROUND := 8
const RING := 0.42
const CORNER := 0.10
const JITTER := 0.045
## ขอบของผืนคดไปมากี่ช่อง
const SWERVE := 17.0
## ทะเลสาบห่างขอบผืนและขอบแผนที่กี่ช่อง
const LAKE_RIM := Vector2(2.5, 6.0)
## ที่ตั้งหมู่บ้าน: ห่างกลางแผนที่ไม่เกินกี่ส่วน และห่างแม่น้ำกี่ช่อง ใกล้สุดคือได้หมู่บ้านริมน้ำ
const HEART_REACH := 0.17
const HEART_OFF_RIVER := Vector2(12.0, 27.0)
## ภูเขาห่างกันกี่ช่อง รัศมี สูงกี่ส่วนของ SUMMIT และมากสุดกี่ลูก
const PEAKS_APART := 11.0
const PEAK_SIZES := Vector2(6.5, 12.0)
const PEAK_RISE := Vector2(0.58, 1.12)
const MOST_PEAKS := 14
## แต่ละโซน: [น้ำเมื่อต่ำกว่า, หินเมื่อสูงกว่า, ต้นไม้เมื่อสูงกว่า] ของลายสุ่มสามผืน 9 คือไม่มี
const COVER: Dictionary[int, Vector3] = {
	Biomes.Kind.WETLAND: Vector3(-0.10, 9.0, 0.34),
	Biomes.Kind.PLAIN: Vector3(-0.46, 0.44, 0.24),
	Biomes.Kind.FOREST: Vector3(-9.0, 0.42, -0.20),
	Biomes.Kind.PLATEAU: Vector3(-9.0, 0.30, 0.36),
	Biomes.Kind.SNOW: Vector3(-9.0, 0.24, 0.16),
	Biomes.Kind.LAKE: Vector3(-9.0, 9.0, 0.20),
}
## แต่ละโซน: [ชั้นปกติ, ต่ำลงหนึ่งชั้นเมื่อลายต่ำกว่า, สูงขึ้นหนึ่งชั้นเมื่อลายสูงกว่า]
const STEPS: Dictionary[int, Vector3] = {
	Biomes.Kind.WETLAND: Vector3(0.0, -9.0, 9.0),
	Biomes.Kind.PLAIN: Vector3(0.0, -9.0, 0.44),
	Biomes.Kind.FOREST: Vector3(1.0, -0.30, 0.34),
	Biomes.Kind.PLATEAU: Vector3(2.0, -9.0, 0.34),
	Biomes.Kind.SNOW: Vector3(2.0, -9.0, 9.0),
	Biomes.Kind.LAKE: Vector3(0.0, -9.0, 9.0),
}
## ที่สูงสองชั้นอยู่ห่างที่ต่ำอย่างน้อยกี่ช่อง มีชั้นกลางคั่นให้เดินขึ้นได้
const TERRACE := 7
## ครึ่งความกว้างของแม่น้ำในที่ราบ จากตีนเนินถึงปากน้ำ
const RIVER := Vector2(0.9, 2.3)
## แผ่นดินกี่ช่องมีทางลาดเพิ่มหนึ่งแห่ง
const RAMP_SHARE := 170
const ROOM := 13.0
## หลุมที่เล็กกว่านี้ถูกถมให้เสมอรอบๆ
const SMALLEST_PIT := 46
## แม่น้ำคดเคี้ยว: แกว่งกี่ช่อง กี่คุ้ง และฝืนแนวแพงแค่ไหน
const SWINGS := 8.0
const BENDS := Vector2(1.6, 2.8)
const PULL := 1.5
const COURSE_DOTS := 48

## ผืนของโซน: ชนิดและจุดกลาง ผืนแรกคือที่ราบกลางแผนที่
var _kinds: Array[Biomes.Kind] = []
var _spots: PackedVector2Array = []
## แนวที่แม่น้ำอยากไหล จากภูเขาถึงปากน้ำ และผืนที่แม่น้ำไปลง
var _course := PackedVector2Array()
var _goal := Biomes.Kind.WETLAND
var _from_course: Dictionary[Vector2i, float] = {}
var _mountains: Array[Dictionary] = []
## ลายของแนวเขตสี และของแนวผา ไม่ทับกันพอดี
var _drift := FastNoiseLite.new()


static func form(world: WorldMap, map_seed: int) -> void:
	GreatLand.new()._form(world, map_seed)


func _form(world: WorldMap, map_seed: int) -> void:
	_world = world
	_size = world.size
	_highest = 3
	_ramp_share = RAMP_SHARE
	_rng.seed = hash([map_seed, 0x6E5])
	_wander.seed = map_seed + 9
	_wander.frequency = 0.045
	_drift.seed = map_seed + 23
	_drift.frequency = 0.024
	_drift.fractal_octaves = 3
	_lay_zones()
	_lay_course()
	world.heart = _pick_heart()
	_center = world.middle()
	for cell in _all():
		_world.set_zone(cell, _zone(cell))
	_cover_land(map_seed)
	_dry_puddles()
	_plan_levels()
	_make_cliffs()
	_make_ramps()
	_spring_near = _course[0]
	_make_stream()
	_hide_ruins()
	# เนินเตี้ยล้ำเข้ามาในทะเลสาบได้ ตรงนั้นเป็นฝั่ง
	for cell in _all():
		if _world.zone_at(cell) == Biomes.Kind.LAKE and not _world.is_water(cell):
			_world.set_zone(cell, Biomes.Kind.PLAIN)


## ภูเขากับที่ราบสูงอยู่ติดกัน มีป่าขนาบสองข้าง ฝั่งที่เหลือสุ่มเป็นทะเลสาบ ที่ชุ่มน้ำ ที่ราบ หรือป่า
func _lay_zones() -> void:
	var ring: Array[Biomes.Kind] = [Biomes.Kind.SNOW, Biomes.Kind.PLATEAU]
	if _rng.randf() < 0.45:
		ring.push_front(Biomes.Kind.SNOW)
	if _rng.randf() < 0.6:
		ring.append(Biomes.Kind.PLATEAU)
	ring.append(Biomes.Kind.FOREST)
	var low: Array[Biomes.Kind] = [Biomes.Kind.WETLAND, Biomes.Kind.LAKE if _rng.randf() < 0.75 else Biomes.Kind.PLAIN]
	var others: Array[Biomes.Kind] = [Biomes.Kind.PLAIN, Biomes.Kind.WETLAND, Biomes.Kind.LAKE, Biomes.Kind.FOREST]
	while ring.size() + low.size() < AROUND - 1:
		low.append(others[_rng.randi() % others.size()])
	for i in range(low.size() - 1, 0, -1):
		var other := _rng.randi_range(0, i)
		var kept := low[i]
		low[i] = low[other]
		low[other] = kept
	ring.append_array(low)
	ring.append(Biomes.Kind.FOREST)
	if _rng.randf() < 0.5:
		ring.reverse()
	var middle := Vector2(_size) / 2.0
	var turn := _rng.randf() * TAU
	_kinds = [Biomes.Kind.PLAIN]
	_spots = [middle + _jitter() * 1.5]
	for i in ring.size():
		var out := Vector2.from_angle(turn + TAU * i / ring.size())
		_kinds.append(ring[i])
		_spots.append(middle + out * (RING + CORNER * absf(sin(out.angle() * 2.0))) * _size.x + _jitter())


func _jitter() -> Vector2:
	return Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0)) * JITTER * _size.x


## ผืนที่จุดนี้อยู่ ขอบคดด้วยลายสุ่ม shift ต่างกันได้ขอบคนละแนว
func _spot_at(cell: Vector2i, shift: float) -> Vector2:
	return Vector2(cell) + Vector2(_drift.get_noise_2d(cell.x + shift, cell.y + shift), _drift.get_noise_2d(cell.x + shift + 400.0, cell.y - shift)) * SWERVE


## [โซน, ห่างจากผืนข้างๆ กี่ช่อง]
func _patch(cell: Vector2i, shift: float) -> Array:
	var at := _spot_at(cell, shift)
	var first := INF
	var second := INF
	var kind := _kinds[0]
	for i in _spots.size():
		var far := at.distance_to(_spots[i])
		if far < first:
			if _kinds[i] != kind:
				second = first
			first = far
			kind = _kinds[i]
		elif far < second and _kinds[i] != kind:
			second = far
	return [kind, (second - first) / 2.0]


## จากภูเขา ผ่านใกล้กลางแผนที่ ไปผืนต่ำที่อยู่ตรงข้ามที่สุด
func _lay_course() -> void:
	var middle := _spots[0]
	var from := Vector2.ZERO
	var nearest := INF
	for i in _spots.size():
		if _kinds[i] == Biomes.Kind.SNOW and _spots[i].distance_to(middle) < nearest:
			nearest = _spots[i].distance_to(middle)
			from = _spots[i]
	var to := middle
	var best := INF
	for i in range(1, _spots.size()):
		if _kinds[i] in [Biomes.Kind.LAKE, Biomes.Kind.WETLAND]:
			var facing := (_spots[i] - middle).normalized().dot((from - middle).normalized()) + _rng.randf() * 0.5
			if facing < best:
				best = facing
				to = _spots[i]
				_goal = _kinds[i]
	var start := from.lerp(middle, 0.22)
	if _goal == Biomes.Kind.WETLAND:
		# ผ่านที่ชุ่มน้ำไปออกขอบแผนที่
		to = middle + (to - middle) * 1.35
	var side := (to - start).orthogonal().normalized()
	var through := middle + side * _rng.randf_range(-9.0, 9.0)
	var bends := _rng.randf_range(BENDS.x, BENDS.y)
	var phase := _rng.randf() * TAU
	for i in COURSE_DOTS + 1:
		var t := float(i) / COURSE_DOTS
		var at := start.lerp(through, t).lerp(through.lerp(to, t), t)
		_course.append(at + side * SWINGS * sin(phase + t * TAU * bends) * smoothstep(0.0, 0.3, t))


func _off_course(at: Vector2) -> float:
	var least := INF
	for dot in _course:
		least = minf(least, dot.distance_squared_to(at))
	return sqrt(least)


func _pick_heart() -> Vector2i:
	var wish := _rng.randf_range(HEART_OFF_RIVER.x, HEART_OFF_RIVER.y)
	var best := INF
	var found := _size / 2
	for i in 60:
		var at := _spots[0] + Vector2.from_angle(_rng.randf() * TAU) * sqrt(_rng.randf()) * HEART_REACH * _size.x
		var miss := absf(_off_course(at) - wish)
		if miss < best:
			best = miss
			found = Vector2i(at.round())
	return found


func _zone(cell: Vector2i) -> Biomes.Kind:
	if Vector2(cell).distance_to(_center) < ROOM:
		return Biomes.Kind.PLAIN
	var patch := _patch(cell, 0.0)
	if patch[0] != Biomes.Kind.LAKE:
		return patch[0]
	# ทะเลสาบมีแผ่นดินล้อมทุกด้าน ตรงขอบแผนที่ด้วย
	var edge := mini(mini(cell.x, cell.y), mini(_size.x - 1 - cell.x, _size.y - 1 - cell.y))
	var rough := _drift.get_noise_2d(cell.x * 3.0, cell.y * 3.0 + 90.0) * 9.0
	return Biomes.Kind.LAKE if patch[1] + rough * 0.35 > LAKE_RIM.x and edge + rough > LAKE_RIM.y else Biomes.Kind.PLAIN


func _cover_land(map_seed: int) -> void:
	var height := FastNoiseLite.new()
	height.seed = map_seed
	height.frequency = 0.05
	var growth := FastNoiseLite.new()
	growth.seed = map_seed + 1
	growth.frequency = 0.075
	var pools := FastNoiseLite.new()
	pools.seed = map_seed + 2
	pools.frequency = 0.085
	for cell in _all():
		var zone := _world.zone_at(cell)
		var cover := COVER[zone]
		var wet := (pools if zone == Biomes.Kind.WETLAND else height).get_noise_2dv(cell)
		var terrain := WorldMap.Terrain.GRASS
		if Vector2(cell).distance_to(_center) > CLEARING:
			if zone == Biomes.Kind.LAKE or wet < cover.x:
				terrain = WorldMap.Terrain.WATER
			elif height.get_noise_2dv(cell) > cover.y:
				terrain = WorldMap.Terrain.ROCK
			elif growth.get_noise_2dv(cell) > cover.z:
				terrain = WorldMap.Terrain.FOREST
		_put(cell, terrain)


## ภูเขากระจายเต็มผืนหิมะ ลูกใหญ่สลับเล็ก มีช่องเขาระหว่างกัน ลูกแรกอยู่ใกล้ต้นแม่น้ำ
func _pick_mountain() -> void:
	var places: Array[Vector2i] = _all().filter(func(cell: Vector2i) -> bool:
		return _levels[cell] == 2 and _world.zone_at(cell) == Biomes.Kind.SNOW)
	if places.is_empty():
		return
	_mountain = _course[0]
	for tries in 240:
		if _mountains.size() >= MOST_PEAKS:
			break
		var at := Vector2(places[_rng.randi() % places.size()])
		if _mountains.is_empty():
			for i in 8:
				var other := Vector2(places[_rng.randi() % places.size()])
				if other.distance_to(_course[0]) < at.distance_to(_course[0]):
					at = other
		if _mountains.any(func(other: Dictionary) -> bool: return (other.at as Vector2).distance_to(at) < PEAKS_APART):
			continue
		var size := _rng.randf_range(PEAK_SIZES.x, PEAK_SIZES.y)
		_mountains.append({"at": at, "size": size, "lean": _rng.randf() * TAU,
			"rise": lerpf(PEAK_RISE.x, PEAK_RISE.y, inverse_lerp(PEAK_SIZES.x, PEAK_SIZES.y, size)) * _rng.randf_range(0.85, 1.1)})


func _plan_levels() -> void:
	var wish: Dictionary[Vector2i, float] = {}
	for cell in _all():
		var from_center := Vector2(cell).distance_to(_center)
		var steps := STEPS[_patch(cell, 60.0)[0] if _world.zone_at(cell) != Biomes.Kind.LAKE else Biomes.Kind.LAKE]
		var bump := _wander.get_noise_2dv(cell)
		var level := steps.x - float(bump < steps.y) + float(bump > steps.z)
		if from_center < ROOM:
			level = 0.0
		elif from_center < ROOM + 4.0:
			level = minf(level, 1.0)
		wish[cell] = level
	for i in SMOOTHING + 1:
		wish = _blur(wish)
	for cell in wish:
		_levels[cell] = clampi(roundi(wish[cell]), 0, _highest)
	_keep_terraces()
	_drop_slivers()
	_fill_pits()
	for cell in _levels:
		if _levels[cell] > 0 and _world.terrain_at(cell) == WorldMap.Terrain.WATER:
			_put(cell, WorldMap.Terrain.GRASS)
	_pick_mountain()
	for mountain in _mountains:
		_raise_mountain(mountain)
	_close_pockets()


## ที่ราบสองชั้นไม่อยู่ชิดที่ต่ำ
func _keep_terraces() -> void:
	for level in range(2, _highest + 1):
		var far := PackedFloat32Array()
		far.resize(_size.x * _size.y)
		Brooks.measure(far, _size, Rect2i(Vector2i.ZERO, _size), func(cell: Vector2i) -> bool: return _levels[cell] <= level - 2, false)
		for cell in _all():
			if _levels[cell] >= level and far[cell.y * _size.x + cell.x] < TERRACE:
				_levels[cell] = level - 1


func _raise_mountain(mountain: Dictionary) -> void:
	var at: Vector2 = mountain.at
	var size: float = mountain.size
	var is_high := func(near: Vector2i) -> bool: return _levels.get(near, 2) == 2
	for cell in Town.cells_in(Rect2i(Vector2i(at.round()), Vector2i.ONE).grow(ceili(size) + 3)):
		if not _levels.has(cell):
			continue
		var far := Vector2(cell).distance_to(at) + _wander.get_noise_2d(cell.x * 2.8, cell.y * 2.8 + 50.0) * 4.0
		if far >= size or not _around(cell, 2).all(is_high):
			continue
		var rise := pow(1.0 - maxf(far, 0.0) / size, 1.5)
		for i in SHOULDERS.size():
			var side := at + Vector2.from_angle(mountain.lean + i * 2.3) * SHOULDERS[i].x * size / MOUNTAIN
			rise = maxf(rise, pow(maxf(0.0, 1.0 - Vector2(cell).distance_to(side) / (SHOULDERS[i].y * size / MOUNTAIN)), 1.3) * SHOULDERS[i].z)
		_peaks[cell] = maxf(_peaks.get(cell, 0.0), 2.0 + 0.8 + SUMMIT * rise * float(mountain.rise))


## แอ่งเล็กที่มีแต่หน้าผาดูเป็นรู
func _fill_pits() -> void:
	for level in _highest:
		for pit in _groups(func(cell: Vector2i) -> bool: return _levels[cell] <= level):
			if pit.size() < SMALLEST_PIT:
				for cell: Vector2i in pit:
					_levels[cell] = level + 1


## ที่ราบแคบๆ ที่ภูเขาล้อมจนเดินไปไม่ถึงกลายเป็นไหล่เขา
func _close_pockets() -> void:
	var parts := _groups(func(cell: Vector2i) -> bool: return not _peaks.has(cell))
	parts.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	for part in parts.slice(1):
		for cell: Vector2i in part:
			_peaks[cell] = _levels[cell] + 0.8


## ช่องที่ผ่าน is_in และติดกัน แยกเป็นกลุ่ม
func _groups(is_in: Callable) -> Array[Array]:
	var left: Dictionary[Vector2i, bool] = {}
	for cell in _all():
		if is_in.call(cell):
			left[cell] = true
	var groups: Array[Array] = []
	while not left.is_empty():
		var first: Vector2i = left.keys()[0]
		var group: Array[Vector2i] = [first]
		left.erase(first)
		var head := 0
		while head < group.size():
			for step in Town.NEIGHBORS:
				if left.erase(group[head] + step):
					group.append(group[head] + step)
			head += 1
		groups.append(group)
	return groups


func _price(cell: Vector2i) -> float:
	if not _from_course.has(cell):
		_from_course[cell] = _off_course(Vector2(cell))
	return super(cell) + _from_course[cell] * PULL


## ไม่ไหลขวางหัวหรือตีนทางลาด
func _can_flow(from: Vector2i, to: Vector2i, step: Vector2i) -> bool:
	return super(from, to, step) and not _around(to, 1).any(func(near: Vector2i) -> bool: return _world.in_bounds(near) and _world.terrain_at(near) == WorldMap.Terrain.SLOPE)


## แม่น้ำลงทะเลสาบ หรือออกขอบแผนที่ผ่านที่ชุ่มน้ำ
func _is_mouth(cell: Vector2i) -> bool:
	if _goal == Biomes.Kind.LAKE:
		return _world.zone_at(cell) == Biomes.Kind.LAKE
	var is_edge := cell.x == 0 or cell.y == 0 or cell.x == _size.x - 1 or cell.y == _size.y - 1
	return is_edge and _world.zone_at(cell) in [Biomes.Kind.WETLAND, Biomes.Kind.PLAIN]


## ในที่ราบกว้างขึ้นเรื่อยๆ จนถึงปากน้ำ ไม่กินเข้าไปในลานของหมู่บ้าน
func _widen(way: Array[Vector2i]) -> void:
	var first := 0
	while first < way.size() and _levels[way[first]] > 0:
		first += 1
	for i in range(first + 1, way.size()):
		var wide := lerpf(RIVER.x, RIVER.y, float(i - first) / maxi(way.size() - first, 1)) + _wander.get_noise_1d(i * 6.0) * 0.8
		for near in _around(way[i], 3):
			if Vector2(near - way[i]).length() <= wide and _world.in_bounds(near) and _is_plain(near) and Vector2(near).distance_to(_center) > CLEARING * 0.7:
				_put(near, WorldMap.Terrain.WATER)
