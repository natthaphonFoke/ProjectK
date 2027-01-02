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
## ความกว้างที่กลางทางของแต่ละผิว ทางดินพอให้สองคนเดินสวนกัน และเลขผิวที่ shader ใช้แยก ทางไม้เป็นดินใต้กระดาน (Boardwalk)
const DIRT_WAY := Vector2(0.76, 0.0)
const BOARDS_WAY := Vector2(0.66, 0.0)
const STONE_WAY := Vector2(0.72, 1.0)
const WAYS: Dictionary[Streets.Way, Vector2] = {Streets.Way.PATH: DIRT_WAY, Streets.Way.GRAVEL: DIRT_WAY, Streets.Way.COBBLE: STONE_WAY, Streets.Way.LOGS: DIRT_WAY, Streets.Way.PLANKS: DIRT_WAY, Streets.Way.STEPS: DIRT_WAY, Streets.Way.BRICK: STONE_WAY, Streets.Way.BOARDS: BOARDS_WAY}
const PAVED_TYPES: Array[StringName] = [BuildingTypes.TOWN_HALL, BuildingTypes.STOREHOUSE]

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
var _street_paint: StreetPaint
## ทางเข้าของแต่ละแปลง
var _entrances: Entrances
## ทางที่ยังไม่ได้วาง ช่องและผิวทาง
var _plan: Dictionary[Vector2i, int] = {}
## ดินย่ำของแปลงที่เพิ่งรื้อ แต่ละช่องคือ [ส่วนที่เหลือ 1 ถึง 0, ดินเดิม]
var _old_yards: Dictionary[Vector2i, Vector2] = {}
## ของที่ตั้งบนพื้นนอกจากอาคาร แต่ละวิวคืนรอยฐานของตัวเอง
var things: Array[Callable] = []
var footings: Footings
## r ลานปูหินใต้ศาลากลาง คลัง และบ้านใหญ่ g ลานดินรอบกองไฟ
var _paved: Image
var _paved_texture: ImageTexture
## รอยล้อ กรวด ฝุ่นหิน และขี้เลื่อยบนดิน (ตัวอย่าง รอเจ้าของดูก่อน เปิดแล้วใช้ทั้งเกม)
static var is_detailed := false
var _yard_marks := YardMarks.new()
var _ground := ShaderMaterial.new()
var _water := ShaderMaterial.new()
var _chunks: Dictionary[Vector2i, MeshInstance3D] = {}
var _flat: PlaneMesh
## แบ่งงานหลังเมืองเปลี่ยนเป็นหลายเฟรม (settle, settle_roads, carry_on) เวลาปั้นพื้นต่อเฟรมเป็นไมโครวินาที
const SHAPE_TIME := 2500
var is_patient := false
var _settling: Array[Vector2i] = []
var _unshaped: Dictionary[Vector2i, bool] = {}
## โลกใบใหญ่มีผืนละเอียดเฉพาะรอบกล้อง (Nearby) และภาพทางเดินครอบเฉพาะกรอบนี้
var near: NearWindow
var _is_vast := false


var _relief: Relief
## พื้นไกลของโลกใบใหญ่
var far_land: FarLand


## งานคิดล้วนๆ ของทั้งแผนที่ ไม่แตะฉาก โลกใบใหญ่เรียกในเธรดก่อน setup() หน้าจอจึงไม่ค้าง
func think(sim: Simulation) -> void:
	soils = Soils.new(sim.town) if Look.painted else null
	shores = Shores.new(sim.town) if Look.painted else null
	_relief = Relief.new(sim.town, soils, shores) if soils or sim.world.is_hilly() else null
	if sim.world.is_vast():
		far_land = FarLand.new()
		far_land.think(sim.world, _relief)


