class_name MarksView
extends MeshInstance3D
## แผ่นสีและกรอบบนพื้น ใช้กับเขตงาน ตัวอย่างการวาง และช่องที่เมาส์ชี้

const LINE := 0.09
## ความกว้างของแถบถนนเทียบกับหนึ่งช่อง
const STRIP := 0.9
const ROUND := 14
const PIECE := Grid3D.CELL / Relief.STEPS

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
## ใส่ plot: {corners} สี่มุมหน่วยเป็นช่อง ถ้าเอียง ใช้แทน rect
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
		if mark.has("plot"):
			_plot(tool, mark.plot.corners, mark.color, mark.filled, mark.get("inset", 0.0))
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


func _plot(tool: SurfaceTool, spots: PackedVector2Array, color: Color, filled: bool, inset: float) -> void:
	tool.set_color(color)
	var middle := (spots[0] + spots[2]) / 2.0
	var at := PackedVector2Array()
	var within := PackedVector2Array()
	for spot in spots:
		var along := ((spot - middle) as Vector2)
		at.append((middle + along) * Grid3D.CELL - along.normalized() * inset * sqrt(2.0))
		within.append(at[-1] - along.normalized() * LINE * sqrt(2.0))
	if filled:
		_triangle(tool, at[0], at[1], at[2])
		_triangle(tool, at[0], at[2], at[3])
		return
	for i in 4:
		_triangle(tool, at[i], at[(i + 1) % 4], within[(i + 1) % 4])
		_triangle(tool, at[i], within[(i + 1) % 4], within[i])


func _triangle(tool: SurfaceTool, a: Vector2, b: Vector2, c: Vector2) -> void:
	for corner: Vector2 in [a, b, c]:
		tool.add_vertex(Vector3(corner.x, _height + Grid3D.height_at(corner / Grid3D.CELL), corner.y))


func _quad(tool: SurfaceTool, from: Vector2, to: Vector2, color: Color) -> void:
	tool.set_color(color)
	# บนเนินซอยเป็นชิ้นเล็กให้แนบไปกับพื้น
	var pieces := Vector2i(((to - from) / PIECE).ceil()).max(Vector2i.ONE) if Grid3D.relief else Vector2i.ONE
	for y in pieces.y:
		for x in pieces.x:
			var a := from + (to - from) * Vector2(x, y) / Vector2(pieces)
			var b := from + (to - from) * Vector2(x + 1, y + 1) / Vector2(pieces)
			_triangle(tool, a, Vector2(b.x, a.y), b)
			_triangle(tool, a, b, Vector2(a.x, b.y))
