class_name Quarter
extends RefCounted
## ย่านบ้านที่ผู้เล่นระบายไว้ บ้านขึ้นเองตามผัง (HomePlan) เมื่อของพอ และเปลี่ยนรูปเมื่อผังเปลี่ยน
## บ้านเดิมที่ผังใหม่ทับเปลี่ยนพร้อมกันทั้งกลุ่ม คนจึงมีที่อยู่ตลอด จ่ายเพิ่มเฉพาะส่วนที่โตขึ้น

## ผังเปลี่ยน แต่ยังไม่มีบ้านหลังไหนเปลี่ยน
signal planned
## บ้าน from ถูกรวมเข้ากับบ้าน to คนย้ายตามไป
signal joined(from: int, to: int)

## บ้านในย่านที่สร้างพร้อมกันได้ เพื่อให้เสร็จเป็นหลังๆ ไม่ค้างทั้งย่าน
const MAX_SITES := 4
## ระบายลงน้ำได้ห่างฝั่งไม่เกินกี่ช่อง และเสาตอม่อใช้ไม้เพิ่มช่องละเท่าใด
const WADE := 3
const STILT_WOOD := 2
## เว้นที่รอบอาคารที่วางเอียงเท่านี้ช่อง
const LEAN := 0.35

var plan: HomePlan
## เก็บของไว้ให้สิ่งที่ผู้เล่นกำลังเลือกจะสร้างก่อน ไม่บันทึก
var reserve: Dictionary[int, int] = {}
## ที่ดินให้เช่า (Leases) แปลงว่างไม่ขึ้นบ้านเอง และการต่อเติมจ่ายด้วยเงินของคนในบ้านผ่าน pays(บ้าน, ของ) -> bool
var is_leased := false
var pays: Callable
## วางของทับบ้านแล้วบ้านขยับไปที่ใกล้ๆ โดยไม่มีครอบครัวไหนเสียบ้าน (HomeShift) ปิดอยู่บ้านเปลี่ยนรูปตามที่เหลือแบบเดิม
var makes_room := false
## บ้านอยู่กับที่ แต่ละกรอบที่ลากมีผังของตัวเอง ไม่คิดผังทั้งย่านใหม่ (SimpleTown)
var is_fixed := false
## ลานทางเดินหน้าอาคารสาธารณะในย่าน
var squares: Dictionary[Vector2i, bool] = {}
## lived(เลขบ้าน) -> จำนวนคนที่อยู่จริง และ is_taken(ช่อง) -> bool คือที่ที่กันไว้ให้อย่างอื่น ย่านจึงไม่ขยายไปทับ
var lived: Callable
var is_taken: Callable
var _town: Town
var _cells: Dictionary[Vector2i, bool] = {}
## ช่องที่ว่างให้บ้านตอนคิดผังครั้งล่าสุด
var _open: Dictionary[Vector2i, bool] = {}
var _ways: Dictionary[Vector2i, int] = {}
var _lot_at: Dictionary[Vector2i, HomePlan.Lot] = {}
var _waiting: Array[HomePlan.Lot] = []
## บ้านที่เพิ่งหลีกทางให้ของใหม่ ของและแรงที่ลงไปแล้วใช้ต่อกับบ้านหลังใหม่ได้
var _lifted: Dictionary[Vector2i, Building] = {}
var _was_held: Array[Rect2i] = []
var _was_square: Dictionary[Vector2i, bool] = {}
## ผังครั้งหน้าต้องไม่ทำให้บ้านที่ตรงผังอยู่แล้วต้องเปลี่ยน
var _keeps := false
## ผลที่คิดไว้ล่าสุดและคำถามของมัน ภาพตัวอย่างถามซ้ำทุกเฟรม
var _shift: HomeShift
var _shift_for := []


func _init(town: Town) -> void:
	_town = town


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


func is_empty() -> bool:
	return _cells.is_empty()


## ที่ดินที่ยังไม่มีบ้านตรงตามผัง ใกล้ศาลากลางก่อน
func waiting() -> Array[HomePlan.Lot]:
	return _waiting


