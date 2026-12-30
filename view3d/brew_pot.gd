class_name BrewPot
extends Node3D
## หม้อยาตั้งบนกองถ่านหน้านักปรุงยา น้ำยาและไอเป็นสีของยาที่กำลังทำ

const IRON := Color("4b4650")
const RIM := Color("6d6670")
const TOP := 0.38
const WIDE := 0.18

static var _fire: QuadMesh

var _brew := StandardMaterial3D.new()
var _steam := Puffs.create(5, 1.6, Color(1, 1, 1, 0.3), 0.2, null)


func _init() -> void:
	var fire := MeshInstance3D.new()
	fire.mesh = NatureView.mesh_of(&"campfire")
	fire.material_override = NatureView.material_of(&"rock_small")
	fire.scale = Vector3.ONE * 0.62
	add_child(fire)
	if _fire == null:
		_fire = QuadMesh.new()
		_fire.size = Vector2(0.8, 0.4)
		_fire.center_offset = Vector3(0, 0.2, 0)
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://view3d/flame.gdshader")
		_fire.material = paint
	var flame := MeshInstance3D.new()
	flame.mesh = _fire
	flame.position.y = 0.03
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flame)
	var bowl := SphereMesh.new()
	bowl.radius = WIDE
	bowl.height = WIDE * 1.15
	bowl.is_hemisphere = true
	bowl.radial_segments = 20
	bowl.rings = 10
	_add(bowl, _paint(IRON), TOP).rotation.x = PI
	var rim := TorusMesh.new()
	rim.outer_radius = WIDE * 0.96
	rim.inner_radius = WIDE * 0.72
	rim.rings = 20
	rim.ring_segments = 8
	_add(rim, _paint(RIM), TOP)
	var soup := CylinderMesh.new()
	soup.top_radius = WIDE * 0.8
	soup.bottom_radius = WIDE * 0.8
	soup.height = 0.02
	soup.radial_segments = 20
	soup.rings = 0
	_brew.roughness = 1.0
	_brew.emission_enabled = true
	_brew.emission_energy_multiplier = 0.15
	_add(soup, _brew, TOP)
	_steam.position.y = TOP + 0.06
	add_child(_steam)


func show_brew(color: Color) -> void:
	var deep := Color.from_hsv(color.h, minf(color.s * 1.7, 0.85), color.v * 0.85)
	_brew.albedo_color = deep
	_brew.emission = deep
	_steam.color = Color.WHITE.lerp(color, 0.6)


func set_burning(on: bool) -> void:
	visible = on
	_steam.emitting = on


static func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	return material


func _add(mesh: PrimitiveMesh, material: Material, high: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	mesh.material = material
	part.mesh = mesh
	part.position.y = high
	add_child(part)
	return part
