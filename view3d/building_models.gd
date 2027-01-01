class_name BuildingModels
extends RefCounted
## โมเดลของอาคารแต่ละชนิด ปรับขนาดให้พอดีที่ดินเอง

const FOLDER := "res://assets/models/%s.glb"
const MODELS: Dictionary[StringName, String] = {
	BuildingTypes.TOWN_HALL: "town_hall",
	BuildingTypes.STOREHOUSE: "storehouse",
	BuildingTypes.WOODCUTTER: "woodcutter_lodge",
	BuildingTypes.QUARRY: "stonecutter",
	BuildingTypes.FARM: "farm_barn",
	BuildingTypes.HUNTER: "hunter_lodge",
}
const COTTAGES: Array[String] = ["stone_cottage", "forest_cottage", "harbour_house", "townhouse", "house_arcade", "house_old"]
## บ้านใหญ่จากบ้าน 4 หลัง
const BLOCK := "house_merged"
## สัดส่วนของที่ดินที่ตัวบ้านกินพื้นที่
const FILL := 0.95
## โรงนาของไร่อยู่มุมหลังซ้าย ที่เหลือเป็นแปลงข้าว
const FARM_BARN_SIZE := 3.3
## แนวภาพวาด: หอกังหันของไร่ค่อนไปทางหลังแปลง ข้าวขึ้นชิดผนังรอบตัว และดุมใบพัดเทียบกับหอ
const FARM_MILL_AT := Vector3(-0.95, 0, -0.75)
const FARM_HUB := Vector3(0, 3.73, 1.56)

## ปากปล่องไฟในพิกัดของโมเดล หลังที่ไม่มีชื่อคือไม่มีปล่อง
const CHIMNEYS: Dictionary[String, Array] = {
	"stone_cottage": [Vector3(1.48, 4.2, -0.12)], "forest_cottage": [Vector3(-0.51, 3.4, -0.69)],
	"house_old": [Vector3(1.91, 4.75, 0)], "house_merged": [Vector3(-1.8, 4.95, 0), Vector3(1.79, 4.95, 0)],
	"woodcutter_lodge": [Vector3(-1.72, 3.9, 0)], "stonecutter": [Vector3(-1.4, 3.8, -0.84)],
	"hunter_lodge": [Vector3(-1.44, 4.17, -0.49)],
}