func setup(sim: Simulation) -> void:
	_sim = sim
	_is_vast = sim.world.is_vast()
	if soils == null:
		think(sim)
	Grid3D.relief = _relief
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
	near = NearWindow.new(sim.world.size, PAD, sim.world.heart)
	_road_paint = RoadPaint.new(sim.world.size, PAD, near)
	_street_paint = StreetPaint.new(sim.world.size, PAD)
	_entrances = Entrances.new(sim.town)
	_paint_roads()
	_paved = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	_paint_yards()
	_paved_texture = ImageTexture.create_from_image(_paved)
	_ground.set_shader_parameter(&"paved", _paved_texture)
	_mark_yards()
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
		users.append(Look.turf())
		users.append(Look.fall())
		users.append(Look.brook())
		users.append(Look.mist())
		users.append(Look.wheat())
		for material: ShaderMaterial in [Look.grass(), Look.wheat()]:
			material.set_shader_parameter(&"paved", _paved_texture)
		for material: ShaderMaterial in [_ground, Look.grass()]:
			material.set_shader_parameter(&"feet", footings.texture)
		_water.set_shader_parameter(&"feet", footings.texture)
		Look.mist().set_shader_parameter(&"feet", footings.texture)
		users.append(Look.street_steps())
		for material: ShaderMaterial in [_ground, Look.grass(), Look.street_steps()]:
			material.set_shader_parameter(&"streets", _street_paint.texture)
			material.set_shader_parameter(&"walk_wide", StreetPaint.walk_wide)
		_ground.set_shader_parameter(&"has_streets", sim.town.is_simple)
		_tell_water()
		for material: ShaderMaterial in [_ground, _water, Look.grass(), Look.turf()]:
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
	near.tell(_near_users())
	_tell_heights()
	_flat = PlaneMesh.new()
	_flat.size = Vector2(CHUNK, CHUNK) * Grid3D.CELL
	_flat.subdivide_width = CHUNK * STEPS_PER_CELL - 1
	_flat.subdivide_depth = CHUNK * STEPS_PER_CELL - 1
	# แบ่งเป็นผืนย่อย เพราะหนึ่ง mesh รับแสงจากตะเกียงได้จำกัด
	if not _is_vast:
		for y in range(-CHUNK, sim.world.size.y + CHUNK, CHUNK):
			for x in range(-CHUNK, sim.world.size.x + CHUNK, CHUNK):
				_add_chunk(Vector2i(x, y))
				_shape_chunk(Vector2i(x, y))
	else:
		add_child(far_land)
		far_land.setup(_ground)
	var sea := MeshInstance3D.new()
	var sea_mesh := PlaneMesh.new()
	sea_mesh.size = Vector2(WATER_SIZE, WATER_SIZE) + (Vector2(sim.world.size) * Grid3D.CELL if _is_vast else Vector2.ZERO)
	sea_mesh.material = _water
	sea.mesh = sea_mesh
	sea.position = Vector3(sim.world.size.x, 0.0, sim.world.size.y) * Grid3D.CELL / 2.0 + Vector3(0, WATER_HEIGHT, 0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WaterMirror.hide_from(sea)
	add_child(sea)
	sim.world.terrain_changed.connect(func(cell: Vector2i) -> void:
		_paint(cell)
		_texture.update(_cells))


func _add_chunk(corner: Vector2i) -> void:
	var chunk := MeshInstance3D.new()
	var middle := Grid3D.rect_center(Rect2i(corner, Vector2i.ONE * CHUNK))
	chunk.position = Vector3(middle.x, 0.0, middle.z)
	chunk.material_override = _ground
	chunk.extra_cull_margin = 2.0
	add_child(chunk)
	_chunks[corner] = chunk


func _near_users() -> Array[ShaderMaterial]:
	var users: Array[ShaderMaterial] = []
	if Look.painted:
		users.assign([_ground, Look.grass()])
	return users


## โลกใบใหญ่: กล้องมองช่องนี้ ภาพทางเดินเลื่อนตาม คืนจริงเมื่อเลื่อน
func follow(cell: Vector2i) -> bool:
	var before := near.from
	if not near.follow(cell):
		return false
	_road_paint.moved(before)
	near.tell(_near_users())
	return true


static func chunks_in(area: Rect2i) -> Array[Vector2i]:
	var corners: Array[Vector2i] = []
	for y in range(area.position.y, area.end.y, CHUNK):
		for x in range(area.position.x, area.end.x, CHUNK):
			corners.append(Vector2i(x, y))
	return corners


## รูปของผืนพื้นในกรอบนี้ เรียกในเธรดได้
func shape_of(area: Rect2i) -> Array[Array]:
	var shapes: Array[Array] = []
	for corner in chunks_in(area):
		shapes.append(_arrays_of(corner))
	return shapes


func show_area(area: Rect2i, shapes: Array) -> void:
	var corners := chunks_in(area)
	for i in corners.size():
		_add_chunk(corners[i])
		_show_shape(corners[i], shapes[i])


func has_area(area: Rect2i) -> bool:
	return _chunks.has(area.position)


func drop_area(area: Rect2i) -> void:
	for corner in chunks_in(area):
		_chunks[corner].queue_free()
		_chunks.erase(corner)
		_unshaped.erase(corner)


func _tell_water() -> void:
	for material: ShaderMaterial in [_water, Look.mist()]:
		material.set_shader_parameter(&"shores", shores.far_texture)
	_water.set_shader_parameter(&"currents", shores.currents.texture)


func _tell_soils() -> void:
	for material: ShaderMaterial in [_ground, Look.grass(), Look.turf()]:
		material.set_shader_parameter(&"soils", soils.texture)
		material.set_shader_parameter(&"brooks", soils.brook_texture)


func _tell_heights() -> void:
	var users: Array[ShaderMaterial] = [_ground, _water]
	if Look.painted:
		users.append(Look.grass())
		users.append(Look.turf())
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
		if is_patient:
			_unshaped[corner] = true
		else:
			_shape_chunk(corner)


## เรียกทันทีที่เมืองเปลี่ยน ก่อนวาดของชิ้นใหม่: เนินเตี้ยตรงนั้นราบลง ลำธารหลบ
func settle() -> void:
	if soils == null:
		return
	Grid3D.relief.hold_back()
	var cells := soils.settle()
	var has_new_walls := shores.refresh()
	if has_new_walls:
		cells.append_array(Grid3D.relief.meet_shores())
	cells.append_array(Grid3D.relief.level_lots())
	if not cells.is_empty():
		_tell_soils()
		Grid3D.relief.settle(cells)
	_has_new_walls = _has_new_walls or has_new_walls
	if is_patient:
		_settling.append_array(cells)
		return
	_finish_settling(cells)


## ครึ่งหลังของ settle() เมื่อ is_patient เรียกในเฟรมถัดไป
func settle_roads() -> void:
	if soils:
		_settling.append_array(Grid3D.relief.level_roads())


## ขั้นสุดท้าย คืนจริงเมื่อยังปรับพื้นใต้ทางไม่ครบ ต้องเรียกอีกในเฟรมหน้า
func lay_roads() -> bool:
	if soils == null:
		return false
	if Grid3D.relief.lay_roads(SHAPE_TIME):
		return true
	var cells := _settling
	_settling = []
	_show_settled(cells)
	return false


func _finish_settling(cells: Array[Vector2i]) -> void:
	cells.append_array(Grid3D.relief.level_roads())
	Grid3D.relief.lay_roads()
	_show_settled(cells)


func _show_settled(cells: Array[Vector2i]) -> void:
	Grid3D.relief.show_changes()
	_shape_around(cells)
	if not cells.is_empty():
		settled.emit(cells)


## ปั้นผืนพื้นที่รออยู่จนหมดเวลาของเฟรมนี้ คืนจริงถ้าได้ปั้น
func carry_on() -> bool:
	if _unshaped.is_empty():
		return false
	var from := Time.get_ticks_usec()
	for corner: Vector2i in _unshaped.keys():
		_unshaped.erase(corner)
		_shape_chunk(corner)
		if Time.get_ticks_usec() - from > SHAPE_TIME:
			break
	return true


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	if _has_new_walls:
		_has_new_walls = false
		_palisade.rebuild()
	if Grid3D.relief:
		_shape_around(Grid3D.relief.refresh())
	_refresh_roads()
	_paint_yards()
	_paved_texture.update(_worn())
	_mark_yards()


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
	if _chunks.has(corner):
		_show_shape(corner, _arrays_of(corner))


## arrays ว่างคือผืนราบ
func _show_shape(corner: Vector2i, arrays: Array) -> void:
	var chunk := _chunks[corner]
	if arrays.is_empty():
		chunk.mesh = _flat
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	chunk.mesh = mesh
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func _arrays_of(corner: Vector2i) -> Array:
	var relief := Grid3D.relief
	if relief == null or relief.is_flat(Rect2i(corner, Vector2i(CHUNK, CHUNK))):
		return []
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
	return arrays


## พื้นดินที่ยื่นออกนอกแผนที่ไม่เท่ากัน ให้เกาะมีชายฝั่งเว้าแหว่ง มีไว้ดูอย่างเดียว
static func is_beach(cell: Vector2i, size: Vector2i) -> bool:
	var out := Vector2(maxi(-cell.x, cell.x - size.x + 1), maxi(-cell.y, cell.y - size.y + 1)).max(Vector2.ZERO).length()
	if out <= 0.0:
		return false
	var at := Vector2(cell)
	return out < 2.3 + 1.5 * sin(at.x * 0.31 + at.y * 0.23) + 1.2 * sin(at.x * 0.17 - at.y * 0.39 + 2.0)


func show_grid(on: bool) -> void:
	_ground.set_shader_parameter(&"grid", GRID_STRENGTH if on else 0.0)


## ทางเดินมีเฉพาะที่วาดไว้ ซอยในย่าน ลาน และรอบอาคารเป็นหญ้าเหมือนที่อื่น
func _find_walks() -> Dictionary[Vector2i, Vector2]:
	var walks: Dictionary[Vector2i, Vector2] = {}
	var town := _sim.town
	for cell in town.road_cells():
		if not town.is_water(cell) and (town.has_ramps or not town.is_stairs(cell)):
			walks[cell] = WAYS[town.way_of(cell)]
	return walks


## ทางที่ลากเองวาดตามเส้น ช่องของมันจึงไม่วาดเป็นช่องอีก
func _paint_roads() -> void:
	var town := _sim.town
	var by_cell := _find_walks()
	for line in town.lines:
		for cell in line.cells():
			by_cell.erase(cell)
	var faint: Dictionary[Vector2i, bool] = {}
	for cell in _plan:
		if not town.is_water(cell):
			by_cell[cell] = WAYS[_plan[cell] as Streets.Way]
			faint[cell] = true
	var shape := planned_shape(town, _plan)
	_road_paint.refresh(by_cell, shape, town.lines + _entrances.lines(), town.is_water, faint)
	if town.is_simple:
		var streets: Dictionary[Vector2i, bool] = {}
		for cell in by_cell:
			if StreetPaint.is_street(_plan.get(cell, town.way_of(cell))):
				streets[cell] = true
		_street_paint.refresh(streets, shape, faint)


## แนวทางของเมืองเมื่อรวมทางที่ยังไม่ได้วาง
static func planned_shape(town: Town, plan: Dictionary[Vector2i, int]) -> RoadShape:
	var added := plan.keys().filter(func(cell: Vector2i) -> bool: return not town.has_road(cell))
	if added.is_empty():
		return town.road_shape()
	var all := town.road_cells()
	all.append_array(added)
	return town.bend_roads(all)


## ทางที่กำลังลากอยู่ วาดเป็นทางจริงแบบจาง
func show_plan(plan: Dictionary[Vector2i, int]) -> void:
	_plan = plan
	if Look.painted:
		_paint_roads()


## ทางและแปลงเหล่านี้เพิ่งรื้อ วาดครั้งหน้าแล้วค่อยๆ หาย เรียกก่อนวาดใหม่
func let_go(roads: Dictionary[Vector2i, int], plots: Array[Building]) -> void:
	if not Look.painted:
		return
	if not roads.is_empty():
		_road_paint.lets_go = true
		_street_paint.let_go(roads.keys())
	for plot in plots:
		if _entrances.has(plot):
			_road_paint.lets_go = true
		for cell in plot.cells():
			_old_yards[cell] = Vector2(1.0, HomesteadModel.dirt_of(plot))


## part คือส่วนที่หายไปเพิ่มในก้าวนี้ 1 คือหายหมด คืน false ถ้าไม่เหลืออะไรให้หายแล้ว
func step_out(part: float) -> bool:
	var goes_on := _road_paint.step(part)
	goes_on = _street_paint.step(part) or goes_on
	if not _old_yards.is_empty():
		for cell: Vector2i in _old_yards.keys():
			_old_yards[cell].x -= part
		_paved_texture.update(_worn())
		for cell: Vector2i in _old_yards.keys():
			if _old_yards[cell].x <= 0.0:
				_old_yards.erase(cell)
		goes_on = true
	return goes_on


## พื้นลานรวมดินของแปลงที่กำลังหายไป
func _worn() -> Image:
	if _old_yards.is_empty():
		return _paved
	var shown: Image = _paved.duplicate()
	for cell in _old_yards:
		var at := cell + Vector2i(PAD, PAD)
		var here := _paved.get_pixelv(at)
		shown.set_pixelv(at, Color(here.r, maxf(here.g, _old_yards[cell].y * maxf(_old_yards[cell].x, 0.0)), here.b))
	return shown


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


## รอยบนลานของแปลง วาดใหม่เมื่อแปลงเปลี่ยน
func _mark_yards() -> void:
	if not Look.painted:
		return
	_ground.set_shader_parameter(&"is_detailed", is_detailed)
	if is_detailed and _yard_marks.refresh(_sim.town):
		_ground.set_shader_parameter(&"yard_marks", _yard_marks.texture)
		_ground.set_shader_parameter(&"marks_from", Vector2(_yard_marks.area.position))
		_ground.set_shader_parameter(&"marks_size", Vector2(_yard_marks.area.size))


func _paint_yards() -> void:
	_paved.fill(Color.BLACK)
	for building: Building in _sim.town.buildings.values():
		# ค่ายกับหมู่บ้านเป็นพื้นดิน ลานหินรอบอาคารมาพร้อมอาคารหิน
		if building.type in PAVED_TYPES and building.level == BuildingLevels.LAST or building.is_merged():
			for cell in building.cells():
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(1, 0, 0))
	for building: Building in _sim.town.buildings.values():
		for cell in building.cells():
			# ในรั้วเวทีเป็นทราย ไม่มีหญ้าโผล่
			if _sim.town.is_arena_floor(cell):
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(_paved.get_pixelv(cell + Vector2i(PAD, PAD)).r, 1.0, 0))
	if Look.painted and _has_pavers():
		_soften_paving()
	for yard in _sim.town.yards:
		var spot := yard.cell + Vector2i(PAD, PAD)
		for around in Neighborhoods.around(spot):
			_paved.set_pixelv(around, Color(_paved.get_pixelv(around).r, 0.16, 0))
		# รอบกองไฟเป็นวงดินเล็กๆ นอกนั้นเป็นหญ้า
		_paved.set_pixelv(spot, Color(0, 0.30, 0))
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
	for building: Building in _sim.town.buildings.values():
		if building.type in BuildingTypes.PLOTS:
			for cell in building.cells():
				_paved.set_pixelv(cell + Vector2i(PAD, PAD), Color(0, HomesteadModel.dirt_of(building), 0))


