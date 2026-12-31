class_name Band
extends RefCounted
## วงดนตรีของงานเทศกาล: เครื่องดนตรีสี่ชนิดและท่าเล่นของแต่ละชนิด วางแขนถึงเครื่องจริงและขยับตามจังหวะเพลง
## ลูตกับท่าดีดมีในโมเดลคนอยู่แล้ว อีกสามชนิดปั้นที่นี่ ใช้จานสีเดียวกับตัวคน

enum Part { LUTE, FLUTE, DRUM, FIDDLE }

## ช่องสีใน person.gdshader
const RED := 11
const WOOD := 6
const IRON := 7
const STRAW := 8
const DARK := 9
const WHITE := 12
const LEATHER := 5
## จังหวะที่กลองลงในแปดช่วงของห้องเพลง (make_sounds.py) มือขวาลงจังหวะหนัก
const RIGHT_HITS: Array[int] = [0, 4]
const LEFT_HITS: Array[int] = [3, 6]
const HAND_LENGTH := 0.17

static var _meshes: Dictionary[StringName, ArrayMesh] = {}

var part: Part
var _skeleton: Skeleton3D
var _things := Node3D.new()
var _bow: MeshInstance3D
var _chest := 0


## model คือตัวคน paint คือสีของคนนั้น
func _init(which: Part, model: Node3D, paint: Material) -> void:
	part = which
	_skeleton = model.find_child("Skeleton3D")
	_chest = _skeleton.find_bone("spine")
	_skeleton.add_child(_things)
	if part != Part.LUTE:
		_things.add_child(_show([&"", &"flute", &"drum", &"fiddle"][part], paint))
	if part == Part.FIDDLE:
		_bow = _show(&"bow", paint)
		_things.add_child(_bow)


func remove() -> void:
	_things.queue_free()


## วางแขนหลังแอนิเมชันเดินแล้ว half คือจำนวนครึ่งจังหวะตั้งแต่ต้นเพลง
func play(half: float) -> void:
	if part == Part.LUTE:
		_stand_up()
		return
	var chest := _skeleton.get_bone_global_pose(_chest) * _skeleton.get_bone_global_rest(_chest).affine_inverse()
	_things.transform = chest
	match part:
		Part.FLUTE:
			# นิ้วขยับสลับกันตามโน้ต
			reach(_skeleton, "L", chest * Vector3(0.035, 0.625 + 0.008 * sin(half * PI), 0.215))
			reach(_skeleton, "R", chest * Vector3(-0.030, 0.560 + 0.008 * cos(half * PI), 0.245))
		Part.DRUM:
			reach(_skeleton, "R", chest * Vector3(-0.075, 0.455 + 0.13 * _lift(half, RIGHT_HITS), 0.235))
			reach(_skeleton, "L", chest * Vector3(0.075, 0.455 + 0.13 * _lift(half, LEFT_HITS), 0.235))
		Part.FIDDLE:
			reach(_skeleton, "L", chest * Vector3(0.235, 0.590, 0.215))
			# คันชักไปหนึ่งโน้ต กลับหนึ่งโน้ต
			var stroke := sin(half * PI * 0.5) * 0.075
			var way := Vector3(-0.86, -0.14, 0.48).normalized()
			var hand := Vector3(-0.045, 0.610, 0.245) + way * stroke
			reach(_skeleton, "R", chest * hand)
			_bow.transform = Transform3D(Basis(Quaternion(Vector3.UP, -way)), hand)


## ท่าดีดลูตในโมเดลเป็นท่านั่งข้างกองไฟ ในวงให้ลุกขึ้นยืน ลูตขึ้นตามตัว
func _stand_up() -> void:
	var hips := _skeleton.find_bone("hips")
	var rise := _skeleton.get_bone_rest(hips).origin - _skeleton.get_bone_pose_position(hips)
	_skeleton.set_bone_pose_position(hips, _skeleton.get_bone_rest(hips).origin)
	var lute := _skeleton.find_bone("tool")
	_skeleton.set_bone_pose_position(lute, _skeleton.get_bone_pose_position(lute) + rise)
	for leg: String in ["thighL", "thighR", "shinL", "shinR"]:
		_skeleton.reset_bone_pose(_skeleton.find_bone(leg))