const PAINTED := preload("res://assets/models/houses.glb")
const PAINTED_MODELS: Dictionary[StringName, StringName] = {
	BuildingTypes.TOWN_HALL: &"h_town_hall",
	BuildingTypes.STOREHOUSE: &"h_storehouse",
	BuildingTypes.WOODCUTTER: &"h_woodcutter",
	BuildingTypes.QUARRY: &"h_quarry",
	BuildingTypes.FARM: &"h_farm_mill",
	BuildingTypes.HUNTER: &"h_hunter",
	BuildingTypes.FISHERY: &"h_fishery",
	BuildingTypes.ORCHARD: &"h_orchard",
	BuildingTypes.TRAINING_YARD: &"h_training_yard",
	BuildingTypes.BAKERY: &"h_bakery",
	BuildingTypes.PASTURE: &"h_pasture",
	BuildingTypes.WEAVER: &"h_weaver",
	BuildingTypes.TAVERN: &"h_tavern",
	BuildingTypes.MINE: &"h_mine",
	BuildingTypes.SMITHY: &"h_smithy",
	BuildingTypes.SCHOOL: &"h_school",
	BuildingTypes.CHAPEL: &"h_chapel",
	BuildingTypes.FOUNTAIN: &"h_fountain",
	BuildingTypes.THEATER: &"h_theater",
	BuildingTypes.WATCHTOWER: &"h_watchtower",
	BuildingTypes.CASTLE: &"h_castle",
	BuildingTypes.KITCHEN: &"h_kitchen",
	BuildingTypes.CARVER: &"h_carver",
	BuildingTypes.TAILOR: &"h_tailor",
	BuildingTypes.ARMORY: &"h_armory",
	BuildingTypes.HERBALIST: &"h_apothecary_2x2",
	BuildingTypes.BELL_HALL: &"h_bellhouse",
	BuildingTypes.GUARD_HALL: &"h_guardhouse",
	BuildingTypes.INFIRMARY: &"h_hospital",
	BuildingTypes.POTION_SHOP: &"h_apothecary",
	BuildingTypes.GUILD_HALL: &"h_guild_hall",
	BuildingTypes.ARENA: &"h_arena",
}
## อาคารเลเวล 1 และ 2 (tools/blender/levels.py) ชื่อ l<เลเวล>_<ชนิด> หลังที่ยังไม่มีใช้โมเดลเลเวล 3
const LEVELS := preload("res://assets/models/levels.glb")
## บ้านไม้แนวอื่นและอาคารหลังคาฟาง หญ้า หินชนวนชุดแรก (old_*) เก็บไว้ให้หมู่บ้านอื่น (HomeRules.THEMES) อ่านไฟล์เมื่อใช้ครั้งแรก
const THEMES := "res://assets/models/themes.glb"
const PAINTED_COTTAGES: Array[StringName] = [&"h_stone_cottage", &"h_forest_cottage", &"h_harbour_house", &"h_townhouse", &"h_house_arcade", &"h_house_old"]
const PAINTED_BLOCK := &"h_house_merged"
## พิมพ์ออกมาจาก tools/blender/houses.py
const PAINTED_CHIMNEYS: Dictionary[StringName, Array] = {
	&"h_stone_cottage": [Vector3(-1.05, 3.6, -0.55)],
	&"h_forest_cottage": [Vector3(0.7, 3.7, -0.65)],
	&"h_harbour_house": [Vector3(0.85, 4.3, -0.65)],
	&"h_townhouse": [Vector3(-0.78, 5.3, -0.55)],
	&"h_house_arcade": [Vector3(1.0, 5.0, -0.75)],
	&"h_house_old": [Vector3(-1.15, 3.55, -0.85)],
	&"h_house_merged": [Vector3(2.75, 6.55, -2.5), Vector3(-2.95, 6.5, -2.6), Vector3(-2.75, 5.3, 1.0)],
	&"h_town_hall": [Vector3(1.85, 6.55, -1.2), Vector3(-1.85, 6.5, -1.2)],
	&"h_woodcutter": [Vector3(-1.1, 3.65, -0.75)],
	&"h_quarry": [Vector3(-1.18, 3.45, -0.95)],
	&"h_hunter": [Vector3(0.3, 4.0, -0.75)],
	&"h_bakery": [Vector3(1.22, 2.8, -0.72)],
	&"h_weaver": [Vector3(-1.25, 4.1, -0.95)],
	&"h_tavern": [Vector3(-1.9, 5.8, -1.5), Vector3(1.0, 5.75, -1.6)],
	&"h_smithy": [Vector3(1.05, 3.9, -1.3)],
	&"h_school": [Vector3(2.05, 4.95, -1.75)],
	&"h_castle": [Vector3(2.95, 5.6, -2.55), Vector3(-3.0, 5.2, -2.7)],
}
## สีหลังคาและบานหน้าต่างของบ้าน แต่ละหลังได้คนละคู่
const HOME_COLORS: Array[Array] = [
	[Color("a5705e"), Color("4f8578")], [Color("8a6f69"), Color("5b8f6b")], [Color("8f6c80"), Color("5a7f9a")],
	[Color("ab8a62"), Color("8f5a4e")], [Color("7f7c92"), Color("c08a4a")]]
