class_name PropsView
extends Node3D
## ของตั้งข้างบ้านและโคมข้างถนน เป็นแค่ภาพ ไม่กันที่ดินและไม่ขวางทางเดิน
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
const HOME_THINGS: Array[StringName] = [&"pots", &"planter", &"barrel", &"firewood", &"crate", &"pots", &"sacks", &"planter"]
const THINGS_PER_HOME := 2
## ของตั้งชิดบ้านแค่ไหน วัดจากกลางช่อง
const TO_WALL := 0.22
const LAMP_EVERY := 5
## ถนนที่ห่างอาคารเกินนี้ไม่มีโคม
const LAMP_NEAR := 3
const LAMP_SIDE := 0.43
const GLOW_SIZE := 5.0

var _sim: Simulation
var _glass := StandardMaterial3D.new()
var _pool := StandardMaterial3D.new()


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
	set_power(0.0)
	sim.town.changed.connect(refresh)
	refresh()


func set_power(power: float) -> void:
	_glass.emission_energy_multiplier = power * 0.75
	var strength := minf(power * 0.24, 0.32)
	_pool.albedo_color = Color(strength, strength * 0.62, strength * 0.28)


func refresh() -> void:
	for child in get_children():
		child.queue_free()
	var places: Dictionary[StringName, Array] = {}
	var taken: Dictionary[Vector2i, bool] = {}
	for building: Building in _sim.town.buildings.values():
		_furnish(building, places, taken)
	var lamps := _lamp_places()
	if not lamps.is_empty():
		places[&"lamp"] = lamps
	for kind in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[kind])
		var colors: Array[Color] = []
		colors.resize(spots.size())
		colors.fill(Color.WHITE)
		var many := NatureView.scatter(self, kind, spots, colors)
		many.visibility_range_end = 130.0
	if not lamps.is_empty():
		_add_light(NatureView.mesh_of(&"lamp_glass"), lamps, _glass)
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE * GLOW_SIZE
		disc.center_offset = Vector3(0.23, 0.07, 0)
		_add_light(disc, lamps, _pool)


## ช่องหญ้าว่างรอบอาคาร พร้อมทิศที่หันเข้าหาอาคาร
func open_sides(building: Building) -> Dictionary[Vector2i, Vector2i]:
	var found: Dictionary[Vector2i, Vector2i] = {}
	var rect := building.footprint()
	for cell in Town.cells_in(rect):
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			if not rect.has_point(next) and _sim.town.check_cell(next) == Town.BuildError.OK \
					and _sim.world.terrain_at(next) == WorldMap.Terrain.GRASS \
					and not _sim.town.yards.any(func(yard: Yard) -> bool: return yard.cell == next or next in yard.seats()):
				found[next] = -side
	return found


func _furnish(building: Building, places: Dictionary[StringName, Array], taken: Dictionary[Vector2i, bool]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = building.id * 7919
	var things: Array = YARDS.get(building.type, []).duplicate()
	if building.type == BuildingTypes.COTTAGE:
		for i in THINGS_PER_HOME:
			things.append(HOME_THINGS[(building.id * 3 + i * 5) % HOME_THINGS.size()])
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
		var near := 0.0 if thing == &"well" else TO_WALL
		var along := to_wall.orthogonal() * rng.randf_range(-0.12, 0.12)
		var turn := atan2(to_wall.x, to_wall.y) + PI + rng.randf_range(-0.2, 0.2)
		if not places.has(thing):
			places[thing] = []
		places[thing].append(Transform3D(Basis(Vector3.UP, turn), Grid3D.to_world(Vector2(cell) + to_wall * near + along)))


## โคมเรียงห่างเท่าๆ กันตามถนนในเมือง ยืนริมด้านที่ไม่มีถนน
func _lamp_places() -> Array[Transform3D]:
	var lamps: Array[Transform3D] = []
	for cell in _sim.town.road_cells():
		if posmod(cell.x + cell.y, LAMP_EVERY) != 0 or not _near_building(cell):
			continue
		for side: Vector2i in [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]:
			if not _sim.town.has_road(cell + side):
				var into := Vector2(-side)
				lamps.append(Transform3D(Basis(Vector3.UP, atan2(-into.y, into.x)), Grid3D.to_world(Vector2(cell) + Vector2(side) * LAMP_SIDE)))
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
