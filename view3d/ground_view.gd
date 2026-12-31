class_name GroundView
extends Node3D
## พื้นดิน น้ำ และถนน วาดด้วย shader จากภาพเล็กที่หนึ่งพิกเซลคือหนึ่งช่อง
## นอกแผนที่เป็นทะเล แผนที่จึงเป็นเกาะ

const PAD := 6
const CHUNK := 8
const STEPS_PER_CELL := Relief.STEPS
const WATER_HEIGHT := -0.5
const WATER_SIZE := 1200.0
const GRID_STRENGTH := 0.10
## ความกว้างที่กลางทางของแต่ละผิว ถนนหินเต็มช่องเป็น 1 ทางดินแคบพอดีตัวคน และเลขผิวที่ shader ใช้แยก
## พื้นลานตามจุดเด่น สวนกับใต้ต้นไม้เป็นหญ้า
const COURT_WAYS: Dictionary[Courts.Feature, Streets.Way] = {
	Courts.Feature.WELL: Streets.Way.PATH, Courts.Feature.TABLE: Streets.Way.PATH, Courts.Feature.BOARD: Streets.Way.PATH, Courts.Feature.FOUNTAIN: Streets.Way.COBBLE}
const WAYS: Dictionary[Streets.Way, Vector2] = {Streets.Way.PATH: Vector2(0.66, 0.0), Streets.Way.GRAVEL: Vector2(0.76, 2.0), Streets.Way.COBBLE: Vector2(1.0, 1.0), Streets.Way.LOGS: Vector2(0.86, 0.0), Streets.Way.PLANKS: Vector2(0.74, 0.0), Streets.Way.STEPS: Vector2(0.76, 2.0), Streets.Way.BRICK: Vector2(1.0, 1.0)}
## ซอยในย่าน และพื้นที่คนย่ำรอบเรือนแถว
const TOWN_LANE := Vector2(0.82, 1.0)
const LANE := Vector2(0.72, 0.0)
## หมู่บ้านเริ่มต้นมีแค่รอยเท้าแคบๆ ระหว่างบ้าน ที่ว่างเป็นหญ้า
const VILLAGE_LANE := Vector2(0.46, 0.0)
const UNDER_ROW := Vector2(0.56, 0.0)
const PAVED_LOOKS: Array[StringName] = [HomeRules.TOWN, HomeRules.BELFRY]
## ขอบลานเข้ามาจากขอบช่องเล็กน้อย เห็นถนนหินล้อมลาน
const PLAZA_PAVING := 0.86
const PAVED_TYPES: Array[StringName] = [BuildingTypes.TOWN_HALL, BuildingTypes.STOREHOUSE]
## หญ้าบางแค่ไหนรอบโรงงาน และในรั้วของอาคารที่มีลาน
const WORK_WEAR := 0.66
const WEARS: Dictionary[StringName, float] = {
	BuildingTypes.STOREHOUSE: WORK_WEAR, BuildingTypes.WOODCUTTER: WORK_WEAR, BuildingTypes.QUARRY: WORK_WEAR, BuildingTypes.HUNTER: WORK_WEAR, BuildingTypes.FISHERY: WORK_WEAR,
	BuildingTypes.WEAVER: WORK_WEAR, BuildingTypes.MINE: WORK_WEAR, BuildingTypes.SMITHY: WORK_WEAR, BuildingTypes.WATCHTOWER: WORK_WEAR,
	BuildingTypes.PASTURE: 0.40, BuildingTypes.ORCHARD: 0.35, BuildingTypes.SCHOOL: 0.40, BuildingTypes.TRAINING_YARD: 0.62, BuildingTypes.ARENA: 0.62, BuildingTypes.CASTLE: 0.5}

