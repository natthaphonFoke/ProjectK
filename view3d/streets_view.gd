class_name StreetsView
extends Node3D
## สะพาน ท่าเรือ ขอบน้ำ และของบนลาน วาดตามแบบถนนที่ Streets บอก โมเดลจาก tools/blender/streets.py

const FILE := preload("res://assets/models/streets.glb")
## พื้นไม้และหินสูงจากพื้นถนนเล็กน้อยในโมเดล กดลงให้เท้าคนไม่จม
const SINK := -0.028
const STALLS := 3
const BOLLARD_EVERY := 4
const SEEN := 170.0
const GROUNDED: Array[StringName] = [&"s_fountain", &"s_ring", &"c_board", &"c_herbs", &"c_table", &"c_haycart", &"c_hearth", &"c_trough", &"c_treering"]
## ชิ้นที่ลอยอยู่เหนือน้ำ มีแต่เงาแดด ไม่มีเงาสะท้อน (WaterMirror)
const OVER_WATER: Array[StringName] = [&"s_deck_0", &"s_deck_1", &"s_stone_0", &"s_stone_1", &"s_rail", &"s_wall", &"s_moor", &"s_post", &"s_apron", &"s_sill", &"s_sill_left", &"s_sill_right", &"s_sill_bare"]
const STATUE_SIZE := 1.22
const BED_SIZE := 1.5
## ดอกแสงจันทร์รอบรูปปั้น: กี่กอ และห่างจากกลางกี่หน่วย
const MOON_PATCHES := 9
const MOON_FAR := 0.98

static var _meshes: Dictionary[StringName, Mesh] = {}

var _sim: Simulation
var _decks: Array[Vector2i] = []
var _kinds: Dictionary[Vector2i, Streets.Kind] = {}
var _things: Dictionary[Vector2i, Array] = {}
var _places: Dictionary[StringName, Array] = {}
## ช่องของต้นไม้บนลาน และกลางลานที่ใช้เลือกสี
var _tree_of: Dictionary[Vector2i, Vector2i] = {}
var _standing: Dictionary[String, bool] = {}
var _is_first := true
## พื้นเปลี่ยนความสูง ต้องวาดใหม่แม้ถนนเหมือนเดิมหรือไม่เหลือแล้ว
var _is_stale := false


func setup(sim: Simulation) -> void:
	_sim = sim
	refresh()


static func mesh_of(piece: StringName) -> Mesh:
	if _meshes.is_empty():
		var scene := FILE.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(node.name)] = node.mesh
		scene.free()
		_meshes[&"s_sill_left"] = _with_stones(_meshes[&"s_sill"], true, false)
		_meshes[&"s_sill_right"] = _with_stones(_meshes[&"s_sill"], false, true)
		_meshes[&"s_sill_bare"] = _with_stones(_meshes[&"s_sill"], false, false)
	return _meshes[piece]


## แผ่นไม้หัวสะพานที่เหลือก้อนหินเฉพาะข้างที่บอก ซ้ายคือ -X ของโมเดล
static func _with_stones(sill: ArrayMesh, left: bool, right: bool) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface in sill.get_surface_count():
		var arrays := sill.surface_get_arrays(surface)
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var tones: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, index.size(), 3):
			var is_stone := int(tones[index[i]].x * 16.0) == Carpentry.Tone.STONE
			if not is_stone or (left if spots[index[i]].x < 0.0 else right):
				kept.append_array([index[i], index[i + 1], index[i + 2]])
		arrays[Mesh.ARRAY_INDEX] = kept
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, sill.surface_get_format(surface) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	return made


## แผ่นไม้หัวสะพานด้าน step มีก้อนหินเฉพาะริมนอก ด้านที่ทางกว้างต่อไปไม่มี
func _sill_of(cell: Vector2i, step: Vector2i) -> StringName:
	var right := Vector2i(-step.y, step.x)
	var is_free := func(side: Vector2i) -> bool: return not _sim.town.has_road(cell + side) and not _sim.town.has_road(cell + step + side)
	if is_free.call(-right):
		return &"s_sill" if is_free.call(right) else &"s_sill_left"
	return &"s_sill_right" if is_free.call(right) else &"s_sill_bare"


