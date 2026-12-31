class_name Carpentry
extends RefCounted
## ต่อของไม้และหินที่รูปร่างตามเส้นที่ผู้เล่นลาก (สะพาน แนวไม้กั้นน้ำ) เป็น mesh เดียว ใช้วัสดุเดียวกับบ้าน (house.gdshader)

## ช่องสีใน house.gdshader
enum Tone { STONE = 3, SLATE = 4, SAND = 12, WOOD = 17, DARK = 18, CLOTH = 1 }
const SIDES := 10
const RAIL_SIDES := 10
## ขอบกล่องมนแค่ไหน เทียบกับครึ่งของด้านที่แคบสุด
const ROUNDING := 0.62

static var _box_order := PackedInt32Array()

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


## กล่องไม้ขอบมน basis คือแกนขวา บน และหน้า size คือความกว้าง สูง และลึกทั้งชิ้น ล่างสุดไม่มีฝา foot คือสีที่โคนถ้าต่างจากยอด
func box(middle: Vector3, basis: Basis, size: Vector3, tone: Tone, light := 1.0, tint := Color.WHITE, foot := Color(0, 0, 0, 0)) -> void:
	if _box_order.is_empty():
		_plan_box()
	var half := size / 2.0
	var round_by := minf(half.x, minf(half.y, half.z)) * ROUNDING
	var mark := rng.randf()
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	var lights: Array[Vector2] = []
	var tints: Array[Color] = []
	# แต่ละมุมมีสามจุด จุดละด้าน ถอยเข้ามาจากขอบเท่ากัน แถบระหว่างด้านจึงโค้ง
	for corner in 8:
		var side := Vector3(1 if corner & 1 else -1, 1 if corner & 2 else -1, 1 if corner & 4 else -1)
		for axis in 3:
			var at := side * (half - Vector3.ONE * round_by)
			at[axis] = side[axis] * half[axis]
			points.append(middle + basis * at)
			var out := Vector3.ZERO
			out[axis] = side[axis]
			normals.append((basis * out).normalized())
			var shade := 1.04 if axis == 1 else 0.80 if axis == 0 else 0.86 if side.z > 0.0 else 0.74
			# โคนมืดกว่ายอดนิดหนึ่ง
			lights.append(Vector2((tone + 0.5) / 16.0, shade * light * (1.0 if side.y > 0.0 or axis == 1 else 0.88)))
			tints.append(foot if foot.a > 0.0 and side.y < 0.0 else tint)
	for index in _box_order:
		_points.append(points[index])
		_normals.append(normals[index])
		_uvs.append(lights[index])
		_marks.append(Vector2(mark, 0.0))
		_tints.append(tints[index])


## ลำดับสามเหลี่ยมของกล่องขอบมน จุดที่ corner * 3 + axis ใช้ร่วมกันทุกกล่อง
static func _plan_box() -> void:
	var add := func(quad: Array[int]) -> void:
		for i: int in ([0, 1, 2, 0, 2, 3] if quad.size() == 4 else [0, 1, 2]):
			_box_order.append(quad[i])
	for axis in 3:
		var a := 1 << ((axis + 1) % 3)
		var b := 1 << ((axis + 2) % 3)
		for up in 2:
			if axis == 1 and up == 0:
				continue
			var from := up << axis
			var quad: Array[int] = [from * 3 + axis, (from | b) * 3 + axis, (from | a | b) * 3 + axis, (from | a) * 3 + axis]
			if up == 0:
				quad.reverse()
			add.call(quad)
		# แถบมนตามขอบที่ขนานกับแกนนี้
		var one := (axis + 1) % 3
		var two := (axis + 2) % 3
		for k in 4:
			var from := (a if k & 1 else 0) | (b if k & 2 else 0)
			var to := from | (1 << axis)
			var quad: Array[int] = [from * 3 + one, from * 3 + two, to * 3 + two, to * 3 + one]
			if k == 0 or k == 3:
				quad.reverse()
			add.call(quad)
	for corner in 8:
		var turned := (corner & 1) + ((corner >> 1) & 1) + ((corner >> 2) & 1)
		var three: Array[int] = [corner * 3, corner * 3 + 1, corner * 3 + 2]
		if turned % 2 == 1:
			three.reverse()
		add.call(three)