## ผืนดินหลายแบบ มีในแนวภาพวาดเท่านั้น
var soils: Soils
## แนวไม้กั้นน้ำและระยะถึงฝั่ง
var shores: Shores
var _palisade := PalisadeView.new()
## แนวไม้กั้นน้ำเปลี่ยนแล้ว สร้างใหม่ใน refresh() เฟรมหลัง จะได้ไม่กองรวมกับงานพื้น
var _has_new_walls := false
## เนินเตี้ยถูกปรับให้ราบหรือกลับมาตรงช่องเหล่านี้ ของที่ตั้งอยู่แถวนั้นต้องวางใหม่
signal settled(cells: Array[Vector2i])

var _sim: Simulation
var _cells: Image
## ทางเดินที่วาดไว้แล้ว: ถนน ซอย ลาน และพื้นใต้เรือนแถว ใช้หาช่องที่เปลี่ยน
var _walks: Dictionary[Vector2i, Vector2] = {}
var _texture: ImageTexture
var _road_paint: RoadPaint
var _trails: TrailsPaint
## ของที่ตั้งบนพื้นนอกจากอาคาร แต่ละวิวคืนรอยฐานของตัวเอง
var things: Array[Callable] = []
var footings: Footings
## r ลานปูหินใต้ศาลากลาง คลัง และบ้านใหญ่ g ลานดินรอบกองไฟ
var _paved: Image
var _paved_texture: ImageTexture
var _ground := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _chunks: Dictionary[Vector2i, MeshInstance3D] = {}
var _flat: PlaneMesh


