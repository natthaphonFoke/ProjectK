class_name Daylight
extends Node3D
## ดวงอาทิตย์ ดวงจันทร์ ท้องฟ้า และหมอก ไล่ตามชั่วโมงของวัน

enum Phase { DAY, EVENING, NIGHT }

## ชั่วโมงที่ใช้เมื่อผู้เล่นให้เวลาอยู่กับที่
const PHASE_HOURS: Array[float] = [12.0, 18.0, 23.0]
const SUNRISE := 5.2
const SUNSET := 19.6
const MOON_ANGLE := Vector3(-50, 30, 0)
## ค่าที่ชั่วโมงต่างๆ ระหว่างนั้นไล่สีให้เนียน
const HOURS: Array[float] = [0.0, 4.4, 5.2, 6.2, 7.8, 16.0, 18.0, 19.1, 19.6, 20.6, 24.0]
const SUN_COLORS: Array[Color] = [Color("7f9be0"), Color("7f9be0"), Color("d59a94"), Color("ffc08c"), Color("fff0d2"),
	Color("fff0d2"), Color("ffc88a"), Color("ffa878"), Color("b08cb0"), Color("7f9be0"), Color("7f9be0")]
const SUN_POWER: Array[float] = [0.30, 0.30, 0.0, 0.75, 1.0, 1.0, 1.25, 0.6, 0.0, 0.30, 0.30]
const AMBIENT: Array[Color] = [Color("4a5a94"), Color("4a5a94"), Color("7a76a8"), Color("a8a0c4"), Color("c3d2ec"),
	Color("c3d2ec"), Color("9a92c4"), Color("8078b0"), Color("6468a4"), Color("4a5a94"), Color("4a5a94")]
const AMBIENT_POWER: Array[float] = [0.55, 0.55, 0.6, 0.68, 0.62, 0.62, 0.72, 0.66, 0.6, 0.55, 0.55]
const SKY: Array[Color] = [Color("141b33"), Color("141b33"), Color("6a5f7c"), Color("e2b59a"), Color("a9cfe0"),
	Color("a9cfe0"), Color("e0a582"), Color("a5707c"), Color("4c4668"), Color("141b33"), Color("141b33")]
const WINDOW_GLOW: Array[float] = [1.1, 1.1, 1.0, 0.5, 0.0, 0.0, 0.6, 1.0, 1.1, 1.1, 1.1]
const LAMP_POWER: Array[float] = [1.5, 1.5, 1.1, 0.4, 0.0, 0.0, 0.35, 0.9, 1.2, 1.5, 1.5]

## หน้าหนาวฟ้าซีดและแสงเย็น หน้าใบไม้ร่วงแสงทอง
const WINTER_SKY := Color("cfdbe6")
const WINTER_LIGHT := Color("e3ebf7")
const AUTUMN_LIGHT := Color("ffdcae")
const STAR_LIGHT := Color("6f8fe0")
const STAR_SKY := Color("2a3a72")
## สีของเงาในแนวภาพวาด
const PAINTED_AMBIENT := Color("8fbcc4")

var hour := 12.0
var lamp_power := 0.0
## 0 คืนปกติ 1 คืนฝนดาวตก ฟ้าสว่างและน้ำเงินกว่า
var stars := 0.0
var _sun := DirectionalLight3D.new()
var _environment := Environment.new()


func _ready() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.shadow_blur = 1.2
	_sun.shadow_normal_bias = 1.5
	add_child(_sun)
	if Look.painted:
		# เงาบางและอมฟ้า หมอกอยู่ไกลสุดขอบภาพเท่านั้น
		_sun.shadow_opacity = 0.60
		_sun.shadow_blur = 3.0
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 80.0 if Look.painted else 90.0
	_environment.fog_depth_end = 380.0 if Look.painted else 320.0
	_environment.fog_density = 1.0
	var world := WorldEnvironment.new()
	world.environment = _environment
	add_child(world)
	set_hour(PHASE_HOURS[Phase.DAY])


func set_hour(value: float) -> void:
	hour = value
	var next := 1
	while HOURS[next] < hour:
		next += 1
	var part := inverse_lerp(HOURS[next - 1], HOURS[next], hour)
	_sun.light_color = SUN_COLORS[next - 1].lerp(SUN_COLORS[next], part)
	_sun.light_energy = lerpf(SUN_POWER[next - 1], SUN_POWER[next], part)
	_sun.rotation_degrees = _light_angle()
	_environment.ambient_light_color = AMBIENT[next - 1].lerp(AMBIENT[next], part)
	_environment.ambient_light_energy = lerpf(AMBIENT_POWER[next - 1], AMBIENT_POWER[next], part)
	_environment.background_color = SKY[next - 1].lerp(SKY[next], part)
	_environment.fog_light_color = _environment.background_color
	if Look.painted:
		_environment.ambient_light_color = _environment.ambient_light_color.lerp(PAINTED_AMBIENT, 0.45)
		_environment.ambient_light_energy *= 1.42
	if Look.painted:
		var bright := clampf(_sun.light_energy, 0.0, 1.0) if hour > SUNRISE and hour < SUNSET else 0.0
		_sun.light_color = _sun.light_color.lerp(AUTUMN_LIGHT, Look.season.z * 0.35).lerp(WINTER_LIGHT, Look.season.w * 0.2)
		_sun.light_energy *= 1.0 - 0.24 * Look.season.w
		_environment.background_color = _environment.background_color.lerp(WINTER_SKY, Look.season.w * 0.65 * bright)
		_environment.fog_light_color = _environment.background_color
	if stars > 0.0:
		_sun.light_energy *= 1.0 + 0.55 * stars
		_environment.ambient_light_color = _environment.ambient_light_color.lerp(STAR_LIGHT, 0.35 * stars)
		_environment.ambient_light_energy *= 1.0 + 0.18 * stars
		_environment.background_color = _environment.background_color.lerp(STAR_SKY, 0.5 * stars)
		_environment.fog_light_color = _environment.background_color
	lamp_power = lerpf(LAMP_POWER[next - 1], LAMP_POWER[next], part)
	BuildingModels.set_glow(lerpf(WINDOW_GLOW[next - 1], WINDOW_GLOW[next], part))


## ดวงอาทิตย์เคลื่อนจากตะวันออกไปตะวันตก สลับกับดวงจันทร์ตอนที่แสงเป็นศูนย์พอดีจึงไม่เห็นเงากระโดด
func _light_angle() -> Vector3:
	if hour <= SUNRISE or hour >= SUNSET:
		return MOON_ANGLE
	var passed := inverse_lerp(SUNRISE, SUNSET, hour)
	return Vector3(-10.0 - 44.0 * sin(PI * passed), lerpf(10.0, -110.0, passed), 0)


## เงาละเอียดเฉพาะระยะที่กล้องเห็น ซูมเข้าเงาจึงคมขึ้น
func follow(camera_distance: float) -> void:
	_sun.directional_shadow_max_distance = clampf(camera_distance * 2.4, 40.0, 170.0)
