class_name Daylight
extends Node3D
## ดวงอาทิตย์ ดวงจันทร์ ท้องฟ้า และหมอก ไล่ตามชั่วโมงของวัน

enum Phase { DAY, EVENING, NIGHT }

## ชั่วโมงที่ใช้เมื่อผู้เล่นให้เวลาอยู่กับที่
## กล้องไกลกว่านี้หมอกเริ่มถอย
const FOG_FREE := 60.0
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
const WINTER_LIGHT := Color(0.86, 0.98, 1.22)
const AUTUMN_LIGHT := Color(1.06, 0.97, 0.78)
const STAR_LIGHT := Color("6f8fe0")
const STAR_SKY := Color("2a3a72")
## สีของเงาในแนวภาพวาด (โต๊ะแผนที่ใช้ด้วย)
const PAINTED_AMBIENT := Color("8fbcc4")
## แนวภาพวาด: SHADE คือสีที่เหลืออยู่ในเงา SUNNY คือส่วนที่แดดเติมให้ด้านที่โดนแดด บวกกันแล้วคือสีของด้านนั้น
## (โปรแกรมบวกแสงที่มีเงาบนสีที่ตาเห็น ไม่ใช่ค่าเชิงเส้น) ถอดจากรูปอ้างอิง: พื้นในเงาสว่างราว 60% ของพื้นโดนแดดและอมเขียวน้ำเงิน
const PAINT_HOURS: Array[float] = [0.0, 4.4, 5.2, 6.2, 7.8, 10.5, 15.0, 16.8, 18.2, 19.1, 19.6, 20.6, 24.0]
const SHADE: Array[Color] = [Color(0.34, 0.44, 0.57), Color(0.34, 0.44, 0.57), Color(0.42, 0.46, 0.60), Color(0.54, 0.60, 0.73), Color(0.46, 0.60, 0.69), Color(0.44, 0.61, 0.67),
	Color(0.44, 0.61, 0.67), Color(0.45, 0.58, 0.67), Color(0.56, 0.61, 0.72), Color(0.48, 0.49, 0.64), Color(0.42, 0.45, 0.60), Color(0.34, 0.44, 0.57), Color(0.34, 0.44, 0.57)]
const SUNNY: Array[Color] = [Color(0.17, 0.22, 0.33), Color(0.17, 0.22, 0.33), Color(0, 0, 0), Color(0.80, 0.52, 0.27), Color(0.94, 0.71, 0.40), Color(0.93, 0.74, 0.45),
	Color(0.93, 0.74, 0.45), Color(1.0, 0.75, 0.36), Color(0.94, 0.56, 0.17), Color(0.62, 0.32, 0.12), Color(0, 0, 0), Color(0.17, 0.22, 0.33), Color(0.17, 0.22, 0.33)]
## ทิศและความสูงของดวงอาทิตย์ แดดเฉียงข้างกล้องเกือบทั้งวัน เงาจึงทอดให้เห็น ไม่ซ่อนอยู่หลังของ
const WAY_HOURS: Array[float] = [SUNRISE, 8.0, 12.0, 16.0, SUNSET]
const WAYS: Array[float] = [62.0, 8.0, -46.0, -78.0, -112.0]
const HIGHEST := 47.0
const LOWEST := 9.0
## เมฆลอยเร็วเท่านี้ (หน่วยต่อวินาที)
const CLOUD_SPEED := 0.55

var hour := 12.0
var lamp_power := 0.0
## 0 คืนปกติ 1 คืนฝนดาวตก ฟ้าสว่างและน้ำเงินกว่า
var stars := 0.0
var _sun := DirectionalLight3D.new()
var air := Environment.new()


