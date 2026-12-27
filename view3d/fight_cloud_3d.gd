class_name FightCloud3D
extends Node3D
## เมฆต่อสู้ในเมือง คลุมคนกับผู้บุกรุกที่กำลังสู้กัน ก้อนควันกระเพื่อมและมีประกายกระเด็นออกมา

const PUFFS := 13
const RADIUS := 1.9

var _balls: Array[MeshInstance3D] = []
var _homes: PackedVector3Array = []
## ดาบไขว้กลางก้อน
var _swords := Sprite3D.new()
var _now := randf() * 10.0
var _until_star := 0.0
var _grown := 0.0


func _init() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view3d/painted/fight_cloud.gdshader")
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	ball.material = paint
	for i in PUFFS:
		var puff := MeshInstance3D.new()
		puff.mesh = ball
		add_child(puff)
		_balls.append(puff)
		var turn := i * 2.399
		var far := RADIUS * sqrt((i + 0.4) / PUFFS)
		_homes.append(Vector3(cos(turn) * far, 0.75 + 0.75 * (1.0 - far / RADIUS) + 0.25 * sin(i * 3.1), sin(turn) * far))
	_swords.texture = Kit.glyph(&"swords")
	_swords.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_swords.no_depth_test = true
	_swords.render_priority = 5
	_swords.shaded = false
	_swords.pixel_size = 1.7 / maxf(_swords.texture.get_width(), 1.0)
	add_child(_swords)
	var dust := Puffs.create(16, 1.0, Color(0.90, 0.84, 0.72, 0.6), 1.3, null)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = RADIUS
	dust.spread = 80.0
	dust.initial_velocity_max = 1.6
	dust.position.y = 0.4
	add_child(dust)
	dust.ready.connect(dust.set_emitting.bind(true))


## delta เป็นเวลาในเกม หยุดเกมแล้วเมฆก็หยุด
func show_at(delta: float) -> void:
	_now += delta
	_grown = minf(_grown + delta * 2.6, 1.0)
	var size := 1.0 + 1.9 * pow(_grown - 1.0, 3.0) + 0.9 * pow(_grown - 1.0, 2.0)
	for i in PUFFS:
		var beat := sin(_now * 8.0 + i * 1.9)
		_balls[i].position = (_homes[i] + Vector3(sin(_now * 5.0 + i), beat * 0.6, cos(_now * 4.3 + i * 2.0)) * 0.13) * size
		_balls[i].scale = Vector3.ONE * (0.92 + 0.12 * beat) * maxf(size, 0.02) * (1.05 if i < 4 else 0.86)
	_swords.position = Vector3(sin(_now * 23.0) * 0.05, 1.45 + cos(_now * 19.0) * 0.05, 0)
	_swords.scale = Vector3.ONE * maxf(size, 0.02) * (1.0 + 0.08 * sin(_now * 11.0))
	_until_star -= delta
	if delta > 0.0 and _until_star <= 0.0:
		_until_star = randf_range(0.16, 0.34)
		_throw_star()


## ดาวและคำอุทานเล็กๆ กระเด็นออกจากก้อน
func _throw_star() -> void:
	var star := Label3D.new()
	star.text = ["★", "✦", "!", "★"][randi() % 4]
	star.font = preload("res://assets/fonts/title.tres")
	star.font_size = 72
	star.pixel_size = 0.011
	star.outline_size = 16
	star.modulate = FightCloud.STARS[randi() % 3]
	star.outline_modulate = Color("4a4048")
	star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var turn := randf() * TAU
	var way := Vector3(cos(turn), 0, sin(turn))
	star.position = way * RADIUS * 0.8 + Vector3.UP * 1.4
	add_child(star)
	var tween := star.create_tween().set_parallel()
	tween.tween_property(star, "position", way * RADIUS * 1.6 + Vector3.UP * randf_range(2.2, 3.4), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "modulate:a", 0.0, 0.25).set_delay(0.4)
	tween.tween_property(star, "outline_modulate:a", 0.0, 0.25).set_delay(0.4)
	tween.chain().tween_callback(star.queue_free)
