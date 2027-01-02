class_name VillagerView3D
extends Node3D
## ชาวบ้านหนึ่งคน รูปร่างและเครื่องมือมาจากทักษะที่เก่งที่สุด

## เครื่องมือกระทบของ ใช้เล่นเสียง
signal struck(tool: StringName, place: Vector3)

## ทุกโมเดลใช้กระดูก ท่าทาง และเครื่องมือชุดเดียวกัน (tools/blender/person.py)
const MODELS: Dictionary[int, PackedScene] = {
	Skills.Kind.AXE: preload("res://assets/models/woodcutter.glb"),
	Skills.Kind.PICK: preload("res://assets/models/miner.glb"),
	Skills.Kind.SICKLE: preload("res://assets/models/farmer.glb"),
	Skills.Kind.BOW: preload("res://assets/models/hunter.glb"),
	Skills.Kind.CRAFT: preload("res://assets/models/farmer.glb"),
}
const SIZE := 1.15
## ชาวบ้านตัวเล็กของแนวภาพวาด หนึ่งโมเดลมีผม หมวก และผ้าทุกแบบ เลือกแสดงตามตัวคน
const LITTLE := preload("res://assets/models/little.glb")
## ชั้นหนึ่งของบ้านสูงราวหนึ่งคนครึ่ง (HomeBuilder.GROUND)
const LITTLE_SIZE := 0.82
const HAIR_STYLES: Array[StringName] = [&"hair_short", &"hair_bun", &"hair_long", &"hair_braids", &"hair_short"]
const EXTRAS: Array[StringName] = [&"beard", &"hat_straw", &"hat_knit", &"hat_hunter", &"hat_miner", &"apron", &"scarf", &"hood", &"mask", &"bandage",
	&"cape", &"robe", &"pauldrons", &"breastplate", &"helm", &"circlet", &"hat_wizard", &"cowl", &"shield", &"quiver", &"goblin", &"ogre"]
const HATS: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"hat_knit", Skills.Kind.PICK: &"hat_miner", Skills.Kind.SICKLE: &"hat_straw", Skills.Kind.BOW: &"hat_hunter", Skills.Kind.CRAFT: &"apron"}
## ชุด อาวุธ ท่าสู้ และสีของฮีโร่แต่ละอาชีพ เรียงตาม Heroes.Kind
const HERO_GEAR: Array[Array] = [
	[&"pauldrons", &"cape", &"circlet"], [&"breastplate", &"pauldrons", &"helm", &"shield", &"cape"],
	[&"breastplate", &"circlet", &"cape"], [&"cape", &"cowl", &"quiver"], [&"robe", &"hat_wizard", &"cape"], [&"robe", &"cowl"],
	[&"pauldrons", &"hat_straw", &"cape"], [&"breastplate", &"pauldrons", &"beard"]]
const HERO_TOOLS: Array[StringName] = [&"great_axe", &"sword", &"sword", &"bow", &"staff", &"staff", &"scythe", &"hammer"]
## อาวุธในโมเดลแบบเดิม
const HERO_OLD_TOOLS: Array[StringName] = [&"axe", &"pick", &"axe", &"bow", &"rake", &"rake", &"rake", &"pick"]
const HERO_POSES: Array[StringName] = [&"chop", &"chop", &"chop", &"shoot", &"chop", &"chop", &"chop", &"chop"]
const HERO_FELT: Array[Color] = [Color("b5433a"), Color("3f6fa8"), Color("7a4f96"), Color("4f8052"), Color("4b4a94"), Color("efe6d0"), Color("8a8f3c"), Color("6a5a52")]
const HERO_ACCENT: Array[Color] = [Color("f0b64a"), Color("e85a4a"), Color("6fd0d8"), Color("e8c860"), Color("ff9a4a"), Color("7fe0a0"), Color("ffd24a"), Color("f07a3a")]
const SEATED: Array[Villager.Task] = [Villager.Task.SIT, Villager.Task.LOAF]
const HERO_SIZE := 1.18
## จังหวะต่อวินาทีของเพลงเต้นรำ (loop_dance)
const DANCE_BEATS := 2.5
const HERO_HEIGHT := 1.5
const SKINS: Array[Color] = [Color("f6cda6"), Color("eab88c"), Color("d79a6c"), Color("f9d8bb"), Color("b97c54")]
const CLOTHS: Array[Color] = [Color("9c3f3f"), Color("5f7a45"), Color("e6d5a4"), Color("2f8a8a"), Color("d39a3a"), Color("c5653c"), Color("8a78b8"), Color("4f78a8")]
const PANTS: Array[Color] = [Color("5d4c40"), Color("4c5a48"), Color("7a6248"), Color("4a4f66")]
const HAIRS: Array[Color] = [Color("4a3226"), Color("7a4a2a"), Color("d9703a"), Color("e8c46c"), Color("2e2a30"), Color("d8d2c8")]
const SCARVES: Array[Color] = [Color("e4b04a"), Color("f0e6d2"), Color("6aa7a0"), Color("d8706a")]
## เสื้อขนสัตว์กับปกขนสีอ่อน
const FUR := Color("8c6a4c")
const FUR_COLLAR := Color("efe4cf")
## เสื้อโค้ตขนแกะหน้าหนาวของคนที่ยังไม่มีเสื้อขนสัตว์
const WOOLS: Array[Color] = [Color("7d3f3c"), Color("4d6741"), Color("3f6478"), Color("a9743a"), Color("6d5a86"), Color("8a5a40")]
const SACK_COLORS: Dictionary[int, Color] = {
	Goods.Kind.WOOD: Color("a8743f"), Goods.Kind.STONE: Color("b4b4bb"), Goods.Kind.CROPS: Color("ecd27a"), Goods.Kind.MEAT: Color("c8786a"),
	Goods.Kind.BREAD: Color("d99a4e"), Goods.Kind.WOOL: Color("f4efe4"), Goods.Kind.CLOTH: Color("6f86c4"), Goods.Kind.ALE: Color("9a6a3c"),
	Goods.Kind.ORE: Color("a8593c"), Goods.Kind.TOOLS: Color("8f9aa8"), Goods.Kind.FISH: Color("5a92b0"), Goods.Kind.FRUIT: Color("d86e5c"), Goods.Kind.PELT: Color("a07c58")}
