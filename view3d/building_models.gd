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
}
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
const OPEN_YARDS: Array[StringName] = [BuildingTypes.PASTURE, BuildingTypes.TRAINING_YARD]

static var _glow := 0.0
static var _materials: Dictionary[BaseMaterial3D, bool] = {}
static var _houses: Dictionary[StringName, Mesh] = {}
## โมเดลที่กำลังลอง ไฟล์ละหลัง ชื่อเดียวกับหลังเดิม ใช้แทนหลังเดิมทันที ลบไฟล์แล้วหลังเดิมกลับมา (tools/blender/try_model.py)
const TRIAL := "res://assets/models/trial/"
## โมเดลบ้านที่อยู่อาศัยแยกตามระดับ เวล 1 (ไม้หลังเล็ก) / เวล 2 (หิน+ไม้ 2 ชั้น) / เวล 3 (คฤหาสน์ใหญ่)
const HOMES_FOLDER := "res://assets/models/homes/"
const TIER1_HOMES: Array[StringName] = [&"t1_wood_thatch", &"t1_wood_shingle", &"t1_log_cabin", &"t1_wood_lean"]
const TIER2_HOMES: Array[StringName] = [&"t2_low_gable", &"t2_stone_timber", &"t2_arcade", &"t2_townhouse", &"t2_harbour"]
const TIER3_VILLA := &"t3_noble_villa"
const TIER3_ESTATE := &"t3_grand_estate"
const TIER3_LOW_MANOR := &"t3_low_manor"
const TIER3_ESTATES: Array[StringName] = [&"t3_low_manor", &"t3_grand_estate"]
const TIER3_COURTYARD := &"t3_courtyard_manor"
## สีหลังคาและบานหน้าต่างของบ้านเวล 1 (โทนไม้/ฟาง/มอสอุ่นละมุน)
const TIER1_COLORS: Array[Array] = [
	[Color("b48c50"), Color("5e7d58")], [Color("8c6446"), Color("567a64")],
	[Color("6a7848"), Color("9e5e44")], [Color("9a6e4c"), Color("4f7a68")]]
## ปากปล่องไฟและคู่สีที่มากับโมเดลที่กำลังลอง
static var _trial_smokes: Dictionary[StringName, Array] = {}
static var _trial_colors: Dictionary[StringName, Array] = {}
## แคชเมช ปากปล่องไฟ และคู่สีของโมเดลบ้านแต่ละระดับใน assets/models/homes/
static var _tiered_meshes: Dictionary[StringName, Mesh] = {}
static var _tiered_smokes: Dictionary[StringName, Array] = {}
static var _tiered_colors: Dictionary[StringName, Array] = {}
## วัสดุแนวภาพวาด แยกตามคู่สี
static var _painted: Dictionary[String, ShaderMaterial] = {}


## หน้าบ้านหันไปทาง +Z จุดศูนย์กลางอยู่กลางที่ดิน
## site คือที่ตั้งของบ้านในย่าน บ้านต่อขึ้นจากชิ้นส่วนให้เข้ากับที่ตั้ง
static func create(building: Building, tier := 0, site: HomeSite = null) -> Node3D:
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
	if building.type == BuildingTypes.COTTAGE:
		var lot_cells := building.block.size if building.is_merged() else building.front()
		return _create_tiered_home(lot_cells, tier, _number_of(building.origin) + building.variant, building.style)
	var kind := _painted_kind(building)
	var colors: Array = WORK_COLORS.get(building.type, [HOME_COLORS, FINE_COLORS, GRAND_COLORS][tier][building.id % HOME_COLORS.size()])
	var holder := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = house(kind)
	colors = _trial_colors.get(kind, colors)
	mesh.material_override = _paint(colors[0], colors[1])
	mesh.position = _painted_offset(building)
	holder.add_child(mesh)
	for top: Vector3 in _trial_smokes.get(kind, PAINTED_CHIMNEYS.get(kind, [])):
		var smoke := Puffs.create(14, 4.5, Color(0.90, 0.90, 0.90, 0.5), 0.85, null)
		smoke.position = top
		holder.add_child(smoke)
	if building.type == BuildingTypes.FARM:
		_add_turning(holder, "Sails", house(&"farm_sails"), Transform3D(Basis.IDENTITY, FARM_MILL_AT + FARM_HUB), mesh.material_override)
	return holder


static func _painted_kind(building: Building) -> StringName:
	if building.type == BuildingTypes.COTTAGE and not building.is_merged():
		return PAINTED_COTTAGES[building.variant]
	return PAINTED_MODELS.get(building.type, PAINTED_BLOCK)


