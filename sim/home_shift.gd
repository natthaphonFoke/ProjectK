class_name HomeShift
extends RefCounted
## บ้านในย่านที่โดนวางของทับขยับไปที่ใหม่ใกล้ที่เดิม คิดล้วนๆ ยังไม่เปลี่ยนอะไรในเมือง
## ภาพตัวอย่างก่อนวางกับตอนวางจริงใช้ผลเดียวกัน (Quarter.make_room)
## ย่านขยายออกไปได้ไม่เกินช่องที่เสียไป เฉพาะหญ้าว่างที่สำรวจแล้ว และทุกครอบครัวต้องได้บ้านที่อยู่ได้ครบคน

## อาคารสาธารณะมีลานทางเดินรอบด้านหรือหน้าอาคาร น้ำพุกับของตกแต่งเหล่านี้มีลานรอบตัว บ้านแถวนั้นหันหน้าเข้าหา
const PUBLIC: Array[StringName] = [
	BuildingTypes.TAVERN, BuildingTypes.KITCHEN, BuildingTypes.SCHOOL, BuildingTypes.CHAPEL,
	BuildingTypes.THEATER, BuildingTypes.BELL_HALL, BuildingTypes.HERBALIST, BuildingTypes.INFIRMARY, BuildingTypes.POTION_SHOP]
const LANDMARKS: Array[StringName] = [BuildingTypes.FOUNTAIN, Decor.CAMPFIRE, Decor.WELL, Decor.STATUE, Decor.HERO_STATUE]
## บ้านขยับไปได้ไกลจากที่เดิมไม่เกินกี่ช่อง
const REACH := 9
## ลานทำให้บ้านต้องขยับเพิ่มได้ไม่เกินกี่หลัง
const MORE_MOVES := 2
## ลองที่ใหม่ของแต่ละหลังไม่เกินกี่ที่
const TRIES := 14
## คะแนนที่เสียเมื่อเทียบกับการขยับหนึ่งช่อง: ใช้หญ้านอกย่านหนึ่งช่อง รูปบ้านเปลี่ยน บ้านเล็กลงหนึ่งช่อง
const OUTSIDE := 0.35
const RESHAPED := 0.8
const SMALLER := 2.5


class Move:
	var home: Building
	var lot: HomePlan.Lot


var is_ok := false
var moves: Array[Move] = []
## ช่องนอกย่านที่ย่านขยายออกไป
var added: Array[Vector2i] = []
## ช่องที่เป็นลานทางเดิน
var square: Array[Vector2i] = []
## บ้านที่ไม่มีคนอยู่และหาที่ใหม่ไม่ได้ รื้อแล้วคืนของ
var dropped: Array[Building] = []
var _town: Town
var _solid: Dictionary[Vector2i, bool] = {}
var _under: Array[Building] = []
var _area: Rect2i
## ช่องที่บ้านใหม่ใช้ไปแล้ว
var _used: Dictionary[Vector2i, bool] = {}
## ช่องในย่านที่ของใหม่กับลานกินไป ย่านขยายออกไปได้ไม่เกินนี้
var _lost := 0


## cells คือช่องที่ของใหม่กิน front คือช่องหน้าอาคาร (ว่างได้) type คือชนิดของสิ่งที่วาง
static func find(town: Town, type: StringName, cells: Array[Vector2i], front: Array[Vector2i]) -> HomeShift:
	var plain := HomeShift.new()
	var most := MORE_MOVES + (plain.moves.size() if plain._solve(town, cells, []) else 1)
	for wanted in _squares(town, type, cells, front):
		var shift := HomeShift.new()
		if shift._solve(town, cells, wanted) and shift.moves.size() <= most:
			return shift
	return plain if plain.is_ok else HomeShift.new()