## ปรบมือตามจังหวะ
static func clap(skeleton: Skeleton3D, half: float) -> void:
	var chest := skeleton.get_bone_global_pose(skeleton.find_bone("spine")) * skeleton.get_bone_global_rest(skeleton.find_bone("spine")).affine_inverse()
	var apart := 0.022 + 0.13 * pow(absf(sin(half * PI * 0.5)), 0.7)
	for side: float in [-1.0, 1.0]:
		reach(skeleton, "L" if side > 0.0 else "R", chest * Vector3(side * apart, 0.60, 0.225))


## มืออยู่สูงแค่ไหนก่อนลงจังหวะถัดไป 0 คือแตะหนังกลอง
static func _lift(half: float, hits: Array[int]) -> float:
	var at := fposmod(half, 8.0)
	var next := 9.0
	for hit in hits:
		next = minf(next, fposmod(hit - at, 8.0))
		next = minf(next, fposmod(at - hit, 8.0) * 1.6)
	return clampf(next, 0.0, 1.0)


## งอแขนสองท่อนให้มือไปถึงจุดนี้ ศอกตกลงข้างตัว
static func reach(skeleton: Skeleton3D, side: String, goal: Vector3) -> void:
	var upper := skeleton.find_bone("arm" + side)
	var fore := skeleton.find_bone("fore" + side)
	var from := skeleton.get_bone_global_pose(upper).origin
	var a := skeleton.get_bone_global_rest(upper).origin.distance_to(skeleton.get_bone_global_rest(fore).origin)
	var far := clampf(from.distance_to(goal), absf(a - HAND_LENGTH) + 0.01, a + HAND_LENGTH - 0.004)
	var way := (goal - from).normalized()
	var along := (a * a - HAND_LENGTH * HAND_LENGTH + far * far) / (2.0 * far)
	var out := Vector3(0.75 if side == "L" else -0.75, -1.0, -0.1)
	out = (out - way * out.dot(way)).normalized()
	var elbow := from + way * along + out * sqrt(maxf(a * a - along * along, 0.0))
	_aim(skeleton, upper, from, elbow - from)
	_aim(skeleton, fore, elbow, from + way * far - elbow)


static func _aim(skeleton: Skeleton3D, bone: int, at: Vector3, way: Vector3) -> void:
	var rest := skeleton.get_bone_global_rest(bone).basis.orthonormalized()
	skeleton.set_bone_global_pose(bone, Transform3D(Basis(Quaternion(rest.y, way.normalized())) * rest, at))


static func _show(kind: StringName, paint: Material) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = _mesh(kind)
	made.material_override = paint
	return made