## แปลงที่ยังไม่มีใครเช่าและไม่ทับบ้านเดิม
func vacant() -> Array[HomePlan.Lot]:
	return _waiting.filter(func(lot: HomePlan.Lot) -> bool: return not lot.cells().any(func(cell: Vector2i) -> bool: return _home_at(cell) != null))


## ระบายช่องนี้ได้ไหม ป่าก็ได้ พอโค่นหมดแล้วบ้านจึงขึ้น น้ำใกล้ฝั่งก็ได้ บ้านยกเสา
func can_paint(cell: Vector2i) -> bool:
	if not _town.world.in_bounds(cell) or _town.is_hidden(cell) or _town.has_road(cell) or _town.world.is_fall(cell) \
			or _town.world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST, WorldMap.Terrain.WATER]:
		return false
	if _town.is_water(cell) and not Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(WADE)).any(func(near: Vector2i) -> bool:
			return _town.world.in_bounds(near) and not _town.is_water(near)):
		return false
	var building := _town.building_at(cell)
	return building == null or building.type == BuildingTypes.COTTAGE


## ซอยและลานที่อยู่เหนือน้ำเป็นทางเดินไม้
func is_deck(cell: Vector2i) -> bool:
	return plan != null and (plan.lanes.has(cell) or plan.greens.has(cell)) and _town.is_water(cell)


func decks() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if plan:
		found.assign((plan.lanes.keys() + plan.greens.keys()).filter(_town.is_water))
	return found


## บ้านที่วางเองไว้ก่อนเข้ามาอยู่ในย่านทั้งหลัง คืนช่องที่เพิ่งระบาย
func paint(wanted: Array[Vector2i]) -> Array[Vector2i]:
	var added: Array[Vector2i] = []
	for cell in wanted:
		if _cells.has(cell) or not can_paint(cell):
			continue
		_cells[cell] = true
		added.append(cell)
		var home := _town.building_at(cell)
		if home and not home.in_quarter:
			for part in _town.block_of(home):
				part.in_quarter = true
				for spot in part.cells():
					_cells[spot] = true
	return added


## คืน true ถ้ามีช่องที่ถูกลบ
func erase(unwanted: Array[Vector2i]) -> bool:
	var gone := unwanted.filter(func(cell: Vector2i) -> bool: return _cells.has(cell))
	lift(gone)
	for cell: Vector2i in gone:
		_cells.erase(cell)
	return not gone.is_empty()


## บ้านในย่านที่ทับช่องเหล่านี้หลีกทาง คืน true ถ้ามี ต้องเรียก settle() ต่อหลังวางของใหม่แล้ว
func lift(wanted: Array) -> bool:
	for cell: Vector2i in wanted:
		var home := _town.building_at(cell)
		if home and home.in_quarter:
			_town.lift_home(home)
			for spot in home.cells():
				_lifted[spot] = home
	return not _lifted.is_empty()


## จำนวนคนที่ต้องมีที่อยู่ต่อถ้าบ้านหลังนี้ขยับ
func count_in(home: Building) -> int:
	return lived.call(home.id) if lived.is_valid() else Housing.places_of(home)


func is_way(cell: Vector2i) -> bool:
	return squares.has(cell) or (plan != null and (plan.lanes.has(cell) or plan.greens.has(cell)))


## หญ้าว่างที่สำรวจแล้วข้างย่าน ซึ่งไม่ได้กันไว้ให้อย่างอื่น (HomeShift ดูเองว่าไม่ปิดทางเข้าของอาคารข้างๆ)
func can_spread(cell: Vector2i) -> bool:
	if _town.check_cell(cell) != Town.BuildError.OK or _town.is_hidden(cell) or _cells.has(cell) or (is_taken.is_valid() and is_taken.call(cell)):
		return false
	return not _town.courts().is_set_aside(_town, cell) and not _town.yards.any(func(yard: Yard) -> bool: return yard.cell == cell or cell in yard.seats())


