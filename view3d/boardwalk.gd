class_name Boardwalk
extends RefCounted
## ทางไม้: กระดานขวางทางเรียงชิดกัน มีคานเตี้ยสองข้าง วางตามช่อง หัวมุมคลี่เป็นพัดตามโค้ง ทางแยกปูแนวหลักก่อนแล้วแนวที่มาชนหยุดที่ขอบ
## ทางกว้างหลายช่องปูกระดานแนวเดียวกันทั้งผืน หน่วยเป็นช่อง ความสูงเป็นเมตร

const HALF := 0.30
const BOARD := Vector2(0.115, 0.150)
const GAP := 0.012
const HIGH := 0.085
## คานข้าง: จากขอบกระดานเข้ามากี่ช่องถึงกี่ช่อง และสูงเท่าไร
const RAIL := Vector2(0.020, 0.075)
const RAIL_HIGH := 0.125
const RAIL_STEP := 0.25
const BEVEL := 0.014
const DEEP := 0.12
## ผืนกว้างใช้กระดานยาวไม่เกินกี่ช่อง
const LONGEST := 3
## ไม้ที่พาดขวางหักตามพื้นทุกกี่ช่อง
const BEND := 0.32

## ผืนที่ปูครั้งเดียว: ทางหนึ่งแนวหรือลานหนึ่งผืน แก้ทางที่ไหนจึงปูใหม่แค่ชิ้นนั้น
class Piece:
	## แต่ละแถบ: เส้น ขอบซ้าย ขอบขวา ทิศขวาง มีคานซ้าย มีคานขวา
	var lays: Array[Array] = []
	## แนวที่ปูไปก่อน และแนวทั้งหมดที่แตะชิ้นนี้
	var laid: Array[PackedVector2Array] = []
	var beside: Array[PackedVector2Array] = []

	func key() -> int:
		return hash([lays, laid, beside])


var _work := Carpentry.new()
var _cells: Dictionary[Vector2i, bool] = {}
## แนวของทางกว้างหนึ่งช่อง และแนวที่ปูไปแล้ว แนวถัดไปไม่ปูทับ
var _strips: Array[PackedVector2Array] = []
var _laid: Array[PackedVector2Array] = []
var _broad: Dictionary[Vector2i, bool] = {}


## ช่องที่ต่อกันทั้งหมดของทางไม้หนึ่งผืน
static func groups_of(cells: Dictionary) -> Array[Array]:
	var found: Array[Array] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in cells:
		if seen.has(cell):
			continue
		var group: Array[Vector2i] = [cell]
		seen[cell] = true
		var head := 0
		while head < group.size():
			for step in Town.NEIGHBORS:
				var next := group[head] + step
				if cells.has(next) and not seen.has(next):
					seen[next] = true
					group.append(next)
			head += 1
		found.append(group)
	return found


## is_road บอกว่าช่องนั้นเป็นทางแบบใดก็ได้ ปลายทางไม้ที่ต่อกับทางอื่นปูเต็มช่อง
static func pieces_of(cells: Dictionary[Vector2i, bool], shape: RoadShape, is_road: Callable) -> Array[Piece]:
	var walk := Boardwalk.new()
	walk._cells = cells
	walk._find_broad()
	walk._find_strips(shape, is_road)
	var found := walk._plan_broad(is_road)
	for i in walk._strips.size():
		var piece := Piece.new()
		piece.lays.append([walk._strips[i], -HALF, HALF, Vector2.ZERO, true, true])
		var box := _box(walk._strips[i])
		for k in walk._strips.size():
			if k != i and _box(walk._strips[k]).intersects(box):
				piece.beside.append(walk._strips[k])
				if k < i:
					piece.laid.append(walk._strips[k])
		found.append(piece)
	return found


static func _box(line: PackedVector2Array) -> Rect2:
	var box := Rect2(line[0], Vector2.ZERO)
	for point in line:
		box = box.expand(point)
	return box.grow(HALF + 0.15)