const WORK_COLORS: Dictionary[StringName, Array] = {
	BuildingTypes.TOWN_HALL: [Color("a8685a"), Color("3f8076")],
	BuildingTypes.STOREHOUSE: [Color("96705e"), Color("4f7f92")],
	BuildingTypes.WOODCUTTER: [Color("7f7160"), Color("6f8f5a")],
	BuildingTypes.QUARRY: [Color("77788a"), Color("5f7f98")],
	BuildingTypes.FARM: [Color("a8805a"), Color("a85a4a")],
	BuildingTypes.HUNTER: [Color("77705a"), Color("5f7f55")],
	BuildingTypes.FISHERY: [Color("4e6e7c"), Color("a85848")],
	BuildingTypes.ORCHARD: [Color("7b7e48"), Color("a65644")],
	BuildingTypes.TRAINING_YARD: [Color("8c5a52"), Color("b5433a")],
	BuildingTypes.BAKERY: [Color("b07a50"), Color("c8923e")],
	BuildingTypes.PASTURE: [Color("9a8a68"), Color("7a9a5a")],
	BuildingTypes.WEAVER: [Color("7a6f98"), Color("5f6fae")],
	BuildingTypes.TAVERN: [Color("9c5a48"), Color("4a7a5a")],
	BuildingTypes.MINE: [Color("a8593c"), Color("6f7f8a")],
	BuildingTypes.SMITHY: [Color("5f5a62"), Color("6fa3b8")],
	BuildingTypes.SCHOOL: [Color("4f7f86"), Color("d0a04a")],
	BuildingTypes.CHAPEL: [Color("4d6f9c"), Color("8a6fae")],
	BuildingTypes.FOUNTAIN: [Color("8a6f69"), Color("6fb7cf")],
	BuildingTypes.THEATER: [Color("9a4a5e"), Color("c8a450")],
	BuildingTypes.WATCHTOWER: [Color("8a4a44"), Color("3f6f9a")],
	BuildingTypes.CASTLE: [Color("44689a"), Color("b0524a")],
	BuildingTypes.KITCHEN: [Color("b85c3c"), Color("5d7c58")],
	BuildingTypes.CARVER: [Color("6d737a"), Color("6c7c66")],
	BuildingTypes.TAILOR: [Color("98525c"), Color("4c7c78")],
	BuildingTypes.ARMORY: [Color("5a5862"), Color("9c4842")],
	BuildingTypes.HERBALIST: [Color("506a78"), Color("a46b48")],
	BuildingTypes.BELL_HALL: [Color("a8483a"), Color("4f7f8c")],
	BuildingTypes.GUARD_HALL: [Color("4a5f80"), Color("c8a050")],
	BuildingTypes.INFIRMARY: [Color("4e7a6d"), Color("9c6652")],
	BuildingTypes.POTION_SHOP: [Color("8a5a78"), Color("a46b48")],
	BuildingTypes.GUILD_HALL: [Color("8e433c"), Color("4f687a")],
	BuildingTypes.ARENA: [Color("b03a34"), Color("4a78a8")],
}
## หลังคาบอกว่าอาคารทำอะไร (เจ้าของสั่ง 31 ธ.ค.): น้ำเงินรักษา เขียวอาหาร แดงต่อสู้ เหลืองที่เหลือ บ้านคนเป็นส้มอิฐ ใช้กับเลเวล 2 และ 3
## โมเดลเลเวล 2 จดสีเดียวกันไว้ใน tools/blender/works.py
const ROOFS: Dictionary[StringName, Color] = {
	BuildingTypes.TOWN_HALL: Color("e2be38"), BuildingTypes.STOREHOUSE: Color("d6b13c"), BuildingTypes.WOODCUTTER: Color("e0bf4a"), BuildingTypes.QUARRY: Color("d2ad40"), BuildingTypes.TAVERN: Color("e4b82e"), BuildingTypes.WEAVER: Color("e4c656"), BuildingTypes.CARVER: Color("d8b23a"), BuildingTypes.TAILOR: Color("e8c244"), BuildingTypes.BELL_HALL: Color("dcb634"), BuildingTypes.MINE: Color("cfa93c"), BuildingTypes.SMITHY: Color("d9ae34"), BuildingTypes.SCHOOL: Color("e6c24a"), BuildingTypes.CHAPEL: Color("dfb93e"), BuildingTypes.FOUNTAIN: Color("d8b648"), BuildingTypes.THEATER: Color("e2b436"), BuildingTypes.CASTLE: Color("dcb02e"),
	BuildingTypes.FARM: Color("4f9a3c"), BuildingTypes.HUNTER: Color("3b8440"), BuildingTypes.FISHERY: Color("38966a"), BuildingTypes.ORCHARD: Color("68a83c"), BuildingTypes.BAKERY: Color("5aa044"), BuildingTypes.PASTURE: Color("4a9444"), BuildingTypes.KITCHEN: Color("3f8f4c"),
	BuildingTypes.INFIRMARY: Color("3f76b8"), BuildingTypes.HERBALIST: Color("3f88b4"), BuildingTypes.POTION_SHOP: Color("3f5cb0"),
	BuildingTypes.TRAINING_YARD: Color("a03436"), BuildingTypes.WATCHTOWER: Color("a83a38"), BuildingTypes.ARMORY: Color("96323a"), BuildingTypes.GUARD_HALL: Color("a23c3e"), BuildingTypes.GUILD_HALL: Color("b0403a"), BuildingTypes.ARENA: Color("b03a34"),
}
## บ้านที่ยกระดับแล้ว หลังคาสีสดและบานหน้าต่างเด่น
const FINE_COLORS: Array[Array] = [
	[Color("4a7f8c"), Color("e0a848")], [Color("b0524a"), Color("4a8f86")], [Color("5a6a9e"), Color("d88a5a")],
	[Color("4f8a68"), Color("d8b050")], [Color("8a5a90"), Color("7fae6a")]]
