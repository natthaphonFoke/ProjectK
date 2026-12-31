class_name BattleVfx
extends Node3D
## เอฟเฟกต์แรงๆ ของหน้าต่างดูฉากสู้: คลื่นดาบ วงกระแทก พื้นแตก เศษหิน และเสาแสง ใช้ในหน้าต่างนั้นเท่านั้น ไม่ใช้ในโลกหลัก
## ทุกชิ้นเดินตามเวลาของฉาก หยุดเกมหรือชะงักตอนปะทะแล้วเอฟเฟกต์หยุดด้วย

const SLASH := preload("res://view3d/painted/slash.gdshader")
const CRACK := preload("res://view3d/painted/crack.gdshader")
const BEAM := preload("res://view3d/painted/beam.gdshader")
const SEGMENTS := 30
## กว้างของเสี้ยว
const ARC := PI * 1.18
const THICK := 0.46
const MOST_PIECES := 48

static var _crescent: ArrayMesh

## ชิ้นที่กำลังเล่น: node life age play(t 0 ถึง 1)
var _pieces: Array[Dictionary] = []
var _dust: Array[CPUParticles3D] = []


func step(delta: float, speed: float) -> void:
	for i in range(_pieces.size() - 1, -1, -1):
		var piece := _pieces[i]
		piece.age += delta
		if piece.age >= piece.life:
			(piece.node as Node).queue_free()
			_pieces.remove_at(i)
		elif piece.age >= 0.0:
			(piece.node as Node3D).show()
			(piece.play as Callable).call(piece.age / piece.life)
	for one in _dust:
		one.speed_scale = speed


## คลื่นดาบหันหาคนดู roll คือเอียงกี่เรเดียน flip กวาดกลับทาง
func slash(at: Vector3, color: Color, size: float, roll: float, flip := false, wait := 0.0) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = SLASH
	paint.render_priority = 8
	paint.set_shader_parameter(&"tint", color)
	var arc := _mesh(_shape(), paint)
	arc.position = at + Vector3(0, 0, 0.35)
	arc.rotation = Vector3(-0.22, 0.0, roll)
	var side := Vector3(-1.0 if flip else 1.0, 0.82, 1.0)
	_add(arc, 0.30, func(t: float) -> void:
		paint.set_shader_parameter(&"head", 0.72 + ease(t, 0.7) * 1.23)
		arc.scale = side * size * (0.82 + 0.26 * ease(t, 0.4)), wait)


## วงกระแทก แผ่บนพื้น หรือตั้งหันหาคนดูถ้า is_up
func ring(at: Vector3, color: Color, reach: float, is_up := false, life := 0.42, wait := 0.0) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	var paint := _light(color, SkillEffect.ring_texture())
	var made := _mesh(plane, paint)
	made.position = at if is_up else Vector3(at.x, 0.06, at.z)
	if is_up:
		made.rotation.x = PI * 0.5
		paint.no_depth_test = true
	_add(made, life, func(t: float) -> void:
		made.scale = Vector3.ONE * maxf(reach * ease(t, 0.32), 0.01)
		paint.albedo_color.a = color.a * (1.0 - t * t), wait)


