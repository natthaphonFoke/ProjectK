class_name FightView
extends SubViewportContainer
## ฉากสู้ดูจากด้านข้าง เราอยู่ซ้าย อีกฝ่ายอยู่ขวา แนวหน้ายืนชิดกัน แนวหลังอยู่ห่างออกไป (Fray บอกว่าใครสู้กับใคร)
## เล่นตามสิ่งที่เกิดจริงเท่านั้น คณะที่ออกไปสู้เป็นยก ยกละ 1.5 วินาที จึงกระจายจังหวะให้ดูต่อเนื่อง ส่วนดวลและศึกในเมืองเล่นทันที
## เอฟเฟกต์แรงๆ อยู่ในหน้าต่างนี้ที่เดียว (BattleVfx) เวลาในฉากชะงักสั้นๆ ตอนปะทะหนัก แต่เกมจริงเดินต่อ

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

## ฉากดวล ทรายของเวทีหรือดินลานบ้าน และทุ่งหิมะ
const SAND: Array = [Color("8db15c"), Color("5f8c58"), Color("cfb492"), Color("cfe6ee"), &"p_round", Color("86b060")]
const SNOW: Array = [Color("eef3f7"), Color("cfdbe6"), Color("d9d6d2"), Color("d8e3ec"), &"p_spire", Color("a9c4c4")]
const NIGHT_SKY := Color("2b3354")
## แรงของการปะทะ: เบา หนัก และท่าไม้ตาย
enum Weight { LIGHT, HEAVY, FINISH }
const FREEZE: Array[float] = [0.0, 0.055, 0.15]
const SHAKES: Array[float] = [0.0, 0.32, 1.0]
## ฉากเดินช้าลงเหลือเท่านี้ตอนชะงัก
const FROZEN := 0.04
const ZOOM_SECONDS := 0.75
const ZOOM := 0.62
## แสงวาบห่างกันอย่างน้อยเท่านี้ จะได้ไม่กะพริบถี่
const FLASH_GAP := 0.9
## ท่าที่โดนหลายตัวพร้อมกัน เต็มแรงแค่ตัวแรก ที่เหลือแรงหนัก ฉากจะได้ไม่ขาวโพลน
const FINISH_GAP := 0.6
const FLASH_SECONDS := 0.16
const LINES_SECONDS := 0.55
const PEOPLE_COLOR := Color("ffd27a")
const FOE_COLOR := Color("ff5a48")
## เวทีหันเท่านี้ ซุ้มประตูจะได้ไม่บังคู่ดวล
const ARENA_TURN := 1.25
## พื้นของฉากทับทรายในโมเดล
const ARENA_SUNK := 0.09
const MOST_CROWD := 9
## คนดูยืนบนม้านั่งหลังกำแพงเวที
const CROWD_STEP := 0.42

## เวลาในเกมเดินเร็วเท่าไร
var pace := 1.0
var _sim: Simulation
var _fray: Fray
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
var _vfx := BattleVfx.new()
## เส้นความเร็วและแสงวาบที่ทับทั้งฉาก
var _over := ColorRect.new()
var _over_paint := ShaderMaterial.new()
var _freeze := 0.0
var _zoom := 0.0
var _zoom_at := Vector3.ZERO
var _lines := 0.0
var _flash := 0.0
var _flash_rest := 0.0
var _finish_rest := 0.0
## ใครเพิ่งใช้ท่าในศึกในเมือง การตีครั้งถัดไปของเขาคือท่านั้น
var _skilled := 0
var _swings := 0
var _watchers: Array[Node3D] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	stretch = true
	_screen.own_world_3d = true
	_screen.msaa_3d = Viewport.MSAA_4X
	_screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_screen.handle_input_locally = false
	add_child(_screen)
	_over_paint.shader = preload("res://view/impact.gdshader")
	_over.material = _over_paint
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	_over.hide()
	var fights := sim.expeditions.skirmish
	fights.struck.connect(_on_struck)
	fights.bitten.connect(_on_bitten)
	fights.felled.connect(_on_felled)
	fights.joined.connect(_on_joined)
	fights.used_skill.connect(_on_skill)
	sim.potions.drunk.connect(_on_drunk)
	sim.duels.struck.connect(_on_duel)
	sim.duels.rallied.connect(func(who: Villager) -> void:
		if _is_town(Fray.Kind.DUEL):
			_rally(who))
	sim.battle.hurt.connect(_on_hurt)
	sim.battle.struck.connect(func(who: Villager, enemy: Foe, is_hit: bool) -> void:
		if not is_hit and _is_town(Fray.Kind.RAID):
			_clash(_ours.get(who.id), _foes.get(enemy.id), 0.0, enemy.health / Foe.HEALTH[enemy.kind], false))
	sim.battle.wounded.connect(_on_wounded)
	sim.battle.fell.connect(func(who: Villager) -> void:
		if _is_town(Fray.Kind.RAID) and _ours.has(who.id):
			_later(0.3, _ours[who.id].fall))
	sim.heroes.used_skill.connect(_on_town_skill)
	sim.raids.fell.connect(func(enemy: Foe) -> void:
		if _is_town(Fray.Kind.RAID):
			_drop(enemy.id, 0.32))
	sim.raids.escaped.connect(func(enemy: Foe) -> void:
		if _is_town(Fray.Kind.RAID) and _foes.has(enemy.id):
			var fighter := _foes[enemy.id]
			_foes.erase(enemy.id)
			_fallen.append(fighter)
			fighter.home.x += 14.0)


