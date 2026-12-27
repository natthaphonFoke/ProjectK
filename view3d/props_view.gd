class_name PropsView
extends Node3D
## ของตั้งข้างบ้านและโคมข้างถนน เป็นแค่ภาพ ไม่กันที่ดินและไม่ขวางทางเดิน และของตกแต่งที่ผู้เล่นวาง (Decor)
## ที่ตั้งสุ่มจากหมายเลขอาคาร วาดใหม่กี่ครั้งจึงเหมือนเดิม

const KINDS: Array[StringName] = [&"barrels", &"barrel", &"crates", &"crate", &"sacks", &"logs", &"firewood",
	&"blocks", &"pots", &"planter", &"urn", &"well", &"cart", &"lamp"]
## ของประจำอาคารแต่ละชนิด
const YARDS: Dictionary[StringName, Array] = {
	BuildingTypes.TOWN_HALL: [&"well", &"urn", &"urn", &"planter"],
	BuildingTypes.STOREHOUSE: [&"crates", &"barrels", &"cart", &"sacks"],
	BuildingTypes.WOODCUTTER: [&"logs", &"logs", &"firewood"],
	BuildingTypes.QUARRY: [&"blocks", &"blocks", &"cart"],
	BuildingTypes.FARM: [&"sacks", &"cart", &"barrels"],
	BuildingTypes.HUNTER: [&"firewood", &"barrel", &"crate"],
}
## แนวภาพวาด: ของรอบอาคารบอกว่าฝั่งนี้เป็นที่อยู่หรือโรงงาน
const PAINTED_YARDS: Dictionary[StringName, Array] = {
	BuildingTypes.TOWN_HALL: [&"well", &"seat", &"urn", &"planter", &"seat", &"urn"],
	BuildingTypes.STOREHOUSE: [&"crates", &"barrels", &"cart", &"sacks", &"crate", &"barrel"],
	BuildingTypes.WOODCUTTER: [&"logs", &"sawbuck", &"logs", &"stump", &"firewood", &"logs"],
	BuildingTypes.QUARRY: [&"rubble", &"blocks", &"cart", &"blocks", &"rubble", &"crate"],
	BuildingTypes.FARM: [&"haystack", &"cart", &"haystack", &"sacks"],
	BuildingTypes.HUNTER: [&"rack", &"stump", &"firewood", &"barrel"],
}
const PAINTED_HOME_THINGS: Array[StringName] = [&"laundry", &"vegetables", &"seat", &"planter", &"beehive", &"pots",
	&"vegetables", &"seat", &"urn", &"barrel", &"laundry", &"firewood"]
const PAINTED_PER_HOME := 3
## ของชิ้นใหญ่อยู่กลางช่อง ไม่ชิดผนัง
const WIDE: Array[StringName] = [&"well", &"laundry", &"vegetables", &"haystack", &"rack", &"sawbuck"]
const HOME_THINGS: Array[StringName] = [&"pots", &"planter", &"barrel", &"firewood", &"crate", &"pots", &"sacks", &"planter"]
const THINGS_PER_HOME := 2
## ของตั้งชิดบ้านแค่ไหน วัดจากกลางช่อง
const TO_WALL := 0.22
## ของชิดผนังที่เอียงห่างผนังเท่านี้ช่อง
const FROM_WALL := 0.24
const LAMP_EVERY := 5
## ถนนที่ห่างอาคารเกินนี้ไม่มีโคม
const LAMP_NEAR := 3
const LAMP_SIDE := 0.43
const COURT_LAMP := 0.95
const GLOW_SIZE := 5.0

## โมเดลของของตกแต่ง ต้นไม้ใช้แบบเดียวกับในป่า
const DECOR_MODELS: Dictionary[StringName, StringName] = {
	Decor.FLOWERS: &"flowerbed", Decor.SEAT: &"seat", Decor.TOPIARY: &"topiary", Decor.BANNER: &"banner", Decor.WELL: &"well", Decor.STATUE: &"statue",
	Decor.LIGHTHOUSE: &"lighthouse", Decor.SILK_ARCH: &"silkarch", Decor.CRYSTAL: &"crystal", Decor.WINDMILL: &"windmill"}
