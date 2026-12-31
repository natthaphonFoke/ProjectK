class_name Earthworks
extends RefCounted
## ปรับที่ดินตามที่ผู้เล่นสั่ง: ยกเนิน ลดเนิน ขุดน้ำ ถมน้ำ
## รักษากติกาของ Land ไว้เสมอ: ช่องที่ระดับต่างกันมีหน้าผาหรือทางลาดคั่น และน้ำไม่ล้นลงข้างเนิน

enum Work { RAISE, LOWER, DIG, FILL, RESTORE }
enum Problem { OK, OUT_OF_BOUNDS, NOT_HERE, IN_USE, NEAR_WATER, NEAR_MOUNTAIN, TOO_HIGH, WOULD_SPILL, CANT_AFFORD, WOULD_SHUT_IN, IN_FOG, CHANGED_SINCE, CANT_PAY, CANT_REACH }

## ของที่ใช้ต่อช่อง
const COSTS: Dictionary[int, Dictionary] = {
	Work.RAISE: {Goods.Kind.STONE: 2}, Work.LOWER: {Goods.Kind.WOOD: 1},
	Work.DIG: {Goods.Kind.WOOD: 2}, Work.FILL: {Goods.Kind.STONE: 2},
	# ยางลบไม่คิดของ และไม่คืนของที่ใช้ไป ถ้าอยากได้คืนให้กดย้อน
	Work.RESTORE: {}}
## เนินที่ผู้เล่นยกได้สูงสุดกี่ชั้น
const HIGHEST := 3


static func cost_of(work: Work, count: int) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	for kind: int in COSTS[work]:
		cost[kind] = COSTS[work][kind] * count
	return cost


## ระดับที่พู่กันทำงาน ตามช่องที่เริ่มกด ยกเนินทำกับพื้นที่อยู่ระดับเดียวกัน ลดเนินทำกับชั้นบนสุดใต้พู่กัน
static func base_of(town: Town, at: Vector2i, cells: Array[Vector2i], work: Work) -> int:
	var world := town.world
	var level := world.level_at(at)
	if work == Work.LOWER:
		for cell in cells:
			if world.is_plain(cell):
				level = maxi(level, world.level_at(cell))
	return level


## ช่องนี้ทำได้ไหม base มาจาก base_of ใช้เฉพาะยกกับลดเนิน
static func check(town: Town, cell: Vector2i, work: Work, base := 0) -> Problem:
	var world := town.world
	if not world.in_bounds(cell):
		return Problem.OUT_OF_BOUNDS
	if town.is_hidden(cell):
		return Problem.IN_FOG
	if work == Work.RESTORE:
		if not town.land_log.is_shaped(world, cell):
			return Problem.NOT_HERE
		return check(town, cell, town.land_log.way_back(world, cell), world.level_at(cell))
	var terrain := world.terrain_at(cell)
	var is_right := world.is_plain(cell)
	match work:
		Work.RAISE:
			is_right = world.level_at(cell) == base and (is_right or terrain in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.SLOPE])
		Work.LOWER:
			is_right = is_right and world.level_at(cell) == base and base > 0
		Work.FILL:
			is_right = terrain == WorldMap.Terrain.WATER
	if not is_right:
		return Problem.NOT_HERE
	if work == Work.RAISE and base >= HIGHEST:
		return Problem.TOO_HIGH
	if not _is_unused(town, cell):
		return Problem.IN_USE
	var around := _around(cell)
	if around.any(func(near: Vector2i) -> bool: return world.terrain_at(near) == WorldMap.Terrain.PEAK):
		return Problem.NEAR_MOUNTAIN
	match work:
		Work.RAISE:
			return _check_raise(town, around, base)
		Work.LOWER:
			return _check_lower(town, around)
		Work.DIG:
			return _check_dig(town, cell, around)
		Work.FILL:
			for part in _fall_of(world, cell):
				if not _is_unused(town, part):
					return Problem.IN_USE
	return Problem.OK


## ช่องที่ทำได้จากที่ระบายไว้
static func able(town: Town, cells: Array[Vector2i], work: Work, base := 0) -> Array[Vector2i]:
	if work == Work.RESTORE:
		# สระบนเนินต้องถมก่อนจึงลดเนินได้ restore() ไล่ทีละขั้นเอง
		return cells.filter(func(cell: Vector2i) -> bool: return town.land_log.is_shaped(town.world, cell) and _is_unused(town, cell))
	return cells.filter(func(cell: Vector2i) -> bool: return check(town, cell, work, base) == Problem.OK)