## พื้นใต้ถนนสูงไม่เท่าเดิม
func reshape() -> void:
	_is_stale = true
	refresh()


## เรียกเมื่อเมืองเปลี่ยน วาดใหม่เฉพาะเมื่อถนนเปลี่ยนแบบ
func refresh() -> void:
	var kinds := _sim.town.street_kinds()
	var things := _sim.town.street_things()
	var decks := _sim.town.quarter.decks()
	if not _is_first and not _is_stale and kinds == _kinds and things == _things and decks == _decks:
		return
	_is_stale = false
	_decks = decks
	_kinds = kinds.duplicate()
	_things = things.duplicate(true)
	_places.clear()
	_tree_of.clear()
	for child in get_children():
		child.queue_free()
	var railed: Dictionary[Vector2i, bool] = {}
	for part in Streets.crossings(_sim.town, _sim.town.road_cells()):
		if _has_rails(part):
			for cell: Vector2i in part:
				railed[cell] = true
	for cell in _kinds:
		# สะพานของทางที่ลากเองอยู่ใน BridgesView
		if _sim.town.is_drawn(cell):
			continue
		match _kinds[cell]:
			Streets.Kind.BRIDGE, Streets.Kind.STONE_BRIDGE, Streets.Kind.PIER:
				_cross(cell, railed.has(cell))
			Streets.Kind.QUAY, Streets.Kind.PLAZA:
				_edge_water(cell)
	for part in Streets.crossings(_sim.town, _sim.town.road_cells()):
		if _sim.town.arranges_itself and _kinds[part[0]] == Streets.Kind.PIER:
			_moor_boat(part)
	if _sim.town.is_simple:
		_rail_bridges()
	for cell in _decks:
		_walk(cell)
	for cell in _things:
		_stand(cell, _things[cell][0], _things[cell][1])
	var standing: Dictionary[String, bool] = {}
	for piece in _places:
		_scatter(piece, standing)
	_standing = standing
	_is_first = false


func _scatter(piece: StringName, standing: Dictionary[String, bool]) -> void:
	var spots: Array[Transform3D] = []
	spots.assign(_places[piece])
	var colors: Array[Color] = []
	var births: Array[float] = []
	for i in spots.size():
		var key := "%s %s" % [piece, spots[i].origin.snappedf(0.01)]
		standing[key] = true
		births.append(0.0 if _is_first or _standing.has(key) else Look.now + i % 12 * 0.05)
		colors.append(PropsView.tree_color(_tree_of.get(Grid3D.to_cell(spots[i].origin), Grid3D.to_cell(spots[i].origin))) if piece == &"p_round" else Color.WHITE)
	var many := Look.scatter_mesh(self, _mesh_for(piece), spots, colors, Look.leaf() if piece == &"p_round" else PropsView.decor_material(piece) if piece == Decor.PLANTER else BuildingModels.thing_material(), births)
	many.visibility_range_end = SEEN
	if piece in OVER_WATER:
		WaterMirror.hide_from(many)


## สะพาน ราว ธง และเรือไม่มีฐานบนดิน
static func _leaves_foot(piece: StringName) -> bool:
	return piece in GROUNDED or piece == Decor.PLANTER or (piece.begins_with("q_") and not piece.ends_with("boat"))


## รอยฐานของของที่ตั้งอยู่ (Footings)
func feet() -> Array[Transform2D]:
	var found: Array[Transform2D] = []
	for piece in _places:
		if _leaves_foot(piece):
			for spot: Transform3D in _places[piece]:
				found.append(Footings.under(_mesh_for(piece), spot))
	return found


func _mesh_for(piece: StringName) -> Mesh:
	if piece == &"p_round":
		return Look.mesh(piece)
	if piece == Decor.PLANTER:
		return PropsView.decor_mesh(piece)
	if piece.begins_with("g"):
		return HomeBuilder.mesh_of(piece)
	if piece.begins_with("q_"):
		return HomeBuilder.mesh_of(piece) if piece == &"q_sailboat" or piece == &"q_boat" else BuildingModels.house(piece)
	return mesh_of(piece)