## คฤหาสน์ หลังคาสีเข้มหรูและบานหน้าต่างสีทอง
const GRAND_COLORS: Array[Array] = [
	[Color("3f5a8a"), Color("f0c050")], [Color("7a3f6a"), Color("f0b85a")], [Color("2f6f6a"), Color("f2c860")],
	[Color("9a3a44"), Color("f0c878")], [Color("4a4f7a"), Color("e8a860")]]

## พื้นบ้านอยู่ระหว่างความสูงเฉลี่ยกับจุดสูงสุดใต้เรือน 0 ถึง 1
const HOME_RISE := 0.75
## ลานโล่งในรั้ว ไม่มีผนังรอบ พื้นสึกตาม GroundView.WEARS แทน
const OPEN_YARDS: Array[StringName] = [BuildingTypes.PASTURE, BuildingTypes.TRAINING_YARD, BuildingTypes.ARENA]

static var _glow := 0.0
static var _materials: Dictionary[BaseMaterial3D, bool] = {}
static var _houses: Dictionary[StringName, Mesh] = {}
static var _singles: Dictionary[StringName, Mesh] = {}
## โมเดลที่กำลังลอง ไฟล์ละหลัง ชื่อเดียวกับหลังเดิม ใช้แทนหลังเดิมทันที ลบไฟล์แล้วหลังเดิมกลับมา (tools/blender/try_model.py)
const TRIAL := "res://assets/models/trial/"
## ปากปล่องไฟและคู่สีที่มากับโมเดลที่กำลังลอง
static var _trial_smokes: Dictionary[StringName, Array] = {}
static var _trial_colors: Dictionary[StringName, Array] = {}
static var _fires: Dictionary[StringName, Array] = {}
## วัสดุแนวภาพวาด แยกตามคู่สี
static var _painted: Dictionary[String, ShaderMaterial] = {}