## เริ่มดูการสู้นี้ เปิดกลางคันก็ได้
func watch(fray: Fray) -> void:
	stop()
	_fray = fray
	_build_stage()
	_screen.add_child(_vfx)
	_meet()
	_line_up()
	_near = _room_needed()


## ใครที่เข้ามาร่วมสู้แล้วแต่ยังไม่อยู่ในฉาก เดินเข้ามาจากข้างฝั่งตัวเอง
func _meet() -> void:
	var fresh: Array[Fighter3D] = []
	for who in _fray.people():
		if not _ours.has(who.id):
			_ours[who.id] = Fighter3D.of_person(who)
			_ours[who.id].shown = _fray.health_of(who)
			fresh.append(_ours[who.id])
	var foes := _fray.foes()
	for id in foes:
		if not _foes.has(id):
			var fighter := Fighter3D.of_person(_fray.rival(), -1.0) if foes[id] < 0 else Fighter3D.of_foe(foes[id], id)
			fighter.shown = _fray.foe_health(id)
			if fighter.foe:
				fighter.foe.foe.health = fighter.shown * Foe.HEALTH[foes[id]]
			_foes[id] = fighter
			fresh.append(fighter)
	if fresh.is_empty():
		return
	for fighter in fresh:
		_screen.add_child(fighter)
	_line_up()
	for fighter in fresh:
		fighter.position = fighter.home - Vector3(3.0 * fighter.side, 0, 0)


## สู้จบแล้ว ฝ่ายที่แพ้วิ่งหนีออกจากลาน เรื่องที่ค้างอยู่ในคิวเล่นต่อจนหมด
func finish(won: bool) -> void:
	_losers = 1 if won else -1


func stop() -> void:
	_fray = null
	_losers = 0
	_freeze = 0.0
	_zoom = 0.0
	_lines = 0.0
	_flash = 0.0
	_shake = 0.0
	_skilled = 0
	_over.hide()
	_vfx.clear()
	_watchers.clear()
	_ours.clear()
	_foes.clear()
	_fallen.clear()
	_queue.clear()
	for child in _screen.get_children():
		if child == _vfx:
			_screen.remove_child(child)
		elif child != _camera:
			child.queue_free()


func fray() -> Fray:
	return _fray


