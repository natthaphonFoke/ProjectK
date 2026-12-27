class_name CliffsView
extends Node3D
## หินหน้าผาริมเนินทุกด้าน บันไดหินที่ผู้เล่นทำ และหินแหลมบนภูเขา จาก rocks.glb และ cliffs.glb (tools/blender/)

const FILE := preload("res://assets/models/cliffs.glb")
## หินหน้าผาหนึ่งก้อนต่อระยะนี้ หน่วยเป็นช่อง ก้อนกว้างกว่านี้จึงซ้อนกันสนิท
const FACE_GAP := 0.5
## เว้นช่องให้น้ำตกเล็กๆ
const FALL_GAP := 0.34
const BANK_ROCKS := 0.30
const CRAG_CHANCE := 0.13
const SEEN := 230.0

var _sim: Simulation
var _stairs: Array[Vector2i] = []
var _soils: Soils
## ปากน้ำตกของลำธารเล็ก
var _falls: Array[Vector2] = []


func setup(sim: Simulation, soils: Soils) -> void:
	_sim = sim
	_soils = soils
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
	_falls.clear()
	for brook in _soils.brooks:
		var fall := BrooksView.fall_of(brook)
		if fall >= 0:
			_falls.append(brook.points[fall])
	for child in get_children():
		child.queue_free()
	var world := _sim.world
	var stairs: Array[Transform3D] = []
	var places: Dictionary[StringName, Array] = {}
	for cell in _stairs:
		stairs.append(Transform3D(Basis(Vector3.UP, _facing(Vector2(-world.uphill(cell)))), Vector3(cell.x * Grid3D.CELL, world.level_at(cell) * Relief.RISE, cell.y * Grid3D.CELL)))
	for line in Grid3D.relief.brinks():
		_line_brink(line, places)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell) + 3
		if world.terrain_at(cell) == WorldMap.Terrain.PEAK:
			var here := Grid3D.height_at(cell)
			if rng.randf() < CRAG_CHANCE and here > world.level_at(cell) * Relief.RISE * 0.5:
				var at := Vector2(cell) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				_add(places, "r_peak_%d" % (rng.randi() % Rocks.PEAKS), at, here - 0.45, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.7, 1.35))
		# ริมเกาะที่เป็นที่สูงเป็นผาลงทะเล
		elif world.level_at(cell) > 0:
			for step in Town.NEIGHBORS:
				if not world.in_bounds(cell + step):
					for level in world.level_at(cell):
						for side: float in [-0.25, 0.25]:
							var at := Vector2(cell) + Vector2(step) * 0.5 + Vector2(step.y, step.x) * (side + rng.randf_range(-0.05, 0.05))
							_add(places, "r_face_%d" % (rng.randi() % Rocks.FACES), at, level * Relief.RISE, _facing(Vector2(step)))
	if stairs:
		var colors: Array[Color] = []
		colors.resize(stairs.size())
		colors.fill(Color.WHITE)
		Look.scatter_mesh(self, mesh_of(&"c_stairs"), stairs, colors, BuildingModels.thing_material()).visibility_range_end = SEEN
	Rocks.spread(self, places)


func _add(places: Dictionary[StringName, Array], part: String, at: Vector2, height: float, yaw: float, size := Vector3.ONE) -> void:
	places.get_or_add(StringName(part), []).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x * Grid3D.CELL, height, at.y * Grid3D.CELL)))


## หินเรียงต่อกันตามเส้นโค้งของขอบผา แต่ละก้อนหันตามแนวโค้งตรงนั้น
func _line_brink(line: PackedVector2Array, places: Dictionary[StringName, Array]) -> void:
	var smooth := Soils.even(line, FACE_GAP / 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(line[0])
	var last := smooth.size() - 1
	for i in range(0, smooth.size(), 2):
		# แนวของเส้นวัดข้ามสองก้อน จึงไม่สะบัดตามรอยหยักเล็กๆ
		var along := smooth[mini(i + 2, last)] - smooth[maxi(i - 2, 0)]
		if along.length() < 0.05:
			continue
		var out := Vector2(along.y, -along.x).normalized()
		var at := smooth[i]
		if _falls.any(func(fall: Vector2) -> bool: return fall.distance_to(at) < FALL_GAP):
			continue
		var low := _sim.world.level_at(Vector2i((at + out * 0.08).round()))
		if Grid3D.relief.rockiness(at) < 0.8:
			# ตลิ่งหญ้า มีก้อนหินโผล่ห่างๆ
			if rng.randf() < BANK_ROCKS:
				var spot := at + out * rng.randf_range(0.05, 0.40)
				_add(places, "r_boulder_%d" % (rng.randi() % Rocks.BOULDERS), spot, Grid3D.height_at(spot) - 0.22, rng.randf() * TAU, Vector3.ONE * rng.randf_range(0.7, 1.35))
			continue
		_add(places, "r_face_%d" % (rng.randi() % Rocks.FACES), at - out * rng.randf_range(0.03, 0.13), low * Relief.RISE - rng.randf_range(0.0, 0.16), _facing(out) + rng.randf_range(-0.2, 0.2), Vector3(rng.randf_range(0.95, 1.35), rng.randf_range(0.98, 1.10), rng.randf_range(0.80, 1.25)))


## หน้าของโมเดล (+Z) หันไปทาง out
static func _facing(out: Vector2) -> float:
	return atan2(out.x, out.y)


static func mesh_of(part: StringName) -> Mesh:
	var scene := FILE.instantiate()
	var found: Mesh = (scene.find_child(part, true, false) as MeshInstance3D).mesh
	scene.free()
	return found
