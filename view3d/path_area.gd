class_name PathArea
extends RefCounted
## ทางแบบเดียวกันที่ชิดหรือทับกัน รวมเป็นผืนเดียว: ขอบนอกเส้นเดียว และแถวขวางทางที่ไม่ซ้อนกัน
## เส้นยาวสุดเป็นแนวหลัก แถวของมันกว้างเต็มผืนตรงที่เส้นอื่นขนานไปด้วย เส้นที่เหลือปูเฉพาะที่ยังว่าง หน่วยเป็นช่อง

## แถวยื่นจากแนวหลักไปทับเส้นที่ขนานกันได้ไกลเท่านี้ และขนานคือทำมุมกันไม่เกินราว 50 องศา
const REACH := 2.4
const PARALLEL := 0.64
## ร่องแคบกว่านี้ระหว่างเส้นถมให้เต็ม
const GROOVE := 0.55
const FINE := 0.06
const BUCKET := 2.0
## รูในผืนที่เล็กกว่านี้ (ช่องกำลังสอง) ไม่นับเป็นขอบ
const SMALL_HOLE := 0.5


## แถวขวางทางหนึ่งแถว
class Row:
	var at: Vector2
	## ทิศที่ทางไป และทิศตามแถว
	var fwd: Vector2
	var across: Vector2
	## ช่วงที่ปูได้ วัดจาก at ตามแถว
	var spans: Array[Vector2] = []
	## ระยะถึงแถวข้างๆ ตรงจุดนี้ของแถว โค้งด้านนอกห่างกว่าด้านใน
	var gap := 0.0
	var turn := 0.0

	func gap_at(off: float) -> float:
		return gap * (1.0 - off * turn)


var lines: Array[RoadLine] = []
## ทางแบบอื่นที่ระบายทีหลัง ทับผืนนี้
var above: Array[RoadLine] = []
var _segments: Dictionary[Vector2i, Array] = {}
var _covers: Dictionary[Vector2i, Array] = {}
var _laid: Dictionary[Vector2i, Array] = {}


func _init(all: Array[RoadLine], over: Array[RoadLine]) -> void:
	lines = all.duplicate()
	above = over
	lines.sort_custom(func(a: RoadLine, b: RoadLine) -> bool: return RoadLine.length_of(a.points) > RoadLine.length_of(b.points))
	for i in lines.size():
		_index(lines[i], i, _segments)
	for i in above.size():
		_index(above[i], i, _covers)


static func _index(line: RoadLine, number: int, into: Dictionary[Vector2i, Array]) -> void:
	for i in range(1, line.points.size()):
		var a := line.points[i - 1]
		var b := line.points[i]
		if a.is_equal_approx(b):
			continue
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(line.width / 2.0 + 0.1)
		for bucket in _buckets(box):
			into.get_or_add(bucket, []).append([a, b, line.width / 2.0, number, (b - a).normalized()])


static func _buckets(box: Rect2) -> Array[Vector2i]:
	var from := Vector2i((box.position / BUCKET).floor())
	return Town.cells_in(Rect2i(from, Vector2i((box.end / BUCKET).floor()) - from + Vector2i.ONE))


static func _bucket(point: Vector2) -> Vector2i:
	return Vector2i((point / BUCKET).floor())


## จุดนี้อยู่ในผืนไหม grow บวกคือเผื่อออกนอกขอบ
func has(point: Vector2, grow := 0.0) -> bool:
	return _hit(_segments, point, grow)


## ถูกทางแบบอื่นที่ใหม่กว่าทับอยู่
func is_covered(point: Vector2, grow := 0.0) -> bool:
	return _hit(_covers, point, grow)


static func _hit(index: Dictionary[Vector2i, Array], point: Vector2, grow: float) -> bool:
	for piece: Array in index.get(_bucket(point), []):
		if Geometry2D.get_closest_point_to_segment(point, piece[0], piece[1]).distance_to(point) <= piece[2] + grow:
			return true
	return false


## เส้นอื่นที่ขนานไปด้วยกันผ่านจุดนี้
func _runs_along(point: Vector2, fwd: Vector2) -> bool:
	for piece: Array in _segments.get(_bucket(point), []):
		if absf(fwd.dot(piece[4])) >= PARALLEL and Geometry2D.get_closest_point_to_segment(point, piece[0], piece[1]).distance_to(point) <= piece[2]:
			return true
	return false