func _process(delta: float) -> void:
	if _fray == null or not is_visible_in_tree():
		return
	# ชะงักตอนปะทะนับเวลาจริง ฉากจะตามทันเองเพราะคิวใช้เวลาของฉาก
	var is_frozen := _freeze > 0.0
	_freeze = maxf(_freeze - delta, 0.0)
	var speed := pace * (FROZEN if is_frozen else 1.0)
	_flash_rest = maxf(_flash_rest - delta, 0.0)
	_finish_rest = maxf(_finish_rest - delta, 0.0)
	_flash = move_toward(_flash, 0.0, delta / FLASH_SECONDS)
	delta *= speed
	_now += delta
	while not _queue.is_empty() and _queue[0].when <= _now:
		_queue.pop_front().play.call()
	if _losers == 0 and _fray.kind == Fray.Kind.RAID:
		_meet()
	_line_up()
	for fighter: Fighter3D in _ours.values() + _foes.values() + _fallen:
		fighter.step(delta)
	for watcher in _watchers:
		(watcher.find_child("AnimationPlayer") as AnimationPlayer).advance(delta)
	_vfx.step(delta, speed)
	_shake = move_toward(_shake, 0.0, delta * 2.4)
	_zoom = move_toward(_zoom, 0.0, delta / ZOOM_SECONDS)
	_lines = move_toward(_lines, 0.0, delta / LINES_SECONDS)
	_over.visible = _lines > 0.0 or _flash > 0.0
	_over.size = size
	_over_paint.set_shader_parameter(&"lines", smoothstep(0.0, 0.5, _lines))
	_over_paint.set_shader_parameter(&"flash", _flash)
	_over_paint.set_shader_parameter(&"beat", _now)
	if _camera.is_inside_tree():
		var eye := Vector3(sin(_now * 0.21) * 0.6, 3.9, 9.4)
		_near = lerpf(_near, _room_needed(), 1.0 - exp(-1.6 * delta))
		# ซูมเข้าเร็ว ถอยออกช้า
		var close := smoothstep(0.0, 0.7, _zoom) * (1.0 - smoothstep(0.88, 1.0, _zoom))
		var target := LOOK_AT.lerp(_zoom_at, close * 0.75)
		var rattle := Vector3(sin(_now * 71.0), cos(_now * 59.0), sin(_now * 47.0) * 0.4) * _shake * _shake * 0.16
		_camera.look_at_from_position(target + (eye - LOOK_AT) * _near * lerpf(1.0, ZOOM, close) + rattle, target + rattle * 0.5)


## กล้องเข้าใกล้เมื่อคนน้อย ถอยออกเมื่อคนมาก 1 คือไกลสุด
func _room_needed() -> float:
	if _losers:
		return _near
	if _fray.kind == Fray.Kind.DUEL:
		return 0.66
	var widest := 3.2
	for fighter: Fighter3D in _ours.values() + _foes.values():
		if not fighter.is_down:
			widest = maxf(widest, absf(fighter.home.x) + absf(fighter.home.z) * 0.35 + (0.7 if _fray.has_ogre() else 0.0))
	return clampf(widest / 4.7, 0.80, 1.0)


## แนวหน้าเรียงชิดกัน แนวหลังเยื้องไปด้านหลัง ศัตรูเข้าแถวตามจำนวนที่เหลือ
func _line_up() -> void:
	var front: Array[Fighter3D] = []
	var back: Array[Fighter3D] = []
	var out: Array[Fighter3D] = []
	for fighter: Fighter3D in _ours.values():
		if fighter.is_down:
			continue
		fighter.is_out = _fray.kind != Fray.Kind.DUEL and fighter.shown <= Battle.BRAVE_GIVE_UP + 0.01
		(out if fighter.is_out else back if _fray.kind != Fray.Kind.DUEL and Skirmish.is_back(fighter.villager) else front).append(fighter)
	_stand(front, -FRONT, 1.05)
	_stand(back, -BACK, 1.15)
	_stand(out, -BACK - 1.7, 0.9)
	var big := _fray.has_ogre()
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
	return _fray != null and _fray.trip == trip and is_visible_in_tree()


func _is_town(kind: Fray.Kind) -> bool:
	return _fray != null and _fray.kind == kind and is_visible_in_tree()


func _on_struck(trip: Trip, who: Villager, foe: int, power: float, by_skill: bool) -> void:
	if not _is_mine(trip) or not _ours.has(who.id) or not _foes.has(foe):
		return
	var left := maxf(trip.foes[trip.foe_ids.find(foe)] if foe in trip.foe_ids else 0.0, 0.0) / Foe.HEALTH[trip.foe_kind]
	_in_round += 1
	_later(fmod(_in_round * 0.11, SPREAD) + 0.05, func() -> void: _clash(_ours.get(who.id), _foes.get(foe), power * 100.0 / Skirmish.PACE, left, by_skill))


func _on_bitten(trip: Trip, foe: int, who: Villager, power: float) -> void:
	if not _is_mine(trip) or not _ours.has(who.id) or not _foes.has(foe):
		return
	var left := who.health
	_in_round += 1
	_later(SPREAD * 0.75 + fmod(_in_round * 0.09, 0.6), func() -> void: _clash(_foes.get(foe), _ours.get(who.id), power * 100.0 / Skirmish.PACE, left, false))