static func _painted_offset(building: Building) -> Vector3:
	return FARM_MILL_AT if building.type == BuildingTypes.FARM else Vector3.ZERO


static func _uses_tiered_home(site: HomeSite) -> bool:
	return site != null and not site.is_afloat() and site.look in [HomeRules.HUT, HomeRules.HOME, HomeRules.TOWN]


## รอยฐานบนพื้นของอาคารนี้ บ้านในย่านมีรอยละเรือน (Footings)
static func feet(building: Building, tier: int, site: HomeSite) -> Array[Transform2D]:
	var found: Array[Transform2D] = []
	if building.type in OPEN_YARDS or (building.is_merged() and not building.is_block_anchor()):
		return found
	var middle := Grid3D.rect_center(building.block) if building.is_merged() else Grid3D.to_world(building.middle())
	var place := Transform3D(Basis(Vector3.UP, building.yaw()), middle)
	if site and not _uses_tiered_home(site):
		for base in HomeBuilder.build(site, tier, _number_of(HomePlan.Lot.of(building).core())).feet:
			found.append(Footings.patch(base, place))
	elif building.type == BuildingTypes.COTTAGE:
		var lot_cells := site.front if site else (building.block.size if building.is_merged() else building.front())
		var w := lot_cells.x * Grid3D.CELL * 0.86
		var d := lot_cells.y * Grid3D.CELL * 0.86
		found.append(Footings.patch(Rect2(-w * 0.5, -d * 0.5, w, d), place))
	else:
		# อ่างน้ำพุเตี้ยกว่าผนัง ดูที่พื้นแทน
		var band := Vector2(-1.0, Footings.LOW) if building.type == BuildingTypes.FOUNTAIN else Footings.WALL
		found.append(Footings.under(house(_painted_kind(building)), place.translated_local(_painted_offset(building)), band))
	return found


## ที่ตั้งของอาคารในฉาก บ้านในย่านไม่ได้ปรับพื้นให้ราบ พื้นบ้านจึงอยู่เกือบเท่าจุดสูงสุดใต้เรือน ฐานหินปิดด้านที่ต่ำ
static func spot_of(building: Building, tier: int, site: HomeSite) -> Vector3:
	var spot := Grid3D.rect_center(building.block) if building.is_merged() else Grid3D.to_world(building.middle())
	if Grid3D.relief == null:
		return spot
	if site == null and not (building.type == BuildingTypes.COTTAGE and building.locked_plot):
		return spot
	var place := Transform3D(Basis(Vector3.UP, building.yaw()), spot)
	var rects: Array[Rect2] = []
	if site and not _uses_tiered_home(site):
		rects = HomeBuilder.build(site, tier, _number_of(HomePlan.Lot.of(building).core())).walls
	else:
		var lot_cells := site.front if site else building.front()
		var w := lot_cells.x * Grid3D.CELL * 0.80
		var d := lot_cells.y * Grid3D.CELL * 0.80
		rects = [Rect2(-w * 0.5, -d * 0.5, w, d)]
	var sum := 0.0
	var count := 0
	var most := -INF
	for walls in rects:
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


## บ้านในย่าน at คือช่องของที่ดิน แปลงเดิมจึงได้หลังเดิมทุกครั้งที่เปิดเกม
static func create_home(site: HomeSite, at: Vector2i, tier: int) -> Node3D:
	var number := _number_of(at)
	if _uses_tiered_home(site):
		return _create_tiered_home(site.front, tier, number, site.style)
	var home := HomeBuilder.build(site, tier, number)
	var colors := HomeBuilder.colors_of(site, number)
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


## โหลดเมช ปากปล่อง และสีของโมเดลบ้านตามระดับจาก assets/models/homes/
static func tiered_mesh(kind: StringName) -> Mesh:
	if not _tiered_meshes.has(kind):
		var packed := load(HOMES_FOLDER + String(kind) + ".glb") as PackedScene
		var scene := packed.instantiate() if packed else null
		if scene:
			var found := scene.find_children("*", "MeshInstance3D", true, false)
			if not found.is_empty():
				_tiered_meshes[kind] = (found[0] as MeshInstance3D).mesh
			_tiered_smokes[kind] = scene.find_children("smoke_*", "", true, false).map(func(top: Node3D) -> Vector3: return top.position)
			var roof := scene.find_children("roof_*", "", true, false)
			var shutter := scene.find_children("shutter_*", "", true, false)
			if not roof.is_empty() and not shutter.is_empty():
				_tiered_colors[kind] = [Color(String(roof[0].name).get_slice("_", 1)), Color(String(shutter[0].name).get_slice("_", 1))]
			scene.free()
	return _tiered_meshes.get(kind, null)


