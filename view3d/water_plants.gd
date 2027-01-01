class_name WaterPlants
extends Node3D
## ดอกบัวเป็นกอในน้ำใกล้ฝั่ง ต้นกกริมตลิ่ง และก้อนหินในน้ำข้างผา ที่เดิมเสมอเพราะคิดจากช่อง
## บ้านยกเสา สะพาน หรือท่าเรือมาสร้างตรงไหน ของตรงนั้นหลบให้

const PADS: Array[StringName] = [&"l_pads_0", &"l_pads_1", &"l_pads_2"]
## กอใบเล็กสีเขียวเข้มเรียงแน่นตามขอบบึง และลอยเป็นแพกลางน้ำ
const DRIFTS: Array[StringName] = [&"l_drift_0", &"l_drift_1", &"l_drift_2"]
const FLOATING: Array[StringName] = [&"l_pads_0", &"l_pads_1", &"l_pads_2", &"l_drift_0", &"l_drift_1", &"l_drift_2"]
## ใบเล็กอยู่ห่างฝั่งไม่เกินกี่ช่อง ช่องละกี่กอ และแพกลางน้ำหายากแค่ไหน
const RIM := 0.27
const RIM_DRIFTS := 7
const RAFT := 0.34
const SEEN := 110.0
## ผืนหนึ่งกว้างกี่ช่อง
const BLOCK := 24
## บัวขึ้นเป็นหย่อม ค่ายิ่งมากยิ่งหายาก
const RARE := 0.02
const RARE_HIGH := 0.18
const REEDS := 0.42
const STONES := 0.35
## หญ้าน้ำในลำธารที่ไหล ขึ้นเป็นหย่อมตรงน้ำตื้นชิดตลิ่ง คนละชนิดกับหญ้าทุ่ง: ใบเรียวโค้งเป็นพุ่ม สีเขียวเข้มอมฟ้า
const SEDGE := &"sedge"
const SEDGE_RARE := -0.10
const SEDGE_COLORS: Array[Color] = [Color("5c8f55"), Color("6f9d58"), Color("4d8260"), Color("86a65c")]
const SEDGE_BLADES := 30

var _sim: Simulation
## ของแต่ละช่อง: [ชื่อชิ้น, ตำแหน่ง]
var _plants: Dictionary[Vector2i, Array] = {}
var _drawn: Array[Vector2i] = []
var _leafy: Array[Node3D] = []
var _shores: Shores
static var _sedge: ArrayMesh


func setup(sim: Simulation, shores: Shores = null) -> void:
	_sim = sim
	_shores = shores
	if sim.world.is_vast():
		return
	_find()
	refresh()


## โลกใบใหญ่วาดทีละผืนรอบกล้อง: กรอบ -> ที่เก็บ และช่องที่วาดไว้
var _holders: Dictionary[Rect2i, Node3D] = {}
var _drawn_in: Dictionary[Rect2i, Array] = {}


## plants มาจาก plants_in() ที่คิดในเธรดไว้ก่อนได้
func show_area(area: Rect2i, plants := plants_in(area)) -> void:
	_plants.merge(plants)
	_redraw(area)


func drop_area(area: Rect2i) -> void:
	_clear(area)
	_drawn_in.erase(area)
	for cell in Town.cells_in(area):
		_plants.erase(cell)


func _clear(area: Rect2i) -> void:
	if not _holders.has(area):
		return
	for plant: Node in _holders[area].get_children():
		_leafy.erase(plant)
	_holders[area].queue_free()
	_holders.erase(area)


func _redraw(area: Rect2i) -> void:
	_clear(area)
	_drawn_in[area] = _free_in(area)
	if _drawn_in[area].is_empty():
		return
	var holder := Node3D.new()
	add_child(holder)
	_holders[area] = holder
	_draw(_drawn_in[area], holder)


func _free_in(area: Rect2i) -> Array:
	return Town.cells_in(area).filter(func(cell: Vector2i) -> bool: return _plants.has(cell) and _sim.town.is_open_water(cell))


## ผู้เล่นขุดหรือถมน้ำ
func reshape() -> void:
	if _sim.world.is_vast():
		for area: Rect2i in _drawn_in.keys():
			drop_area(area)
			show_area(area)
		return
	_drawn.clear()
	_find()
	refresh()


func _find() -> void:
	_plants = plants_in(Rect2i(Vector2i.ZERO, _sim.world.size))


