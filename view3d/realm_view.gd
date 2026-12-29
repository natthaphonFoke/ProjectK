class_name RealmView
extends SubViewportContainer
## โต๊ะแผนที่จำลองในหน้าต่างแผนที่โลก วาดเฉพาะตอนเปิดดู

signal site_chosen(site: int)
signal fight_chosen(trip: Trip)

const MODELS := preload("res://assets/models/realm.glb")
## พื้นหลังสีเดียวกับหน้าต่าง โต๊ะแผนที่จึงเหมือนวางอยู่บนแผ่นขาว
const BACK := Color("fcfcfb")
## แกนกังหันลมของทุ่งรวง ตามที่ realm.py พิมพ์ไว้
const WHEEL := Vector3(-3.15, 1.129, 5.79)
const CAMERA_FROM := Vector3(0.0, 23.4, 16.6)
const CAMERA_AT := Vector3(0.0, 0.0, 0.6)
## มุมตามแนวนอน โต๊ะจึงพอดีความกว้างหน้าต่างเสมอ
const FOV := 50.0
const MARK_SIZE := 1.0
const CLOUD := 62.0
const FLAG_HEIGHT := 0.62
const MANOR_SIZE := 0.24
const CASTLE_SIZE := 0.17
const HALL_AT := Vector2(-0.1, -1.5)
const TOWN_COLORS: Array[Color] = [Color("4f8fb8"), Color("a8588c"), Color("7a7f8c"), Color("d79a3c")]
const TRIP_COLORS: Array[Color] = [Color("f4d06a"), Color("d8483c"), Color("f3ead2")]

var _sim: Simulation
var _screen := SubViewport.new()
var _camera := Camera3D.new()
var _sails: MeshInstance3D
var _land := ShaderMaterial.new()
var _marks: Dictionary[int, Node3D] = {}
var _signs: Array[Button] = []
## เมฆต่อสู้ของกลุ่มที่กำลังสู้ กดเพื่อดู
var _clouds: Dictionary[int, FightCloud] = {}
var _now := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	stretch = true
	_screen.own_world_3d = true
	_screen.msaa_3d = Viewport.MSAA_4X
	_screen.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_screen.handle_input_locally = false
	add_child(_screen)
	_light_up()
	_land.shader = preload("res://view3d/painted/realm.gdshader")
	var scene := MODELS.instantiate()
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		part.material_override = _land
	_screen.add_child(scene)
	_sails = scene.find_child("r_sails")
	_sails.position = WHEEL
	for place in Region.TOWNS:
		_flag(Realm.SITES[place] + Vector2(0.95, -0.35), TOWN_COLORS[place])
		# คฤหาสน์หรือปราสาทตามวัฒนธรรมของเมืองนั้น
		var is_capital := place == Region.CAPITAL
		var hall := BuildingModels.stand(&"h_castle" if is_capital else StringName("rival_%s_manor" % TownPictures.STYLES[Region.CULTURES[place]]))
		hall.scale = Vector3.ONE * (CASTLE_SIZE if is_capital else MANOR_SIZE)
		hall.position = Vector3(Realm.SITES[place].x + HALL_AT.x, 0.1, Realm.SITES[place].y + HALL_AT.y)
		_screen.add_child(hall)
	_flag(Realm.HOME + Vector2(0.55, -0.25), Color("d8483c"))
	for site in range(-1, Region.Place.size()):
		_add_sign(site)


func _light_up() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Daylight.PAINTED_AMBIENT
	environment.ambient_light_energy = 0.6
	var world := WorldEnvironment.new()
	world.environment = environment
	_screen.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 38, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 0.42
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	_screen.add_child(sun)
	# ความคมและสีเดียวกับตัวเกม
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://view3d/painted/finish.gdshader")
	sheet.material = finish
	_screen.add_child(sheet)
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = FOV
	_screen.add_child(_camera)
	_camera.look_at_from_position(CAMERA_FROM, CAMERA_AT)


func _flag(at: Vector2, color: Color) -> Node3D:
	var holder := Node3D.new()
	holder.position = Vector3(at.x, 0.25, at.y)
	_screen.add_child(holder)
	Look.scatter(holder, &"p_flag", [Transform3D(Basis.from_scale(Vector3.ONE * FLAG_HEIGHT), Vector3.ZERO)] as Array[Transform3D],
		[color] as Array[Color], Look.body())
	return holder


