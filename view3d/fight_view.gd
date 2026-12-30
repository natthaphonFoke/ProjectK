class_name FightView
extends SubViewportContainer
## ฉากสู้ของกลุ่มที่ออกไป ดูจากด้านข้าง เราอยู่ซ้าย ศัตรูอยู่ขวา แนวหน้ายืนชิดกัน แนวหลังอยู่ห่างออกไป
## เล่นตามสิ่งที่เกิดจริงใน Skirmish ยกละ 1.5 วินาที แต่กระจายจังหวะให้ดูต่อเนื่อง

const SPREAD := 0.85
const LOOK_AT := Vector3(0.1, 0.72, -0.1)
const FRONT := 1.15
const BACK := 3.5
const FOE_GAP := Vector2(1.05, 1.15)
## สีพื้นและต้นไม้ของแต่ละถิ่น: หญ้า หญ้าเข้ม ดิน ฟ้า ต้นไม้ และสีใบ
const PLACES: Dictionary[int, Array] = {
	-1: [Color("8db15c"), Color("5f8c58"), Color("b89a72"), Color("cfe6ee"), &"p_round", Color("86b060")],
	Region.Place.WOLF_GORGE: [Color("87a67a"), Color("587c70"), Color("a89a88"), Color("c9dde6"), &"p_spire", Color("5f8f70")],
	Region.Place.RED_CAMP: [Color("b09e60"), Color("8c7a50"), Color("a9866a"), Color("f0dcc4"), &"p_column", Color("a8a052")],
	Region.Place.GOBLIN_DEN: [Color("86ab5a"), Color("567d52"), Color("a58c66"), Color("cfe3cf"), &"p_oval", Color("5f9050")],
	Region.Place.OGRE_CAVE: [Color("a9b089"), Color("7f8a78"), Color("aea69c"), Color("cfd6e2"), &"p_spire", Color("6f8f84")]}

## เวลาในเกมเดินเร็วเท่าไร
var pace := 1.0
var _sim: Simulation
var _trip: Trip
var _screen := SubViewport.new()
var _camera := Camera3D.new()
## ต้นไม้และหินรอบลาน
var _scenery: Node3D
var _ours: Dictionary[int, Fighter3D] = {}
var _foes: Dictionary[int, Fighter3D] = {}
var _fallen: Array[Fighter3D] = []
## เรื่องที่รอเล่น แต่ละเรื่องมี when และ play
var _queue: Array[Dictionary] = []
var _in_round := 0
var _now := 0.0
var _shake := 0.0
## ฝ่ายที่กำลังวิ่งหนี 1 คือศัตรู -1 คือเรา 0 คือยังสู้กันอยู่
var _losers := 0
## กล้องใกล้แค่ไหน
var _near := 1.0


func setup(sim: Simulation) -> void:
	_sim = sim
	stretch = true
	_screen.own_world_3d = true
	_screen.msaa_3d = Viewport.MSAA_4X
	_screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_screen.handle_input_locally = false
	add_child(_screen)
	var fights := sim.expeditions.skirmish
	fights.struck.connect(_on_struck)
	fights.bitten.connect(_on_bitten)
	fights.felled.connect(_on_felled)
	fights.joined.connect(_on_joined)
	fights.used_skill.connect(_on_skill)
	sim.potions.drunk.connect(_on_drunk)


## เริ่มดูการสู้นี้ เปิดกลางคันก็ได้
func watch(trip: Trip) -> void:
	stop()
	_trip = trip
	_build_stage(trip)
	for who in trip.members:
		var fighter := Fighter3D.of_person(who)
		_screen.add_child(fighter)
		fighter.shown = who.health
		_ours[who.id] = fighter
	for i in trip.foe_ids.size():
		var fighter := Fighter3D.of_foe(trip.foe_kind, trip.foe_ids[i])
		_screen.add_child(fighter)
		fighter.shown = trip.foes[i] / Foe.HEALTH[trip.foe_kind]
		fighter.foe.foe.health = trip.foes[i]
		_foes[trip.foe_ids[i]] = fighter
	_line_up()
	_near = _room_needed()
	for fighter: Fighter3D in _ours.values() + _foes.values():
		# เดินเข้ามาในลาน
		fighter.position = fighter.home + Vector3(-3.0 if fighter.villager else 3.0, 0, 0)