func _add(piece: StringName, cell: Vector2, yaw := 0.0, height := SINK, size := 1.0) -> void:
	_places.get_or_add(piece, []).append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), (Grid3D.to_water(cell) + Vector3.UP * (height - GroundView.WATER_HEIGHT) if height < SINK - 0.2 else _floor(cell) + Vector3.UP * height)))


## พื้นของช่องนี้ ท้องน้ำริมหาดยุบลง แต่สะพานไม่ยุบตาม
func _floor(cell: Vector2) -> Vector3:
	var spot := Grid3D.to_world(cell)
	if _sim.town.is_water(Vector2i(cell.round())):
		spot.y = maxf(spot.y, 0.0)
	return spot


## ชิ้นที่ยืนริมด้าน +X ของโมเดล หันให้อยู่ด้าน step
static func _to_side(step: Vector2i) -> float:
	return atan2(-step.y, step.x)


## ชิ้นที่ยื่นไปทางหัวของโมเดล (-Z) หันให้ชี้ไปทาง step
static func _to_front(step: Vector2i) -> float:
	return atan2(-step.x, -step.y)


## ช่องเหนือน้ำ: พื้น ราว และรอยต่อกับฝั่ง
func _cross(cell: Vector2i, has_rails: bool) -> void:
	var town := _sim.town
	var kind := _kinds[cell]
	var is_stone := kind == Streets.Kind.STONE_BRIDGE
	var along_x := 0
	var along_y := 0
	for step in Town.NEIGHBORS:
		if town.has_road(cell + step):
			along_x += absi(step.x)
			along_y += absi(step.y)
	var turn := PI / 2.0 if along_x > along_y else 0.0
	var pick := absi(hash(cell)) % 2
	_add(StringName("%s_%d" % ["s_stone" if is_stone else "s_deck", pick]), Vector2(cell), turn)
	var ends: Array[Vector2i] = []
	var sides: Array[Vector2i] = []
	for step in Town.NEIGHBORS:
		var next := cell + step
		if town.has_road(next):
			if not town.is_water(next):
				ends.append(step)
				_add(&"s_apron" if is_stone else _sill_of(cell, step), Vector2(cell), _to_front(step))
			continue
		sides.append(step)
		if has_rails:
			continue
		if kind == Streets.Kind.PIER:
			# ปลายท่าและช่องเว้นช่องมีเสาผูกเรือ
			if town.is_water(next) and (posmod(cell.x + cell.y, 2) == 0):
				_add(&"s_moor", Vector2(cell), _to_side(step))
		else:
			_add(&"s_wall" if is_stone else &"s_rail", Vector2(cell), _to_side(step))
	if is_stone:
		for side in sides:
			for end in ends:
				_add(&"s_post", Vector2(cell) + Vector2(side) * 0.505 + Vector2(end) * 0.585, 0.0)


## ราวไม้ของสะพานที่มีทางขึ้นฝั่งอย่างน้อยสองทาง ปลายตันเป็นท่าเรือ มีแต่เสาผูกเรือ
func _rail_bridges() -> void:
	var town := _sim.town
	var runs: Array[BridgeRails.Run] = []
	for part in Streets.crossings(town, town.road_cells()):
		var cells: Array[Vector2i] = []
		cells.assign(part.filter(func(cell: Vector2i) -> bool: return not town.is_drawn(cell)))
		if _has_rails(part):
			runs.append_array(BridgeRails.runs_of(cells, town.has_road, town.is_water, func(cell: Vector2i) -> float: return _floor(Vector2(cell)).y))
	var mesh := BridgeRails.build(runs)
	if mesh == null:
		return
	var rails := MeshInstance3D.new()
	rails.mesh = mesh
	rails.material_override = BuildingModels.thing_material()
	rails.visibility_range_end = SEEN
	WaterMirror.hide_from(rails)
	add_child(rails)


func _has_rails(part: Array) -> bool:
	var cells: Array[Vector2i] = []
	cells.assign(part)
	return _sim.town.is_simple and BridgeRails.is_crossing(cells, _sim.town.has_road, _sim.town.is_water)


