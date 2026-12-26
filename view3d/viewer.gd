extends Node3D
## ฉากทดลอง 3D: ดูโมเดลบ้านรอบด้าน ยังไม่ต่อกับตัวเกม
## ลากเมาส์กลางหรือขวา / Q E = หมุน, ลูกกลิ้ง = ซูม, WASD = เลื่อน, T = เปลี่ยนเวลา, Home = มุมเดิม

## ตำแหน่งและขนาด: ปรับขนาดให้ประตูทุกหลังสูงพอดีกับคน
const HOUSES: Dictionary[String, Transform3D] = {
	"stone_cottage": Transform3D(Basis.IDENTITY, Vector3(-17.5, 0, 0)),
	"harbour_house": Transform3D(Basis.IDENTITY, Vector3(-11.8, 0, 0)),
	"townhouse": Transform3D(Basis.IDENTITY, Vector3(-6.4, 0, 0)),
	"town_hall": Transform3D(Basis.IDENTITY * 1.4, Vector3(0, 0, -0.6)),
	"farm_barn": Transform3D(Basis.IDENTITY, Vector3(6.4, 0, 0)),
	"hunter_lodge": Transform3D(Basis.IDENTITY, Vector3(12.4, 0, 0)),
	"inn": Transform3D(Basis.IDENTITY * 1.3, Vector3(-13.0, 0, 10.6)),
	"forest_cottage": Transform3D(Basis.IDENTITY * 1.2, Vector3(-5.0, 0, 10.4)),
	"woodcutter_lodge": Transform3D(Basis.IDENTITY * 0.9, Vector3(1.6, 0, 10.0)),
	"stonecutter": Transform3D(Basis.IDENTITY, Vector3(7.4, 0, 10.0)),
}
const TIMES: Array[String] = ["กลางวัน", "เย็น", "กลางคืน"]

var yaw: float = 35.0
var pitch: float = 32.0
var distance: float = 21.0
var focus: Vector3 = Vector3(0, 1.6, 0)
var time_index: int = 0

var _camera: Camera3D = Camera3D.new()
var _sun: DirectionalLight3D = DirectionalLight3D.new()
var _environment: Environment = Environment.new()
var _lamps: Array[OmniLight3D] = []
var _materials: Array[BaseMaterial3D] = []
## ชาวไร่ที่เดินไปมาบนถนน: ตำแหน่งเริ่ม และทิศ (1 ไปทางขวา, -1 ไปทางซ้าย)
const WALKERS: Array[Vector3] = [Vector3(-14, 1, 4.6), Vector3(-3, -1, 5.4), Vector3(5, 1, 4.8), Vector3(12, -1, 5.5)]
const WALK_SPEED: float = 0.78
const STREET_END: float = 18.0

var _walkers: Array[Node3D] = []
var _label: Label = Label.new()


func _ready() -> void:
	add_child(_camera)
	_camera.fov = 35.0
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 60.0
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.shadow_blur = 1.2
	add_child(_sun)
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	_add_ground(Vector2(80, 80), Color("74934a"), 0.0)
	_add_ground(Vector2(80, 2.4), Color("b59a6e"), 0.01, 5.0)
	for house_name: String in HOUSES:
		var scene: PackedScene = load("res://assets/models/%s.glb" % house_name)
		var house: Node3D = scene.instantiate()
		house.transform = HOUSES[house_name]
		if house.position.z > 4.5:
			house.basis = Basis(Vector3.UP, PI) * house.basis
		add_child(house)
		for node: Node in house.find_children("*", "MeshInstance3D"):
			var material: BaseMaterial3D = (node as MeshInstance3D).mesh.surface_get_material(0)
			_materials.append(material)
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.position = house.position + house.basis * Vector3(0.1, 1.5, 2.7)
		lamp.light_color = Color("ffb35c")
		lamp.omni_range = 4.5
		add_child(lamp)
		_lamps.append(lamp)
	for start: Vector3 in WALKERS:
		_walkers.append(_add_farmer(Vector3(start.x, 0.01, start.z), 90.0 * start.y, "walk", start.x))
	_add_farmer(Vector3(5.2, 0, 2.9), 20.0, "work", 0.0)
	_add_farmer(Vector3(7.6, 0, 3.1), -40.0, "work", 0.7)
	_add_farmer(Vector3(1.0, 0, 3.4), 15.0, "idle", 0.3)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_constant_override("outline_size", 6)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	layer.add_child(_label)
	set_time(0)
	_place_camera()


