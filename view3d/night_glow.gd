class_name NightGlow
extends MeshInstance3D
## แสงอุ่นรอบคนที่ถือตะเกียงหรือเฝ้าโรงเตี๊ยม
## ไม่ใช่ดวงไฟจริง เพราะตัวแสดงผลแบบ Compatibility รับดวงไฟได้จำกัด เมืองใหญ่จึงส่องไม่ครบทุกคน

const SHADER := preload("res://view3d/painted/night_glow.gdshader")
## แสงแผ่ออกข้างมากกว่าขึ้นข้างบน หลังคาจึงไม่สว่าง
const FLAT := 0.5

static var _paint: ShaderMaterial
static var _box: BoxMesh


func _init() -> void:
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
		# หลังหมอก ไม่อย่างนั้นหมอกจะวาดทับแสง
		_paint.render_priority = 100
		_box = BoxMesh.new()
		_box.size = Vector3.ONE * 2.0
		_box.material = _paint
	mesh = _box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## reach คือแสงไปไกลเท่าใดในแนวราบ หน่วยเป็นเมตร
func fit(reach: float) -> void:
	scale = Vector3(reach, reach * FLAT, reach)
	position.y = 0.4
