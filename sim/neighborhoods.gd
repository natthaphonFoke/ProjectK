class_name Neighborhoods
extends RefCounted
## หาว่าบ้านไหนเป็นเพื่อนบ้านกัน และเลือกที่ตั้งลานกองไฟ

## บ้านห่างกันได้ไม่เกินกี่ช่องจึงยังเป็นเพื่อนบ้าน
const MAX_GAP := 2
## บ้านสูงสุดต่อหนึ่งลาน กลุ่มใหญ่กว่านี้มีหลายลาน
const HOMES_PER_YARD := 4
## ลานห่างจากขอบบ้านได้กี่ช่อง
const YARD_RANGE := 3
const YARD_SPACING := 3
const MIN_SEATS := 4


## ลานเดิมที่ยังใช้ได้จะอยู่ที่เดิม กองไฟจึงไม่ย้ายไปมาเมื่อสร้างของใหม่
static func find_yards(town: Town, old: Array[Yard]) -> Array[Yard]:
	var yards: Array[Yard] = []
	for group in groups_of(town):
		var waiting: Dictionary[int, Building] = {}
		for house in group:
			waiting[house.id] = house
		var kept: Array[Yard] = []
		for yard in old:
			yard.homes.assign(yard.homes.filter(func(id: int) -> bool:
				return waiting.has(id) and _can_use(town, waiting[id], yard.cell)))
			if not yard.homes.is_empty() and _is_open(town, yard.cell):
				kept.append(yard)
				for id in yard.homes:
					waiting.erase(id)
		for yard in kept:
			for house: Building in waiting.values():
				if yard.homes.size() < HOMES_PER_YARD and _can_use(town, house, yard.cell):
					yard.homes.append(house.id)
					waiting.erase(house.id)
		yards.append_array(kept)
		while not waiting.is_empty():
			var yard := _new_yard(town, waiting.values(), yards)
			if yard == null:
				break
			yards.append(yard)
			for id in yard.homes:
				waiting.erase(id)
	return yards


## กลุ่มบ้านตั้งแต่สองหลังที่อยู่ใกล้กันโดยไม่มีถนนหรืออาคารอื่นคั่น
static func groups_of(town: Town) -> Array[Array]:
	var left: Array[Building] = []
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.COTTAGE:
			left.append(building)
	var groups: Array[Array] = []
	while not left.is_empty():
		var group: Array[Building] = [left.pop_front()]
		var next := 0
		while next < group.size():
			for other: Building in left.duplicate():
				if are_neighbors(town, group[next], other):
					group.append(other)
					left.erase(other)
			next += 1
		if group.size() > 1:
			groups.append(group)
	return groups


static func are_neighbors(town: Town, a: Building, b: Building) -> bool:
	var first := a.footprint()
	var second := b.footprint()
	var from := Vector2i(maxi(first.position.x, second.position.x), maxi(first.position.y, second.position.y))
	var to := Vector2i(mini(first.end.x, second.end.x), mini(first.end.y, second.end.y))
	var gap := from - to
	# ต้องหันด้านเข้าหากัน ไม่ใช่แค่มุมชนมุม
	if mini(gap.x, gap.y) >= 0 or maxi(gap.x, gap.y) > MAX_GAP:
		return false
	var between := Rect2i(Vector2i(mini(from.x, to.x), mini(from.y, to.y)), gap.abs())
	return Town.cells_in(between).all(func(cell: Vector2i) -> bool:
		return not town.has_road(cell) and town.building_at(cell) == null \
			and town.world.terrain_at(cell) != WorldMap.Terrain.WATER)


## แปดช่องรอบลาน
static func around(cell: Vector2i) -> Array[Vector2i]:
	var cells := Town.cells_in(Rect2i(cell - Vector2i.ONE, Vector2i(3, 3)))
	cells.erase(cell)
	return cells


## นั่งบนถนนไม่ได้ และที่ในย่านบ้านเก็บไว้ให้บ้าน
static func is_seat(town: Town, cell: Vector2i) -> bool:
	return town.world.in_bounds(cell) and town.world.terrain_at(cell) != WorldMap.Terrain.WATER \
		and not town.has_road(cell) and town.building_at(cell) == null and not town.quarter.has(cell)


static func _is_open(town: Town, cell: Vector2i) -> bool:
	return town.check_cell(cell) == Town.BuildError.OK and not town.quarter.has(cell) \
		and around(cell).filter(func(c: Vector2i) -> bool: return is_seat(town, c)).size() >= MIN_SEATS


## ลานที่ใกล้บ้านที่ยังไม่มีลานมากที่สุด คืน null ถ้าไม่มีที่ว่าง
static func _new_yard(town: Town, houses: Array, yards: Array[Yard]) -> Yard:
	var seen: Dictionary[Vector2i, bool] = {}
	var best: Yard = null
	var best_score := INF
	for house: Building in houses:
		for cell in Town.cells_in(house.footprint().grow(YARD_RANGE)):
			if seen.has(cell):
				continue
			seen[cell] = true
			if not _is_open(town, cell) or yards.any(func(y: Yard) -> bool: return _spacing(y.cell, cell) < YARD_SPACING):
				continue
			var near: Array = houses.filter(func(b: Building) -> bool: return _can_use(town, b, cell))
			near.sort_custom(func(a: Building, b: Building) -> bool:
				var gap_a := _middle_distance(a, cell)
				var gap_b := _middle_distance(b, cell)
				return gap_a < gap_b if gap_a != gap_b else a.id < b.id)
			near = near.slice(0, HOMES_PER_YARD)
			if near.is_empty():
				continue
			# หลายบ้านดีกว่า แล้วจึงใกล้กว่าและมีที่นั่งมากกว่า
			var score := -100.0 * near.size()
			for b: Building in near:
				score += _middle_distance(b, cell)
			score -= 0.7 * around(cell).filter(func(c: Vector2i) -> bool: return is_seat(town, c)).size()
			if score < best_score:
				best_score = score
				best = Yard.new()
				best.cell = cell
				best.homes.assign(near.map(func(b: Building) -> int: return b.id))
	return best


## ลานอยู่ใกล้และไม่ต้องข้ามถนนจากบ้าน
static func _can_use(town: Town, house: Building, cell: Vector2i) -> bool:
	var rect := house.footprint()
	if gap_between(rect, Rect2i(cell, Vector2i.ONE)) >= YARD_RANGE:
		return false
	var door := cell.clamp(rect.position, rect.end - Vector2i.ONE)
	var between := Rect2i(door.min(cell), (door - cell).abs() + Vector2i.ONE)
	return not Town.cells_in(between).any(town.has_road)


static func _middle_distance(house: Building, cell: Vector2i) -> float:
	return (Vector2(house.origin) + Vector2(house.footprint().size - Vector2i.ONE) / 2.0).distance_to(cell)


static func _spacing(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## จำนวนช่องว่างระหว่างสองกรอบ
static func gap_between(a: Rect2i, b: Rect2i) -> int:
	return maxi(maxi(b.position.x - a.end.x, a.position.x - b.end.x), maxi(b.position.y - a.end.y, a.position.y - b.end.y))
