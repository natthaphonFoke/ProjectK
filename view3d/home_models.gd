class_name HomeModels
extends RefCounted
## โมเดลของบ้านในย่านที่ระบายไว้ หนึ่งแบบต่อหน้าตา (HomeRules) และขนาดที่ดิน สร้างจาก tools/blender/homes.py

const FILE := preload("res://assets/models/homes.glb")
## โมเดลที่ใช้ได้ของแต่ละหน้าตาและขนาด (กว้างxลึก) ชื่อที่ขึ้นต้นด้วย h_ อยู่ในไฟล์อาคาร
const MODELS: Dictionary[StringName, Array] = {
	&"hut_1x1": [&"hut_1x1_0", &"hut_1x1_1"], &"hut_2x1": [&"hut_2x1_0"], &"hut_1x2": [&"hut_1x2_0"],
	&"hut_2x2": [&"hut_2x2_0", &"h_forest_cottage"], &"hut_3x2": [&"hut_3x2_0"], &"hut_2x3": [&"hut_2x3_0"], &"hut_3x3": [&"hut_3x3_0"],
	&"hut_4x4": [&"h_house_merged"],
	&"home_1x1": [&"home_1x1_0", &"home_1x1_1"], &"home_2x1": [&"home_2x1_0", &"home_2x1_1"], &"home_1x2": [&"home_1x2_0", &"home_1x2_1"],
	&"home_2x2": [&"h_stone_cottage", &"h_harbour_house", &"h_house_arcade", &"h_house_old", &"h_townhouse"],
	&"home_3x2": [&"home_3x2_0", &"home_3x2_1"], &"home_2x3": [&"home_2x3_0"], &"home_3x3": [&"home_3x3_0", &"home_3x3_1"],
	&"home_4x4": [&"h_house_merged"],
	&"town_1x1": [&"town_1x1_0", &"town_1x1_1"], &"town_2x1": [&"town_2x1_0", &"town_2x1_1"], &"town_1x2": [&"town_1x2_0", &"town_1x2_1"],
	&"town_2x2": [&"town_2x2_0", &"town_2x2_1", &"town_2x2_2"], &"town_3x2": [&"town_3x2_0"], &"town_2x3": [&"town_2x3_0"],
	&"town_3x3": [&"town_3x3_0", &"town_3x3_1"], &"town_4x4": [&"town_4x4_0"],
	&"shore_1x1": [&"shore_1x1_0"], &"shore_2x1": [&"shore_2x1_0"], &"shore_1x2": [&"shore_1x2_0"], &"shore_2x2": [&"shore_2x2_0"],
	&"shore_3x2": [&"shore_3x2_0"], &"shore_2x3": [&"shore_2x3_0"], &"shore_3x3": [&"shore_3x3_0"],
	&"belfry_2x2": [&"belfry_2x2_0"], &"belfry_3x3": [&"belfry_3x3_0"],
	&"mill_2x2": [&"mill_2x2_0"], &"mill_3x3": [&"mill_3x3_0"],
}
## ดุมใบพัดของบ้านกังหัน และใบพัดใหญ่กว่ากังหันน้อยกี่เท่า
const HUBS: Dictionary[StringName, Vector3] = {&"mill_2x2_0": Vector3(-0.35, 3.28, 0.92), &"mill_3x3_0": Vector3(-0.95, 3.88, 0.85)}
const SAIL_SIZES: Dictionary[StringName, float] = {&"mill_2x2_0": 2.0, &"mill_3x3_0": 2.4}
## พิมพ์ออกมาจาก tools/blender/homes.py
const CHIMNEYS: Dictionary[StringName, Array] = {
	&"town_1x1_0": [Vector3(0.45, 5.28, -0.45)],
	&"town_1x1_1": [Vector3(-0.55, 4.1, -0.5)],
	&"town_2x1_0": [Vector3(-0.85, 5.43, -0.45), Vector3(1.55, 4.1, -0.5)],
	&"town_2x1_1": [Vector3(-1.55, 4.15, -0.5)],
	&"town_1x2_0": [Vector3(0.42, 5.38, -0.9)],
	&"town_1x2_1": [Vector3(-0.55, 4.05, 0.4)],
	&"town_2x2_0": [Vector3(-1.5, 5.43, -0.3), Vector3(1.52, 4.2, -0.2)],
	&"town_2x2_1": [Vector3(-0.1, 5.23, -0.2)],
	&"town_2x2_2": [Vector3(-1.5, 4.75, -0.5), Vector3(1.5, 4.7, -0.5)],
	&"town_3x2_0": [Vector3(-2.5, 4.25, -0.1), Vector3(-0.4, 5.38, -0.2), Vector3(2.6, 5.33, -0.1)],
	&"town_2x3_0": [Vector3(-1.5, 5.43, 1.0), Vector3(1.5, 4.1, 1.0), Vector3(-1.5, 4.1, -1.9)],
	&"town_3x3_0": [Vector3(-2.45, 5.43, 0.9), Vector3(1.3, 5.38, 0.9), Vector3(-2.4, 4.12, -2.2), Vector3(0.9, 3.9, -2.4)],
	&"town_3x3_1": [Vector3(-2.4, 4.87, -0.4), Vector3(2.4, 4.87, -0.4)],
	&"town_4x4_0": [Vector3(-3.3, 5.43, 2.0), Vector3(0.4, 5.43, 1.9), Vector3(3.3, 5.43, 2.0), Vector3(-3.4, 4.3, -2.6), Vector3(3.4, 4.3, -2.6), Vector3(-1.7, 4.3, -3.3)],
	&"home_1x1_0": [Vector3(-0.42, 3.87, -0.4)],
	&"home_1x1_1": [Vector3(-0.52, 3.05, -0.5)],
	&"home_2x1_0": [Vector3(0.45, 3.99, -0.5)],
	&"home_2x1_1": [Vector3(1.1, 2.81, -0.4)],
	&"home_1x2_0": [Vector3(0.38, 4.13, -0.9)],
	&"home_1x2_1": [Vector3(-0.42, 4.0, 0.3)],
	&"home_3x2_0": [Vector3(-2.1, 4.37, -1.2), Vector3(2.1, 4.28, -1.0)],
	&"home_3x2_1": [Vector3(-2.35, 2.98, -0.9), Vector3(2.35, 2.98, -0.9)],
	&"home_2x3_0": [Vector3(1.3, 4.44, -1.9), Vector3(-1.35, 4.09, 0.2)],
	&"home_3x3_0": [Vector3(-2.1, 4.68, -2.0), Vector3(2.1, 4.63, -2.0), Vector3(-2.3, 4.23, 0.3)],
	&"home_3x3_1": [Vector3(-2.1, 4.58, -2.1)],
	&"hut_1x1_0": [Vector3(0.36, 2.62, -0.4)],
	&"hut_1x1_1": [Vector3(-0.42, 2.58, -0.42)],
	&"hut_2x1_0": [Vector3(-1.1, 2.7, -0.42)],
	&"hut_1x2_0": [Vector3(0.36, 2.73, -1.0)],
	&"hut_2x2_0": [Vector3(-1.0, 3.1, -0.95)],
	&"hut_3x2_0": [Vector3(-2.05, 3.05, -1.05)],
	&"hut_2x3_0": [Vector3(0.85, 3.07, -1.85)],
	&"hut_3x3_0": [Vector3(-1.95, 3.23, -2.0)],
	&"shore_1x1_0": [Vector3(0.34, 3.21, -0.45)],
	&"shore_2x1_0": [Vector3(-1.15, 4.26, -0.45)],
	&"shore_1x2_0": [Vector3(0.32, 4.35, -0.9)],
	&"shore_2x2_0": [Vector3(-1.2, 4.6, -1.0)],
	&"shore_3x2_0": [Vector3(-2.1, 4.55, -1.0), Vector3(2.1, 3.4, -1.1)],
	&"shore_2x3_0": [Vector3(1.0, 4.8, -2.0)],
	&"shore_3x3_0": [Vector3(-2.1, 4.88, -2.0), Vector3(2.2, 3.28, -1.8)],
	&"mill_3x3_0": [Vector3(2.2, 2.93, -2.0)],
}