## ซอยไม้ของย่านริมน้ำ มีราวเป็นช่วงๆ ด้านที่ติดน้ำ
func _walk(cell: Vector2i) -> void:
	var town := _sim.town
	var pick := absi(hash(cell))
	_add(StringName("s_deck_%d" % (pick % 2)), Vector2(cell), PI / 2.0 if town.is_crossed(cell + Vector2i.RIGHT) or town.is_crossed(cell + Vector2i.LEFT) else 0.0)
	for step in Town.NEIGHBORS:
		var next := cell + step
		if town.is_open_water(next):
			_add(&"s_rail" if posmod(next.x + next.y, 3) else &"s_moor", Vector2(cell), _to_side(step))
		elif not town.is_water(next) and town.building_at(next) == null:
			_add(&"s_sill", Vector2(cell), _to_front(step))


## ถนนริมน้ำปูขอบหิน มีหลักผูกเรือและถังบ้าง
func _edge_water(cell: Vector2i) -> void:
	if _sim.town.is_simple:
		return
	for step in Town.NEIGHBORS:
		if not _sim.town.is_water(cell + step) or _sim.town.has_road(cell + step):
			continue
		_add(&"s_quay", Vector2(cell), _to_front(step))
		if not _sim.town.arranges_itself:
			continue
		var roll := absi(hash(cell * 3 + step))
		var edge := Vector2(cell) + Vector2(step) * 0.43
		var along := Vector2(step).orthogonal()
		if roll % BOLLARD_EVERY == 0:
			_add(&"s_bollard", edge + along * 0.2, 0.0, 0.03)
		elif roll % BOLLARD_EVERY == 1:
			_add(&"q_barrel" if roll % 3 else &"q_crate", edge - Vector2(step) * 0.1 - along * 0.25, roll % 7 * 0.4, 0.02, 0.85)


## ท่าเรือมีเรือใบจอดข้างช่องที่ไกลฝั่งที่สุด ถ้าน้ำกว้างพอ
func _moor_boat(part: Array) -> void:
	var tip: Vector2i = part[-1]
	for i in range(part.size() - 1, -1, -1):
		tip = part[i]
		for step in Town.NEIGHBORS:
			var spot := tip + step
			var along := Vector2i(step.y, step.x)
			if [spot, spot + along, spot - along].all(_sim.town.is_open_water):
				_add(&"q_sailboat", Vector2(spot) - Vector2(step) * 0.08, _to_front(step) + 0.12, GroundView.WATER_HEIGHT + 0.02)
				return


## ที่ปลูกดอกแสงจันทร์เป็นวงรอบรูปปั้น
static func moon_ring(spot: Vector2) -> Array[Transform3D]:
	var ring: Array[Transform3D] = []
	for i in MOON_PATCHES:
		var turn := TAU * i / MOON_PATCHES
		var at := spot + Vector2.from_angle(turn) * MOON_FAR / Grid3D.CELL
		ring.append(Transform3D(Basis(Vector3.UP, -turn + PI / 2.0).scaled(Vector3.ONE * 0.62), Grid3D.to_world(at)))
	return ring


func _stand(cell: Vector2i, thing: Streets.Thing, facing: int) -> void:
	var yaw := facing * PI / 2.0
	var spot := _sim.town.road_shape().spot(cell)
	match thing:
		Streets.Thing.FOUNTAIN:
			_add(&"s_fountain", spot, 0.0, 0.0)
		Streets.Thing.STATUE:
			_add(&"q_statue", spot, 0.0, 0.0, STATUE_SIZE)
			for place in moon_ring(spot):
				_places.get_or_add(&"gmoon", []).append(place)
		Streets.Thing.STALL:
			_add(StringName("s_stall_%d" % (absi(hash(cell * 5)) % STALLS)), spot, yaw, 0.0)
		Streets.Thing.BENCH:
			_add(&"q_seat", spot, yaw, 0.0)
		Streets.Thing.BED:
			_add(Decor.PLANTER, spot, 0.0, 0.0, BED_SIZE)
		Streets.Thing.TREE:
			# ต้นไม้บนลานเดียวกันสีเดียวกัน
			_tree_of[Grid3D.to_cell(Grid3D.to_world(spot))] = _things[cell][2]
			_add(&"s_ring", spot, 0.0, 0.0)
			_add(&"p_round", spot, absi(hash(cell)) % 6, 0.05, PropsView.TREE_SIZE)
