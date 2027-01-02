class_name PlotScaffold
extends RefCounted
## นั่งร้านของแปลงใน SimpleTown (T153) สร้างพอดีตัวอาคารแต่ละแบบ ไม้หนาเท่ากันทุกหลัง: เสารอบตัวอาคาร แผ่นไม้เดินได้ทีละชั้น ค้ำยัน และบันไดหน้าบ้าน
## ใช้ช่องสีไม้ของ house.gdshader จึงได้แสงและฝีแปรงชุดเดียวกับอาคาร

## ห่างผนัง ทางเดินกว้าง เสาห่างกันไม่เกิน และความสูงต่อชั้น (หน่วยของฉาก)
const GAP := 0.12
const WALK := 0.42
const SPACING := 1.7
const STOREY := 1.08
const POST := 0.10
const RAIL := 0.07
## หลักรอบแปลงที่รอตัดต้นไม้: สูง เชือกหนา ห่างขอบแปลงเข้ามา และห่างกันไม่เกินกี่ช่อง
const STAKE := 0.95
const ROPE := 0.05
const STAKE_IN := 0.06
const STAKE_EVERY := 1.5
## เสาฝังลงพื้นเผื่อแปลงอยู่บนเนิน
const ROOT := 0.5
## ช่องสีใน house.gdshader: ไม้เสา และแผ่นไม้
const WOOD := 8
const PLANK := 2

static var _made: Dictionary[String, ArrayMesh] = {}


## box คือกรอบของตัวอาคาร (HomesteadModel.body_of) จุดกลางของนั่งร้านคือกลางกรอบที่ระดับพื้น
static func mesh_of(box: AABB) -> ArrayMesh:
	var key := "%.1v" % box.size
	if not _made.has(key):
		_made[key] = _build(box.size.x / 2.0 + GAP, box.size.z / 2.0 + GAP, box.end.y)
	return _made[key]