## ป้ายชื่อบนแผนที่ กดเพื่อดูรายละเอียด site -1 คือเมืองเรา
func _add_sign(site: int) -> void:
	var sign := Button.new()
	sign.focus_mode = Control.FOCUS_NONE
	sign.add_theme_font_size_override(&"font_size", 14)
	sign.set_meta(&"site", site)
	sign.pressed.connect(func() -> void: site_chosen.emit(site))
	add_child(sign)
	_signs.append(sign)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_now += delta
	_land.set_shader_parameter(&"now", _now)
	_sails.rotation.z = -_now * 0.7
	# กล้องลอยช้าๆ ให้โต๊ะดูมีมิติ
	_camera.look_at_from_position(CAMERA_FROM + Vector3(sin(_now * 0.16) * 0.9, sin(_now * 0.11) * 0.3, 0.0), CAMERA_AT)
	_show_trips()
	for sign in _signs:
		_place_sign(sign)


func _place_sign(sign: Button) -> void:
	var site: int = sign.get_meta(&"site")
	var at := Realm.HOME if site == -1 else Realm.SITES[site]
	sign.text = "เมืองของเรา" if site == -1 else Region.NAMES[site]
	sign.modulate = Color("ffe9a8") if site == -1 else Color.WHITE
	if site != -1 and Region.is_lair(site as Region.Place):
		var is_quiet := _sim.region.is_quiet(site as Region.Place, _sim.ticks)
		sign.modulate = Color("a8d8a0") if is_quiet else Color("ffb0a0")
		if _sim.expeditions.stranded_at(site as Region.Place):
			sign.text += "  รอคนช่วย!"
		elif is_quiet:
			sign.text += "  สงบ"
	elif site != -1:
		if _sim.expeditions.stranded_at(site as Region.Place):
			sign.text += "  รอคนช่วย!"
		else:
			sign.text += "  " + "♥".repeat(_sim.region.level_of(site as Region.Place))
	sign.reset_size()
	var spot := _camera.unproject_position(Vector3(at.x, 0.2, at.y + 1.05)) * size / Vector2(_screen.size)
	sign.position = Vector2(spot.x - sign.size.x / 2.0, spot.y)


## กลุ่มที่เดินทางอยู่ คาราวานเป็นลา กลุ่มอื่นเป็นธง
func _show_trips() -> void:
	var seen: Dictionary[int, bool] = {}
	for trip in _sim.expeditions.trips:
		if trip.state == Trip.State.GATHERING or trip.kind == Trip.Kind.HUNT:
			continue
		seen[trip.id] = true
		if not _marks.has(trip.id):
			_marks[trip.id] = _create_mark(trip)
		var mark := _marks[trip.id]
		var at := Realm.on_road(trip.place, trip.far)
		var ahead := Realm.on_road(trip.place, trip.far + (0.02 if trip.state != Trip.State.RETURNING else -0.02))
		var hop := absf(sin(_now * 6.0)) * 0.07 if trip.state in [Trip.State.GOING, Trip.State.RETURNING] else 0.0
		mark.position = Vector3(at.x, 0.34 + hop, at.y)
		mark.rotation.y = atan2(ahead.x - at.x, ahead.y - at.y)
		mark.visible = trip.state != Trip.State.FIGHTING
		if trip.state == Trip.State.FIGHTING:
			if not _clouds.has(trip.id):
				_clouds[trip.id] = _create_cloud(trip)
			_clouds[trip.id].position = _camera.unproject_position(mark.position + Vector3.UP * 0.3) * size / Vector2(_screen.size) - Vector2.ONE * CLOUD / 2.0
		elif _clouds.has(trip.id):
			_clouds[trip.id].queue_free()
			_clouds.erase(trip.id)
	for id: int in _marks.keys():
		if not seen.has(id):
			_marks[id].queue_free()
			_marks.erase(id)
			if _clouds.has(id):
				_clouds[id].queue_free()
				_clouds.erase(id)


func _create_cloud(trip: Trip) -> FightCloud:
	var cloud := FightCloud.new(CLOUD)
	cloud.size = Vector2(CLOUD, CLOUD)
	cloud.mouse_filter = Control.MOUSE_FILTER_STOP
	cloud.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cloud.tooltip_text = "กำลังสู้กันอยู่ กดเพื่อดูฉากสู้"
	cloud.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			fight_chosen.emit(trip))
	add_child(cloud)
	return cloud


func _create_mark(trip: Trip) -> Node3D:
	if trip.kind == Trip.Kind.TRADE:
		var holder := Node3D.new()
		_screen.add_child(holder)
		Look.scatter(holder, &"p_donkey", [Transform3D(Basis.from_scale(Vector3.ONE * MARK_SIZE), Vector3.ZERO)] as Array[Transform3D],
			[MerchantView.FUR] as Array[Color], Look.body())
		return holder
	var flag := _flag(Vector2.ZERO, TRIP_COLORS[trip.kind])
	flag.scale = Vector3.ONE * 1.6
	return flag