func _on_duel(attacker: Villager, defender: Villager, is_hit: bool, is_skill: bool) -> void:
	if not _is_town(Fray.Kind.DUEL):
		return
	var is_ours := defender == _fray.rival()
	var from: Fighter3D = _ours.get(attacker.id) if is_ours else _foes.get(attacker.id)
	var to: Fighter3D = _foes.get(defender.id) if is_ours else _ours.get(defender.id)
	if is_skill and from:
		_cue(from)
	_clash(from, to, _sim.duels.last_power * 100.0 if is_hit else 0.0, _sim.duels.bout.health[1 if is_ours else 0], is_skill)


func _on_hurt(who: Villager, enemy: Foe, power: float) -> void:
	if not _is_town(Fray.Kind.RAID):
		return
	_meet()
	var by_skill := _skilled == who.id
	_skilled = 0
	_clash(_ours.get(who.id), _foes.get(enemy.id), power * 100.0, maxf(enemy.health - power, 0.0) / Foe.HEALTH[enemy.kind], by_skill)


func _on_wounded(who: Villager, enemy: Foe, power: float) -> void:
	if not _is_town(Fray.Kind.RAID):
		return
	_meet()
	_clash(_foes.get(enemy.id), _ours.get(who.id), power * 100.0, maxf(who.health, 0.0), false)


func _on_town_skill(who: Villager, _at: Vector2) -> void:
	if not _is_town(Fray.Kind.RAID):
		return
	_meet()
	if _ours.has(who.id):
		_skilled = who.id
		_cue(_ours[who.id])


## ฮึดสู้ เสาแสงกับวงทองรอบตัว
func _rally(who: Villager) -> void:
	var fighter: Fighter3D = _ours.get(who.id, _foes.get(who.id))
	if fighter == null:
		return
	_say("ฮึดสู้!", fighter.position + Vector3(0, 1.4, 0), SkillEffect.GOLD, 1.0)
	_vfx.pillar(fighter.position, SkillEffect.GOLD, 0.5)
	_vfx.ring(fighter.position, SkillEffect.GOLD, 2.2)


## ก่อนลงท่าไม้ตาย ชื่อท่า วงแสงใต้เท้า และกล้องเริ่มเข้าใกล้
func _cue(fighter: Fighter3D) -> void:
	var hero := fighter.villager.hero
	if hero < 0:
		return
	_say(Heroes.SKILL_NAMES[hero], fighter.position + Vector3(0, 1.0, 0), SkillEffect.COLORS[hero], 0.95)
	_vfx.ring(fighter.position, SkillEffect.COLORS[hero], 1.7)
	# ไม่แย่งกล้องจากท่าที่กำลังลงอยู่
	if _zoom <= 0.0:
		_zoom_at = fighter.middle()
		_zoom = 1.0


## การลงมือหนึ่งครั้ง พุ่งเข้าไปหรือยิง แล้วผลลงตอนถึงตัว damage 0 คือพลาด left คือแรงที่เหลือของเป้าหมาย
func _clash(from: Fighter3D, to: Fighter3D, damage: float, left: float, by_skill: bool) -> void:
	if from == null or to == null or from.is_down or to.is_down:
		return
	var who := from.villager
	var hero := who.hero if who else -1
	var is_far := who != null and Skirmish.is_back(who)
	var color := FOE_COLOR if who == null else SkillEffect.COLORS[hero] if hero >= 0 else PEOPLE_COLOR
	# สีของท่าบางคนอ่อนมาก เร่งให้เห็นบนพื้นสว่าง
	color = Color.from_hsv(color.h, maxf(color.s, 0.55), maxf(color.v, 0.95)) if color.s > 0.05 else Color("7fc8ff")
	from.attack(to.position, is_far)
	_swings += 1
	var turn := _swings
	var land := func() -> void:
		if not is_instance_valid(to) or to.is_down:
			return
		if damage <= 0.0:
			_say("หลบ", to.middle(), Color("bfe6ff"), 0.6)
			return
		to.be_hit(left)
		var weight := Weight.FINISH if by_skill else Weight.HEAVY if _fray and _fray.kind == Fray.Kind.DUEL or hero >= 0 or from.foe and from.foe.foe.kind == Foe.Kind.OGRE else Weight.LIGHT
		var shown := weight
		if weight == Weight.FINISH and _finish_rest > 0.0:
			shown = Weight.HEAVY
		_impact(to, color, shown, turn, is_far)
		var ink := Color("ffe14a") if by_skill else Color.WHITE if from.side > 0.0 else Color("ff8a78")
		_say("%d%s" % [maxi(roundi(damage), 1), "!" if by_skill else ""], to.middle(), ink, [0.75, 0.9, 1.7][weight])
		if left <= 0.0 and to.side > 0.0 and _fray and _fray.kind != Fray.Kind.DUEL:
			to.fall()
	if is_far:
		var is_magic := by_skill or hero in [Heroes.Kind.MAGE, Heroes.Kind.HEALER]
		var shot := ShotView.new(from.position, to.position, color if is_magic else Color.TRANSPARENT)
		_screen.add_child(shot)
		shot.landed.connect(land)
	else:
		_later(0.18, land)


