class_name Fighter3D
extends Node3D
## คนหรือผู้บุกรุกหนึ่งตัวในฉากสู้ ยืนประจำที่ (home) พุ่งไปตีแล้วกลับ โดนตีแล้วสะดุ้ง ล้มแล้วอยู่ตรงนั้น

const WALK := 2.6
## พุ่งออกไปและกลับมาใช้เวลาเท่านี้
const DASH_SECONDS := 0.46
const POSE_SECONDS := 0.62
const SPRING := 170.0
const DAMPING := 11.0

var villager: Villager
var foe: FoeView3D
## ที่ยืน เดินไปเองเมื่อเปลี่ยน
var home := Vector3.ZERO
## พลังชีวิตที่เห็นในฉาก 0 ถึง 1 ตามการโจมตีที่เล่นไปแล้ว
var shown := 1.0
var is_down := false
## เจ็บจนต้องถอย
var is_out := false
## หันไปทางไหนตอนยืนรอ 1 คือขวา -1 คือซ้าย
var side := 1.0
var _heading := 0.0
var _dash := Vector3.ZERO
var _dash_left := 0.0
var _model: Node3D
var _player: AnimationPlayer
var _skin: ShaderMaterial
var _pose: StringName
var _pose_left := 0.0
var _attack_pose: StringName = &"chop"
var _bar: HealthBar
var _stretch := 0.0
var _stretch_speed := 0.0
var _tip := 0.0


static func of_person(who: Villager, facing := 1.0) -> Fighter3D:
	var made := Fighter3D.new()
	made.villager = who
	made.side = facing
	made._heading = PI * 0.5 * facing
	made._model = Portraits.stand(who)
	made._model.scale = Vector3.ONE * VillagerView3D.LITTLE_SIZE * (1.08 if Heroes.is_hero(who) else 1.0)
	made.add_child(made._model)
	var skill := maxi(who.best_skill(), 0)
	var weapon: StringName = VillagerView3D.HERO_TOOLS[who.hero] if Heroes.is_hero(who) else VillagerView3D.SKILL_TOOLS.get(skill, &"club")
	made._attack_pose = VillagerView3D.HERO_POSES[who.hero] if Heroes.is_hero(who) else &"shoot" if skill == Skills.Kind.BOW else &"chop"
	var tool := made._model.find_child(weapon) as Node3D
	if tool:
		tool.visible = true
	made._player = made._model.find_child("AnimationPlayer")
	made._player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in made._player.get_animation_list():
		made._player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	made._bar = HealthBar.new(1.45)
	made.add_child(made._bar)
	return made


static func of_foe(kind: Foe.Kind, id: int) -> Fighter3D:
	var made := Fighter3D.new()
	made.side = -1.0
	made._heading = -PI * 0.5
	var enemy := Foe.new()
	enemy.id = id
	enemy.kind = kind
	enemy.health = Foe.HEALTH[kind]
	made.foe = FoeView3D.new(enemy)
	made.foe.set_bar_height([1.35, 1.45, 1.45, 1.15, 2.35][kind])
	made.add_child(made.foe)
	return made


## ออกแรงใส่เป้าหมาย คนยิงไกลไม่ต้องพุ่งเข้าไป
func attack(target: Vector3, is_far: bool) -> void:
	var way := target - position
	_heading = atan2(way.x, way.z)
	if villager == null:
		foe.strike(way)
	else:
		_play(_attack_pose)
		_pose_left = POSE_SECONDS
	if not is_far:
		_dash = way.normalized() * maxf(way.length() - 1.0, 0.25)
		_dash_left = DASH_SECONDS


func be_hit(to: float) -> void:
	shown = to
	if villager == null:
		foe.foe.health = maxf(to, 0.01) * Foe.HEALTH[foe.foe.kind]
		foe.be_hit()
	else:
		_stretch_speed = -4.5
		_bar.show_part(to, HealthBar.HELP if to <= 0.4 or side < 0.0 else HealthBar.PEOPLE)


func fall() -> void:
	is_down = true
	if villager == null:
		foe.fall()
	else:
		_bar.hide()


func step(delta: float) -> void:
	var before := position
	var way := home - position
	var is_moving := way.length() > 0.03 and not is_down
	if is_moving:
		position += way.normalized() * minf(WALK * delta, way.length())
		if _dash_left <= 0.0:
			_heading = lerp_angle(_heading, atan2(way.x, way.z), 1.0 - exp(-8.0 * delta))
	elif is_down:
		pass
	elif _dash_left <= 0.0 and _pose_left <= 0.0:
		_heading = lerp_angle(_heading, PI * 0.5 * side, 1.0 - exp(-5.0 * delta))
	_dash_left = maxf(_dash_left - delta, 0.0)
	var out := sin((1.0 - _dash_left / DASH_SECONDS) * PI) if _dash_left > 0.0 else 0.0
	if villager == null:
		# ล้มจนจมหายไปแล้ว
		if not is_instance_valid(foe):
			return
		foe.foe.previous_position = Vector2.ZERO
		var pace := (position - before) / maxf(delta, 0.001) * Simulation.STEP / Grid3D.CELL
		foe.foe.position = Vector2(pace.x, pace.z)
		foe.show_at(0.0, delta)
		if not is_down:
			foe.position = _dash * out
			foe.rotation.y = _heading if not is_moving else foe.rotation.y
		else:
			foe.position = Vector3.ZERO
		return
	_pose_left = maxf(_pose_left - delta, 0.0)
	if _pose_left <= 0.0:
		_play(&"walk" if is_moving else &"sit" if is_out and not is_down else &"idle")
	_player.advance(delta * (2.0 if is_moving else 1.45 if _pose_left > 0.0 else 1.0))
	_stretch_speed += (-SPRING * _stretch - DAMPING * _stretch_speed) * minf(delta, 0.05)
	_stretch += _stretch_speed * minf(delta, 0.05)
	_tip = move_toward(_tip, 1.0 if is_down else 0.0, delta * 2.4)
	var size := VillagerView3D.LITTLE_SIZE * (1.08 if Heroes.is_hero(villager) else 1.0)
	_model.position = _dash * out + Vector3(0, ease(_tip, 2.2) * 0.14 + sin(out * PI) * 0.12, 0)
	_model.rotation = Vector3(-ease(_tip, 2.2) * PI * 0.5, _heading, 0)
	_model.scale = Vector3(1.0 - _stretch * 0.4, 1.0 + _stretch, 1.0 - _stretch * 0.4) * size


## กลางตัวในฉาก ใช้วางลูกธนูและตัวเลข
func middle() -> Vector3:
	return position + Vector3(0, 0.75 if villager or foe.foe.kind != Foe.Kind.OGRE else 1.5, 0)


func _play(pose: StringName) -> void:
	if pose == _pose:
		return
	_pose = pose
	_player.play(pose, 0.12)
	if pose == _attack_pose:
		_player.seek(0.0, true)