func setup(sim: Simulation) -> void:
	_sim = sim
	soils = Soils.new(sim.town) if Look.painted else null
	shores = Shores.new(sim.town) if Look.painted else null
	Grid3D.relief = Relief.new(sim.town, soils, shores) if soils or sim.world.is_hilly() else null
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
	_paint_roads()
	_paved = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	_paint_yards()
	_paved_texture = ImageTexture.create_from_image(_paved)
	_ground.set_shader_parameter(&"paved", _paved_texture)
	footings = Footings.new(sim.world.size, PAD)
	if Look.painted:
		_ground.set_shader_parameter(&"soil_paint", preload("res://assets/ground/soil_paint.png"))
	_ground.set_shader_parameter(&"grass_paint", preload("res://assets/ground/grass.jpg"))
	_ground.set_shader_parameter(&"road_paint", preload("res://assets/ground/road.jpg"))
	_ground.set_shader_parameter(&"paving_paint", preload("res://assets/ground/paving.jpg"))
	var noise := create_noise()
	var users: Array[ShaderMaterial] = [_ground, _water]
	if Look.painted:
		users.append(Look.grass())
		users.append(Look.fall())
		users.append(Look.brook())
		users.append(Look.mist())
		users.append(Look.wheat())
		for material: ShaderMaterial in [Look.grass(), Look.wheat()]:
			material.set_shader_parameter(&"paved", _paved_texture)
		_trails = TrailsPaint.new(sim.town.trails, sim.world.size)
		for material: ShaderMaterial in [_ground, Look.grass()]:
			material.set_shader_parameter(&"trails", _trails.texture)
		for material: ShaderMaterial in [_ground, Look.grass()]:
			material.set_shader_parameter(&"feet", footings.texture)
		_water.set_shader_parameter(&"feet", footings.texture)
		Look.mist().set_shader_parameter(&"feet", footings.texture)
		_tell_water()
		for material: ShaderMaterial in [_ground, _water, Look.grass()]:
			material.set_shader_parameter(&"walls", shores.texture)
		add_child(_palisade)
		_palisade.setup(shores)
		_ground.set_shader_parameter(&"slabs", preload("res://assets/ground/paving_slabs.png"))
		_tell_soils()
	for material in users:
		material.set_shader_parameter(&"cells", _texture)
		material.set_shader_parameter(&"roads", _road_paint.texture)
		material.set_shader_parameter(&"noise", noise)
		material.set_shader_parameter(&"map_size", Vector2(sim.world.size))
		material.set_shader_parameter(&"cell_size", Grid3D.CELL)
		material.set_shader_parameter(&"pad", float(PAD))
	_tell_heights()
	_flat = PlaneMesh.new()
	_flat.size = Vector2(CHUNK, CHUNK) * Grid3D.CELL
	_flat.subdivide_width = CHUNK * STEPS_PER_CELL - 1
	_flat.subdivide_depth = CHUNK * STEPS_PER_CELL - 1
	# แบ่งเป็นผืนย่อย เพราะหนึ่ง mesh รับแสงจากตะเกียงได้จำกัด
	for y in range(-CHUNK, sim.world.size.y + CHUNK, CHUNK):
		for x in range(-CHUNK, sim.world.size.x + CHUNK, CHUNK):
			var chunk := MeshInstance3D.new()
			var middle := Grid3D.rect_center(Rect2i(x, y, CHUNK, CHUNK))
			chunk.position = Vector3(middle.x, 0.0, middle.z)
			chunk.material_override = _ground
			chunk.extra_cull_margin = 2.0
			add_child(chunk)
			_chunks[Vector2i(x, y)] = chunk
			_shape_chunk(Vector2i(x, y))
	var sea := MeshInstance3D.new()
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(WATER_SIZE, WATER_SIZE)
	sea_mesh.material = _water
	sea.mesh = sea_mesh
	sea.position = Vector3(sim.world.size.x, 0.0, sim.world.size.y) * Grid3D.CELL / 2.0 + Vector3(0, WATER_HEIGHT, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WaterMirror.hide_from(sea)
	add_child(sea)
	sim.world.terrain_changed.connect(func(cell: Vector2i) -> void:
		_paint(cell)
		_texture.update(_cells))


func _tell_water() -> void:
	for material: ShaderMaterial in [_water, Look.mist()]:
		material.set_shader_parameter(&"shores", shores.far_texture)
	_water.set_shader_parameter(&"currents", shores.currents.texture)


func _tell_soils() -> void:
	for material: ShaderMaterial in [_ground, Look.grass()]:
		material.set_shader_parameter(&"soils", soils.texture)
		material.set_shader_parameter(&"brooks", soils.brook_texture)


func _tell_heights() -> void:
	var users: Array[ShaderMaterial] = [_ground, _water]
	if Look.painted:
		users.append(Look.grass())
	for material in users:
		material.set_shader_parameter(&"heights", Grid3D.relief.texture if Grid3D.relief else null)
		material.set_shader_parameter(&"is_hilly", Grid3D.relief != null)
	# ของในสวนของบ้านเอียงตามพื้นใน house.gdshader ซึ่งมีวัสดุหลายชุด จึงบอกผ่านค่ากลาง
	if Look.painted and Grid3D.relief:
		RenderingServer.global_shader_parameter_set(&"land_heights", Grid3D.relief.texture)
		for material: ShaderMaterial in [_ground, Look.grass()]:
			material.set_shader_parameter(&"crags", Grid3D.relief.crags)


## ผู้เล่นปรับที่ดิน เปลี่ยนรูปพื้นทันที ของอื่นในฉากอ่านความสูงจากที่นี่
## คืนช่องที่ของบนพื้นต้องวาดใหม่ กว้างกว่า cells เมื่อเนินเตี้ยหรือลำธารหายไปด้วย
func reshape(cells: Array[Vector2i], is_wet := true) -> Array[Vector2i]:
	if soils:
		var around := soils.reshape(cells, is_wet)
		_tell_soils()
		if shores and is_wet:
			shores.measure()
			_tell_water()
			shores.refresh()
		cells = Grid3D.relief.reshape(cells, around, is_wet)
	elif Grid3D.relief:
		Grid3D.relief.reshape(cells, cells)
	elif _sim.world.is_hilly():
		Grid3D.relief = Relief.new(_sim.town)
		_tell_heights()
	_shape_around(cells)
	for cell in cells:
		_paint(cell)
	if shores and is_wet:
		_paint_outside()
	_texture.update(_cells)
	if shores and is_wet:
		_palisade.rebuild()
	return cells


func _shape_around(cells: Array[Vector2i]) -> void:
	var dirty: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		for near in Neighborhoods.around(cell):
			dirty[Vector2i((Vector2(near) / CHUNK).floor()) * CHUNK] = true
	for corner in dirty:
		_shape_chunk(corner)


## เรียกทันทีที่เมืองเปลี่ยน ก่อนวาดของชิ้นใหม่: เนินเตี้ยตรงนั้นราบลง ลำธารหลบ
func settle() -> void:
	if soils == null:
		return
	var cells := soils.settle()
	var has_new_walls := shores.refresh()
	if has_new_walls:
		cells.append_array(Grid3D.relief.meet_shores())
	cells.append_array(Grid3D.relief.level_lots())
	if not cells.is_empty():
		_tell_soils()
		Grid3D.relief.settle(cells)
		_shape_around(cells)
	_has_new_walls = _has_new_walls or has_new_walls
	if cells.is_empty():
		return
	settled.emit(cells)


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	if _has_new_walls:
		_has_new_walls = false
		_palisade.rebuild()
	if Grid3D.relief:
		_shape_around(Grid3D.relief.refresh())
	_refresh_roads()
	_paint_yards()
	_paved_texture.update(_paved)


## เรียกหลังจากของทุกชิ้นตั้งเสร็จ
func show_feet() -> void:
	if not Look.painted:
		return
	var feet: Array[Transform2D] = []
	for building: Building in _sim.town.buildings.values():
		feet.append_array(BuildingModels.feet(building, _sim.town.tier_of(building), _sim.town.site_of(building)))
	for thing in things:
		feet.append_array(thing.call())
	footings.refresh(feet)


## ผืนที่มีเนินเป็น mesh ของตัวเอง ผืนราบใช้แผ่นเดียวกันทั้งหมด
func _shape_chunk(corner: Vector2i) -> void:
	var chunk := _chunks[corner]
	var relief := Grid3D.relief
	if relief == null or relief.is_flat(Rect2i(corner, Vector2i(CHUNK, CHUNK))):
		chunk.mesh = _flat
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var count := CHUNK * Relief.STEPS + 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	var gap := Grid3D.CELL / Relief.STEPS
	var half := CHUNK * Grid3D.CELL / 2.0
	var from := corner * Relief.STEPS
	# ความสูงของผืนนี้กับขอบรอบนอกหนึ่งจุด
	var row := count + 2
	var tall := PackedFloat32Array()
	tall.resize(row * row)
	for y in row:
		for x in row:
			tall[y * row + x] = relief.vertex(from.x + x - 1, from.y + y - 1)
	points.resize(count * count)
	normals.resize(count * count)
	for y in count:
		for x in count:
			var here := (y + 1) * row + x + 1
			points[y * count + x] = Vector3(x * gap - half, tall[here], y * gap - half)
			normals[y * count + x] = Vector3(tall[here - 1] - tall[here + 1], gap * 2.0, tall[here - row] - tall[here + row]).normalized()
	for y in count - 1:
		for x in count - 1:
			var a := y * count + x
			# เส้นทแยงตามแนวที่ต่างกันน้อยกว่า สันเขาจึงไม่เป็นฟันเลื่อย
			if absf(points[a].y - points[a + count + 1].y) < absf(points[a + 1].y - points[a + count].y):
				order.append_array([a, a + 1, a + count + 1, a, a + count + 1, a + count])
			else:
				order.append_array([a, a + 1, a + count, a + 1, a + count + 1, a + count])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	chunk.mesh = mesh
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## พื้นดินที่ยื่นออกนอกแผนที่ไม่เท่ากัน ให้เกาะมีชายฝั่งเว้าแหว่ง มีไว้ดูอย่างเดียว
static func is_beach(cell: Vector2i, size: Vector2i) -> bool:
	var out := Vector2(maxi(-cell.x, cell.x - size.x + 1), maxi(-cell.y, cell.y - size.y + 1)).max(Vector2.ZERO).length()
	if out <= 0.0:
		return false
	var at := Vector2(cell)
	return out < 2.3 + 1.5 * sin(at.x * 0.31 + at.y * 0.23) + 1.2 * sin(at.x * 0.17 - at.y * 0.39 + 2.0)


func _process(delta: float) -> void:
	if _trails:
		_trails.update(delta)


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
			walks[cell] = TOWN_LANE if paved.has(cell) and town.era > 0 else (LANE if town.era > 0 else VILLAGE_LANE)
		for cell in town.quarter.plan.greens:
			if town.is_water(cell) or town.era == 0:
				continue
			walks[cell] = WAYS[Streets.Way.COBBLE]
	for court in town.courts().courts:
		for cell in court.cells:
			if COURT_WAYS.has(court.feature) and not town.is_water(cell):
				# ลานของหมู่บ้านเริ่มต้นเป็นหญ้า
				if town.era > 0:
					walks[cell] = WAYS[Streets.Way.COBBLE if court.cells.size() >= Courts.WIDE else COURT_WAYS[court.feature]]
	for cell in town.road_cells():
		if not town.is_water(cell) and not town.is_stairs(cell):
			walks[cell] = WAYS[town.way_of(cell)]
	return walks


## ทางที่ลากเองวาดตามเส้น ช่องของมันจึงไม่วาดเป็นช่องอีก
func _paint_roads() -> void:
	var town := _sim.town
	var by_cell := _walks.duplicate()
	for line in town.lines:
		for cell in line.cells():
			by_cell.erase(cell)
	_road_paint.refresh(by_cell, town.road_shape(), town.lines, town.is_water)


func _refresh_roads() -> void:
	var walks := _find_walks()
	var changed := walks.keys().filter(func(cell: Vector2i) -> bool: return _walks.get(cell, Vector2.ZERO) != walks[cell])
	changed.append_array(_walks.keys().filter(func(cell: Vector2i) -> bool: return not walks.has(cell)))
	_walks = walks
	if Look.painted:
		_paint_roads()
	if changed.is_empty():
		return
	for cell: Vector2i in changed:
		_paint(cell)
	_texture.update(_cells)


func _paint_yards() -> void:
	_paved.fill(Color.BLACK)
	for building: Building in _sim.town.buildings.values():
		# ค่ายกับหมู่บ้านเป็นพื้นดิน ลานหินรอบอาคารมาพร้อมอาคารหิน
		if building.type in PAVED_TYPES and building.level == BuildingLevels.LAST or building.is_merged():
			for cell in building.cells():
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(1, 0, 0))
	if Look.painted:
		var sides := Surroundings.sides(_sim.town)
		for cell in sides:
			if sides[cell] == Surroundings.Ground.WORK:
				_wear(cell, WORK_WEAR)
		for building: Building in _sim.town.buildings.values():
			if WEARS.has(building.type) or building.level < BuildingLevels.LAST:
				for cell in building.cells():
					# ในรั้วเวทีเป็นทราย ไม่มีหญ้าโผล่
					_wear(cell, 1.0 if _sim.town.is_arena_floor(cell) else WEARS.get(building.type, WORK_WEAR))
	if _sim.town.era > 0:
		# ลานของเมืองปูแผ่นหินใหญ่ ต่างจากถนนที่ปูหินก้อน
		var kinds := _sim.town.street_kinds()
		for cell in kinds:
			if kinds[cell] == Streets.Kind.PLAZA:
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(PLAZA_PAVING, 0, 0))
	if Look.painted:
		_soften_paving()
	for yard in _sim.town.yards:
		var spot := yard.cell + Vector2i(PAD, PAD)
		for around in Neighborhoods.around(spot):
			_paved.set_pixelv(around, Color(_paved.get_pixelv(around).r, 0.5 if _sim.town.era > 0 else 0.16, 0))
		# รอบกองไฟของหมู่บ้านเป็นวงดินเล็กๆ นอกนั้นเป็นหญ้า
		_paved.set_pixelv(spot, Color(0, 1.0 if _sim.town.era > 0 else 0.30, 0))
	if Look.painted:
		# แปลงผักเป็นดินขุด ไม่ใช่ฟาง
		for cell in WheatLand.greens(_sim.town, WheatLand.cells(_sim.town)):
			var bed := cell + Vector2i(PAD, PAD)
			var before := _paved.get_pixelv(bed)
			_paved.set_pixelv(bed, Color(before.r, maxf(before.g, 0.55), before.b))
		for cell in WheatLand.straw(_sim.town):
			var dot := cell + Vector2i(PAD, PAD)
			var was := _paved.get_pixelv(dot)
			_paved.set_pixelv(dot, Color(was.r, was.g, 1.0))


