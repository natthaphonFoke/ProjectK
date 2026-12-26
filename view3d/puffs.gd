class_name Puffs
extends RefCounted
## ควัน ไอน้ำ และตัวโน้ต: แผ่นเล็กๆ ที่ลอยขึ้นแล้วจางหาย เริ่มแบบยังไม่ปล่อย

static var _soft: GradientTexture2D


static func create(amount: int, life: float, color: Color, size: float, texture: Texture2D) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture if texture else soft_disc()
	quad.material = material
	node.mesh = quad
	node.amount = amount
	node.lifetime = life
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.direction = Vector3(0.25, 1, 0)
	node.spread = 12.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 0.35
	node.initial_velocity_max = 0.6
	node.scale_amount_min = 0.7
	node.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.25, color)
	node.color_ramp = fade
	return node


## วงกลมขอบนุ่ม
static func soft_disc() -> GradientTexture2D:
	if _soft:
		return _soft
	var texture := GradientTexture2D.new()
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, Color.WHITE)
	texture.gradient.set_color(1, Color(1, 1, 1, 0))
	_soft = texture
	return texture