## บ้านที่ต้องขยับถ้าวางของชนิดนี้ลงบน cells ยังไม่เปลี่ยนอะไร is_ok เป็นเท็จคือที่ไม่พอ
func find_room(type: StringName, cells: Array[Vector2i], front: Array[Vector2i]) -> HomeShift:
	var asked := [_town.version, type, cells.duplicate(), front.duplicate()]
	if _shift == null or asked != _shift_for:
		_shift = HomeShift.find(_town, type, cells, front)
		_shift_for = asked
	return _shift


## คนอาจย้ายบ้านไปแล้วตั้งแต่คิดครั้งก่อน ตอนวางจริงจึงคิดใหม่
func forget_room() -> void:
	_shift = null


## บ้านขยับจริงตามที่คิดไว้ บ้านขนาดเท่าเดิมไม่เสียของและไม่ต้องสร้างใหม่ เล็กลงได้ของส่วนต่างคืนครึ่งหนึ่ง
func make_room(shift: HomeShift) -> void:
	for cell in shift.added:
		_cells[cell] = true
	for cell in shift.square:
		squares[cell] = true
	for move in shift.moves:
		_town.lift_home(move.home)
	for home in shift.dropped:
		_town.lift_home(home)
		_refund(worth(home))
	for move in shift.moves:
		var home := move.home
		var old_area := home.area()
		var old := worth(home)
		_town.put_home(home, move.lot, home.tier)
		home.held = true
		if home.area() != old_area:
			home.labor_left *= BuildingTypes.HOME_LABOR[home.area()] / BuildingTypes.HOME_LABOR[old_area]
			home.kept = mini(home.kept, BuildingTypes.HOME_PLACES[home.area()])
			var now := worth(home)
			for kind in old:
				old[kind] -= now.get(kind, 0)
			_refund(old)
	keep_homes()


## ของใหม่กำลังจะลงในย่าน บ้านข้างๆ ที่ตรงผังอยู่แล้วไม่ต้องเปลี่ยนตาม
func keep_homes() -> void:
	_keeps = makes_room


## ลานที่อาคารข้างๆ ยังอยู่และไม่มีอะไรมาทับ
func _is_square(cell: Vector2i) -> bool:
	return _cells.has(cell) and _town.check_cell(cell) == Town.BuildError.OK and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).any(func(near: Vector2i) -> bool:
		var building := _town.building_at(near)
		return (building != null and (building.type in HomeShift.PUBLIC or building.type in HomeShift.LANDMARKS)) or _town.decor_at(near) in HomeShift.LANDMARKS)


## ผังของกรอบเดียว ไม่แตะบ้าน ซอย และทางที่มีอยู่แล้ว
func plan_in(area: Rect2i) -> HomePlan:
	var open: Dictionary[Vector2i, bool] = {}
	for cell in Town.cells_in(area.intersection(Rect2i(Vector2i.ZERO, _town.world.size))):
		if not is_way(cell) and _town.building_at(cell) == null and not _town.decor_at(cell) and (can_paint(cell) or (_town.can_clear(cell) and not _town.has_road(cell))):
			open[cell] = true
	var ways: Dictionary[Vector2i, int] = {}
	for cell in open:
		for side in HomePlan.SIDES:
			if not open.has(cell + side) and not ways.has(cell + side):
				ways[cell + side] = 2 if is_way(cell + side) else _way_at(cell + side, open)
	return HomePlan.new(open, ways, [], {}, false)


## บ้านทุกหลังในกรอบเสร็จทันที ต้นไม้และหินใต้บ้านกับซอยหายไป เศษที่เหลือเป็นหญ้าหรือป่าตามเดิม
func raise_in(area: Rect2i) -> Array[Building]:
	var part := plan_in(area)
	var homes: Array[Building] = []
	if part.lots.is_empty():
		return homes
	if plan == null:
		load_plan([], [])
	var used: Array[Vector2i] = []
	for lot in part.lots:
		used.append_array(lot.cells())
	used.append_array(part.lanes.keys())
	used.append_array(part.greens.keys())
	_town._clear_ground(used)
	for cell in used:
		_cells[cell] = true
	plan.lanes.merge(part.lanes)
	plan.greens.merge(part.greens)
	for lot in part.lots:
		var home := Building.new()
		_town.put_home(home, lot, 0)
		home.held = true
		homes.append(home)
	return homes


