class_name MarksView
extends MeshInstance3D
## แผ่นสีและกรอบบนพื้น ใช้กับเขตงาน ตัวอย่างการวาง และช่องที่เมาส์ชี้
## ช่องสีเดียวกันที่ติดกันรวมเป็นผืนเดียว มุมมนทั้งด้านนอกและด้านใน และแนบไปกับเนิน

const LINE := 0.09
## ความกว้างของแถบถนนเทียบกับหนึ่งช่อง
const STRIP := 0.9
const ROUND := 14
const PIECE := Grid3D.CELL / Relief.STEPS
## รัศมีมุมมนของช่อง
const BEND := 0.62
const BEND_PARTS := 5
const AROUND: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1)]

var _height: float
## จุดของสามเหลี่ยมที่กำลังต่อ และสีของแต่ละจุด
var _spots := PackedVector3Array()
var _tints := PackedColorArray()
## รูปของแต่ละช่องที่เคยคิดไว้ (ช่อง ช่องข้างๆ ที่อยู่ในผืน และทึบหรือกรอบ) -> [อายุของพื้น, จุด] ลากพู่กันแล้วจึงคิดเฉพาะช่องที่เปลี่ยน
var _known: Dictionary[Vector4i, Array] = {}
## รูปของแปลงบ้านที่เคยคิดไว้
var _plots: Dictionary[Array, Array] = {}
var _relief_id := 0
var _shown: Array[Dictionary] = []
var _shown_age := -1


func _enter_tree() -> void:
	WaterMirror.hide_from(self)


## through คือวาดทับทุกอย่าง ใช้บนยอดไม้ที่บังพื้น
func _init(height: float, through := false) -> void:
	_height = height
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = through
	material.disable_fog = true
	material_override = material


## แต่ละชิ้นคือ {rect: Rect2i, color: Color, filled: bool} ใส่ inset ถ้าให้ร่นเข้าจากขอบ
## ใส่ plot: {corners} สี่มุมหน่วยเป็นช่อง ถ้าเอียง ใช้แทน rect
## ใส่ strip: {spot, ends} ถ้าเป็นแถบถนนจากกลางช่องไปหาช่องข้างๆ
## ใส่ line: {points, width, starts, ends} ถ้าเป็นแถบตามเส้นอิสระ starts กับ ends คือปลายไหนมน
func show_marks(marks: Array[Dictionary]) -> void:
	if marks.is_empty():
		mesh = null
		_shown = []
		return
	var id := Grid3D.relief.get_instance_id() if Grid3D.relief else 0
	var age := Grid3D.relief.age if Grid3D.relief else 0
	if id != _relief_id:
		_relief_id = id
		_known.clear()
		_plots.clear()
	elif mesh and age == _shown_age and marks == _shown:
		return
	_shown = marks.duplicate()
	_shown_age = age
	_spots.clear()
	_tints.clear()
	var fills: Dictionary[Color, Dictionary] = {}
	var frames: Dictionary[Color, Dictionary] = {}
	for mark in marks:
		if mark.has("strip"):
			_strip(mark.strip.spot, mark.strip.ends)
			_tint(mark.color)
			continue
		if mark.has("line"):
			_ribbon(mark.line)
			_tint(mark.color)
			continue
		if mark.has("plot"):
			_add_plot(mark.plot.corners, mark.filled, mark.get("inset", 0.0), age)
			_tint(mark.color)
			continue
		var rect: Rect2i = mark.rect
		if rect.get_area() == 1:
			var same: Dictionary = (fills if mark.filled else frames).get_or_add(mark.color, {})
			same[rect.position] = true
			continue
		var cells := {}
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				cells[Vector2i(x, y)] = true
		_patch(cells, mark.color, mark.filled)
	for color in fills:
		_patch(fills[color], color, true)
	for color in frames:
		_patch(frames[color], color, false)
	if _spots.is_empty():
		mesh = null
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _spots
	arrays[Mesh.ARRAY_COLOR] = _tints
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = shape


## ทาสีจุดที่เพิ่งต่อ
func _tint(color: Color) -> void:
	var from := _tints.size()
	_tints.resize(_spots.size())
	if from == 0:
		_tints.fill(color)
		return
	for i in range(from, _tints.size()):
		_tints[i] = color


## ผืนที่รวมจากหลายช่อง ช่องที่เคยคิดไว้และพื้นยังไม่เปลี่ยนใช้ของเดิม
func _patch(cells: Dictionary, color: Color, filled: bool) -> void:
	var around := {}
	for cell: Vector2i in cells:
		for y in range(-1, 2):
			for x in range(-1, 2):
				around[cell + Vector2i(x, y)] = true
	var added := PackedVector3Array()
	var before := _spots
	for cell: Vector2i in around:
		var mask := int(cells.has(cell))
		for i in AROUND.size():
			mask |= int(cells.has(cell + AROUND[i])) << (i + 1)
		var key := Vector4i(cell.x, cell.y, mask, int(filled))
		var age := Grid3D.relief.age_at(cell) if Grid3D.relief else 0
		var known: Array = _known.get(key, [])
		if known.is_empty() or known[0] != age:
			_spots = PackedVector3Array()
			_shape_cell(cells, cell, filled)
			known = [age, _spots]
			_known[key] = known
		added.append_array(known[1])
	_spots = before
	_spots.append_array(added)
	_tint(color)