## สปริงของตัว: แข็งและหน่วงแค่ไหน
const SPRING := 170.0
const DAMPING := 11.0
## จังหวะของท่าที่เครื่องมือกระทบ เป็นสัดส่วนของหนึ่งรอบ
const STRIKE_AT: Dictionary[StringName, float] = {&"chop": 0.62, &"work": 0.3, &"shoot": 0.62, &"eat": 0.4}
const TURN_SPEED := 10.0
## ก้าวหนึ่งรอบของท่าเดินไปได้กี่หน่วย และเร่งท่าได้มากสุดเท่าใด
const STRIDE := 0.95
const MAX_WALK_RATE := 3.0
const TOOLS: Array[StringName] = [&"rake", &"axe", &"pick", &"bow", &"bread", &"bowl", &"ladle", &"lute", &"club", &"sword", &"great_axe", &"staff", &"mug", &"scythe", &"hammer"]
const SKILL_TOOLS: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"axe", Skills.Kind.PICK: &"pick", Skills.Kind.SICKLE: &"rake", Skills.Kind.BOW: &"bow", Skills.Kind.CRAFT: &"ladle",
}
const WORK_POSES: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"chop", Skills.Kind.PICK: &"chop", Skills.Kind.SICKLE: &"work", Skills.Kind.BOW: &"shoot", Skills.Kind.CRAFT: &"cook",
}
## งานช่างที่ไม่ได้ใช้ทัพพี
const CRAFT_POSES: Dictionary[int, StringName] = {Goods.Kind.CLOTH: &"work", Goods.Kind.TOOLS: &"chop"}
const CRAFT_TOOLS: Dictionary[int, StringName] = {Goods.Kind.CLOTH: &"", Goods.Kind.TOOLS: &"pick"}
## งานในลานของโรง (Yards)
const YARD_POSES: Dictionary[int, StringName] = {Yards.Work.CHOP: &"chop", Yards.Work.CARVE: &"chop", Yards.Work.SORT: &"work"}
const YARD_TOOLS: Dictionary[int, StringName] = {Yards.Work.CHOP: &"axe", Yards.Work.CARVE: &"pick"}
const MOOD_POSES: Dictionary[int, StringName] = {
	Neighbors.Mood.SITTING: &"sit", Neighbors.Mood.TALKING: &"sit",
	Neighbors.Mood.SINGING: &"sing", Neighbors.Mood.PLAYING: &"play",
}
## ความเร็วที่ขยับจากกลางช่องไปนั่งที่ม้านั่ง
const BEND_SPEED := 4.0
## วินาทีในเกมระหว่างลูกโป่งคำพูดของคนหนึ่ง
const TALK_EVERY := Vector2(9.0, 24.0)
## คุยระหว่างทำงานหรือตกปลาน้อยกว่ารอบกองไฟ
const CHAT_SHARE := 0.5
const PARTNER_TICKS := 20
const SEAT_SPEED := 5.0
## ขยับเข้าบ้านได้ใกล้ขนาดนี้แล้วซ่อนตัว หน่วยเป็นช่อง
const INSIDE := 0.1
## คานพาดบ่าสูงเท่าใด ยาวข้างละเท่าใด และเชือกยาวเท่าใด
const YOKE_HIGH := 0.60
const YOKE_REACH := 0.50
const ROPE := 0.24
## ตอนตักน้ำขยับจากกลางช่องเข้าหาน้ำเท่านี้ส่วนของระยะ
const TO_BANK := 0.34
## โคมของยาม ข้างตัวด้านขวา
const LANTERN_PLACE := Vector3(-0.22, 0.45, 0.14)
## แสงของตะเกียงและของโรงเตี๊ยมที่เปิดกะดึกไปไกลกี่เมตร
const LANTERN_GLOW := 3.4
const POT_AWAY := 0.52
const TAVERN_GLOW := 8.5
const LOAD_COLORS: Dictionary[int, Color] = {
	Goods.Kind.WOOD: Color("8a5a2e"),
	Goods.Kind.STONE: Color("b9b6b0"),
	Goods.Kind.CROPS: Color("e6c84f"),
	Goods.Kind.MEAT: Color("b0403a"),
	Goods.Kind.BREAD: Color("c98a45"),
	Goods.Kind.WOOL: Color("ece6d8"),
	Goods.Kind.CLOTH: Color("5f74ac"),
	Goods.Kind.ALE: Color("855c34"),
	Goods.Kind.ORE: Color("8f4a34"),
	Goods.Kind.TOOLS: Color("7f8a98"),
	Goods.Kind.FISH: Color("4f84a3"),
	Goods.Kind.FRUIT: Color("cc5a4a"),
	Goods.Kind.PELT: Color("8a6a4c"),
}

var villager: Villager
var _sim: Simulation
## ระยะที่ขยับจากกลางช่องเข้าหากองไฟ หน่วยเป็นช่อง
## เลื่อนจากกลางช่องไปอยู่บนถนนที่โค้ง
var _bend := Vector2.ZERO
var _seat := Vector2.ZERO
var _mood := Neighbors.Mood.SITTING
var _mood_tick := -1
var _player: AnimationPlayer
var _model: Node3D
var _tools: Dictionary[StringName, Node3D] = {}
var _load := MeshInstance3D.new()
## สร้างเมื่อเข้าเวรครั้งแรก คนส่วนใหญ่ไม่เคยถือ
var _lantern: Node3D
var _glow: NightGlow
## คันเบ็ดของคนที่นั่งริมน้ำ สร้างเมื่อไปตกปลาครั้งแรก
var _rod: Node3D
## คานหาบกับถังน้ำสองใบ สร้างเมื่อไปตักน้ำครั้งแรก
var _yoke: Node3D
var _pot: BrewPot
## เวลาในเกมที่อยู่นอกจอ กลับมาแล้วหันตัวให้ทันทันที
var _missed := 0.0
var _emote: Emote
var _bar := HealthBar.new(1.75)
var _call := CallSign.new()
var _bandage: Node3D
var _skin: ShaderMaterial
var _shown_hurt := 0.0
## วินาทีที่เต้นมาแล้ว
var _beat := 0.0
var _band: Band
var _look := -1
var _hero := -1
var _has_coat := false
var _season := Seasons.Kind.SPRING
## ชื่อและระดับเหนือหัวฮีโร่
## ตัวยืดหรือยุบอยู่เท่าใด และกำลังเปลี่ยนเร็วแค่ไหน
var _stretch := 0.0
var _partner_tick := -1
var _partnered := false
var _until_talk := randf_range(1.0, TALK_EVERY.y)
var _topic := 0
var _stretch_speed := 0.0
var _pose: StringName
var _tool: StringName