## หน้าบ้านหันไปทาง +Z จุดศูนย์กลางอยู่กลางที่ดิน
## site คือที่ตั้งของบ้านในย่าน บ้านต่อขึ้นจากชิ้นส่วนให้เข้ากับที่ตั้ง
static func create(building: Building, tier := 0, site: HomeSite = null) -> Node3D:
	if building.type == BuildingTypes.RAMPART:
		return RampartModel.create(building)
	if building.type in BuildingTypes.PLOTS:
		return HomesteadModel.create(building)
	# อาคารรุ่นหลังมีแต่แบบภาพวาด
	if Look.painted or not (MODELS.has(building.type) or building.type == BuildingTypes.COTTAGE):
		return _create_painted(building, tier, site)
	var lot := building.size * Grid3D.CELL * FILL
	var file := MODELS.get(building.type, "") as String
	if building.type == BuildingTypes.COTTAGE:
		file = BLOCK if building.is_merged() else COTTAGES[building.variant]
		if building.is_merged():
			lot *= 2.0
	if building.type == BuildingTypes.FARM:
		lot = FARM_BARN_SIZE
	var scene: Node3D = (load(FOLDER % file) as PackedScene).instantiate()
	var bounds := AABB()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		bounds = bounds.merge(mesh.get_aabb()) if bounds.has_volume() else mesh.get_aabb()
		var material: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		_materials[material] = true
		material.emission_energy_multiplier = _glow
	var scale := minf(lot / bounds.size.x, lot / bounds.size.z)
	var middle := bounds.get_center()
	scene.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(-middle.x, 0, -middle.z) * scale)
	var holder := Node3D.new()
	holder.add_child(scene)
	for top: Vector3 in CHIMNEYS.get(file, []):
		var smoke := Puffs.create(14, 4.5, Color(0.86, 0.86, 0.88, 0.55), 0.85, null)
		smoke.position = scene.transform * top
		holder.add_child(smoke)
	if building.type == BuildingTypes.FARM:
		var corner := (building.size * Grid3D.CELL - FARM_BARN_SIZE) / 2.0 - 0.15
		scene.position += Vector3(-corner, 0, -corner)
	return holder


static func meshes(model: Node3D) -> Array[Node]:
	return model.find_children("*", "MeshInstance3D", true, false)


static func smokes(model: Node3D) -> Array[Node]:
	return model.find_children("*", "CPUParticles3D", false, false)


## โมเดลแนวภาพวาดสร้างตามขนาดจริงของที่ดินแล้ว จึงไม่ต้องปรับขนาด
static func _create_painted(building: Building, tier: int, site: HomeSite) -> Node3D:
	if site:
		return create_home(site, HomePlan.Lot.of(building).core(), tier)
	var kind := _painted_kind(building)
	var colors: Array = WORK_COLORS.get(building.type, [HOME_COLORS, FINE_COLORS, GRAND_COLORS][tier][building.id % HOME_COLORS.size()])
	var holder := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = house(kind)
	colors = _trial_colors.get(kind, colors)
	var roof: Color = colors[0] if String(kind).begins_with("l1_") else ROOFS.get(building.type, colors[0])
	mesh.material_override = _paint(roof, colors[1])
	mesh.position = _painted_offset(building)
	holder.add_child(mesh)
	for top: Vector3 in _trial_smokes.get(kind, PAINTED_CHIMNEYS.get(kind, [])):
		var smoke := Puffs.create(14, 4.5, Color(0.90, 0.90, 0.90, 0.5), 0.85, null)
		smoke.position = top
		holder.add_child(smoke)
	if building.type == BuildingTypes.FARM and kind == PAINTED_MODELS[BuildingTypes.FARM]:
		_add_turning(holder, "Sails", house(&"farm_sails"), Transform3D(Basis.IDENTITY, FARM_MILL_AT + FARM_HUB), mesh.material_override)
	return holder


static func _painted_kind(building: Building) -> StringName:
	if building.type == BuildingTypes.COTTAGE and not building.is_merged():
		return PAINTED_COTTAGES[building.variant]
	return _level_kind(building) if _level_kind(building) else PAINTED_MODELS.get(building.type, PAINTED_BLOCK) as StringName


## ชื่อโมเดลเลเวล 1 หรือ 2 ว่างถ้าเป็นเลเวล 3 หรือยังไม่มีโมเดล
static func _level_kind(building: Building) -> StringName:
	if building.type == BuildingTypes.COTTAGE or building.level >= BuildingLevels.LAST:
		return &""
	house(&"h_town_hall")
	var kind := StringName("l%d_%s" % [building.level, building.type])
	return kind if _houses.has(kind) else &""