static func build(piece: Piece) -> ArrayMesh:
	var walk := Boardwalk.new()
	walk._work.rng.seed = hash(piece.lays[0][0][0])
	walk._laid = piece.laid
	walk._strips = piece.beside
	for lay: Array in piece.lays:
		walk._lay(lay[0], lay[1], lay[2], lay[3], lay[4], lay[5])
	return null if walk._work.is_empty() else walk._work.mesh()


func _find_broad() -> void:
	for cell in _cells:
		var block: Array[Vector2i] = [cell, cell + Vector2i.RIGHT, cell + Vector2i.DOWN, cell + Vector2i.ONE]
		if block.all(func(near: Vector2i) -> bool: return _cells.has(near)):
			for near in block:
				_broad[near] = true


## ผืนกว้าง: กระดานพาดตามด้านสั้น
func _plan_broad(is_road: Callable) -> Array[Piece]:
	var found: Array[Piece] = []
	for group: Array in groups_of(_broad):
		var piece := Piece.new()
		found.append(piece)
		var box := Rect2i(group[0], Vector2i.ONE)
		for cell: Vector2i in group:
			box = box.merge(Rect2i(cell, Vector2i.ONE))
		var fwd := Vector2i.RIGHT if box.size.x >= box.size.y else Vector2i.DOWN
		var side := Vector2i(fwd.y, fwd.x)
		for cell: Vector2i in group:
			if _broad.has(cell - side):
				continue
			var last := cell
			while _broad.has(last + side):
				last += side
			var ends := Vector2(-0.5, 0.5)
			var run := range((last - cell).length() + 1)
			if run.all(func(i: int) -> bool: return not is_road.call(cell + side * i - fwd)):
				ends.x = -HALF
			if run.all(func(i: int) -> bool: return not is_road.call(cell + side * i + fwd)):
				ends.y = HALF
			var from := Vector2(0.5 if is_road.call(cell - side) else HALF, 0.5 if is_road.call(last + side) else HALF)
			var line := PackedVector2Array([Vector2(cell) + Vector2(fwd) * ends.x, Vector2(cell) + Vector2(fwd) * ends.y])
			var left := -from.x
			var right := run.size() - 1.0 + from.y
			var parts := maxi(ceili(run.size() / float(LONGEST)), 1)
			for i in parts:
				piece.lays.append([line, lerpf(left, right, i / float(parts)), lerpf(left, right, (i + 1) / float(parts)), Vector2(side), i == 0, i == parts - 1])
		for line in _strips:
			if _box(line).intersects(Rect2(box).grow(0.2)):
				piece.beside.append(line)
	return found


## แนวที่ปลายไปชนกลางแนวอื่นอยู่หลัง ปลายที่ต่อกับทางอื่นยาวถึงขอบช่อง
func _find_strips(shape: RoadShape, is_road: Callable) -> void:
	var narrow: Dictionary[Vector2i, bool] = {}
	for cell in _cells:
		if not _broad.has(cell):
			narrow[cell] = true
	for line in PavingView.strips_of(narrow, shape):
		_mend(line, 0, narrow, is_road)
		_mend(line, line.size() - 1, narrow, is_road)
		_strips.append(line)
	var rank: Dictionary[PackedVector2Array, float] = {}
	for line in _strips:
		var hits := 0
		for end: Vector2 in [line[0], line[-1]]:
			for other in _strips:
				hits += int(other != line and _near(other, end) < 0.1 and minf(other[0].distance_to(end), other[-1].distance_to(end)) > 0.6)
		rank[line] = hits * 1000.0 - RoadLine.length_of(line)
	_strips.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool: return rank[a] < rank[b])


static func _mend(line: PackedVector2Array, end: int, narrow: Dictionary[Vector2i, bool], is_road: Callable) -> void:
	var middle := line[end].round()
	var out := line[end] - middle
	if out.length() > 0.49 or out.length() < 0.1:
		return
	var way := Vector2i(out.normalized().round())
	var side := Vector2i(way.y, way.x)
	if is_road.call(Vector2i(middle) + way):
		line[end] = middle + Vector2(way) * 0.5
	elif narrow.has(Vector2i(middle) + side) and narrow.has(Vector2i(middle) - side):
		line[end] = middle