## ของทุกช่องในกรอบ ไม่แตะฉาก เรียกในเธรดได้
func plants_in(area: Rect2i) -> Dictionary[Vector2i, Array]:
	var plants: Dictionary[Vector2i, Array] = {}
	var sim := _sim
	# บัวขึ้นในน้ำนิ่งเท่านั้น ทะเลและแม่น้ำใหญ่ไม่มี
	var ponds := _shores._ponds if _shores else Shores.ponds_of(sim.world)
	var patches := FastNoiseLite.new()
	patches.seed = 11
	patches.frequency = 0.16
	for cell in Town.cells_in(area):
		if not sim.town.is_water(cell):
			continue
		# น้ำที่เพิ่งตกลงมายังไหลแรง
		if Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).any(sim.world.is_fall):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell) + 5
		var found: Array = []
		var shore := Vector2i.ZERO
		var is_rocky := false
		for step in Town.NEIGHBORS:
			if sim.world.in_bounds(cell + step) and not sim.town.is_water(cell + step):
				shore = step
				is_rocky = is_rocky or sim.world.terrain_at(cell + step) == WorldMap.Terrain.ROCK
		var is_near := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).any(func(near: Vector2i) -> bool:
			return sim.world.in_bounds(near) and not sim.town.is_water(near))
		var marsh := 0.16 if sim.world.zone_at(cell) == Biomes.Kind.WETLAND else 0.0
		var add := func(part: StringName, at: Vector2, size: float) -> void:
			found.append([part, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Grid3D.to_water(at) + Vector3.UP * 0.015)])
		if shore and is_rocky and rng.randf() < STONES:
			add.call(&"l_stones", Vector2(cell) + Vector2(shore) * 0.12, rng.randf_range(0.8, 1.3))
		elif is_near and ponds.has(cell) and patches.get_noise_2dv(cell) > (RARE if sim.world.level_at(cell) == 0 else RARE_HIGH) - marsh:
			add.call(PADS[rng.randi() % PADS.size()], Vector2(cell) + (Vector2(shore) * 0.08 if shore else Vector2.ZERO), rng.randf_range(0.85, 1.1))
		if shore and not is_rocky and rng.randf() < REEDS + marsh * 2.0 and patches.get_noise_2d(cell.x + 60.0, cell.y) > -0.05 - marsh:
			add.call(&"l_reeds", Vector2(cell) + Vector2(shore) * 0.36 + Vector2(shore.y, shore.x) * rng.randf_range(-0.3, 0.3), rng.randf_range(0.8, 1.15))
		if _shores and _shores.currents.strength_at(cell) > 0.3:
			_add_sedge(cell, patches, rng, found)
		if ponds.has(cell):
			var bare := sim.world.level_at(cell) > 0
			for i in RIM_DRIFTS:
				var at := Vector2(cell) + Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				var bank := _bank_from(at, cell)
				var is_raft := patches.get_noise_2d(at.x * 1.6 + 30.0, at.y * 1.6) > (RAFT + 0.1 if bare else RAFT)
				if bank == Vector2.ZERO and not is_raft:
					continue
				# กอยาวทอดไปตามแนวฝั่ง
				var turn := atan2(bank.x, bank.y) if bank else rng.randf() * TAU
				found.append([DRIFTS[rng.randi() % DRIFTS.size()], Transform3D(Basis(Vector3.UP, turn + rng.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), Grid3D.to_water(at) + Vector3.UP * (0.008 + 0.002 * i))])
		if not found.is_empty():
			plants[cell] = found
	return plants


## พุ่มหญ้าน้ำเรียงชิดตลิ่งทุกด้านที่เป็นดิน กลางสายน้ำเว้นโล่ง
func _add_sedge(cell: Vector2i, patches: FastNoiseLite, rng: RandomNumberGenerator, found: Array) -> void:
	for step in Town.NEIGHBORS:
		var bank := cell + step
		if not _sim.world.in_bounds(bank) or not _sim.world.is_plain(bank) or _sim.world.terrain_at(bank) == WorldMap.Terrain.ROCK:
			continue
		if patches.get_noise_2d(cell.x * 1.7 + step.x * 3.0 - 80.0, cell.y * 1.7 + step.y * 3.0) < SEDGE_RARE:
			continue
		for i in rng.randi_range(2, 4):
			var at := Vector2(cell) + Vector2(step) * rng.randf_range(0.24, 0.40) + Vector2(step.y, step.x) * rng.randf_range(-0.48, 0.48)
			var size := rng.randf_range(0.65, 1.15)
			found.append([SEDGE, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * rng.randf_range(0.85, 1.2), size)), Grid3D.to_water(at)), SEDGE_COLORS[rng.randi() % SEDGE_COLORS.size()]])


