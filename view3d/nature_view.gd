class_name NatureView
extends Node3D
## ต้นไม้ หิน หญ้า และดอกไม้ แบ่งเป็นผืน แต่ละผืนใช้ MultiMesh หนึ่งชุดต่อหนึ่งแบบ
## ตำแหน่งสุ่มจากพิกัดช่อง วาดใหม่กี่ครั้งจึงเหมือนเดิม

const MODELS := preload("res://assets/models/nature.glb")
const ATLAS := preload("res://assets/models/nature.png")
const TREE_MODELS := preload("res://assets/models/trees.glb")
const TREE_ATLAS := preload("res://assets/models/trees.png")
const PROP_MODELS := preload("res://assets/models/props.glb")
const PROP_ATLAS := preload("res://assets/models/props.png")
const STILL: Array[StringName] = [&"rock_big", &"rock_small"]
const TREES: Array[StringName] = [&"oak", &"birch", &"maple", &"apple", &"spruce", &"spruce_blue"]
## แบบที่อยู่ใน trees.glb
const PAINTED: Array[StringName] = [&"oak", &"birch", &"maple", &"apple", &"spruce", &"spruce_blue", &"bush"]
const FLOWERS: Array[StringName] = [&"pink", &"yellow", &"purple"]
## สีของต้นที่อยู่ในเขตตัดไม้หรือขุดหิน
const MARKED := Color(1.25, 1.0, 0.62)
const MARKED_ROCK := Color(1.12, 1.0, 0.78)
## กอหญ้าและดอกไม้หม่นลงให้กลืนกับพื้น
const SMALL_TINT := Color(0.62, 0.66, 0.55)

static var _meshes: Dictionary[StringName, Mesh] = {}
static var _materials: Dictionary[int, ShaderMaterial] = {}

## ผืนหนึ่งกว้างกี่ช่อง
var chunk_size := 16
## เวลาวาดต่อเฟรม (ไมโครวินาที) เมื่อ is_patient ผืนที่เหลือรอใน _waiting
const PLANT_TIME := 2500
var is_patient := false
var _waiting: Dictionary[Vector2i, bool] = {}
var _sim: Simulation
var _dirty: Dictionary[Vector2i, bool] = {}
var _chunks: Dictionary[Vector2i, Node3D] = {}
var _occupied: Dictionary[Vector2i, bool] = {}
## ต้นไม้ในแปลงบ้าน (HomesteadModel.trees_of) ตามช่องที่ต้นนั้นอยู่
var _garden: Dictionary[Vector2i, Array] = {}
## ช่องในเขตงาน
var _marked: Dictionary[Vector2i, bool] = {}
var _spruces := FastNoiseLite.new()


## โมเดลต้นไม้หนึ่งแบบ
static func mesh_of(kind: StringName) -> Mesh:
	if Look.painted:
		return Look.mesh(&"p_wheat") if kind == &"wheat" else BuildingModels.thing(kind)
	if _meshes.is_empty():
		# trees.glb มาทีหลังจึงแทนต้นไม้ชื่อเดียวกันของชุดเก่า
		for models: PackedScene in [MODELS, TREE_MODELS, PROP_MODELS]:
			var scene := models.instantiate()
			for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[StringName(node.name)] = (node as MeshInstance3D).mesh
			scene.free()
	return _meshes[kind]


static func material_of(kind: StringName) -> ShaderMaterial:
	if Look.painted:
		return Look.crop() if kind == &"wheat" else BuildingModels.thing_material()
	var painted := kind in PAINTED
	var prop := kind in PropsView.KINDS
	var still := prop or kind in STILL
	var sort := 3 if prop else 2 if painted else int(still)
	if not _materials.has(sort):
		var material := ShaderMaterial.new()
		material.shader = preload("res://view3d/nature.gdshader")
		material.set_shader_parameter(&"atlas", TREE_ATLAS if painted else PROP_ATLAS if prop else ATLAS)
		material.set_shader_parameter(&"baked_light", 1.0 if painted else 0.0)
		material.set_shader_parameter(&"sway", 0.0 if still else 0.006)
		material.set_shader_parameter(&"brightness", 0.9 if still else (1.0 if painted else 1.12))
		_materials[sort] = material
	return _materials[sort]


static func scatter(parent: Node3D, kind: StringName, places: Array[Transform3D], colors: Array[Color]) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh_of(kind)
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material_of(kind)
	parent.add_child(node)
	return node


