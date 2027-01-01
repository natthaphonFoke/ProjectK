class_name Look
extends RefCounted
## แนวภาพของฉาก 3D และวัสดุที่ใช้ร่วมกันในแนวภาพวาด

const MODELS := preload("res://assets/models/painted.glb")
## วัวกับแกะตัวใหม่ ใช้แทนชื่อเดียวกันใน painted.glb
const HERD := preload("res://assets/models/herd.glb")
const GARDEN := preload("res://assets/models/garden.glb")
## จุดหมุนคอของสัตว์ที่ก้มกินหญ้า สูงและหน้า ตรงกับ neck ใน tools/blender
const NECKS: Dictionary[StringName, Vector2] = {&"p_cow": Vector2(0.62, 0.34), &"p_sheep": Vector2(0.46, 0.22), &"p_deer": Vector2(0.64, 0.24), &"p_doe": Vector2(0.64, 0.24)}
const WIND := Vector3(0.93, 0.0, 0.36)

## จริงคือภาพวาด เท็จคือภาพแบบเดิม
static var painted: bool = Settings.read("game", "painted", true)
## วินาทีที่ลมพัดมาแล้ว ใช้แทน TIME ของ shader เพื่อให้โค้ดกับภาพนับเวลาเดียวกัน
static var now := 10.0

## น้ำหนักของแต่ละฤดูในภาพ: ใบไม้ผลิ ร้อน ใบไม้ร่วง หิมะ
static var season := Vector4(1, 0, 0, 0)
## ฤดูตามวัน ใช้เลือกเสื้อผ้าที่เปลี่ยนตอนเที่ยงคืนทีเดียว
static var kind := Seasons.Kind.SPRING

static var _meshes: Dictionary[StringName, Mesh] = {}
static var _materials: Dictionary[StringName, ShaderMaterial] = {}


static func choose(on: bool) -> void:
	painted = on
	Settings.write("game", "painted", on)


static func advance(delta: float) -> void:
	now += delta
	for material: ShaderMaterial in _materials.values():
		material.set_shader_parameter(&"now", now)
	BuildingModels.advance(now)


## จุดเปลี่ยนในหนึ่งปี (Seasons.time_of_year) และน้ำหนักที่จุดนั้น สีเริ่มเปลี่ยนก่อนถึงฤดู หิมะละลายช่วงต้นใบไม้ผลิ
const YEAR: Array[float] = [0.0, 0.1, 0.8, 1.15, 1.75, 2.15, 2.85, 3.12, 3.85, 4.0]
const YEAR_LOOKS: Array[Vector4] = [Vector4(0.6, 0, 0, 0.4), Vector4(1, 0, 0, 0), Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 1, 0, 0),
	Vector4(0, 0, 1, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0.8, 1), Vector4(0, 0, 0.8, 1), Vector4(0.6, 0, 0, 0.4)]


## time คือค่าจาก Seasons.time_of_year
static func set_season(time: float) -> void:
	kind = int(time) % Seasons.Kind.size() as Seasons.Kind
	var next := 1
	while YEAR[next] < time:
		next += 1
	var look := YEAR_LOOKS[next - 1].lerp(YEAR_LOOKS[next], inverse_lerp(YEAR[next - 1], YEAR[next], time))
	if look.distance_squared_to(season) > 0.000001:
		season = look
		RenderingServer.global_shader_parameter_set(&"season", season)


static func mesh(kind: StringName) -> Mesh:
	if _meshes.is_empty():
		for file: PackedScene in [MODELS, HERD, GARDEN]:
			var scene := file.instantiate()
			for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[StringName(node.name)] = node.mesh
			scene.free()
		for grass in SoftGrass.KINDS:
			_meshes[grass] = SoftGrass.build(grass)
	return _meshes[kind]


## ใบไม้และของที่ลมพัด
static func leaf() -> ShaderMaterial:
	return _material(&"leaf", preload("res://view3d/painted/leaf.gdshader"))