## เอาบ้านออก ซอยที่ไม่มีบ้านข้างๆ แล้วหายไปด้วย
func remove(homes: Array[Building]) -> void:
	for home in homes:
		for cell in home.cells():
			_cells.erase(cell)
		_town.lift_home(home)
	_keep_plan()
	# ซอยและลานที่ต่อกันเป็นผืนเดียวอยู่ต่อถ้ายังมีบ้านติดอยู่สักหลัง
	var seen: Dictionary[Vector2i, bool] = {}
	for from: Vector2i in plan.lanes.keys() + plan.greens.keys():
		if seen.has(from):
			continue
		seen[from] = true
		var part: Array[Vector2i] = [from]
		var has_home := false
		var next := 0
		while next < part.size():
			for side in HomePlan.SIDES:
				var near := part[next] + side
				var building := _town.building_at(near)
				has_home = has_home or (building != null and building.in_quarter)
				if is_way(near) and not seen.has(near):
					seen[near] = true
					part.append(near)
			next += 1
		if not has_home:
			for cell in part:
				_cells.erase(cell)
				plan.lanes.erase(cell)
				plan.greens.erase(cell)


## ผังของบ้านที่อยู่กับที่ ซอยและลานคิดใหม่ไม่ได้จึงบันทึกไว้
func load_plan(lanes: Array, greens: Array) -> void:
	plan = HomePlan.new({} as Dictionary[Vector2i, bool], {} as Dictionary[Vector2i, int])
	for cell: Vector2i in lanes:
		plan.lanes[cell] = true
	for cell: Vector2i in greens:
		plan.greens[cell] = true


## แปลงมีเท่าบ้านที่ตั้งอยู่จริง ทางที่ผู้เล่นวางทับซอยเป็นของผู้เล่น
func _keep_plan() -> void:
	if plan == null:
		load_plan([], [])
	for way: Dictionary in [plan.lanes, plan.greens]:
		for cell: Vector2i in way.keys():
			if _town.has_road(cell) or _town.building_at(cell):
				way.erase(cell)
				_cells.erase(cell)
	var lots: Array[HomePlan.Lot] = []
	for home: Building in _town.buildings.values():
		if home.in_quarter:
			lots.append(HomePlan.Lot.of(home))
	plan.hold(lots)
	_waiting.clear()
	_lot_at.clear()


## คิดผังใหม่ถ้าที่ว่างในย่านเปลี่ยนไป
func replan() -> void:
	if is_fixed:
		_keep_plan()
		return
	var fits: Array[Building] = []
	if _keeps:
		fits = _fitting()
	_keeps = false
	_plan_out()
	# ตรึงบ้านที่หลุดจากผังเพราะของใหม่ แล้วคิดอีกรอบ การตรึงหลังหนึ่งอาจทำให้อีกหลังหลุด
	for turn in 3 if not fits.is_empty() else 0:
		var now := _fitting()
		var slipped := fits.filter(func(home: Building) -> bool: return home not in now and _town.buildings.has(home.id))
		if slipped.is_empty():
			break
		for home: Building in slipped:
			home.held = true
		_plan_out()
	_find_waiting()


## บ้านที่ตรงผังอยู่ตอนนี้
func _fitting() -> Array[Building]:
	var found: Array[Building] = []
	if plan:
		for lot in plan.lots:
			var home := _town.building_at(lot.core())
			if home and home.in_quarter and lot.is_same(home):
				found.append(home)
	return found


