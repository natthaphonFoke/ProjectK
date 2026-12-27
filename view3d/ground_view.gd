class_name GroundView
extends Node3D
## พื้นดิน น้ำ และถนน วาดด้วย shader จากภาพเล็กที่หนึ่งพิกเซลคือหนึ่งช่อง
## นอกแผนที่เป็นทะเล แผนที่จึงเป็นเกาะ

const PAD := 6
const CHUNK := 8
const STEPS_PER_CELL := 3
const WATER_HEIGHT := -0.38
const WATER_SIZE := 1200.0
const GRID_STRENGTH := 0.10
## ความกว้างที่กลางทางของแต่ละผิว ถนนหินเต็มช่องเป็น 1 ทางดินแคบพอดีตัวคน และเลขผิวที่ shader ใช้แยก
const WAYS: Dictionary[Streets.Way, Vector2] = {Streets.Way.PATH: Vector2(0.66, 0.0), Streets.Way.GRAVEL: Vector2(0.80, 0.42), Streets.Way.COBBLE: Vector2(1.0, 1.0)}
## ซอยในย่าน และพื้นที่คนย่ำรอบเรือนแถว
const TOWN_LANE := Vector2(0.82, 1.0)
const LANE := Vector2(0.72, 0.42)
const UNDER_ROW := Vector2(0.56, 0.42)
const PAVED_LOOKS: Array[StringName] = [HomeRules.TOWN, HomeRules.BELFRY]
## ขอบลานเข้ามาจากขอบช่องเล็กน้อย เห็นถนนหินล้อมลาน
const PLAZA_PAVING := 0.86
const PAVED_TYPES: Array[StringName] = [BuildingTypes.TOWN_HALL, BuildingTypes.STOREHOUSE]

