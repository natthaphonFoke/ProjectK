class_name Courts
extends RefCounted
## ที่ว่างที่บ้านล้อมไว้กลายเป็นลานที่มีจุดเด่นหนึ่งอย่าง และทุ่งโล่งข้างบ้านกลายเป็นทุ่งเลี้ยงสัตว์
## ดูจากสิ่งรอบๆ เท่านั้น จึงไม่ต้องบันทึก ไม่กันที่ดิน สร้างทับได้ (G012)

enum Feature { FIRE, WELL, HERBS, TREE, TABLE, BOARD, FOUNTAIN }

const NAMES: Dictionary[Feature, String] = {
	Feature.FIRE: "ลานกองไฟ", Feature.WELL: "ลานบ่อน้ำ", Feature.HERBS: "สวนสมุนไพร", Feature.TREE: "ลานใต้ต้นไม้ใหญ่",
	Feature.TABLE: "ลานโต๊ะยาว", Feature.BOARD: "ลานกระดานข่าว", Feature.FOUNTAIN: "ลานน้ำพุ"}
## ที่ว่างกว้างกว่านี้เป็นทุ่ง ไม่ใช่ลาน และขอบต้องเป็นบ้านอย่างน้อยเท่านี้ส่วน
const MOST_CELLS := 9
const WALLED := 0.65
## ลานเล็กกว่านี้ไม่มีที่ให้ของชิ้นใหญ่
const WIDE := 3
const SMALL_CHOICES: Array[Feature] = [Feature.WELL, Feature.HERBS]
## ชนบทกับเมือง น้ำพุต้องมีที่ว่างครบทุกช่องรอบตัว
const RURAL_CHOICES: Array[Feature] = [Feature.TABLE, Feature.TREE, Feature.WELL]
const TOWN_CHOICES: Array[Feature] = [Feature.FOUNTAIN, Feature.BOARD, Feature.TREE, Feature.TABLE]
## หนึ่งในกี่ลานกว้างเป็นลานกองไฟ
const FIRE_IN_VILLAGE := 2
const FIRE_IN_TOWN := 4
## จุดเด่นแบบเดียวกันห่างกันอย่างน้อยกี่ช่อง
const APART := 9.0
## มีแบบนี้ในเมืองแล้วแต่ละลานลดคะแนนเท่าใด
const USED := 4.0
## ที่นั่งรอบจุดเด่น หน่วยเป็นช่องจากกลาง x คือไปทางขวา y คือไปทางหน้า
const SEATS: Dictionary[Feature, Array] = {
	Feature.WELL: [Vector2(0, 0.86), Vector2(0.86, 0)],
	Feature.HERBS: [Vector2(0, 0.72)],
	Feature.TREE: [Vector2(0, 0.46), Vector2(0.46, 0), Vector2(0, -0.46), Vector2(-0.46, 0)],
	Feature.TABLE: [Vector2(-0.26, 0.36), Vector2(0.26, 0.36), Vector2(-0.26, -0.36), Vector2(0.26, -0.36)],
	Feature.BOARD: [Vector2(-0.95, 0.15), Vector2(0.95, 0.15)],
	Feature.FOUNTAIN: [Vector2(0, 1.02), Vector2(1.02, 0), Vector2(0, -1.02), Vector2(-1.02, 0)],
}
## นั่งพิงต้นไม้หันออก ที่เหลือหันเข้าหาจุดเด่น
const LOOKS_OUT: Array[Feature] = [Feature.TREE]
## ป่าเปลี่ยนใกล้บ้านไม่เกินกี่ช่องจึงอาจเปิดหรือปิดลาน
const REACH := 5

## ทุ่งเลี้ยงสัตว์: ขนาด โอกาสเป็นหนึ่งในกี่หลัง และห่างกันอย่างน้อยกี่ช่อง
const FIELDS: Array[Vector2i] = [Vector2i(4, 3), Vector2i(3, 4), Vector2i(3, 3)]
const FIELD_EVERY := 4
const FIELD_APART := 7
const MOST_FIELDS := 6
## ของที่พาดข้ามซอยระหว่างบ้านสองหลัง
enum Link { WASH, FLAGS, VINES }
const LINK_EVERY := 5