static func _painted_offset(building: Building) -> Vector3:
	return FARM_MILL_AT if building.type == BuildingTypes.FARM else Vector3.ZERO


## รอยฐานบนพื้นของอาคารนี้ บ้านในย่านมีรอยละเรือน (Footings)
static func feet(building: Building, tier: int, site: HomeSite) -> Array[Transform2D]:
	var found: Array[Transform2D] = []
	# แปลงบ้านมีลานดินของตัวเอง (HomesteadModel.dirt_of)
	if building.type in OPEN_YARDS or building.type in BuildingTypes.PLOTS or (building.is_merged() and not building.is_block_anchor()):
		return found
	if building.type == BuildingTypes.RAMPART:
		return RampartModel.feet(building)
	var middle := Grid3D.rect_center(building.block) if building.is_merged() else Grid3D.to_world(building.middle())
	var place := Transform3D(Basis(Vector3.UP, building.yaw()), middle)
	if site:
		for base in HomeBuilder.build(site, tier, _number_of(HomePlan.Lot.of(building).core())).feet:
			found.append(Footings.patch(base, place))
	else:
		# อ่างน้ำพุเตี้ยกว่าผนัง ดูที่พื้นแทน
		var band := Vector2(-1.0, Footings.LOW) if building.type == BuildingTypes.FOUNTAIN else Footings.WALL
		found.append(Footings.under(house(_painted_kind(building)), place.translated_local(_painted_offset(building)), band))
	return found


## ที่ตั้งของอาคารในฉาก บ้านในย่านไม่ได้ปรับพื้นให้ราบ พื้นบ้านจึงอยู่เกือบเท่าจุดสูงสุดใต้เรือน ฐานหินปิดด้านที่ต่ำ
static func spot_of(building: Building, tier: int, site: HomeSite) -> Vector3:
	var spot := Grid3D.rect_center(building.block) if building.is_merged() else Grid3D.to_world(building.middle())
	if site == null or Grid3D.relief == null:
		return spot
	var place := Transform3D(Basis(Vector3.UP, building.yaw()), spot)
	var sum := 0.0
	var count := 0
	var most := -INF
	for walls in HomeBuilder.build(site, tier, _number_of(HomePlan.Lot.of(building).core())).walls:
		for corner: Vector2 in [Vector2(0, 0), Vector2(0.5, 0), Vector2(1, 0), Vector2(0, 0.5), Vector2(0.5, 0.5), Vector2(1, 0.5), Vector2(0, 1), Vector2(0.5, 1), Vector2(1, 1)]:
			var at := walls.position + walls.size * corner
			var height := Grid3D.floor_under(place * Vector3(at.x, 0, at.y))
			sum += height
			count += 1
			most = maxf(most, height)
	if count > 0:
		spot.y = lerpf(sum / count, most, HOME_RISE)
	return spot


static func _number_of(at: Vector2i) -> int:
	return absi(hash(at)) % 97


## สร้างภาพของอาคารนี้ได้ทันทีไหม บ้านในย่านที่ยังไม่เคยประกอบต้องรอคิว
static func is_ready(building: Building, tier: int, site: HomeSite) -> bool:
	return site == null or HomeBuilder.is_ready(site, tier, _number_of(HomePlan.Lot.of(building).core()))


static func is_home_ready(site: HomeSite, at: Vector2i, tier: int) -> bool:
	return HomeBuilder.is_ready(site, tier, _number_of(at))


