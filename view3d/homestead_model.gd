class_name HomesteadModel
extends RefCounted
## แปลงบ้าน 3x3 ช่อง บ่อน้ำกลางหมู่บ้าน 2x2 ช่อง (tools/blender/homestead.py) โรงตัดไม้และโรงหิน 4x4 ช่อง (lumber_camp.py, stone_yard.py เลเวล 2 works_level2.py) โกดัง 4x4 ช่อง (trial/plot_warehouse.py) ตลาดและศาลากลาง 6x6 ช่อง เหมืองแร่ 4x4 ช่อง (trial/plot_market_6x6.py, plot_town_hall_6x6.py, plot_ore_mine.py) บ้านเลเวล 2 (trial/plot_house1_lv2.py ถึง plot_house4_lv2.py) แต่ละหลังและของแต่ละชิ้นตั้งตามพื้นของตัวเอง
## ชื่อชิ้นในไฟล์: fence_ กับ ground_ ยกตามพื้นทั้งชิ้น จุดว่าง smoke ปากปล่องไฟ fire กองไฟ tree_<ชนิด> ต้นไม้ของเกม (NatureView)

const FILES: Dictionary[StringName, Array] = {
	BuildingTypes.HOMESTEAD: ["homestead_a", "homestead_b", "homestead_c", "homestead_d"],
	BuildingTypes.VILLAGE_WELL: ["village_well"],
	BuildingTypes.LUMBER_CAMP: ["lumber_camp_wide"],
	BuildingTypes.STONE_YARD: ["stone_yard_wide"],
	BuildingTypes.WAREHOUSE: ["warehouse"],
	BuildingTypes.MARKET_SQUARE: ["market_6x6"],
	BuildingTypes.MEETING_HALL: ["town_hall_6x6"],
	BuildingTypes.ORE_MINE: ["ore_mine"],
}
## เลเวล 2 และโรง 3x3 จากเซฟเก่าที่ยังขยายไม่ได้ (Town.widen_old_plots)
## บ้านเลเวล 2 จับคู่กับแบบเดิมที่หน้าตาใกล้กัน เรียงตาม Building.variant
const BETTER: Dictionary[StringName, Array] = {
	BuildingTypes.HOMESTEAD: ["house2_lv2", "house1_lv2", "house3_lv2", "house4_lv2"],
	BuildingTypes.LUMBER_CAMP: ["lumber_camp_2"],
	BuildingTypes.STONE_YARD: ["stone_yard_2"],
}
const OLD: Dictionary[StringName, String] = {BuildingTypes.LUMBER_CAMP: "lumber_camp", BuildingTypes.STONE_YARD: "stone_yard"}
## ตัวอาคารของแปลงที่ชิ้นใหญ่สุดไม่ใช่อาคาร เหมืองมีก้อนหินใหญ่กว่าโรง
const BODIES: Dictionary[StringName, String] = {BuildingTypes.ORE_MINE: "mine_smithy_shed"}
const ROOF := Color(0.6, 0.4, 0.35)
## หลังคาที่ต่างจากแปลงบ้าน ตามภาพที่เจ้าของส่ง: ไม้ทาเขียวเก่า และแผ่นไม้เปลือย (ห้ามดูเป็นกระเบื้อง)
const ROOFS: Dictionary[StringName, Color] = {
	BuildingTypes.LUMBER_CAMP: Color("3f7d5c"),
	BuildingTypes.STONE_YARD: Color("6a5f42"),
	BuildingTypes.WAREHOUSE: Color("5a8fb0"),
	BuildingTypes.MARKET_SQUARE: Color("b05b3e"),
	BuildingTypes.MEETING_HALL: Color("9e4738"),
	BuildingTypes.ORE_MINE: Color("5a534c"),
}
## เลเวล 2 ที่หลังคาเปลี่ยนวัสดุ โรงหินมุงแผ่นหินสีน้ำตาล (เจ้าของสั่ง สีฟ้าเก็บไว้ให้โกดัง) บ้านมุงหินชนวนเทาอมฟ้า
const BETTER_ROOFS: Dictionary[StringName, Color] = {BuildingTypes.STONE_YARD: Color("6b4a35"), BuildingTypes.HOMESTEAD: Color("566775")}
const SHUTTER := Color("5f8a80")
## แปลงบ้านเป็นลานดินของตัวเองเต็มทุกช่อง หญ้าไม่ขึ้นข้างใน (เจ้าของสั่ง) ริมแปลงแหว่งนิดๆ นอกรั้วเป็นหญ้า
const YARD_DIRT := 1.0
const WELL_DIRT := 0.8
const TREE_TINTS: Dictionary[StringName, Color] = {&"p_fruit": Color("93bd62"), &"p_round": Color("f08fa0"), &"p_birch": Color("dc9c66"), &"p_oval": Color("76b06c")}
## มุมที่วัดความสูงใต้ของแต่ละชิ้น หน่วยเป็นช่อง
const CORNERS: Array[Vector2] = [Vector2(-0.5, -0.4), Vector2(0.5, -0.4), Vector2(-0.5, 0.4), Vector2(0.5, 0.4), Vector2.ZERO]


class Part:
	var name: String
	var mesh: Mesh
	var at: Vector3
	var scale: Vector3


static var _parts: Dictionary[String, Array] = {}
static var _flame: QuadMesh
static var _faint: Dictionary[Color, ShaderMaterial] = {}