func _init(target: Villager, sim: Simulation) -> void:
	villager = target
	_sim = sim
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
	# คนบนสะพานเหลือแต่เงาแดดเหมือนตัวสะพาน ของที่ถือทีหลังก็ด้วย
	child_entered_tree.connect(WaterMirror.hide_all_from)
	add_child(_bar)
	add_child(_call)
	rotation.y = villager.id * 2.4
	if villager.indoors:
		_seat = _into_home()


## เปลี่ยนโมเดลตามทักษะ ใช้เมื่อเกิดและเมื่อเก่งทักษะอื่นแทน
func _dress(skill: int) -> void:
	_look = skill
	_hero = villager.hero
	_has_coat = villager.has_coat
	_season = Look.kind
	if _load.get_parent():
		_load.get_parent().remove_child(_load)
	if _model:
		_model.queue_free()
	_model = LITTLE.instantiate() if Look.painted else MODELS[skill].instantiate()
	_model.scale = Vector3.ONE * (LITTLE_SIZE if Look.painted else SIZE)
	add_child(_model)
	for tool in TOOLS:
		_tools[tool] = _model.find_child(tool)
		if _tools[tool]:
			_tools[tool].visible = false
	_band = null
	_player = _model.find_child("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in _player.get_animation_list():
		_player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	var back := BoneAttachment3D.new()
	_model.find_child("Skeleton3D").add_child(back)
	back.bone_name = "spine"
	back.add_child(_load)
	if Look.painted:
		_dress_little(skill)
	WaterMirror.hide_all_from(_model)
	_pose = &""
	_tool = &""


## ผม หมวก และสีเสื้อมาจากเลขประจำตัว คนเดิมจึงหน้าตาเหมือนเดิมทุกครั้งที่เปิดเกม
static func dress(model: Node3D, villager: Villager, skill: int, keep: Node = null, season := Seasons.Kind.SPRING) -> ShaderMaterial:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(villager.id * 7919 + 13)
	var hair := HAIR_STYLES[dice.randi() % HAIR_STYLES.size()]
	var worn: Array[StringName] = [&"body", hair]
	if hair == &"hair_short" and dice.randf() < 0.55:
		worn.append(&"beard")
	if dice.randf() < 0.62 and hair != &"hair_bun":
		worn.append(HATS[skill])
	if dice.randf() < 0.45:
		worn.append(&"scarf")
	if dice.randf() < 0.35:
		worn.append(&"apron")
	var material := ShaderMaterial.new()
	material.shader = preload("res://view3d/painted/person.gdshader")
	if villager.hero != -1:
		worn = [&"body", hair]
		if &"beard" in worn or hair == &"hair_short" and villager.id % 3 == 0:
			worn.append(&"beard")
		worn.append_array(HERO_GEAR[villager.hero])
		# ผมอยู่ใต้ฮู้ดและหมวกเกราะ
		if &"cowl" in worn or &"helm" in worn:
			worn.erase(hair)
		material.set_shader_parameter(&"felt", HERO_FELT[villager.hero])
	var is_furred := villager.has_coat and villager.hero == -1
	if is_furred:
		worn.erase(&"apron")
		worn.append_array([&"robe", &"scarf"])
		material.set_shader_parameter(&"felt", FUR)
	var skin := SKINS[dice.randi() % SKINS.size()]
	var cloth := FUR if is_furred else HERO_FELT[villager.hero] if villager.hero != -1 and &"robe" in worn else CLOTHS[dice.randi() % CLOTHS.size()]
	_wear_for(season, villager, hair, worn)
	if season == Seasons.Kind.WINTER and villager.hero == -1 and not is_furred:
		cloth = WOOLS[villager.id % WOOLS.size()]
		material.set_shader_parameter(&"felt", cloth)
	material.set_shader_parameter(&"colors", PackedColorArray([
		skin, cloth, PANTS[dice.randi() % PANTS.size()],
		HAIRS[dice.randi() % HAIRS.size()],
		FUR_COLLAR if is_furred else SCARVES[dice.randi() % SCARVES.size()] if villager.hero == -1 else HERO_ACCENT[villager.hero]]))
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part == keep:
			continue
		part.material_override = material
		if part.name in EXTRAS or part.name in HAIR_STYLES:
			if part.name in worn or part.name == &"bandage":
				part.visible = part.name in worn
			else:
				# ชิ้นที่ไม่ได้ใส่ก็ยังต้องขยับตามตัวทุกเฟรม
				part.free()
	return material


## เสื้อผ้าตามฤดู: หนาวใส่โค้ต ผ้าพันคอ และหมวกอุ่นทุกคน ร้อนใส่หมวกฟาง ใบไม้ร่วงพันผ้าพันคอ
static func _wear_for(season: Seasons.Kind, villager: Villager, hair: StringName, worn: Array[StringName]) -> void:
	match season:
		Seasons.Kind.SUMMER:
			worn.erase(&"hat_knit")
			if villager.hero == -1:
				worn.erase(&"scarf")
				if hair != &"hair_bun" and villager.id % 5 < 3 and not worn.any(func(part: StringName) -> bool: return part.begins_with("hat_")):
					worn.append(&"hat_straw")
		Seasons.Kind.AUTUMN:
			if villager.id % 4 != 0 and &"scarf" not in worn:
				worn.append(&"scarf")
		Seasons.Kind.WINTER:
			var is_covered := &"cowl" in worn or &"helm" in worn
			for part: StringName in [&"hat_straw", &"hat_hunter", &"hat_miner", &"apron"]:
				# คนเดียวอาจได้ผ้ากันเปื้อนสองครั้ง
				while part in worn:
					worn.erase(part)
			var warm: Array[StringName] = [&"scarf"]
			if villager.hero == -1:
				warm.append(&"robe")
			if not is_covered and &"hat_wizard" not in worn and &"circlet" not in worn:
				warm.append(&"hat_knit")
			for part in warm:
				if part not in worn:
					worn.append(part)


func _dress_little(skill: int) -> void:
	_skin = dress(_model, villager, skill, _load, Look.kind)
	_bandage = _model.find_child("bandage")
	_shown_hurt = 0.0
	# กระสอบบนหลัง
	var sack := SphereMesh.new()
	sack.radius = 0.15
	sack.height = 0.36
	sack.radial_segments = 12
	sack.rings = 6
	sack.material = StandardMaterial3D.new()
	_load.mesh = sack
	var skeleton: Skeleton3D = _model.find_child("Skeleton3D")
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("spine"))
	_load.transform = Transform3D(rest.basis.inverse() * Basis(Vector3.RIGHT, -0.15), rest.affine_inverse() * Vector3(0, 0.60, -0.24))