func _plan_out() -> void:
	var open: Dictionary[Vector2i, bool] = {}
	# กำแพงของอาคารที่วางเอียงล้ำเข้ามาในช่องที่ไม่ได้ใช้
	var leant: Dictionary[Vector2i, bool] = {}
	for building: Building in _town.buildings.values():
		if building.is_free and not building.in_quarter:
			for cell in Plot.cells_of(building.spot, Vector2(building.front()), building.heading, LEAN):
				leant[cell] = true
	for cell in _cells:
		if leant.has(cell):
			continue
		var building := _town.building_at(cell)
		if _town.world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.WATER] and not _town.has_road(cell) and not _town.decor_at(cell) \
				and (building == null or building.in_quarter):
			open[cell] = true
	var ways: Dictionary[Vector2i, int] = {}
	for cell in open:
		for side in HomePlan.SIDES:
			if not open.has(cell + side) and not ways.has(cell + side):
				ways[cell + side] = _way_at(cell + side, open)
	# ที่ว่างที่ย่านล้อมไว้เป็นลาน บ้านรอบลานหันหน้าเข้าหา
	var free := func(cell: Vector2i) -> bool: return not open.has(cell) and _town.check_cell(cell) == Town.BuildError.OK
	for court in Courts.pockets(ways.keys(), free, func(cell: Vector2i) -> bool: return HomeSite.is_cottage(_town, cell) or open.has(cell)):
		for cell: Vector2i in court:
			if ways.get(cell, 0) > 0:
				ways[cell] = HomePlan.COURT
	for cell: Vector2i in squares.keys():
		if not _is_square(cell):
			squares.erase(cell)
	var held: Array[HomePlan.Lot] = []
	var marks: Array[Rect2i] = []
	for home: Building in _town.buildings.values():
		if home.held and home.in_quarter and home.cells().all(func(cell: Vector2i) -> bool: return open.has(cell)):
			held.append(HomePlan.Lot.of(home))
			marks.append(held[-1].key())
	if plan == null or open != _open or ways != _ways or marks != _was_held or squares != _was_square:
		_open = open
		_ways = ways
		_was_held = marks
		_was_square = squares.duplicate()
		plan = HomePlan.new(open, ways, held, squares, not _town.keeps_to_grid)
		_lot_at.clear()
		for lot in plan.lots:
			for cell in lot.cells():
				if not _lot_at.has(cell) or cell == lot.core():
					_lot_at[cell] = lot


func _way_at(cell: Vector2i, open: Dictionary[Vector2i, bool]) -> int:
	if _town.has_road(cell):
		return 4
	if _town.world.is_barrier(cell) or _town.building_at(cell):
		return 0
	# ช่องเดียวที่ถูกล้อมไว้ไม่ใช่ทางเข้า
	return int(HomePlan.SIDES.any(func(side: Vector2i) -> bool:
		var next := cell + side
		return not open.has(next) and not _town.world.is_barrier(next) and _town.building_at(next) == null))


func _find_waiting() -> void:
	_waiting.clear()
	for lot in plan.lots:
		var home := _town.building_at(lot.core())
		if home and home.in_quarter and lot.is_same(home):
			home.facing = lot.facing
		else:
			_waiting.append(lot)
	var middle := _town.world.heart
	_waiting.sort_custom(func(a: HomePlan.Lot, b: HomePlan.Lot) -> bool:
		var far_a := (a.rect.get_center() - middle).length_squared()
		var far_b := (b.rect.get_center() - middle).length_squared()
		return far_a < far_b if far_a != far_b else a.rect.position < b.rect.position)


## บ้านที่หลีกทางเมื่อครู่กลับมาในขนาดที่เหลือทันที ของที่เหลือคืนคลัง คืน true ถ้ามีบ้านเปลี่ยน
func settle() -> bool:
	var is_changed := not _lifted.is_empty()
	while not _lifted.is_empty():
		var home: Building = _lifted.values()[0]
		_rebuild(_group([] as Array[HomePlan.Lot], [home] as Array[Building]), true)
	if is_changed:
		_find_waiting()
	return is_changed


