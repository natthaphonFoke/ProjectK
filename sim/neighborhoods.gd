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
## แบบกองเดียวต่อบริเวณ (Town.big_yards) ข้ามถนนไปนั่งได้ บ้านใหม่ร่วมกองเดิมที่ใกล้พอก่อนก่อกองใหม่
const WIDE_HOMES := 10
const WIDE_RANGE := 6
const WIDE_JOIN := 9
const WIDE_SPACING := 10
## ที่นั่งหนึ่งที่มีค่าเท่าบ้านเศษหนึ่งส่วนห้าหลัง
const SEAT_WORTH := 20.0


## ลานเดิมที่ยังใช้ได้จะอยู่ที่เดิม กองไฟจึงไม่ย้ายไปมาเมื่อสร้างของใหม่
static func find_yards(town: Town, old: Array[Yard]) -> Array[Yard]:
	if not town.arranges_itself:
		return _find_placed(town, old)
	if town.big_yards:
		return _find_wide(town, old)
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


## กองไฟที่ผู้เล่นวาง บ้านใช้กองที่ใกล้ที่สุดที่ยังรับได้ บ้านที่ใกล้กว่าได้ที่ก่อน กองที่ยังไม่มีบ้านก็ติดไฟ
static func _find_placed(town: Town, old: Array[Yard]) -> Array[Yard]:
	var placed: Array[Yard] = []
	for cell in town.decor_cells():
		if town.decor_at(cell) == Decor.CAMPFIRE:
			var yard := Yard.new()
			yard.cell = cell
			for before in old:
				if before.cell == cell:
					yard.portions = before.portions
			placed.append(yard)
	var pairs: Array[Array] = []
	for home: Building in town.buildings.values():
		if home.type == BuildingTypes.COTTAGE:
			for yard in placed:
				if _gap(home, yard.cell) < WIDE_JOIN:
					pairs.append([_middle_distance(home, yard.cell), home.id, yard])
	pairs.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var settled: Dictionary[int, bool] = {}
	for pair in pairs:
		var yard: Yard = pair[2]
		if not settled.has(pair[1]) and yard.homes.size() < WIDE_HOMES:
			settled[pair[1]] = true
			yard.homes.append(pair[1])
	return placed


## กองที่บ้านใช้มากอยู่ต่อ กองอื่นในรัศมีเดียวกันยุบรวม แล้วจึงก่อกองใหม่ให้บ้านที่อยู่ไกลทุกกอง
static func _find_wide(town: Town, old: Array[Yard]) -> Array[Yard]:
	var homes: Array[Building] = []
	homes.assign(town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE))
	var kept: Array[Yard] = []
	var ranked: Array[Yard] = old.duplicate()
	ranked.sort_custom(func(a: Yard, b: Yard) -> bool: return a.homes.size() > b.homes.size())
	for yard in ranked:
		yard.homes.assign(yard.homes.filter(func(id: int) -> bool: return town.buildings.has(id) and town.buildings[id].type == BuildingTypes.COTTAGE and _gap(town.buildings[id], yard.cell) < WIDE_JOIN))
		if yard.homes.is_empty() or not _is_open(town, yard.cell):
			continue
		var close := kept.filter(func(other: Yard) -> bool: return _spacing(other.cell, yard.cell) < WIDE_SPACING)
		if close.is_empty():
			kept.append(yard)
		else:
			close[0].portions += yard.portions
	var waiting: Array[Building] = homes.filter(func(home: Building) -> bool: return not kept.any(func(yard: Yard) -> bool: return home.id in yard.homes))
	waiting = waiting.filter(func(home: Building) -> bool: return not _join(home, kept))
	while waiting.size() > 1:
		var yard := _new_wide(town, waiting, kept)
		if yard == null:
			break
		kept.append(yard)
		waiting = waiting.filter(func(home: Building) -> bool: return home.id not in yard.homes and not _join(home, kept))
	return kept


## เข้ากองที่ใกล้ที่สุดที่ยังรับได้
static func _join(home: Building, yards: Array[Yard]) -> bool:
	var best: Yard = null
	for yard in yards:
		if yard.homes.size() < WIDE_HOMES and _gap(home, yard.cell) < WIDE_JOIN and (best == null or _gap(home, yard.cell) < _gap(home, best.cell)):
			best = yard
	if best:
		best.homes.append(home.id)
	return best != null


static func _new_wide(town: Town, houses: Array[Building], yards: Array[Yard]) -> Yard:
	var scores: Dictionary[Vector2i, float] = {}
	for home in houses:
		for cell in Town.cells_in(home.footprint().grow(WIDE_RANGE)):
			scores[cell] = scores.get(cell, 0.0) + 100.0 - _middle_distance(home, cell)
	var cells := scores.keys()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return scores[a] > scores[b] if scores[a] != scores[b] else a < b)
	var best := Town.NOWHERE
	var most := 0.0
	for cell: Vector2i in cells:
		# อยู่ลำพังหลังเดียวไม่ต้องมีกอง ที่เหลือแพ้แน่แม้ที่นั่งครบ
		if scores[cell] <= 100.0 or scores[cell] + 8.0 * SEAT_WORTH <= most:
			break
		if yards.any(func(y: Yard) -> bool: return _spacing(y.cell, cell) < WIDE_SPACING) or not _is_open(town, cell):
			continue
		var worth := scores[cell] + SEAT_WORTH * around(cell).filter(func(c: Vector2i) -> bool: return is_seat(town, c)).size()
		if worth > most:
			most = worth
			best = cell
	if best == Town.NOWHERE:
		return null
	var near := houses.filter(func(home: Building) -> bool: return _gap(home, best) < WIDE_RANGE)
	near.sort_custom(func(a: Building, b: Building) -> bool: return _middle_distance(a, best) < _middle_distance(b, best))
	var yard := Yard.new()
	yard.cell = best
	yard.homes.assign(near.slice(0, WIDE_HOMES).map(func(home: Building) -> int: return home.id))
	return yard


static func _gap(home: Building, cell: Vector2i) -> int:
	return gap_between(home.footprint(), Rect2i(cell, Vector2i.ONE))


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
			and town.world.is_plain(cell))


## แปดช่องรอบลาน
static func around(cell: Vector2i) -> Array[Vector2i]:
	var cells := Town.cells_in(Rect2i(cell - Vector2i.ONE, Vector2i(3, 3)))
	cells.erase(cell)
	return cells


## นั่งบนถนนไม่ได้ และที่ในย่านบ้านเก็บไว้ให้บ้าน
static func is_seat(town: Town, cell: Vector2i) -> bool:
	return town.world.is_plain(cell) \
		and not town.has_road(cell) and town.building_at(cell) == null and not town.quarter.has(cell) \
		and (town.arranges_itself or town.decor_at(cell) == &"")


static func _is_open(town: Town, cell: Vector2i) -> bool:
	return town.check_cell(cell) == Town.BuildError.OK and not town.quarter.has(cell) and not town.courts().is_set_aside(town, cell) \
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
	return house.middle().distance_to(cell)


static func _spacing(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


## จำนวนช่องว่างระหว่างสองกรอบ
static func gap_between(a: Rect2i, b: Rect2i) -> int:
	return maxi(maxi(b.position.x - a.end.x, a.position.x - b.end.x), maxi(b.position.y - a.end.y, a.position.y - b.end.y))
