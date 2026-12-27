class_name MarksView
extends MeshInstance3D
## แผ่นสีและกรอบบนพื้น ใช้กับเขตงาน ตัวอย่างการวาง และช่องที่เมาส์ชี้

const LINE := 0.09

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
func show_marks(marks: Array[Dictionary]) -> void:
	if marks.is_empty():
		mesh = null
		return
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for mark in marks:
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


func _quad(tool: SurfaceTool, from: Vector2, to: Vector2, color: Color) -> void:
	tool.set_color(color)
	for corner: Vector2 in [from, Vector2(to.x, from.y), to, from, to, Vector2(from.x, to.y)]:
		tool.add_vertex(Vector3(corner.x, _height, corner.y))
