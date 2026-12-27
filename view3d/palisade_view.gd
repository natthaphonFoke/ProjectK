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


func _raise(work: Carpentry, wall: PackedVector2Array) -> void:
	var rng := work.rng
	var count := wall.size()
	var is_loop := wall[0].is_equal_approx(wall[-1])
	for i in range(1, count):
		var a := wall[i - 1] * Grid3D.CELL
		var b := wall[i] * Grid3D.CELL
		var long := a.distance_to(b)
		var way := (b - a) / long
		var along := Vector3(way.x, 0, way.y)
		var out := Vector3(way.y, 0, -way.x)
		var basis := Basis(along, Vector3.UP, out)
		var boards := maxi(2, roundi(long / BOARD))
		for k in boards:
			var at := a + way * long * (k + 0.5) / boards
			_board(work, at, basis, out * rng.randf_range(-0.02, 0.02), Vector2(long / boards * 1.04, 0.10), 0.02, rng.randf_range(0.66, 0.84))
		var posts := maxi(1, roundi(long / POST_GAP))
		for k in posts:
			var at := a + way * long * (k + 0.5 + rng.randf_range(-0.06, 0.06)) / posts
			_board(work, at, basis.rotated(Vector3.UP, rng.randf_range(-0.06, 0.06)), out * 0.11, POST, rng.randf_range(0.03, 0.08), rng.randf_range(0.88, 1.0))
		# คานทับหัวเสา เป็นท่อนๆ ปลายชนกันไม่สนิท
		var beams := maxi(1, roundi(long / BEAM_LONG))
		for k in beams:
			var from := a + way * long * k / beams
			var to := a + way * long * (k + 1) / beams
			var middle := (from + to) / 2.0
			var height := Grid3D.height_at(middle / Grid3D.CELL)
			work.box(Vector3(middle.x, height + TOP + rng.randf_range(-0.012, 0.012), middle.y) - out * 0.02, basis.rotated(Vector3.UP, rng.randf_range(-0.012, 0.012)),
				Vector3(from.distance_to(to) + 0.03, BEAM.y, BEAM.x + rng.randf_range(-0.03, 0.03)), Carpentry.Tone.WOOD, rng.randf_range(0.90, 1.02), DRY)
		# เสามุมปิดรอยต่อของคาน
		if i < count - 1 or is_loop or i == count - 1:
			_post(work, b, out)
		if i == 1 and not is_loop:
			_post(work, a, out)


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