## เดินเด้งและโยกตัว เปลี่ยนท่าแล้วตัวยืดหดแบบสปริง
func _bounce(delta: float) -> void:
	_stretch_speed += (-SPRING * _stretch - DAMPING * _stretch_speed) * minf(delta, 0.05)
	_stretch += _stretch_speed * minf(delta, 0.05)
	var lift := 0.0
	var roll := 0.0
	var squash := _stretch
	if _pose == &"walk":
		var beat := _player.current_animation_position / _player.current_animation_length * TAU
		lift = absf(sin(beat)) * 0.055
		roll = sin(beat) * 0.075
		squash += (absf(sin(beat)) - 0.5) * 0.07
	var is_down := villager.task == Villager.Task.DOWN
	var size := Vector3(1.0 - squash * 0.5, 1.0 + squash, 1.0 - squash * 0.5) * LITTLE_SIZE * (HERO_SIZE if _hero != -1 else 1.0)
	# ตั้งครั้งเดียว ทุกครั้งที่ตั้งต้องขยับทุกชิ้นในตัว
	_model.transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5 if is_down else 0.0, 0.0, roll)).scaled_local(size), Vector3(0.0, 0.14 if is_down else lift, 0.0))


## delta คือเวลาในเกม ท่าทางจึงหยุดและเร็วตามความเร็วเกม
## on_screen เป็น false จะขยับแค่ตำแหน่ง คนที่มองไม่เห็นจึงไม่กินเครื่อง
func show_at(fraction: float, delta: float, on_screen := true) -> void:
	# หลับอยู่ในบ้านแล้ว ไม่มีอะไรให้ขยับ
	if not visible and villager.indoors and villager.task == Villager.Task.SLEEP:
		return
	var yard := _yard()
	var seat := Vector2.ZERO
	if yard:
		var distance := YardView3D.COOK_DISTANCE if villager.task == Villager.Task.COOK else YardView3D.STAND_DISTANCE if yard.is_standing(villager.work_cell) else YardView3D.SEAT_DISTANCE
		seat = Vector2(yard.cell) + YardView3D.seat_offset(yard, villager.work_cell, distance) - villager.position
	elif villager.indoors:
		seat = _into_home()
	elif villager.task in SEATED and _sim.town.is_bench(villager.work_cell):
		seat = _sim.town.bench_spot(villager.work_cell) - villager.position
	elif villager.task == Villager.Task.DRAW_WATER:
		seat = (_sim.water.looks_at(villager.work_cell) - villager.position) * TO_BANK
	if villager.task == Villager.Task.DOWN and villager.partner:
		_show_carried(fraction)
		return
	_seat = _seat.lerp(seat, 1.0 - exp(-SEAT_SPEED * delta))
	visible = not villager.indoors or _seat.distance_to(seat) > INSIDE
	if not visible:
		return
	var place := villager.previous_position.lerp(villager.position, fraction)
	_bend = _bend.lerp(_sim.town.road_shape().bend(place) - place if yard == null else Vector2.ZERO, 1.0 - exp(-BEND_SPEED * delta))
	place += _seat + _bend
	var spot := Grid3D.stand(place)
	if spot != position:
		position = spot
	if not on_screen and _model:
		_missed += delta
		return
	var turn := 1.0 - exp(-TURN_SPEED * (delta + _missed))
	_missed = 0.0
	var skill := villager.best_skill()
	if skill == -1:
		skill = posmod(villager.id, Skills.Kind.size())
	if skill != _look or villager.hero != _hero or villager.has_coat != _has_coat or (Look.painted and _season != Look.kind):
		_dress(skill)
	if not Look.painted:
		_model.rotation = Vector3.ZERO
		_model.position.z = 0.0
	var pose: StringName = &"idle"
	var weapon: StringName = SKILL_TOOLS[skill]
	var fight_pose: StringName = &"shoot" if skill == Skills.Kind.BOW else &"chop"
	if _hero != -1:
		weapon = HERO_TOOLS[_hero] if Look.painted else HERO_OLD_TOOLS[_hero]
		fight_pose = HERO_POSES[_hero]
	var tool := weapon
	var rate := villager.pace()
	var step := villager.position - villager.previous_position
	var stand := Yards.under(_sim.town, villager)
	if villager.is_walking():
		pose = &"walk"
		rate = minf(step.length() * Grid3D.CELL / Simulation.STEP / STRIDE, MAX_WALK_RATE)
	elif villager.task == Villager.Task.GATHER:
		if villager.work_kind == Goods.Kind.FISH:
			pose = &"sit"
			tool = &""
		else:
			var used: int = Skills.FOR_GOODS[villager.work_kind]
			pose = WORK_POSES[used]
			tool = SKILL_TOOLS[used]
	elif villager.task == Villager.Task.CRAFT:
		pose = CRAFT_POSES.get(villager.work_kind, &"cook")
		tool = CRAFT_TOOLS.get(villager.work_kind, &"ladle")
		rate *= 0.8
	elif villager.task == Villager.Task.DOUSE:
		pose = &"work"
		tool = &""
		rate *= 1.4
	elif villager.task == Villager.Task.CARE or villager.task == Villager.Task.PERFORM and villager.post in Shops.SERVICES:
		pose = &"cook" if villager.post == BuildingTypes.HERBALIST and villager.task == Villager.Task.PERFORM else &"idle"
		tool = &"ladle" if pose == &"cook" else &""
	elif villager.task == Villager.Task.PERFORM:
		pose = &"play"
		tool = &"lute"
		rate *= 1.15
	elif villager.task == Villager.Task.DRINK:
		var venue: Building = _sim.town.buildings.get(villager.work_building)
		if venue != null and venue.type == BuildingTypes.THEATER:
			# หน้าโรงละคร: บางคนเล่นพิณ บางคนร้องเพลงคุยกันสนุกสนาน
			if villager.id % 4 == 0:
				pose = &"play"
				tool = &"lute"
				rate *= 1.15
			else:
				pose = &"sing" if fmod(villager.work_left, 8.0) > 3.0 else &"sit"
				tool = &""
				rate *= 0.85
				if pose == &"sing" and Look.painted:
					_talk(Bubble.TAVERN, delta)
		else:
			# ดื่มสลับกับคุย
			pose = &"eat" if fmod(villager.work_left, 9.0) > 4.5 else &"sing"
			tool = &"mug"
			rate *= 0.6
			if pose == &"sing" and Look.painted:
				_talk(Bubble.TAVERN, delta)
	elif villager.task == Villager.Task.CELEBRATE:
		if _sim.festival.is_musician(villager):
			var is_lute := _sim.festival.instrument(villager) == Band.Part.LUTE
			pose = &"play" if is_lute else &"idle"
			tool = &"lute" if is_lute else &""
			rate *= 1.5
		elif _is_clapping():
			pose = &"idle"
			tool = &""
			rate *= 1.4
		elif _is_dancing():
			pose = &"sing"
			tool = &""
			rate *= 1.6
		else:
			pose = &"eat"
			tool = &"mug"
			rate *= 0.6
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
		if pose == &"sit" and _sim.neighbors.is_standing(villager):
			pose = &"idle"
		if _mood == Neighbors.Mood.TALKING and Look.painted:
			_talk(Bubble.FIRESIDE, delta)
	elif villager.task == Villager.Task.BUILD:
		pose = &"chop"
		tool = &"axe"
	elif villager.task == Villager.Task.DIG:
		pose = &"chop"
		tool = &"pick"
	elif stand:
		# ในลานโรงและตลาด (T169) คนขายเรียกลูกค้าเป็นพักๆ
		var is_calling := stand.work == Yards.Work.SELL and fmod(villager.work_left + villager.id * 2.3, 8.0) < 3.0
		pose = YARD_POSES.get(stand.work, &"idle") if villager.task == Villager.Task.TEND else &"sing" if is_calling else &"idle"
		tool = YARD_TOOLS.get(stand.work, &"")
		rate *= 0.8
	elif villager.task == Villager.Task.GARDEN:
		pose = &"work"
		tool = &"rake"
		rate *= 0.7
	elif villager.task in [Villager.Task.FISH, Villager.Task.SIT, Villager.Task.LOAF]:
		pose = &"sit"
		tool = &""
	elif villager.task == Villager.Task.DRAW_WATER:
		pose = &"work"
		tool = &""
		rate *= 0.8
	elif villager.task == Villager.Task.FIGHT:
		pose = fight_pose
		rate *= 1.25
	elif villager.task == Villager.Task.DUEL or (_sim.duels.state == Duels.State.BOWING and _sim.duels.foe_of(villager)):
		# จบแล้วคนชนะโบกมือ คนแพ้ยืนรับ
		var is_over := _sim.duels.state == Duels.State.BOWING
		pose = fight_pose if not is_over else &"sing" if _sim.duels.is_winner(villager) else &"idle"
		rate *= 1.0 if is_over else 1.15
	elif villager.task == Villager.Task.CHEER:
		# โห่เชียร์เป็นพักๆ ไม่พร้อมกัน
		var is_loud := _sim.duels.state != Duels.State.GATHERING and fmod(_sim.ticks * Simulation.STEP + villager.id * 1.7, 5.0) < 3.0
		pose = &"sing" if is_loud else &"idle"
		tool = &""
		rate *= 1.3
	elif villager.task == Villager.Task.STUDY and villager.craze != Obsession.Craze.BLADE:
		pose = &"chop" if villager.craze == Obsession.Craze.FORGE else &"work"
		tool = &"pick" if villager.craze == Obsession.Craze.FORGE else &""
	elif villager.task in [Villager.Task.TRAIN, Villager.Task.LEARN, Villager.Task.STUDY]:
		pose = fight_pose
		rate *= 0.65 if villager.task == Villager.Task.LEARN else 0.9
	elif villager.task == Villager.Task.TEACH:
		# อธิบายสลับกับทำให้ดู
		pose = fight_pose if fmod(villager.work_left, 7.0) > 4.0 else &"sing"
	elif villager.task == Villager.Task.DOWN:
		pose = &"idle"
		tool = &""
		if not Look.painted:
			_model.rotation.x = -PI * 0.5
	elif villager.task in [Villager.Task.SLEEP, Villager.Task.RECOVER, Villager.Task.HIDE]:
		pose = &"walk" if villager.indoors else &"sit"
		tool = &""
	if Look.painted and villager.task in Bonds.HOBBIES + Bonds.JOBS and _has_partner():
		_talk(Bubble.ROAD, delta * CHAT_SHARE)
	if villager.task in [Villager.Task.CARRY, Villager.Task.FLEE, Villager.Task.GO_TO_WATER, Villager.Task.BRING_WATER]:
		tool = &""
	_show_health()
	_carry_gear()
	if villager.task == Villager.Task.WATCH:
		tool = &""
	_hold(tool)
	if pose != _pose:
		_pose = pose
		_stretch_speed = -2.4
		_player.play(pose, 0.15)
		# เริ่มไม่พร้อมกัน คนที่อยู่ใกล้กันจะได้ไม่ขยับเป็นจังหวะเดียว
		_player.seek(fposmod(villager.id * 0.37, _player.current_animation_length), true)
	if delta > 0.0:
		var before := _player.current_animation_position
		_player.advance(delta * rate)
		if STRIKE_AT.has(pose):
			var hit := STRIKE_AT[pose] * _player.current_animation_length
			var after := _player.current_animation_position
			if (before < hit and after >= hit) or (after < before and (before < hit or after >= hit)):
				if pose != &"eat" or tool == &"mug":
					var sound := &"water" if villager.task == Villager.Task.DRAW_WATER else &"loom" if villager.task == Villager.Task.CRAFT and villager.work_kind != Goods.Kind.TOOLS else tool
					struck.emit(sound, position)
	if Look.painted:
		_bounce(delta)
	_play_along(delta)
	if villager.task == Villager.Task.CELEBRATE:
		_dance(place, delta)
	elif step.length_squared() > 0.0001:
		_face(atan2(step.x, step.y), turn)
	elif stand:
		_face(atan2(stand.looks_at.x - place.x, stand.looks_at.y - place.y), turn)
	elif yard:
		var look := Vector2(yard.cell) - place
		_face(atan2(look.x, look.y), turn)
	elif villager.task in Duels.TASKS or _sim.duels.foe_of(villager):
		var other := _sim.duels.foe_of(villager)
		var toward := (other.position if other else _sim.duels.middle()) - place
		_face(atan2(toward.x, toward.y), minf(turn * 1.4, 1.0))
	elif villager.target and _sim.raids.foe(villager.target):
		var enemy := _sim.raids.foe(villager.target).position - place
		_face(atan2(enemy.x, enemy.y), minf(turn * 1.4, 1.0))
	elif villager.task == Villager.Task.FISH or (villager.task == Villager.Task.GATHER and villager.work_kind == Goods.Kind.FISH):
		var water := Leisure.water_beside(_sim.town, villager.cell())
		if water != Vector2i.ZERO:
			_face(atan2(water.x, water.y), turn)
	elif villager.task == Villager.Task.GATHER and villager.work_cell != villager.cell():
		# เมืองแบบ SimpleTown ยืนข้างต้นไม้หรือหิน (PlotCrew)
		var toward := Vector2(villager.work_cell) - place
		_face(atan2(toward.x, toward.y), turn)
	elif villager.task == Villager.Task.DIG:
		var toward := Vector2(_sim.groundwork.cell_of(villager)) - place
		_face(atan2(toward.x, toward.y), turn)
	elif villager.task == Villager.Task.DRAW_WATER:
		var toward := _sim.water.looks_at(villager.work_cell) - place
		_face(atan2(toward.x, toward.y), turn)
	elif villager.task in SEATED and _sim.town.is_bench(villager.cell()):
		_face(_sim.town.bench_yaw(villager.cell()), turn)
	elif villager.task in [Villager.Task.BUILD, Villager.Task.GARDEN, Villager.Task.TRAIN, Villager.Task.TEACH, Villager.Task.LEARN, Villager.Task.STUDY, Villager.Task.CRAFT, Villager.Task.DRINK, Villager.Task.SHOP, Villager.Task.SIT] and _sim.town.buildings.has(villager.work_building):
		var toward := _sim.town.buildings[villager.work_building].middle() - place
		_face(atan2(toward.x, toward.y), turn)
	elif _pot and _pot.visible and _sim.town.buildings.has(villager.work_building):
		# หันออกถนน หม้อจะได้ไม่จมเข้าไปในผนัง
		var outside := place - _sim.town.buildings[villager.work_building].middle()
		_face(atan2(outside.x, outside.y), turn)
	elif villager.indoors:
		var inside := _into_home()
		_face(atan2(inside.x, inside.y), turn)
	_load.visible = villager.carried > 0 and villager.task != Villager.Task.COOK
	if _load.visible:
		(_load.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = (SACK_COLORS if Look.painted else LOAD_COLORS)[villager.carried_kind]


func _carry_gear() -> void:
	var is_fishing := villager.task == Villager.Task.FISH or (villager.task == Villager.Task.GATHER and villager.work_kind == Goods.Kind.FISH)
	var is_lit := _needs_lantern()
	if is_lit and _lantern == null:
		_lantern = _create_lantern()
		_lantern.position = LANTERN_PLACE
		add_child(_lantern)
	if is_fishing and _rod == null:
		_rod = _create_rod()
		add_child(_rod)
	if villager.task in Water.TASKS and _yoke == null:
		_yoke = _create_yoke()
		add_child(_yoke)
	if _yoke:
		_yoke.visible = villager.task in Water.TASKS
		if _yoke.visible:
			_swing_yoke()
	if _lantern:
		_lantern.visible = is_lit
		# คนที่แค่เดินผ่านไม่ใช้ดวงไฟจริง เก็บไว้ให้ยามกับคนกะดึก
		_lantern.get_child(-1).visible = villager.task == Villager.Task.WATCH or villager.shift != Villager.Shift.DAY
	var is_brewing := _sim.potions.enabled and Potions.is_brewing(villager)
	if is_brewing and _pot == null:
		_pot = BrewPot.new()
		_pot.position.z = POT_AWAY
		add_child(_pot)
	if _pot and _pot.visible != is_brewing:
		_pot.set_burning(is_brewing)
	if is_brewing:
		_pot.show_brew(World3DView.POTION_COLORS[_sim.potions.in_pot()])
	var is_open := Shifts.is_keeping(villager) and not villager.is_walking() or is_brewing
	var glows := (is_lit or is_open) and Rest.is_late(_sim.hour())
	if glows and _glow == null:
		_glow = NightGlow.new()
		add_child(_glow)
	if _glow:
		_glow.visible = glows
		if glows:
			_glow.fit(TAVERN_GLOW if is_open else LANTERN_GLOW)
	if _rod:
		_rod.visible = is_fishing


## ยาม และคนกะดึกหรือกะเช้ามืดที่อยู่ข้างนอกตอนกลางคืน คนเฝ้าโรงเตี๊ยมถือพิณแทน
func _needs_lantern() -> bool:
	if villager.task == Villager.Task.WATCH:
		return true
	if villager.shift == Villager.Shift.DAY and villager.task != Villager.Task.GO_TO_TAVERN or villager.indoors or not Rest.is_late(_sim.hour()):
		return false
	return villager.task not in Battle.TASKS and villager.task not in Water.TASKS and villager.task != Villager.Task.DUEL and villager.task not in [Villager.Task.SLEEP, Villager.Task.DRINK] and (villager.task != Villager.Task.PERFORM or villager.is_walking())


## ถังแกว่งตามก้าว ตอนตักน้ำถังวางอยู่ที่พื้นข้างหน้า และมีน้ำเมื่อหาบกลับ
func _swing_yoke() -> void:
	var is_drawing := villager.task == Villager.Task.DRAW_WATER
	_yoke.get_child(0).visible = not is_drawing
	var beat := _player.current_animation_position / _player.current_animation_length * TAU if _pose == &"walk" else 0.0
	_yoke.position.y = absf(sin(beat)) * 0.045
	for side in 2:
		var hung: Node3D = _yoke.get_child(1 + side)
		var way := side * 2.0 - 1.0
		hung.position = Vector3(way * 0.24, ROPE + 0.16, 0.34) if is_drawing else Vector3(way * YOKE_REACH, YOKE_HIGH, 0.0)
		hung.rotation = Vector3(sin(beat + side) * 0.20, 0.0, 0.0) if _pose == &"walk" else Vector3.ZERO
		hung.get_child(0).visible = not is_drawing
		hung.get_child(2).visible = villager.task == Villager.Task.BRING_WATER or (is_drawing and villager.work_left < Water.DRAW_SECONDS * (0.66 - side * 0.4))
		hung.get_child(3).visible = not hung.get_child(2).visible


## ไม่ตั้งค่าซ้ำเมื่อหันตรงแล้ว
func _face(angle: float, weight: float) -> void:
	if absf(angle_difference(rotation.y, angle)) > 0.0005:
		rotation.y = lerp_angle(rotation.y, angle, weight)


## สลับเต้นกับดื่ม แต่ละคนไม่พร้อมกัน
func _is_dancing() -> bool:
	return fmod(villager.work_left + villager.id * 1.7, 11.0) > 3.5


## บางคนยืนปรบมือแทนการเต้น
func _is_clapping() -> bool:
	return villager.id % 4 == 1 and _is_dancing()


## คนในวงถือเครื่องของตัวเอง คนดูบางคนปรบมือ ทั้งหมดตรงจังหวะเพลงที่ได้ยิน
func _play_along(delta: float) -> void:
	var part := _sim.festival.instrument(villager) if villager.task == Villager.Task.CELEBRATE else -1
	if _band and _band.part != part:
		_band.remove()
		_band = null
	if part >= 0:
		if _band == null and _skin:
			_band = Band.new(part, _model, _skin)
		if _band and delta > 0.0:
			_band.play(FestivalView.half_beats)
	elif villager.task == Villager.Task.CELEBRATE and _is_clapping() and delta > 0.0:
		Band.clap(_model.find_child("Skeleton3D") as Skeleton3D, FestivalView.half_beats)


## หันหาเสา โยกและกระโดดตามจังหวะ แล้วหมุนตัวเป็นครั้งคราว
func _dance(place: Vector2, delta: float) -> void:
	var toward := Vector2(_sim.festival.pole) - place
	_beat += delta
	if _sim.festival.is_musician(villager):
		# วงยืนหลังชนกันรอบเสา หันออกหาคนดู โยกตัวเบาๆ ตามจังหวะ
		rotation.y = lerp_angle(rotation.y, atan2(-toward.x, -toward.y), 1.0 - exp(-TURN_SPEED * delta))
		_model.rotation.z = sin(FestivalView.half_beats * PI * 0.25) * 0.07
		_model.position.y += absf(sin(FestivalView.half_beats * PI * 0.5)) * 0.03
		return
	if _is_clapping() or not _is_dancing():
		rotation.y = lerp_angle(rotation.y, atan2(toward.x, toward.y), 1.0 - exp(-TURN_SPEED * delta))
		return
	var beat := (_beat + villager.id * 0.31) * DANCE_BEATS
	var bar := fposmod(beat, 8.0)
	var spin := smoothstep(6.0, 8.0, bar) * TAU * (1.0 if villager.id % 2 else -1.0)
	rotation.y = atan2(toward.x, toward.y) + sin(beat * PI * 0.5) * 0.45 + spin
	_model.position.y += absf(sin(beat * PI)) * 0.13
	_model.rotation.z = sin(beat * PI) * 0.10


static func _create_lantern() -> Node3D:
	var lantern := Node3D.new()
	var glass := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.09, 0.13, 0.09)
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("8a6a3c")
	glow.emission_enabled = true
	glow.emission = Color("ffb861")
	glow.emission_energy_multiplier = 0.8
	box.material = glow
	glass.mesh = box
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(glass)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("3a3634")
	for y: float in [-0.075, 0.075]:
		var cap := MeshInstance3D.new()
		var plate := BoxMesh.new()
		plate.size = Vector3(0.12, 0.025, 0.12)
		plate.material = iron
		cap.mesh = plate
		cap.position.y = y
		lantern.add_child(cap)
	var handle := MeshInstance3D.new()
	var rod := BoxMesh.new()
	rod.size = Vector3(0.015, 0.12, 0.015)
	rod.material = iron
	handle.mesh = rod
	handle.position.y = 0.13
	lantern.add_child(handle)
	var light := OmniLight3D.new()
	light.light_color = Color("ffb868")
	light.light_energy = 1.6
	light.omni_range = 4.5
	light.position.y = 0.5
	lantern.add_child(light)
	return lantern


