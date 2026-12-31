class_name CourtsView
extends StreetsView
## ลานที่บ้านล้อม ทุ่งเลี้ยงสัตว์ ของพาดข้ามซอย และของตามรอยต่อกับไร่ หิน น้ำ วาดตามที่ Courts บอก
## โมเดลจาก tools/blender/courts.py

const COURT_FILE := preload("res://assets/models/courts.glb")
const LINKS: Dictionary[Courts.Link, StringName] = {Courts.Link.WASH: &"c_wash", Courts.Link.FLAGS: &"c_flags", Courts.Link.VINES: &"c_vines"}
## ลานที่ที่นั่งเป็นม้านั่งแยกชิ้น แบบอื่นมีที่นั่งในตัว
const BENCHED: Array[Courts.Feature] = [Courts.Feature.WELL, Courts.Feature.HERBS, Courts.Feature.BOARD, Courts.Feature.FOUNTAIN]
const BY_WALL: Array[StringName] = [&"q_planter", &"q_urn", &"q_barrels", &"q_seat", &"q_pots", &"q_planter", &"q_topiary", &"q_crates"]
const BIG_TREE := 1.12
const LANTERN_HEIGHT := 2.45
## กำแพงทุ่งอยู่ในขอบช่องเท่านี้ หน่วยเป็นช่อง
const WALL_INSET := 0.06
## ของตามรอยต่อห่างของแบบเดียวกันอย่างน้อยกี่ช่อง
const SEAM_APART := 10.0
const MOST_SEAMS := 5

static var _pieces: Dictionary[StringName, Mesh] = {}

## ช่องที่มีของตั้งอยู่แล้ว ของรอบอาคารอย่างอื่นต้องหลีก (PropsView)
var taken: Dictionary[Vector2i, bool] = {}
var _shown := ""


static func piece(kind: StringName) -> Mesh:
	if _pieces.is_empty():
		var scene := COURT_FILE.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_pieces[StringName(node.name)] = node.mesh
		scene.free()
	return _pieces[kind]


func refresh() -> void:
	var courts := _sim.town.courts()
	taken.clear()
	_places.clear()
	for court in courts.courts:
		_furnish(court)
	for cell in courts.links:
		var link := courts.links[cell]
		_add(LINKS[link.y as Courts.Link], Vector2(cell), PI / 2.0 * link.x, 0.0)
	for field in courts.fields:
		_wall_in(field)
	_dress_seams()
	var shown := str(_places)
	if shown == _shown:
		return
	_shown = shown
	for child in get_children():
		child.queue_free()
	var standing: Dictionary[String, bool] = {}
	for kind in _places:
		_scatter(kind, standing)
	_standing = standing
	_is_first = false


func _mesh_for(kind: StringName) -> Mesh:
	return BuildingModels.house(kind) if kind.begins_with("camp_") else piece(kind) if kind.begins_with("c_") else super(kind)


func _furnish(court: Courts.Court) -> void:
	for cell in court.cells:
		taken[cell] = true
	var spot := Vector2(court.heart)
	var yaw := court.heading
	if _sim.town.is_camp:
		_furnish_camp(court, spot, yaw)
		return
	match court.feature:
		Courts.Feature.WELL:
			_add(&"q_well", spot, yaw, 0.0, 1.2)
		Courts.Feature.HERBS:
			_add(&"c_herbs", spot, yaw, 0.0)
		Courts.Feature.TABLE:
			_add(&"c_table", spot, yaw, 0.0)
		Courts.Feature.BOARD:
			_add(&"c_board", spot, yaw, 0.0, 1.15)
		Courts.Feature.FOUNTAIN:
			_add(&"s_fountain", spot, yaw, 0.0)
		Courts.Feature.TREE:
			_add(&"c_treering", spot, yaw, 0.0)
			_add(&"p_round", spot, yaw + 0.4, 0.0, BIG_TREE)
			for i in 3:
				_add(&"c_lantern", spot + Vector2.from_angle(yaw + i * TAU / 3.0) * 0.40, yaw + i, LANTERN_HEIGHT - 0.2 * i)
	if court.feature in BENCHED:
		for seat: Vector3 in court.seats.values():
			_add(&"q_seat", Vector2(seat.x, seat.y), seat.z, 0.0)
	if court.feature == Courts.Feature.FIRE or court.cells.size() < Courts.WIDE:
		return
	# ริมผนังรอบลานมีกระถาง ม้านั่ง และของวาง ไม่บังทางเดิน
	for cell in court.cells:
		if cell == court.heart or HomePlan.pick(cell + Vector2i(2, 9), 4) == 0:
			continue
		for step in Town.NEIGHBORS:
			if HomeSite.is_home(_sim.town, cell + step):
				_add(BY_WALL[HomePlan.pick(cell, BY_WALL.size())], Vector2(cell) + Vector2(step) * (0.42 if court.seats.has(cell) else 0.34), Plot.heading_to(-Vector2(step)), 0.0)
				break
	# ธงราวพาดท้ายลาน
	var back := Plot.front_of(yaw) * -1.36
	var side := Plot.side_of(yaw)
	if [-1, 0, 1].all(func(i: int) -> bool: return Vector2i((spot + back.normalized() + side * i).round()) in court.cells):
		for i in [-0.5, 0.5]:
			_add(&"c_flags", spot + back + side * i, yaw, 0.0)