## สู้จบแล้ว ฝ่ายที่แพ้วิ่งหนีออกจากลาน เรื่องที่ค้างอยู่ในคิวเล่นต่อจนหมด
func finish(won: bool) -> void:
	_losers = 1 if won else -1


func stop() -> void:
	_trip = null
	_losers = 0
	_ours.clear()
	_foes.clear()
	_fallen.clear()
	_queue.clear()
	for child in _screen.get_children():
		if child != _camera:
			child.queue_free()


func trip() -> Trip:
	return _trip


func _process(delta: float) -> void:
	if _trip == null or not is_visible_in_tree():
		return
	delta *= pace
	_now += delta
	while not _queue.is_empty() and _queue[0].when <= _now:
		_queue.pop_front().play.call()
	_line_up()
	for fighter: Fighter3D in _ours.values() + _foes.values() + _fallen:
		fighter.step(delta)
	_shake = move_toward(_shake, 0.0, delta * 0.8)
	if _camera.is_inside_tree():
		var eye := Vector3(sin(_now * 0.21) * 0.6, 3.9, 9.4)
		_near = lerpf(_near, _room_needed(), 1.0 - exp(-1.6 * delta))
		_camera.look_at_from_position(LOOK_AT + (eye - LOOK_AT) * _near + Vector3(sin(_now * 61.0), cos(_now * 53.0), 0) * _shake * 0.25, LOOK_AT)


## กล้องเข้าใกล้เมื่อคนน้อย ถอยออกเมื่อคนมาก 1 คือไกลสุด
func _room_needed() -> float:
	if _losers:
		return _near
	var widest := 3.2
	for fighter: Fighter3D in _ours.values() + _foes.values():
		if not fighter.is_down:
			widest = maxf(widest, absf(fighter.home.x) + absf(fighter.home.z) * 0.35 + (0.7 if _trip.foe_kind == Foe.Kind.OGRE else 0.0))
	return clampf(widest / 4.7, 0.80, 1.0)


## แนวหน้าเรียงชิดกัน แนวหลังเยื้องไปด้านหลัง ศัตรูเข้าแถวตามจำนวนที่เหลือ
func _line_up() -> void:
	var front: Array[Fighter3D] = []
	var back: Array[Fighter3D] = []
	var out: Array[Fighter3D] = []
	for fighter: Fighter3D in _ours.values():
		if fighter.is_down:
			continue
		fighter.is_out = fighter.shown <= Battle.BRAVE_GIVE_UP + 0.01
		(out if fighter.is_out else back if Skirmish.is_back(fighter.villager) else front).append(fighter)
	_stand(front, -FRONT, 1.05)
	_stand(back, -BACK, 1.15)
	_stand(out, -BACK - 1.7, 0.9)
	var big := _trip.foe_kind == Foe.Kind.OGRE
	var deep := 3 if big else 5
	var i := 0
	var foes := _foes.values().filter(func(fighter: Fighter3D) -> bool: return not fighter.is_down)
	for fighter: Fighter3D in foes:
		var column := i / deep
		var many := mini(foes.size() - column * deep, deep)
		var gap := FOE_GAP * (1.8 if big else 1.0)
		fighter.home = Vector3(FRONT + (0.5 if big else 0.0) + column * gap.x + (i % 2) * 0.22, 0, ((i % deep) - (many - 1) / 2.0) * gap.y)
		i += 1


	for fighter: Fighter3D in foes if _losers > 0 else _ours.values() if _losers < 0 else []:
		if not fighter.is_down:
			fighter.home.x += 12.0 * _losers


func _stand(line: Array[Fighter3D], x: float, gap: float) -> void:
	for i in line.size():
		var row := i / 5
		var many := mini(line.size() - row * 5, 5)
		line[i].home = Vector3(x - row * 1.0 - (i % 2) * 0.25, 0, ((i % 5) - (many - 1) / 2.0) * gap)


## ต่อคิว เรื่องของเราเล่นครึ่งแรกของยก ของศัตรูเล่นครึ่งหลัง
func _later(wait: float, play: Callable) -> void:
	var when := _now + wait
	var at := _queue.size()
	while at > 0 and _queue[at - 1].when > when:
		at -= 1
	_queue.insert(at, {"when": when, "play": play})


func _is_mine(trip: Trip) -> bool:
	return trip == _trip and is_visible_in_tree()