## ลานที่อยากได้ เรียงจากกว้างสุด
static func _squares(town: Town, type: StringName, cells: Array[Vector2i], front: Array[Vector2i]) -> Array[Array]:
	var found: Array[Array] = []
	if type in LANDMARKS or type in PUBLIC:
		var ring: Dictionary[Vector2i, bool] = {}
		var sides: Dictionary[Vector2i, bool] = {}
		for cell in cells:
			for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
				if near not in cells:
					ring[near] = true
					if (near - cell).length_squared() == 1:
						sides[near] = true
		if type in LANDMARKS:
			found.append(ring.keys())
		found.append(sides.keys())
		found.append(front)
	var fit: Array[Array] = []
	for wanted: Array in found:
		# ลานอยู่ในย่านเท่านั้น ส่วนที่เลยออกไปเป็นถนนหรือหญ้าอยู่แล้ว
		var inside: Array[Vector2i] = []
		inside.assign(wanted.filter(func(cell: Vector2i) -> bool: return town.quarter.has(cell) and not town.is_water(cell) and _is_clear(town, cell)))
		if not inside.is_empty():
			fit.append(inside)
	return fit


## หญ้าที่ไม่มีอะไร หรือมีแต่บ้านในย่าน
static func _is_clear(town: Town, cell: Vector2i) -> bool:
	return town.check_spot(cell) == Town.BuildError.OK


func _solve(town: Town, cells: Array[Vector2i], wanted: Array) -> bool:
	_town = town
	square.assign(wanted)
	var gone: Dictionary[Vector2i, bool] = {}
	for cell in cells + square:
		gone[cell] = true
	for cell in gone:
		var home := town.building_at(cell)
		if home and home.in_quarter and home not in _under:
			_under.append(home)
		_lost += int(town.quarter.has(cell))
	# บ้านที่วางเอียงแตะช่องร่วมกับหลังอื่นได้ จึงถามซ้ำจากตัวบ้าน
	for home: Building in town.buildings.values():
		if home.in_quarter and home.is_free and home not in _under and home.cells().any(func(cell: Vector2i) -> bool: return gone.has(cell)):
			_under.append(home)
	_area = Rect2i(cells[0], Vector2i.ONE)
	for cell in gone:
		_area = _area.expand(cell)
	for home in _under:
		_area = _area.merge(home.footprint())
	_area = _area.grow(REACH).intersection(Rect2i(Vector2i.ZERO, town.world.size))
	for cell in Town.cells_in(_area):
		var home := town.building_at(cell)
		if (home and home not in _under) or (town.world.is_barrier(cell) and not town.is_crossed(cell)):
			_solid[cell] = true
	for cell in cells:
		_solid[cell] = true
	var before := _doors(_open_air())
	_under.sort_custom(func(a: Building, b: Building) -> bool:
		var many_a := town.quarter.count_in(a)
		var many_b := town.quarter.count_in(b)
		return many_a > many_b if many_a != many_b else a.id < b.id)
	for home in _under:
		var move := _place(home, before)
		if move:
			moves.append(move)
		elif town.quarter.count_in(home) > 0:
			return false
		else:
			dropped.append(home)
	# หลังที่ลงทีหลังอาจบังหน้าบ้านหลังแรก
	var air := _open_air()
	if not square.all(func(cell: Vector2i) -> bool: return air.has(cell)):
		return false
	for move in moves:
		move.lot.facing = _door_of(move.lot.rect, air)
	is_ok = true
	return true


## บ้านที่อยู่กับที่ซึ่งคนยังเดินถึงตอนที่บ้านใหม่ยังไม่ลง ห้ามปิดทางของบ้านเหล่านี้
func _doors(air: Dictionary[Vector2i, bool]) -> Array[Building]:
	var found: Array[Building] = []
	for cell in _solid:
		var home := _town.building_at(cell)
		if home and home not in found and home not in _under and _meets(Town.adjacent_cells(home), air):
			found.append(home)
	return found


static func _meets(cells: Array[Vector2i], air: Dictionary[Vector2i, bool]) -> bool:
	return cells.any(func(cell: Vector2i) -> bool: return air.has(cell))


## ช่องที่คนเดินถึงจากขอบบริเวณหรือจากถนน
func _open_air() -> Dictionary[Vector2i, bool]:
	var air: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2i] = []
	for cell in Town.cells_in(_area):
		var is_rim := cell.x == _area.position.x or cell.y == _area.position.y or cell.x == _area.end.x - 1 or cell.y == _area.end.y - 1
		if (is_rim or _town.has_road(cell)) and not _solid.has(cell) and not _used.has(cell):
			air[cell] = true
			queue.append(cell)
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for step in Town.NEIGHBORS:
			var next := cell + step
			if _area.has_point(next) and not air.has(next) and not _solid.has(next) and not _used.has(next):
				air[next] = true
				queue.append(next)
	return air