## นอนพาดอยู่เหนือไหล่ของคนที่หาม
func _show_carried(fraction: float) -> void:
	if _model == null:
		return
	visible = true
	var helper := _sim.battle.villager(villager.partner)
	var place := helper.previous_position.lerp(helper.position, fraction) if helper else villager.position
	position = Grid3D.stand(place)
	if helper and helper.is_walking():
		var step := helper.position - helper.previous_position
		rotation.y = atan2(step.x, step.y) + PI * 0.5
	_model.rotation = Vector3(-PI * 0.5, 0, 0)
	_model.position = Vector3(0, 1.42, 0.55)
	_show_health()
	_bar.hide()


## แถบเลือดตอนสู้หรือเจ็บ เสียงเรียกตอนล้ม และร่องรอยบนตัว
func _show_health() -> void:
	_call.show_for(villager)
	if villager.task == Villager.Task.DOWN and villager.partner == 0:
		_bar.show_part(villager.down_time / _sim.battle.rescue_time(), HealthBar.HELP)
	elif villager.task == Villager.Task.DUEL:
		_bar.show_part(_sim.duels.stamina_of(villager), HealthBar.PEOPLE)
	elif villager.health < 0.995 and villager.task == Villager.Task.FIGHT or villager.health < Battle.FIT and not villager.indoors:
		_bar.show_part(villager.health, HealthBar.PEOPLE)
	else:
		_bar.hide()
	if _skin and absf(villager.health - 1.0 + _shown_hurt) > 0.02:
		_shown_hurt = 1.0 - villager.health
		_skin.set_shader_parameter(&"hurt", _shown_hurt)
	if _bandage:
		_bandage.visible = villager.health < Battle.HEALED and villager.task not in [Villager.Task.FIGHT, Villager.Task.DOWN]