## คนย่ำจนหญ้าบาง ไม่ทับลานหินที่วาดไว้
func _wear(cell: Vector2i, much: float) -> void:
	var dot := cell + Vector2i(PAD, PAD)
	_paved.set_pixelv(dot, Color(_paved.get_pixelv(dot).r, much, 0))


## มุมลานมน ริมลานค่อยๆ จาง shader ใช้ค่านี้เลือกว่าหินแผ่นไหนยังอยู่
## ด้านที่ชนอาคารหรือน้ำไม่จาง ลานจึงไปถึงหน้าบ้านและท่าน้ำ
func _soften_paving() -> void:
	# ค่าในหนึ่งช่องคือ (ลานหิน ดินย่ำ)
	var laid: Dictionary[Vector2i, Vector2] = {}
	var near: Dictionary[Vector2i, bool] = {}
	for y in range(1, _paved.get_height() - 1):
		for x in range(1, _paved.get_width() - 1):
			var value := _paved.get_pixel(x, y)
			if value.r > 0.0 or value.g > 0.0:
				laid[Vector2i(x, y)] = Vector2(value.r, value.g)
				near[Vector2i(x, y)] = true
				for around in Neighborhoods.around(Vector2i(x, y)):
					near[around] = true
	for dot in near:
		var sum := Vector2.ZERO
		var share := 0.0
		for around in Town.cells_in(Rect2i(dot - Vector2i.ONE, Vector2i(3, 3))):
			var cell := around - Vector2i(PAD, PAD)
			if not laid.has(around) and (_sim.town.building_at(cell) or _sim.town.is_water(cell)):
				continue
			var off := (around - dot).abs()
			var weight := 1.0 / (1 << (off.x + off.y))
			sum += weight * laid.get(around, Vector2.ZERO)
			share += weight
		sum /= maxf(share, 0.01)
		_paved.set_pixelv(dot, Color(sum.x, sum.y, 0))


func _paint_all() -> void:
	_paint_outside()
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _sim.world.size)):
		_paint(cell)


## ทะเลกับหาดนอกแผนที่ หาดเปิดให้แม่น้ำไหลออกทะเล
func _paint_outside() -> void:
	var mouths := shores.currents.mouths() if shores else {} as Dictionary[Vector2i, bool]
	for y in range(-PAD, _sim.world.size.y + PAD):
		for x in range(-PAD, _sim.world.size.x + PAD):
			var cell := Vector2i(x, y)
			if not _sim.world.in_bounds(cell):
				_cells.set_pixelv(cell + Vector2i(PAD, PAD), Color.BLACK if is_beach(cell, _sim.world.size) and not mouths.has(cell) else Color(1, 0, 0, 0))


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