## สัตว์และเรือ ลมไม่พัดตัว แต่ปีกและผ้ายังขยับ
static func body() -> ShaderMaterial:
	var material := _material(&"body", preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"sway", 0.0)
	return material


## สัตว์สี่ขา ขาก้าวและหัวก้มตามค่าจาก gait() ใน INSTANCE_CUSTOM
static func beast(kind: StringName) -> ShaderMaterial:
	var material := _material(StringName("beast_" + kind), preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"sway", 0.0)
	material.set_shader_parameter(&"neck", NECKS.get(kind, Vector2.ZERO))
	return material


## ท่าของสัตว์ตัวหนึ่ง: ก้าวถึงไหนแล้ว (หนึ่งรอบคือ TAU) ก้าวกว้างเท่าใด หรือก้มหัวแค่ไหน 0 ถึง 1 ตอนยืน
static func gait(stride: float, reach: float, is_running := false, bow := 0.0) -> Color:
	return Color(0, 0, fposmod(stride, TAU), reach + (2.0 if is_running else 0.0) if reach > 0.0 else -bow)


## พืชในไร่
static func crop() -> ShaderMaterial:
	var material := _material(&"crop", preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"turns", 0.0)
	return material


## ทุ่งข้าวรอบไร่ (WheatLand) เขียวอมทองในฤดูใบไม้ผลิ ทองทั้งทุ่งในฤดูร้อน หน้าหนาวเหลือตอ
static func wheat() -> ShaderMaterial:
	var material := _material(&"wheat", preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"turns", 0.0)
	material.set_shader_parameter(&"field", 1.0)
	return material


## ดอกไม้ในทุ่ง หุบหายในฤดูหนาว
static func flower() -> ShaderMaterial:
	var material := _material(&"flower", preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"flower", 1.0)
	return material


static func grass() -> ShaderMaterial:
	return _material(&"grass", preload("res://view3d/painted/grass.gdshader"))


## ขอบหญ้าและหญ้ากลางทางของทางดิน (DirtTurf)
static func turf() -> ShaderMaterial:
	return _material(&"turf", preload("res://view3d/painted/turf.gdshader"))


static func street_steps() -> ShaderMaterial:
	return _material(&"street_steps", preload("res://view3d/painted/street_steps.gdshader"))


static func ground() -> ShaderMaterial:
	return _material(&"ground", preload("res://view3d/painted/ground.gdshader"))


static func fall() -> ShaderMaterial:
	return _material(&"fall", preload("res://view3d/painted/fall.gdshader"))


static func rock() -> ShaderMaterial:
	var material := _material(&"rock", preload("res://view3d/painted/rock.gdshader"))
	if material.get_shader_parameter(&"noise") == null:
		material.set_shader_parameter(&"noise", GroundView.create_noise())
	return material


static func brook() -> ShaderMaterial:
	return _material(&"brook", preload("res://view3d/painted/brook.gdshader"))


static func mist() -> ShaderMaterial:
	return _material(&"mist", preload("res://view3d/painted/mist.gdshader"))


static func water() -> ShaderMaterial:
	return _material(&"water", preload("res://view3d/painted/water.gdshader"))


## places กับ colors ยาวเท่ากัน
static func scatter(parent: Node3D, kind: StringName, places: Array[Transform3D], colors: Array[Color], material: Material,
		births: Array[float] = []) -> MultiMeshInstance3D:
	return scatter_mesh(parent, mesh(kind), places, colors, material, births)


## births คือเวลาที่แต่ละชิ้นงอกขึ้นมา (Look.now) ว่างคือมีอยู่แล้ว
static func scatter_mesh(parent: Node3D, shape: Mesh, places: Array[Transform3D], colors: Array[Color], material: Material,
		births: Array[float] = []) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, colors[i])
		many.set_instance_custom_data(i, Color(0, births[i] if births else 0.0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	parent.add_child(node)
	return node


static func _material(key: StringName, shader: Shader) -> ShaderMaterial:
	if not _materials.has(key):
		var material := ShaderMaterial.new()
		material.shader = shader
		_materials[key] = material
	return _materials[key]