## คานโค้งตามแนว หน้าตัดมน ปลายปิด line อยู่กลางคาน size คือความกว้างกับความสูง
func rail(line: PackedVector3Array, size: Vector2, tone: Tone, light := 1.0, tint := Color.WHITE) -> void:
	var mark := rng.randf()
	var rings: Array[PackedVector3Array] = []
	var outs: Array[PackedVector3Array] = []
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var side := way.cross(Vector3.UP).normalized()
		var top := side.cross(way)
		# ปลายท่อนสอบลงนิดหนึ่ง ไม่เป็นหน้าตัดคม
		var slim := 0.86 if i == 0 or i == line.size() - 1 else 1.0
		var ring := PackedVector3Array()
		var out := PackedVector3Array()
		for k in RAIL_SIDES:
			var turn := TAU * (k + 0.5) / RAIL_SIDES
			var normal := Vector2(cos(turn), sin(turn))
			var reach := Vector2(signf(normal.x) * pow(absf(normal.x), 0.55), signf(normal.y) * pow(absf(normal.y), 0.55))
			ring.append(line[i] + (side * reach.x * size.x + top * reach.y * size.y) * 0.5 * slim)
			out.append((side * normal.x + top * normal.y).normalized())
		rings.append(ring)
		outs.append(out)
	var shade := func(out: Vector3) -> float: return light * (0.88 + 0.16 * out.y)
	for i in line.size() - 1:
		for k in RAIL_SIDES:
			var n := (k + 1) % RAIL_SIDES
			_quad([rings[i][k], rings[i + 1][k], rings[i + 1][n], rings[i][n]], [outs[i][k], outs[i + 1][k], outs[i + 1][n], outs[i][n]],
				[shade.call(outs[i][k]), shade.call(outs[i][k]), shade.call(outs[i][n]), shade.call(outs[i][n])], tone, mark, tint)
	for end: int in [0, line.size() - 1]:
		var way := (line[1] - line[0] if end else line[0] - line[1]).normalized() * (1.0 if end else 1.0)
		if end:
			way = (line[end] - line[end - 1]).normalized()
		for k in RAIL_SIDES:
			var n := (k + 1) % RAIL_SIDES
			var a := rings[end][k]
			var b := rings[end][n]
			if end:
				_quad([a, line[end] + way * 0.02, line[end] + way * 0.02, b], [way, way, way, way], [light * 0.9, light, light, light * 0.9], tone, mark, tint)
			else:
				_quad([b, line[end] + way * 0.02, line[end] + way * 0.02, a], [way, way, way, way], [light * 0.9, light, light, light * 0.9], tone, mark, tint)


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
		# หัวเสามน
		var dome := b + way * tip * 0.34
		var lean := (from + way).normalized()
		var lean_to := (to + way).normalized()
		_quad([b + from * tip, dome + from * tip * 0.62, dome + to * tip * 0.62, b + to * tip], [from, lean, lean_to, to], [dim, light * 1.06, light * 1.06, next], tone, mark, tint)
		var crest := dome + way * tip * 0.10
		_quad([dome + from * tip * 0.62, crest, crest, dome + to * tip * 0.62], [lean, way, way, lean_to], [light * 1.06, light * 1.12, light * 1.12, light * 1.06], tone, mark, tint)
		_quad([a + to * thick, a, a, a + from * thick], [-way, -way, -way, -way], [light, light * 1.05, light * 1.05, light], tone, mark, tint)


## แผ่นหินหลายเหลี่ยมขอบมนไม่เท่ากันสำหรับทางเดินหินในสวน (radii คือรัศมีแต่ละมุม ฝังโคนลงดิน sink เพื่อไม่ให้ลอยบนเนิน)
func slab(middle: Vector3, basis: Basis, radii: PackedFloat32Array, high: float, sink: float, tone: Tone, light := 1.0, tint := Color.WHITE, foot := Color(0, 0, 0, 0)) -> void:
	var n := radii.size()
	if n < 3:
		return
	var mark := rng.randf()
	var up := basis.y.normalized()
	var top_ring: Array[Vector3] = []
	var rim_ring: Array[Vector3] = []
	var bot_ring: Array[Vector3] = []
	var side_norms: Array[Vector3] = []
	var bevel := minf(high * 0.48, 0.032)
	for i in n:
		var ang := TAU * float(i) / float(n)
		var dir2 := Vector2(cos(ang), sin(ang))
		var r := radii[i]
		var out := (basis.x * dir2.x + basis.z * dir2.y).normalized()
		side_norms.append(out)
		top_ring.append(middle + basis * Vector3(dir2.x * r * 0.80, high, dir2.y * r * 0.80))
		rim_ring.append(middle + basis * Vector3(dir2.x * r, high - bevel, dir2.y * r))
		bot_ring.append(middle + basis * Vector3(dir2.x * r * 1.06, -sink, dir2.y * r * 1.06))
	var center_top := middle + up * (high + 0.008)
	for i in n:
		var nxt := (i + 1) % n
		for pt_idx in 3:
			var p := center_top if pt_idx == 0 else top_ring[i] if pt_idx == 1 else top_ring[nxt]
			_points.append(p)
			_normals.append(up)
			_uvs.append(Vector2((tone + 0.5) / 16.0, light * (1.06 if pt_idx == 0 else 1.02)))
			_marks.append(Vector2(mark, 0.0))
			_tints.append(tint)
		var bnorm := (side_norms[i] * 0.65 + up * 0.76).normalized()
		var bnorm2 := (side_norms[nxt] * 0.65 + up * 0.76).normalized()
		_quad([rim_ring[i], top_ring[i], top_ring[nxt], rim_ring[nxt]], [bnorm, bnorm, bnorm2, bnorm2],
			[light * 0.90, light * 1.02, light * 1.02, light * 0.90], tone, mark, tint)
		_quad([bot_ring[i], rim_ring[i], rim_ring[nxt], bot_ring[nxt]], [side_norms[i], side_norms[i], side_norms[nxt], side_norms[nxt]],
			[light * 0.70, light * 0.88, light * 0.88, light * 0.70], tone, mark, tint, foot)


