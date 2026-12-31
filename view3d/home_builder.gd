class_name HomeBuilder
extends RefCounted
## ต่อบ้านในย่านทีละหลังจากชิ้นส่วน (tools/blender/home_parts.py) ให้เข้ากับที่ดิน บ้านข้างๆ และสิ่งแวดล้อม
## บ้านหนึ่งแปลงเป็นเรือนแคบๆ หลายหลังซ้อนกัน สูงไม่เท่ากัน ด้านที่ติดบ้านอื่นชิดกันจนเห็นเป็นหมู่เดียว ที่เหลือเป็นสวน

const FILE := preload("res://assets/models/home_parts.glb")
## เต็นท์ของคนที่เพิ่งเช่าที่ (Leases) กางหลังหนึ่งต่อที่ดินราวเท่านี้ช่อง
const TENT := preload("res://assets/models/h_tent.glb")
const TENT_SIZE := 3.5
const MOST_TENTS := 3
## ช่องสีของผ้าใบใน house.gdshader: ครีม ฟาง แดงอิฐ
const CANVAS: Array[int] = [12, 12, 15, 14]
## ขนาดของชิ้นส่วน ต้องตรงกับ home_parts.py
const GROUND := 1.30
const UPPER := 1.15
const PITCH := 1.12
const OVER := 0.24
const HALVES: Array[float] = [0.75, 1.0, 1.3, 1.65]
## ชั้นบนยื่นเลยชั้นล่างทางหน้าบ้านชั้นละเท่านี้
const JETTY := 0.08
## ชิดบ้านข้างๆ โดยล้ำเข้าไปนิดหนึ่ง ด้านที่โล่งเว้นไว้
const FLUSH := 0.05
const APART := 0.24
const DECK := 0.16
## พื้นไม้ใต้บ้านที่อยู่เหนือน้ำ
const FLOOR := 0.05
## ของในสวนแตะพื้นแคบกว่าที่ที่มันจองไว้
const THING_FOOT := 0.4
const WATER_BED := -2.6

## สีหลังคากับบานหน้าต่างของแต่ละแนว บ้านในละแวกเดียวกันใช้สีเดียวกันแต่เข้มอ่อนไม่เท่ากัน
const COLORS: Dictionary[StringName, Array] = {
	HomeRules.STREET: [[Color("7c414c"), Color("4f8578")], [Color("6b3c50"), Color("5b8f6b")], [Color("86504c"), Color("4f7f8a")],
		[Color("9a5f45"), Color("5b8f6b")], [Color("6f5470"), Color("b98a45")], [Color("5a6a80"), Color("9a5a4a")]],
	HomeRules.LAKE: [[Color("1c5c70"), Color("4f8a78")], [Color("1f4b60"), Color("3f7d78")], [Color("27665f"), Color("5a7f6a")], [Color("3a4f58"), Color("4a7a70")]],
	HomeRules.CRAG: [[Color("56567a"), Color("4f8578")], [Color("4b5272"), Color("8a5a72")], [Color("675f82"), Color("5a7f9a")]],
	HomeRules.WOODS: [[Color("5c6843"), Color("8f5a4e")], [Color("6a5d42"), Color("4f7f6a")], [Color("4f5e42"), Color("a8804a")]],
	HomeRules.FIELD: [[Color("a5705e"), Color("4f8578")], [Color("9a6a50"), Color("5a7f9a")], [Color("ab8a62"), Color("8f5a4e")]],
	HomeRules.MAGE: [[Color("4a5684"), Color("c9a04c")]],
}
## บ้านเลเวล 2 ของหมู่บ้าน: หลังคากระเบื้องส้มอิฐ เข้มอ่อนต่างกันเล็กน้อย กับบานหน้าต่าง
const WOODEN_COLORS: Array[Array] = [
	[Color("b85c3c"), Color("5b7b66")], [Color("c26a42"), Color("4f8a86")], [Color("ab5238"), Color("4f7f92")], [Color("bd6440"), Color("4f8a86")],
	[Color("a85a3f"), Color("5b7b66")], [Color("c4714a"), Color("4f7f92")]]
## บ้านเลเวล 2 ที่เจ้าของเลือก (l2_*) ตามขนาดที่ดินเป็นช่อง หลังที่ต่อเติมแล้วเป็นแบบลำดับเดียวกันใน WOODEN_UP ซึ่งสูงกว่า
const WOODEN: Dictionary[StringName, Array] = {
	&"s": [&"st_s_gable"], &"w": [&"st_w_long"], &"m": [&"st_m_cross", &"fan_tree", &"fan_hat"], &"b": [&"st_b_long"]}
const WOODEN_UP: Dictionary[StringName, Array] = {
	&"s": [&"fan_slim"], &"w": [&"fan_tower"], &"m": [&"fan_tall", &"fan_hat", &"fan_tower"], &"b": [&"st_b_up"]}
## บ้านไม้ของหมู่บ้านแนวอื่น (HomeRules.THEMES) ย่อให้พอดีที่ดิน
const WOODEN_THEMES: Dictionary[StringName, Array] = {
	HomeRules.FIELD: [&"home_long", &"home_round", &"home_stack"], HomeRules.LAKE: [&"home_pier", &"home_keel", &"home_net"],
	HomeRules.WOODS: [&"home_log", &"home_tent", &"home_slope"], HomeRules.CRAG: [&"home_ledge", &"home_keep", &"home_cave"]}
## บ้านไม้ห่างขอบที่ดินเท่านี้
const WOODEN_EDGE := 0.18
## ผนังชั้นล่าง ชั้นบน และเพิง ของแต่ละแนว: t กรอบไม้ s หิน w ปูนบนตีนหิน p ไม้กระดาน
const WALLS: Dictionary[StringName, Array] = {
	HomeRules.STREET: ["sstw", "ttt", "ps"], HomeRules.LAKE: ["tttws", "tttt", "p"], HomeRules.CRAG: ["s", "sss", "s"],
	HomeRules.WOODS: ["spp", "ppt", "p"], HomeRules.FIELD: ["twws", "ttw", "pt"]}
## โอกาสที่เรือนหนึ่งหลังมุงฟาง
const THATCH: Dictionary[StringName, float] = {
	HomeRules.STREET: 0.0, HomeRules.LAKE: 0.0, HomeRules.CRAG: 0.0, HomeRules.WOODS: 0.55, HomeRules.FIELD: 1.0}
## จำนวนชั้นของบ้านแต่ละขั้น: x ชั้นที่พบทั่วไป y โอกาสสูงกว่านั้นหนึ่งชั้น หมู่บ้านเริ่มต้นจึงเตี้ย มีสองชั้นแซมบ้าง
const STOREYS: Dictionary[StringName, Array] = {
	HomeRules.HUT: [Vector2(1, 0.0), Vector2(1, 0.2), Vector2(1, 0.5)],
	HomeRules.HOME: [Vector2(1, 0.25), Vector2(1, 0.6), Vector2(2, 0.12)],
	HomeRules.TOWN: [Vector2(1, 0.7), Vector2(2, 0.1), Vector2(2, 0.4)],
	HomeRules.SHORE: [Vector2(1, 0.45), Vector2(1, 0.7), Vector2(2, 0.12)],
	HomeRules.WHEEL: [Vector2(1, 0.25), Vector2(1, 0.6), Vector2(2, 0.12)]}
const TALLEST := 3
## alpha ของสีจุดที่บอก house.gdshader ว่าโคนผนังมีคราบน้ำ
const SOAKED := 0.5
## ช่องว่างริมถนนที่แคบกว่านี้ไม่แทรกเรือน
const NARROW := 0.85
## โอกาสที่เรือนในย่านร้านค้ามีหน้าร้าน ป้ายมีกี่ตรา และแขวนสูงจากพื้นเท่าไร
const SHOPS := 0.62
const TRADES := 6
const SIGN_AT := 1.66
## ขั้นที่เป็นคฤหาสน์ ความสูงของขอบหน้าต่างชั้นล่างกับชั้นบน และของหลังคาคลุมประตู
const GRAND := 2
const SILL := 0.50
const UPPER_SILL := 0.42
const HOOD_AT := 1.20
## ตัวเรือนกินที่กี่ส่วนของหน้ากว้าง ที่เหลือเป็นสวน
const FULLNESS: Dictionary[StringName, float] = {HomeRules.HUT: 0.60, HomeRules.HOME: 0.70, HomeRules.TOWN: 0.88, HomeRules.SHORE: 0.93, HomeRules.WHEEL: 0.74}

## ทรงของเรือน: ธรรมดา ผอมสูงหลังคาแหลม เตี้ยอ้วนกว้าง และใหญ่ทั้งกว้างทั้งสูง
enum Form { PLAIN, TOWER, STOUT, HALL }
const WIDTHS: Array[Vector2] = [Vector2(1.45, 2.0), Vector2(1.05, 1.35), Vector2(1.9, 3.2), Vector2(2.6, 3.7)]
const DEPTHS: Array[Vector2] = [Vector2(1.5, 2.05), Vector2(1.1, 1.35), Vector2(2.1, 2.9), Vector2(1.9, 2.4)]
## โอกาสของแต่ละทรงตามลำดับของ Form
const FORMS: Dictionary[StringName, Array] = {
	HomeRules.HUT: [0.25, 0.10, 0.65, 0.0], HomeRules.HOME: [0.30, 0.24, 0.30, 0.16], HomeRules.TOWN: [0.36, 0.26, 0.10, 0.28],
	HomeRules.SHORE: [0.30, 0.56, 0.04, 0.10], HomeRules.WHEEL: [0.35, 0.20, 0.25, 0.20]}


