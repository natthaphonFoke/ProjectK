class_name VillagerView3D
extends Node3D
## ชาวบ้านหนึ่งคน สีเสื้อและเครื่องมือมาจากทักษะที่เก่งที่สุด
## ตอนนี้ทุกคนใช้โมเดลชาวไร่ จนกว่าจะมีภาพของอาชีพอื่น

const MODEL := preload("res://assets/models/farmer.glb")
const SIZE := 1.15
const TURN_SPEED := 10.0
## ก้าวหนึ่งรอบของท่าเดินไปได้กี่หน่วย และเร่งท่าได้มากสุดเท่าใด
const STRIDE := 1.35
const MAX_WALK_RATE := 2.4
const TOOLS: Array[StringName] = [&"rake", &"axe", &"pick", &"bow", &"bread", &"bowl", &"ladle", &"lute"]
const SKILL_TOOLS: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"axe", Skills.Kind.PICK: &"pick", Skills.Kind.SICKLE: &"rake", Skills.Kind.BOW: &"bow",
}
const WORK_POSES: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"chop", Skills.Kind.PICK: &"chop", Skills.Kind.SICKLE: &"work", Skills.Kind.BOW: &"shoot",
}
## สีเสื้อกั๊กของแต่ละทักษะ ชาวไร่ใช้สีเดิมในโมเดล
const VESTS: Dictionary[int, Texture2D] = {
	Skills.Kind.AXE: preload("res://assets/models/farmer_red.jpg"),
	Skills.Kind.PICK: preload("res://assets/models/farmer_blue.jpg"),
	Skills.Kind.BOW: preload("res://assets/models/farmer_green.jpg"),
}
const MOOD_POSES: Dictionary[int, StringName] = {
	Neighbors.Mood.SITTING: &"sit", Neighbors.Mood.TALKING: &"sit",
	Neighbors.Mood.SINGING: &"sing", Neighbors.Mood.PLAYING: &"play",
}
## ความเร็วที่ขยับจากกลางช่องไปนั่งที่ม้านั่ง
const SEAT_SPEED := 5.0
const LOAD_COLORS: Dictionary[int, Color] = {
	Goods.Kind.WOOD: Color("8a5a2e"),
	Goods.Kind.STONE: Color("b9b6b0"),
	Goods.Kind.CROPS: Color("e6c84f"),
	Goods.Kind.MEAT: Color("b0403a"),
}

static var _vest_materials: Dictionary[int, BaseMaterial3D] = {}

var villager: Villager
var _sim: Simulation
## ระยะที่ขยับจากกลางช่องเข้าหากองไฟ หน่วยเป็นช่อง
var _seat := Vector2.ZERO
var _mood := Neighbors.Mood.SITTING
var _mood_tick := -1
var _player: AnimationPlayer
var _body: MeshInstance3D
var _tools: Dictionary[StringName, Node3D] = {}
var _load := MeshInstance3D.new()
var _look := -1
var _pose: StringName
var _tool: StringName