## บ้านในย่าน at คือช่องของที่ดิน แปลงเดิมจึงได้หลังเดิมทุกครั้งที่เปิดเกม
static func create_home(site: HomeSite, at: Vector2i, tier: int) -> Node3D:
	var number := _number_of(at)
	var home := HomeBuilder.build(site, tier, number)
	var colors := home.paint if home.paint else HomeBuilder.colors_of(site, number)
	var holder := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = home.mesh
	mesh.material_override = _paint(colors[0], colors[1])
	holder.add_child(mesh)
	for top in home.smokes:
		var smoke := Puffs.create(14, 4.5, Color(0.90, 0.90, 0.90, 0.5), 0.85, null)
		smoke.position = top
		holder.add_child(smoke)
	if home.sails > 0.0:
		_add_turning(holder, "Sails", thing(&"sails"), Transform3D(Basis.from_scale(Vector3.ONE * home.sails), home.hub), mesh.material_override)
	if home.has_wheel:
		_add_turning(holder, "Wheel", HomeBuilder.mesh_of(&"wheel"), home.wheel, mesh.material_override)
	return holder


## ใบพัดและกังหันน้ำหมุนรอบแกน z ของตัวเอง
static func _add_turning(holder: Node3D, title: String, shape: Mesh, place: Transform3D, paint: Material) -> void:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = shape
	part.material_override = paint
	part.transform = place
	holder.add_child(part)


static func house(kind: StringName) -> Mesh:
	if _houses.is_empty():
		var scene := PAINTED.instantiate()
		for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			_houses[StringName(node.name)] = node.mesh
		scene.free()
		_read_levels()
		for file in trials():
			_try_on(StringName(file.get_basename()), load(TRIAL + file) as PackedScene)
	return _houses[kind]


## จุดว่างในไฟล์บอกสี paint_1_farm_<หลังคา>_<ผ้า> ที่ควันขึ้น smoke_1_farm_0 และกองไฟกลางแจ้ง fire_1_farm_0 ของที่ชื่อ camp_ ไม่มีสีของตัวเอง
static func _read_levels(file: PackedScene = LEVELS) -> void:
	var scene := file.instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var kind := StringName(node.name)
		_houses[kind] = node.mesh
		if String(kind).begins_with("camp_"):
			continue
		var paint := String(scene.find_children("paint_" + kind.trim_prefix("l") + "_*", "", true, false)[0].name).rsplit("_", true, 2)
		_trial_colors[kind] = [Color(paint[1]), Color(paint[2])]
		_trial_smokes[kind] = scene.find_children("smoke_" + kind.trim_prefix("l") + "_*", "", true, false).map(func(top: Node3D) -> Vector3: return top.position)
		_fires[kind] = scene.find_children("fire_" + kind.trim_prefix("l") + "_*", "", true, false).map(func(spot: Node3D) -> Vector3: return spot.position)
	scene.free()


## โมเดลของหมู่บ้านแนวอื่น ใช้แทน house() เมื่อชื่ออาจอยู่ในไฟล์นั้น
static func themed(kind: StringName) -> Mesh:
	house(&"h_town_hall")
	if not _houses.has(kind):
		_read_levels(load(THEMES) as PackedScene)
	return _houses[kind]


## สีหลังคาและผ้าที่มากับโมเดลไม้
static func colors_of(kind: StringName) -> Array:
	themed(kind)
	return _trial_colors[kind]


## ปากปล่องไฟของโมเดลไม้
static func smokes_of(kind: StringName) -> Array:
	themed(kind)
	return _trial_smokes[kind]


## กองไฟกลางแจ้งของอาคารนี้
static func fires_of(building: Building) -> Array:
	return _fires.get(_level_kind(building), [])


static func trials() -> Array[String]:
	var found: Array[String] = []
	found.assign(Array(ResourceLoader.list_directory(TRIAL)).filter(func(file: String) -> bool: return file.ends_with(".glb")))
	return found


## ไฟล์ที่เสียหรือชื่อไม่ตรงถูกข้ามไป เกมยังใช้หลังเดิม
static func _try_on(kind: StringName, file: PackedScene) -> void:
	var scene := file.instantiate() if file else null
	var body := scene.find_child(kind, true, false) as MeshInstance3D if scene else null
	if body and (_houses.has(kind) or kind in PAINTED_MODELS.values()):
		_houses[kind] = body.mesh
		_trial_smokes[kind] = scene.find_children("smoke_*", "", true, false).map(func(top: Node3D) -> Vector3: return top.position)
		_read_colors(kind, scene)
	else:
		push_warning("ข้ามโมเดลทดลอง %s ชื่อไม่ตรงกับอาคารในเกม" % kind)
	if scene:
		scene.free()