## เริ่มสร้างหรือขยายบ้านที่ยังไม่ตรงผังเท่าที่ของพอ คืน true ถ้ามีบ้านเปลี่ยน
func grow() -> bool:
	var is_changed := false
	var sites := _town.sites().filter(func(site: Building) -> bool: return site.in_quarter).size()
	var seen: Dictionary[HomePlan.Lot, bool] = {}
	for lot in _waiting:
		if sites >= MAX_SITES:
			break
		if seen.has(lot):
			continue
		var group := _group([lot] as Array[HomePlan.Lot], [] as Array[Building])
		for other: HomePlan.Lot in group.lots:
			seen[other] = true
		if group.homes.any(func(home: Building) -> bool: return home.is_burning) or (makes_room and not _holds_all(group)):
			continue
		if is_leased:
			if group.homes.is_empty():
				continue
			var needed: Dictionary[int, int] = {}
			var price := _price(group)
			for kind in price:
				if price[kind] > 0:
					needed[kind] = price[kind]
			if not needed.is_empty() and not (_missing(group).is_empty() and pays.call(group.homes, needed)):
				continue
			# ครอบครัวจ่ายและตัดของไปแล้ว
			sites += _rebuild(group, false, not needed.is_empty())
			is_changed = true
			continue
		var short := _missing(group)
		if not short.is_empty():
			for kind in short:
				_town.stock.request(kind)
			# ของพื้นฐานขาดคือรอเก็บให้ครบก่อน ไม่ข้ามไปสร้างหลังเล็กเรื่อยๆ
			if short.has(Goods.Kind.WOOD) or short.has(Goods.Kind.STONE):
				break
			continue
		sites += _rebuild(group, false)
		is_changed = true
	for home: Building in _town.buildings.values():
		# บ้านที่กลายเป็นซอยหรือลานทั้งหลัง
		if home.in_quarter and _group([] as Array[HomePlan.Lot], [home] as Array[Building]).lots.is_empty() and not (makes_room and count_in(home) > 0):
			_town.lift_home(home)
			_refund(worth(home))
			is_changed = true
	if is_changed:
		_find_waiting()
	return is_changed


## เปลี่ยนตามผังแล้วบ้านกลุ่มนี้รวมกันยังอยู่ได้ครบทุกคน
func _holds_all(group: Dictionary) -> bool:
	var people := 0
	for home: Building in group.homes:
		people += count_in(home)
	for lot: HomePlan.Lot in group.lots:
		people -= Housing.tent_places(lot.area()) if _is_tent(lot, group.homes) else BuildingTypes.HOME_PLACES[lot.area()]
	return people <= 0


## ของที่ต้องใช้อีกกว่าย่านจะครบตามผัง
func still_needs() -> Dictionary[int, int]:
	var total: Dictionary[int, int] = {}
	var seen: Dictionary[HomePlan.Lot, bool] = {}
	for lot in _waiting:
		if seen.has(lot):
			continue
		var group := _group([lot] as Array[HomePlan.Lot], [] as Array[Building])
		for other: HomePlan.Lot in group.lots:
			seen[other] = true
		var price := _price(group)
		for kind in price:
			if price[kind] > 0:
				total[kind] = total.get(kind, 0) + price[kind]
	return total


## จำนวนคนที่อยู่ได้เมื่อครบตามผัง
func places() -> int:
	return plan.lots.reduce(func(sum: int, lot: HomePlan.Lot) -> int: return sum + BuildingTypes.HOME_PLACES[lot.area()], 0) if plan else 0


## ของทั้งหมดที่ลงไปกับบ้านหลังนี้รวมค่ายกระดับ
func worth(home: Building) -> Dictionary[int, int]:
	if home.is_tent:
		var nothing: Dictionary[int, int] = {}
		return nothing
	return worth_as_house(home)


## ของที่ใช้สร้างบ้านบนที่ดินนี้
func worth_as_house(home: Building) -> Dictionary[int, int]:
	return cost_of(home.area(), home.tier, _wet_in(home.cells()))


func _wet_in(cells: Array[Vector2i]) -> int:
	return cells.filter(_town.is_water).size()