func crack(at: Vector3, color: Color, reach: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * reach * 2.0
	var paint := ShaderMaterial.new()
	paint.shader = CRACK
	paint.render_priority = 1
	paint.set_shader_parameter(&"tint", color)
	paint.set_shader_parameter(&"seed", randf() * 10.0)
	var made := _mesh(plane, paint)
	made.position = Vector3(at.x, 0.05, at.z)
	_add(made, 2.6, func(t: float) -> void:
		paint.set_shader_parameter(&"grown", ease(clampf(t * 9.0, 0.0, 1.0), 0.4))
		paint.set_shader_parameter(&"heat", 1.0 - smoothstep(0.10, 0.55, t))
		paint.set_shader_parameter(&"fade", 1.0 - smoothstep(0.72, 1.0, t)))


## เสาแสงพุ่งขึ้นจากพื้น
func pillar(at: Vector3, color: Color, wide: float) -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(wide * 4.0, 7.0)
	var paint := ShaderMaterial.new()
	paint.shader = BEAM
	paint.render_priority = 5
	paint.set_shader_parameter(&"tint", color)
	var made := _mesh(sheet, paint)
	made.position = Vector3(at.x, 3.5, at.z - 0.25)
	_add(made, 0.55, func(t: float) -> void:
		made.scale.x = maxf(1.0 - ease(t, 2.6), 0.01)
		paint.set_shader_parameter(&"beat", t)
		paint.set_shader_parameter(&"strong", 1.0 - t * t))


## ประกายพุ่งออกรอบทิศ
func burst(at: Vector3, color: Color, amount: int, speed: float, size := 0.26) -> void:
	var sparks := Puffs.create(amount, 0.55, Color(color.lightened(0.35), 1.0), size, null)
	sparks.spread = 180.0
	sparks.initial_velocity_min = speed * 0.45
	sparks.initial_velocity_max = speed
	sparks.gravity = Vector3(0, -6.0, 0)
	sparks.damping_min = 2.0
	sparks.damping_max = 4.0
	_blow(sparks, at)


## ฝุ่นม้วนออกตามพื้น
func dust(at: Vector3, amount: int, speed: float) -> void:
	var clouds := Puffs.create(amount, 0.95, Color(0.86, 0.78, 0.64, 0.62), 0.95, null)
	clouds.direction = Vector3.UP
	clouds.spread = 88.0
	clouds.flatness = 0.75
	clouds.initial_velocity_min = speed * 0.4
	clouds.initial_velocity_max = speed
	clouds.damping_min = 3.0
	clouds.damping_max = 5.0
	_blow(clouds, Vector3(at.x, 0.2, at.z))


## ก้อนดินกระเด็นขึ้นแล้วตกลงมา
func rubble(at: Vector3, amount: int, color: Color) -> void:
	var made := CPUParticles3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.09, 0.11)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	box.material = paint
	made.mesh = box
	made.amount = amount
	made.lifetime = 1.0
	made.direction = Vector3.UP
	made.spread = 48.0
	made.initial_velocity_min = 2.6
	made.initial_velocity_max = 6.0
	made.gravity = Vector3(0, -12.0, 0)
	made.angular_velocity_min = -500.0
	made.angular_velocity_max = 500.0
	made.particle_flag_rotate_y = true
	made.scale_amount_min = 0.5
	made.scale_amount_max = 1.5
	_blow(made, Vector3(at.x, 0.1, at.z))


func clear() -> void:
	for child in get_children():
		child.queue_free()
	_pieces.clear()
	_dust.clear()


func _blow(made: CPUParticles3D, at: Vector3) -> void:
	made.one_shot = true
	made.explosiveness = 1.0
	made.emitting = false
	made.position = at
	add_child(made)
	made.emitting = true
	made.finished.connect(func() -> void:
		_dust.erase(made)
		made.queue_free())
	_dust.append(made)


func _add(node: Node3D, life: float, play: Callable, wait := 0.0) -> void:
	if _pieces.size() >= MOST_PIECES:
		(_pieces.pop_front().node as Node).queue_free()
	add_child(node)
	node.visible = wait <= 0.0
	play.call(0.0)
	_pieces.append({"node": node, "life": life, "age": -wait, "play": play})


static func _mesh(shape: Mesh, paint: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return made


static func _light(color: Color, picture: Texture2D) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.disable_fog = true
	paint.albedo_texture = picture
	paint.albedo_color = color
	paint.render_priority = 6
	return paint


## เสี้ยวพระจันทร์ UV.x ตามแนวโค้ง UV.y จากขอบในถึงขอบนอก
static func _shape() -> ArrayMesh:
	if _crescent:
		return _crescent
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for i in SEGMENTS + 1:
		var t := i / float(SEGMENTS)
		var angle := PI * 0.5 + ARC * (0.5 - t)
		var way := Vector3(cos(angle), sin(angle), 0.0)
		points.append(way * (1.0 - THICK * sin(PI * t)))
		points.append(way)
		uvs.append(Vector2(t, 0.0))
		uvs.append(Vector2(t, 1.0))
		if i < SEGMENTS:
			var n := i * 2
			order.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_INDEX] = order
	_crescent = ArrayMesh.new()
	_crescent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _crescent
