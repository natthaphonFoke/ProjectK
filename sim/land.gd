class_name Land
extends RefCounted
## ปั้นที่ดินของแผนที่ใหม่: เนินราบเป็นชั้นๆ มีหน้าผาคั่น ทางลาดขึ้นทุกเนิน ภูเขาหิมะหนึ่งลูก ลำธารที่ตกลงมาทีละชั้น
## แล้วเป็นแม่น้ำอ้อมข้างเมืองไปออกอีกฝั่ง
## ช่องที่ระดับต่างกันมีหน้าผาหรือทางลาดคั่นเสมอ ช่องหน้าผาอยู่ระดับล่าง พื้นที่ราบจึงราบจริงทั้งช่อง

## กลางแผนที่ราบเสมอไว้ตั้งเมือง
const CLEARING := 10.5
## ภูเขาอยู่ห่างกลางแผนที่กี่ส่วนของความกว้าง และรัศมีกี่ช่อง
const MOUNTAIN_AT := 0.385
const MOUNTAIN := 8.0
const FOOT := Vector2(17.0, 11.5)
## ยอดเขาสูงกว่าเนินที่ตีนเขากี่ชั้น
const SUMMIT := 11.0
## ยอดเล็กข้างยอดใหญ่: ห่างกี่ช่อง รัศมี และสูงกี่ส่วนของยอดใหญ่
const SHOULDERS: Array[Vector3] = [Vector3(4.2, 5.6, 0.62), Vector3(4.8, 4.6, 0.42)]
## เนินอื่นๆ ตามลายสุ่ม
const HILL := 0.30
const HIGH_HILL := 0.52
const SMALLEST := 22
## น้ำตกสูงที่ไหลจากภูเขากี่ชั้น
const SPRING := 3
## ทางลาดที่สองของเนินใหญ่ห่างจากอันแรกกี่ช่อง
const SECOND_RAMP := 13.0
## สะพานเก่าข้ามแม่น้ำ: แม่น้ำตรงนั้นกว้างได้กี่ช่อง และสองสะพานห่างกันอย่างน้อยเท่าไร
const LONGEST_BRIDGE := 4
const BRIDGES_APART := 15.0
const BRIDGES := 3
const SMOOTHING := 2
const SMALLEST_POND := 7
## ซากโบราณ: กี่แห่ง ห่างกลางเมืองและห่างกันกี่ช่อง รอบๆ เป็นป่าอย่างน้อยกี่ช่องใน 5x5
const RUINS := 3
const RUIN_FAR := Vector2(13.0, 27.0)
const RUINS_APART := 13.0
const RUIN_TREES := 15

var _world: WorldMap
var _size: Vector2i
var _rng := RandomNumberGenerator.new()
var _wander := FastNoiseLite.new()
var _levels: Dictionary[Vector2i, int] = {}
var _peaks: Dictionary[Vector2i, float] = {}
var _center := Vector2.ZERO
var _mountain := Vector2.ZERO
## ชั้นสูงสุดของที่ราบ และผืนที่กว้างทุกกี่ช่องมีทางลาดเพิ่มหนึ่งแห่ง 0 คือไม่เพิ่ม (GreatLand ตั้งเอง)
var _highest := 2
var _ramp_share := 0
## ต้นน้ำของแม่น้ำอยู่ใกล้จุดนี้ที่สุด
var _spring_near := Vector2.ZERO


static func shape(world: WorldMap, map_seed: int) -> void:
	Land.new()._shape(world, map_seed)


func _shape(world: WorldMap, map_seed: int) -> void:
	_world = world
	_size = world.size
	_rng.seed = map_seed * 31 + 7
	_wander.seed = map_seed + 9
	_wander.frequency = 0.055
	_center = world.middle()
	_dry_puddles()
	_pick_mountain()
	_plan_levels()
	_make_cliffs()
	_make_ramps()
	_spring_near = _center
	_make_stream()
	_hide_ruins()


## แอ่งน้ำเล็กจิ๋วดูเป็นหลุม ไม่ใช่สระ
func _dry_puddles() -> void:
	var seen: Dictionary[Vector2i, bool] = {}
	for cell in _all():
		if seen.has(cell) or _world.terrain_at(cell) != WorldMap.Terrain.WATER:
			continue
		var pond: Array[Vector2i] = [cell]
		seen[cell] = true
		var head := 0
		while head < pond.size():
			for step in Town.NEIGHBORS:
				var next := pond[head] + step
				if _world.is_water(next) and not seen.has(next):
					seen[next] = true
					pond.append(next)
			head += 1
		if pond.size() < SMALLEST_POND:
			for wet in pond:
				_put(wet, WorldMap.Terrain.GRASS)