func _on_struck(trip: Trip, who: Villager, foe: int, power: float, by_skill: bool) -> void:
	if not _is_mine(trip) or not _ours.has(who.id) or not _foes.has(foe):
		return
	var left := maxf(trip.foes[trip.foe_ids.find(foe)] if foe in trip.foe_ids else 0.0, 0.0) / Foe.HEALTH[trip.foe_kind]
	_in_round += 1
	var wait := fmod(_in_round * 0.11, SPREAD) + 0.05
	_later(wait, func() -> void:
		if not _ours.has(who.id) or not _foes.has(foe):
			return
		var fighter := _ours[who.id]
		var target := _foes[foe]
		var is_far := Skirmish.is_back(who)
		fighter.attack(target.position, is_far)
		var land := func() -> void:
			if not is_instance_valid(target) or target.is_down:
				return
			if power <= 0.0:
				return
			target.be_hit(left)
			_spark(target.middle(), by_skill)
			_say(str(roundi(power * 100.0 / Skirmish.PACE)), target.middle(), SkillEffect.COLORS[who.hero] if by_skill and who.hero >= 0 else Color.WHITE, 0.95 if by_skill else 0.75)
		if is_far:
			var is_magic := by_skill or who.hero in [Heroes.Kind.MAGE, Heroes.Kind.HEALER]
			var shot := ShotView.new(fighter.position, target.position, SkillEffect.COLORS[who.hero] if is_magic and who.hero >= 0 else Color.TRANSPARENT)
			_screen.add_child(shot)
			shot.landed.connect(land)
		else:
			_later(0.18, land))


func _on_bitten(trip: Trip, foe: int, who: Villager, power: float) -> void:
	if not _is_mine(trip) or not _ours.has(who.id) or not _foes.has(foe):
		return
	var left := who.health
	_in_round += 1
	_later(SPREAD * 0.75 + fmod(_in_round * 0.09, 0.6), func() -> void:
		if not _ours.has(who.id) or not _foes.has(foe):
			return
		var target := _ours[who.id]
		_foes[foe].attack(target.position, false)
		_later(0.18, func() -> void:
			if not is_instance_valid(target) or target.is_down:
				return
			if power <= 0.0:
				_say("หลบ", target.middle(), Color("bfe6ff"), 0.6)
				return
			target.be_hit(left)
			_spark(target.middle(), false)
			_say(str(roundi(power * 100.0 / Skirmish.PACE)), target.middle(), Color("ff8a78"), 0.75)
			if left <= 0.0:
				target.fall()))


func _on_joined(trip: Trip, ids: Array[int]) -> void:
	if trip != _trip:
		return
	for id in ids:
		var fighter := Fighter3D.of_foe(trip.foe_kind, id)
		_screen.add_child(fighter)
		fighter.shown = 1.0
		_foes[id] = fighter
	_line_up()
	_near = _room_needed()
	for id in ids:
		_foes[id].position = _foes[id].home + Vector3(3.0, 0, 0)


func _on_felled(trip: Trip, foe: int) -> void:
	if not _is_mine(trip) or not _foes.has(foe):
		return
	_later(SPREAD + 0.25, func() -> void:
		if not _foes.has(foe):
			return
		var fighter := _foes[foe]
		_foes.erase(foe)
		_fallen.append(fighter)
		fighter.fall()
		_shake = 0.35)


func _on_skill(trip: Trip, who: Villager) -> void:
	if not _is_mine(trip) or not _ours.has(who.id):
		return
	_later(fmod((_in_round + 1) * 0.11, SPREAD), func() -> void:
		if not _ours.has(who.id):
			return
		var fighter := _ours[who.id]
		_say(Heroes.SKILL_NAMES[who.hero], fighter.position + Vector3(0, 1.35, 0), SkillEffect.COLORS[who.hero], 0.95)
		if who.hero not in [Heroes.Kind.MAGE, Heroes.Kind.RANGER]:
			_screen.add_child(SkillEffect.at_target(fighter.position, who.hero))
		if who.hero == Heroes.Kind.HEALER:
			for other: Fighter3D in _ours.values():
				if not other.is_down and other.shown < other.villager.health:
					other.be_hit(other.villager.health)
		_shake = 0.5)


func _on_drunk(who: Villager, kind: Potions.Kind) -> void:
	if _trip == null or not _ours.has(who.id):
		return
	_later(SPREAD, func() -> void:
		if not _ours.has(who.id):
			return
		var fighter := _ours[who.id]
		_say(Potions.NAMES[kind], fighter.position + Vector3(0, 1.35, 0), World3DView.POTION_COLORS[kind], 0.8)
		if not fighter.is_down and fighter.shown < who.health:
			fighter.be_hit(who.health))