## เรือนสี่เหลี่ยมหนึ่งหลัง พิกัดของที่ดิน +z คือหน้าบ้าน
class Body:
	## ด้านหลังตามผังก่อนหลังคาปั้นหยาขยับ
	var plan_z0 := 0.0
	var x0 := 0.0
	var x1 := 0.0
	var z0 := 0.0
	var z1 := 0.0
	var base := 0.0
	var floors := 1
	## สันหลังคาขนานกับหน้าบ้าน ไม่อย่างนั้นหันจั่วออกหน้าบ้าน
	var along_x := true
	var ground := "t"
	var upper := "t"
	var roof := "r"
	var jetty := 0.0
	var door := -1
	var is_shop := false
	var hips := 0
	var is_shed := false
	## มุขของเรือนใหญ่ ไม่มีปล่องไฟหรือปีกของตัวเอง
	var is_part := false
	## เรือนที่มุขหรือปีกนี้ต่อออกมา
	var parent: Body
	## ป้อมมุมบ้านของคฤหาสน์
	var is_turret := false
	var form := Form.PLAIN
	## หลังคาชันกว่าปกติกี่เท่า
	var steep := 1.0


	static func at(from_x: float, to_x: float, from_z: float, to_z: float) -> Body:
		var body := Body.new()
		body.x0 = from_x
		body.x1 = to_x
		body.z0 = from_z
		body.z1 = to_z
		return body


	func top() -> float:
		return base + GROUND + UPPER * (floors - 1)


	func front_of(level: int) -> float:
		return z1 + jetty * level


	func half() -> float:
		return (front_of(floors - 1) - z0 if along_x else x1 - x0) / 2.0


	func ridge() -> float:
		return top() + half() * PITCH * steep


	func middle() -> Vector2:
		return Vector2(x0 + x1, z0 + z1) / 2.0


	func holds(x: float, z: float, grow := 0.0) -> bool:
		return x > x0 - grow and x < x1 + grow and z > z0 - grow and z < z1 + grow


## บ้านที่ต่อเสร็จแล้ว ใช้ร่วมกันได้ทุกหลังที่ที่ตั้งเหมือนกัน
class Home:
	var mesh := ArrayMesh.new()
	var smokes: Array[Vector3] = []
	## ดุมใบพัดและกังหันน้ำ ขนาด 0 คือไม่มี
	var hub := Vector3.ZERO
	var sails := 0.0
	var wheel := Transform3D()
	var has_wheel := false
	var height := 0.0
	## กรอบของเรือนและของในสวนที่แตะพื้น
	var feet: Array[Rect2] = []
	## กรอบของตัวเรือนอย่างเดียว ใช้หาว่าพื้นบ้านอยู่สูงแค่ไหน
	var walls: Array[Rect2] = []
	## สีหลังคากับบานหน้าต่างที่มากับโมเดล ว่างคือใช้สีของแนวบ้าน
	var paint: Array = []


static var _parts: Dictionary[StringName, Array] = {}
static var _homes: Dictionary[String, Home] = {}
static var _feet_of: Dictionary[StringName, Rect2] = {}

var _site: HomeSite
var _tier := 0
var _number := 0
var _seed := 0
var _rng := RandomNumberGenerator.new()
var _bodies: Array[Body] = []
var _home := Home.new()
var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedVector2Array()
var _marks := PackedVector2Array()
## แต้มพุ่มไม้ จุดละสี่ค่า ว่างถ้าบ้านนี้ไม่มี
var _dabs := PackedFloat32Array()
## สีคูณของแต่ละจุด alpha 0 คือของที่วางตามพื้น (house.gdshader)
var _tints := PackedColorArray()
var _is_loose := false
## บ้านที่ติดน้ำหรือยืนในน้ำมีคราบเขียวที่โคนผนังและเสา
var _is_soaked := false
## ของในสวนที่วางแล้ว: x z รัศมี
var _things: Array[Vector3] = []
## เรือนแถวหน้า และช่องสวนที่เว้นไว้ในแถวนั้น (x เริ่ม y จบ)
var _fronts: Array[Body] = []
var _gap := Vector2.ZERO
## ประตูหน้าของบ้านงาม ไว้ใส่หลังคาคลุมประตูหรือมุขเสา
var _doors: Array[Transform3D] = []


## seed ต่างกันได้บ้านไม่ซ้ำ ชุดเดียวกันได้หลังเดิมทุกครั้งที่เปิดเกม
static func build(site: HomeSite, tier: int, number: int) -> Home:
	var key := _key_of(site, tier, number)
	if not _homes.has(key):
		# ทุกขั้นใช้เลขสุ่มเดียวกัน ยกระดับแล้วจึงยังเป็นบ้านหลังเดิมที่งามขึ้น
		_homes[key] = HomeBuilder.new()._build(site, tier, hash("%s 0 %d" % [site.ground_key(), number]))
	return _homes[key]


static func _key_of(site: HomeSite, tier: int, number: int) -> String:
	return "%s %d %d" % [site.key(), tier, number]


## เคยประกอบไว้แล้ว ใช้ได้ทันที หลังใหม่ใช้เวลาหลายมิลลิวินาที
static func is_ready(site: HomeSite, tier: int, number: int) -> bool:
	return _homes.has(_key_of(site, tier, number))


static func colors_of(site: HomeSite, number: int) -> Array:
	if site.is_wooden and site.style == HomeRules.STREET and not site.tent and site.look != HomeRules.TREE:
		return WOODEN_COLORS[number % WOODEN_COLORS.size()]
	var choices: Array = COLORS[HomeRules.MAGE if site.look == HomeRules.MAGE else site.style]
	return choices[number % choices.size()]


## ชิ้นส่วนหรือของที่ตั้งเดี่ยวๆ ในไฟล์เดียวกัน
static func mesh_of(part: StringName) -> Mesh:
	var scene := FILE.instantiate()
	var found: Mesh = (scene.find_child(part, true, false) as MeshInstance3D).mesh
	scene.free()
	return found


static func _load_parts() -> void:
	for file: PackedScene in [FILE, TENT]:
		_load_from(file)


static func _load_from(file: PackedScene) -> void:
	var scene := file.instantiate()
	for node: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		_load_part(StringName(node.name), node.mesh)
	scene.free()


static func _load_part(part: StringName, mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var from: Array = [arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_NORMAL], arrays[Mesh.ARRAY_TEX_UV], arrays[Mesh.ARRAY_TEX_UV2]]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# แตกเป็นสามเหลี่ยมล้วน จะได้ต่อกันเป็นก้อนเดียวได้เร็ว
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedVector2Array()
	var marks := PackedVector2Array()
	points.resize(order.size())
	normals.resize(order.size())
	colors.resize(order.size())
	marks.resize(order.size())
	for i in order.size():
		points[i] = from[0][order[i]]
		normals[i] = from[1][order[i]]
		colors[i] = from[2][order[i]]
		marks[i] = from[3][order[i]]
	# แต้มพุ่มไม้ที่หันหาคนมอง (CUSTOM0 ใน house.gdshader) มีเฉพาะบางโมเดล
	var dabs := PackedFloat32Array()
	if arrays[Mesh.ARRAY_CUSTOM0] != null:
		var held: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
		dabs.resize(order.size() * 4)
		for i in order.size():
			for k in 4:
				dabs[i * 4 + k] = held[order[i] * 4 + k]
	_parts[part] = [points, normals, colors, marks, dabs]


func _build(site: HomeSite, tier: int, number: int) -> Home:
	if _parts.is_empty():
		_load_parts()
	_site = site
	_tier = tier
	_number = number % 1000
	_seed = number
	_rng.seed = number
	_is_soaked = site.water != 0 or site.stands != 0
	if site.tent:
		_plan_tents()
		_leave_feet()
		return _close()
	if site.is_wooden and site.look != HomeRules.TREE:
		_plan_wooden()
		_finish_yard()
		return _close()
	match site.look:
		HomeRules.TREE:
			_plan_tree_house()
		HomeRules.MILL:
			_plan_mill()
		HomeRules.BELFRY:
			_plan_belfry()
		HomeRules.MAGE:
			_plan_mage()
		HomeRules.INN:
			_plan_inn()
		_:
			_plan_row()
	if site.grown > 0:
		_rng.seed = hash([number, 96])
		_grow_taller()
	if tier >= GRAND and site.look in [HomeRules.HUT, HomeRules.HOME, HomeRules.TOWN, HomeRules.SHORE, HomeRules.WHEEL]:
		_rng.seed = hash([number, 99])
		_plan_turret()
	# เริ่มสุ่มใหม่ทีละเรือน เรือนที่สูงขึ้นหนึ่งชั้นจะได้ไม่ทำให้เรือนอื่นเปลี่ยนไปด้วย
	for i in _bodies.size():
		_rng.seed = hash([number, i])
		_raise(_bodies[i])
	for i in _bodies.size():
		_rng.seed = hash([number, i, 1])
		_dress(_bodies[i])
	if tier > 0:
		_rng.seed = hash([number, 98])
		_adorn()
	_finish_yard()
	return _close()


## ชานน้ำ รั้ว สวน และรอยฐาน
func _finish_yard() -> void:
	_rng.seed = hash([_seed, 97])
	if _site.stands:
		_stand_in_water()
	if _site.is_plain:
		# กังหันน้ำเป็นส่วนของตัวบ้าน จึงยังอยู่กับชานที่รับมัน
		if _site.look == HomeRules.WHEEL and not _site.is_wooden:
			_reach_water()
		_leave_feet()
		return
	if _site.look != HomeRules.TREE:
		_reach_water()
		_is_loose = not _site.is_afloat()
		_fence_yard()
	_is_loose = not _site.is_afloat()
	_fill_yard()
	_is_loose = false
	_leave_feet()


## บ้านไม้ทั้งหลังเลือกตามขนาดที่ดิน หลังใหญ่สุดอยู่ริมถนน ที่ดินลึกมีเรือนหลังเล็กด้านหลัง
func _plan_wooden() -> void:
	var wide := _site.front.x
	var deep := _site.front.y
	if deep == 1:
		_place_wooden(&"s" if wide == 1 else &"w", Rect2i(0, 0, mini(wide, 2), 1), _site.grown > 0)
		if wide > 2:
			_place_wooden(&"s" if wide == 3 else &"w", Rect2i(2, 0, wide - 2, 1), false)
	elif wide == 1:
		_place_wooden(&"s", Rect2i(0, 0, 1, 2), _site.grown > 0)
	else:
		_place_wooden(&"m" if wide == 2 else &"b", Rect2i(0, 0, wide, 2), _site.grown > 0)
		if deep > 3:
			_place_wooden(&"w", Rect2i(_rng.randi() % (wide - 1), 3, 2, 1), false)