class Court:
	var cells: Array[Vector2i] = []
	## ช่องของจุดเด่น และทิศที่หันหน้า
	var heart: Vector2i
	var heading := 0.0
	var feature: Feature
	## ช่องที่คนเดินไปนั่ง จุดที่นั่งจริง (x, y) และทิศที่หันหน้า (z)
	var seats: Dictionary[Vector2i, Vector3] = {}


var courts: Array[Court] = []
var fields: Array[Rect2i] = []
## ซอยที่มีของพาดข้าม: ทิศที่พาดและชนิด
var links: Dictionary[Vector2i, Vector2i] = {}
var _court_at: Dictionary[Vector2i, Court] = {}
var _seat_at: Dictionary[Vector2i, Court] = {}


static func find(town: Town) -> Courts:
	var found := open(town)
	found.settle(town)
	return found


## ขั้นแรก: ที่ว่างไหนเป็นลานบ้าง ใช้ตอนเลือกที่ตั้งกองไฟ
static func open(town: Town) -> Courts:
	var found := Courts.new()
	if town.quarter.plan == null:
		return found
	var plan := town.quarter.plan
	for cells in _greens(plan):
		found._open(town, cells)
	var free := func(cell: Vector2i) -> bool:
		return town.check_cell(cell) == Town.BuildError.OK and not plan.lanes.has(cell) and not plan.greens.has(cell) and not HomeSite.is_home(town, cell)
	var starts: Array[Vector2i] = []
	for lot in plan.lots:
		for edge in lot.edges():
			starts.append_array(edge)
	for cells in pockets(starts, free, func(cell: Vector2i) -> bool: return HomeSite.is_home(town, cell)):
		found._open(town, cells)
	return found


## ขั้นที่สอง: รู้ที่ตั้งกองไฟแล้ว เลือกจุดเด่นของลานที่เหลือ
func settle(town: Town) -> void:
	if town.quarter.plan == null:
		return
	_name(town)
	if town.has_plain_homes:
		_keep_fires()
		return
	_fence_fields(town)
	_span_lanes(town)


## บ้านล้วนไม่มีของแต่งลาน เหลือแต่ลานที่มีกองไฟ ที่ว่างอื่นเป็นพื้นธรรมดา
func _keep_fires() -> void:
	courts.assign(courts.filter(func(court: Court) -> bool: return court.feature == Feature.FIRE))
	_seat_at.clear()
	_court_at.clear()
	for court in courts:
		for cell in court.cells:
			_court_at[cell] = court


## ลานนี้เก็บไว้ให้จุดเด่นอย่างอื่น ไม่ก่อกองไฟ ลานกองไฟก่อไฟได้ที่กลางลานเท่านั้น
func is_set_aside(town: Town, cell: Vector2i) -> bool:
	var court := court_at(cell)
	return court != null and (cell != court.heart or court.cells.size() < WIDE or HomePlan.pick(court.heart + Vector2i(5, 2), FIRE_IN_TOWN if town.era > 0 else FIRE_IN_VILLAGE) != 0)


## ที่ว่างไม่เกิน MOST_CELLS ช่องที่ขอบส่วนใหญ่เป็นบ้าน
static func pockets(starts: Array[Vector2i], free: Callable, is_home: Callable) -> Array[Array]:
	var found: Array[Array] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for start in starts:
		if seen.has(start) or not free.call(start):
			continue
		seen[start] = true
		var cells: Array[Vector2i] = [start]
		var is_small := true
		var walls := 0
		var edges := 0
		var head := 0
		while head < cells.size() and is_small:
			for step in Town.NEIGHBORS:
				var next := cells[head] + step
				if next in cells:
					continue
				if free.call(next):
					# แตะช่องที่ดูแล้วว่ากว้างเกินไป ที่นี่ก็กว้างเกินด้วย
					is_small = not seen.has(next) and cells.size() < MOST_CELLS
					if not is_small:
						break
					seen[next] = true
					cells.append(next)
				else:
					edges += 1
					walls += int(is_home.call(next))
			head += 1
		if is_small and walls >= edges * WALLED:
			cells.sort()
			found.append(cells)
	return found


## เปลี่ยนป่าตรงนี้แล้วลานหรือทุ่งใกล้ๆ อาจเปลี่ยนตาม
static func matters(town: Town, cell: Vector2i) -> bool:
	return not town.quarter.is_empty() and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(REACH)).any(town.quarter.has)


