class_name Petals
extends RefCounted
## กลีบดอกไม้และใบไม้ที่ลอยไปตามลม


static func create(amount: int, life: float, colors: Array) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.13, 0.09)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	quad.material = material
	node.mesh = quad
	node.amount = amount
	node.lifetime = life
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.direction = Look.WIND + Vector3(0, 0.25, 0)
	node.spread = 35.0
	node.initial_velocity_min = 0.6
	node.initial_velocity_max = 1.7
	node.gravity = Vector3(0.25, -0.55, 0.1)
	node.particle_flag_rotate_y = true
	node.angle_min = -180.0
	node.angle_max = 180.0
	node.angular_velocity_min = -160.0
	node.angular_velocity_max = 160.0
	node.scale_amount_min = 0.7
	node.scale_amount_max = 1.3
	var ramp := Gradient.new()
	ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	for i in colors.size():
		if i < 2:
			ramp.set_offset(i, i / float(colors.size()))
			ramp.set_color(i, colors[i])
		else:
			ramp.add_point(i / float(colors.size()), colors[i])
	node.color_initial_ramp = ramp
	return node