static var _meshes: Dictionary[StringName, Mesh] = {}


## โมเดลของที่ดินผืนนี้ เลือกจากตำแหน่งจึงเหมือนเดิมทุกครั้งที่เปิดเกม
static func model_of(look: StringName, front: Vector2i, origin: Vector2i) -> StringName:
	var choices: Array = MODELS["%s_%dx%d" % [look, front.x, front.y]]
	return choices[_pick(origin, 3) % choices.size()]


## กลับซ้ายขวาครึ่งหนึ่งของบ้าน แบบเดียวกันจึงดูไม่ซ้ำ บ้านกังหันไม่กลับเพราะใบพัดจะหมุนผิดทาง
static func is_flipped(look: StringName, origin: Vector2i) -> bool:
	return look != HomeRules.MILL and _pick(origin, 11) % 2 == 1


static func mesh_of(model: StringName) -> Mesh:
	if model.begins_with("h_"):
		return BuildingModels.house(model)
	if _meshes.is_empty():
		var scene := FILE.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[StringName(node.name)] = node.mesh
		scene.free()
	return _meshes[model]


static func chimneys(model: StringName) -> Array:
	return BuildingModels.PAINTED_CHIMNEYS.get(model, []) if model.begins_with("h_") else CHIMNEYS.get(model, [])


static func _pick(origin: Vector2i, salt: int) -> int:
	return absi(hash(Vector3i(origin.x, origin.y, salt)))