## แบ่งช่องเป็นสี่ส่วนตามมุม แล้วดูช่องข้างๆ ว่ามุมนั้นต้องมนหรือเต็ม
func _shape_cell(cells: Dictionary, cell: Vector2i, filled: bool) -> void:
	var half := Grid3D.CELL / 2.0
	var middle := Vector2(cell) * Grid3D.CELL
	var is_in := cells.has(cell)
	for corner: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var beside := cells.has(cell + Vector2i(corner.x, 0))
		var below := cells.has(cell + Vector2i(0, corner.y))
		var across := cells.has(cell + corner)
		var out := Vector2(corner)
		var heart := middle + out * (half - BEND)
		if not is_in:
			# มุมด้านในของผืน อุดให้โค้ง
			if beside and below and across:
				for i in BEND_PARTS:
					var a := _bend(i) * out
					var b := _bend(i + 1) * out
					if filled:
						_triangle(middle + out * half, heart + a * BEND, heart + b * BEND)
					else:
						_band(heart + a * BEND, heart + b * BEND, heart + b * (BEND + LINE), heart + a * (BEND + LINE))
			continue
		var is_round := not beside and not below
		if filled:
			if not is_round:
				_quad(middle.min(middle + out * half), middle.max(middle + out * half))
				continue
			var rim: Array[Vector2] = [middle + Vector2(out.x * half, 0.0)]
			for i in BEND_PARTS + 1:
				rim.append(heart + _bend(i) * out * BEND)
			rim.append(middle + Vector2(0.0, out.y * half))
			for i in rim.size() - 1:
				_split(middle, rim[i], rim[i + 1])
			continue
		if not beside:
			_line(middle + Vector2(out.x * half, 0.0), middle + Vector2(out.x * half, out.y * (half if below and not across else half - BEND)), Vector2(-out.x, 0.0))
		if not below:
			_line(middle + Vector2(0.0, out.y * half), middle + Vector2(out.x * (half if beside and not across else half - BEND), out.y * half), Vector2(0.0, -out.y))
		if is_round:
			for i in BEND_PARTS:
				var a := _bend(i) * out
				var b := _bend(i + 1) * out
				_band(heart + a * (BEND - LINE), heart + b * (BEND - LINE), heart + b * BEND, heart + a * BEND)


static func _bend(i: int) -> Vector2:
	return Vector2.from_angle(PI / 2.0 * i / BEND_PARTS)


## เส้นหนา LINE จาก a ไป b อยู่ด้าน within ของแนว
func _line(a: Vector2, b: Vector2, within: Vector2) -> void:
	var pieces := maxi(1, ceili(a.distance_to(b) / PIECE))
	for i in pieces:
		var from := a.lerp(b, float(i) / pieces)
		var to := a.lerp(b, float(i + 1) / pieces)
		_band(from, to, to + within * LINE, from + within * LINE)