## plot เป็นช่องของที่ดิน นับ x จากซ้าย y จากหน้าบ้าน
func _place_wooden(size: StringName, plot: Rect2i, is_up: bool) -> void:
	var kinds: Array = WOODEN_THEMES.get(_site.style, WOODEN_UP[size] if is_up else WOODEN[size])
	var kind := StringName("l2_%s" % kinds[_rng.randi() % kinds.size()])
	if not _parts.has(kind):
		_load_part(kind, BuildingModels.themed(kind))
	var foot := _foot_of(kind)
	var room := Vector2(plot.size) * Grid3D.CELL - Vector2.ONE * WOODEN_EDGE * 2.0
	var fit := minf(1.0, minf(room.x / foot.size.x, room.y / foot.size.y))
	var spare := room - foot.size * fit
	var corner := Vector2(plot.position.x * Grid3D.CELL - _site.front.x, _site.front.y - plot.end.y * Grid3D.CELL) + Vector2.ONE * WOODEN_EDGE
	# ชิดไปทางถนน เหลือสวนไว้หลังบ้าน
	var base := DECK if _site.is_afloat() else 0.0
	var spot := corner + Vector2(spare.x * _between(0.1, 0.9), spare.y * _between(0.6, 0.95)) - foot.position * fit
	var place := Transform3D(Basis.from_scale(Vector3.ONE * fit), Vector3(spot.x, base, spot.y))
	_add(kind, place)
	for top: Vector3 in BuildingModels.smokes_of(kind):
		_home.smokes.append(place * top)
	if _home.paint.is_empty() and _site.style != HomeRules.STREET:
		_home.paint = BuildingModels.colors_of(kind)
	var body := Body.at(spot.x + foot.position.x * fit, spot.x + foot.end.x * fit, spot.y + foot.position.y * fit, spot.y + foot.end.y * fit)
	body.base = base
	_bodies.append(body)


## กรอบของส่วนที่ต่ำกว่าเอวของโมเดล ชายคาไม่นับ
static func _foot_of(kind: StringName) -> Rect2:
	if not _feet_of.has(kind):
		var found := Rect2()
		for point: Vector3 in _parts[kind][0]:
			if point.y < THING_FOOT:
				found = found.expand(Vector2(point.x, point.z))
		_feet_of[kind] = found
	return _feet_of[kind]


## ปิดก้อนบ้านให้เป็นภาพเดียว
func _close() -> Home:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_TEX_UV] = _colors
	arrays[Mesh.ARRAY_TEX_UV2] = _marks
	arrays[Mesh.ARRAY_COLOR] = _tints
	var format := 0
	if not _dabs.is_empty():
		_dabs.resize(_points.size() * 4)
		arrays[Mesh.ARRAY_CUSTOM0] = _dabs
		format = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	_home.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	_home.height = _home.mesh.get_aabb().end.y
	return _home


## เต็นท์เล็กๆ ตามขนาดที่ดิน หันหน้าออกถนน บนน้ำกางบนชานไม้
func _plan_tents() -> void:
	var wide := _site.front.x * Grid3D.CELL
	var deep := _site.front.y * Grid3D.CELL
	if _site.stands:
		_stand_in_water()
	var count := clampi(roundi(wide / TENT_SIZE), 1, MOST_TENTS)
	var room := wide / count
	var size := clampf(minf(room, deep) / TENT_SIZE * 0.92, 0.45, 0.95)
	_is_loose = not _site.is_afloat()
	for i in count:
		var spare := maxf(deep - TENT_SIZE * size, 0.0) / 2.0
		var at := Vector3(-wide / 2.0 + room * (i + 0.5), DECK if _site.is_afloat() else 0.0, _between(-spare, spare) * 0.6)
		var from := _colors.size()
		_put(&"h_tent", at, _between(-0.35, 0.35), Vector3.ONE * size * _between(0.92, 1.0))
		# ผ้าใบไม่ใช่กระเบื้อง เปลี่ยนช่องสีหลังคาเป็นสีผ้า
		var canvas := CANVAS[_rng.randi() % CANVAS.size()] / 16.0 + 0.5 / 16.0
		for k in range(from, _colors.size()):
			if _colors[k].x < 1.0 / 16.0:
				_colors[k] = Vector2(canvas, _colors[k].y)
				_marks[k] = Vector2(0.4, 0.0)
		_things.append(Vector3(at.x, at.z, TENT_SIZE * size / 2.0))


## บ้านบนพื้นไม้เหนือน้ำไม่แตะพื้น
func _leave_feet() -> void:
	if _site.is_afloat():
		return
	for body in _bodies:
		if body.base < 0.5:
			_home.feet.append(Rect2(body.x0, body.z0, body.x1 - body.x0, body.z1 - body.z0))
			_home.walls.append(_home.feet[-1])
	for thing in _things:
		var r := thing.z * THING_FOOT
		_home.feet.append(Rect2(thing.x - r, thing.y - r, r * 2.0, r * 2.0))


func _add(part: StringName, place: Transform3D) -> void:
	var data: Array = _parts[part]
	_points.append_array(place * (data[0] as PackedVector3Array))
	_normals.append_array(Transform3D(place.basis, Vector3.ZERO) * (data[1] as PackedVector3Array))
	_colors.append_array(data[2])
	_marks.append_array(data[3])
	if not (data[4] as PackedFloat32Array).is_empty():
		_dabs.resize((_points.size() - data[0].size()) * 4)
		var size := place.basis.x.length()
		var from := _dabs.size()
		_dabs.append_array(data[4])
		if not is_equal_approx(size, 1.0):
			for i in range(from, _dabs.size(), 4):
				_dabs[i + 2] *= size
				_dabs[i + 3] *= size
	var tints := PackedColorArray()
	tints.resize(data[2].size())
	tints.fill(Color(1, 1, 1, 0) if _is_loose else Color(1, 1, 1, SOAKED) if _is_soaked else Color.WHITE)
	_tints.append_array(tints)


func _put(part: StringName, at: Vector3, turn := 0.0, size := Vector3.ONE) -> void:
	_add(part, Transform3D(Basis(Vector3.UP, turn) * Basis.from_scale(size), at))


func _chance(odds: float) -> bool:
	return _rng.randf() < odds


func _between(low: float, high: float) -> float:
	return _rng.randf_range(low, high)


func _any(choices: String) -> String:
	return choices[_rng.randi() % choices.length()]


static func _out(side: int) -> Vector3:
	return [Vector3.BACK, Vector3.RIGHT, Vector3.FORWARD, Vector3.LEFT][side]


static func _along(side: int) -> Vector3:
	return Vector3.UP.cross(_out(side))


## อาร์เรย์ที่มีชนิดใช้กับ if ในบรรทัดเดียวไม่ได้ถ้าเขียนตรงๆ
static func _pair(a: int, b: int) -> Array[int]:
	return [a, b]


# ===== ผัง

func _edge(side: int) -> float:
	var reach := _site.wide_of((side + 1) % 4) * 1.0
	return reach + FLUSH if _site.is_joined(side) else reach - APART


## แถวเรือนหน้าบ้าน ปีกด้านหลัง และลานตรงกลางถ้าที่ดินใหญ่
func _plan_row() -> void:
	var left := -_edge(HomeSite.Face.LEFT)
	var right := _edge(HomeSite.Face.RIGHT)
	var back := -_edge(HomeSite.Face.BACK)
	var deep := float(_site.front.y)
	var total := right - left
	var is_hut := _site.look == HomeRules.HUT
	var storeys: Vector2 = STOREYS[_site.look][mini(_tier, 2)]
	var full: float = FULLNESS[_site.look] if _site.front.x > 1 else (0.86 if is_hut else (0.66 if _chance(0.35) else 1.0))
	var forms := _pick_forms(total * full)
	var count := forms.size()
	# สวนข้างเรือนอยู่ด้านที่โล่ง ถ้าชิดทั้งสองด้านเป็นช่องประตูตรงกลาง
	var slots: Array[int] = []
	if not _site.is_joined(HomeSite.Face.LEFT):
		slots.append(0)
	if not _site.is_joined(HomeSite.Face.RIGHT):
		slots.append(count)
	if count > 1 and (slots.is_empty() or _chance(0.4)):
		slots.assign([1 + _rng.randi() % (count - 1)])
	var garden: int = slots[_rng.randi() % slots.size()] if not slots.is_empty() else -1
	var gap := total * (1.0 - full) if garden >= 0 else 0.0
	var x := left
	var fronts: Array[Body] = []
	for i in count:
		if i == garden:
			x += gap
		var form: Form = forms[i].x as int
		var wide := forms[i].y * (total - gap) / (total * full)
		var body := Body.at(x - (0.03 if i > 0 else 0.0), x + wide, 0.0, 0.0)
		x += wide
		body.form = form
		body.z1 = deep - (_between(0.75, 1.15) if is_hut and deep > 1.0 else _between(0.30, 0.62))
		var depth: Vector2 = DEPTHS[form]
		var most := body.z1 - back - (0.0 if _site.is_joined(HomeSite.Face.BACK) else _between(0.0, 0.15))
		body.z0 = body.z1 - minf(_between(depth.x, depth.y), most)
		if deep <= 1.0 and form != Form.TOWER:
			body.z0 = body.z1 - most
		var tall := int(storeys.x) + int(_chance(storeys.y))
		match form:
			Form.TOWER:
				# ผอมสูงเพราะหลังคาแหลม ไม่ใช่เพราะหลายชั้น
				body.floors = clampi(tall + int(_chance(0.35)), 1, TALLEST)
				body.steep = _between(1.12, 1.38)
				body.along_x = false
			Form.STOUT:
				body.floors = 1
				body.steep = _between(0.92, 1.08)
				body.along_x = wide > body.z1 - body.z0 - 0.3
			Form.HALL:
				body.floors = clampi(tall + int(_tier > 0 and tall < 2), 1, TALLEST)
				body.steep = _between(1.0, 1.2)
				body.along_x = true
			_:
				body.floors = mini(tall, TALLEST)
				body.steep = _between(1.0, 1.3)
				body.along_x = wide > 2.35 or (wide > 1.45 and _chance(0.5))
		body.plan_z0 = body.z0
		_finish(body, i)
		body.door = HomeSite.Face.FRONT
		fronts.append(body)
		_bodies.append(body)
		if form == Form.HALL and wide > 2.5:
			_add_bay(body)
	if deep > 1.0:
		_plan_wings(fronts, back)
	if garden >= 0:
		_gap = Vector2(left if garden == 0 else fronts[garden - 1].x1, right if garden == count else fronts[garden].x0)
	_fronts = fronts