func _init(target: Villager, sim: Simulation) -> void:
	villager = target
	_sim = sim
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_body = model.find_child("body")
	for tool in TOOLS:
		_tools[tool] = model.find_child(tool)
		_tools[tool].visible = false
	_player = model.find_child("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in _player.get_animation_list():
		_player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	var back := BoneAttachment3D.new()
	var skeleton: Skeleton3D = model.find_child("Skeleton3D")
	skeleton.add_child(back)
	back.bone_name = "spine"
	var bundle := CylinderMesh.new()
	bundle.top_radius = 0.085
	bundle.bottom_radius = 0.085
	bundle.height = 0.42
	bundle.radial_segments = 8
	bundle.rings = 0
	bundle.material = StandardMaterial3D.new()
	_load.mesh = bundle
	_load.rotation_degrees = Vector3(0, 0, 90)
	_load.visible = false
	back.add_child(_load)
	rotation.y = villager.id * 2.4


## delta คือเวลาในเกม ท่าทางจึงหยุดและเร็วตามความเร็วเกม
## on_screen เป็น false จะข้ามการขยับกระดูก คนที่มองไม่เห็นจึงไม่กินเครื่อง
func show_at(fraction: float, delta: float, on_screen := true) -> void:
	var yard := _yard()
	var seat := Vector2.ZERO
	if yard:
		var distance := YardView3D.COOK_DISTANCE if villager.task == Villager.Task.COOK else YardView3D.SEAT_DISTANCE
		seat = Vector2(yard.cell) + YardView3D.seat_offset(yard, villager.work_cell, distance) - villager.position
	_seat = _seat.lerp(seat, 1.0 - exp(-SEAT_SPEED * delta))
	var place := villager.previous_position.lerp(villager.position, fraction) + _seat
	position = Grid3D.to_world(place)
	var skill := villager.best_skill()
	if skill == -1:
		skill = villager.id % Skills.Kind.size()
	if skill != _look:
		_look = skill
		_body.material_override = _vest(skill)
	var pose: StringName = &"idle"
	var tool: StringName = SKILL_TOOLS[skill]
	var rate := villager.pace()
	var step := villager.position - villager.previous_position
	if villager.is_walking():
		pose = &"walk"
		rate = minf(step.length() * Grid3D.CELL / Simulation.STEP / STRIDE, MAX_WALK_RATE)
	elif villager.task == Villager.Task.GATHER:
		var used: int = Skills.FOR_GOODS[villager.work_kind]
		pose = WORK_POSES[used]
		tool = SKILL_TOOLS[used]
	elif villager.task == Villager.Task.EAT:
		pose = &"eat"
		tool = &"bread"
	elif villager.task == Villager.Task.COOK:
		pose = &"cook"
		tool = &"ladle"
	elif villager.task == Villager.Task.SUPPER:
		pose = &"supper"
		tool = &"bowl"
	elif villager.task == Villager.Task.GATHERED:
		pose = MOOD_POSES[_current_mood()]
		tool = &"lute" if pose == &"play" else &""
	_hold(tool)
	if pose != _pose:
		_pose = pose
		_player.play(pose, 0.15)
		# เริ่มไม่พร้อมกัน คนที่อยู่ใกล้กันจะได้ไม่ขยับเป็นจังหวะเดียว
		_player.seek(fposmod(villager.id * 0.37, _player.current_animation_length), true)
	if delta > 0.0 and on_screen:
		_player.advance(delta * rate)
	if step.length_squared() > 0.0001:
		rotation.y = lerp_angle(rotation.y, atan2(step.x, step.y), 1.0 - exp(-TURN_SPEED * delta))
	elif yard:
		var look := Vector2(yard.cell) - place
		rotation.y = lerp_angle(rotation.y, atan2(look.x, look.y), 1.0 - exp(-TURN_SPEED * delta))
	_load.visible = villager.carried > 0 and villager.task != Villager.Task.COOK
	if _load.visible:
		(_load.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = LOAD_COLORS[villager.carried_kind]


func _hold(tool: StringName) -> void:
	if tool == _tool:
		return
	if _tool:
		_tools[_tool].visible = false
	_tool = tool
	if tool:
		_tools[tool].visible = true


## ลานที่กำลังนั่งหรือทำอาหารอยู่ คืน null ถ้าไม่ได้อยู่ที่ลาน
func _yard() -> Yard:
	if villager.is_walking() or villager.task not in [Villager.Task.COOK, Villager.Task.GATHERED, Villager.Task.SUPPER]:
		return null
	return _sim.town.yard_of(villager.home)


func _current_mood() -> Neighbors.Mood:
	if _sim.ticks / 5 != _mood_tick:
		_mood_tick = _sim.ticks / 5
		_mood = _sim.neighbors.mood_of(villager, _sim.ticks)
	return _mood


func _vest(skill: int) -> BaseMaterial3D:
	if not VESTS.has(skill):
		return null
	if not _vest_materials.has(skill):
		var material: BaseMaterial3D = _body.mesh.surface_get_material(0).duplicate()
		material.albedo_texture = VESTS[skill]
		_vest_materials[skill] = material
	return _vest_materials[skill]
