class_name HealthBar
extends MeshInstance3D
## แถบเหนือหัวระหว่างสู้ หรือเวลาที่เหลือของคนที่รอความช่วยเหลือ

const PEOPLE := Color("7fce6a")
const FOES := Color("e0584a")
const HELP := Color("ffd24a")

var _material := ShaderMaterial.new()


func _init(height: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 0.09)
	mesh = quad
	_material.shader = preload("res://view3d/health_bar.gdshader")
	_material.render_priority = 10
	material_override = _material
	position.y = height
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()


func show_part(part: float, color: Color) -> void:
	show()
	_material.set_shader_parameter(&"part", clampf(part, 0.0, 1.0))
	_material.set_shader_parameter(&"color", color)