var _sim: Simulation
var _cells: Image
## ทางเดินที่วาดไว้แล้ว: ถนน ซอย ลาน และพื้นใต้เรือนแถว ใช้หาช่องที่เปลี่ยน
var _walks: Dictionary[Vector2i, Vector2] = {}
var _texture: ImageTexture
var _road_paint: RoadPaint
## r ลานปูหินใต้ศาลากลาง คลัง และบ้านใหญ่ g ลานดินรอบกองไฟ
var _paved: Image
var _paved_texture: ImageTexture
var _ground := ShaderMaterial.new()
var _water := ShaderMaterial.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	var size := sim.world.size + Vector2i(PAD, PAD) * 2
	_cells = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	if Look.painted:
		_ground = Look.ground()
		_water = Look.water()
	else:
		_ground.shader = preload("res://view3d/ground.gdshader")
		_water.shader = preload("res://view3d/water.gdshader")
	_walks = _find_walks()
	_paint_all()
	_texture = ImageTexture.create_from_image(_cells)
	_road_paint = RoadPaint.new(sim.world.size, PAD)
	_road_paint.refresh(_walks, sim.town.road_shape())
	_paved = Image.create_empty(size.x, size.y, false, Image.FORMAT_RG8)
	_paint_yards()
	_paved_texture = ImageTexture.create_from_image(_paved)
	_ground.set_shader_parameter(&"paved", _paved_texture)
	_ground.set_shader_parameter(&"grass_paint", preload("res://assets/ground/grass.jpg"))
	_ground.set_shader_parameter(&"road_paint", preload("res://assets/ground/road.jpg"))
	_ground.set_shader_parameter(&"paving_paint", preload("res://assets/ground/paving.jpg"))
	var noise := create_noise()
	var users: Array[ShaderMaterial] = [_ground, _water]
	if Look.painted:
		users.append(Look.grass())
		Look.grass().set_shader_parameter(&"paved", _paved_texture)
	for material in users:
		material.set_shader_parameter(&"cells", _texture)
		material.set_shader_parameter(&"roads", _road_paint.texture)
		material.set_shader_parameter(&"noise", noise)
		material.set_shader_parameter(&"map_size", Vector2(sim.world.size))
		material.set_shader_parameter(&"cell_size", Grid3D.CELL)
		material.set_shader_parameter(&"pad", float(PAD))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(CHUNK, CHUNK) * Grid3D.CELL
	mesh.subdivide_width = CHUNK * STEPS_PER_CELL - 1
	mesh.subdivide_depth = CHUNK * STEPS_PER_CELL - 1
	mesh.material = _ground
	# แบ่งเป็นผืนย่อย เพราะหนึ่ง mesh รับแสงจากตะเกียงได้จำกัด
	for y in range(-CHUNK, sim.world.size.y + CHUNK, CHUNK):
		for x in range(-CHUNK, sim.world.size.x + CHUNK, CHUNK):
			var chunk := MeshInstance3D.new()
			chunk.mesh = mesh
			chunk.position = Grid3D.rect_center(Rect2i(x, y, CHUNK, CHUNK))
			chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			chunk.extra_cull_margin = 2.0
			add_child(chunk)
	var sea := MeshInstance3D.new()
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(WATER_SIZE, WATER_SIZE)
	sea_mesh.material = _water
	sea.mesh = sea_mesh
	sea.position = Grid3D.to_world(Vector2(sim.world.size) / 2.0) + Vector3(0, WATER_HEIGHT, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	sim.world.terrain_changed.connect(func(cell: Vector2i) -> void:
		_paint(cell)
		_texture.update(_cells))


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	_refresh_roads()
	_paint_yards()
	_paved_texture.update(_paved)


func show_grid(on: bool) -> void:
	_ground.set_shader_parameter(&"grid", GRID_STRENGTH if on else 0.0)


## ซอยแคบกว่าถนน และพื้นรอบเรือนแถวต่อเนื่องกับถนนหน้าบ้าน
func _find_walks() -> Dictionary[Vector2i, Vector2]:
	var walks: Dictionary[Vector2i, Vector2] = {}
	var town := _sim.town
	if town.quarter.plan:
		var paved: Dictionary[Vector2i, bool] = {}
		for building: Building in town.buildings.values():
			if town.look_of(building) in PAVED_LOOKS:
				for cell in building.cells():
					if town.is_water(cell):
						continue
					walks[cell] = UNDER_ROW
					for step in Town.NEIGHBORS:
						paved[cell + step] = true
		for cell in town.quarter.plan.lanes:
			if town.is_water(cell):
				continue
			walks[cell] = TOWN_LANE if paved.has(cell) and town.era > 0 else LANE
		for cell in town.quarter.plan.greens:
			if town.is_water(cell):
				continue
			walks[cell] = WAYS[Streets.Way.COBBLE if town.era > 0 else Streets.Way.GRAVEL]
	for cell in town.road_cells():
		if not town.is_water(cell):
			walks[cell] = WAYS[town.way_of(cell)]
	return walks


func _refresh_roads() -> void:
	var walks := _find_walks()
	var changed := walks.keys().filter(func(cell: Vector2i) -> bool: return _walks.get(cell, Vector2.ZERO) != walks[cell])
	changed.append_array(_walks.keys().filter(func(cell: Vector2i) -> bool: return not walks.has(cell)))
	_walks = walks
	if Look.painted:
		_road_paint.refresh(walks, _sim.town.road_shape())
	if changed.is_empty():
		return
	for cell: Vector2i in changed:
		_paint(cell)
	_texture.update(_cells)


func _paint_yards() -> void:
	_paved.fill(Color.BLACK)
	for building: Building in _sim.town.buildings.values():
		if building.type in PAVED_TYPES or building.is_merged():
			for cell in building.cells():
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(1, 0, 0))
	if Look.painted:
		var sides := Surroundings.sides(_sim.town)
		for cell in sides:
			if sides[cell] == Surroundings.Ground.WORK:
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(0, 0.62, 0))
	if _sim.town.era > 0:
		# ลานของเมืองปูแผ่นหินใหญ่ ต่างจากถนนที่ปูหินก้อน
		var kinds := _sim.town.street_kinds()
		for cell in kinds:
			if kinds[cell] == Streets.Kind.PLAZA:
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(PLAZA_PAVING, 0, 0))
	for yard in _sim.town.yards:
		var spot := yard.cell + Vector2i(PAD, PAD)
		for around in Neighborhoods.around(spot):
			_paved.set_pixelv(around, Color(_paved.get_pixelv(around).r, 0.5, 0))
		_paved.set_pixelv(spot, Color(0, 1, 0))


func _paint_all() -> void:
	_cells.fill(Color(1, 0, 0, 0))
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _sim.world.size)):
		_paint(cell)


func _paint(cell: Vector2i) -> void:
	var terrain := _sim.world.terrain_at(cell)
	_cells.set_pixelv(cell + Vector2i(PAD, PAD), Color(
		float(terrain == WorldMap.Terrain.WATER), float(terrain == WorldMap.Terrain.FOREST),
		float(terrain == WorldMap.Terrain.ROCK), _walks.get(cell, Vector2.ZERO).x))


static func create_noise() -> ImageTexture:
	var source := FastNoiseLite.new()
	source.seed = 7
	source.frequency = 0.03
	source.fractal_octaves = 4
	var image := source.get_seamless_image(256, 256)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
