class_name FoeView3D
extends Node3D
## ผู้บุกรุกหนึ่งตัว หมาป่ากระโดดวิ่ง โจรใช้ตัวคนแบบเดียวกับชาวบ้านแต่คลุมฮู้ดและปิดหน้า

const TURN_SPEED := 10.0
const FURS: Array[Color] = [Color("aab0c0"), Color("8d94a6"), Color("bfb3a4"), Color("7d8496")]
const HOODS: Array[Color] = [Color("5b4a5e"), Color("4d5648"), Color("6a4a3e"), Color("4a4f66")]
const MASKS: Array[Color] = [Color("a8463c"), Color("c08a3a"), Color("3f6f74"), Color("7a4a7e")]
## ผิวและเสื้อผ้าของก็อบลินกับยักษ์
const GOBLINS: Array[Color] = [Color("86ad5c"), Color("9db860"), Color("6f9f68"), Color("a8a85a")]
const RAGS: Array[Color] = [Color("7a5a48"), Color("8a4a3e"), Color("5f5a6e"), Color("8a7448")]
const OGRES: Array[Color] = [Color("a9a19c"), Color("b59a84"), Color("93a0a4")]
const WOLF_SIZE := 0.90
const MAN_SIZE := 0.86
const GOBLIN_SIZE := 0.70
const OGRE_SIZE := Vector3(1.85, 1.62, 1.85)
## วิ่งหนึ่งช่องกระโดดกี่ครั้งและสูงเท่าใด
const LEAPS := 1.6
const LEAP_HEIGHT := 0.20
## ขาหมาป่าก้าวไปข้างหน้าได้ไกลเท่าใดตอนวิ่ง หน่วยของโมเดล
const WOLF_REACH := 0.17
const SPRING := 170.0
const DAMPING := 11.0
## เยื้องจากกลางช่องเท่านี้ หลายตัวในช่องเดียวจะได้ไม่ซ้อนกัน
const CROWD := 0.24
const FALL_SECONDS := 0.45
const FADE_SECONDS := 2.6

## แถบเลือดของแต่ละชนิดอยู่สูงเท่าไร ป้ายชื่ออยู่เหนือมัน
const HEIGHTS: Array[float] = [1.65, 1.95, 1.95, 1.7, 3.4]
var foe: Foe
var _body := Node3D.new()
var _player: AnimationPlayer
var _tool: Node3D
var _loot := MeshInstance3D.new()
var _bar: HealthBar
var _pose: StringName
var _fur: MultiMesh
var _run := 0.0
var _stretch := 0.0
var _stretch_speed := 0.0
## พุ่งไปข้างหน้าตอนโจมตี และกระเด็นถอยตอนโดน
var _lunge := 0.0
var _heading := 0.0
var _fallen := -1.0


func _init(target: Foe) -> void:
	foe = target
	add_child(_body)
	_bar = HealthBar.new(HEIGHTS[foe.kind])
	add_child(_bar)
	if foe.kind == Foe.Kind.WOLF:
		_fur = Look.scatter(_body, &"p_wolf", [Transform3D(Basis.from_scale(Vector3.ONE * WOLF_SIZE), Vector3.ZERO)] as Array[Transform3D],
			[FURS[foe.id % FURS.size()]] as Array[Color], Look.beast(&"p_wolf")).multimesh
	else:
		_dress()
	var ball := SphereMesh.new()
	ball.radius = 0.17
	ball.height = 0.32
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = StandardMaterial3D.new()
	_loot.mesh = ball
	_loot.position = Vector3(0, 0.68, 0.92) if foe.kind == Foe.Kind.WOLF else Vector3(0, 0.92, -0.32)
	_loot.visible = false
	_body.add_child(_loot)
	position = Grid3D.stand(foe.position)


## ความสูงของแถบพลังชีวิต ฉากสู้มองจากด้านข้างจึงวางต่ำกว่าในเมือง
func set_bar_height(height: float) -> void:
	_bar.position.y = height


## ไม่ถืออาวุธ ใช้ตอนถ่ายภาพหน้า
func put_away_tool() -> void:
	if _tool:
		_tool.hide()