## ดุมใบพัดของกังหันน้อย
const HUB := Vector3(0, 1.62, 0.62)
const SAIL_SPEED := 0.9
## ลำแสงประภาคารออกจากห้องตะเกียงสูงเท่านี้ กวาดช้าๆ รอบเมือง
const BEAM_HEIGHT := 2.48
const BEAM_LENGTH := 7.0
const BEAM_SPEED := 0.45
## ของที่ส่องแสงลงพื้นตอนกลางคืน และขนาดวงแสง
const SHINING: Dictionary[StringName, float] = {Decor.LIGHTHOUSE: 9.0, Decor.CRYSTAL: 5.5, Decor.SILK_ARCH: 4.0, Decor.STATUE: 3.0}
const TREE_SIZE := 0.72
## ของริมน้ำ อยู่ในไฟล์เดียวกับบ้านในย่าน
const WATERSIDE: Array[StringName] = [&"boat"]
## ของที่แตะพื้นแค่ปลายเสา
const HANGING: Array[StringName] = [&"laundry", &"lamp", &"fence"]

var _sim: Simulation
## ช่องข้างบ้านที่มีของตั้งอยู่
var furnished: Dictionary[Vector2i, bool] = {}
## ช่องที่ลานและทุ่งใช้อยู่ (CourtsView)
var reserved: Dictionary[Vector2i, bool] = {}
## ของที่ตั้งอยู่แล้ว ชิ้นที่เพิ่งมาจึงเด้งขึ้นจากพื้นได้
var _standing: Dictionary[String, bool] = {}
var _glass := StandardMaterial3D.new()
var _pool := StandardMaterial3D.new()
var _power := 0.0
## รอยฐานของทุกชิ้น (Footings)
var _feet: Array[Transform2D] = []
## แสงเย็นของผลึก
var _cool := StandardMaterial3D.new()
var _cool_pool: StandardMaterial3D
var _ray := StandardMaterial3D.new()
var _sails: Array[MeshInstance3D] = []
var _beams: Array[Node3D] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	_glass.albedo_color = Color("8a6a3c")
	_glass.emission_enabled = true
	_glass.emission = Color("ffb861")
	_pool.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_pool.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_pool.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_pool.disable_fog = true
	_pool.albedo_texture = Puffs.soft_disc()
	_cool_pool = _pool.duplicate()
	for material: StandardMaterial3D in [_cool, _ray]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.disable_fog = true
	_ray.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color.WHITE, Color.BLACK])
	var strip := GradientTexture2D.new()
	strip.gradient = fade
	# ด้านข้างของทรงกระบอกใช้ครึ่งบนของภาพ
	strip.fill_to = Vector2(0, 0.5)
	_ray.albedo_texture = strip
	set_power(0.0)
	refresh()


func set_power(power: float) -> void:
	_glass.emission_energy_multiplier = power * 0.75
	var strength := minf(power * 0.24, 0.32)
	_pool.albedo_color = Color(strength, strength * 0.62, strength * 0.28)
	_cool_pool.albedo_color = Color(strength * 0.30, strength * 0.85, strength * 0.80)
	_cool.albedo_color = Color(0.10, 0.42, 0.38) * minf(power, 1.0)
	_ray.albedo_color = Color(0.34, 0.27, 0.13) * minf(power, 1.0)
	for beam in _beams:
		beam.visible = power > 0.05
	_power = power


func feet() -> Array[Transform2D]:
	return _feet


func _process(delta: float) -> void:
	for sails in _sails:
		sails.rotate_object_local(Vector3.BACK, delta * SAIL_SPEED)
	for beam in _beams:
		beam.rotate_y(delta * BEAM_SPEED)


func refresh() -> void:
	_sails.clear()
	_beams.clear()
	_feet.clear()
	for child in get_children():
		child.queue_free()
	var places: Dictionary[StringName, Array] = {}
	var taken := reserved.duplicate()
	for building: Building in _sim.town.buildings.values():
		_furnish(building, places, taken)
		if Look.painted and building.type == BuildingTypes.FARM:
			_fence(building, places)
	_line_shore(places)
	furnished = taken
	var lamps := _lamp_places()
	if not lamps.is_empty():
		places[&"lamp"] = lamps
	var standing: Dictionary[String, bool] = {}
	_decorate(standing)
	for kind in places:
		if Look.painted and kind not in WATERSIDE and kind not in HANGING:
			for spot: Transform3D in places[kind]:
				_feet.append(Footings.under(BuildingModels.thing(kind), spot))
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		var colors: Array[Color] = []
		colors.resize(spots.size())
		colors.fill(Color.WHITE)
		var many: MultiMeshInstance3D
		if Look.painted:
			many = Look.scatter_mesh(self, HomeBuilder.mesh_of(StringName("q_" + kind)) if kind in WATERSIDE else BuildingModels.thing(kind), spots, colors, BuildingModels.thing_material(), _births(kind, spots, standing))
		else:
			many = NatureView.scatter(self, kind, spots, colors)
		many.visibility_range_end = 130.0
	_standing = standing
	if not lamps.is_empty():
		_add_light(NatureView.mesh_of(&"lamp_glass"), lamps, _glass)
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * GLOW_SIZE
		disc.center_offset = Vector3(0.23, 0.07, 0)
		_add_light(disc, lamps, _pool)