## แถวทั้งหมดของผืน ห่างกันราว step ร่นจากขอบ inset
func rows(step: float, inset: float) -> Array[Row]:
	var found: Array[Row] = []
	_laid.clear()
	for line in lines:
		var long := RoadLine.length_of(line.points)
		var count := maxi(1, roundi(long / step))
		var before: Array[Row] = []
		for i in count:
			var row := Row.new()
			var here := BridgesView._sample(line.points, long * (i + 0.5) / count)
			row.at = here[0]
			row.fwd = here[1]
			row.across = here[1].orthogonal()
			row.gap = long / count
			var ahead := BridgesView._sample(line.points, minf(long * (i + 1.5) / count, long))[1]
			var behind := BridgesView._sample(line.points, maxf(long * (i - 0.5) / count, 0.0))[1]
			row.turn = behind.angle_to(ahead) * -1.0 / (2.0 * row.gap)
			_measure(row, line.width / 2.0, inset)
			before.append(row)
			if not row.spans.is_empty():
				found.append(row)
		# ลงจองหลังครบทั้งเส้น แถวของเส้นเดียวกันจึงไม่บังกันเองตรงโค้ง
		for row in before:
			_claim(row)
	return found


func _measure(row: Row, half: float, inset: float) -> void:
	var ends := Vector2.ZERO
	for side: float in [-1.0, 1.0]:
		var far := half
		var gap := 0.0
		var off := half + FINE
		while off <= REACH:
			# แถวของโค้งวงในไม่ข้ามจุดหมุน
			if 1.0 - side * off * row.turn < 0.35:
				break
			if _runs_along(row.at + row.across * side * off, row.fwd):
				far = off
				gap = 0.0
			else:
				gap += FINE
				if gap > GROOVE:
					break
			off += FINE
		if side < 0.0:
			ends.x = -far + inset
		else:
			ends.y = far - inset
	var start := INF
	var off := ends.x
	while off <= ends.y + FINE:
		var point := row.at + row.across * minf(off, ends.y)
		var is_free := off <= ends.y + FINE * 0.5 and not _is_laid(point) and not is_covered(point)
		if is_free and start == INF:
			start = off
		elif not is_free and start < INF:
			var end := minf(off - FINE, ends.y)
			if end - start > 0.14:
				row.spans.append(Vector2(start, end))
			start = INF
		off += FINE
	if start < INF and ends.y - start > 0.14:
		row.spans.append(Vector2(start, ends.y))


func _claim(row: Row) -> void:
	for span in row.spans:
		var a := row.at + row.across * span.x
		var b := row.at + row.across * span.y
		var piece := [a, b, row.gap * maxf(1.0, maxf(row.gap_at(span.x), row.gap_at(span.y)) / row.gap) * 0.5 + 0.02]
		for bucket in _buckets(Rect2(a, Vector2.ZERO).expand(b).grow(piece[2])):
			_laid.get_or_add(bucket, []).append(piece)


func _is_laid(point: Vector2) -> bool:
	return _hit(_laid, point, 0.0)


## เส้นขอบนอกของผืน ยื่นจากขอบจริง grow เว้นปากทาง ตรงที่ทางแบบอื่นทับ และที่ is_open(จุด) บอก
func rims(grow: float, is_open: Callable) -> Array[PackedVector2Array]:
	var found: Array[PackedVector2Array] = []
	for loop in _outlines(grow):
		var part := PackedVector2Array()
		var fine := loop.duplicate()
		fine.append(loop[0])
		fine = RoadLine.even(fine, 0.1)
		var runs: Array[PackedVector2Array] = []
		for point in fine:
			if _is_mouth(point, grow) or is_covered(point, 0.02) or is_open.call(point):
				if part.size() > 2:
					runs.append(part)
				part = PackedVector2Array()
			else:
				part.append(point)
		if part.size() > 2:
			# วงที่ไม่ขาดตอนต้นกับท้ายเป็นช่วงเดียวกัน
			if not runs.is_empty() and runs[0][0].distance_to(part[-1]) < 0.02:
				part.append_array(runs[0])
				runs[0] = part
			else:
				runs.append(part)
		found.append_array(runs)
	return found