static func cost_of(area: int, tier := 0, wet := 0) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(BuildingTypes.HOME_COSTS[area])
	if wet > 0:
		cost[Goods.Kind.WOOD] = cost.get(Goods.Kind.WOOD, 0) + wet * STILT_WOOD
	for step in tier:
		var more := BuildingTypes.home_upgrade_cost(area, step + 1)
		for kind in more:
			cost[kind] = cost.get(kind, 0) + more[kind]
	return cost


func _home_at(cell: Vector2i) -> Building:
	if _lifted.has(cell):
		return _lifted[cell]
	var home := _town.building_at(cell)
	return home if home and home.in_quarter else null


## แปลงใหม่และบ้านเดิมที่ทับเกี่ยวกันทั้งหมด ต้องเปลี่ยนพร้อมกัน
func _group(lots: Array[HomePlan.Lot], homes: Array[Building]) -> Dictionary:
	var next_lot := 0
	var next_home := 0
	while next_lot < lots.size() or next_home < homes.size():
		if next_lot < lots.size():
			for cell in lots[next_lot].cells():
				var home := _home_at(cell)
				if home and home not in homes:
					homes.append(home)
			next_lot += 1
		else:
			for cell in homes[next_home].cells():
				if _lot_at.has(cell) and _lot_at[cell] not in lots:
					lots.append(_lot_at[cell])
			next_home += 1
	return {"lots": lots, "homes": homes}


## ช่องที่แปลงกับบ้านใช้ร่วมกัน
static func _common(lot: HomePlan.Lot, home: Building) -> int:
	if not lot.is_free and not home.is_free:
		return home.footprint().intersection(lot.rect).get_area()
	var mine := home.cells()
	return lot.cells().filter(func(cell: Vector2i) -> bool: return cell in mine).size()


## บ้านแต่ละหลังทับแปลงนี้กี่ช่อง
func _shared(lot: HomePlan.Lot, homes: Array[Building]) -> Dictionary[Building, int]:
	var shared: Dictionary[Building, int] = {}
	for home in homes:
		var part := _common(lot, home)
		if part > 0:
			shared[home] = part
	return shared


## แปลงที่ไม่มีบ้านจริงมาก่อนเริ่มจากเต็นท์
func _is_tent(lot: HomePlan.Lot, homes: Array[Building]) -> bool:
	return is_leased and not _shared(lot, homes).keys().any(func(home: Building) -> bool: return not home.is_tent)


## ระดับที่บ้านเดิมอย่างน้อยครึ่งหนึ่งของพื้นที่ถึงแล้ว
func _tier_of(lot: HomePlan.Lot, homes: Array[Building]) -> int:
	var shared := _shared(lot, homes)
	var total := 0
	for home in shared:
		total += shared[home]
	for tier in range(BuildingTypes.MAX_TIER, 0, -1):
		var fine := 0
		for home in shared:
			fine += shared[home] if home.tier >= tier else 0
		if fine * 2 >= total and fine > 0:
			return tier
	return 0


## ของที่ต้องจ่ายเพิ่ม ค่าติดลบคือได้คืน
func _price(group: Dictionary) -> Dictionary[int, int]:
	var price: Dictionary[int, int] = {}
	for lot: HomePlan.Lot in group.lots:
		if _is_tent(lot, group.homes):
			continue
		var cost := cost_of(lot.area(), _tier_of(lot, group.homes), _wet_in(lot.cells()))
		for kind in cost:
			price[kind] = price.get(kind, 0) + cost[kind]
	for home: Building in group.homes:
		var value := worth(home)
		for kind in value:
			price[kind] = price.get(kind, 0) - value[kind]
	return price


func _missing(group: Dictionary) -> Dictionary[int, int]:
	var needed: Dictionary[int, int] = {}
	var price := _price(group)
	for kind in price:
		if price[kind] > 0:
			needed[kind] = price[kind] + reserve.get(kind, 0)
	return _town.stock.missing(needed)


func _refund(value: Dictionary[int, int]) -> void:
	for kind in value:
		if value[kind] / 2 > 0:
			_town.stock.add(kind, value[kind] / 2)