## ของตกแต่งใช้โมเดลชุดใหม่ทั้งสองแนวภาพ
func _decorate(standing: Dictionary[String, bool]) -> void:
	var places: Dictionary[StringName, Array] = {}
	for cell in _sim.town.decor_cells():
		var type := _sim.town.decor_at(cell)
		if type != Decor.LAMP and type != Decor.RUIN:
			places.get_or_add(type, []).append(decor_place(type, _sim.town.decor_spot(cell), _sim.town.decor_yaw(cell)))
	for type in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[type])
		var colors: Array[Color] = []
		for spot in spots:
			colors.append(tree_color(Grid3D.to_cell(spot.origin)) if type == Decor.TREE else Color.WHITE)
			if type not in [Decor.TREE, Decor.BANNER, Decor.SILK_ARCH]:
				_feet.append(Footings.under(decor_mesh(type), spot))
		Look.scatter_mesh(self, decor_mesh(type), spots, colors, Look.leaf() if type == Decor.TREE else BuildingModels.thing_material(),
			_births(type, spots, standing)).visibility_range_end = 160.0
		if SHINING.has(type):
			var disc := PlaneMesh.new()
			disc.size = Vector2.ONE * SHINING[type]
			disc.center_offset.y = 0.08
			_add_light(disc, spots, _cool_pool if type == Decor.CRYSTAL else _pool)
		if type == Decor.STATUE:
			var ring: Array[Transform3D] = []
			var petals: Array[Color] = []
			for spot in spots:
				ring.append_array(StreetsView.moon_ring(Vector2(spot.origin.x, spot.origin.z) / Grid3D.CELL))
			petals.resize(ring.size())
			petals.fill(Color.WHITE)
			Look.scatter_mesh(self, HomeBuilder.mesh_of(&"gmoon"), ring, petals, BuildingModels.thing_material(), _births(&"gmoon", ring, standing)).visibility_range_end = 90.0
		if type == Decor.CRYSTAL:
			_add_light(BuildingModels.thing(&"crystalglow"), spots, _cool)
		if type == Decor.LIGHTHOUSE:
			for spot in spots:
				_add_beam(spot.origin + Vector3.UP * BEAM_HEIGHT)
		if type == Decor.WINDMILL:
			for spot in spots:
				_add_sails(spot)


func _add_beam(from: Vector3) -> void:
	var beam := Node3D.new()
	beam.position = from
	beam.rotation.y = Time.get_ticks_msec() / 1000.0 * BEAM_SPEED
	var cone := CylinderMesh.new()
	cone.top_radius = 0.10
	cone.bottom_radius = 0.75
	cone.height = BEAM_LENGTH
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 16
	var ray := MeshInstance3D.new()
	ray.mesh = cone
	ray.material_override = _ray
	ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ปลายแคบอยู่ที่ตะเกียง ก้มลงเล็กน้อย
	ray.rotation.x = -PI / 2.0 + 0.10
	ray.position = ray.basis * Vector3.DOWN * (BEAM_LENGTH / 2.0 + 0.15)
	beam.add_child(ray)
	beam.visible = _power > 0.05
	add_child(beam)
	_beams.append(beam)


func _add_sails(mill: Transform3D) -> void:
	var sails := MeshInstance3D.new()
	sails.mesh = BuildingModels.thing(&"sails")
	sails.material_override = BuildingModels.thing_material()
	sails.transform = mill * Transform3D(Basis.IDENTITY, HUB)
	sails.rotate_object_local(Vector3.BACK, Time.get_ticks_msec() / 1000.0 * SAIL_SPEED)
	add_child(sails)
	_sails.append(sails)


static func decor_mesh(type: StringName) -> Mesh:
	return Look.mesh(&"p_round") if type == Decor.TREE else BuildingModels.thing(&"lamp" if type == Decor.LAMP else DECOR_MODELS[type])


static func tree_color(cell: Vector2i) -> Color:
	return PaintedNature.BLOSSOMS[absi(hash(cell)) % 2]


static func decor_place(type: StringName, spot: Vector2, yaw: float) -> Transform3D:
	var size := TREE_SIZE if type == Decor.TREE else 1.0
	# แขนโคมชี้ไปทาง +X ของอื่นหันหน้าไปทาง +Z
	var turn := yaw - (PI / 2.0 if type == Decor.LAMP else 0.0)
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Grid3D.to_world(spot))