static func _mesh(kind: StringName) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		&"flute":
			var top := Vector3(0, 0.715, 0.165)
			var low := Vector3(0, 0.470, 0.285)
			_rod(tool, top, low, 0.017, 0.021, WOOD)
			_rod(tool, low, low + (low - top).normalized() * 0.03, 0.026, 0.030, STRAW)
			_rod(tool, top, top.lerp(low, 0.12), 0.020, 0.020, STRAW)
			for i in 5:
				var spot := top.lerp(low, 0.36 + 0.11 * i) + Vector3(0, 0.009, 0.017)
				_ball(tool, spot, Vector3.ONE * 0.007, DARK)
		&"drum":
			var way := Vector3(0, 1.0, 0.32).normalized()
			var mid := Vector3(0, 0.365, 0.215)
			_rod(tool, mid - way * 0.075, mid + way * 0.075, 0.125, 0.135, RED)
			_rod(tool, mid + way * 0.060, mid + way * 0.088, 0.146, 0.146, WOOD)
			_rod(tool, mid - way * 0.085, mid - way * 0.060, 0.136, 0.136, WOOD)
			_rod(tool, mid + way * 0.082, mid + way * 0.094, 0.128, 0.128, WHITE)
			# เชือกขึงเป็นฟันปลารอบกลอง และสายคล้องไหล่
			var side := way.cross(Vector3.RIGHT).normalized()
			for i in 16:
				var one := Vector3.RIGHT * cos(TAU * i / 16.0) + side * sin(TAU * i / 16.0)
				var two := Vector3.RIGHT * cos(TAU * (i + 1) / 16.0) + side * sin(TAU * (i + 1) / 16.0)
				var up := 1.0 if i % 2 else -1.0
				_rod(tool, mid + one * 0.138 + way * 0.055 * up, mid + two * 0.138 - way * 0.055 * up, 0.005, 0.005, WHITE)
			_rod(tool, mid + Vector3(0.135, 0.06, 0.0), Vector3(0.10, 0.570, 0.085), 0.010, 0.010, LEATHER)
			_rod(tool, mid + Vector3(-0.135, 0.06, 0.0), Vector3(-0.10, 0.570, 0.085), 0.010, 0.010, LEATHER)
		&"fiddle":
			# ท้ายซออยู่ใต้คางซ้าย คอซอชี้ออกไปข้างหน้า
			var tail := Vector3(0.075, 0.595, 0.135)
			var way := Vector3(0.78, 0.02, 0.50).normalized()
			_ball(tool, tail + way * 0.045, Vector3(0.062, 0.022, 0.058), WOOD)
			_ball(tool, tail + way * 0.115, Vector3(0.048, 0.021, 0.045), WOOD)
			_rod(tool, tail + way * 0.10 + Vector3(0, 0.020, 0), tail + way * 0.262 + Vector3(0, 0.016, 0), 0.010, 0.008, DARK)
			_ball(tool, tail + way * 0.272 + Vector3(0, 0.012, 0), Vector3.ONE * 0.015, WOOD)
			_rod(tool, tail + way * 0.075 + Vector3(-0.022, 0.026, 0.026), tail + way * 0.075 + Vector3(0.022, 0.026, -0.026), 0.005, 0.005, STRAW)
		&"bow":
			# มืออยู่ที่จุดกำเนิด ปลายคันชักชี้ขึ้นแกน Y
			_rod(tool, Vector3(0, -0.03, 0.012), Vector3(0, 0.33, 0.012), 0.006, 0.004, WOOD)
			_rod(tool, Vector3(0, 0.0, -0.006), Vector3(0, 0.32, 0.004), 0.003, 0.003, WHITE)
			_ball(tool, Vector3(0, -0.005, 0.002), Vector3(0.008, 0.018, 0.010), DARK)
	_meshes[kind] = tool.commit()
	return _meshes[kind]


static func _rod(tool: SurfaceTool, from: Vector3, to: Vector3, wide: float, end: float, color: int) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = wide
	shape.top_radius = end
	shape.height = from.distance_to(to)
	shape.radial_segments = 18 if wide > 0.05 else 8
	shape.rings = 0
	_add(tool, shape, Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) * 0.5), color)


static func _ball(tool: SurfaceTool, at: Vector3, size: Vector3, color: int) -> void:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 12
	shape.rings = 6
	_add(tool, shape, Transform3D(Basis.from_scale(size), at), color)


## สีของคนอ่านจาก UV จึงเขียน UV ใหม่ทุกจุดให้ชี้ช่องสีเดียว
static func _add(tool: SurfaceTool, shape: PrimitiveMesh, place: Transform3D, color: int) -> void:
	var parts := shape.get_mesh_arrays()
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	var turn := place.basis.inverse().transposed()
	for i: int in parts[Mesh.ARRAY_INDEX]:
		var normal := (turn * normals[i]).normalized()
		tool.set_uv(Vector2((color + 0.5) / 16.0, 0.86 + 0.14 * normal.y))
		tool.set_normal(normal)
		tool.add_vertex(place * points[i])