## บ้านริมถนนที่โตขึ้น: ขั้นแรกบางเรือนสูงขึ้นหนึ่งชั้น ขั้นสองสูงขึ้นทุกเรือนและมีเรือนผอมแทรกเต็มช่องว่างริมถนน
func _grow_taller() -> void:
	var first := _rng.randi() % maxi(_fronts.size(), 1)
	for i in _fronts.size():
		var body := _fronts[i]
		var more := int(_site.grown >= 2 or i % 2 == first % 2)
		if _site.grown >= 2 and body.form in [Form.TOWER, Form.HALL]:
			more += 1
		body.floors = mini(body.floors + more, TALLEST - int(body.form == Form.STOUT))
		if body.hips == 3 and body.form == Form.TOWER:
			body.z0 = body.front_of(body.floors - 1) - (body.x1 - body.x0)
	for body in _bodies:
		if body.parent:
			body.floors = body.parent.floors if body.is_part else maxi(body.floors, body.parent.floors - 1)
	var wide := _gap.y - _gap.x
	if _site.grown < 2 or wide < NARROW or _fronts.is_empty():
		return
	wide = minf(wide, WIDTHS[Form.TOWER].y)
	var is_right := _gap.y > 0.0 and _fronts[0].x0 < _gap.x
	var from := _gap.x if is_right else _gap.y - wide
	var beside := _fronts[-1] if is_right else _fronts[0]
	var slim := Body.at(from - 0.03, from + wide + 0.03, beside.z1 - minf(DEPTHS[Form.TOWER].y, beside.z1 - beside.z0), beside.z1 - _between(0.0, 0.12))
	# สวนข้างบ้านมีเพิงหรือปีกอยู่แล้วไม่แทรก
	if _bodies.any(func(other: Body) -> bool: return other not in _fronts and other.x0 < slim.x1 - 0.1 and other.x1 > slim.x0 + 0.1 and other.z0 < slim.z1 and other.z1 > slim.z0):
		return
	slim.form = Form.TOWER
	slim.along_x = false
	slim.floors = 2 + int(_chance(0.4))
	slim.steep = _between(1.05, 1.28)
	_finish(slim, 5)
	slim.door = HomeSite.Face.FRONT
	_bodies.append(slim)


## ทรงของเรือนแต่ละหลังในแถวและความกว้าง หลังที่ติดกันไม่ซ้ำทรง
func _pick_forms(room: float) -> Array[Vector2]:
	var odds: Array = FORMS[_site.look]
	var picked: Array[Vector2] = []
	var left := room
	var before := -1
	while left > 1.0 or picked.is_empty():
		var roll := _rng.randf()
		var form := -1
		for tries in 2:
			for i in odds.size():
				if i == before or WIDTHS[i].x > left:
					continue
				form = i
				roll -= odds[i]
				if roll <= 0.0:
					break
			if roll <= 0.0 or form < 0:
				break
		form = form if form >= 0 else Form.TOWER
		var wide := minf(_between(WIDTHS[form].x, WIDTHS[form].y), maxf(left, 0.9))
		# เศษที่แคบเกินกว่าจะเป็นเรือนยกให้หลังนี้
		if left - wide < WIDTHS[Form.TOWER].x:
			wide = left if left < WIDTHS[form].y + 0.45 else left - WIDTHS[Form.TOWER].x
		picked.append(Vector2(form, wide))
		left -= wide
		before = form
	return picked


## มุขยื่นออกหน้าเรือนใหญ่ จั่วหันออกถนน
func _add_bay(hall: Body) -> void:
	var wide := _between(1.15, 1.45)
	var at := lerpf(hall.x0 + 0.1, hall.x1 - wide - 0.1, _rng.randf())
	var bay := Body.at(at, at + wide, hall.z0 + 0.5, hall.z1 + 0.22)
	bay.along_x = false
	_finish(bay, 3)
	bay.hips = 0
	bay.is_shop = false
	bay.floors = hall.floors
	bay.steep = _between(1.05, 1.28)
	bay.ground = hall.ground
	bay.upper = hall.upper
	bay.jetty = hall.jetty
	bay.roof = hall.roof
	bay.is_part = true
	bay.parent = hall
	_bodies.append(bay)


func _plan_wings(fronts: Array[Body], back: float) -> void:
	var is_court := _site.front.x >= 3 and _site.front.y >= 3
	var odds: float = {HomeRules.HUT: 0.35, HomeRules.TOWN: 0.8}.get(_site.look, 0.62)
	for i in fronts.size():
		var body := fronts[i]
		if body.form == Form.TOWER and _site.look != HomeRules.TOWN:
			continue
		# ใช้ผังก่อนปรับหลังคา บ้านขั้นไหนก็มีเรือนหลังเหมือนกัน
		var room := (body.plan_z0 if _site.look == HomeRules.SHORE else body.z0) - back
		var is_outer := i == 0 or i == fronts.size() - 1
		if room < 0.9 or not (_chance(odds) or (is_court and is_outer)) or (is_court and not is_outer):
			continue
		var wide := clampf(body.x1 - body.x0 - _between(0.1, 0.5), 1.3, 1.75)
		var is_left := i == 0 if is_court else _chance(0.5)
		var from := body.x0 if is_left else body.x1 - wide
		var length := room if room < 1.9 or is_court or _site.is_joined(HomeSite.Face.BACK) else _between(1.3, room)
		var wing := Body.at(from, from + wide, minf(body.z0, body.plan_z0) - length if _site.look == HomeRules.SHORE else body.z0 - length, body.z0 + 0.05)
		wing.along_x = false
		wing.parent = body
		wing.floors = maxi(body.floors - 1, 1)
		_finish(wing, i + 7)
		if not _site.is_joined(HomeSite.Face.LEFT if is_left else HomeSite.Face.RIGHT) or is_court:
			wing.door = HomeSite.Face.RIGHT if is_left else HomeSite.Face.LEFT
		_bodies.append(wing)
	if is_court and (_site.front.y >= 4 or _chance(0.55)):
		var inner := Vector2(-INF, INF)
		for body in _bodies:
			if body not in fronts:
				inner = Vector2(maxf(inner.x, body.x1), inner.y) if body.x0 < 0.0 else Vector2(inner.x, minf(inner.y, body.x0))
		if inner.y - inner.x > 1.5 and inner.y - inner.x < 9.0:
			var rear := Body.at(inner.x - 0.03, inner.y + 0.03, back, back + _between(1.4, 1.7))
			rear.floors = 1 + int(_chance(0.4))
			_finish(rear, 13)
			rear.door = HomeSite.Face.FRONT
			_bodies.append(rear)
	# เพิงเล็กในสวนหลังบ้าน
	if not is_court and _site.front.x * _site.front.y >= 4:
		for tries in 6:
			var spot := Vector2(_between(-_site.front.x + 1.0, _site.front.x - 1.0), back + 0.75)
			if _bodies.all(func(body: Body) -> bool: return not body.holds(spot.x, spot.y, 0.95)):
				var shed := Body.at(spot.x - 0.68, spot.x + 0.68, spot.y - 0.62, spot.y + 0.62)
				shed.is_shed = true
				shed.along_x = _chance(0.5)
				_finish(shed, 17)
				shed.door = HomeSite.Face.FRONT
				_bodies.append(shed)
				break


## วัสดุและรายละเอียดตามแนวของละแวก
func _finish(body: Body, number: int) -> void:
	var walls: Array = WALLS[_site.style]
	body.ground = _any(walls[2] if body.is_shed else walls[0])
	body.upper = _any(walls[1])
	body.roof = "h" if _chance(THATCH[_site.style]) else "r"
	body.jetty = JETTY if body.upper == "t" and body.ground != "p" else 0.0
	body.is_shop = _site.look == HomeRules.TOWN and number < 7 and body.x1 - body.x0 > 1.5 and _chance(SHOPS)
	# หลังคาปั้นหยาแทรกบ้างให้เส้นหลังคาไม่ซ้ำ
	var length := body.x1 - body.x0 if body.along_x else body.front_of(body.floors - 1) - body.z0
	var spare := length - body.half() * 2.0
	if body.form == Form.TOWER and _chance(0.55):
		# ยอดแหลมสี่ด้าน
		body.z0 = body.front_of(body.floors - 1) - (body.x1 - body.x0)
		body.hips = 3
	elif body.form != Form.HALL and (spare > 0.1 or _site.look == HomeRules.SHORE) and _chance(0.45 if _site.style == HomeRules.LAKE else 0.16):
		# เรือนริมน้ำสุ่มเสมอ ขั้นไหนก็ได้เลขสุ่มชุดเดียวกัน
		body.hips = 3 if spare > 0.6 else 2 if spare > 0.1 else 0


