class_name UpgradeShine
extends Node3D
## ตอนบ้านยกระดับ: ฝุ่นฟุ้งรอบฐาน แล้วประกายทองกับกลีบดอกไม้ลอยวนขึ้นรอบบ้าน

const LIFE := 3.2
const GOLD := Color("ffd35c")
const PETALS: Array[Color] = [Color("ffb3c0"), Color("fff4e0"), Color("ffd98a")]


## half คือครึ่งหนึ่งของที่ดิน high คือความสูงของหลังคา
func _init(half: Vector2, high: float) -> void:
	var dust := Puffs.create(26, 1.1, Color(0.96, 0.92, 0.82, 0.75), 1.1, null)
	_spread(dust, Vector3(half.x, 0.1, half.y), 1.0)
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 0.6
	dust.initial_velocity_max = 1.6
	for i in PETALS.size() + 1:
		var bits := CPUParticles3D.new()
		bits.mesh = _bit(GOLD if i == 0 else PETALS[i - 1], 0.17 if i == 0 else 0.12, i == 0)
		bits.amount = 34 if i == 0 else 12
		bits.lifetime = 1.9
		bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spread(bits, Vector3(half.x * 1.05, 0.2, half.y * 1.05), 0.55)
		bits.direction = Vector3.UP
		bits.spread = 14.0
		bits.gravity = Vector3(0, -0.35, 0)
		bits.initial_velocity_min = high * 0.45
		bits.initial_velocity_max = high * 0.85
		bits.orbit_velocity_min = 0.0
		bits.tangential_accel_min = 1.2
		bits.tangential_accel_max = 2.2
		bits.angle_max = 360.0
		var size := Curve.new()
		size.add_point(Vector2(0, 0))
		size.add_point(Vector2(0.15, 1))
		size.add_point(Vector2(0.7, 0.8))
		size.add_point(Vector2(1, 0))
		bits.scale_amount_curve = size


func _ready() -> void:
	for child: CPUParticles3D in get_children():
		child.emitting = true
	get_tree().create_timer(LIFE).timeout.connect(queue_free)


func _spread(node: CPUParticles3D, reach: Vector3, burst: float) -> void:
	node.one_shot = true
	node.explosiveness = burst
	node.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	node.emission_box_extents = reach
	add_child(node)


## ประกายเป็นรูปข้าวหลามตัดสี่แฉก กลีบเป็นแผ่นรี
static func _bit(color: Color, size: float, is_spark: bool) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := PackedVector2Array()
	for i in 8:
		points.append(Vector2.from_angle(TAU * i / 8.0) * size * (1.0 if i % 2 == 0 else 0.30) if is_spark else Vector2.from_angle(TAU * i / 8.0) * Vector2(size, size * 0.6))
	for i in 8:
		for point: Vector2 in [Vector2.ZERO, points[i], points[(i + 1) % 8]]:
			tool.add_vertex(Vector3(point.x, point.y, 0))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()