## ลองหลายทิศ เอาทิศที่ภูเขาทับน้ำน้อยที่สุด
func _pick_mountain() -> void:
	var start := _rng.randf() * TAU
	var best := INF
	for i in 12:
		var at := _center + Vector2.from_angle(start + TAU * i / 12.0) * _size.x * MOUNTAIN_AT * 1.12
		at = at.clamp(Vector2(6, 6), Vector2(_size) - Vector2(7, 7))
		var wet := 0
		for cell in Town.cells_in(Rect2i(Vector2i(at) - Vector2i(11, 11), Vector2i(23, 23))):
			wet += int(_world.terrain_at(cell) == WorldMap.Terrain.WATER)
		if wet + i * 4 < best:
			best = wet + i * 4
			_mountain = at


func _far(cell: Vector2i) -> float:
	return Vector2(cell).distance_to(_mountain) + _wander.get_noise_2d(cell.x * 1.6 + 90.0, cell.y * 1.6) * 5.0


func _plan_levels() -> void:
	var wish: Dictionary[Vector2i, float] = {}
	for cell in _all():
		var level := 0.0
		var from_center := Vector2(cell).distance_to(_center)
		var far := _far(cell)
		var bump := _wander.get_noise_2d(cell.x, cell.y)
		if far < FOOT.y or bump > HIGH_HILL:
			level = 2.0
		elif far < FOOT.x or bump > HILL:
			level = 1.0
		if from_center < CLEARING + 1.5:
			level = 0.0
		elif from_center < CLEARING + 5.0:
			level = minf(level, 1.0)
		wish[cell] = level
	for i in SMOOTHING:
		wish = _blur(wish)
	for cell in wish:
		_levels[cell] = clampi(roundi(wish[cell]), 0, 2)
	_drop_slivers()
	for cell in _levels:
		if _levels[cell] > 0 and _world.terrain_at(cell) == WorldMap.Terrain.WATER:
			_put(cell, WorldMap.Terrain.GRASS)
	# ตัวภูเขาโผล่กลางเนินสูง เว้นชั้นราบรอบตีนเขาไว้
	var lean := _rng.randf() * TAU
	for cell in _all():
		var far := Vector2(cell).distance_to(_mountain) + _wander.get_noise_2d(cell.x * 2.4, cell.y * 2.4 + 50.0) * 3.0
		if far < MOUNTAIN and _around(cell, 2).all(func(near: Vector2i) -> bool: return _levels.get(near, 2) == 2):
			var rise := pow(1.0 - far / MOUNTAIN, 1.5)
			for i in SHOULDERS.size():
				var at := _mountain + Vector2.from_angle(lean + i * 2.3) * SHOULDERS[i].x
				rise = maxf(rise, pow(maxf(0.0, 1.0 - Vector2(cell).distance_to(at) / SHOULDERS[i].y), 1.3) * SHOULDERS[i].z)
			_peaks[cell] = 2.0 + 0.8 + SUMMIT * rise


## เนินแคบกว่าสามช่องและแหว่งเล็กๆ หายไป
func _drop_slivers() -> void:
	for level in range(1, _highest + 1):
		var inside := func(cell: Vector2i) -> bool: return _levels.get(cell, 0) >= level
		var core: Dictionary[Vector2i, bool] = {}
		for cell in _all():
			if _around(cell, 1).all(inside) and (level == 1 or _around(cell, 3).all(func(near: Vector2i) -> bool: return _levels.get(near, level - 1) >= level - 1)):
				core[cell] = true
		for cell in _all():
			if _levels[cell] >= level and not _around(cell, 1).any(func(near: Vector2i) -> bool: return core.has(near)):
				_levels[cell] = level - 1


func _blur(values: Dictionary[Vector2i, float]) -> Dictionary[Vector2i, float]:
	var smooth: Dictionary[Vector2i, float] = {}
	for cell in values:
		var sum := 0.0
		for near in _around(cell, 1):
			sum += values.get(near, values[cell])
		smooth[cell] = sum / 9.0
	return smooth