func _plan_belfry() -> void:
	var deep := float(_site.front.y)
	var wide := float(_site.front.x)
	var hall := Body.at(-wide + 0.35, wide * 0.45, -deep + 0.35, deep - 0.75)
	hall.along_x = false
	hall.ground = "s"
	hall.floors = 1 + int(wide > 2.0)
	hall.upper = "s"
	hall.x1 = minf(hall.x1, hall.x0 + 3.1)
	hall.door = HomeSite.Face.FRONT
	_bodies.append(hall)
	var tower := Body.at(hall.x1 - 0.1, hall.x1 + 1.14, deep - 1.9, deep - 0.66)
	tower.ground = "s"
	tower.upper = "s"
	tower.floors = 2 + int(_tier > 0)
	tower.hips = -1
	_bodies.append(tower)
	_put(&"bell", Vector3(tower.middle().x, tower.top(), tower.middle().y))
	if wide > 2.0:
		var wing := Body.at(hall.x0 + 0.2, hall.x0 + 1.9, -deep + 0.2, -deep + 1.4)
		_finish(wing, 9)


func _plan_mill() -> void:
	var deep := float(_site.front.y)
	var wide := float(_site.front.x)
	var size := 1.08 if wide < 3.0 else 1.3
	var at := Vector3(-wide * 0.22, 0.0, -deep * 0.18)
	_put(&"mill_tower", at, 0.0, Vector3(size, size, size))
	_things.append(Vector3(at.x, at.z, size * 1.2))
	_home.hub = at + Vector3(0.0, 3.17, 1.16) * size
	_home.sails = 1.85 * size
	var barn := Body.at(wide - 1.75, wide - 0.3, -deep + 0.3, -deep + (1.75 if deep < 3.0 else 2.6))
	barn.along_x = false
	_finish(barn, 9)
	barn.ground = "p"
	barn.door = HomeSite.Face.FRONT
	_bodies.append(barn)


## หอเล็กยอดแหลมมีจันทร์เสี้ยว ห้องเตี้ยข้างหอ ตะเกียงฟ้าอ่อน และดอกแสงจันทร์รอบบ้าน
func _plan_mage() -> void:
	var wide := float(_site.front.x)
	var deep := float(_site.front.y)
	var size := 1.3 if wide < 2.0 or deep < 2.0 else 1.5
	var left := -wide + 0.32
	var back := -deep + 0.35
	var tower := Body.at(left, left + size, back, back + size)
	tower.form = Form.TOWER
	tower.floors = 2
	tower.ground = "s"
	tower.upper = "w"
	tower.along_x = false
	tower.hips = 3
	tower.steep = 2.35
	tower.door = HomeSite.Face.FRONT
	_bodies.append(tower)
	_put(&"moon", Vector3(tower.middle().x, tower.ridge() + 0.12, tower.middle().y), 0.4)
	if wide > 1.0 or deep > 1.0:
		var room := Body.at(tower.x1 - 0.04, minf(tower.x1 + 1.9, wide - 0.3), back + 0.1, back + 1.6) if wide > 1.0 else Body.at(left + 0.1, left + size, tower.z1 - 0.04, tower.z1 + 1.3)
		room.form = Form.STOUT
		room.along_x = wide > 1.0
		room.ground = "s"
		room.steep = 1.25
		room.door = HomeSite.Face.FRONT
		_bodies.append(room)
	for at: Vector3 in [Vector3(wide - 0.35, 0, deep - 0.35), Vector3(-wide + 0.3, 0, deep - 0.4)]:
		if _room_at(at, 0.2):
			_put(&"post", at, 0.0, Vector3(0.7, 1.25, 0.7))
			_put(&"lantern_m", at + Vector3(-0.5, 1.15, 0.03))
			_things.append(Vector3(at.x, at.z, 0.22))
	for tries in 14:
		var at := Vector3(_between(-wide + 0.4, wide - 0.4), 0, _between(-deep + 0.4, deep - 0.4))
		if _room_at(at, 0.42):
			_put(&"gmoon", at, _rng.randf() * TAU)
			_things.append(Vector3(at.x, at.z, 0.42))


## เรือนพักใหญ่หันออกทางแยก มีชานมุงหลังคา ป้ายใหญ่ริมทาง โต๊ะยาว และเกวียนของคนแวะ
func _plan_inn() -> void:
	var wide := float(_site.front.x)
	var deep := float(_site.front.y)
	var left := -_edge(HomeSite.Face.LEFT)
	var hall := Body.at(left, minf(left + 3.7, wide - 0.25), 0.0, deep - 1.45)
	hall.z0 = maxf(hall.z1 - 2.3, -_edge(HomeSite.Face.BACK))
	hall.form = Form.HALL
	hall.floors = 2
	hall.steep = 1.15
	_finish(hall, 3)
	hall.ground = "s"
	hall.is_shop = false
	hall.door = HomeSite.Face.FRONT
	_bodies.append(hall)
	if hall.x1 - hall.x0 > 2.5:
		_add_bay(hall)
	var stable := Body.at(hall.x0 + 0.1, hall.x0 + 1.8, -deep + 0.2, hall.z0 + 0.05)
	if stable.z1 - stable.z0 > 1.0:
		stable.along_x = false
		_finish(stable, 9)
		stable.ground = "p"
		stable.floors = 1
		stable.door = HomeSite.Face.RIGHT
		_bodies.append(stable)
	var corner := Vector3(wide - 0.95, 0, deep - 0.25)
	_put(&"roadsign", corner)
	_things.append(Vector3(corner.x + 0.3, corner.z, 0.45))
	_put(&"gtable", Vector3(-wide + 1.05, 0, deep - 0.72), _between(-0.1, 0.1))
	_things.append(Vector3(-wide + 1.05, deep - 0.72, 0.75))
	for tries in 12:
		var at := Vector3(_between(-wide, wide), 0, _between(-deep, deep))
		if _room_at(at, 0.72):
			_put(&"gcart", at, PI / 2.0 * (_rng.randi() % 4) + 0.2)
			_things.append(Vector3(at.x, at.z, 0.8))
			break


## บ้านบนต้นไม้ใหญ่ มีชานรอบและบันไดลิง
func _plan_tree_house() -> void:
	var is_big := _site.front.x * _site.front.y >= 4
	var middle := Vector2(0.0, -0.25) if not is_big else Vector2(-0.55, -0.55)
	var high := 2.35
	_put(&"trunk", Vector3(middle.x, 0, middle.y), _between(-0.4, 0.4), Vector3(1, high / 2.85, 1))
	_put(&"crown", Vector3(middle.x, high - 2.35, middle.y - 0.1))
	_things.append(Vector3(middle.x, middle.y, 0.8))
	_deck(middle.x - 1.0, middle.x + 1.0, middle.y - 0.85, middle.y + 1.15, high, false, 0b1011)
	var hut := Body.at(middle.x - 0.70, middle.x + 0.70, middle.y - 0.75, middle.y + 0.62)
	hut.base = high + 0.02
	hut.along_x = false
	hut.ground = "p"
	hut.roof = "h"
	hut.door = HomeSite.Face.FRONT
	_bodies.append(hut)
	_put(&"ladder", Vector3(middle.x - 0.5, 0, middle.y + 1.15), 0.0, Vector3(1, high + 0.02, 1.4))
	if is_big:
		var low := Body.at(0.35, 1.75, 0.0, 1.4)
		low.ground = "p"
		low.roof = "h"
		low.door = HomeSite.Face.FRONT
		_bodies.append(low)
		_put(&"beam", Vector3(0.7, 2.1, 0.25), 0.7, Vector3(0.6, 1, 1))
		_put(&"wash", Vector3(0.1, 1.9, 0.9), 0.9, Vector3(0.8, 1, 1))


# ===== ตัวเรือน

## จุดนี้อยู่ในเรือนหลังอื่นไหม
func _is_hidden(body: Body, point: Vector3) -> bool:
	return _bodies.any(func(other: Body) -> bool:
		return other != body and other.holds(point.x, point.z, -0.01) and point.y < other.top() and point.y > other.base)


func _corner(body: Body, side: int, level: int) -> Vector3:
	var front := body.front_of(level)
	return [Vector3(body.x0, 0, front), Vector3(body.x1, 0, front), Vector3(body.x1, 0, body.z0), Vector3(body.x0, 0, body.z0)][side]


## ด้านนี้ของเรือนชิดบ้านแปลงข้างๆ
func _is_against(body: Body, side: int) -> bool:
	if not _site.is_joined(side):
		return false
	var reach := _site.wide_of((side + 1) % 4) * 1.0
	return absf(_corner(body, side, 0).dot(_out(side)) - reach) < 0.45


func _raise(body: Body) -> void:
	for level in body.floors:
		var y := body.base + (0.0 if level == 0 else GROUND + UPPER * (level - 1))
		var kind := body.ground if level == 0 else body.upper
		var high := GROUND if level == 0 else UPPER
		for side in 4:
			_wall(body, side, level, y, high, kind)
	if body.hips >= 0:
		_cover(body)