## ของตั้งรอบเมืองในไฟล์เดียวกับอาคาร
static func thing(kind: StringName) -> Mesh:
	return house(StringName("q_" + kind))


## โมเดลที่แยกไฟล์ของตัวเองใน assets/models ชื่อไฟล์คือชื่อโมเดล
static func single(kind: StringName) -> Mesh:
	if not _singles.has(kind):
		var scene := (load("res://assets/models/%s.glb" % kind) as PackedScene).instantiate()
		_singles[kind] = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		_read_colors(kind, scene)
		scene.free()
	return _singles[kind]


## สีหลังคาและบานหน้าต่างที่มากับไฟล์โมเดล อยู่ในชื่อของจุดว่าง
static func _read_colors(kind: StringName, scene: Node) -> void:
	var roof := scene.find_children("roof_*", "", true, false)
	var shutter := scene.find_children("shutter_*", "", true, false)
	if roof and shutter:
		_trial_colors[kind] = [Color(String(roof[0].name).get_slice("_", 1)), Color(String(shutter[0].name).get_slice("_", 1))]


## อาคารหนึ่งหลังพร้อมสีของมันเอง ใช้ในฉากเล็กนอกเมือง
static func stand(kind: StringName) -> MeshInstance3D:
	var body := MeshInstance3D.new()
	body.mesh = house(kind) if kind in PAINTED_MODELS.values() else single(kind)
	var colors: Array = _trial_colors.get(kind, HOME_COLORS[0])
	body.material_override = _paint(colors[0], colors[1])
	return body


## วัสดุของอาคารหลังเดิม ใช้เทียบกับโมเดลที่กำลังลอง
static func paint_of(type: StringName) -> ShaderMaterial:
	return _paint(WORK_COLORS[type][0], WORK_COLORS[type][1])


static func thing_material() -> ShaderMaterial:
	return _paint(HOME_COLORS[0][0], HOME_COLORS[0][1])


static func painted_material(roof: Color, shutter: Color) -> ShaderMaterial:
	return _paint(roof, shutter)


## หินสลักทั้งชิ้น เก็บรวมกับสีบ้านเพื่อให้ได้ฤดู แสง และเวลาชุดเดียวกันทุกเฟรม
static func carved_material(stone: Color) -> ShaderMaterial:
	var key := "carved_" + stone.to_html(false)
	if not _painted.has(key):
		var made: ShaderMaterial = _paint(stone, stone).duplicate()
		made.set_shader_parameter(&"carved", true)
		_painted[key] = made
	return _painted[key]


static func _paint(roof: Color, shutter: Color) -> ShaderMaterial:
	var key := "%s_%s" % [roof.to_html(false), shutter.to_html(false)]
	if not _painted.has(key):
		var made := ShaderMaterial.new()
		made.shader = preload("res://view3d/painted/house.gdshader")
		made.set_shader_parameter(&"roof", roof)
		made.set_shader_parameter(&"shutter", shutter)
		made.set_shader_parameter(&"noise", GroundView.create_noise())
		made.set_shader_parameter(&"glow", _glow)
		_painted[key] = made
	return _painted[key]


## ลมพัดเถาวัลย์และผืนธงบนผนัง
static func advance(now: float) -> void:
	for material: ShaderMaterial in _painted.values():
		material.set_shader_parameter(&"now", now)


## แสงจากหน้าต่าง 0 คือกลางวัน
static func set_glow(energy: float) -> void:
	_glow = energy
	for material in _materials:
		material.emission_energy_multiplier = energy
	for material: ShaderMaterial in _painted.values():
		material.set_shader_parameter(&"glow", energy)