## ช่องหญ้าว่างรอบอาคาร พร้อมทิศที่หันเข้าหาอาคาร
func open_sides(building: Building) -> Dictionary[Vector2i, Vector2i]:
	var found: Dictionary[Vector2i, Vector2i] = {}
	var own := building.cells()
	for cell in own:
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			if next not in own and _sim.town.check_cell(next) == Town.BuildError.OK and not _sim.town.quarter.has(next) \
					and _sim.world.terrain_at(next) == WorldMap.Terrain.GRASS \
					and not _sim.town.yards.any(func(yard: Yard) -> bool: return yard.cell == next or next in yard.seats()):
				found[next] = -side
	return found


func _furnish(building: Building, places: Dictionary[StringName, Array], taken: Dictionary[Vector2i, bool]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = building.id * 7919
	var things: Array = (PAINTED_YARDS if Look.painted else YARDS).get(building.type, []).duplicate()
	if building.type == BuildingTypes.COTTAGE:
		var choices := PAINTED_HOME_THINGS if Look.painted else HOME_THINGS
		for i in (PAINTED_PER_HOME if Look.painted else THINGS_PER_HOME):
			things.append(choices[(building.id * 3 + i * 5) % choices.size()])
	var sides := open_sides(building)
	var cells: Array[Vector2i] = sides.keys()
	for thing: StringName in things:
		cells = cells.filter(func(cell: Vector2i) -> bool: return not taken.has(cell))
		if cells.is_empty():
			return
		var cell: Vector2i = cells[rng.randi() % cells.size()]
		taken[cell] = true
		var to_wall := Vector2(sides[cell])
		# บ่อน้ำใหญ่กว่าของอื่นจึงอยู่กลางช่อง
		var near := 0.0 if thing in WIDE else TO_WALL
		var along := to_wall.orthogonal() * rng.randf_range(-0.12, 0.12)
		var turn := atan2(to_wall.x, to_wall.y) + PI + rng.randf_range(-0.2, 0.2)
		var spot := Vector2(cell) + to_wall * near + along
		if building.is_free:
			# ผนังเอียง ของตั้งชิดแนวผนังจริงและหันตามผนัง
			var wall := _by_wall(building, Vector2(cell), 0.0 if thing in WIDE else 1.0)
			spot = wall.origin
			turn = wall.get_rotation() + rng.randf_range(-0.2, 0.2)
		if not places.has(thing):
			places[thing] = []
		places[thing].append(Transform3D(Basis(Vector3.UP, turn), Grid3D.to_world(spot)))


## จุดชิดผนังด้านที่ใกล้ช่องนี้ที่สุด มุมคือทิศที่หันออกจากผนัง snug 0 คืออยู่ที่เดิมแต่ไม่ล้ำผนัง
func _by_wall(building: Building, at: Vector2, snug: float) -> Transform2D:
	var half := Vector2(building.front()) / 2.0
	var local := Plot.inside(at, building.spot, building.heading)
	var past := local.abs() - half
	var turn := building.heading
	if past.x > past.y:
		local.x = signf(local.x) * (half.x + lerpf(maxf(past.x, 0.45), FROM_WALL, snug))
		turn += signf(local.x) * PI / 2.0
	else:
		local.y = signf(local.y) * (half.y + lerpf(maxf(past.y, 0.45), FROM_WALL, snug))
		turn += 0.0 if local.y > 0.0 else PI
	return Transform2D(turn, building.spot + Plot.side_of(building.heading) * local.x + Plot.front_of(building.heading) * local.y)


## เวลาเกิดของแต่ละชิ้น ตอนเปิดเกมทุกชิ้นมีอยู่แล้ว
func _births(kind: StringName, spots: Array[Transform3D], standing: Dictionary[String, bool]) -> Array[float]:
	var births: Array[float] = []
	for i in spots.size():
		var key := "%s %s" % [kind, spots[i].origin.snappedf(0.01)]
		standing[key] = true
		births.append(0.0 if _standing.is_empty() or _standing.has(key) else Look.now + i * 0.07)
	return births


## เรือของบ้านริมน้ำ หลังละหนึ่งลำ ชานไม้อยู่กับตัวบ้าน (HomeBuilder)
func _line_shore(places: Dictionary[StringName, Array]) -> void:
	var used: Dictionary[Vector2i, bool] = {}
	for building: Building in _sim.town.buildings.values():
		if not building.is_done() or _sim.town.look_of(building) != HomeRules.SHORE:
			continue
		var best := Vector2i.ZERO
		var side_of := Vector2i.ZERO
		for cell in building.cells():
			for side: Vector2i in HomePlan.SIDES:
				var next := cell + side
				if not used.has(next) and _is_water(next) and (side_of == Vector2i.ZERO or hash(next) < hash(best)):
					best = next
					side_of = side
		if side_of == Vector2i.ZERO:
			continue
		used[best] = true
		var turn := atan2(side_of.x, side_of.y)
		# เรือจอดข้างท่าถ้ามีน้ำพอ
		for step: Vector2i in [side_of, Vector2i(side_of.y, side_of.x), -Vector2i(side_of.y, side_of.x)]:
			var spot := best + step
			if _is_water(spot) and not used.has(spot) and (step == side_of or _is_water(spot + side_of)):
				used[spot] = true
				var lies := turn + (PI / 2.0 if step == side_of else 0.0) + 0.15
				places.get_or_add(&"boat", []).append(Transform3D(Basis(Vector3.UP, lies + PI / 2.0), Grid3D.to_world(Vector2(spot) - Vector2(step) * 0.12) + Vector3.UP * GroundView.WATER_HEIGHT))
				break


func _is_water(cell: Vector2i) -> bool:
	return _sim.town.is_open_water(cell)


## รั้วตามขอบไร่ เว้นด้านที่ติดถนนหรืออาคาร
func _fence(building: Building, places: Dictionary[StringName, Array]) -> void:
	if building.is_free:
		for i in 4 * building.size:
			var out := Plot.front_of(building.heading + i / building.size * PI / 2.0)
			var along := out.orthogonal() * (i % building.size - (building.size - 1) / 2.0)
			var beside := Vector2i((building.spot + along + out * (building.size / 2.0 + 0.5)).round())
			if not _sim.town.has_road(beside) and _sim.town.building_at(beside) in [null, building]:
				places.get_or_add(&"fence", []).append(Transform3D(Basis(Vector3.UP, Plot.heading_to(out)), Grid3D.to_world(building.spot + along + out * (building.size / 2.0 - 0.03))))
		return
	var rect := building.footprint()
	for cell in Town.cells_in(rect):
		for step: Vector2i in Town.NEIGHBORS:
			var next := cell + step
			if rect.has_point(next) or _sim.town.has_road(next) or _sim.town.building_at(next):
				continue
			if not places.has(&"fence"):
				places[&"fence"] = []
			var turn := 0.0 if step.x == 0 else PI / 2.0
			places[&"fence"].append(Transform3D(Basis(Vector3.UP, turn), Grid3D.to_world(Vector2(cell) + Vector2(step) * 0.47)))


## โคมเรียงห่างเท่าๆ กันตามถนนในเมือง ยืนริมด้านที่ไม่มีถนน
func _lamp_places() -> Array[Transform3D]:
	var lamps: Array[Transform3D] = []
	for cell in _sim.town.decor_cells():
		if _sim.town.decor_at(cell) == Decor.LAMP:
			lamps.append(decor_place(Decor.LAMP, _sim.town.decor_spot(cell), _sim.town.decor_yaw(cell)))
	for court in _sim.town.courts().courts:
		# ลานกว้างมีโคมหนึ่งต้นที่มุมหนึ่ง ส่องเข้าหาจุดเด่น
		for corner: Vector2i in [Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, 1)]:
			if court.feature != Courts.Feature.FIRE and court.heart + corner in court.cells:
				var out := Vector2(corner)
				lamps.append(Transform3D(Basis(Vector3.UP, atan2(out.y, -out.x)), Grid3D.to_world(Vector2(court.heart) + out * COURT_LAMP)))
				break
	for cell in _sim.town.road_cells():
		if posmod(cell.x + cell.y, LAMP_EVERY) != 0 or not _near_building(cell) or _sim.town.street_things().has(cell) or _sim.town.is_stairs(cell):
			continue
		for side: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			if not _sim.town.has_road(cell + side):
				var shape := _sim.town.road_shape()
				# ยืนริมถนนที่โค้ง ด้านเดียวกับช่องที่ไม่มีถนน
				var along := shape.along(cell)
				var into := along.orthogonal() if along else Vector2(-side)
				if into.dot(Vector2(-side)) < 0.0:
					into = -into
				lamps.append(Transform3D(Basis(Vector3.UP, atan2(-into.y, into.x)), Grid3D.to_world(shape.spot(cell) - into * LAMP_SIDE)))
				break
	return lamps


func _near_building(cell: Vector2i) -> bool:
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(LAMP_NEAR)).any(func(near: Vector2i) -> bool:
		return _sim.town.building_at(near) != null)


func _add_light(mesh: Mesh, places: Array[Transform3D], material: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