static func _add_tiered_piece(holder: Node3D, kind: StringName, pos: Vector3, yaw: float, scl: float, colors: Array) -> void:
	var shape := tiered_mesh(kind)
	if shape == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = shape
	mi.material_override = _paint(colors[0], colors[1])
	mi.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * scl), pos)
	holder.add_child(mi)
	for top: Vector3 in _tiered_smokes.get(kind, []):
		var smoke := Puffs.create(14, 4.5, Color(0.90, 0.90, 0.90, 0.5), 0.85, null)
		smoke.position = mi.transform * top
		holder.add_child(smoke)


## สร้างโมเดลบ้านตามระดับจริง:
## เวล 1 (tier 0) = กระท่อมไม้หลังเล็ก (1x1 เดี่ยว หรือรวมเป็นกลุ่มหลังเล็ก)
## เวล 2 (tier 1) = บ้านหินผสมไม้ 2 ชั้น (2x2 เป็นมาตรฐาน)
## เวล 3 (tier 2) = คฤหาสน์ใหญ่พร้อมหอคอยและลาน (3x3 / 4x4 หรือวิลล่า 3 ชั้นสำหรับ 2x2)
static func _tiered_color_of(kind: StringName, fallback: Array) -> Array:
	tiered_mesh(kind)
	return _tiered_colors.get(kind, fallback)


static func _create_tiered_home(lot_cells: Vector2i, tier: int, seed_num: int, style: StringName) -> Node3D:
	var holder := Node3D.new()
	var t := clampi(tier, 0, BuildingTypes.MAX_TIER)
	var wx := maxi(lot_cells.x, 1)
	var wy := maxi(lot_cells.y, 1)
	if t == 0:
		# เวล 1: กระท่อมไม้หลังเล็ก 1 ชั้น วางเดี่ยวใน 1x1 หรือจัดกลุ่มหลังเล็กในแปลงใหญ่กว่า
		if wx == 1 and wy == 1:
			var kind := TIER1_HOMES[seed_num % TIER1_HOMES.size()]
			var col := _tiered_color_of(kind, TIER1_COLORS[seed_num % TIER1_COLORS.size()])
			_add_tiered_piece(holder, kind, Vector3.ZERO, 0.0, 0.94, col)
		elif wx * wy == 2:
			var along_x := wx >= wy
			for i in 2:
				var k := (seed_num + i * 3) % TIER1_HOMES.size()
				var kind := TIER1_HOMES[k]
				var col := _tiered_color_of(kind, TIER1_COLORS[k])
				var shift := (-0.94 if i == 0 else 0.94)
				var pos := Vector3(shift, 0.0, 0.06 if i == 0 else -0.06) if along_x else Vector3(0.06 if i == 0 else -0.06, 0.0, shift)
				_add_tiered_piece(holder, kind, pos, -0.05 if i == 0 else 0.06, 0.90, col)
		elif wx == 2 and wy == 2:
			# แปลง 2x2 ที่ยังเป็นเวล 1 แสดงเป็นกระท่อมไม้เล็ก 3 หลังชิดกันอบอุ่น (ยังไม่ใช่บ้านหิน 2 ชั้น)
			var spots: Array[Array] = [
				[Vector3(-0.96, 0.0, 0.84), -0.06, 0.88],
				[Vector3(0.96, 0.0, 0.80), 0.05, 0.88],
				[Vector3(-0.18 if seed_num % 2 == 0 else 0.18, 0.0, -0.92), 0.04 if seed_num % 2 == 0 else -0.04, 0.90],
			]
			for i in spots.size():
				var k := (seed_num + i) % TIER1_HOMES.size()
				var kind := TIER1_HOMES[k]
				var col := _tiered_color_of(kind, TIER1_COLORS[k])
				_add_tiered_piece(holder, kind, spots[i][0], spots[i][1], spots[i][2], col)
		else:
			# แปลงใหญ่กว่า 2x2 ที่ยังเป็นเวล 1: กลุ่มกระท่อมไม้เล็กเรียงในขอบแปลง
			var cols := mini(wx, 3)
			var rows := mini(wy, 3)
			var span_x := wx * Grid3D.CELL - 2.0
			var span_z := wy * Grid3D.CELL - 2.0
			var idx := 0
			for r in rows:
				for c in cols:
					var u := 0.5 if cols == 1 else float(c) / float(cols - 1)
					var v := 0.5 if rows == 1 else float(r) / float(rows - 1)
					var k := (seed_num + idx) % TIER1_HOMES.size()
					var kind := TIER1_HOMES[k]
					var col := _tiered_color_of(kind, TIER1_COLORS[k])
					var pos := Vector3(lerpf(-span_x * 0.5, span_x * 0.5, u), 0.0, lerpf(-span_z * 0.5, span_z * 0.5, v))
					_add_tiered_piece(holder, kind, pos, ((idx % 3) - 1) * 0.05, 0.86, col)
					idx += 1
	elif t == 1:
		# เวล 2: บ้านหินผสมไม้ 2 ชั้น (มาตรฐาน 2x2)
		var base_idx := seed_num % TIER2_HOMES.size()
		var kind := TIER2_HOMES[base_idx]
		var col := _tier2_colors(kind, style, seed_num)
		if wx >= 3 and wy >= 3:
			# แปลง 3x3 หรือ 4x4 เวล 2: บ้านหิน-ไม้ 2 ชั้นคู่กันสองหลังเป็นกลุ่มเรือน
			var second := TIER2_HOMES[(base_idx + 1) % TIER2_HOMES.size()]
			var col2 := _tier2_colors(second, style, seed_num + 1)
			var scl := 0.78 if wx == 3 else 0.96
			var off := 1.48 if wx == 3 else 1.92
			_add_tiered_piece(holder, kind, Vector3(-off, 0.0, 0.35), 0.0, scl, col)
			_add_tiered_piece(holder, second, Vector3(off, 0.0, -0.35), 0.0, scl, col2)
		else:
			var fit := clampf(minf(wx, wy) / 2.0, 0.48, 1.0)
			_add_tiered_piece(holder, kind, Vector3.ZERO, 0.0, fit, col)
	else:
		# เวล 3: คฤหาสน์ใหญ่ (4x4 คฤหาสน์ล้อมลาน / 3x3 สลับระหว่างคฤหาสน์หลังคาเตี้ยกับคฤหาสน์หอคอย / 2x2 วิลล่า 3 ชั้น)
		var col: Array = GRAND_COLORS[seed_num % GRAND_COLORS.size()]
		var estate_kind := TIER3_ESTATES[seed_num % TIER3_ESTATES.size()]
		if wx >= 4 and wy >= 4:
			_add_tiered_piece(holder, TIER3_COURTYARD, Vector3.ZERO, 0.0, 1.0, col)
		elif wx >= 3 and wy >= 3:
			_add_tiered_piece(holder, estate_kind, Vector3.ZERO, 0.0, 1.0, col)
		elif wx * wy >= 6:
			_add_tiered_piece(holder, estate_kind, Vector3.ZERO, 0.0, 0.72, col)
		else:
			var fit := clampf(minf(wx, wy) / 2.0, 0.50, 1.0)
			_add_tiered_piece(holder, TIER3_VILLA, Vector3.ZERO, 0.0, fit, col)
	return holder


