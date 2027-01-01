class_name FarLand
extends Node3D
## พื้นไกลของโลกใบใหญ่ หยาบช่องละหนึ่งจุด เห็นเฉพาะผืนที่ยังไม่มีของละเอียด (Nearby) ขอบฟ้าจึงไม่ว่าง
## ป่าไกลเป็นพุ่มหยาบช่องละหนึ่งพุ่ม

const REGION := Nearby.REGION
## ขอบผืนพับลงเท่านี้ บังรอยต่อกับผืนละเอียด
const SKIRT := 2.4
## เห็นไกลสุด (หน่วยของฉาก)
const SEEN := 560.0
const TREES_SEEN := 420.0

var _world: WorldMap
var _across: int
## ต่อผืน: arrays ของพื้น และที่ตั้งของพุ่มไม้ ว่างคือทะเลล้วน
var _shapes: Array[Array] = []
var _woods: Array[PackedFloat32Array] = []
var _parts: Dictionary[Vector2i, Array] = {}


## ผืนนี้และรอบๆ เป็นทะเลทั้งหมด ไม่ต้องมีพื้น
static func is_sea(world: WorldMap, region: Vector2i) -> bool:
	var area := Nearby.area_of(region).grow(4).intersection(Rect2i(Vector2i.ZERO, world.size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if world.terrain_at(Vector2i(x, y)) != WorldMap.Terrain.WATER:
				return false
	return true


## คิดรูปของทุกผืน ไม่แตะฉาก เรียกในเธรดได้
func think(world: WorldMap, relief: Relief) -> void:
	_world = world
	_across = ceili(world.size.x / float(REGION))
	var count := _across * ceili(world.size.y / float(REGION))
	_shapes.resize(count)
	_woods.resize(count)
	WideFields.each(count, func(i: int) -> void:
		var region := Vector2i(i % _across, i / _across)
		if not is_sea(world, region):
			_shapes[i] = _shape(region, relief)
			_woods[i] = _find_woods(region, relief))


func _shape(region: Vector2i, relief: Relief) -> Array:
	const ROW := REGION + 1
	const GAP := Relief.STEPS
	var from := region * REGION * GAP
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	points.resize(ROW * ROW)
	normals.resize(ROW * ROW)
	var step := Grid3D.CELL
	for y in ROW:
		for x in ROW:
			var at := from + Vector2i(x, y) * GAP
			points[y * ROW + x] = Vector3(x * step, relief.vertex(at.x, at.y), y * step)
			normals[y * ROW + x] = Vector3(relief.vertex(at.x - GAP, at.y) - relief.vertex(at.x + GAP, at.y), step * 2.0, relief.vertex(at.x, at.y - GAP) - relief.vertex(at.x, at.y + GAP)).normalized()
	for y in REGION:
		for x in REGION:
			var a := y * ROW + x
			if absf(points[a].y - points[a + ROW + 1].y) < absf(points[a + 1].y - points[a + ROW].y):
				order.append_array([a, a + 1, a + ROW + 1, a, a + ROW + 1, a + ROW])
			else:
				order.append_array([a, a + 1, a + ROW, a + 1, a + ROW + 1, a + ROW])
	# ริมผืนเดินรอบตามเข็มนาฬิกา พับลง
	var rim := PackedInt32Array()
	for x in REGION:
		rim.append(x)
	for y in REGION:
		rim.append(y * ROW + REGION)
	for x in REGION:
		rim.append(REGION * ROW + REGION - x)
	for y in REGION:
		rim.append((REGION - y) * ROW)
	var first := points.size()
	for i in rim:
		points.append(points[i] + Vector3.DOWN * SKIRT)
		normals.append(normals[i])
	for k in rim.size():
		var next := (k + 1) % rim.size()
		order.append_array([rim[k], first + next, rim[next], rim[k], first + k, first + next])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = order
	return arrays


## ตำแหน่งกับขนาดของพุ่ม เรียงเป็นค่าของ MultiMesh (3x4 แล้วสี)
func _find_woods(region: Vector2i, relief: Relief) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	var corner := region * REGION
	for y in range(corner.y, corner.y + REGION):
		for x in range(corner.x, corner.x + REGION):
			var cell := Vector2i(x, y)
			if _world.terrain_at(cell) != WorldMap.Terrain.FOREST:
				continue
			var rough := absi(hash(cell))
			var size := 0.85 + (rough % 100) / 200.0
			var tall := size * (1.0 + (rough / 100 % 100) / 160.0)
			var at := Vector3((x - corner.x + 0.5 + (rough / 7 % 50 - 25) / 90.0) * Grid3D.CELL, relief.vertex(x * Relief.STEPS + 2, y * Relief.STEPS + 2), (y - corner.y + 0.5 + (rough / 11 % 50 - 25) / 90.0) * Grid3D.CELL)
			var tint := _tint(cell, rough)
			found.append_array([size, 0.0, 0.0, at.x, 0.0, tall, 0.0, at.y, 0.0, 0.0, size, at.z, tint.r, tint.g, tint.b, 1.0])
	return found


func _tint(cell: Vector2i, rough: int) -> Color:
	var greens := PaintedNature.GREENS
	match _world.zone_at(cell):
		Biomes.Kind.PLATEAU:
			greens = PaintedNature.HIGH_GREENS
		Biomes.Kind.FOREST, Biomes.Kind.SNOW:
			greens = PaintedNature.DEEP_GREENS
		Biomes.Kind.WETLAND:
			greens = PaintedNature.MARSH_GREENS
	return greens[rough / 13 % greens.size()]


func setup(ground: Material) -> void:
	for i in _shapes.size():
		if _shapes[i].is_empty():
			continue
		var region := Vector2i(i % _across, i / _across)
		var land := MeshInstance3D.new()
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _shapes[i])
		land.mesh = mesh
		land.material_override = ground
		land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		land.position = Vector3(region.x * REGION - 0.5, 0.0, region.y * REGION - 0.5) * Grid3D.CELL
		land.visibility_range_end = SEEN
		add_child(land)
		var parts: Array = [land]
		if not _woods[i].is_empty():
			var woods := MultiMeshInstance3D.new()
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_colors = true
			many.mesh = _bush()
			many.instance_count = _woods[i].size() / 16
			many.buffer = _woods[i]
			woods.multimesh = many
			woods.material_override = _leaves()
			woods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			woods.position = land.position
			woods.visibility_range_end = TREES_SEEN
			add_child(woods)
			parts.append(woods)
		_parts[region] = parts
	_shapes.clear()
	_woods.clear()


## ผืนนี้มีของละเอียดแล้วหรือยัง
func cover(region: Vector2i, is_covered: bool) -> void:
	for part: GeometryInstance3D in _parts.get(region, []):
		part.visible = not is_covered


static var _mesh: ArrayMesh
static var _paint: StandardMaterial3D


## พุ่มแปดเหลี่ยมมน ยอดสว่างกว่าโคน
static func _bush() -> ArrayMesh:
	if _mesh:
		return _mesh
	const SIDES := 6
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Vector3] = [Vector3(0.55, 0.15, 0.50), Vector3(1.0, 1.35, 0.72), Vector3(0.62, 2.55, 0.95)]
	var spot := func(ring: int, side: int) -> Vector3:
		var turn := TAU * (side + ring * 0.5) / SIDES
		return Vector3(cos(turn) * rings[ring].x, rings[ring].y, sin(turn) * rings[ring].x)
	var put := func(at: Vector3, light: float) -> void:
		tool.set_normal((Vector3(at.x, (at.y - 1.3) * 0.7, at.z)).normalized())
		tool.set_color(Color(light, light, light))
		tool.add_vertex(at)
	for side in SIDES:
		for ring in 2:
			for corner: Vector2i in [Vector2i(ring, side), Vector2i(ring + 1, side), Vector2i(ring, side + 1), Vector2i(ring, side + 1), Vector2i(ring + 1, side), Vector2i(ring + 1, side + 1)]:
				put.call(spot.call(corner.x, corner.y), rings[corner.x].z)
		put.call(spot.call(2, side), rings[2].z)
		put.call(Vector3(0, 3.1, 0), 1.08)
		put.call(spot.call(2, side + 1), rings[2].z)
	_mesh = tool.commit()
	return _mesh


static func _leaves() -> StandardMaterial3D:
	if _paint == null:
		_paint = StandardMaterial3D.new()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
		_paint.roughness = 1.0
		_paint.metallic_specular = 0.0
	return _paint