## ใบเรียวพุ่งขึ้นจากโคนเดียวแล้วโค้งลงรอบตัว ใช้กับ leaf.gdshader จึงไหวตามลม
static func sedge() -> ArrayMesh:
	if _sedge:
		return _sedge
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SEDGE_BLADES:
		var way := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
		var foot := way * rng.randf_range(0.0, 0.10) + Vector3(rng.randf_range(-0.05, 0.05), -0.25, rng.randf_range(-0.05, 0.05))
		var tall := rng.randf_range(0.38, 0.82)
		var out := rng.randf_range(0.10, 0.46) * tall / 0.6
		var half := way.cross(Vector3.UP) * rng.randf_range(0.013, 0.022)
		var spine: Array[Vector3] = [foot, foot + way * out * 0.25 + Vector3.UP * (0.25 + tall * 0.62), foot + way * out * 0.62 + Vector3.UP * (0.25 + tall), foot + way * out * 1.15 + Vector3.UP * (0.25 + tall * (1.02 - out * 0.5))]
		var widths: Array[float] = [0.8, 1.0, 0.75, 0.0]
		var lights: Array[float] = [0.05, 0.42, 0.80, 1.0]
		var mark := rng.randf()
		for k in spine.size() - 1:
			for corner: Vector2i in [Vector2i(k, -1), Vector2i(k, 1), Vector2i(k + 1, 1), Vector2i(k, -1), Vector2i(k + 1, 1), Vector2i(k + 1, -1)]:
				tool.set_normal((Vector3.UP * 1.4 + way * 0.5).normalized())
				tool.set_uv(Vector2(0.0, lights[corner.x] * (0.75 + 0.25 * mark)))
				tool.set_uv2(Vector2(mark, 0.0))
				tool.add_vertex(spine[corner.x] + half * widths[corner.x] * corner.y)
	_sedge = tool.commit()
	return _sedge


## ทิศไปหาฝั่งที่อยู่ใกล้จุดนี้ ศูนย์คือไม่มีฝั่งในระยะ RIM
func _bank_from(at: Vector2, cell: Vector2i) -> Vector2:
	var best := Vector2.ZERO
	var nearest := RIM
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		if not _sim.world.in_bounds(near) or _sim.town.is_water(near):
			continue
		var edge := at.clamp(Vector2(near) - Vector2.ONE * 0.5, Vector2(near) + Vector2.ONE * 0.5) - at
		if edge.length() < nearest:
			nearest = edge.length()
			best = edge.normalized() if edge else Vector2(near - cell).normalized()
	return best


## เรียกเมื่อเมืองเปลี่ยน วาดใหม่เฉพาะเมื่อมีของมาทับหรือพ้นไป
func refresh() -> void:
	if _sim.world.is_vast():
		for area: Rect2i in _drawn_in.keys():
			if _free_in(area) != _drawn_in[area]:
				_redraw(area)
		return
	var free: Array[Vector2i] = []
	free.assign(_plants.keys().filter(_sim.town.is_open_water))
	if free == _drawn and not free.is_empty():
		return
	_drawn = free
	_leafy.clear()
	for child in get_children():
		child.queue_free()
	# แบ่งเป็นผืน แผนที่ใหญ่จึงวาดเฉพาะที่เห็น
	var blocks: Dictionary[Vector2i, Array] = {}
	for cell in free:
		blocks.get_or_add(cell / BLOCK, []).append(cell)
	for block in blocks:
		_draw(blocks[block], self)


func _draw(cells: Array, holder: Node3D) -> void:
	var places: Dictionary[StringName, Array] = {}
	var tints: Dictionary[StringName, Array] = {}
	for cell: Vector2i in cells:
		for plant: Array in _plants[cell]:
			places.get_or_add(plant[0], []).append(plant[1])
			tints.get_or_add(plant[0], []).append(plant[2] if plant.size() > 2 else Color.WHITE)
	for part in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[part])
		var colors: Array[Color] = []
		colors.assign(tints[part])
		var is_sedge: bool = part == SEDGE
		var many := Look.scatter_mesh(holder, sedge() if is_sedge else HomeBuilder.mesh_of(part), spots, colors, Look.leaf() if is_sedge else BuildingModels.thing_material())
		many.visibility_range_end = SEEN
		if part in FLOATING:
			WaterMirror.hide_from(many)
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part != &"l_stones":
			_leafy.append(many)


## บัวและกกหายไปในหน้าหนาว
func _process(_delta: float) -> void:
	for plant in _leafy:
		plant.visible = Look.season.w < 0.55
