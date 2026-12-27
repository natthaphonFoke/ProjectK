class_name WaterPlants
extends Node3D
## ดอกบัวเป็นกอในน้ำใกล้ฝั่ง ต้นกกริมตลิ่ง และก้อนหินในน้ำข้างผา ที่เดิมเสมอเพราะคิดจากช่อง
## บ้านยกเสา สะพาน หรือท่าเรือมาสร้างตรงไหน ของตรงนั้นหลบให้

const PADS: Array[StringName] = [&"l_pads_0", &"l_pads_1", &"l_pads_2"]
const SEEN := 110.0
## บัวขึ้นเป็นหย่อม ค่ายิ่งมากยิ่งหายาก
const RARE := 0.02
const RARE_HIGH := 0.18
const REEDS := 0.42
const STONES := 0.35

var _sim: Simulation
## ของแต่ละช่อง: [ชื่อชิ้น, ตำแหน่ง]
var _plants: Dictionary[Vector2i, Array] = {}
var _drawn: Array[Vector2i] = []
var _leafy: Array[Node3D] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	_find()
	refresh()


## ผู้เล่นขุดหรือถมน้ำ
func reshape() -> void:
	_drawn.clear()
	_find()
	refresh()


func _find() -> void:
	var sim := _sim
	# บัวขึ้นในน้ำนิ่งเท่านั้น ทะเลและแม่น้ำใหญ่ไม่มี
	var ponds := Shores.ponds_of(sim.world)
	_plants.clear()
	var patches := FastNoiseLite.new()
	patches.seed = 11
	patches.frequency = 0.16
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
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
		var add := func(part: StringName, at: Vector2, size: float) -> void:
			found.append([part, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Grid3D.to_world(at) + Vector3.UP * (GroundView.WATER_HEIGHT + 0.015))])
		if shore and is_rocky and rng.randf() < STONES:
			add.call(&"l_stones", Vector2(cell) + Vector2(shore) * 0.12, rng.randf_range(0.8, 1.3))
		elif is_near and ponds.has(cell) and patches.get_noise_2dv(cell) > (RARE if sim.world.level_at(cell) == 0 else RARE_HIGH):
			add.call(PADS[rng.randi() % PADS.size()], Vector2(cell) + (Vector2(shore) * 0.08 if shore else Vector2.ZERO), rng.randf_range(0.85, 1.1))
		if shore and not is_rocky and rng.randf() < REEDS and patches.get_noise_2d(cell.x + 60.0, cell.y) > -0.05:
			add.call(&"l_reeds", Vector2(cell) + Vector2(shore) * 0.36 + Vector2(shore.y, shore.x) * rng.randf_range(-0.3, 0.3), rng.randf_range(0.8, 1.15))
		if not found.is_empty():
			_plants[cell] = found


## เรียกเมื่อเมืองเปลี่ยน วาดใหม่เฉพาะเมื่อมีของมาทับหรือพ้นไป
func refresh() -> void:
	var free: Array[Vector2i] = []
	free.assign(_plants.keys().filter(_sim.town.is_open_water))
	if free == _drawn and not free.is_empty():
		return
	_drawn = free
	_leafy.clear()
	for child in get_children():
		child.queue_free()
	var places: Dictionary[StringName, Array] = {}
	for cell in free:
		for plant: Array in _plants[cell]:
			places.get_or_add(plant[0], []).append(plant[1])
	for part in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[part])
		var colors: Array[Color] = []
		colors.resize(spots.size())
		colors.fill(Color.WHITE)
		var many := Look.scatter_mesh(self, HomeBuilder.mesh_of(part), spots, colors, BuildingModels.thing_material())
		many.visibility_range_end = SEEN
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part != &"l_stones":
			_leafy.append(many)


## บัวและกกหายไปในหน้าหนาว
func _process(_delta: float) -> void:
	for plant in _leafy:
		plant.visible = Look.season.w < 0.55