func _has_pavers() -> bool:
	return _sim.town.buildings.values().any(func(building: Building) -> bool: return building.type not in BuildingTypes.PLOTS)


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
	if _is_vast:
		_paint_wide()
		return
	_paint_outside()
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _sim.world.size)):
		_paint(cell)


## โลกใบใหญ่มีทะเลล้อม นอกแผนที่จึงเป็นน้ำทั้งหมด
func _paint_wide() -> void:
	var size := _cells.get_size()
	var codes := _sim.world.codes()
	var bytes := PackedByteArray()
	bytes.resize(size.x * size.y * 4)
	WideFields.rows(size.y, func(from: int, to: int) -> void:
		for y in range(from, to):
			for x in size.x:
				var at := (y * size.x + x) * 4
				var cell := Vector2i(x - PAD, y - PAD)
				var terrain := codes[cell.y * _sim.world.size.x + cell.x] & 7 if _sim.world.in_bounds(cell) else WorldMap.Terrain.WATER
				if terrain == WorldMap.Terrain.WATER:
					bytes[at] = 255
				elif terrain == WorldMap.Terrain.FOREST:
					bytes[at + 1] = 255
				elif terrain == WorldMap.Terrain.ROCK:
					bytes[at + 2] = 255)
	_cells = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBA8, bytes)
	for cell in _walks:
		_paint(cell)


## ทะเลกับหาดนอกแผนที่ หาดเปิดให้แม่น้ำไหลออกทะเล
func _paint_outside() -> void:
	if _is_vast:
		return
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