func _band(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	_triangle(a, b, c)
	_triangle(a, c, d)


## สามเหลี่ยมใหญ่ซอยเป็นสี่ให้แนบไปกับพื้น
func _split(a: Vector2, b: Vector2, c: Vector2) -> void:
	if Grid3D.relief == null:
		_triangle(a, b, c)
		return
	var ab := (a + b) / 2.0
	var bc := (b + c) / 2.0
	var ca := (c + a) / 2.0
	_triangle(a, ab, ca)
	_triangle(ab, b, bc)
	_triangle(ca, bc, c)
	_triangle(ab, bc, ca)


## วงกลมกลางช่องและแถบไปหาช่องข้างๆ ซ้อนกันพอดีจึงใช้ความสูงต่างกันนิดเดียวไม่ได้ แถบเริ่มจากขอบวงกลม
func _strip(spot: Vector2, ends: Array) -> void:
	var middle := spot * Grid3D.CELL
	var half := STRIP * Grid3D.CELL / 2.0
	if ends.size() < 2:
		for i in ROUND:
			var a := Vector2.from_angle(TAU * i / ROUND) * half
			var b := Vector2.from_angle(TAU * (i + 1) / ROUND) * half
			_triangle(middle, middle + a, middle + b)
	var ways: Array[Vector2] = []
	for end: Vector2 in ends:
		ways.append((end - spot).normalized())
	for i in ends.size():
		var end: Vector2 = ends[i] * Grid3D.CELL
		var side := ways[i].orthogonal() * half
		_triangle(middle - side, middle + side, end + side)
		_triangle(middle - side, end + side, end - side)
		# อุดมุมด้านนอกของโค้ง
		for other in range(i + 1, ends.size()):
			var turn := ways[other].orthogonal() * half
			_triangle(middle, middle + side, middle - turn)
			_triangle(middle, middle - side, middle + turn)


## แถบตามเส้นที่ลากอิสระ ซอยขวางทางให้แนบไปกับเนิน
func _ribbon(line: Dictionary) -> void:
	var points: PackedVector2Array = line.points
	var half: float = (line.width - 1.0 + STRIP) * Grid3D.CELL / 2.0
	var across := maxi(1, ceili(half * 2.0 / PIECE)) if Grid3D.relief else 1
	var last := points.size() - 1
	var sides := PackedVector2Array()
	for i in points.size():
		var way := points[mini(i + 1, last)] - points[maxi(i - 1, 0)]
		sides.append((way.normalized() if way.length() > 0.0 else Vector2.RIGHT).orthogonal() * half)
	for i in last:
		for k in across:
			var from := float(k) / across * 2.0 - 1.0
			var to := float(k + 1) / across * 2.0 - 1.0
			_band(points[i] * Grid3D.CELL + sides[i] * from, points[i] * Grid3D.CELL + sides[i] * to,
				points[i + 1] * Grid3D.CELL + sides[i + 1] * to, points[i + 1] * Grid3D.CELL + sides[i + 1] * from)
	for end: Array in [[line.starts, 0, -1.0], [line.ends, last, 1.0]]:
		if not end[0]:
			continue
		var middle := points[end[1]] * Grid3D.CELL
		var parts := ROUND if last == 0 else ROUND / 2
		var turn := (TAU if last == 0 else PI) / parts * float(end[2])
		for i in parts:
			_split(middle, middle + sides[end[1]].rotated(turn * i), middle + sides[end[1]].rotated(turn * (i + 1)))
		if last == 0:
			break


func _add_plot(corners: PackedVector2Array, filled: bool, inset: float, age: int) -> void:
	var key := [corners, filled, inset]
	var known: Array = _plots.get(key, [])
	if known.is_empty() or known[0] != age:
		var before := _spots
		_spots = PackedVector3Array()
		_plot(corners, filled, inset)
		known = [age, _spots]
		_plots[key] = known
		_spots = before
	_spots.append_array(known[1])


## แปลงที่เอียงได้ กรอบมุมมนไปตามพื้น
func _plot(spots: PackedVector2Array, filled: bool, inset: float) -> void:
	var middle := (spots[0] + spots[2]) / 2.0
	var at := PackedVector2Array()
	for spot in spots:
		var along := ((spot - middle) as Vector2)
		at.append((middle + along) * Grid3D.CELL - along.normalized() * inset * sqrt(2.0))
	if filled:
		var pieces := maxi(1, ceili(at[0].distance_to(at[2]) / PIECE / 1.5))
		for y in pieces:
			for x in pieces:
				var corner := func(u: int, v: int) -> Vector2: return at[0].lerp(at[1], float(u) / pieces).lerp(at[3].lerp(at[2], float(u) / pieces), float(v) / pieces)
				_band(corner.call(x, y), corner.call(x + 1, y), corner.call(x + 1, y + 1), corner.call(x, y + 1))
		return
	for i in 4:
		var corner := at[i]
		var back := (at[(i + 3) % 4] - corner).normalized()
		var ahead := (at[(i + 1) % 4] - corner).normalized()
		var bend := minf(BEND, minf(corner.distance_to(at[(i + 3) % 4]), corner.distance_to(at[(i + 1) % 4])) * 0.4)
		_line(corner + ahead * bend, at[(i + 1) % 4] - ahead * bend, back)
		var heart := corner + (back + ahead) * bend
		for k in BEND_PARTS:
			var a := _bend(k)
			var b := _bend(k + 1)
			var from := -ahead * a.x - back * a.y
			var to := -ahead * b.x - back * b.y
			_band(heart + from * (bend - LINE), heart + to * (bend - LINE), heart + to * bend, heart + from * bend)


func _triangle(a: Vector2, b: Vector2, c: Vector2) -> void:
	for corner: Vector2 in [a, b, c]:
		_spots.append(Vector3(corner.x, _height + _ground(corner), corner.y))


func _quad(from: Vector2, to: Vector2) -> void:
	# บนเนินซอยเป็นชิ้นเล็กให้แนบไปกับพื้น
	var pieces := Vector2i(((to - from) / PIECE).ceil()).max(Vector2i.ONE) if Grid3D.relief else Vector2i.ONE
	for y in pieces.y:
		for x in pieces.x:
			var a := from + (to - from) * Vector2(x, y) / Vector2(pieces)
			var b := from + (to - from) * Vector2(x + 1, y + 1) / Vector2(pieces)
			var right := Vector2(b.x, a.y)
			var left := Vector2(a.x, b.y)
			# พับแผ่นแนวเดียวกับพื้น (GroundView) ไม่งั้นพื้นโผล่ทะลุเป็นฟันปลา
			if absf(_ground(a) - _ground(b)) <= absf(_ground(right) - _ground(left)):
				_triangle(a, right, b)
				_triangle(a, b, left)
			else:
				_triangle(a, right, left)
				_triangle(right, b, left)


static func _ground(point: Vector2) -> float:
	return Grid3D.height_at(point / Grid3D.CELL)