static func _tier2_colors(kind: StringName, style: StringName, seed_num: int) -> Array:
	var native := _tiered_color_of(kind, HOME_COLORS[seed_num % HOME_COLORS.size()])
	if style != &"" and HomeBuilder.COLORS.has(style):
		var palette: Array = HomeBuilder.COLORS[style]
		var env: Array = palette[seed_num % palette.size()]
		return [(native[0] as Color).lerp(env[0] as Color, 0.35), (native[1] as Color).lerp(env[1] as Color, 0.35)]
	return native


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
		for file in trials():
			_try_on(StringName(file.get_basename()), load(TRIAL + file) as PackedScene)
	return _houses[kind]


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
		var roof := scene.find_children("roof_*", "", true, false)
		var shutter := scene.find_children("shutter_*", "", true, false)
		if roof and shutter:
			_trial_colors[kind] = [Color(String(roof[0].name).get_slice("_", 1)), Color(String(shutter[0].name).get_slice("_", 1))]
	else:
		push_warning("ข้ามโมเดลทดลอง %s ชื่อไม่ตรงกับอาคารในเกม" % kind)
	if scene:
		scene.free()


## ของตั้งรอบเมืองในไฟล์เดียวกับอาคาร
static func thing(kind: StringName) -> Mesh:
	return house(StringName("q_" + kind))


## วัสดุของอาคารหลังเดิม ใช้เทียบกับโมเดลที่กำลังลอง
static func paint_of(type: StringName) -> ShaderMaterial:
	return _paint(WORK_COLORS[type][0], WORK_COLORS[type][1])


static func thing_material() -> ShaderMaterial:
	return _paint(HOME_COLORS[0][0], HOME_COLORS[0][1])


static func painted_material(roof: Color, shutter: Color) -> ShaderMaterial:
	return _paint(roof, shutter)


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