static func file_of(building: Building) -> String:
	if building.tier > 0 and BETTER.has(building.type):
		return BETTER[building.type][building.variant % BETTER[building.type].size()]
	if OLD.has(building.type) and building.size == BuildingTypes.OLD_SIZES[building.type]:
		return OLD[building.type]
	var files := FILES[building.type]
	return files[building.variant % files.size()]


static func parts_of(file: String) -> Array:
	if not _parts.has(file):
		var found: Array[Part] = []
		var scene := (load("res://assets/models/%s.glb" % file) as PackedScene).instantiate()
		for node: Node3D in scene.get_children():
			var part := Part.new()
			part.name = node.name
			part.mesh = (node as MeshInstance3D).mesh if node is MeshInstance3D else null
			part.at = node.position
			part.scale = node.scale
			found.append(part)
		scene.free()
		_parts[file] = found
	return _parts[file]


## is_faint คือตัวอย่างก่อนวาง เห็นเป็นของจริงแบบจาง
static func create(building: Building, is_faint := false) -> Node3D:
	var holder := Node3D.new()
	var roof: Color = ROOFS.get(building.type, ROOF)
	if building.tier > 0:
		roof = BETTER_ROOFS.get(building.type, roof)
	var paint := BuildingModels.painted_material(roof, SHUTTER)
	if is_faint:
		if not _faint.has(roof):
			_faint[roof] = RoadGhost.faint(paint)
		paint = _faint[roof]
	for part: Part in parts_of(file_of(building)):
		if part.mesh and follows_ground(part):
			# สีที่ a เป็น 0 บอก house.gdshader ให้ยกทุกจุดตามพื้นใต้มัน
			Look.scatter_mesh(holder, part.mesh, [Transform3D(Basis.IDENTITY, part.at)] as Array[Transform3D], [Color(1, 1, 1, 0)] as Array[Color], paint)
		elif part.mesh:
			var body := MeshInstance3D.new()
			body.mesh = part.mesh
			body.material_override = paint
			_stand(holder, body, part)
		elif part.name.begins_with("smoke") and not is_faint:
			_stand(holder, Puffs.create(14, 4.5, Color(0.90, 0.90, 0.90, 0.5), 0.85, null), part)
		elif part.name.begins_with("fire") and not is_faint:
			var flame := MeshInstance3D.new()
			flame.mesh = flame_mesh()
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_stand(holder, flame, part)
	return holder


static func follows_ground(part: Part) -> bool:
	return part.name.begins_with("fence") or part.name.begins_with("ground")


static func _stand(holder: Node3D, node: Node3D, part: Part) -> void:
	node.position = part.at
	node.set_meta(&"rests_at", part.at.y)
	holder.add_child(node)


## กรอบของอาคารหลักในแปลง คือชิ้นที่ใหญ่สุด ใช้ตั้งนั่งร้าน
static func body_of(building: Building) -> AABB:
	var found := AABB()
	for part: Part in parts_of(file_of(building)):
		if part.mesh and not follows_ground(part):
			var box := Transform3D(Basis.from_scale(part.scale), part.at) * part.mesh.get_aabb()
			if BODIES.get(building.type, "") == part.name:
				return box
			if box.get_volume() > found.get_volume():
				found = box
	return found


static func flame_mesh() -> QuadMesh:
	if _flame == null:
		_flame = QuadMesh.new()
		_flame.size = Vector2(0.95, 0.62)
		_flame.center_offset = Vector3(0, 0.37, 0)
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://view3d/flame.gdshader")
		_flame.material = paint
	return _flame


## ตั้งของแต่ละชิ้นบนพื้นใต้ตัวเอง place คือที่ตั้งของแปลงในฉาก เรียกหลังวางและหมุนแปลงแล้ว และทุกครั้งที่พื้นเปลี่ยน
static func settle(model: Node3D, place: Vector3) -> void:
	var turned := Basis(Vector3.UP, model.rotation.y)
	for node: Node3D in model.get_children():
		if not node.has_meta(&"rests_at"):
			continue
		var at := place + turned * Vector3(node.position.x, 0, node.position.z)
		var spot := Vector2(at.x, at.z) / Grid3D.CELL
		var middle := Grid3D.stand(spot).y
		var most := middle
		if node is not CPUParticles3D:
			for corner in CORNERS:
				most = maxf(most, Grid3D.stand(spot + corner).y)
		node.position.y = (most + middle) / 2.0 - place.y + (node.get_meta(&"rests_at") as float)


## ดินของแปลง เท่ากันทุกช่อง
static func dirt_of(building: Building) -> float:
	return WELL_DIRT if building.type == BuildingTypes.VILLAGE_WELL else YARD_DIRT


## ต้นไม้ในแปลง แต่ละต้นคือ [ชนิด จุด (ช่อง) ขนาดและมุม สี]
static func trees_of(building: Building) -> Array[Array]:
	var found: Array[Array] = []
	for part: Part in parts_of(file_of(building)):
		if part.name.begins_with("tree_"):
			var kind := StringName("p_" + part.name.get_slice("_", 1))
			var at := building.middle() + Vector2(part.at.x, part.at.z).rotated(-building.yaw()) / Grid3D.CELL
			found.append([kind, at, Basis(Vector3.UP, building.id * 1.3 + found.size()).scaled(part.scale), TREE_TINTS[kind]])
	return found