func court_at(cell: Vector2i) -> Court:
	return _court_at.get(cell)


## null คือไม่ใช่ที่นั่งของลาน
func court_of_seat(cell: Vector2i) -> Court:
	return _seat_at.get(cell)


func seat_cells() -> Array[Vector2i]:
	return _seat_at.keys()


## ช่องที่คนควรเดินอ้อม
func in_the_way() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for court in courts:
		cells.append(court.heart)
	for field in fields:
		cells.append_array(Town.cells_in(field))
	return cells


func is_field(cell: Vector2i) -> bool:
	return fields.any(func(field: Rect2i) -> bool: return field.has_point(cell))


## ลานกลางย่านที่ผังเว้นไว้ ลานที่ติดกันนับเป็นลานเดียว
static func _greens(plan: HomePlan) -> Array[Array]:
	var found: Array[Array] = []
	var left := plan.greens.duplicate()
	while not left.is_empty():
		var cells: Array[Vector2i] = [left.keys()[0]]
		left.erase(cells[0])
		var head := 0
		while head < cells.size():
			for step in Town.NEIGHBORS:
				if left.erase(cells[head] + step):
					cells.append(cells[head] + step)
			head += 1
		cells.sort()
		found.append(cells)
	return found


func _open(town: Town, cells: Array) -> void:
	var court := Court.new()
	court.cells.assign(cells)
	if court.cells.any(town.is_water):
		return
	# จุดเด่นอยู่ช่องที่โล่งรอบตัวที่สุด แล้วจึงใกล้กึ่งกลาง
	var sum := Vector2.ZERO
	for cell in court.cells:
		sum += Vector2(cell)
	var middle := sum / court.cells.size()
	var best := -INF
	for cell in court.cells:
		var score := 10.0 * Neighborhoods.around(cell).filter(func(near: Vector2i) -> bool: return near in court.cells).size() - Vector2(cell).distance_to(middle)
		if score > best + 0.001:
			best = score
			court.heart = cell
	courts.append(court)
	for cell in court.cells:
		_court_at[cell] = court


## เลือกจุดเด่น ลานใหญ่เลือกก่อน ลำดับไม่ขึ้นกับว่าสร้างลานไหนก่อน
func _name(town: Town) -> void:
	courts.sort_custom(func(a: Court, b: Court) -> bool:
		return a.cells.size() > b.cells.size() if a.cells.size() != b.cells.size() else a.heart < b.heart)
	for i in courts.size():
		var court := courts[i]
		var fires := town.yards.filter(func(yard: Yard) -> bool: return yard.cell in court.cells)
		if fires:
			court.feature = Feature.FIRE
			court.heart = fires[0].cell
			continue
		var choices: Array[Feature] = SMALL_CHOICES if court.cells.size() < WIDE else TOWN_CHOICES if town.era > 0 else RURAL_CHOICES
		var room := Neighborhoods.around(court.heart).all(func(near: Vector2i) -> bool: return near in court.cells)
		var turn := HomePlan.pick(court.heart, choices.size())
		var widest := -INF
		for k in choices.size():
			var choice := choices[(k + turn) % choices.size()]
			if choice == Feature.FOUNTAIN and not room or choice == Feature.WELL and _is_boxed_in(town, court.heart):
				continue
			# แบบที่ยังไม่มีในเมืองก่อน แล้วจึงแบบที่อยู่ไกล
			var used := courts.slice(0, i).filter(func(other: Court) -> bool: return other.feature == choice).size()
			var score := minf(_nearest(choice, court.heart, i), APART) - USED * used
			if score > widest:
				widest = score
				court.feature = choice
		# หันหน้าไปทางที่โล่งที่สุดของลาน
		var most := -1
		for side in 4:
			var ahead := 0
			while court.heart + HomePlan.SIDES[side] * (ahead + 1) in court.cells:
				ahead += 1
			if ahead > most:
				most = ahead
				court.heading = side * PI / 2.0
		_seat(court)


## บ้านชิดสามด้านขึ้นไป บ่อน้ำลงแล้วเบียดผนัง
static func _is_boxed_in(town: Town, cell: Vector2i) -> bool:
	return Town.NEIGHBORS.filter(func(step: Vector2i) -> bool: return town.building_at(cell + step) != null).size() >= 3


