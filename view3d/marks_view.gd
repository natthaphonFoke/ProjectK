class_name MarksView
extends MeshInstance3D
## แผ่นสีและกรอบบนพื้น ใช้กับเขตงาน ตัวอย่างการวาง และช่องที่เมาส์ชี้

const LINE := 0.09
## ความกว้างของแถบถนนเทียบกับหนึ่งช่อง
const STRIP := 0.9
const ROUND := 14

var _height: float


func _init(height: float) -> void:
	_height = height
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.disable_fog = true
	material_override = material


## แต่ละชิ้นคือ {rect: Rect2i, color: Color, filled: bool} ใส่ inset ถ้าให้ร่นเข้าจากขอบ
## ใส่ strip: {spot, ends} ถ้าเป็นแถบถนนจากกลางช่องไปหาช่องข้างๆ
func show_marks(marks: Array[Dictionary]) -> void:
	if marks.is_empty():
		mesh = null
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mark in marks:
		if mark.has("strip"):
			_strip(tool, mark.strip.spot, mark.strip.ends, mark.color)
			continue
		var rect: Rect2i = mark.rect
		var inset := Vector2.ONE * (mark.get("inset", 0.0) as float)
		var from := (Vector2(rect.position) - Vector2(0.5, 0.5)) * Grid3D.CELL + inset
		var to := (Vector2(rect.end) - Vector2(0.5, 0.5)) * Grid3D.CELL - inset
		if mark.filled:
			_quad(tool, from, to, mark.color)
		else:
			_quad(tool, from, Vector2(to.x, from.y + LINE), mark.color)
			_quad(tool, Vector2(from.x, to.y - LINE), to, mark.color)
			_quad(tool, from, Vector2(from.x + LINE, to.y), mark.color)
			_quad(tool, Vector2(to.x - LINE, from.y), to, mark.color)
	mesh = tool.commit()


## วงกลมกลางช่องและแถบไปหาช่องข้างๆ ซ้อนกันพอดีจึงใช้ความสูงต่างกันนิดเดียวไม่ได้ แถบเริ่มจากขอบวงกลม
func _strip(tool: SurfaceTool, spot: Vector2, ends: Array, color: Color) -> void:
	tool.set_color(color)
	var middle := spot * Grid3D.CELL
	var half := STRIP * Grid3D.CELL / 2.0
	if ends.size() < 2:
		for i in ROUND:
			var a := Vector2.from_angle(TAU * i / ROUND) * half
			var b := Vector2.from_angle(TAU * (i + 1) / ROUND) * half
			_triangle(tool, middle, middle + a, middle + b)
	var ways: Array[Vector2] = []
	for end: Vector2 in ends:
		ways.append((end - spot).normalized())
	for i in ends.size():
		var end: Vector2 = ends[i] * Grid3D.CELL
		var side := ways[i].orthogonal() * half
		_triangle(tool, middle - side, middle + side, end + side)
		_triangle(tool, middle - side, end + side, end - side)
		# อุดมุมด้านนอกของโค้ง
		for other in range(i + 1, ends.size()):
			var turn := ways[other].orthogonal() * half
			_triangle(tool, middle, middle + side, middle - turn)
			_triangle(tool, middle, middle - side, middle + turn)


func _triangle(tool: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	for corner: Vector2 in [a, b, c]:
		tool.add_vertex(Vector3(corner.x, _height, corner.y))


func _quad(tool: SurfaceTool, from: Vector2, to: Vector2, color: Color) -> void:
	tool.set_color(color)
	for corner: Vector2 in [from, Vector2(to.x, from.y), to, from, to, Vector2(from.x, to.y)]:
		tool.add_vertex(Vector3(corner.x, _height, corner.y))