func _wall(body: Body, side: int, level: int, y: float, high: float, kind: String) -> void:
	var from := _corner(body, side, level)
	var to := _corner(body, (side + 1) % 4, level)
	var out := _out(side)
	var along := _along(side)
	var length := (to - from).dot(along)
	var count := maxi(1, roundi(length))
	var wide := length / count
	var letter := kind + ("g" if level == 0 else "u")
	var is_against := _is_against(body, side)
	var door := _rng.randi() % count if level == 0 and body.door == side else -1
	var shop := (door + 1) % count if door >= 0 and body.is_shop and count > 1 else -1
	for i in count:
		var start := from + along * wide * i + Vector3.UP * y
		var middle := start + along * wide * 0.5 + Vector3.UP * high * 0.5
		if _is_hidden(body, middle + out * 0.12):
			continue
		var place := Transform3D(Basis(along * wide, Vector3.UP, out), start)
		var is_shy := is_against or _is_hidden(body, middle + out * 0.8)
		var part := letter + "_blank"
		var kinds := 3 if kind == "t" else 2
		if i == door:
			part = letter + "_door"
			kinds = 1
		elif i == shop:
			part = "shop_%d" % (_rng.randi() % 3)
			kinds = 1
		elif not is_shy and _chance([0.94, 0.62, 0.5, 0.62][side] - (0.35 if body.is_shed else 0.0)):
			part = letter + "_win"
			if kind == "s" and side != 0 and _chance(0.3):
				part = letter + "_slit"
				kinds = 1
		var version := _rng.randi() % kinds
		_add(StringName(part + (str(version) if version else "")), place)
		if _tier > 0 and side == HomeSite.Face.FRONT and part.ends_with("_win"):
			# กระถางดอกไม้ใต้หน้าต่างทุกบานด้านหน้า
			_add(&"winbox", Transform3D(Basis(along, Vector3.UP, out), start + along * (wide * 0.5 - 0.5) + Vector3.UP * (SILL if level == 0 else UPPER_SILL)))
		if i == door and side == HomeSite.Face.FRONT and _tier > 0 and body.base == 0.0 and not body.is_shed and not body.is_shop:
			_doors.append(Transform3D(Basis(along, Vector3.UP, out), start + along * (wide * 0.5 - 0.5) + out * (body.jetty if body.floors > 1 else 0.0)))
		if i == shop:
			# ป้ายไม้มีตราของร้านแขวนเหนือประตูร้าน
			_add(StringName("shopboard_%d" % _trade(body)), Transform3D(Basis(along, Vector3.UP, out), start + along * (wide * 0.5 - 0.5 + (-0.5 if door < shop else 0.5) * wide) + Vector3.UP * SIGN_AT + (out * body.jetty if body.floors > 1 else Vector3.ZERO)))
		if level == 0 and body.base == 0.0:
			# ฐานหินลึกลงไปอีกชั้น บ้านบนเนินจึงไม่ลอย
			_add(&"foot", Transform3D(place.basis, place.origin))
			_add(&"foot", Transform3D(place.basis, place.origin + Vector3.DOWN * 0.48))
		if level > 0 and side == HomeSite.Face.FRONT and body.jetty > 0.0:
			_add(&"joists", place)
	if kind == "s" and not _is_hidden(body, from + (out - along) * 0.1 + Vector3.UP * (y + 0.6)):
		_add(&"corner_g" if level == 0 else &"corner_u", Transform3D(Basis(along, Vector3.UP, out), from + Vector3.UP * y))


## ร้านนี้ขายอะไร ป้ายกับธงใช้ตราเดียวกัน (0 ขนมปัง 1 กุญแจ 2 เหล้า 3 ช่างเหล็ก 4 ดอกไม้ 5 ปลา)
func _trade(body: Body) -> int:
	if _site.style == HomeRules.LAKE and body.floors % 2 == 0:
		return TRADES - 1
	return absi(hash(Vector3i(roundi(body.x0 * 8.0), roundi(body.z0 * 8.0), roundi((body.x1 - body.x0) * 8.0) + _number * 31))) % TRADES


## หลังคาจั่วหรือปั้นหยา ลาดเท่ากันทุกหลัง
func _cover(body: Body) -> void:
	var half := body.half()
	var step := 0
	for i in HALVES.size():
		if absf(HALVES[i] - half) < absf(HALVES[step] - half):
			step = i
	var size := half / HALVES[step]
	var high := size * body.steep
	var level := body.floors - 1
	var up := Vector3.UP * body.top()
	var sides: Array[int] = _pair(HomeSite.Face.FRONT, HomeSite.Face.BACK) if body.along_x else _pair(HomeSite.Face.RIGHT, HomeSite.Face.LEFT)
	# ปลายที่เป็นปั้นหยา: บิต 0 คือปลายที่ลาดด้านแรกเริ่ม บิต 1 คือปลายอีกข้าง
	for k in 2:
		var side := sides[k]
		var out := _out(side)
		var along := _along(side)
		var from := _corner(body, side, level)
		var length := (_corner(body, (side + 1) % 4, level) - from).dot(along)
		var start := from - out * half + up
		var is_hipped := body.hips & (1 << k) != 0
		var is_hipped_after := body.hips & (1 << (1 - k)) != 0
		var skip := half if is_hipped else 0.0
		var run := length - skip - (half if is_hipped_after else 0.0)
		var name := "%s%d_" % [body.roof, step]
		var lean := Basis(along, Vector3.UP * high, out * size)
		if run > 0.05:
			var count := maxi(1, roundi(run))
			for i in count:
				_add(StringName(name + str(_rng.randi() % 2)), Transform3D(Basis(along * run / count, Vector3.UP * high, out * size), start + along * (skip + run * i / count)))
		if is_hipped:
			_add(StringName(name + "hip"), Transform3D(Basis(along * size, Vector3.UP * high, out * size), start))
		else:
			_add(StringName(name + "left"), Transform3D(lean, start))
		if not is_hipped_after:
			_add(StringName(name + "right"), Transform3D(lean, start + along * length))
		# จั่วอยู่ปลายที่ลาดด้านนี้เริ่ม
		if not is_hipped:
			var end := (side + 3) % 4
			var middle := start
			if not _is_hidden(body, middle + _out(end) * 0.15 + Vector3.UP * half * 0.5):
				var kind := body.upper if body.floors > 1 else body.ground
				var part := "gable_" + kind
				if half > 0.85 and not _is_against(body, end) and _chance(0.7):
					part += "_win"
				elif kind in ["t", "p"] and half > 0.9 and end == HomeSite.Face.FRONT and _chance(0.5):
					part += "_hatch"
				_add(StringName(part), Transform3D(Basis(_along(end) * half, Vector3.UP * half * body.steep, _out(end)), middle))


## ความสูงของหลังคาที่ระยะ across จากสัน
static func _roof_at(body: Body, across: float) -> float:
	return body.top() + (body.half() - absf(across)) * PITCH * body.steep + 0.05


# ===== บ้านงามและคฤหาสน์

## ป้อมมุมบ้านยอดแหลมของคฤหาสน์ สูงกว่าเรือนใหญ่สุดหนึ่งช่วง ตั้งซ้อนมุมหน้าบ้านจึงไม่กินที่สวน
func _plan_turret() -> void:
	var hall: Body = _bodies[0]
	for body in _bodies:
		if body.base == 0.0 and not body.is_shed and not body.is_part and body.door == HomeSite.Face.FRONT and body.x1 - body.x0 > hall.x1 - hall.x0:
			hall = body
	var size := clampf((hall.x1 - hall.x0) * 0.55, 0.95, 1.2)
	var is_left := _is_free_corner(hall, true) and (not _is_free_corner(hall, false) or _chance(0.5))
	var from := hall.x0 - 0.10 if is_left else hall.x1 - size + 0.10
	var front := minf(hall.front_of(hall.floors - 1) + 0.12, _site.front.y - 0.12)
	var tower := Body.at(from, from + size, front - size, front)
	tower.form = Form.TOWER
	tower.floors = hall.floors + 1
	tower.ground = "s"
	tower.upper = "s" if hall.upper == "s" else "w"
	tower.roof = "r"
	tower.along_x = false
	tower.hips = 3
	tower.steep = 2.1
	tower.is_part = true
	tower.is_turret = true
	if hall.x1 - hall.x0 < 2.2:
		# เรือนแคบป้อมบังประตูเดิม เข้าบ้านทางป้อมแทน
		tower.door = HomeSite.Face.FRONT
	_bodies.append(tower)


func _is_free_corner(body: Body, is_left: bool) -> bool:
	var x := body.x0 - 0.4 if is_left else body.x1 + 0.4
	return absf(x) < _site.front.x and _bodies.all(func(other: Body) -> bool: return other == body or not other.holds(x, body.z1 - 0.3))


## ของที่ทำให้บ้านงามขึ้นตามขั้น: ยอดทองบนสันหลังคา หลังคาคลุมประตู กระถางหินข้างประตู และน้ำพุในลานคฤหาสน์
func _adorn() -> void:
	var is_grand := _tier >= GRAND
	for body in _bodies:
		if body.is_shed or body.hips < 0 or body.base > 0.5:
			continue
		if body.is_turret:
			_put(&"vane", Vector3(body.middle().x, body.ridge() + 0.02, body.middle().y), _between(-0.6, 0.6))
		elif body.hips == 3:
			if body.half() * 2.0 >= (body.x1 - body.x0 if body.along_x else body.front_of(body.floors - 1) - body.z0) - 0.1 and _site.look != HomeRules.MAGE:
				_put(&"finial", Vector3(body.middle().x, body.ridge() + 0.04, (body.front_of(body.floors - 1) + body.z0) / 2.0))
		elif not body.is_part or is_grand:
			var middle := (body.front_of(body.floors - 1) + body.z0) / 2.0
			if body.along_x:
				for x: float in [body.x0 - 0.05, body.x1 + 0.05]:
					_put(&"finial", Vector3(x, body.ridge() + 0.06, middle))
			else:
				_put(&"finial", Vector3(body.middle().x, body.ridge() + 0.06, body.front_of(body.floors - 1) + 0.05))
	for door in _doors:
		if _bodies.any(func(body: Body) -> bool: return body.is_turret and body.holds(door.origin.x + 0.5, door.origin.z + 0.2, 0.12)):
			continue
		_add(&"hood", door.translated(Vector3.UP * HOOD_AT))
		if _site.is_afloat():
			continue
		for side: float in [-0.12, 1.12]:
			var at := Vector3(door.origin.x + side, 0.0, door.origin.z + 0.26)
			if _room_at(at, 0.16):
				_put(&"gball" if is_grand else &"gurn", at, _rng.randf() * TAU)
				_things.append(Vector3(at.x, at.z, 0.2))
	if is_grand and not _site.is_afloat():
		for tries in 24:
			var at := Vector3(_between(-_site.front.x + 0.8, _site.front.x - 0.8), 0, _between(-_site.front.y + 0.8, _site.front.y - 0.8))
			if _room_at(at, 0.78):
				_put(&"gfount", at)
				_things.append(Vector3(at.x, at.z, 0.8))
				break


# ===== ของบนเรือน

