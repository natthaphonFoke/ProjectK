class_name RampartModel
extends RefCounted
## ภาพกำแพงหน้าเมือง: ประกอบจากชิ้น (tools/blender/walls.py) หอคอยสังเกตปลายหนึ่ง ประตูกลาง หอธนูอีกปลาย
## แต่ละชิ้นยืนตามพื้นตรงนั้น แนวยาวจึงไม่ต้องปรับพื้นให้ราบทั้งแนว บานประตูเปลี่ยนตาม Ramparts.Gate

const PIECES := preload("res://assets/models/walls.glb")
const DOORS: Dictionary[int, StringName] = {Ramparts.Gate.OPEN: &"open", Ramparts.Gate.SHUT: &"shut", Ramparts.Gate.BROKEN: &"broken"}
## ขอบซุ้มประตูแต่ละเลเวล ซ้ายและขวา (หน่วยในฉาก) กำแพงต่อจากตรงนี้
const GATE_EDGES: Array[Vector2] = [Vector2.ZERO, Vector2(-4.0, 4.0), Vector2(-3.0, 3.0), Vector2(-3.0, 3.0)]
## ครึ่งความกว้างของหอทั้งสอง กำแพงสอดเข้าไปเล็กน้อย
const LOOK_WIDE := 0.8
const ARCHER_WIDE := 1.2
const SECTION := 2.0
## ชิ้นที่ตั้งบนที่ลาดจมลงเล็กน้อย ฐานจึงไม่ลอย
const SINK := 0.06
## ลูกธนูออกจากตรงนี้เหนือพื้นตามเลเวล และความสูงของแถบประตู
const BOW_TOP: Array[float] = [0.0, 3.0, 3.1, 3.0]
const BAR_TOP := 3.6

static var _shapes: Dictionary[StringName, Mesh] = {}
static var _paints: Dictionary[StringName, ShaderMaterial] = {}


static func create(building: Building, gate := Ramparts.Gate.OPEN) -> Node3D:
	var holder := Node3D.new()
	for piece in layout(building):
		_add(holder, piece[0], piece[1], piece[2])
	show_gate(holder, building, gate)
	settle(holder, building)
	return holder


## ชิ้นทั้งหมดของแนวนี้: [ชื่อ, ตำแหน่งตามแนว, ขยายตามแนว]
static func layout(building: Building) -> Array[Array]:
	var level := building.level
	var half := building.front().x * Grid3D.CELL / 2.0
	var look := -half + Ramparts.LOOK_HALF * Grid3D.CELL
	var archer := half - Ramparts.ARCHER_HALF * Grid3D.CELL
	var found: Array[Array] = [[_kind(level, &"gate"), 0.0, 1.0], [_kind(level, &"look"), look, 1.0], [_kind(level, &"archer"), archer, 1.0]]
	for gap: Vector2 in [Vector2(look + LOOK_WIDE, GATE_EDGES[level].x), Vector2(GATE_EDGES[level].y, archer - ARCHER_WIDE)]:
		var count := maxi(roundi((gap.y - gap.x) / SECTION), 1)
		var wide := (gap.y - gap.x) / count
		for i in count:
			# ข้างประตูของกำแพงไม้เป็นทางเดินยิงธนู
			var is_inner := i == (count - 1 if gap.x < 0.0 else 0)
			found.append([_kind(level, &"walk" if level == 1 and is_inner and count > 1 else &"wall"), gap.x + wide * (i + 0.5), wide / SECTION])
	return found


static func show_gate(model: Node3D, building: Building, gate: Ramparts.Gate) -> void:
	var old := model.get_node_or_null(^"Doors")
	if old:
		model.remove_child(old)
		old.free()
	_add(model, _kind(building.level, DOORS[gate]), 0.0, 1.0).name = "Doors"
	settle(model, building)


## ให้ทุกชิ้นลงพื้น เรียกใหม่เมื่อพื้นเปลี่ยน
static func settle(model: Node3D, building: Building) -> void:
	var base := Grid3D.height_at(building.middle())
	for mesh: MeshInstance3D in model.get_children():
		mesh.position.y = _ground(building, mesh.position.x) - base


static func _ground(building: Building, along: float) -> float:
	if Grid3D.relief == null:
		return 0.0
	var sum := 0.0
	for step: float in [-1.0, 0.0, 1.0]:
		sum += Grid3D.height_at(Ramparts.place_of(building, Vector2((along + step * 0.7) / Grid3D.CELL, 0.0)))
	return sum / 3.0 - SINK


## ปลายลูกธนูบนหอธนู
static func bow_place(building: Building) -> Vector3:
	return Grid3D.to_world(Ramparts.archers_of(building)) + Vector3(0, BOW_TOP[building.level], 0)


static func gate_place(building: Building) -> Vector3:
	return Grid3D.to_world(building.middle())


## รอยฐานบนพื้น ชิ้นละรอย ใต้ซุ้มประตูไม่มี
static func feet(building: Building) -> Array[Transform2D]:
	var found: Array[Transform2D] = []
	var basis := Basis(Vector3.UP, building.yaw())
	var place := Transform3D(basis, Grid3D.to_world(building.middle()))
	for piece in layout(building):
		if piece[0] == _kind(building.level, &"gate"):
			var edges := GATE_EDGES[building.level]
			for side in [Vector2(edges.x, -1.3), Vector2(1.3, edges.y)]:
				found.append(Footings.patch(Rect2(side.x, -0.6, side.y - side.x, 1.3), place))
		else:
			_shape(piece[0])
			found.append(Footings.under(_shapes[piece[0]], place * Transform3D(Basis.from_scale(Vector3(piece[2], 1, 1)), Vector3(piece[1], 0, 0))))
	return found


## นั่งร้านตอนสร้างหรือเปลี่ยนเลเวล ตั้งที่ประตูและหอ ตอนซ่อมตั้งที่ประตูอย่างเดียว: [ตำแหน่งตามแนว, ครึ่งกว้าง, สูง]
static func scaffolds(building: Building) -> Array[Array]:
	var found: Array[Array] = []
	for piece in layout(building).slice(0, 1 if building.is_mending else 3):
		var box := _shape(piece[0]).get_aabb()
		found.append([piece[1], box.size.x / 2.0 * 0.96, box.end.y * (0.6 if building.is_mending else 0.94)])
	return found


static func _kind(level: int, part: StringName) -> StringName:
	return StringName("w%d_%s" % [level, part])


static func _add(holder: Node3D, kind: StringName, along: float, wide: float) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = _shape(kind)
	mesh.material_override = _paints[kind]
	mesh.position.x = along
	mesh.scale.x = wide
	holder.add_child(mesh)
	return mesh


static func _shape(kind: StringName) -> Mesh:
	if _shapes.is_empty():
		var scene := PIECES.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_shapes[StringName(node.name)] = node.mesh
			var paint := String(scene.find_children("paint_%s_*" % node.name, "", true, false)[0].name).rsplit("_", true, 2)
			_paints[StringName(node.name)] = BuildingModels.painted_material(Color(paint[1]), Color(paint[2]))
		scene.free()
	return _shapes[kind]