## เอฟเฟกต์ตอนอาวุธถึงตัว
func _impact(target: Fighter3D, color: Color, weight: Weight, turn: int, is_far: bool) -> void:
	var at := target.middle()
	var way := target.side
	var roll := [0.5, -0.65, 1.15, -0.2][turn % 4] as float
	var is_back := way > 0.0
	if weight == Weight.FINISH:
		_finish_rest = FINISH_GAP
	match weight:
		Weight.LIGHT:
			_vfx.slash(at, color, 0.85, roll, is_back)
			_vfx.burst(at, color, 7, 3.4, 0.2)
		Weight.HEAVY:
			if not is_far:
				_vfx.slash(at, color, 1.2, roll, is_back)
			_vfx.ring(at, Color(color.lightened(0.3), 0.9), 1.25, true, 0.3)
			_vfx.ring(at, Color(color, 0.75), 1.9)
			_vfx.burst(at, color, 18, 6.0)
			_vfx.dust(target.position, 6, 3.0)
		Weight.FINISH:
			_vfx.slash(at, color, 1.75, 0.75, is_back)
			_vfx.slash(at, color.lightened(0.2), 1.6, -0.75, not is_back, 0.07)
			_vfx.slash(at, Color.WHITE, 1.3, 0.05, is_back, 0.14)
			_vfx.pillar(target.position, color, 0.75)
			_vfx.crack(target.position, color, 2.7)
			_vfx.ring(at, Color(1, 1, 1, 0.95), 2.3, true, 0.36)
			_vfx.ring(at, color, 3.6, false, 0.55)
			_vfx.ring(at, Color(color.lightened(0.4), 0.8), 5.4, false, 0.8, 0.10)
			_vfx.burst(at, color, 44, 10.0, 0.34)
			_vfx.burst(at, Color.WHITE, 16, 6.5, 0.2)
			_vfx.rubble(target.position, 14, Color("8a735c"))
			_vfx.dust(target.position, 18, 6.0)
			_zoom_at = at
			_zoom = maxf(_zoom, 0.86)
			_lines = 1.0
			_over_paint.set_shader_parameter(&"tint", color)
			_over_paint.set_shader_parameter(&"middle", _spot_of(at))
			if _flash_rest <= 0.0:
				_flash = 1.0
				_flash_rest = FLASH_GAP
	if _freeze <= 0.0:
		_freeze = FREEZE[weight]
	_shake = maxf(_shake, SHAKES[weight])


func _spot_of(at: Vector3) -> Vector2:
	return _camera.unproject_position(at) / Vector2(_screen.size) if _camera.is_inside_tree() else Vector2(0.5, 0.5)


## ล้มแล้วพ้นจากแถว มีฝุ่นและวงกระแทกส่งท้าย
func _drop(id: int, wait: float) -> void:
	_later(wait, func() -> void:
		if not _foes.has(id):
			return
		var fighter := _foes[id]
		_foes.erase(id)
		_fallen.append(fighter)
		fighter.fall()
		_vfx.ring(fighter.position, SkillEffect.GOLD, 2.6)
		_vfx.burst(fighter.middle(), SkillEffect.GOLD, 22, 6.5)
		_vfx.dust(fighter.position, 10, 4.0)
		_shake = maxf(_shake, 0.6))


func _on_joined(trip: Trip, _ids: Array[int]) -> void:
	if _is_mine(trip):
		_meet()
		_near = _room_needed()


func _on_felled(trip: Trip, foe: int) -> void:
	if _is_mine(trip):
		_drop(foe, SPREAD + 0.25)