## ป้ายชื่อ (NameTags) อยู่สูงเท่านี้ พ้นแถบเลือดและไอคอนความรู้สึก
func tag_height() -> float:
	return 1.88 if _bar.visible else 1.62 if is_instance_valid(_emote) else 1.3 if villager.hero != -1 else 1.18


## ชื่อท่าลอยขึ้นจากหัว
func shout(text: String, color := Color.TRANSPARENT) -> void:
	var label := _create_call()
	label.text = text
	label.font_size = 24
	label.modulate = color if color.a > 0.0 else SkillEffect.COLORS[villager.hero].lightened(0.35)
	label.position.y = HERO_HEIGHT + 0.25
	add_child(label)
	label.show()
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", HERO_HEIGHT + 0.85, 1.1).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.35).set_delay(0.75)
	tween.tween_callback(label.queue_free)
	_stretch_speed = 4.0


func be_hit() -> void:
	_stretch_speed = -5.0
	_call.be_hit()


static func _create_call() -> Label3D:
	var label := Label3D.new()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = true
	label.pixel_size = 0.0011
	label.font_size = 26
	label.outline_size = 9
	# อยู่หน้าแถบเลือดเสมอ
	label.render_priority = 3
	label.outline_render_priority = 2
	label.modulate = Color("ffd24a")
	label.hide()
	return label