## ช่องล่างที่ติดช่องที่สูงกว่าเป็นหน้าผา เนินเล็กเกินไปหรือขึ้นไม่ได้ถูกปรับให้ราบ
func _make_cliffs() -> void:
	for tries in 6:
		var is_done := true
		for level in range(_highest, 0, -1):
			for part in _parts(level):
				if part.size() < SMALLEST or _ramps_of(part, level).is_empty():
					is_done = false
					for cell in part:
						_levels[cell] = level - 1
						_peaks.erase(cell)
		if is_done:
			break
	for cell in _all():
		_world.set_level(cell, _levels[cell])
		if _is_cliff(cell):
			_put(cell, WorldMap.Terrain.CLIFF)
	for cell in _peaks:
		_put(cell, WorldMap.Terrain.PEAK)
		_world.set_level(cell, clampi(roundi(_peaks[cell]), 3, 14))


func _is_cliff(cell: Vector2i) -> bool:
	return _around(cell, 1).any(func(near: Vector2i) -> bool: return _levels.get(near, 0) > _levels[cell])


## ที่ราบระดับนี้ที่เดินต่อกันได้ แยกเป็นผืน
func _parts(level: int) -> Array[Array]:
	var left: Dictionary[Vector2i, bool] = {}
	for cell in _all():
		if _levels[cell] == level and not _is_cliff(cell) and not _peaks.has(cell):
			left[cell] = true
	var parts: Array[Array] = []
	while not left.is_empty():
		var first: Vector2i = left.keys()[0]
		var part: Array[Vector2i] = [first]
		left.erase(first)
		var head := 0
		while head < part.size():
			for step in Town.NEIGHBORS:
				if left.erase(part[head] + step):
					part.append(part[head] + step)
			head += 1
		parts.append(part)
	return parts


## ที่ที่ทำทางลาดกว้างสองช่องยาวสองช่องขึ้นผืนนี้ได้ แต่ละที่คือ [ช่องบน, ช่องบนข้างๆ, ทิศขึ้น] ใกล้กลางแผนที่ก่อน
func _ramps_of(part: Array, level: int) -> Array[Array]:
	var found: Array[Array] = []
	var is_flat := func(cell: Vector2i, wanted: int) -> bool:
		return _levels.get(cell, -1) == wanted and not _is_cliff(cell) and not _peaks.has(cell) and _world.terrain_at(cell) != WorldMap.Terrain.WATER
	for top: Vector2i in part:
		for up in Town.NEIGHBORS:
			var side := Vector2i(absi(up.y), absi(up.x))
			var is_fit := true
			for lane: Vector2i in [Vector2i.ZERO, side]:
				var edge := top - up + lane
				is_fit = is_fit and is_flat.call(top + lane, level) and is_flat.call(edge - up, level - 1) and is_flat.call(edge - up * 2, level - 1) \
					and _levels.get(edge, -1) == level - 1 and _is_cliff(edge) and _world.terrain_at(edge) != WorldMap.Terrain.WATER
			if is_fit:
				found.append([top - up, top - up + side, up])
	found.sort_custom(func(a: Array, b: Array) -> bool:
		var first := Vector2(a[0]).distance_to(_center)
		var second := Vector2(b[0]).distance_to(_center)
		return first < second if first != second else a[0] < b[0])
	return found


func _make_ramps() -> void:
	for level in range(1, _highest + 1):
		for part in _parts(level):
			var places := _ramps_of(part, level)
			var most := 3 + (part.size() / _ramp_share if _ramp_share > 0 else 0)
			var made: Array[Vector2i] = []
			for place in places:
				var at: Vector2i = place[0]
				if made.size() >= most or made.any(func(other: Vector2i) -> bool: return Vector2(other - at).length() < SECOND_RAMP):
					continue
				made.append(at)
				for cell: Vector2i in [place[0], place[1], place[0] - place[2], place[1] - place[2]]:
					_put(cell, WorldMap.Terrain.SLOPE)


# ===== ลำธาร