## เปลี่ยนที่ดินจริง cells ต้องผ่าน able แล้ว คืนทุกช่องที่เปลี่ยน ไม่คิดราคาและไม่แจ้งใคร เรียกผ่าน Simulation.work_land
static func apply(town: Town, cells: Array[Vector2i], work: Work) -> Array[Vector2i]:
	var world := town.world
	var changed: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		match work:
			Work.RAISE:
				world.set_level(cell, world.level_at(cell) + 1)
				if not world.is_plain(cell):
					world.set_terrain(cell, WorldMap.Terrain.GRASS)
			Work.LOWER:
				world.set_level(cell, world.level_at(cell) - 1)
			Work.DIG:
				var step := _brink(world, cell)
				world.set_terrain(cell, WorldMap.Terrain.WATER)
				if step:
					world.set_terrain(cell + step, WorldMap.Terrain.WATER)
					changed[cell + step] = true
			Work.FILL:
				for part in _fall_of(world, cell):
					world.set_terrain(part, WorldMap.Terrain.GRASS)
					changed[part] = true
		changed[cell] = true
	for cell in _mend(world, changed):
		changed[cell] = true
	return changed.keys()


## ยางลบ: พาทุกช่องกลับไปเป็นที่ดินเดิมทีละขั้น ใช้งานเดิมทั้งสี่จึงไม่ผิดกติกาของที่ดิน คืนช่องที่เปลี่ยน
static func restore(town: Town, cells: Array[Vector2i]) -> Array[Vector2i]:
	var world := town.world
	var changed: Dictionary[Vector2i, bool] = {}
	for turn in (HIGHEST + 1) * 2:
		var is_done := true
		for work: Work in [Work.FILL, Work.LOWER, Work.RAISE, Work.DIG]:
			var by_level: Dictionary[int, Array] = {}
			for cell in cells:
				if world.in_bounds(cell) and town.land_log.is_shaped(world, cell) and town.land_log.way_back(world, cell) == work:
					by_level.get_or_add(world.level_at(cell), []).append(cell)
			for level in by_level:
				var here: Array[Vector2i] = []
				here.assign(by_level[level])
				here = able(town, here, work, level)
				if not here.is_empty():
					is_done = false
					for cell in apply(town, here, work):
						changed[cell] = true
		if is_done:
			break
	return changed.keys()


## คืนช่องที่จดไว้ให้เป็นอย่างที่จด CHANGED_SINCE ถ้ามีของมาวางหรือที่ดินเปลี่ยนไปแล้ว
static func put(town: Town, from: Dictionary, to: Dictionary) -> Problem:
	var world := town.world
	for cell: Vector2i in from:
		if not _is_unused(town, cell) or world.level_at(cell) != from[cell].y or _shape_of(world.terrain_at(cell)) != _shape_of(from[cell].x):
			return Problem.CHANGED_SINCE
	for cell: Vector2i in from:
		var goal: Vector3i = to[cell]
		var is_same: bool = world.terrain_at(cell) == from[cell].x and world.remaining_at(cell) == from[cell].z
		world.set_level(cell, goal.y)
		# ต้นไม้ที่ตัดไปแล้วหลังจากนั้นไม่กลับมา
		if is_same or _shape_of(goal.x) != 0:
			world.set_terrain(cell, goal.x)
			world.set_remaining(cell, goal.z)
		elif _shape_of(world.terrain_at(cell)) != 0:
			world.set_terrain(cell, WorldMap.Terrain.GRASS)
	return Problem.OK


## 0 คือที่ราบทุกแบบ นอกนั้นแยกตามชนิด
static func _shape_of(terrain: int) -> int:
	return 0 if terrain <= WorldMap.Terrain.ROCK else terrain


## ช่องล่างที่จะกลายเป็นหน้าผาต้องว่าง และไม่ใช่น้ำ
static func _check_raise(town: Town, around: Array[Vector2i], base: int) -> Problem:
	var world := town.world
	for near in around:
		if not world.in_bounds(near):
			continue
		if world.is_water(near) and world.level_at(near) <= base:
			return Problem.NEAR_WATER
		if world.level_at(near) < base:
			return Problem.TOO_HIGH
		if world.level_at(near) == base and not _is_unused(town, near):
			return Problem.IN_USE
	for near in _around_of(around):
		if world.terrain_at(near) == WorldMap.Terrain.SLOPE and town.has_road(near):
			return Problem.IN_USE
	return Problem.OK


static func _check_lower(town: Town, around: Array[Vector2i]) -> Problem:
	for near in around:
		if town.is_water(near):
			return Problem.NEAR_WATER
		if town.is_stairs(near):
			return Problem.IN_USE
	for near in _around_of(around):
		if town.world.terrain_at(near) == WorldMap.Terrain.SLOPE and town.has_road(near):
			return Problem.IN_USE
	return Problem.OK


## น้ำอยู่กลางที่ราบ หรือริมผาตรงๆ ซึ่งจะไหลลงเป็นน้ำตก
static func _check_dig(town: Town, cell: Vector2i, around: Array[Vector2i]) -> Problem:
	var world := town.world
	var is_brink := false
	for near in around:
		if not world.in_bounds(near):
			continue
		if town.is_stairs(near) or world.terrain_at(near) == WorldMap.Terrain.SLOPE:
			return Problem.IN_USE
		is_brink = is_brink or world.level_at(near) < world.level_at(cell)
	if is_brink:
		var step := _brink(world, cell)
		if step == Vector2i.ZERO:
			return Problem.WOULD_SPILL
		if not _is_unused(town, cell + step) or not _is_unused(town, cell + step * 2):
			return Problem.IN_USE
	return Problem.OK


