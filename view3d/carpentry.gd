class_name Carpentry
extends RefCounted
## ต่อของไม้และหินที่รูปร่างตามเส้นที่ผู้เล่นลาก (สะพาน แนวไม้กั้นน้ำ) เป็น mesh เดียว ใช้วัสดุเดียวกับบ้าน (house.gdshader)

## ช่องสีใน house.gdshader
enum Tone { STONE = 3, SLATE = 4, WOOD = 17, DARK = 18, CLOTH = 1 }
const SIDES := 8

var rng := RandomNumberGenerator.new()
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _uvs := PackedVector2Array()
var _marks := PackedVector2Array()
var _tints := PackedColorArray()


func is_empty() -> bool:
	return _points.is_empty()


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_TEX_UV2] = _marks
	arrays[Mesh.ARRAY_COLOR] = _tints
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


func _quad(corners: Array[Vector3], normals: Array[Vector3], lights: Array[float], tone: Tone, mark: float, tint: Color, foot := Color(0, 0, 0, 0)) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_points.append(corners[i])
		_normals.append(normals[i])
		_uvs.append(Vector2((tone + 0.5) / 16.0, lights[i]))
		_marks.append(Vector2(mark, 0.0))
		# มุมแรกกับมุมสุดท้ายคือโคน
		_tints.append(foot if foot.a > 0.0 and (i == 0 or i == 3) else tint)


## กล่องไม้ basis คือแกนขวา บน และหน้า size คือความกว้าง สูง และลึกทั้งชิ้น ล่างสุดไม่มีฝา foot คือสีที่โคนถ้าต่างจากยอด
func box(middle: Vector3, basis: Basis, size: Vector3, tone: Tone, light := 1.0, tint := Color.WHITE, foot := Color(0, 0, 0, 0)) -> void:
	var x := basis.x * size.x / 2.0
	var y := basis.y * size.y / 2.0
	var z := basis.z * size.z / 2.0
	var mark := rng.randf()
	for side: Array in [[z, x, y, 0.86], [x, -z, y, 0.80], [-z, -x, y, 0.74], [-x, z, y, 0.80], [y, x, -z, 1.04]]:
		var out: Vector3 = side[0]
		var across: Vector3 = side[1]
		var up: Vector3 = side[2]
		var shade: float = side[3] * light
		var normal := out.normalized()
		# โคนมืดกว่ายอดนิดหนึ่ง
		_quad([middle + out - across - up, middle + out - across + up, middle + out + across + up, middle + out + across - up],
			[normal, normal, normal, normal], [shade * 0.88, shade, shade, shade * 0.88], tone, mark, tint, foot if up == y else Color(0, 0, 0, 0))


## ไม้กลมจาก a ถึง b ผิวโค้งเรียบ โคนกับปลายหนาไม่เท่ากันได้
func pole(a: Vector3, b: Vector3, thick: float, tone: Tone, light := 1.0, tint := Color.WHITE, end := -1.0) -> void:
	var tip := thick if end < 0.0 else end
	var way := (b - a).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var other := side.cross(way)
	var mark := rng.randf()
	for i in SIDES:
		var from := side * cos(TAU * i / SIDES) + other * sin(TAU * i / SIDES)
		var to := side * cos(TAU * (i + 1) / SIDES) + other * sin(TAU * (i + 1) / SIDES)
		var dim := light * (0.90 + 0.14 * from.y)
		var next := light * (0.90 + 0.14 * to.y)
		_quad([a + from * thick, b + from * tip, b + to * tip, a + to * thick], [from, from, to, to], [dim, dim, next, next], tone, mark, tint)
		_quad([b + from * tip, b, b, b + to * tip], [way, way, way, way], [light * 1.08, light * 1.12, light * 1.12, light * 1.08], tone, mark, tint)
		_quad([a + to * thick, a, a, a + from * thick], [-way, -way, -way, -way], [light, light * 1.05, light * 1.05, light], tone, mark, tint)