func setup(sim: Simulation) -> void:
	_sim = sim
	_spruces.seed = 3
	_spruces.frequency = 0.045
	_occupied = _find_occupied()
	_garden = _find_garden()
	for cell in sim.zones.cells():
		_marked[cell] = true
	_is_streamed = sim.world.is_vast()
	if not _is_streamed:
		for y in ceili(sim.world.size.y / float(chunk_size)):
			for x in ceili(sim.world.size.x / float(chunk_size)):
				_refresh_chunk(Vector2i(x, y))
	sim.world.terrain_changed.connect(func(cell: Vector2i) -> void: _refresh_later(cell / chunk_size))
	sim.saplings.resized.connect(func(cell: Vector2i) -> void: _refresh_later(cell / chunk_size))
	sim.zones.changed.connect(func() -> void:
		var before := _marked
		_marked = {}
		for cell in _sim.zones.cells():
			_marked[cell] = true
		_refresh_changed(before, _marked))


## โลกใบใหญ่มีเฉพาะผืนรอบกล้อง ผืนที่ยังไม่มีไม่ต้องวาดใหม่ มันอ่านค่าล่าสุดเองเมื่อถึงคิว
var _is_streamed := false


func show_chunk(chunk: Vector2i) -> void:
	_refresh_chunk(chunk)


func drop_chunk(chunk: Vector2i) -> void:
	if _chunks.has(chunk):
		_chunks[chunk].queue_free()
		_chunks.erase(chunk)
	_waiting.erase(chunk)
	_dirty.erase(chunk)


## ช่องที่เพิ่งรื้อ ดอกไม้ป่ายังไม่ขึ้นจนกว่าของเดิมจะหายไปจริง
var resting: Dictionary[Vector2i, float] = {}


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	var before := _occupied
	_occupied = _find_occupied()
	var old := _garden
	_garden = _find_garden()
	# แปลงที่หมุนใช้ช่องเดิม แต่ต้นไม้ย้ายที่
	for cell in old.merged(_garden):
		if old.get(cell, []) != _garden.get(cell, []):
			before.erase(cell)
			if not _occupied.has(cell):
				before[cell] = true
	_refresh_changed(before, _occupied)


## ผู้เล่นปรับที่ดิน ปลูกใหม่บนความสูงใหม่
func reshape(cells: Array[Vector2i]) -> void:
	var dirty: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		for near in Neighborhoods.around(cell):
			if _sim.world.in_bounds(near):
				dirty[near / chunk_size] = true
	for chunk in dirty:
		_ask(chunk)


## วาดผืนนี้ใหม่ ถ้า is_patient เข้าคิวรอ carry_on()
func _ask(chunk: Vector2i) -> void:
	if _is_streamed and not _chunks.has(chunk):
		return
	if is_patient:
		_waiting[chunk] = true
	else:
		_refresh_chunk(chunk)


## วาดผืนที่รออยู่จนหมดเวลาของเฟรมนี้ อย่างน้อยหนึ่งผืน คืนจริงถ้าได้วาด
func carry_on() -> bool:
	if _waiting.is_empty():
		return false
	var from := Time.get_ticks_usec()
	for chunk: Vector2i in _waiting.keys():
		_waiting.erase(chunk)
		_refresh_chunk(chunk)
		if Time.get_ticks_usec() - from > PLANT_TIME:
			break
	return true


## ช่องที่มีถนน อาคาร หรือลานกองไฟ
func _find_occupied() -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell in _sim.town.road_cells():
		found[cell] = true
	for cell in resting:
		found[cell] = true
	for building: Building in _sim.town.buildings.values():
		for cell in Plot.cells_of(building.spot, Vector2(building.front()), building.heading, 0.4) if building.is_free else building.cells():
			# ต้นไม้ในไซต์ยังอยู่จนกว่าคนจะมาโค่น
			if not _sim.town.is_wooded_cell(cell):
				found[cell] = true
	for court in _sim.town.courts().courts:
		found[court.heart] = true
	for yard in _sim.town.yards:
		found[yard.cell] = true
		for cell in yard.seats():
			if _sim.world.in_bounds(cell) and _sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS:
				found[cell] = true
	return found


func _find_garden() -> Dictionary[Vector2i, Array]:
	var found: Dictionary[Vector2i, Array] = {}
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.HOMESTEAD:
			for tree in HomesteadModel.trees_of(building):
				found.get_or_add(Vector2i((tree[1] as Vector2).round()), []).append(tree)
	return found


## วาดใหม่เฉพาะผืนที่มีช่องเปลี่ยน
func _refresh_changed(before: Dictionary[Vector2i, bool], after: Dictionary[Vector2i, bool]) -> void:
	var dirty: Dictionary[Vector2i, bool] = {}
	for cell in before:
		if not after.has(cell):
			dirty[cell / chunk_size] = true
	for cell in after:
		if not before.has(cell):
			dirty[cell / chunk_size] = true
	for chunk in dirty:
		_ask(chunk)


## หลายช่องเปลี่ยนพร้อมกันตอนระบายต้นไม้ วาดแต่ละผืนใหม่ครั้งเดียวต่อเฟรม
func _refresh_later(chunk: Vector2i) -> void:
	if _dirty.is_empty():
		_refresh_dirty.call_deferred()
	_dirty[chunk] = true