## เริ่มจากในภูเขา ตกลงแอ่งที่ตีนเขา แล้วหาทางลงทีละชั้นจนถึงน้ำหรือขอบแผนที่
func _make_stream() -> void:
	var start := Vector2i(-1, -1)
	var inward := Vector2i.ZERO
	var nearest := INF
	for cell in _peaks:
		for step in Town.NEIGHBORS:
			var pool := cell + step
			if _world.terrain_at(pool) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK] and _peaks.has(cell - step) and _peaks.has(cell - step * 2) \
					and _peaks.has(cell + Vector2i(step.y, step.x)) and _peaks.has(cell - Vector2i(step.y, step.x)) \
					and Vector2(pool).distance_to(_spring_near) < nearest:
				nearest = Vector2(pool).distance_to(_spring_near)
				start = pool
				inward = -step
	if start.x < 0:
		return
	var way := _way_down(start)
	if way.is_empty():
		return
	var top := _levels[start] + SPRING
	for i: int in [1, 2]:
		var cell := start + inward * i
		_put(cell, WorldMap.Terrain.WATER)
		_world.set_level(cell, top)
		for near in _around(cell, 1):
			if _peaks.has(near) and _world.terrain_at(near) == WorldMap.Terrain.PEAK:
				_world.set_level(near, maxi(_world.level_at(near), top + int(i == 2)))
	for cell in way:
		_put(cell, WorldMap.Terrain.WATER)
	# แอ่งใต้น้ำตกใหญ่ และช่วงล่างกว้างขึ้นเป็นแม่น้ำเล็ก
	for near in _around(start, 1):
		if _is_plain(near):
			_put(near, WorldMap.Terrain.WATER)
	_widen(way)
	_find_bridges(way)


func _widen(way: Array[Vector2i]) -> void:
	for i in way.size():
		var cell: Vector2i = way[i]
		if _levels[cell] > 0 or i == 0:
			continue
		var step: Vector2i = way[i] - way[i - 1]
		var beside := cell + Vector2i(absi(step.y), absi(step.x))
		if _is_plain(beside) and Vector2(beside).distance_to(_center) > CLEARING * 0.7:
			_put(beside, WorldMap.Terrain.WATER)


## แม่น้ำออกจากแผนที่ตรงช่องขอบนี้ได้ไหม
func _is_mouth(cell: Vector2i) -> bool:
	var is_edge := cell.x == 0 or cell.y == 0 or cell.x == _size.x - 1 or cell.y == _size.y - 1
	return is_edge and (Vector2(cell) - _center).dot(_mountain - _center) < 0.0


## ที่ที่แม่น้ำแคบและสองฝั่งโล่ง ใกล้กลางแผนที่ก่อน
func _find_bridges(way: Array[Vector2i]) -> void:
	var found: Array[Array] = []
	for cell in way:
		if _levels[cell] > 0:
			continue
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var from := cell
			while _is_low_water(from):
				from -= step
			var path: Array[Vector2i] = [from]
			while path.size() < LONGEST_BRIDGE + 2 and _is_low_water(path[-1] + step):
				path.append(path[-1] + step)
			path.append(path[-1] + step)
			if path.size() <= LONGEST_BRIDGE + 2 and [from, from - step, path[-1], path[-1] + step].all(func(bank: Vector2i) -> bool: return _is_plain(bank) and _world.terrain_at(bank) != WorldMap.Terrain.ROCK):
				found.append(path)
	found.sort_custom(func(a: Array, b: Array) -> bool:
		var first := Vector2(a[0]).distance_to(_center) + a.size() * 2.0
		var second := Vector2(b[0]).distance_to(_center) + b.size() * 2.0
		return first < second if first != second else a[0] < b[0])
	for path in found:
		if _world.old_bridges.size() >= BRIDGES:
			break
		if _world.old_bridges.any(func(other: Array) -> bool: return Vector2(other[0] - path[0]).length() < BRIDGES_APART):
			continue
		_world.old_bridges.append(path)
		for end: Vector2i in [path[0], path[-1]]:
			_put(end, WorldMap.Terrain.GRASS)


func _is_low_water(cell: Vector2i) -> bool:
	return _world.in_bounds(cell) and _world.terrain_at(cell) == WorldMap.Terrain.WATER and _levels[cell] == 0


## ที่ราบที่ไม่ติดหน้าผา ขยายน้ำไปได้
func _is_plain(cell: Vector2i) -> bool:
	return _world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK] \
		and _around(cell, 1).all(func(near: Vector2i) -> bool: return _world.in_bounds(near) and _levels[near] == _levels[cell] and _world.terrain_at(near) != WorldMap.Terrain.SLOPE)


func _way_down(start: Vector2i) -> Array[Vector2i]:
	var cost: Dictionary[Vector2i, float] = {start: 0.0}
	var came: Dictionary[Vector2i, Vector2i] = {}
	var open: Array[Vector2i] = [start]
	while not open.is_empty():
		var best := 0
		for i in open.size():
			if cost[open[i]] < cost[open[best]]:
				best = i
		var cell := open[best]
		open.remove_at(best)
		var terrain := _world.terrain_at(cell)
		if _levels[cell] == 0 and terrain != WorldMap.Terrain.CLIFF and _is_mouth(cell):
			var way: Array[Vector2i] = [cell]
			while came.has(way[-1]):
				way.append(came[way[-1]])
			way.reverse()
			return way
		for step in Town.NEIGHBORS:
			var next := cell + step
			if not _world.in_bounds(next) or not _can_flow(cell, next, step):
				continue
			var price := cost[cell] + _price(next)
			if price < cost.get(next, INF):
				cost[next] = price
				came[next] = cell
				if next not in open:
					open.append(next)
	return []