func _on_skill(trip: Trip, who: Villager) -> void:
	if not _is_mine(trip) or not _ours.has(who.id):
		return
	_later(fmod((_in_round + 1) * 0.11, SPREAD), func() -> void:
		if not _ours.has(who.id):
			return
		var fighter := _ours[who.id]
		_cue(fighter)
		if who.hero == Heroes.Kind.HEALER:
			for other: Fighter3D in _ours.values():
				if not other.is_down and other.shown < other.villager.health:
					other.be_hit(other.villager.health)
					_vfx.pillar(other.position, SkillEffect.COLORS[who.hero], 0.3))


func _on_drunk(who: Villager, kind: Potions.Kind) -> void:
	if _fray == null or not is_visible_in_tree() or not _ours.has(who.id):
		return
	_later(SPREAD, func() -> void:
		if not _ours.has(who.id):
			return
		var fighter := _ours[who.id]
		_say(Potions.NAMES[kind], fighter.position + Vector3(0, 1.35, 0), World3DView.POTION_COLORS[kind], 0.8)
		_vfx.pillar(fighter.position, World3DView.POTION_COLORS[kind], 0.34)
		_vfx.ring(fighter.position, World3DView.POTION_COLORS[kind], 1.4)
		if not fighter.is_down and fighter.shown < who.health:
			fighter.be_hit(who.health))


## ตัวเลขและคำที่ลอยขึ้นแล้วหาย
func _say(text: String, at: Vector3, color: Color, size: float) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = preload("res://assets/fonts/title.tres")
	label.font_size = 64
	label.pixel_size = 0.0052 * size * _near * lerpf(1.0, ZOOM, 0.5 * float(_zoom > 0.0))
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


func _build_stage() -> void:
	var arena := _fray.arena()
	var is_dark := _fray.is_dark()
	var look: Array = (SAND if arena else SNOW if _fray.is_winter() else PLACES.get(_fray.place(), PLACES[-1])).duplicate()
	if is_dark:
		look[3] = NIGHT_SKY
	_scenery = Node3D.new()
	_screen.add_child(_scenery)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = look[3]
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Daylight.PAINTED_AMBIENT
	environment.ambient_light_energy = 0.55 if is_dark else 0.86
	environment.fog_enabled = true
	environment.fog_light_color = look[3]
	environment.fog_density = 0.006
	environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_screen.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 34, 0)
	sun.light_color = Color("a9bcf0") if is_dark else Color("fff0d8")
	sun.light_energy = 0.6 if is_dark else 0.82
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
	_plant(look, _fray.place())
	if arena:
		_raise_arena(arena)
	elif _fray.kind != Fray.Kind.TRIP:
		_raise_homes()
	_seat_crowd(3.9 if arena else 3.2)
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


## เวทีของเมืองหลังเดียวกับที่สร้างไว้ หมุนให้ซุ้มประตูอยู่ข้างๆ
func _raise_arena(arena: Building) -> void:
	var stage := BuildingModels.stand(&"h_arena" if arena.level >= BuildingLevels.LAST else &"l2_arena")
	stage.rotation.y = ARENA_TURN
	stage.position.y = -ARENA_SUNK
	_scenery.add_child(stage)


## บ้านอยู่ไกลๆ หลังลาน ให้รู้ว่าสู้กันในหมู่บ้าน
func _raise_homes() -> void:
	for spot: Array in [[&"h_town_hall", Vector3(-6.5, 0, -10.5), 0.5], [&"h_tavern", Vector3(7.5, 0, -9.5), -0.5]]:
		var home := BuildingModels.stand(spot[0])
		home.position = spot[1]
		home.rotation.y = spot[2]
		_scenery.add_child(home)


## คนดูยืนครึ่งวงอยู่ด้านหลัง โบกมือเชียร์
func _seat_crowd(far: float) -> void:
	var crowd := _fray.crowd().slice(0, MOST_CROWD)
	for i in crowd.size():
		var turn := PI * (1.14 + 0.72 * (i + 0.5) / crowd.size())
		var watcher := Portraits.stand(crowd[i])
		watcher.scale = Vector3.ONE * VillagerView3D.LITTLE_SIZE
		watcher.position = Vector3(cos(turn) * far * 1.18, CROWD_STEP if _fray.arena() else 0.0, sin(turn) * far)
		watcher.rotation.y = atan2(-watcher.position.x, -watcher.position.z)
		var player: AnimationPlayer = watcher.find_child("AnimationPlayer")
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play(&"sing" if i % 3 else &"idle")
		player.advance(i * 0.37)
		_scenery.add_child(watcher)
		_watchers.append(watcher)