func set_time(index: int) -> void:
	time_index = index % TIMES.size()
	var sun_colors: Array[Color] = [Color("fff0d2"), Color("ffb27a"), Color("7f9be0")]
	var sun_power: Array[float] = [0.72, 0.75, 0.22]
	var sun_angles: Array[Vector3] = [Vector3(-46, -72, 0), Vector3(-20, -80, 0), Vector3(-50, 30, 0)]
	var ambient: Array[Color] = [Color("c3d2ec"), Color("8f8fc4"), Color("4a5a94")]
	var ambient_power: Array[float] = [0.5, 0.42, 0.5]
	var sky: Array[Color] = [Color("a9cfe8"), Color("e8a878"), Color("141b33")]
	_sun.light_color = sun_colors[time_index]
	_sun.light_energy = sun_power[time_index]
	_sun.rotation_degrees = sun_angles[time_index]
	_environment.ambient_light_color = ambient[time_index]
	_environment.ambient_light_energy = ambient_power[time_index]
	_environment.background_color = sky[time_index]
	for lamp: OmniLight3D in _lamps:
		lamp.light_energy = [0.0, 0.25, 1.3][time_index]
	for material: BaseMaterial3D in _materials:
		material.emission_energy_multiplier = [0.0, 0.7, 1.1][time_index]
	_label.text = "ลากเมาส์ขวา / Q E = หมุน   ลูกกลิ้ง = ซูม   WASD = เลื่อน   Home = มุมเดิม   T = เวลา (%s)" % TIMES[time_index]


func _add_ground(size: Vector2, color: Color, height: float, z: float = 0.0) -> void:
	var mesh: PlaneMesh = PlaneMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 1.0
	mesh.material = material
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = Vector3(0, height, z)
	add_child(node)


func _add_farmer(at: Vector3, turn: float, action: String, offset: float) -> Node3D:
	var farmer: Node3D = (load("res://assets/models/farmer.glb") as PackedScene).instantiate()
	farmer.position = at
	farmer.rotation_degrees.y = turn
	add_child(farmer)
	var player: AnimationPlayer = farmer.find_child("AnimationPlayer")
	player.get_animation(action).loop_mode = Animation.LOOP_LINEAR
	player.play(action)
	player.seek(fposmod(offset, player.current_animation_length), true)
	return farmer


func _place_camera() -> void:
	var turn: Basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	_camera.position = focus + turn * Vector3(0, 0, distance)
	_camera.basis = turn


func _process(delta: float) -> void:
	for walker: Node3D in _walkers:
		walker.position += walker.basis.z * WALK_SPEED * delta
		if absf(walker.position.x) > STREET_END:
			walker.position.x = clampf(walker.position.x, -STREET_END, STREET_END)
			walker.rotation.y += PI
	var spin: float = float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	var move: Vector3 = Vector3(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), 0,
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if spin == 0.0 and move == Vector3.ZERO:
		return
	yaw += spin * 90.0 * delta
	focus += Basis(Vector3.UP, deg_to_rad(yaw)) * move * distance * 0.6 * delta
	focus = focus.clamp(Vector3(-30, 1.6, -30), Vector3(30, 1.6, 30))
	_place_camera()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event
		if motion.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
			yaw -= motion.relative.x * 0.35
			pitch = clampf(pitch + motion.relative.y * 0.25, 8.0, 85.0)
			_place_camera()
	elif event is InputEventMouseButton and event.pressed:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance * 0.9, 5.0)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * 1.1, 45.0)
		_place_camera()
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: InputEventKey = event
		if key.physical_keycode == KEY_T:
			set_time(time_index + 1)
		elif key.physical_keycode == KEY_HOME:
			yaw = 35.0
			pitch = 32.0
			distance = 21.0
			focus = Vector3(0, 1.6, 0)
			_place_camera()