## คันเบ็ดเอียงออกไปข้างหน้า สายห้อยลงน้ำ และทุ่นลอย
## ลูกแรกคือไม้คาน อีกสองลูกคือถัง: เชือก ตัวถัง ผิวน้ำ ก้นถังเปล่า และห่วงรัด จุดหมุนอยู่ที่ปลายคาน
static func _create_yoke() -> Node3D:
	var yoke := Node3D.new()
	var paint := func(color: Color) -> StandardMaterial3D:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		return material
	var pole := CylinderMesh.new()
	pole.top_radius = 0.026
	pole.bottom_radius = 0.026
	pole.height = YOKE_REACH * 2.0 + 0.08
	pole.radial_segments = 6
	pole.rings = 0
	pole.material = paint.call(Color("8a6238"))
	var bar := MeshInstance3D.new()
	bar.mesh = pole
	bar.position.y = YOKE_HIGH
	bar.rotation.z = PI / 2.0
	yoke.add_child(bar)
	var rope := CylinderMesh.new()
	rope.top_radius = 0.008
	rope.bottom_radius = 0.008
	rope.height = ROPE
	rope.radial_segments = 4
	rope.rings = 0
	rope.material = paint.call(Color("d8c49a"))
	var pail := CylinderMesh.new()
	pail.top_radius = 0.125
	pail.bottom_radius = 0.095
	pail.height = 0.16
	pail.radial_segments = 14
	pail.rings = 0
	pail.material = paint.call(Color("9a6a40"))
	var top := CylinderMesh.new()
	top.top_radius = 0.108
	top.bottom_radius = 0.108
	top.height = 0.012
	top.radial_segments = 14
	top.rings = 0
	top.material = paint.call(Color("6fc4e2"))
	var hollow := top.duplicate() as CylinderMesh
	hollow.material = paint.call(Color("3a2820"))
	var hoop := CylinderMesh.new()
	hoop.top_radius = 0.124
	hoop.bottom_radius = 0.119
	hoop.height = 0.028
	hoop.radial_segments = 14
	hoop.rings = 0
	hoop.material = paint.call(Color("5f666e"))
	for side in 2:
		var hung := Node3D.new()
		for part: Array in [[rope, -ROPE / 2.0], [pail, -ROPE - 0.08], [top, -ROPE + 0.002], [hollow, -ROPE + 0.002], [hoop, -ROPE - 0.055]]:
			var piece := MeshInstance3D.new()
			piece.mesh = part[0]
			piece.position.y = part[1]
			hung.add_child(piece)
		yoke.add_child(hung)
	return yoke


