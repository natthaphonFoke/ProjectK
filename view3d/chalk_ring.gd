class_name ChalkRing
extends MeshInstance3D
## เส้นขอบแบบวาดด้วยมือรอบอาคารที่ชี้หรือเลือก ลากสองรอบไม่ทับกันสนิท ปลายเส้นเลยมุมไปนิดหนึ่ง

const WIDTH := 0.13
const RISE := 0.07
const STEP := 0.22
## เส้นแกว่งออกจากแนวได้เท่านี้ หน่วยเป็นเมตร
const SWAY := 0.055
const OUTSET := 0.12
## ปลายเส้นเลยมุมออกไป
const PAST := 0.16

var _drawn := PackedVector2Array()


func _enter_tree() -> void:
	WaterMirror.hide_from(self)


func _init(color := Color.WHITE) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view3d/chalk.gdshader")
	paint.set_shader_parameter(&"color", color)
	# เส้นจางๆ ทะลุบ้านที่บังอยู่ ในย่านที่บ้านชิดกันจึงยังเห็นว่าเลือกหลังไหน
	var behind := ShaderMaterial.new()
	behind.shader = Shader.new()
	behind.shader.code = paint.shader.code.replace("depth_draw_never", "depth_draw_never, depth_test_disabled")
	behind.set_shader_parameter(&"color", Color(color, 0.42))
	paint.next_pass = behind
	material_override = paint


## มุมของที่ดินของอาคาร หน่วยเป็นช่อง เรียงรอบ
static func corners_of(building: Building) -> PackedVector2Array:
	if building.is_free:
		return PackedVector2Array(Plot.corners(building.middle(), Vector2(building.front()), building.yaw()))
	return around(Rect2(building.block if building.is_merged() else building.footprint()))


## rect หน่วยเป็นช่อง จุดเต็มจำนวนอยู่กลางช่อง
static func around(rect: Rect2) -> PackedVector2Array:
	var from := rect.position - Vector2.ONE * 0.5
	var to := rect.end - Vector2.ONE * 0.5
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])


## corners ว่างคือไม่มีเส้น
func outline(corners: PackedVector2Array) -> void:
	if corners == _drawn:
		return
	_drawn = corners
	if corners.is_empty():
		mesh = null
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector2.ZERO
	for corner in corners:
		middle += corner / corners.size()
	for pass_number in 2:
		for i in corners.size():
			var from := _pushed(corners[i], middle)
			var to := _pushed(corners[(i + 1) % corners.size()], middle)
			_stroke(tool, from, to, float(i) * 7.3 + pass_number * 31.7, 0.95 if pass_number == 0 else 0.6)
	mesh = tool.commit()


static func _pushed(corner: Vector2, middle: Vector2) -> Vector2:
	return (corner + (corner - middle).normalized() * OUTSET) * Grid3D.CELL


## เส้นเดียวจากมุมถึงมุม หนาบางและแกว่งไม่เท่ากันเหมือนลากด้วยมือ
func _stroke(tool: SurfaceTool, from: Vector2, to: Vector2, seed: float, strength: float) -> void:
	var along := (to - from).normalized()
	var across := along.orthogonal()
	from -= along * PAST * (0.4 + 0.6 * absf(sin(seed)))
	to += along * PAST * (0.4 + 0.6 * absf(cos(seed * 1.7)))
	var length := from.distance_to(to)
	var count := maxi(2, ceili(length / STEP))
	var last_low := Vector3.ZERO
	var last_high := Vector3.ZERO
	for i in count + 1:
		var part := float(i) / count
		var at := part * length
		var sway := (sin(at * 1.3 + seed) + 0.5 * sin(at * 3.1 + seed * 2.0)) * SWAY + (part - 0.5) * SWAY * sin(seed * 3.0)
		var wide := WIDTH * (0.42 + 0.12 * sin(at * 2.2 + seed * 1.3)) * minf(1.0, 0.45 + minf(part, 1.0 - part) * 8.0)
		var middle := from + along * at + across * sway
		var low := _on_ground(middle - across * wide)
		var high := _on_ground(middle + across * wide)
		if i > 0:
			var before := (at - length / count + seed) * 0.5
			var now := (at + seed) * 0.5
			for corner: Array in [[last_low, before, 0.0], [last_high, before, 1.0], [high, now, 1.0], [last_low, before, 0.0], [high, now, 1.0], [low, now, 0.0]]:
				tool.set_color(Color(1, 1, 1, strength))
				tool.set_uv(Vector2(corner[1], corner[2]))
				tool.add_vertex(corner[0])
		last_low = low
		last_high = high


static func _on_ground(point: Vector2) -> Vector3:
	return Vector3(point.x, Grid3D.height_at(point / Grid3D.CELL) + RISE, point.y)
