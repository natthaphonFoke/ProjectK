class_name SkillEffect
extends Node3D
## ภาพของความสามารถฮีโร่: วงแสงที่กระจายออก ละอองสี และชื่อท่า หายไปเอง

const COLORS: Array[Color] = [Color("ffb15a"), Color("ffe08a"), Color("bfe4ff"), Color("b7e88a"), Color("ff8a4c"), Color("9df0b4"), Color("f2ec7a"), Color("d9a06a")]
const RADIUS: Array[float] = [Heroes.SWEEP, Heroes.TAUNT, 1.3, 1.1, Heroes.BLAST, Heroes.HEAL_RANGE, Heroes.REAP, Heroes.QUAKE]
const SECONDS := 0.75
## สูงพ้นยอดหญ้า
const LIFT := 0.45
const GOLD := Color("ffd75e")

static var _band: GradientTexture2D


static func at_target(place: Vector3, kind: int) -> SkillEffect:
	var effect := SkillEffect.new()
	effect.position = place
	effect._spread(RADIUS[kind] * Grid3D.CELL, COLORS[kind])
	effect._burst(COLORS[kind], 26 if kind == Heroes.Kind.MAGE else 14, kind == Heroes.Kind.HEALER)
	return effect


## ท่าเด็ดในลานดวล วงเล็กพอไม่บังคนมุง
static func glint(place: Vector3, kind: int) -> SkillEffect:
	var effect := SkillEffect.new()
	effect.position = place
	effect._spread(1.6, COLORS[kind])
	effect._burst(COLORS[kind], 12, false)
	return effect


## ตอนกลายเป็นฮีโร่หรือขึ้นระดับ
static func glory(place: Vector3) -> SkillEffect:
	var effect := SkillEffect.new()
	effect.position = place
	effect._spread(5.0, GOLD)
	effect._burst(GOLD, 34, true)
	return effect


func _ready() -> void:
	get_tree().create_timer(2.0).timeout.connect(queue_free)


func _spread(reach: float, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material.albedo_texture = _ring_texture()
	# วงใหญ่จางกว่า จะได้ไม่กลบทั้งจอ
	color.a = clampf(5.0 / reach, 0.28, 0.85)
	material.albedo_color = color
	plane.material = material
	ring.mesh = plane
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = LIFT
	ring.scale = Vector3.ONE * 0.15
	add_child(ring)
	ring.ready.connect(func() -> void:
		var tween := ring.create_tween().set_parallel()
		tween.tween_property(ring, "scale", Vector3.ONE, SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tween.tween_property(material, "albedo_color", Color(color, 0.0), SECONDS * 0.6).set_delay(SECONDS * 0.4)
		tween.chain().tween_callback(ring.hide))


func _burst(color: Color, amount: int, is_rising: bool) -> void:
	var sparks := Puffs.create(amount, 1.1 if is_rising else 0.6, Color(color.lightened(0.25), 0.95), 0.26, null)
	sparks.one_shot = true
	sparks.explosiveness = 0.55 if is_rising else 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 30.0 if is_rising else 85.0
	sparks.initial_velocity_min = 1.2 if is_rising else 2.4
	sparks.initial_velocity_max = 2.6 if is_rising else 5.0
	sparks.gravity = Vector3(0, 0.6 if is_rising else -7.0, 0)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.9 if is_rising else 0.2
	sparks.position.y = 0.7
	add_child(sparks)
	sparks.ready.connect(sparks.set_emitting.bind(true))


## แถบวงแหวนขอบนุ่ม
static func _ring_texture() -> GradientTexture2D:
	if _band:
		return _band
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.86, 0.94, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_band = GradientTexture2D.new()
	_band.width = 128
	_band.height = 128
	_band.fill = GradientTexture2D.FILL_RADIAL
	_band.fill_from = Vector2(0.5, 0.5)
	_band.fill_to = Vector2(1.0, 0.5)
	_band.gradient = gradient
	return _band