func _dress(body: Body) -> void:
	if body.hips < 0:
		return
	if body.is_part:
		return
	var middle := body.middle()
	var half := body.half()
	var is_main := body == _bodies[0]
	var ends: Array[int] = _pair(HomeSite.Face.LEFT, HomeSite.Face.RIGHT) if body.along_x else _pair(HomeSite.Face.BACK, HomeSite.Face.FRONT)
	# ปล่องไฟ: กลางหลังคา หรือก่ออยู่นอกผนังจั่ว
	var has_fire := is_main or (not body.is_shed and _chance(0.38))
	if _site.look == HomeRules.MAGE:
		# ยอดแหลมมีแต่จันทร์เสี้ยว ควันออกจากห้องข้างหอ
		has_fire = not is_main
	if body.base == 0.0 and has_fire:
		var end := ends[_rng.randi() % 2]
		var wall := middle + Vector2(_out(end).x, _out(end).z) * ((body.x1 - body.x0) if body.along_x else (body.z1 - body.z0)) / 2.0
		var is_open := end != HomeSite.Face.FRONT and not _is_against(body, end) and body.hips == 0 and not _is_hidden(body, Vector3(wall.x, 0.6, wall.y) + _out(end) * 0.4)
		if is_open and (_site.look == HomeRules.HUT or _site.style != HomeRules.STREET) and _chance(0.7):
			var at := Vector3(wall.x, 0, wall.y)
			_add(&"stack", Transform3D(Basis(_along(end), Vector3.UP * (body.top() + 0.15), _out(end)), at))
			_chimney(&"chimney_wide", at + _out(end) * 0.17 + Vector3.UP * (body.top() + 0.05), body.ridge() + 0.45, 1.5)
			_things.append(Vector3(at.x, at.z, 0.4))
		else:
			var along := (_between(0.2, 0.32) * (1.0 if _chance(0.5) else -1.0)) * ((body.x1 - body.x0) if body.along_x else (body.z1 - body.z0))
			var across := -half * 0.38 if body.along_x else half * 0.38 * (1.0 if _chance(0.5) else -1.0)
			var spot := middle + (Vector2(along, across) if body.along_x else Vector2(across, along))
			var foot := _roof_at(body, across)
			_chimney(&"chimney", Vector3(spot.x, foot - 0.5, spot.y), minf(body.ridge() + _between(0.35, 0.6), foot + 0.95), 1.55)
	# บานหน้าต่างบนหลังคา
	if body.along_x and half > 0.93 and body.hips == 0 and body.roof == "r" and _chance(0.9 if body.form == Form.HALL or body.form == Form.STOUT else 0.45):
		var count := maxi(1, roundi((body.x1 - body.x0) / 1.7) - int(_chance(0.4)))
		for i in count:
			var x := lerpf(body.x0, body.x1, (i + 0.5) / count)
			_put(&"dormer", Vector3(x, body.top() + 0.18, body.front_of(body.floors - 1) - 0.14))
	_cling(body)


func _chimney(part: StringName, from: Vector3, top: float, high: float) -> void:
	_put(part, from, 0.0, Vector3(1, (top - from.y) / high, 1))
	_home.smokes.append(Vector3(from.x, top + 0.25, from.z))


## เถาไม้ ป้าย ธง ตะเกียง ระเบียง และชานหน้าบ้าน
func _cling(body: Body) -> void:
	# บ้านริมน้ำผนังขาวโดนลมทะเล มีเถาเรียวกับไม้ดอกและคราบเขียวที่โคนผนัง มอสหลังคากับเถาหนาๆ เป็นของบ้านในป่า
	var is_green := _site.style in [HomeRules.WOODS, HomeRules.CRAG]
	for side in 4:
		var out := _out(side)
		var along := _along(side)
		var from := _corner(body, side, 0)
		var length := (_corner(body, (side + 1) % 4, 0) - from).dot(along)
		var middle := from + along * length / 2.0
		if _is_against(body, side) or _is_hidden(body, middle + out * 0.5 + Vector3.UP * 0.6):
			continue
		var frame := Basis(along, Vector3.UP, out)
		if body.base == 0.0 and _chance(0.5 if is_green else (0.34 if _is_soaked else 0.16 if _site.style == HomeRules.LAKE else 0.3)):
			var at := from + along * (0.0 if _chance(0.5) else length - 1.0) * (1.0 if length > 1.0 else 0.0)
			if _is_soaked and _chance(0.5):
				_add(&"blooms", Transform3D(frame, at))
			else:
				_add(StringName("ivy_%d" % mini(_rng.randi() % 3, body.floors)), Transform3D(frame, at))
		if side != HomeSite.Face.FRONT and _site.is_wet(side) and body.floors > 1 and length > 0.95 and _chance(0.6):
			# ระเบียงชั้นบนยื่นเหนือน้ำ
			var broad := minf(length - 0.05, 1.1)
			_add(&"balcony", Transform3D(Basis(along * broad, Vector3.UP, out), middle - along * broad / 2.0 + Vector3.UP * (body.base + GROUND + 0.12)))
		if side == HomeSite.Face.FRONT and body.floors > 1:
			var high := body.base + GROUND + UPPER * 0.62
			var reach := out * body.jetty
			var roll := _rng.randf()
			if body.is_shop:
				# ผ้ายาวมีตราเดียวกับป้าย ยื่นออกมาเหนือถนนที่มุมบ้าน
				_add(StringName("shopflag_%d" % _trade(body)), Transform3D(frame, from + along * (length - 0.08 if roll < 0.5 else 0.08) + Vector3.UP * (body.base + GROUND + UPPER * 0.92) + reach))
			elif _site.look == HomeRules.TOWN and roll < 0.34:
				_add(StringName("sign_%d" % (_rng.randi() % 3)), Transform3D(frame, from + along * (length - 0.75 if _chance(0.5) else -0.25) + Vector3.UP * (high - 0.10) + reach))
			elif roll < 0.55 and _tier > 0 or roll < 0.42:
				_add(StringName("banner_%d" % (_rng.randi() % 3)), Transform3D(frame, from + along * (length - 0.12 if _chance(0.5) else 0.12) + Vector3.UP * (high + 0.30) + reach))
			elif roll < 0.62 and length > 1.3:
				_add(&"balcony", Transform3D(Basis(along * 1.1, Vector3.UP, out), middle - along * 0.55 + Vector3.UP * (body.base + GROUND + 0.12) + reach))
		if side == body.door and body.base == 0.0:
			_add(&"lantern_m" if _site.look == HomeRules.MAGE else &"lantern", Transform3D(frame, from + along * (length * 0.5 - 0.5) + Vector3.UP * 1.12))
			if _chance(0.35):
				_add(&"blooms", Transform3D(frame, from + along * (length - 0.95)))
		# ชานมีหลังคาพาดออกจากผนังด้านที่เป็นสวน
		var room := _room_at(middle + out * 0.45, 0.5)
		if body.base == 0.0 and side != HomeSite.Face.FRONT and room and length > 1.2 and not body.is_shed and _chance(0.4):
			var count := clampi(roundi(length * _between(0.4, 0.9)), 1, 2)
			var begin := (length - count) * (0.0 if _chance(0.5) else 1.0)
			if begin < 0.0:
				continue
			for i in count:
				var place := Transform3D(frame, from + along * (begin + i))
				_add(&"porch_h" if body.roof == "h" else &"porch_r", place)
			_things.append(Vector3(middle.x + out.x * 0.45, middle.z + out.z * 0.45, 0.6))
	if is_green and body.roof == "r":
		var sides: Array[int] = _pair(HomeSite.Face.FRONT, HomeSite.Face.BACK) if body.along_x else _pair(HomeSite.Face.RIGHT, HomeSite.Face.LEFT)
		for side in sides:
			var length := (_corner(body, (side + 1) % 4, 0) - _corner(body, side, 0)).dot(_along(side))
			for i in maxi(1, floori(length)):
				if _chance(0.7 if _site.style == HomeRules.WOODS else 0.35):
					var half := body.half()
					_add(StringName("moss_%d" % (_rng.randi() % 2)), Transform3D(Basis(_along(side), Vector3.UP * half * body.steep, _out(side) * half),
						_corner(body, side, body.floors - 1) - _out(side) * half + Vector3.UP * body.top() + _along(side) * minf(i, length - 1.0)))


# ===== ริมน้ำ

## พื้นไม้บนเสา rails คือด้านที่มีราว บิตตามลำดับของด้าน
func _deck(x0: float, x1: float, z0: float, z1: float, y: float, on_posts := true, rails := 0) -> void:
	var across := maxi(1, roundi(x1 - x0))
	var deep := maxi(1, roundi(z1 - z0))
	var step := Vector2((x1 - x0) / across, (z1 - z0) / deep)
	for i in across:
		for j in deep:
			_put(&"deck", Vector3(x0 + step.x * i, y, z0 + step.y * j), 0.0, Vector3(step.x, 1, step.y))
	var corners: Array[Vector3] = [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)]
	for side in 4:
		var along := _along(side)
		var length := (corners[(side + 1) % 4] - corners[side]).dot(along)
		var count := maxi(1, roundi(length))
		for i in count:
			var place := Transform3D(Basis(along * length / count, Vector3.UP, _out(side)), corners[side] + along * length * i / count)
			_add(&"deck_edge", place)
			if rails & (1 << side):
				_add(&"deck_rail", Transform3D(place.basis, place.origin - _out(side) * 0.05))
	if not on_posts:
		return
	for i in across + 1:
		for j in deep + 1:
			# เสากลางผืนมองไม่เห็น
			if i > 0 and i < across and j > 0 and j < deep:
				continue
			var at := Vector3(clampf(x0 + step.x * i, x0 + 0.1, x1 - 0.1), WATER_BED, clampf(z0 + step.y * j, z0 + 0.1, z1 - 0.1))
			_put(&"post", at, 0.0, Vector3(1, y - WATER_BED + (0.35 if (i == 0 or i == across) and (j == 0 or j == deep) else 0.0), 1))