## ขอนผ่าครึ่งหงายหน้าเรียบ จาก a ถึง b ซึ่งอยู่กลางหน้าไม้ up คือทิศที่หน้าไม้หงาย half คือครึ่งความกว้าง deep คือความหนา
## หน้าเรียบเป็นริ้วไม่เท่ากัน ข้างเป็นเปลือก หัวท้ายสีอ่อน
func half_log(a: Vector3, b: Vector3, up: Vector3, half: float, deep: float, light := 1.0, tint := Color.WHITE, bark := Color.WHITE) -> void:
	const STRIPS := 3
	var way := (b - a).normalized()
	var side := way.cross(up).normalized()
	var top := side.cross(way).normalized()
	var mark := rng.randf()
	var parts := clampi(roundi(a.distance_to(b) / 0.42), 2, 5)
	var strips: Array[float] = []
	for i in STRIPS:
		strips.append(light * rng.randf_range(0.90, 1.08))
	# แนวตัดขวางของแต่ละจุดตามยาว: ขอบซ้าย ริ้ว ขอบขวา แล้วเปลือกสองข้าง
	var tops: Array[PackedVector3Array] = []
	var skins: Array[PackedVector3Array] = []
	for i in parts + 1:
		var wide := half * rng.randf_range(0.88, 1.08)
		var at := a.lerp(b, float(i) / parts) + side * rng.randf_range(-0.05, 0.05) * half + top * rng.randf_range(-0.006, 0.006)
		var row := PackedVector3Array()
		for k in STRIPS + 1:
			row.append(at + side * wide * lerpf(-0.86, 0.86, float(k) / STRIPS))
		tops.append(row)
		skins.append(PackedVector3Array([at - side * wide - top * deep * 0.40, at - side * wide * 0.94 - top * deep, at + side * wide - top * deep * 0.40, at + side * wide * 0.94 - top * deep]))
	for i in parts:
		for k in STRIPS:
			_quad([tops[i][k], tops[i][k + 1], tops[i + 1][k + 1], tops[i + 1][k]], [top, top, top, top], [strips[k], strips[k], strips[k], strips[k]], Tone.WOOD, mark, tint)
		for e in 2:
			var out := side * (1.0 if e else -1.0)
			var lean := (out + top * 0.7).normalized()
			var edge := STRIPS * e
			var upper := e * 2
			_quad([skins[i][upper], tops[i][edge], tops[i + 1][edge], skins[i + 1][upper]], [out, lean, lean, out], [light * 0.86, light * 0.98, light * 0.98, light * 0.86], Tone.WOOD, mark, bark)
			_quad([skins[i][upper + 1], skins[i][upper], skins[i + 1][upper], skins[i + 1][upper + 1]], [out, out, out, out], [light * 0.62, light * 0.80, light * 0.80, light * 0.62], Tone.WOOD, mark, bark)
	for i: int in [0, parts]:
		var out := -way if i == 0 else way
		var pale := light * 1.10
		_quad([tops[i][0], tops[i][STRIPS], skins[i][2], skins[i][0]], [out, out, out, out], [pale, pale, pale, pale], Tone.WOOD, mark, tint)
		_quad([skins[i][0], skins[i][2], skins[i][3], skins[i][1]], [out, out, out, out], [pale, pale, pale * 0.8, pale * 0.8], Tone.WOOD, mark, tint)


## กอหญ้าเล็กๆ ที่ขึ้นริมของ ใบแหลมไม่กี่ใบ
func tuft(foot: Vector3, high: float, tint: Color) -> void:
	for i in 5:
		var turn := rng.randf() * TAU
		var out := Vector3(cos(turn), 0.0, sin(turn))
		var wide := Vector3(-out.z, 0.0, out.x) * 0.020
		var root := foot + out * rng.randf_range(0.0, 0.05)
		var tip := root + out * high * 0.5 + Vector3.UP * high * rng.randf_range(0.8, 1.4)
		_quad([root - wide, tip, tip, root + wide], [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP], [0.78, 1.0, 1.0, 0.78], Tone.STONE, 0.4, tint)
