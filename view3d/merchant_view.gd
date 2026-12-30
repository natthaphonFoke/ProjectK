class_name MerchantView
extends Node3D
## พ่อค้าหรือคนของเราเดินจูงลาลากเกวียน เกวียนตามหลังแบบลากจริง จึงเลี้ยวกว้างกว่าคน

const COLORS: Array[Color] = [Color("3f7fa8"), Color("a8588c"), Color("7a7f8c"), Color("c8923e")]
const FELTS: Array[Color] = [Color("e8c860"), Color("4f8f86"), Color("b5523f"), Color("5f8f4a")]
const FUR := Color("9c9288")
## ลาก้าวขาไปข้างหน้าได้ไกลเท่าใด หน่วยของโมเดล
const DONKEY_REACH := 0.12
const MAN_SIZE := 0.86
## ระยะจากคนถึงลา และจากลาถึงเกวียน
const LEAD := 1.35
const SHAFT := 1.75
const TURN_SPEED := 8.0
const HOP := Vector2(2.6, 0.05)

var _man := Node3D.new()
var _donkey := Node3D.new()
var _wagon := Node3D.new()
var _player: AnimationPlayer
var _pose: StringName
var _place := -1
var _shown: Traveler
var _material := ShaderMaterial.new()
var _steps := 0.0
var _gait: MultiMesh
var _trod := 0.0
var _was := Vector3.ZERO


func _init() -> void:
	for part: Node3D in [_man, _donkey, _wagon]:
		part.top_level = true
		add_child(part)
	_gait = Look.scatter(_donkey, &"p_donkey", [Transform3D(Basis.from_scale(Vector3.ONE * 0.92), Vector3.ZERO)] as Array[Transform3D], [FUR] as Array[Color], Look.beast(&"p_donkey")).multimesh
	Look.scatter_mesh(_wagon, BuildingModels.thing(&"wagon"), [Transform3D(Basis.from_scale(Vector3.ONE * 0.92), Vector3.ZERO)] as Array[Transform3D],
		[Color.WHITE] as Array[Color], BuildingModels.thing_material())
	var model: Node3D = VillagerView3D.LITTLE.instantiate()
	model.scale = Vector3.ONE * MAN_SIZE
	_man.add_child(model)
	_material.shader = preload("res://view3d/painted/person.gdshader")
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _material
		part.visible = part.name in [&"body", &"hair_short", &"beard", &"robe", &"hat_hunter"]
	_player = model.find_child("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in _player.get_animation_list():
		_player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	hide()


## delta คือเวลาในเกม merchant เป็น null เมื่อไม่มีใครเดินอยู่ place คือเมืองที่มาหรือจะไป
func show_at(merchant: Traveler, place: Region.Place, is_chatting: bool, fraction: float, delta: float) -> void:
	visible = merchant != null
	for part: Node3D in [_man, _donkey, _wagon]:
		part.visible = visible
	if not visible:
		_place = -1
		return
	var at := Grid3D.to_world(merchant.previous_position.lerp(merchant.position, fraction))
	if _place != place or _shown != merchant:
		_dress(merchant, place, at)
	var step := merchant.position - merchant.previous_position
	var pose: StringName = &"walk" if merchant.is_walking() else &"idle"
	# ชวนคุยระหว่างรอลูกค้า
	if is_chatting:
		pose = &"sing"
	if pose != _pose:
		_pose = pose
		_player.play(pose, 0.2)
	_player.advance(delta)
	_man.position = at
	if step.length_squared() > 0.0001:
		_man.rotation.y = lerp_angle(_man.rotation.y, atan2(step.x, step.y), 1.0 - exp(-TURN_SPEED * delta))
	_steps += step.length() * delta / Simulation.STEP * HOP.x * PI
	_pull(_donkey, at, LEAD)
	_pull(_wagon, _donkey.position, SHAFT)
	_donkey.position.y = Grid3D.floor_under(_donkey.position)
	# ลาก้าวตามระยะที่เดินจริง
	var went := Vector2(_donkey.position.x - _was.x, _donkey.position.z - _was.z).length()
	_was = _donkey.position
	_trod += minf(went, 0.5) / (4.0 * DONKEY_REACH * 0.92) * TAU
	_gait.set_instance_custom_data(0, Look.gait(_trod, DONKEY_REACH if went > 0.0005 else 0.0))
	_wagon.position.y = Grid3D.floor_under(_wagon.position) + 0.012 * sin(_steps * 1.7)


## ลากให้อยู่ห่างจากตัวข้างหน้าเท่าเดิมเสมอ
static func _pull(part: Node3D, front: Vector3, distance: float) -> void:
	var gap := Vector3(front.x - part.position.x, 0, front.z - part.position.z)
	if gap.length() > distance:
		part.position = Vector3(front.x, 0, front.z) - gap.normalized() * distance
		part.rotation.y = atan2(gap.x, gap.z)


func _dress(merchant: Traveler, place: Region.Place, at: Vector3) -> void:
	_place = place
	_shown = merchant
	_material.set_shader_parameter(&"colors", PackedColorArray([VillagerView3D.SKINS[_place], COLORS[_place], Color("5d4c40"),
		VillagerView3D.HAIRS[(_place + 1) % VillagerView3D.HAIRS.size()], FELTS[_place]]))
	_material.set_shader_parameter(&"felt", FELTS[_place])
	# ตั้งแถวให้อยู่ข้างหลังคนตั้งแต่แรก
	var ahead := Vector3.FORWARD
	if merchant.is_walking():
		ahead = (Grid3D.to_world(Vector2(merchant.path[-1])) - at).normalized()
	_man.rotation.y = atan2(ahead.x, ahead.z)
	_donkey.position = at - ahead * LEAD
	_wagon.position = at - ahead * (LEAD + SHAFT)
	_donkey.rotation.y = _man.rotation.y
	_wagon.rotation.y = _man.rotation.y
