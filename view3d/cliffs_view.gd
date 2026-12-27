class_name CliffsView
extends Node3D
## หินหน้าผาริมเนินทุกด้าน บันไดหินที่ผู้เล่นทำ และหินแหลมบนภูเขา จาก cliffs.glb (tools/blender/cliffs.py)

const FILE := preload("res://assets/models/cliffs.glb")
const WALLS := 4
const CORNERS := 2
const CRAGS := 3
const SNOW_CRAGS := 2
const CRAG_CHANCE := 0.13
const SNOW_FROM := 14.0
const SEEN := 230.0

var _sim: Simulation
var _stairs: Array[Vector2i] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	if Grid3D.relief:
		_draw()


## วาดใหม่เมื่อมีบันไดเพิ่มหรือหายไป
func refresh() -> void:
	if Grid3D.relief == null:
		return
	var stairs := _sim.town.road_cells().filter(_sim.town.is_stairs)
	if stairs != _stairs:
		_draw()


## วาดใหม่ทั้งหมดเมื่อผู้เล่นปรับที่ดิน
func reshape() -> void:
	if Grid3D.relief:
		_draw()


func _draw() -> void:
	_stairs = _sim.town.road_cells().filter(_sim.town.is_stairs)
	for child in get_children():
		child.queue_free()
	var world := _sim.world
	var places: Dictionary[StringName, Array] = {}
	var add := func(part: StringName, at: Vector2, height: float, yaw: float, size := Vector3.ONE) -> void:
		places.get_or_add(part, []).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x * Grid3D.CELL, height, at.y * Grid3D.CELL)))
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell) + 3
		var low := world.level_at(cell) * Relief.RISE
		match world.terrain_at(cell):
			WorldMap.Terrain.CLIFF when cell in _stairs:
				add.call(&"c_stairs", Vector2(cell), low, _facing(-world.uphill(cell)))
			WorldMap.Terrain.CLIFF:
				_line_cliff(cell, low, rng, add)
			WorldMap.Terrain.PEAK:
				var here := Grid3D.height_at(cell)
				if rng.randf() < CRAG_CHANCE and here > low * 0.5:
					var size := rng.randf_range(0.7, 1.35)
					var part := StringName("c_snow_%d" % (rng.randi() % SNOW_CRAGS) if here > SNOW_FROM else "c_crag_%d" % (rng.randi() % CRAGS))
					add.call(part, Vector2(cell) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3)), here - 0.45, rng.randf() * TAU, Vector3.ONE * size)
		# ริมเกาะที่เป็นที่สูงเป็นผาลงทะเล
		if world.level_at(cell) > 0 and world.terrain_at(cell) != WorldMap.Terrain.PEAK:
			for step in Town.NEIGHBORS:
				if not world.in_bounds(cell + step):
					for level in world.level_at(cell):
						add.call(StringName("c_wall_%d" % (rng.randi() % WALLS)), Vector2(cell) + Vector2(step) * 0.5, level * Relief.RISE, _facing(step))
	for part in places:
		var spots: Array[Transform3D] = []
		spots.assign(places[part])
		var colors: Array[Color] = []
		for spot in spots:
			colors.append(Color.WHITE * (0.94 + 0.12 * fposmod(spot.origin.x * 0.37 + spot.origin.z * 0.61, 1.0)))
		Look.scatter_mesh(self, mesh_of(part), spots, colors, BuildingModels.thing_material()).visibility_range_end = SEEN


## หินเรียงใต้ขอบที่สูงกว่า มุมนอกของเนินใช้ก้อนมุม
func _line_cliff(cell: Vector2i, low: float, rng: RandomNumberGenerator, add: Callable) -> void:
	var world := _sim.world
	var here := world.level_at(cell)
	var is_lined := false
	for step in Town.NEIGHBORS:
		var next := cell + step
		if world.in_bounds(next) and world.level_at(next) > here:
			is_lined = true
			add.call(StringName("c_wall_%d" % (rng.randi() % WALLS)), Vector2(cell) + Vector2(step) * (0.5 + rng.randf_range(-0.02, 0.03)), low, _facing(-step), Vector3(1.0, rng.randf_range(0.96, 1.03), 1.0))
	if is_lined:
		return
	for step: Vector2i in [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		if world.in_bounds(cell + step) and world.level_at(cell + step) > here:
			add.call(StringName("c_corner_%d" % (rng.randi() % CORNERS)), Vector2(cell) + Vector2(step) * 0.47, low, _facing(-step), Vector3(1.0, rng.randf_range(0.96, 1.02), 1.0))


## หน้าของโมเดล (+Z) หันไปทาง out
static func _facing(out: Vector2i) -> float:
	return atan2(out.x, out.y)


static func mesh_of(part: StringName) -> Mesh:
	var scene := FILE.instantiate()
	var found: Mesh = (scene.find_child(part, true, false) as MeshInstance3D).mesh
	scene.free()
	return found