static func _near(line: PackedVector2Array, point: Vector2) -> float:
	var best := INF
	for i in range(1, line.size()):
		best = minf(best, Geometry2D.get_closest_point_to_segment(point, line[i - 1], line[i]).distance_to(point))
	return best


func _is_laid(point: Vector2) -> bool:
	return _laid.any(func(line: PackedVector2Array) -> bool: return _near(line, point) < HALF)


## ปูกระดานตามเส้น จากขอบซ้าย left ถึงขอบขวา right วัดขวางเส้น side คือทิศขวาง ศูนย์คือตั้งฉากกับเส้น
func _lay(path: PackedVector2Array, left: float, right: float, side: Vector2, has_left: bool, has_right: bool) -> void:
	var rng := _work.rng
	var long := RoadLine.length_of(path)
	# จุดห่างเท่ากันหมด จุดที่ระยะใดก็ได้จึงหาได้ทันที
	var line := RoadLine.even(path, 0.08)
	var many := maxi(roundi(long / ((BOARD.x + BOARD.y) / 2.0 + GAP)), 1)
	var marks := PackedFloat32Array([0.0])
	for i in many:
		marks.append(marks[-1] + rng.randf_range(BOARD.x, BOARD.y) + GAP)
	for i in marks.size():
		marks[i] *= long / marks[-1]
	for i in many:
		if _is_laid(_spot(line, long, (marks[i] + marks[i + 1]) / 2.0, 0.0, side)):
			continue
		var shade := rng.randf_range(0.90, 1.08)
		var tint := Color(shade, shade * rng.randf_range(0.97, 1.0), shade * rng.randf_range(0.92, 1.0))
		_prism(_strip(line, long, marks[i], marks[i + 1] - GAP, left - rng.randf_range(0.0, 0.025), right + rng.randf_range(0.0, 0.025), side), HIGH, Carpentry.Tone.WOOD, rng.randf_range(0.90, 1.06), tint)
	var steps := maxi(ceili(long / RAIL_STEP), 1)
	for i in steps:
		var from := long * i / steps
		var to := long * (i + 1) / steps
		if _is_laid(_spot(line, long, (from + to) / 2.0, 0.0, side)):
			continue
		for edge: Vector2 in [Vector2(left + RAIL.x, left + RAIL.y), Vector2(right - RAIL.y, right - RAIL.x)]:
			var is_left := edge.x < (left + right) / 2.0
			if not (has_left if is_left else has_right):
				continue
			# ปากทางที่ทางไม้อีกแนวมาต่อไม่มีคาน
			var out := edge.x if is_left else edge.y
			var spot := _spot(line, long, (from + to) / 2.0, out, side)
			var beyond := _spot(line, long, (from + to) / 2.0, out + (-0.12 if is_left else 0.12), side)
			if not _strips.any(func(other: PackedVector2Array) -> bool: return _near(other, beyond) < HALF - 0.02 or side != Vector2.ZERO and _near(other, spot) < HALF - 0.02):
				_prism(_strip(line, long, from, to + 0.002, edge.x, edge.y, side), RAIL_HIGH, Carpentry.Tone.DARK, 1.0, Color.WHITE)


static func _spot(line: PackedVector2Array, long: float, far: float, off: float, side: Vector2) -> Vector2:
	var at := _along(line, far / long)
	if side != Vector2.ZERO:
		return at + side * off
	return at - (_along(line, (far + 0.12) / long) - _along(line, (far - 0.12) / long)).normalized().orthogonal() * off


## จุดบนเส้นที่แบ่งเท่ากัน part ศูนย์คือต้นเส้น หนึ่งคือปลาย
static func _along(line: PackedVector2Array, part: float) -> Vector2:
	var far := clampf(part, 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(far), line.size() - 2)
	return line[i].lerp(line[i + 1], far - i)


static func _strip(line: PackedVector2Array, long: float, from: float, to: float, left: float, right: float, side: Vector2) -> PackedVector2Array:
	return PackedVector2Array([_spot(line, long, from, left, side), _spot(line, long, to, left, side), _spot(line, long, to, right, side), _spot(line, long, from, right, side)])