func _place(home: Building, doors: Array[Building]) -> Move:
	var need := _town.quarter.count_in(home)
	var shape := home.front()
	var from := home.middle()
	var scores: Array[float] = []
	var rects: Array[Rect2i] = []
	for size: Vector2i in HomePlan.SHAPES:
		if size.x * size.y > home.area() or room_in(home, size.x * size.y) < need:
			continue
		var lost := (home.area() - size.x * size.y) * SMALLER + (0.0 if size == shape or size == Vector2i(shape.y, shape.x) else RESHAPED)
		for cell in Town.cells_in(Rect2i(Vector2i(from.floor()) - Vector2i.ONE * REACH, Vector2i.ONE * (REACH * 2 + 1)).intersection(_area)):
			var rect := Rect2i(cell, size)
			var outside := _outside(rect)
			if outside < 0 or added.size() + outside > _lost:
				continue
			var far := (Vector2(cell) + Vector2(size - Vector2i.ONE) / 2.0).distance_to(from)
			if far <= REACH:
				scores.append(far + lost + outside * OUTSIDE)
				rects.append(rect)
	var order := range(scores.size())
	order.sort_custom(func(a: int, b: int) -> bool: return scores[a] < scores[b] if scores[a] != scores[b] else a < b)
	for i: int in order.slice(0, TRIES):
		var rect := rects[i]
		for cell in Town.cells_in(rect):
			_used[cell] = true
		var air := _open_air()
		var side := _door_of(rect, air)
		if side >= 0 and square.all(func(cell: Vector2i) -> bool: return air.has(cell)) and doors.all(func(other: Building) -> bool: return _meets(Town.adjacent_cells(other), air)) \
				and moves.all(func(other: Move) -> bool: return _door_of(other.lot.rect, air) >= 0):
			for cell in Town.cells_in(rect):
				if not _town.quarter.has(cell):
					added.append(cell)
			var move := Move.new()
			move.home = home
			move.lot = HomePlan.Lot.plain(rect, side)
			return move
		for cell in Town.cells_in(rect):
			_used.erase(cell)
	return null


## บ้านหลังนี้ในขนาดนี้อยู่ได้กี่คน
static func room_in(home: Building, area: int) -> int:
	if home.is_tent:
		return Housing.tent_places(area)
	if not home.is_done():
		return BuildingTypes.HOME_PLACES[area]
	return BuildingTypes.HOME_PLACES[area] + BuildingTypes.home_bonus(area) * home.tier + HomeGrowth.places(area) * home.grown


## แปลงนี้ใช้ช่องนอกย่านกี่ช่อง -1 คือลงไม่ได้
func _outside(rect: Rect2i) -> int:
	if not _area.encloses(rect):
		return -1
	var quarter := _town.quarter
	var outside := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if _solid.has(cell) or _used.has(cell) or cell in square:
				return -1
			if quarter.has(cell):
				if _town.check_spot(cell) != Town.BuildError.OK or _town.is_water(cell) or quarter.is_way(cell):
					return -1
			elif quarter.can_spread(cell):
				outside += 1
			else:
				return -1
	# ต้องติดกับย่านเดิม ไม่ใช่บ้านโดดเดี่ยวกลางทุ่ง
	if outside == rect.get_area() and not _touches(rect):
		return -1
	return outside


func _touches(rect: Rect2i) -> bool:
	for side in 4:
		for cell in HomePlan.beside(rect, side):
			if _town.quarter.has(cell) or cell in added:
				return true
	return false


## หน้าบ้านหันเข้าลานก่อน แล้วถนน แล้วซอยหรือที่โล่ง -1 คือไม่มีทางเข้า
func _door_of(rect: Rect2i, air: Dictionary[Vector2i, bool]) -> int:
	var best := -1
	var best_score := 0.0
	for side in 4:
		var cells := HomePlan.beside(rect, side)
		var score := 0.0
		for cell in cells:
			if air.has(cell):
				score += HomePlan.COURT if cell in square else 4 if _town.has_road(cell) else 2 if _town.quarter.is_way(cell) else 1
		score /= cells.size()
		if score > best_score:
			best_score = score
			best = side
	return best