## ไหลบนที่ราบระดับเดียวกัน หรือตกหน้าผาตรงๆ ลงไปหนึ่งชั้น
func _can_flow(from: Vector2i, to: Vector2i, step: Vector2i) -> bool:
	var kind := _world.terrain_at(to)
	if kind in [WorldMap.Terrain.PEAK, WorldMap.Terrain.SLOPE]:
		return false
	if _levels[to] > _levels[from]:
		return false
	if _world.terrain_at(from) == WorldMap.Terrain.CLIFF:
		# พ้นหน้าผาแล้วต้องถึงที่ราบล่าง
		return kind != WorldMap.Terrain.CLIFF and _levels[to] == _levels[from]
	if kind == WorldMap.Terrain.CLIFF:
		var side := Vector2i(step.y, step.x)
		return _levels[to] == _levels[from] - 1 and _world.in_bounds(to + step) and _levels[to + step] == _levels[to] and _world.terrain_at(to + step) != WorldMap.Terrain.CLIFF \
			and _levels.get(from + side, -1) == _levels[from] and _levels.get(from - side, -1) == _levels[from] \
			and _world.terrain_at(to + side) == WorldMap.Terrain.CLIFF and _world.terrain_at(to - side) == WorldMap.Terrain.CLIFF
	# ริมหน้าผาบนเนินน้ำจะล้นลงข้าง ต้องตกตรงๆ เท่านั้น
	return _levels[to] == _levels[from]


func _price(cell: Vector2i) -> float:
	var near_town := maxf(0.0, CLEARING + 1.0 - Vector2(cell).distance_to(_center)) * 3.0
	var is_brink := _around(cell, 1).any(func(near: Vector2i) -> bool: return _levels.get(near, 0) < _levels[cell])
	if _world.terrain_at(cell) == WorldMap.Terrain.WATER:
		return 0.8 + near_town
	# แม่น้ำเลี่ยงแนวที่แพง จึงคดเคี้ยว
	return 1.0 + absf(_wander.get_noise_2d(cell.x * 2.2, cell.y * 2.2)) * 16.0 + near_town + (4.0 if is_brink else 0.0)


## ซากอยู่กลางลานเล็กในป่าทึบ ไม่ติดน้ำหรือหน้าผา
func _hide_ruins() -> void:
	var spots: Array[Vector2i] = []
	var trees: Dictionary[Vector2i, int] = {}
	for cell in _all():
		var far := Vector2(cell).distance_to(_center)
		if far < RUIN_FAR.x or far > RUIN_FAR.y or not _is_plain(cell) or _world.terrain_at(cell) == WorldMap.Terrain.ROCK:
			continue
		var near := _around(cell, 2)
		if near.any(func(at: Vector2i) -> bool: return not _world.is_plain(at) or _levels[at] != _levels[cell]):
			continue
		trees[cell] = near.filter(func(at: Vector2i) -> bool: return _world.terrain_at(at) == WorldMap.Terrain.FOREST).size()
		if trees[cell] >= RUIN_TREES:
			spots.append(cell)
	# ป่าทึบที่สุดก่อน เท่ากันให้ใกล้เมืองกว่า
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if trees[a] != trees[b]:
			return trees[a] > trees[b]
		var first := Vector2(a).distance_squared_to(_center)
		var second := Vector2(b).distance_squared_to(_center)
		return first < second if first != second else a < b)
	for cell in spots:
		if _world.old_ruins.size() >= RUINS:
			break
		if _world.old_ruins.any(func(other: Vector2i) -> bool: return Vector2(other - cell).length() < RUINS_APART):
			continue
		_world.old_ruins.append(cell)
		for near in _around(cell, 1):
			_put(near, WorldMap.Terrain.GRASS)


func _put(cell: Vector2i, terrain: WorldMap.Terrain) -> void:
	_world.set_terrain(cell, terrain)


func _all() -> Array[Vector2i]:
	return Town.cells_in(Rect2i(Vector2i.ZERO, _size))


func _around(cell: Vector2i, reach: int) -> Array[Vector2i]:
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(reach))
