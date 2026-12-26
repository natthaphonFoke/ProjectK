class_name ShotView
extends Node3D
## ลูกธนูหรือลูกไฟที่พุ่งจากคนยิงไปหาเป้าหมาย

signal landed

const SPEED := 22.0
const HEIGHT := 0.95
const ARC := 0.12

var _from: Vector3
var _to: Vector3
var _time := 0.0
var _length: float


## color โปร่งใสคือลูกธนูธรรมดา
func _init(from: Vector3, to: Vector3, color := Color.TRANSPARENT) -> void:
	_from = from + Vector3(0, HEIGHT, 0)
	_to = to + Vector3(0, HEIGHT * 0.7, 0)
	_length = maxf(_from.distance_to(_to) / SPEED, 0.05)
	position = _from
	var body := MeshInstance3D.new()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	if color.a > 0.0:
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.32
		ball.radial_segments = 10
		ball.rings = 5
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color.lightened(0.35)
		ball.material = material
		body.mesh = ball
		var trail := Puffs.create(18, 0.35, Color(color, 0.7), 0.42, null)
		add_child(trail)
		trail.ready.connect(trail.set_emitting.bind(true))
	else:
		var stick := BoxMesh.new()
		stick.size = Vector3(0.035, 0.035, 0.62)
		material.albedo_color = Color("8a6844")
		stick.material = material
		body.mesh = stick
	add_child(body)


func _ready() -> void:
	look_at_from_position(_from, _to)


func _process(delta: float) -> void:
	_time += delta / _length
	if _time >= 1.0:
		landed.emit()
		queue_free()
		return
	position = _from.lerp(_to, _time) + Vector3.UP * sin(_time * PI) * ARC * _from.distance_to(_to)