func _dress() -> void:
	var model: Node3D = VillagerView3D.LITTLE.instantiate()
	_body.add_child(model)
	var material := ShaderMaterial.new()
	material.shader = preload("res://view3d/painted/person.gdshader")
	var i := foe.id
	var shown: Array[StringName] = [&"body", &"hood", &"mask"]
	var colors: Array[Color] = [VillagerView3D.SKINS[i % VillagerView3D.SKINS.size()], HOODS[(i + 1) % HOODS.size()], Color("4a3f3a"),
		VillagerView3D.HAIRS[i % VillagerView3D.HAIRS.size()], MASKS[i % MASKS.size()]]
	model.scale = Vector3.ONE * MAN_SIZE
	if foe.kind == Foe.Kind.GOBLIN:
		shown = [&"body", &"goblin"]
		colors = [GOBLINS[i % GOBLINS.size()], RAGS[i % RAGS.size()], Color("5d4c40"), Color("4a3f3a"), RAGS[(i + 1) % RAGS.size()]]
		model.scale = Vector3.ONE * GOBLIN_SIZE
	elif foe.kind == Foe.Kind.OGRE:
		shown = [&"body", &"ogre"]
		colors = [OGRES[i % OGRES.size()], RAGS[i % RAGS.size()], Color("4f4640"), Color("6b5243"), RAGS[(i + 1) % RAGS.size()]]
		model.scale = OGRE_SIZE
	material.set_shader_parameter(&"colors", PackedColorArray(colors))
	material.set_shader_parameter(&"felt", HOODS[i % HOODS.size()])
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = material
		part.visible = part.name in shown
	for tool in VillagerView3D.TOOLS:
		model.find_child(tool).visible = false
	_tool = model.find_child("club" if foe.kind != Foe.Kind.BANDIT or i % 3 else "sword")
	_tool.visible = foe.kind != Foe.Kind.THIEF
	_player = model.find_child("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in _player.get_animation_list():
		_player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR


func show_at(fraction: float, delta: float) -> void:
	if _fallen >= 0.0:
		_fall(delta)
		return
	var place := foe.previous_position.lerp(foe.position, fraction)
	position = Grid3D.stand(place + Vector2.from_angle(foe.id * 2.4) * CROWD)
	var step := foe.position - foe.previous_position
	var moved := step.length() / Simulation.STEP * delta
	var is_moving := moved > 0.0001
	if is_moving:
		_heading = lerp_angle(_heading, atan2(step.x, step.y), 1.0 - exp(-TURN_SPEED * delta))
	_stretch_speed += (-SPRING * _stretch - DAMPING * _stretch_speed) * minf(delta, 0.05)
	_stretch += _stretch_speed * minf(delta, 0.05)
	_lunge = move_toward(_lunge, 0.0, delta * 1.6)
	rotation.y = _heading
	_loot.visible = foe.loot > 0
	if _loot.visible:
		(_loot.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = VillagerView3D.SACK_COLORS[foe.loot_kind]
	var full := Foe.HEALTH[foe.kind]
	if foe.health < full:
		_bar.show_part(foe.health / full, HealthBar.FOES)
	if foe.kind == Foe.Kind.WOLF:
		_leap(moved, is_moving)
	else:
		_animate(delta, is_moving, step.length() / Simulation.STEP)
	_body.position.z = _lunge


func _leap(moved: float, is_moving: bool) -> void:
	var lift := 0.0
	var pitch := 0.0
	var squash := _stretch
	_fur.set_instance_custom_data(0, Look.gait(_run * 2.0, WOLF_REACH if is_moving else 0.0, true))
	if is_moving:
		_run += moved * LEAPS * PI
		lift = absf(sin(_run)) * LEAP_HEIGHT
		pitch = -cos(_run) * signf(sin(_run)) * 0.20
		squash += (absf(sin(_run)) - 0.5) * 0.10
	else:
		# หมอบขู่และหายใจ
		squash += 0.02 * sin(Look.now * 3.1 + foe.id)
		pitch = 0.10 if foe.mode == Foe.Mode.LOOTING else 0.04
	_body.position.y = lift
	_body.rotation = Vector3(pitch - _lunge * 0.5, 0, 0.03 * sin(Look.now * 2.0 + foe.id))
	_body.scale = Vector3(1.0 - squash * 0.4, 1.0 + squash, 1.0 - squash * 0.4)


func _animate(delta: float, is_moving: bool, speed: float) -> void:
	var pose: StringName = &"walk" if is_moving else &"chop" if foe.victim else &"work" if foe.mode == Foe.Mode.LOOTING else &"idle"
	if pose != _pose:
		_pose = pose
		_player.play(pose, 0.15)
	_player.advance(delta * (minf(speed * Grid3D.CELL / VillagerView3D.STRIDE, 2.4) if is_moving else 1.0))
	_body.scale = Vector3(1.0 - _stretch * 0.4, 1.0 + _stretch, 1.0 - _stretch * 0.4)
	if is_moving:
		var beat := _player.current_animation_position / _player.current_animation_length * TAU
		_body.position.y = absf(sin(beat)) * 0.06
		_body.rotation.z = sin(beat) * 0.09


## หันไปหาเป้าหมายและพุ่งเข้าใส่
func strike(target: Vector3) -> void:
	var way := target - position
	_heading = atan2(way.x, way.z)
	_lunge = 0.42


func be_hit() -> void:
	_stretch_speed = -4.5
	_lunge = -0.22


func fall() -> void:
	_fallen = 0.0
	_bar.hide()


## ล้มตะแคงแล้วค่อยๆ จมหายไป
func _fall(delta: float) -> void:
	_fallen += delta
	var tip := ease(minf(_fallen / FALL_SECONDS, 1.0), 2.2)
	_body.rotation = Vector3(0, 0, tip * PI * 0.5)
	_body.position = Vector3(0, tip * 0.12 - maxf(_fallen - 1.4, 0.0) * 0.5, 0)
	if _fallen > FADE_SECONDS:
		queue_free()


func tag_height() -> float:
	return HEIGHTS[foe.kind] + (0.16 if _bar.visible else -0.1)
