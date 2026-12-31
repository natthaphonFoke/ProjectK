class_name Rocks
extends RefCounted
## หินทุกชนิดในฉาก จาก rocks.glb (tools/blender/rocks.py) ผิวมน มีแบบใกล้และไกล (far_)

const FILE := preload("res://assets/models/rocks.glb")
const CRAGS := 4
const BOULDERS := 4
const PEBBLES := 3
const FACES := 6
const PEAKS := 3
## โขดหินที่มีสายแร่ ใช้ในผืนแร่เยอะ คู่กับปากถ้ำ r_cave
const ORES := 3
## ไกลกว่านี้ใช้แบบหยาบ
const NEAR := 62.0
const SEEN := 260.0
const SMALL_SEEN := 110.0
## ผืนหนึ่งกว้างกี่หน่วย หินในผืนเดียวกันวาดครั้งเดียว
const BLOCK := 44.0

static var _meshes: Dictionary[StringName, Mesh] = {}


static func mesh(part: StringName) -> Mesh:
	if _meshes.is_empty():
		var scene := FILE.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(node.name)] = node.mesh
		scene.free()
	return _meshes[part]


## วางหินแบบเดียวกันในผืนเดียว มีแบบไกลด้วยถ้ามี
static func scatter(parent: Node3D, part: StringName, places: Array[Transform3D], colors: Array[Color]) -> void:
	var near := Look.scatter_mesh(parent, mesh(part), places, colors, Look.rock())
	var far_part := StringName("far_" + part)
	if not _meshes.has(far_part):
		var is_small := part.begins_with("r_pebbles")
		near.visibility_range_end = SMALL_SEEN if is_small else SEEN
		near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if is_small else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		return
	near.visibility_range_end = NEAR
	near.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var far := Look.scatter_mesh(parent, mesh(far_part), places, colors, Look.rock())
	far.visibility_range_begin = NEAR
	far.visibility_range_end = SEEN
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# เงามาจากแบบหยาบเสมอ
	var shade := MultiMeshInstance3D.new()
	shade.multimesh = far.multimesh
	shade.material_override = far.material_override
	shade.visibility_range_end = SEEN
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(shade)


## places คือที่วางของแต่ละแบบทั้งแผนที่ แบ่งเป็นผืนให้เอง
static func spread(parent: Node3D, places: Dictionary[StringName, Array]) -> void:
	for part in places:
		var blocks: Dictionary[Vector2i, Array] = {}
		for place: Transform3D in places[part]:
			blocks.get_or_add(Vector2i((Vector2(place.origin.x, place.origin.z) / BLOCK).floor()), []).append(place)
		for block in blocks:
			var spots: Array[Transform3D] = []
			spots.assign(blocks[block])
			var colors: Array[Color] = []
			for spot in spots:
				colors.append(tint(spot.origin))
			scatter(parent, part, spots, colors)


## แต่ละก้อนสว่างไม่เท่ากันเล็กน้อย
static func tint(at: Vector3) -> Color:
	return Color.WHITE * (0.93 + 0.14 * fposmod(at.x * 0.37 + at.z * 0.61, 1.0))
