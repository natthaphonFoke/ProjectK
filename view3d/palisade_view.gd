class_name PalisadeView
extends Node3D
## แนวไม้กั้นน้ำกั้นคลื่นริมฝั่ง: เสาตอกเรียงชิดลงน้ำ มีเสาใหญ่คั่นเป็นระยะ คานหนาทับหัวเสา ตามแนวของ Shores

const BED := -1.5
## ใต้ผิวน้ำลงไปแค่นี้ก็มองไม่เห็นแล้ว สีไล่จากแห้งเป็นเปียกจบตรงนี้
const WET_TO := -0.72
const TOP := 0.10
## แผ่นไม้กรุหลังเสา เสายื่นออกมาทุกระยะเท่านี้
const BOARD := 0.26
const POST_GAP := 0.78
const POST := Vector2(0.20, 0.17)
const BEAM := Vector2(0.30, 0.13)
const BEAM_LONG := 1.5
const SEEN := 260.0
## หัวไม้แห้งสีน้ำตาลหม่น โคนไม้เปียกเข้มอมเขียวกลืนไปกับน้ำ
const DRY := Color(0.86, 0.80, 0.80)
const FACE := Color(0.74, 0.72, 0.70)
const WET := Color(0.40, 0.72, 0.70)

var _shores: Shores


func setup(shores: Shores) -> void:
	_shores = shores
	rebuild()


func rebuild() -> void:
	for child in get_children():
		child.queue_free()
	for wall in _shores.walls:
		var work := Carpentry.new()
		work.rng.seed = hash(wall[0])
		_raise(work, wall)
		var node := MeshInstance3D.new()
		node.mesh = work.mesh()
		node.material_override = BuildingModels.thing_material()
		node.visibility_range_end = SEEN
		add_child(node)


## เดินตามแนวโค้ง ทุกชิ้นหันตามโค้ง ณ จุดของมัน
func _raise(work: Carpentry, wall: PackedVector2Array) -> void:
	var rng := work.rng
	var is_loop := wall[0].is_equal_approx(wall[-1])
	var gone := PackedFloat32Array([0.0])
	for i in range(1, wall.size()):
		gone.append(gone[-1] + wall[i - 1].distance_to(wall[i]) * Grid3D.CELL)
	var long := gone[-1]
	var boards := maxi(2, roundi(long / BOARD))
	for k in boards:
		var at := _along(wall, gone, long * (k + 0.5) / boards)
		_board(work, at.origin, _facing(at), _out(at) * rng.randf_range(-0.02, 0.02), Vector2(long / boards * 1.10, 0.11), 0.02, rng.randf_range(0.70, 0.86))
	var posts := maxi(1, roundi(long / POST_GAP))
	for k in posts:
		var at := _along(wall, gone, long * (k + 0.5 + rng.randf_range(-0.06, 0.06)) / posts)
		_board(work, at.origin, _facing(at).rotated(Vector3.UP, rng.randf_range(-0.06, 0.06)), _out(at) * 0.11, POST, rng.randf_range(0.03, 0.08), rng.randf_range(0.90, 1.02))
	# คานทับหัวเสา เป็นท่อนๆ โค้งตามแนว ปลายชนกันไม่สนิท
	var beams := maxi(1, roundi(long / BEAM_LONG))
	for k in beams:
		var line := PackedVector3Array()
		var lift := rng.randf_range(-0.014, 0.014)
		for part in 6:
			var at := _along(wall, gone, clampf(long * (k + part / 5.0) / beams, 0.012, long - 0.012))
			line.append(Vector3(at.origin.x, Grid3D.height_at(at.origin / Grid3D.CELL) + TOP + lift, at.origin.y) - _out(at) * 0.02)
		line[0] = line[0].lerp(line[1], 0.03)
		line[5] = line[5].lerp(line[4], 0.03)
		work.rail(line, Vector2(BEAM.x + rng.randf_range(-0.03, 0.03), BEAM.y), Carpentry.Tone.WOOD, rng.randf_range(0.92, 1.04), DRY)
		if is_loop or k > 0:
			if rng.randf() < 0.4:
				var at := _along(wall, gone, long * k / beams)
				_post(work, at.origin, _out(at))
	if not is_loop:
		for end: float in [0.0, long]:
			var at := _along(wall, gone, end)
			_post(work, at.origin, _out(at))


## จุดบนแนวเมื่อเดินไปแล้วเท่านี้ แกน x ของผลคือทิศของแนว
static func _along(wall: PackedVector2Array, gone: PackedFloat32Array, far: float) -> Transform2D:
	var i := clampi(gone.bsearch(far), 1, wall.size() - 1)
	var part := clampf(inverse_lerp(gone[i - 1], gone[i], far), 0.0, 1.0)
	var way := (wall[i] - wall[i - 1]).normalized()
	# ทิศไล่จากท่อนก่อนไปท่อนถัดไป จึงไม่หักที่รอยต่อ
	if part < 0.5 and i > 1:
		way = way.lerp((wall[i - 1] - wall[i - 2]).normalized(), 0.5 - part).normalized()
	elif part > 0.5 and i < wall.size() - 1:
		way = way.lerp((wall[i + 1] - wall[i]).normalized(), part - 0.5).normalized()
	return Transform2D(way, way.orthogonal(), wall[i - 1].lerp(wall[i], part) * Grid3D.CELL)


static func _out(at: Transform2D) -> Vector3:
	return Vector3(at.x.y, 0, -at.x.x)


static func _facing(at: Transform2D) -> Basis:
	return Basis(Vector3(at.x.x, 0, at.x.y), Vector3.UP, _out(at))


## แผ่นตั้งหนึ่งแผ่น ส่วนที่เห็นไล่สีลงหาน้ำ ส่วนใต้น้ำสีเดียว
func _board(work: Carpentry, at: Vector2, basis: Basis, off: Vector3, size: Vector2, above: float, light: float) -> void:
	var top := Grid3D.height_at(at / Grid3D.CELL) + TOP + above
	var spot := Vector3(at.x, (top + WET_TO) / 2.0, at.y) + off
	work.box(spot, basis, Vector3(size.x, top - WET_TO, size.y), Carpentry.Tone.WOOD, light, FACE, WET)
	work.box(Vector3(spot.x, (WET_TO + BED) / 2.0, spot.z), basis, Vector3(size.x, WET_TO - BED, size.y), Carpentry.Tone.WOOD, light * 0.8, WET)


func _post(work: Carpentry, at: Vector2, out: Vector3) -> void:
	var ground := Grid3D.height_at(at / Grid3D.CELL)
	var spot := Vector3(at.x, 0, at.y) + out * 0.02
	work.pole(spot + Vector3.UP * BED, spot + Vector3.UP * (ground + TOP + 0.12 + work.rng.randf_range(0.0, 0.06)), 0.13, Carpentry.Tone.WOOD, 0.94, FACE)