func _ready() -> void:
	_sun.shadow_enabled = true
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.shadow_blur = 1.2
	_sun.shadow_normal_bias = 1.5
	add_child(_sun)
	if Look.painted:
		_sun.shadow_blur = 2.4
		_sun.shadow_normal_bias = 2.6
		RenderingServer.global_shader_parameter_set(&"cloud_map", GroundView.create_noise())
	air.background_mode = Environment.BG_COLOR
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.fog_enabled = Mist.is_on
	air.fog_mode = Environment.FOG_MODE_DEPTH
	air.fog_depth_begin = 80.0 if Look.painted else 90.0
	air.fog_depth_end = 380.0 if Look.painted else 320.0
	air.fog_density = 1.0
	var world := WorldEnvironment.new()
	world.environment = air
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
	RenderingServer.global_shader_parameter_set(&"sun_way", _sun.basis.z)
	air.ambient_light_color = AMBIENT[next - 1].lerp(AMBIENT[next], part)
	air.ambient_light_energy = lerpf(AMBIENT_POWER[next - 1], AMBIENT_POWER[next], part)
	air.background_color = SKY[next - 1].lerp(SKY[next], part)
	air.fog_light_color = air.background_color
	if Look.painted:
		var to := 1
		while PAINT_HOURS[to] < hour:
			to += 1
		var way := inverse_lerp(PAINT_HOURS[to - 1], PAINT_HOURS[to], hour)
		var is_day := hour > SUNRISE and hour < SUNSET
		_sun.light_color = SUNNY[to - 1].lerp(SUNNY[to], way)
		_sun.light_energy = 1.0
		if is_day:
			_sun.light_color *= Color.WHITE.lerp(AUTUMN_LIGHT, Look.season.z).lerp(WINTER_LIGHT, Look.season.w)
		air.ambient_light_color = SHADE[to - 1].lerp(SHADE[to], way)
		air.ambient_light_energy = 1.0
		air.background_color = air.background_color.lerp(WINTER_SKY, Look.season.w * 0.65 * float(is_day))
		air.fog_light_color = air.background_color
	if stars > 0.0:
		_sun.light_energy *= 1.0 + 0.55 * stars
		air.ambient_light_color = air.ambient_light_color.lerp(STAR_LIGHT, 0.35 * stars)
		air.ambient_light_energy *= 1.0 + 0.18 * stars
		air.background_color = air.background_color.lerp(STAR_SKY, 0.5 * stars)
		air.fog_light_color = air.background_color
	lamp_power = lerpf(LAMP_POWER[next - 1], LAMP_POWER[next], part)
	BuildingModels.set_glow(lerpf(WINDOW_GLOW[next - 1], WINDOW_GLOW[next], part))


## ดวงอาทิตย์เคลื่อนจากตะวันออกไปตะวันตก สลับกับดวงจันทร์ตอนที่แสงเป็นศูนย์พอดีจึงไม่เห็นเงากระโดด
func _light_angle() -> Vector3:
	if hour <= SUNRISE or hour >= SUNSET:
		return MOON_ANGLE
	var passed := inverse_lerp(SUNRISE, SUNSET, hour)
	var next := 1
	while WAY_HOURS[next] < hour:
		next += 1
	var way := lerpf(WAYS[next - 1], WAYS[next], inverse_lerp(WAY_HOURS[next - 1], WAY_HOURS[next], hour))
	return Vector3(-LOWEST - (HIGHEST - LOWEST) * sin(PI * passed), way, 0)


## ไอแดดที่ลอยเข้ามาจากขอบจอฝั่งดวงอาทิตย์ xy ทิศบนจอ z แรงแค่ไหน เช้าเย็นแรงกว่าเที่ยง กลางคืนไม่มี
func haze_on(camera: Camera3D) -> Vector3:
	var way := camera.global_basis.inverse() * _sun.basis.z
	var power := 0.0
	if hour > SUNRISE and hour < SUNSET:
		var low := 1.0 - clampf((_sun.basis.z.y - 0.15) / 0.55, 0.0, 1.0)
		power = lerpf(0.16, 0.42, low) * smoothstep(0.0, 1.0, minf(hour - SUNRISE, SUNSET - hour))
	return Vector3(way.x, -way.y, 0.0).normalized() + Vector3(0, 0, power)


## เมฆลอยตามลม day คือวันที่ของเกม ส่วนใหญ่ฟ้าโปร่งมีเมฆประปราย ครึ้มราวหนึ่งในเก้าวัน
func drift_clouds(now: float, day: float) -> void:
	var here := floori(day)
	var cover := lerpf(cover_on(here), cover_on(here + 1), smoothstep(0.7, 1.0, day - here))
	var along := Vector2(Look.WIND.x, Look.WIND.z) * now * CLOUD_SPEED
	RenderingServer.global_shader_parameter_set(&"clouds", Vector3(along.x, along.y, cover))


static func cover_on(day: int) -> float:
	var luck := fposmod(day * 0.618034 + 0.5, 1.0)
	return 0.85 if luck > 0.89 else 0.12 + 0.36 * luck


## เงาละเอียดเฉพาะระยะที่กล้องเห็น ซูมเข้าเงาจึงคมขึ้น
func follow(camera_distance: float) -> void:
	_sun.directional_shadow_max_distance = clampf(camera_distance * 2.4, 40.0, 220.0)
	# ซูมออกไกลแล้วหมอกถอยตาม ไม่บังกลางจอ
	var back := maxf(0.0, camera_distance - FOG_FREE)
	air.fog_depth_begin = (80.0 if Look.painted else 90.0) + back * 1.5
	air.fog_depth_end = (380.0 if Look.painted else 320.0) + back * 1.5