static func _create_rod() -> Node3D:
	var rod := Node3D.new()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("7a5636")
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color("efe8d8")
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("d8584a")
	var tip := Vector3(0.05, 0.95, 1.45)
	for part: Array in [[Vector3(0.05, 0.42, 0.22), tip, 0.026, wood], [tip, Vector3(0.05, -0.30, 1.75), 0.008, pale]]:
		var stick := MeshInstance3D.new()
		var shape := CylinderMesh.new()
		shape.top_radius = part[2]
		shape.bottom_radius = part[2]
		shape.height = (part[1] - part[0]).length()
		shape.radial_segments = 5
		shape.rings = 0
		shape.material = part[3]
		stick.mesh = shape
		stick.position = (part[0] + part[1]) / 2.0
		stick.quaternion = Quaternion(Vector3.UP, (part[1] - part[0]).normalized())
		stick.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rod.add_child(stick)
	var float_ball := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.05
	ball.height = 0.1
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = red
	float_ball.mesh = ball
	float_ball.position = Vector3(0.05, -0.34, 1.75)
	rod.add_child(float_ball)
	return rod


## มีรูปเหนือหัวได้ทีละรูป เรื่องใหม่แทนเรื่องเก่า
func feel(kind: Memories.Kind) -> void:
	if is_instance_valid(_emote):
		_emote.queue_free()
	_emote = Emote.new(kind)
	add_child(_emote)


## คุยกันอยู่ก็มีลูกโป่งรูปขึ้นเป็นระยะ delta คือเวลาในเกม
func _talk(topics: Array[Texture2D], delta: float) -> void:
	_until_talk -= delta
	if _until_talk > 0.0 or is_instance_valid(_emote):
		return
	_until_talk = randf_range(TALK_EVERY.x, TALK_EVERY.y)
	_topic += 1
	add_child(Bubble.new(Bubble.pick(topics, villager.id, _topic)))


## ทำอยู่ข้างคนอื่นที่ทำอย่างเดียวกัน ถามเกมนานๆ ครั้งพอ
func _has_partner() -> bool:
	if _sim.ticks / PARTNER_TICKS != _partner_tick:
		_partner_tick = _sim.ticks / PARTNER_TICKS
		_partnered = _sim.bonds.partner_of(villager) != null
	return _partnered


func _hold(tool: StringName) -> void:
	if tool == _tool:
		return
	if _tool and _tools[_tool]:
		_tools[_tool].visible = false
	_tool = tool
	if tool and _tools[tool]:
		_tools[tool].visible = true


## จากช่องหน้าบ้านเข้าไปในตัวบ้าน หนึ่งช่องพอดี
func _into_home() -> Vector2:
	var home := _sim.town.buildings[villager.home]
	if home.is_free:
		return (home.middle() - villager.position).limit_length(1.0)
	var rect := home.footprint()
	return Vector2(villager.cell().clamp(rect.position, rect.end - Vector2i.ONE) - villager.cell())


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