## ที่ดินส่วนที่อยู่เหนือน้ำเป็นพื้นไม้บนเสา บ้านตั้งอยู่บนนั้น
func _stand_in_water() -> void:
	var wide := _site.front.x
	var deep := _site.front.y
	if _site.stands == _whole(wide, deep):
		_deck(-wide, wide, -deep, deep, FLOOR)
		return
	for j in deep:
		var from := 0
		while from < wide:
			var to := from
			while to < wide and _site.stands & (1 << (j * HomeSite.MOST + to)):
				to += 1
			if to > from:
				_deck(from * 2.0 - wide, to * 2.0 - wide, j * 2.0 - deep, j * 2.0 - deep + 2.0, FLOOR)
			from = to + 1


static func _whole(wide: int, deep: int) -> int:
	var bits := 0
	for j in deep:
		bits |= ((1 << wide) - 1) << (j * HomeSite.MOST)
	return bits


## ด้านที่ติดน้ำ: ชานไม้ยื่นออกไป และเรือนไม้ยกเสาคร่อมน้ำ
func _reach_water() -> void:
	for side: int in HomeSite.Face.values():
		if not _site.is_wet(side):
			continue
		var wide := _site.wide_of(side) * 1.0
		var reach := _site.wide_of((side + 1) % 4) * 1.0
		var out := _out(side)
		var along := _along(side)
		var from := -wide + 0.15
		var to := wide - 0.15
		if wide > 1.0:
			from += _between(0.0, wide * 0.5)
			to -= _between(0.0, wide * 0.35)
		var a := along * from + out * (reach - 0.30)
		var b := along * to + out * (reach + _between(0.95, 1.35))
		var rails := 0b1111 & ~(1 << ((side + 2) % 4)) & ~(1 << side)
		_deck(minf(a.x, b.x), maxf(a.x, b.x), minf(a.z, b.z), maxf(a.z, b.z), DECK, true, rails)
		var end := along * lerpf(from, to, 0.5) + out * (reach + 0.95)
		_put(&"gbarrel", Vector3(end.x, DECK, end.z) - along * 0.4, _rng.randf() * TAU)
		if _chance(0.6):
			_add(&"gnet", Transform3D(Basis(along, Vector3.UP, out), Vector3(end.x, DECK, end.z) + along * 0.5 - out * 0.55))
		if _site.look == HomeRules.WHEEL and not _home.has_wheel:
			_home.has_wheel = true
			_home.wheel = Transform3D(Basis(along, Vector3.UP, out), along * (from - 0.55 if from > -wide + 0.9 else to + 0.35) + out * (reach + 0.34) + Vector3.UP * 0.30)


# ===== สวน

func _is_inside(x: float, z: float, r: float) -> bool:
	return absf(x) < _site.front.x - r and absf(z) < _site.front.y - r


func _room_at(at: Vector3, r: float) -> bool:
	return _is_inside(at.x, at.z, r * 0.6) and _bodies.all(func(body: Body) -> bool: return not body.holds(at.x, at.z, r * 0.7) or body.base > 1.0) \
		and _things.all(func(thing: Vector3) -> bool: return Vector2(thing.x - at.x, thing.y - at.z).length() > thing.z + r)


## กำแพงหินเตี้ยหรือรั้วไม้ปิดช่องว่างระหว่างเรือนตามขอบที่ดิน
func _fence_yard() -> void:
	if _site.is_afloat():
		return
	var is_lake := _site.style == HomeRules.LAKE
	var is_stone := _site.style != HomeRules.WOODS and not is_lake and not (_site.look == HomeRules.HUT and _chance(0.4))
	for side: int in HomeSite.Face.values():
		# ด้านที่ติดบ้านอื่นกั้นแค่ฝั่งเดียว
		if _site.is_wet(side) or (side == HomeSite.Face.FRONT and _site.look == HomeRules.INN) or (_site.is_joined(side) and side in [HomeSite.Face.LEFT, HomeSite.Face.BACK]):
			continue
		# บ้านริมน้ำเปิดโล่ง มีรั้วไม้แค่บางด้าน
		if is_lake and _chance(0.72):
			continue
		var wide := _site.wide_of(side) * 1.0
		var reach := _site.wide_of((side + 1) % 4) * 1.0 - 0.14
		var along := _along(side)
		var out := _out(side)
		var count := roundi(wide * 2.0 / 0.9)
		var step := (wide * 2.0 - 0.28) / count
		var free: Array[bool] = []
		for i in count:
			var at := along * (-wide + 0.14 + step * (i + 0.5)) + out * reach
			# ด้านหน้าไม่กั้นหน้าประตู
			var inner := at - out * (0.75 if side == HomeSite.Face.FRONT else 0.12)
			free.append(_bodies.all(func(body: Body) -> bool: return not body.holds(at.x, at.z, 0.02) and not body.holds(inner.x, inner.z, 0.10)))
		var gate := -1
		for i in count:
			if free[i] and side == HomeSite.Face.FRONT and (gate < 0 or _chance(0.5)):
				gate = i
		for i in count:
			var at := along * (-wide + 0.14 + step * i) + out * reach
			if not free[i]:
				continue
			var place := Transform3D(Basis(along * step, Vector3.UP, out), at)
			if i == gate:
				_add(&"wicket", Transform3D(place.basis, at))
				_put(&"gpath", at + along * step * 0.5 - out * 1.0 - Vector3(0.5, 0, 0), 0.0)
			else:
				_add((&"gwall_%d" % (_rng.randi() % 2) if is_stone else &"gfence") as StringName, place)
				if is_stone and (i == 0 or i == count - 1 or not free[i - 1]):
					_put(&"gwall_end", at)


## ของที่คนในบ้านใช้ ลานใหญ่มีจุดเด่นหนึ่งอย่างตรงกลาง
func _fill_yard() -> void:
	var wide := _site.front.x * 1.0
	var deep := _site.front.y * 1.0
	var is_afloat := _site.is_afloat()
	if wide >= 3.0 and deep >= 3.0 and not is_afloat and _site.look != HomeRules.INN:
		var focus: StringName = [&"gtree", &"gtree_bloom", &"gtree"][_rng.randi() % 3]
		for tries in 12:
			var at := Vector3(_between(-0.8, 0.8), 0, _between(-1.2, 0.8))
			if _room_at(at, 0.75):
				_put(focus, at, _rng.randf() * TAU, Vector3.ONE * _between(1.0, 1.2))
				_things.append(Vector3(at.x, at.z, 0.6))
				break
	# ต้นไม้ชิดขอบสวน หลังบ้านก่อนหน้าบ้าน ให้พุ่มใบล้อมหลังคา
	if not is_afloat:
		var trees := clampi(roundi(wide * deep * 0.30), 1, 4) if _site.style != HomeRules.LAKE else 1
		for tries in 26:
			if trees <= 0:
				break
			var at := Vector3(_between(-wide, wide), 0, _between(-deep, deep * (0.35 if tries < 16 else 1.0)))
			if maxf(absf(at.x) / wide, absf(at.z) / deep) < 0.55 or not _room_at(at, 0.46):
				continue
			var size := _between(0.78, 1.18)
			_put(&"gtree_bloom" if _chance(0.30) else &"gtree", at, _rng.randf() * TAU, Vector3(size, size * _between(1.0, 1.25), size))
			_things.append(Vector3(at.x, at.z, 0.40))
			trees -= 1
	var things: Array = {
		HomeRules.LAKE: [&"gshrub_green", &"gbarrel", &"gnet", &"gshrub", &"gwash", &"gherbs", &"gflowers"],
		HomeRules.CRAG: [&"gwood", &"gshrub_green", &"gsacks", &"gherbs", &"gbeds", &"gshrub"],
		HomeRules.WOODS: [&"gwood", &"gstump", &"gshrub_green", &"gherbs", &"gbarrel", &"gshrub_green"],
		HomeRules.FIELD: [&"gbeds", &"ghay", &"gsacks", &"gwash", &"gflowers", &"gtree", &"gwood"],
	}.get(_site.style, [&"gflowers", &"gshrub", &"gwash", &"gbeds", &"gsacks", &"gtree_bloom", &"gbarrel"])
	if _site.look == HomeRules.MAGE:
		things = [&"gpotions", &"gherbs", &"gmoon", &"gflowers", &"gmoon"]
	elif _site.look == HomeRules.INN:
		things = [&"gbarrel", &"gtable", &"gsacks", &"gwood", &"ghay"]
	if is_afloat:
		things = [&"gbarrel", &"gnet", &"gsacks", &"gwash", &"gbarrel", &"gnet"]
	var sizes: Dictionary[StringName, float] = {&"gwash": 0.8, &"gbeds": 0.62, &"gflowers": 0.6, &"gtree": 0.6, &"gtree_bloom": 0.55, &"ghay": 0.6, &"gnet": 0.55, &"gherbs": 0.45, &"gwood": 0.5, &"gmoon": 0.42, &"gpotions": 0.5, &"gtable": 0.75}
	var wanted := roundi(wide * deep * 1.5) + 1
	var number := _rng.randi() % things.size()
	for tries in wanted * 6:
		if wanted <= 0:
			break
		var kind: StringName = things[number % things.size()]
		var r: float = sizes.get(kind, 0.35)
		var at := Vector3(_between(-wide, wide), FLOOR if is_afloat else 0.0, _between(-deep, deep))
		if not _room_at(at, r):
			if tries % 4 == 3:
				number += 1
			continue
		var turn := 0.0 if _chance(0.5) else PI / 2.0
		if r < 0.4 or kind.begins_with("gtree"):
			turn = _rng.randf() * TAU
		var offset := Vector3(-0.5, 0, 0) if kind in [&"gbeds", &"gflowers"] else Vector3.ZERO
		_put(kind, at + Basis(Vector3.UP, turn) * offset, turn, Vector3.ONE * (_between(0.7, 0.95) if kind.begins_with("gtree") else 1.0))
		_things.append(Vector3(at.x, at.z, r * 0.9))
		number += 1
		wanted -= 1