## ลานที่ตั้งชื่อแล้วแบบเดียวกันอยู่ใกล้สุดแค่ไหน
func _nearest(feature: Feature, spot: Vector2i, named: int) -> float:
	var best := INF
	for i in named:
		if courts[i].feature == feature:
			best = minf(best, Vector2(courts[i].heart - spot).length())
	return best


## จับคู่ที่นั่งกับช่องว่างในลานที่ใกล้ที่สุด คนละช่องกัน
func _seat(court: Court) -> void:
	for place: Vector2 in SEATS[court.feature]:
		var out := Plot.side_of(court.heading) * place.x + Plot.front_of(court.heading) * place.y
		var best := Town.NOWHERE
		var nearest := 1.1
		for cell in Neighborhoods.around(court.heart):
			var gap := (Vector2(cell - court.heart).normalized() - out.normalized()).length()
			if cell in court.cells and not court.seats.has(cell) and gap < nearest:
				nearest = gap
				best = cell
		if best == Town.NOWHERE:
			continue
		var looks := out if court.feature in LOOKS_OUT else -out
		if court.feature == Feature.TABLE:
			looks = Plot.front_of(court.heading) * -signf(place.y)
		court.seats[best] = Vector3(court.heart.x + out.x, court.heart.y + out.y, Plot.heading_to(looks))
		_seat_at[best] = court


## ทุ่งล้อมกำแพงหินเตี้ยข้างบ้านที่ติดที่โล่ง
func _fence_fields(town: Town) -> void:
	var taken: Dictionary[Vector2i, bool] = {}
	for yard in town.yards:
		taken[yard.cell] = true
		for cell in yard.seats():
			taken[cell] = true
	for lot in town.quarter.plan.lots:
		if fields.size() >= MOST_FIELDS:
			return
		var home := town.building_at(lot.core())
		if home == null or not home.is_done() or HomePlan.pick(lot.core() + Vector2i(3, 8), FIELD_EVERY) != 0:
			continue
		var best := Rect2i()
		for size in FIELDS:
			for side in 4:
				for shift in 2:
					var rect := _beside(lot.rect, side, size, shift)
					if best.has_area() or fields.any(func(other: Rect2i) -> bool: return Neighborhoods.gap_between(other, rect) < FIELD_APART):
						continue
					# เว้นหนึ่งช่องจากถนนและอาคารอื่น เหลือทางให้คนเดิน
					if Town.cells_in(rect).all(func(cell: Vector2i) -> bool:
							return town.check_cell(cell) == Town.BuildError.OK and not town.quarter.has(cell) and not _court_at.has(cell) and not taken.has(cell)) \
							and not Town.cells_in(rect.grow(1)).any(func(cell: Vector2i) -> bool: return town.has_road(cell) or _is_other(town, cell)):
						best = rect
		if best.has_area():
			fields.append(best)


static func _is_other(town: Town, cell: Vector2i) -> bool:
	var building := town.building_at(cell)
	return building != null and building.type != BuildingTypes.COTTAGE


static func _beside(home: Rect2i, side: int, size: Vector2i, shift: int) -> Rect2i:
	var at := home.position
	match side:
		0: at = Vector2i(home.position.x - shift, home.end.y)
		1: at = Vector2i(home.end.x, home.position.y - shift)
		2: at = Vector2i(home.position.x - shift, home.position.y - size.y)
		3: at = Vector2i(home.position.x - size.x, home.position.y - shift)
	return Rect2i(at, size)


## ซอยกว้างช่องเดียวที่มีบ้านเสร็จแล้วขนาบสองข้าง มีราวผ้า ธงราว หรือซุ้มเถาวัลย์พาดข้าม
func _span_lanes(town: Town) -> void:
	for cell in town.quarter.plan.lanes:
		if posmod(cell.x * 2 + cell.y * 3, LINK_EVERY) != 0 or town.is_water(cell):
			continue
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var ends := [town.building_at(cell + step), town.building_at(cell - step)]
			if ends.all(func(home: Building) -> bool: return home != null and home.type == BuildingTypes.COTTAGE and home.is_done()):
				links[cell] = Vector2i(int(step == Vector2i.DOWN), HomePlan.pick(cell, Link.size()))
				break
