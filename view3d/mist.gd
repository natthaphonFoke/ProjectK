class_name Mist
extends MeshInstance3D
## หมอกบางติดพื้น (painted/mist.gdshader) เช้าหนา กลางวันบาง ใบไม้ร่วงหนากว่าหน้าร้อน

## ปิดไว้ (เจ้าของสั่งให้เอาหมอกออก) รวมหมอกจางไกลๆ ของ Daylight
static var is_on := false

## ชั่วโมง สี และความหนา ระหว่างนั้นไล่ให้เนียน
const HOURS: Array[float] = [0.0, 4.5, 6.2, 8.5, 11.0, 15.5, 18.2, 20.0, 24.0]
const COLORS: Array[Color] = [Color(0.26, 0.37, 0.58), Color(0.46, 0.45, 0.62), Color(0.95, 0.82, 0.74), Color(0.84, 0.94, 0.92), Color(0.78, 0.92, 0.97),
	Color(0.80, 0.93, 0.95), Color(0.95, 0.83, 0.64), Color(0.50, 0.44, 0.60), Color(0.26, 0.37, 0.58)]
const POWER: Array[float] = [0.50, 0.70, 0.82, 0.50, 0.28, 0.28, 0.48, 0.58, 0.50]
## บนบกตอนกลางวัน โดนแดด ในร่ม ในเมือง ถอดจากรูปอ้างอิงแล้วเผื่อขั้นสุดท้ายของภาพ (finish.gdshader)
const SUNNY := Color(0.60, 0.76, 0.46)
const SHADY := Color(0.04, 0.36, 0.29)
const TOWNY := Color(0.76, 0.80, 0.60)
## ทุ่งใบไม้ร่วงอมทอง ทุ่งหิมะขาวอมฟ้า
const FALLEN := Color(0.82, 0.77, 0.50)
const SNOWY := Color(0.87, 0.93, 0.98)
## ความหนาคูณตามฤดู: ใบไม้ผลิ ร้อน ใบไม้ร่วง หิมะ
const SEASONS := Vector4(1.0, 0.80, 1.25, 1.10)

var _material := Look.mist()


func _init() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	mesh = sheet
	# หลังน้ำและควัน ก่อนตัวหนังสือลอย
	_material.render_priority = 1
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	WaterMirror.hide_from(self)


func show_at(hour: float, reach: float) -> void:
	var next := 1
	while HOURS[next] < hour:
		next += 1
	var part := inverse_lerp(HOURS[next - 1], HOURS[next], hour)
	var tint := COLORS[next - 1].lerp(COLORS[next], part)
	# เช้าเย็นและกลางคืนหมอกบนบกเอนตามแสงของชั่วโมงนั้น กลางวันเอนตามสีของฤดู
	var noon := smoothstep(0.0, 0.5, 1.0 - absf(hour - 12.5) / 7.0)
	var snow := Look.season.w
	var fall := Look.season.z
	_tell(&"tint", tint.lerp(SNOWY, snow * noon * 0.8))
	_tell(&"sunny", (tint * Color(0.92, 0.94, 0.86)).lerp(SUNNY.lerp(FALLEN, fall).lerp(SNOWY, snow), noon))
	_tell(&"towny", tint.lerp(TOWNY.lerp(SNOWY, snow), noon))
	_tell(&"shady", (tint * Color(0.42, 0.42, 0.72)).lerp(SHADY.lerp(SNOWY * 0.72, snow), noon))
	_material.set_shader_parameter(&"power", lerpf(POWER[next - 1], POWER[next], part) * Look.season.dot(SEASONS))
	_material.set_shader_parameter(&"clear", noon * 0.72)
	_material.set_shader_parameter(&"reach", reach)


func _tell(what: StringName, color: Color) -> void:
	_material.set_shader_parameter(what, Vector3(color.r, color.g, color.b))