static func _build(wide: float, deep: float, high: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var storeys := maxi(floori((high - 0.35) / STOREY), 1)
	var top := storeys * STOREY + 0.62
	var x := wide + WALK
	var z := deep + WALK
	# แต่ละด้านคือ [มุมเริ่ม มุมจบ ทิศเข้าหาผนัง]
	var sides: Array[Array] = [[Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(0, 0, -1)], [Vector3(x, 0, z), Vector3(x, 0, -z), Vector3(-1, 0, 0)],
		[Vector3(x, 0, -z), Vector3(-x, 0, -z), Vector3(0, 0, 1)], [Vector3(-x, 0, -z), Vector3(-x, 0, z), Vector3(1, 0, 0)]]
	for side in sides.size():
		var from: Vector3 = sides[side][0]
		var to: Vector3 = sides[side][1]
		var inward: Vector3 = sides[side][2]
		var bays := maxi(ceili(from.distance_to(to) / SPACING), 1)
		for i in bays:
			var foot := from.lerp(to, float(i) / bays)
			_beam(tool, foot + Vector3.DOWN * ROOT, foot + Vector3.UP * top, POST, POST, WOOD, 0.92)
		for storey in range(1, storeys + 1):
			var level := Vector3.UP * storey * STOREY
			var along := from.direction_to(to) * 0.14
			_beam(tool, from - along + level, to + along + level, RAIL, RAIL, WOOD, 1.0)
			_beam(tool, from + level + Vector3.UP * 0.5, to + level + Vector3.UP * 0.5, RAIL * 0.8, RAIL * 0.8, WOOD, 1.05)
			# ด้านหน้าชั้นล่างเว้นไว้ เห็นประตูบ้าน
			if side == 0 and storey == 1 and storeys > 1:
				continue
			for board in 3:
				var shift := inward * (0.10 + board * 0.135)
				_beam(tool, from + level + shift + Vector3.UP * 0.05, to + level + shift + Vector3.UP * 0.05, 0.115, 0.035, PLANK, 0.90 + 0.07 * ((board + side) % 3), 0.2 + 0.3 * board)
		# ค้ำยันไขว้ช่องริม
		var near := from.lerp(to, 1.0 / bays)
		var out := -inward * 0.06
		_beam(tool, from + out + Vector3.UP * 0.06, near + out + Vector3.UP * STOREY, RAIL * 0.8, RAIL * 0.8, WOOD, 0.84)
	# บันไดพาดขึ้นชั้นบนที่มุมขวาด้านหน้า
	var climb := storeys * STOREY + 0.3
	var foot := Vector3(x - 0.55, 0, z + 0.10)
	for rail: float in [-0.19, 0.19]:
		_beam(tool, foot + Vector3(rail, -0.1, 0), foot + Vector3(rail, climb, 0), 0.06, 0.06, PLANK, 1.05)
	for rung in floori(climb / 0.27):
		var at := foot + Vector3.UP * (0.2 + rung * 0.27)
		_beam(tool, at + Vector3.LEFT * 0.19, at + Vector3.RIGHT * 0.19, 0.04, 0.04, PLANK, 1.1)
	return tool.commit()


## หลักไม้ขึงเชือกรอบแปลงที่ยังมีต้นไม้ขวาง (T171) ปักตามความสูงของพื้น place คือที่ตั้งของแปลง
static func stakes_of(building: Building, place: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rect := building.footprint()
	var near := Vector2(rect.position) - Vector2.ONE * (0.5 - STAKE_IN)
	var far := Vector2(rect.end) - Vector2.ONE * (0.5 + STAKE_IN)
	var corners: Array[Vector2] = [near, Vector2(far.x, near.y), far, Vector2(near.x, far.y)]
	for side in corners.size():
		var to := corners[(side + 1) % corners.size()]
		var bays := maxi(ceili(corners[side].distance_to(to) / STAKE_EVERY), 1)
		for i in bays:
			var foot := Grid3D.stand(corners[side].lerp(to, float(i) / bays)) - place
			var next := Grid3D.stand(corners[side].lerp(to, float(i + 1) / bays)) - place
			_beam(tool, foot + Vector3.DOWN * ROOT, foot + Vector3.UP * STAKE, POST, POST, WOOD, 1.0)
			_beam(tool, foot + Vector3.UP * (STAKE - 0.14), next + Vector3.UP * (STAKE - 0.14), ROPE, ROPE, PLANK, 1.35)
	return tool.commit()


## ไม้ท่อนเหลี่ยมจากจุดหนึ่งไปอีกจุด across คือความกว้างแนวราบ
static func _beam(tool: SurfaceTool, from: Vector3, to: Vector3, across: float, thick: float, slot: int, light: float, mark := 0.5) -> void:
	var along := from.direction_to(to)
	var side := (Vector3.RIGHT if absf(along.y) > 0.99 else along.cross(Vector3.UP).normalized()) * across / 2.0
	var up := side.normalized().cross(along).normalized() * thick / 2.0
	var ends: Array[Array] = []
	for end: Vector3 in [from, to]:
		ends.append([end - side - up, end + side - up, end + side + up, end - side + up])
	for i in 4:
		var next := (i + 1) % 4
		_face(tool, ends[0][i], ends[0][next], ends[1][next], ends[1][i], (from + to) / 2.0, slot, light, mark)
	for end: Array in ends:
		_face(tool, end[0], end[1], end[2], end[3], (from + to) / 2.0, slot, light * 0.95, mark)


static func _face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3, slot: int, light: float, mark: float) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var corners: Array[Vector3] = [a, b, c, a, c, d]
	if normal.dot((a + c) / 2.0 - inside) > 0.0:
		# หน้าที่หันออกวนตามเข็มนาฬิกาเมื่อมองจากข้างนอก
		corners = [a, c, b, a, d, c]
	else:
		normal = -normal
	tool.set_normal(normal)
	tool.set_uv(Vector2((slot + 0.5) / 16.0, light * (1.0 + 0.08 * normal.y)))
	tool.set_uv2(Vector2(mark, 0.0))
	for corner in corners:
		tool.add_vertex(corner)