## เปลี่ยนบ้านทั้งกลุ่มตามผัง คืนจำนวนหลังที่ยังต้องใช้แรงสร้าง
## is_forced คือที่เดิมหายไปแล้ว ถ้าของไม่พอครบทุกแปลงให้ขึ้นเฉพาะแปลงที่ทับบ้านเดิมมากก่อน
func _rebuild(group: Dictionary, is_forced: bool, is_paid := false) -> int:
	var lots: Array[HomePlan.Lot] = group.lots
	var homes: Array[Building] = group.homes
	if is_forced:
		lots.sort_custom(func(a: HomePlan.Lot, b: HomePlan.Lot) -> bool:
			return _overlap(a, homes) > _overlap(b, homes))
		while not lots.is_empty() and not _missing(group).is_empty():
			lots.pop_back()
	var price := _price(group)
	var pay: Dictionary[int, int] = {}
	var back: Dictionary[int, int] = {}
	for kind in price:
		if price[kind] > 0:
			pay[kind] = price[kind]
		else:
			back[kind] = -price[kind]
	if not is_paid:
		_town.stock.spend(pay)
	_refund(back)
	var labor := 0.0
	var done := 0.0
	var tiers: Dictionary[HomePlan.Lot, int] = {}
	var tents: Dictionary[HomePlan.Lot, bool] = {}
	for lot in lots:
		tents[lot] = _is_tent(lot, homes)
		labor += 0.0 if tents[lot] else BuildingTypes.HOME_LABOR[lot.area()]
		tiers[lot] = _tier_of(lot, homes)
	var fund := 0
	for home in homes:
		done += home.labor_total() - home.labor_left
		fund += home.fund
		home.fund = 0
		if _town.buildings.has(home.id):
			_town.lift_home(home)
		for cell: Vector2i in _lifted.keys():
			if _lifted[cell] == home:
				_lifted.erase(cell)
	# จำรูปเดิมไว้ก่อน เพราะบ้านหลังเดิมจะเปลี่ยนรูปไปเป็นหลังใหม่
	var shares: Array[Dictionary] = []
	for lot in lots:
		shares.append(_shared(lot, homes))
	var lived: Dictionary[Building, float] = {}
	for home in homes:
		lived[home] = Housing.places_of(home) / float(home.cells().size())
	var taken: Dictionary[Building, bool] = {}
	var heir: Dictionary[Building, Building] = {}
	var most: Dictionary[Building, int] = {}
	for i in lots.size():
		var lot := lots[i]
		var shared: Dictionary[Building, int] = shares[i]
		var best: Building = null
		for home in shared:
			if not taken.has(home) and (best == null or shared[home] > shared[best]):
				best = home
		var kept := 0.0
		for home in shared:
			kept += lived[home] * shared[home]
		if best:
			taken[best] = true
		else:
			best = Building.new()
		best.is_tent = tents[lot]
		if i == 0:
			best.fund = fund
		_town.put_home(best, lot, tiers[lot])
		best.labor_left = 0.0 if best.is_tent else BuildingTypes.HOME_LABOR[lot.area()] * maxf(1.0 - done / labor, 0.0)
		best.kept = mini(roundi(kept), BuildingTypes.HOME_PLACES[lot.area()])
		for home in shared:
			if shared[home] > most.get(home, 0):
				most[home] = shared[home]
				heir[home] = best
	for home in heir:
		if not taken.has(home):
			joined.emit(home.id, heir[home].id)
	return lots.filter(func(lot: HomePlan.Lot) -> bool: return not _town.building_at(lot.core()).is_done()).size()


func _overlap(lot: HomePlan.Lot, homes: Array[Building]) -> int:
	var total := 0
	for home in homes:
		total += _common(lot, home)
	return total


func load_cells(saved: Array) -> void:
	_cells.clear()
	_lifted.clear()
	squares.clear()
	_shift = null
	plan = null
	for cell: Vector2i in saved:
		_cells[cell] = true
