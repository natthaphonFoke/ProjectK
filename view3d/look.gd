class_name Look
extends RefCounted
## แนวภาพของฉาก 3D และวัสดุที่ใช้ร่วมกันในแนวภาพวาด

const MODELS := preload("res://assets/models/painted.glb")
const WIND := Vector3(0.93, 0.0, 0.36)

## จริงคือภาพวาด เท็จคือภาพแบบเดิม
static var painted: bool = Settings.read("game", "painted", true)
## วินาทีที่ลมพัดมาแล้ว ใช้แทน TIME ของ shader เพื่อให้โค้ดกับภาพนับเวลาเดียวกัน
static var now := 10.0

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


static func mesh(kind: StringName) -> Mesh:
	if _meshes.is_empty():
		var scene := MODELS.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(node.name)] = node.mesh
		scene.free()
	return _meshes[kind]


## ใบไม้และของที่ลมพัด
static func leaf() -> ShaderMaterial:
	return _material(&"leaf", preload("res://view3d/painted/leaf.gdshader"))


## สัตว์และเรือ ลมไม่พัดตัว แต่ปีกและผ้ายังขยับ
static func body() -> ShaderMaterial:
	var material := _material(&"body", preload("res://view3d/painted/leaf.gdshader"))
	material.set_shader_parameter(&"sway", 0.0)
	return material


static func grass() -> ShaderMaterial:
	return _material(&"grass", preload("res://view3d/painted/grass.gdshader"))


static func ground() -> ShaderMaterial:
	return _material(&"ground", preload("res://view3d/painted/ground.gdshader"))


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