## แท่งไม้หน้าเรียบ ขอบบนด้านยาวลบมุมนิดเดียว poly คือมุมเริ่มซ้าย จบซ้าย จบขวา เริ่มขวา แท่งยาวโค้งตามพื้นเป็นท่อน
func _prism(poly: PackedVector2Array, high: float, tone: Carpentry.Tone, light: float, tint: Color) -> void:
	var parts := maxi(ceili(maxf(poly[0].distance_to(poly[3]), poly[1].distance_to(poly[2])) / BEND), 1)
	var mark := _work.rng.randf()
	var before := _slice(poly, 0.0, high)
	var fore := before[0] - _slice(poly, 1.0, high)[0]
	_end(before, fore, light, tone, mark, tint)
	for i in parts:
		var next := _slice(poly, float(i + 1) / parts, high)
		var up := (next[2] - before[1]).cross(next[1] - before[2]).normalized()
		up = -up if up.y < 0.0 else up
		_face([before[1], before[2], next[2], next[1]] as Array[Vector3], up, [light, light, light, light] as Array[float], tone, mark, tint)
		# ขอบเอียงที่รับแสง แล้วด้านข้าง: ขอบ บน ล่าง
		for edge: Vector3i in [Vector3i(0, 1, 4), Vector3i(3, 2, 5)]:
			var rim := edge.x
			var top := edge.y
			var low := edge.z
			var out := before[rim] - before[3 - rim]
			out = (out - up * out.dot(up)).normalized()
			_face([before[rim], before[top], next[top], next[rim]] as Array[Vector3], (out + up).normalized(), [light * 0.9, light, light, light * 0.9] as Array[float], tone, mark, tint)
			_face([before[low], before[rim], next[rim], next[low]] as Array[Vector3], out, [light * 0.6, light * 0.8, light * 0.8, light * 0.6] as Array[float], tone, mark, tint)
		before = next
	_end(before, -fore, light, tone, mark, tint)


## หน้าตัดของแท่งที่ระยะ part ตามความยาว: ขอบซ้าย บนซ้าย บนขวา ขอบขวา ล่างซ้าย ล่างขวา
static func _slice(poly: PackedVector2Array, part: float, high: float) -> Array[Vector3]:
	var a := poly[0].lerp(poly[3], part)
	var b := poly[1].lerp(poly[2], part)
	var inset := (b - a).limit_length(minf(BEVEL, a.distance_to(b) * 0.3))
	var ground_a := Grid3D.to_world(a)
	var ground_b := Grid3D.to_world(b)
	return [ground_a + Vector3.UP * (high - BEVEL * 1.6), Grid3D.to_world(a + inset) + Vector3.UP * high, Grid3D.to_world(b - inset) + Vector3.UP * high,
		ground_b + Vector3.UP * (high - BEVEL * 1.6), ground_a - Vector3.UP * DEEP, ground_b - Vector3.UP * DEEP]


## หัวกระดาน หันไปทาง way
func _end(at: Array[Vector3], way: Vector3, light: float, tone: Carpentry.Tone, mark: float, tint: Color) -> void:
	var out := Vector3(way.x, 0.0, way.z).normalized()
	_face([at[4], at[0], at[3], at[5]] as Array[Vector3], out, [light * 0.6, light * 0.8, light * 0.8, light * 0.6] as Array[float], tone, mark, tint)
	_face([at[0], at[1], at[2], at[3]] as Array[Vector3], out, [light * 0.8, light * 0.9, light * 0.9, light * 0.8] as Array[float], tone, mark, tint)


## สี่มุมเรียงรอบ หันหน้าไปทาง out
func _face(corners: Array[Vector3], out: Vector3, lights: Array[float], tone: Carpentry.Tone, mark: float, tint: Color) -> void:
	if (corners[2] - corners[0]).cross(corners[3] - corners[1]).dot(out) > 0.0:
		corners.reverse()
		lights.reverse()
	_work._quad(corners, [out, out, out, out] as Array[Vector3], lights, tone, mark, tint)