func _refresh_dirty() -> void:
	var chunks := _dirty.keys()
	_dirty.clear()
	for chunk: Vector2i in chunks:
		_ask(chunk)


func _refresh_chunk(chunk: Vector2i) -> void:
	var area := Rect2i(chunk * chunk_size, Vector2i.ONE * chunk_size).intersection(Rect2i(Vector2i.ZERO, _sim.world.size))
	if _chunks.has(chunk):
		_chunks[chunk].queue_free()
	var node := Node3D.new()
	_chunks[chunk] = node
	add_child(node)
	var places: Dictionary[StringName, Array] = {}
	var colors: Dictionary[StringName, Array] = {}
	for cell in Town.cells_in(area):
		if _occupied.has(cell):
			_plant_yard(cell, places, colors)
			for tree: Array in _garden.get(cell, []):
				places.get_or_add(tree[0], []).append(Transform3D(tree[2], Grid3D.to_world(tree[1])))
				colors.get_or_add(tree[0], []).append(tree[3])
		else:
			_plant(cell, places, colors)
	for kind in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		var tints: Array[Color] = []
		tints.assign(colors[kind])
		_draw_kind(node, kind, spots, tints)


func _plant_yard(_cell: Vector2i, _places: Dictionary[StringName, Array], _colors: Dictionary[StringName, Array]) -> void:
	pass


func _draw_kind(node: Node3D, kind: StringName, spots: Array[Transform3D], tints: Array[Color]) -> void:
	var many := scatter(node, kind, spots, tints)
	if kind not in TREES and kind not in STILL:
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		many.visibility_range_end = 110.0


func _plant(cell: Vector2i, places: Dictionary[StringName, Array], colors: Dictionary[StringName, Array]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var marked := _marked.has(cell)
	var add := func(kind: StringName, spot: Vector2, scale: float) -> void:
		if not places.has(kind):
			places[kind] = []
			colors[kind] = []
		var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * scale)
		places[kind].append(Transform3D(turned, Grid3D.to_world(Vector2(cell) + spot)))
		var light := rng.randf_range(0.85, 1.12)
		var tint := Color(light * rng.randf_range(0.94, 1.08), light, light * rng.randf_range(0.9, 1.05))
		if kind == &"grass":
			tint *= SMALL_TINT
		if marked:
			tint *= MARKED_ROCK if kind in STILL else MARKED
		colors[kind].append(tint)
	match _sim.world.terrain_at(cell):
		WorldMap.Terrain.FOREST:
			# เว้นกลางช่องไว้ให้คนยืนทำงาน
			var angle := rng.randf() * TAU
			for i in 2:
				var spot := Vector2.from_angle(angle + PI * i) * rng.randf_range(0.26, 0.40)
				var leafy := _spruces.get_noise_2dv(cell) + rng.randf_range(-0.2, 0.2) < 0.05
				var pick := rng.randf()
				var kind: StringName = &"spruce" if pick < 0.75 else &"spruce_blue"
				if leafy:
					kind = _leafy(pick)
				add.call(kind, spot, rng.randf_range(0.72, 1.1))
			if rng.randf() < 0.3:
				add.call(&"bush", _spot(rng), rng.randf_range(0.7, 1.1))
			if rng.randf() < 0.5:
				add.call(&"grass", _spot(rng), rng.randf_range(0.8, 1.2))
		WorldMap.Terrain.ROCK:
			var angle := rng.randf() * TAU
			add.call(&"rock_big", Vector2.from_angle(angle) * 0.27, rng.randf_range(0.65, 1.25))
			for i in rng.randi_range(1, 3):
				add.call(&"rock_small", Vector2.from_angle(angle + 1.4 + i * 1.2) * 0.38, rng.randf_range(0.6, 1.2))
		WorldMap.Terrain.GRASS:
			for i in rng.randi_range(0, 2):
				add.call(&"grass", _spot(rng), rng.randf_range(0.6, 1.1))
			if rng.randf() < 0.06:
				var kind: StringName = FLOWERS[absi(hash(cell / 5)) % FLOWERS.size()]
				for i in rng.randi_range(2, 4):
					add.call(kind, _spot(rng), rng.randf_range(0.7, 1.05))
			elif rng.randf() < 0.025:
				add.call(&"bush" if rng.randf() < 0.6 else &"rosebush", _spot(rng), rng.randf_range(0.8, 1.2))


## โอ๊กเป็นหลัก ต้นอื่นแซม
func _leafy(pick: float) -> StringName:
	if pick < 0.45:
		return &"oak"
	if pick < 0.72:
		return &"birch"
	return &"maple" if pick < 0.93 else &"apple"


func _spot(rng: RandomNumberGenerator) -> Vector2:
	return Vector2(rng.randf_range(-0.45, 0.45), rng.randf_range(-0.45, 0.45))
