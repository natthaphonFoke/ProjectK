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
const PAVED_TYPES: Array[StringName] = [BuildingTypes.TOWN_HALL, BuildingTypes.STOREHOUSE]

var _sim: Simulation
var _cells: Image
## ถนนที่วาดไว้แล้ว ใช้หาช่องที่เปลี่ยน
var _roads: Dictionary[Vector2i, bool] = {}
var _texture: ImageTexture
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
	_paint_all()
	for cell in sim.town.road_cells():
		_roads[cell] = true
	_texture = ImageTexture.create_from_image(_cells)
	_paved = Image.create_empty(size.x, size.y, false, Image.FORMAT_RG8)
	_paint_yards()
	_show_age()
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
	_show_age()
	_paved_texture.update(_paved)


func show_grid(on: bool) -> void:
	_ground.set_shader_parameter(&"grid", GRID_STRENGTH if on else 0.0)


## หมู่บ้านเดินบนทางดิน พอเป็นเมืองแล้วถนนปูหิน
func _show_age() -> void:
	_ground.set_shader_parameter(&"cobbled", 1.0 if _sim.town.era > 0 else 0.0)


func _refresh_roads() -> void:
	var roads: Dictionary[Vector2i, bool] = {}
	for cell in _sim.town.road_cells():
		roads[cell] = true
	var changed := roads.keys().filter(func(cell: Vector2i) -> bool: return not _roads.has(cell))
	changed.append_array(_roads.keys().filter(func(cell: Vector2i) -> bool: return not roads.has(cell)))
	_roads = roads
	if changed.is_empty():
		return
	for cell: Vector2i in changed:
		_paint(cell)
	_texture.update(_cells)


func _paint_yards() -> void:
	_paved.fill(Color.BLACK)
	for building: Building in _sim.town.buildings.values():
		if building.type in PAVED_TYPES or building.is_merged():
			var rect := building.footprint()
			_paved.fill_rect(Rect2i(rect.position + Vector2i(PAD, PAD), rect.size), Color(1, 0, 0))
	if Look.painted:
		var sides := Surroundings.sides(_sim.town)
		for cell in sides:
			if sides[cell] == Surroundings.Ground.WORK:
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(0, 0.62, 0))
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
		float(terrain == WorldMap.Terrain.ROCK), float(_sim.town.has_road(cell))))


static func create_noise() -> ImageTexture:
	var source := FastNoiseLite.new()
	source.seed = 7
	source.frequency = 0.03
	source.fractal_octaves = 4
	var image := source.get_seamless_image(256, 256)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