## ตัวเลขและคำที่ลอยขึ้นแล้วหาย
func _say(text: String, at: Vector3, color: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/title.tres")
	label.font_size = 64
	label.pixel_size = 0.0052 * size * _near
	label.outline_size = 18
	label.outline_modulate = Color(0.16, 0.13, 0.14, 0.92)
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 12
	label.outline_render_priority = 11
	label.position = at + Vector3(randf_range(-0.45, 0.45), randf_range(0.2, 0.6), 0.2)
	_screen.add_child(label)
	var tween := label.create_tween().set_parallel()
	tween.tween_property(label, "position:y", label.position.y + 0.75, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.55)
	tween.tween_property(label, "outline_modulate:a", 0.0, 0.3).set_delay(0.55)
	tween.chain().tween_callback(label.queue_free)


func _spark(at: Vector3, is_big: bool) -> void:
	var sparks := Puffs.create(12 if is_big else 6, 0.42, Color(1.0, 0.92, 0.62, 0.95), 0.30 if is_big else 0.22, null)
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.spread = 180.0
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 3.4
	sparks.gravity = Vector3(0, -5.0, 0)
	sparks.position = at
	_screen.add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


func _build_stage(trip: Trip) -> void:
	var look: Array = PLACES.get(trip.place if trip.kind == Trip.Kind.FIGHT else -1, PLACES[-1])
	_scenery = Node3D.new()
	_screen.add_child(_scenery)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = look[3]
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Daylight.PAINTED_AMBIENT
	environment.ambient_light_energy = 0.86
	environment.fog_enabled = true
	environment.fog_light_color = look[3]
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_screen.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 34, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 0.82
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30.0
	_screen.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 70)
	ground.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view3d/painted/stage.gdshader")
	paint.set_shader_parameter(&"noise", GroundView.create_noise())
	paint.set_shader_parameter(&"grass", look[0])
	paint.set_shader_parameter(&"deep", look[1])
	paint.set_shader_parameter(&"earth", look[2])
	ground.material_override = paint
	_screen.add_child(ground)
	_plant(look, trip.place)
	if _camera.get_parent() == null:
		_camera.fov = 30.0
		_screen.add_child(_camera)
		_camera.look_at_from_position(Vector3(0, 3.9, 9.4), LOOK_AT)


## ต้นไม้ล้อมหลังลาน พุ่มดอกไม้และหินข้างหน้า
func _plant(look: Array, seed: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 77 + seed
	var trees: Array[Transform3D] = []
	var leaves: Array[Color] = []
	for i in 26:
		var turn := lerpf(PI * 1.02, PI * 1.98, i / 25.0) + dice.randf_range(-0.05, 0.05)
		var far := dice.randf_range(9.0, 17.0)
		var tall := dice.randf_range(0.8, 1.35)
		trees.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * tall), Vector3(cos(turn) * far * 1.25, 0, sin(turn) * far * 0.72 - 1.5)))
		leaves.append((look[5] as Color).lerp(Color("e6d67a"), 0.12 + dice.randf() * 0.30))
	Look.scatter(_scenery, look[4], trees, leaves, Look.leaf())
	var blooms: Array[Transform3D] = []
	var tints: Array[Color] = []
	for i in 22:
		var side := -1.0 if i % 2 else 1.0
		blooms.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.5, 0.9)),
			Vector3(side * dice.randf_range(5.6, 9.5), 0, dice.randf_range(-4.5, 3.6))))
		tints.append([Color("b49ae0"), Color("ef7a62"), Color("f6c95c")][(i / 2 + seed) % 3])
	Look.scatter(_scenery, &"p_poppies" if seed % 2 else &"p_lavender", blooms, tints, Look.flower())
	for i in 9:
		var rock := MeshInstance3D.new()
		rock.mesh = BuildingModels.thing(&"rock_big" if i % 3 == 0 else &"rock_small")
		rock.material_override = BuildingModels.thing_material()
		var side := -1.0 if i % 2 else 1.0
		rock.position = Vector3(side * dice.randf_range(5.0, 8.5), 0, dice.randf_range(-4.0, 2.6))
		rock.rotation.y = dice.randf() * TAU
		rock.scale = Vector3.ONE * dice.randf_range(0.7, 1.3)
		_scenery.add_child(rock)
