class_name Daylight
extends Node3D
## ดวงอาทิตย์ ท้องฟ้า และหมอก ตามช่วงเวลาที่เลือก

enum Phase { DAY, EVENING, NIGHT }

const SUN_COLORS: Array[Color] = [Color("fff0d2"), Color("ffb27a"), Color("7f9be0")]
const SUN_POWER: Array[float] = [1.0, 0.95, 0.30]
const SUN_ANGLES: Array[Vector3] = [Vector3(-48, -62, 0), Vector3(-22, -75, 0), Vector3(-50, 30, 0)]
const AMBIENT: Array[Color] = [Color("c3d2ec"), Color("9a92c4"), Color("4a5a94")]
const AMBIENT_POWER: Array[float] = [0.62, 0.55, 0.55]
const SKY: Array[Color] = [Color("a9cfe0"), Color("e0a582"), Color("141b33")]
const WINDOW_GLOW: Array[float] = [0.0, 0.7, 1.1]
const LAMP_POWER: Array[float] = [0.0, 0.4, 1.5]

var time := Phase.DAY
var lamp_power: float:
	get:
		return LAMP_POWER[time]
var _sun := DirectionalLight3D.new()
var _environment := Environment.new()


func _ready() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.shadow_blur = 1.2
	_sun.shadow_normal_bias = 1.5
	add_child(_sun)
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 90.0
	_environment.fog_depth_end = 320.0
	_environment.fog_density = 1.0
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	set_time(Phase.DAY)


func set_time(value: Phase) -> void:
	time = value
	_sun.light_color = SUN_COLORS[time]
	_sun.light_energy = SUN_POWER[time]
	_sun.rotation_degrees = SUN_ANGLES[time]
	_environment.ambient_light_color = AMBIENT[time]
	_environment.ambient_light_energy = AMBIENT_POWER[time]
	_environment.background_color = SKY[time]
	_environment.fog_light_color = SKY[time]
	BuildingModels.set_glow(WINDOW_GLOW[time])


## เงาละเอียดเฉพาะระยะที่กล้องเห็น ซูมเข้าเงาจึงคมขึ้น
func follow(camera_distance: float) -> void:
	_sun.directional_shadow_max_distance = clampf(camera_distance * 2.4, 40.0, 170.0)