## ลานของค่ายยังไม่มีแปลงขอบหิน ม้านั่ง หรือโคม มีแค่บ่อน้ำขอนไม้ ท่อนซุงนั่ง และต้นไม้
func _furnish_camp(court: Courts.Court, spot: Vector2, yaw: float) -> void:
	match court.feature:
		Courts.Feature.FIRE:
			pass
		Courts.Feature.WELL:
			_add(&"camp_well", spot, yaw, 0.0)
		Courts.Feature.TREE:
			_add(&"p_round", spot, yaw + 0.4, 0.0, BIG_TREE)
		_:
			_add(&"camp_seat", spot, yaw, 0.0)


## กำแพงหินเตี้ยรอบทุ่ง เว้นด้านที่เป็นบ้าน ประตูอยู่ด้านที่ใกล้ถนนที่สุด
func _wall_in(field: Rect2i) -> void:
	var town := _sim.town
	for cell in Town.cells_in(field):
		taken[cell] = true
	var gate := Vector2i.ZERO
	var gate_side := -1
	var best := INF
	for side in 4:
		for cell in HomePlan.beside(field, side):
			var closest := INF
			if HomeSite.is_home(town, cell):
				continue
			for road in town.road_cells():
				closest = minf(closest, Vector2(road - cell).length())
			if closest < best:
				best = closest
				gate = cell
				gate_side = side
	for side in 4:
		var out := Vector2(HomePlan.SIDES[side])
		for cell in HomePlan.beside(field, side):
			if HomeSite.is_home(town, cell):
				continue
			var spot := Vector2(cell) - out * (0.5 + WALL_INSET)
			_add(&"c_gate" if side == gate_side and cell == gate else StringName("c_wall_%d" % HomePlan.pick(cell, 2)), spot, Plot.heading_to(out), 0.0)
	var low := Vector2(field.position) - Vector2.ONE * (0.5 - WALL_INSET)
	var high := Vector2(field.end) - Vector2.ONE * (0.5 + WALL_INSET)
	for corner: Vector2 in [low, high, Vector2(low.x, high.y), Vector2(high.x, low.y)]:
		if not HomeSite.is_home(town, Vector2i((corner + (corner - Vector2(field.get_center())).normalized() * 0.6).round())):
			_add(&"c_corner", corner, 0.0, 0.0)
	var pick := HomePlan.pick(field.position, 4)
	_add(&"c_trough", low.lerp(high, 0.5) + Vector2(0.3, -0.4), pick * 0.7, 0.0)
	_add(&"q_haystack", Vector2(low.x + 0.55, high.y - 0.55), pick * 1.1, 0.0, 0.85)


## ของที่บอกว่าย่านนี้ติดกับอะไร: หุ่นไล่กากับเกวียนฟางข้างไร่ เตาตีเหล็กข้างหิน ราวตากปลาข้างน้ำ
func _dress_seams() -> void:
	var town := _sim.town
	var spots: Dictionary[StringName, Array] = {}
	var try := func(kind: StringName, cell: Vector2i, yaw: float) -> void:
		var used: Array = spots.get_or_add(kind, [])
		if used.size() < MOST_SEAMS and not used.any(func(other: Vector2i) -> bool: return Vector2(other - cell).length() < SEAM_APART):
			used.append(cell)
			taken[cell] = true
			_add(kind, Vector2(cell), yaw, 0.0)
	for building: Building in town.buildings.values():
		if not building.is_done():
			continue
		if building.type == BuildingTypes.FARM:
			for cell in Town.adjacent_cells(building):
				if _is_free(cell):
					var kind: StringName = &"c_scarecrow" if HomePlan.pick(cell, 2) else &"c_haycart"
					try.call(kind, cell, Plot.heading_to(Vector2(cell) - building.middle()) + 0.3)
		elif building.type == BuildingTypes.COTTAGE and not town.has_plain_homes:
			for cell in Town.cells_in(building.footprint().grow(1)):
				if not _is_free(cell):
					continue
				var rocks := Vector2.ZERO
				var shore := Leisure.water_beside(town, cell)
				for step in Town.NEIGHBORS:
					if _sim.world.in_bounds(cell + step) and _sim.world.terrain_at(cell + step) == WorldMap.Terrain.ROCK:
						rocks += Vector2(step)
				if rocks != Vector2.ZERO:
					try.call(&"c_hearth", cell, Plot.heading_to(-rocks))
				elif shore != Vector2i.ZERO:
					try.call(&"c_nets", cell, Plot.heading_to(Vector2(shore)))


func _is_free(cell: Vector2i) -> bool:
	var town := _sim.town
	return town.check_cell(cell) == Town.BuildError.OK and not taken.has(cell) and not town.quarter.has(cell) \
		and not town.yards.any(func(yard: Yard) -> bool: return Neighborhoods._spacing(yard.cell, cell) <= 1)