## ปลายเปิดของเส้น คนเดินเข้าออกตรงนี้
func _is_mouth(point: Vector2, grow: float) -> bool:
	for line in lines:
		if line.points.size() < 2:
			continue
		for pair: Array in [[line.points[0], line.points[1]], [line.points[-1], line.points[-2]]]:
			var out: Vector2 = ((pair[0] as Vector2) - pair[1]).normalized()
			var off: Vector2 = point - pair[0]
			# ขอบที่ร่นเข้ามาจบตรงปลายเส้นพอดี ขอบที่ยื่นออกจบเลยปลายไป
			if absf(off.dot(out) - maxf(grow, 0.0)) < 0.07 + maxf(grow, 0.0) and absf(off.dot(out.orthogonal())) < line.width / 2.0 - 0.1 + grow:
				return true
	return false


## รวมพื้นที่ของทุกเส้น ร่องแคบระหว่างเส้นปิดด้วยการขยายออกแล้วหดกลับเท่าเดิม
func _outlines(grow: float) -> Array[PackedVector2Array]:
	var outers: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	const EXTRA := GROOVE / 2.0
	for line in lines:
		if line.points.size() < 2:
			continue
		for shape: PackedVector2Array in Geometry2D.offset_polyline(_shortened(line.points, line.width / 2.0 + grow), line.width / 2.0 + grow + EXTRA, Geometry2D.JOIN_ROUND, Geometry2D.END_SQUARE):
			if Geometry2D.is_polygon_clockwise(shape):
				holes.append(shape)
				continue
			var kept: Array[PackedVector2Array] = []
			for hole in holes:
				kept.append_array(Geometry2D.clip_polygons(hole, shape))
			holes = kept
			var now := shape
			var apart: Array[PackedVector2Array] = []
			for other in outers:
				var joined := Geometry2D.merge_polygons(now, other)
				var solid := joined.filter(func(piece: PackedVector2Array) -> bool: return not Geometry2D.is_polygon_clockwise(piece))
				if solid.size() > 1:
					apart.append(other)
					continue
				now = solid[0]
				holes.append_array(joined.filter(func(piece: PackedVector2Array) -> bool: return Geometry2D.is_polygon_clockwise(piece)))
			apart.append(now)
			outers = apart
	var found: Array[PackedVector2Array] = []
	for outer in outers:
		found.append_array(Geometry2D.offset_polygon(outer, -EXTRA, Geometry2D.JOIN_ROUND))
	for hole in holes:
		var solid := hole.duplicate()
		solid.reverse()
		found.append_array(Geometry2D.offset_polygon(solid, EXTRA, Geometry2D.JOIN_ROUND).filter(func(piece: PackedVector2Array) -> bool: return _area(piece) > SMALL_HOLE))
	return found


## ตัดปลายสองข้างออกข้างละ off ปลายสี่เหลี่ยมที่ขยายออกจึงจบตรงปลายเส้นเดิม
static func _shortened(points: PackedVector2Array, off: float) -> PackedVector2Array:
	var long := RoadLine.length_of(points)
	off = minf(off, long / 2.0 - 0.02)
	if off <= 0.0:
		return points
	var found := PackedVector2Array([BridgesView._sample(points, off)[0]])
	var far := 0.0
	for i in range(1, points.size() - 1):
		far += points[i - 1].distance_to(points[i])
		if far > off + 0.02 and far < long - off - 0.02:
			found.append(points[i])
	found.append(BridgesView._sample(points, long - off)[0])
	return found


static func _area(shape: PackedVector2Array) -> float:
	var twice := 0.0
	for i in shape.size():
		twice += shape[i - 1].cross(shape[i])
	return absf(twice) / 2.0


## เส้นแบบเดียวกันที่แตะกันอยู่กลุ่มเดียวกัน
static func groups_of(all: Array[RoadLine]) -> Array[Array]:
	var groups: Array[Array] = []
	var left := all.duplicate()
	while not left.is_empty():
		var group: Array[RoadLine] = [left.pop_front()]
		var head := 0
		while head < group.size():
			var near: Array[RoadLine] = []
			near.assign(left.filter(func(other: RoadLine) -> bool: return _touch(group[head], other)))
			for other in near:
				left.erase(other)
				group.append(other)
			head += 1
		groups.append(group)
	return groups


static func _touch(a: RoadLine, b: RoadLine) -> bool:
	if a.way != b.way or not a.box.intersects(b.box):
		return false
	var reach := (a.width + b.width) / 2.0 + 0.1
	for pair: Array in [[a, b], [b, a]]:
		for point: Vector2 in pair[0].points:
			if pair[1].box.has_point(point) and pair[1].nearest(point).distance_to(point) < reach:
				return true
	return false
