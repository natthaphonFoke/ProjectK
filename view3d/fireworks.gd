class_name Fireworks
extends Node3D
## พลุเหนือเมืองตอนขึ้นยุคใหม่หรือสร้างปราสาทเสร็จ

const COLORS: Array[Color] = [Color("ffd070"), Color("ff8a76"), Color("8fd8ff"), Color("b8f08a"), Color("e0a8ff")]
const GAP := 0.42
const SPREAD := 11.0

var _left: int
var _wait := 0.0
var _count := 0


func _init(middle: Vector3, count: int) -> void:
	position = middle
	_left = count


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if _left <= 0:
		if _wait < -4.0:
			queue_free()
		return
	_wait = GAP
	_left -= 1
	_count += 1
	var turn := _count * 2.4
	_burst(Vector3(cos(turn) * SPREAD * fmod(_count * 0.37, 1.0), 10.0 + fmod(_count * 2.7, 5.0), sin(turn) * SPREAD * fmod(_count * 0.53, 1.0)), COLORS[_count % COLORS.size()])


func _burst(at: Vector3, color: Color) -> void:
	var sparks := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	ball.radial_segments = 6
	ball.rings = 3
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color.lightened(0.25)
	ball.material = paint
	sparks.mesh = ball
	sparks.amount = 46
	sparks.lifetime = 1.7
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 5.0
	sparks.initial_velocity_max = 6.5
	sparks.damping_min = 2.5
	sparks.damping_max = 3.5
	sparks.gravity = Vector3(0, -2.2, 0)
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(0.6, 0.8))
	fade.add_point(Vector2(1, 0))
	sparks.scale_amount_curve = fade
	sparks.position = at
	sparks.finished.connect(sparks.queue_free)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)
	sparks.emitting = true