## ทิศที่น้ำจากช่องนี้จะตกลงผาตรงๆ ศูนย์ถ้าไม่อยู่ริมผาหรือจะล้นหลายทาง
static func _brink(world: WorldMap, cell: Vector2i) -> Vector2i:
	var level := world.level_at(cell)
	for step in Town.NEIGHBORS:
		var side := Vector2i(step.y, step.x)
		var foot := cell + step
		if world.terrain_at(foot) != WorldMap.Terrain.CLIFF or world.level_at(foot) != level - 1 or not world.is_plain(foot + step) or world.level_at(foot + step) != level - 1:
			continue
		var is_straight := true
		for way: Vector2i in [side, -side]:
			is_straight = is_straight and world.level_at(foot + way) == level - 1 and world.level_at(cell + way) == level and world.level_at(cell + way - step) == level \
				and (world.terrain_at(foot + way) == WorldMap.Terrain.CLIFF or world.is_water(foot + way))
		if is_straight and world.level_at(cell - step) == level:
			return step
	return Vector2i.ZERO


## น้ำช่องนี้และช่องที่ต่อกันเป็นน้ำตกเดียวกัน ถมช่องเดียวแล้วเหลือน้ำตกครึ่งเดียวไม่ได้
static func _fall_of(world: WorldMap, cell: Vector2i) -> Array[Vector2i]:
	var parts: Array[Vector2i] = [cell]
	var head := 0
	while head < parts.size():
		for step in Town.NEIGHBORS:
			var next := parts[head] + step
			if next not in parts and world.in_bounds(next) and world.is_water(next) and world.level_at(next) != world.level_at(parts[head]):
				parts.append(next)
		head += 1
	return parts


## ใส่และเอาหน้าผาออกรอบที่ที่เปลี่ยน ทางลาดที่ขึ้นไม่ได้แล้วหายไป
static func _mend(world: WorldMap, changed: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var near_by: Dictionary[Vector2i, bool] = {}
	for cell in changed:
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(3)):
			if world.in_bounds(near):
				near_by[near] = true
	var mended: Array[Vector2i] = []
	# ทางลาดก่อน เพราะช่องที่เลิกเป็นทางลาดอาจต้องเป็นหน้าผา ทำซ้ำเพราะทางลาดยาวสองช่อง
	for turn in 2:
		var broken: Array[Vector2i] = []
		for cell in near_by:
			if world.terrain_at(cell) == WorldMap.Terrain.SLOPE and not _is_ramp(world, cell):
				broken.append(cell)
		for cell in broken:
			world.set_terrain(cell, WorldMap.Terrain.GRASS)
			mended.append(cell)
	for cell in near_by:
		var terrain := world.terrain_at(cell)
		if terrain in [WorldMap.Terrain.SLOPE, WorldMap.Terrain.WATER, WorldMap.Terrain.PEAK]:
			continue
		var is_under := _around(cell).any(func(near: Vector2i) -> bool:
			return world.in_bounds(near) and world.terrain_at(near) != WorldMap.Terrain.PEAK and world.level_at(near) > world.level_at(cell))
		if is_under != (terrain == WorldMap.Terrain.CLIFF):
			world.set_terrain(cell, WorldMap.Terrain.CLIFF if is_under else WorldMap.Terrain.GRASS)
			mended.append(cell)
	return mended


## ทางลาดยาวสองช่อง ล่างติดที่ราบเดิม บนติดที่ราบที่สูงกว่าหนึ่งชั้น
static func _is_ramp(world: WorldMap, cell: Vector2i) -> bool:
	var up := world.uphill(cell)
	if up == Vector2i.ZERO:
		return false
	var is_top := world.terrain_at(cell + up) != WorldMap.Terrain.SLOPE
	var other := cell - up if is_top else cell + up
	var foot := cell - up * (2 if is_top else 1)
	return world.terrain_at(other) == WorldMap.Terrain.SLOPE and world.level_at(other) == world.level_at(cell) \
		and world.is_plain(foot) and world.level_at(foot) == world.level_at(cell)


static func _is_unused(town: Town, cell: Vector2i) -> bool:
	return not town.has_road(cell) and town.building_at(cell) == null and town.decor_at(cell) == &"" and not town.quarter.has(cell)


static func _around(cell: Vector2i) -> Array[Vector2i]:
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1))


static func _around_of(cells: Array[Vector2i]) -> Array[Vector2i]:
	var wide := Rect2i(cells[0], Vector2i.ONE)
	for cell in cells:
		wide = wide.expand(cell)
	return Town.cells_in(Rect2i(wide.position - Vector2i.ONE, wide.size + Vector2i(3, 3)))
