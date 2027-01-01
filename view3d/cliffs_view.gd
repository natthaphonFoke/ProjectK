class_name CliffsView
extends Node3D
## ก้อนหินตามหน้าผา บันไดหินที่ผู้เล่นทำ และริมเกาะที่เป็นที่สูง จาก rocks.glb (tools/blender/rocks.py)

## เดินไปตามขอบผาทีละเท่านี้ หน่วยเป็นช่อง
const FACE_GAP := 0.5
## เว้นช่องให้น้ำตกเล็กๆ
const FALL_GAP := 0.34
## เว้นทางลาดที่มีทางผ่านหน้าผา
const RAMP_GAP := 1.5
const BANK_ROCKS := 0.14
const FOOT_ROCKS := 0.30
## ก้อนหินจมครึ่งก้อนบนไหล่เขา ไม่ขึ้นไปถึงหิมะ
const PEAK_ROCKS := 0.12
const BARE := 9.0
const SEEN := 230.0

var _sim: Simulation
var _stairs: Array[Vector2i] = []
var _soils: Soils


func setup(sim: Simulation, soils: Soils) -> void:
	_sim = sim
	_soils = soils
	if Grid3D.relief and not sim.world.is_vast():
		_draw()


## โลกใบใหญ่วาดทีละผืนรอบกล้อง: หาที่วางในเธรด แล้วค่อยขึ้นฉาก
var _holders: Dictionary[Rect2i, Node3D] = {}


func show_area(area: Rect2i, places: Dictionary) -> void:
	drop_area(area)
	var holder := Node3D.new()
	add_child(holder)
	_holders[area] = holder
	var here: Dictionary[StringName, Array] = {}
	here.assign(places)
	Rocks.spread(holder, here)


func drop_area(area: Rect2i) -> void:
	if _holders.has(area):
		_holders[area].queue_free()
		_holders.erase(area)


## วาดใหม่เมื่อมีบันไดเพิ่มหรือหายไป
func refresh() -> void:
	if Grid3D.relief == null:
		return
	var stairs := _sim.town.road_cells().filter(_sim.town.is_stairs)
	if stairs != _stairs:
		_redraw(stairs)


## วาดใหม่ทั้งหมดเมื่อผู้เล่นปรับที่ดิน
func reshape() -> void:
	if Grid3D.relief:
		_redraw(_sim.town.road_cells().filter(_sim.town.is_stairs))


## โลกใบใหญ่วาดใหม่เฉพาะผืนที่บันไดเปลี่ยน
func _redraw(stairs: Array[Vector2i]) -> void:
	if not _sim.world.is_vast():
		_draw()
		return
	var changed := stairs.filter(func(cell: Vector2i) -> bool: return cell not in _stairs) + _stairs.filter(func(cell: Vector2i) -> bool: return cell not in stairs)
	_stairs = stairs
	for area: Rect2i in _holders.keys():
		if changed.is_empty() or changed.any(area.grow(2).has_point):
			show_area(area, places_in(area))


func _draw() -> void:
	_stairs = _sim.town.road_cells().filter(_sim.town.is_stairs)
	for child in get_children():
		child.queue_free()
	Rocks.spread(self, places_in(Rect2i(Vector2i.ZERO, _sim.world.size)))


## ที่วางหินทุกก้อนในกรอบนี้ ไม่แตะฉาก
func places_in(area: Rect2i) -> Dictionary[StringName, Array]:
	var falls: Array[Vector2] = []
	for brook in _soils.brooks:
		if not area.grow(3).has_point(Vector2i(brook.points[maxi(brook.fall, 0)])):
			continue
		var fall := BrooksView.fall_of(brook)
		if fall >= 0:
			falls.append(brook.points[fall])
	var world := _sim.world
	var stairs: Array[Transform3D] = []
	var places: Dictionary[StringName, Array] = {}
	for cell in _stairs:
		if _sim.town.has_ramps or not area.has_point(cell):
			continue
		stairs.append(Transform3D(Basis(Vector3.UP, _facing(Vector2(-world.uphill(cell)))), Vector3(cell.x * Grid3D.CELL, world.level_at(cell) * Relief.RISE, cell.y * Grid3D.CELL)))
	for line in Grid3D.relief.brinks(area):
		_line_brink(line, places, falls)
	for cell in Town.cells_in(area):
		var is_peak := world.terrain_at(cell) == WorldMap.Terrain.PEAK
		if not is_peak and (world.level_at(cell) == 0 or Rect2i(Vector2i.ONE, world.size - Vector2i.ONE * 2).has_point(cell)):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell) + 3
		if is_peak:
			if rng.randf() < PEAK_ROCKS and Grid3D.height_at(cell) < BARE:
				var at := Vector2(cell) + Vector2(rng.randf_range(-0.3, 0.3), rng.randf_range(-0.3, 0.3))
				var size := rng.randf_range(0.9, 1.9)
				_add(places, "r_boulder_%d" % (rng.randi() % Rocks.BOULDERS), at, Grid3D.height_at(at) - 0.42 * size, rng.randf() * TAU, Vector3.ONE * size)
		# ริมเกาะที่เป็นที่สูงเป็นผาลงทะเล
		elif world.level_at(cell) > 0:
			for step in Town.NEIGHBORS:
				if not world.in_bounds(cell + step):
					for level in world.level_at(cell):
						for side: float in [-0.25, 0.25]:
							var at := Vector2(cell) + Vector2(step) * 0.5 + Vector2(step.y, step.x) * (side + rng.randf_range(-0.05, 0.05))
							_add(places, "r_face_%d" % (rng.randi() % Rocks.FACES), at, level * Relief.RISE, _facing(Vector2(step)))
	if stairs:
		places[&"r_stairs"] = stairs
	return places


func _add(places: Dictionary[StringName, Array], part: String, at: Vector2, height: float, yaw: float, size := Vector3.ONE) -> void:
	places.get_or_add(StringName(part), []).append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x * Grid3D.CELL, height, at.y * Grid3D.CELL)))


## ก้อนหินมนจมครึ่งก้อนประปรายตามหน้าผาและตีนผา ตัวผาเองเป็นพื้น (Relief)
func _line_brink(line: PackedVector2Array, places: Dictionary[StringName, Array], falls: Array[Vector2]) -> void:
	var smooth := Brooks.even(line, FACE_GAP / 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(line[0])
	var last := smooth.size() - 1
	for i in range(0, smooth.size(), 2):
		var along := smooth[mini(i + 2, last)] - smooth[maxi(i - 2, 0)]
		if along.length() < 0.05:
			continue
		var out := Vector2(along.y, -along.x).normalized()
		var at := smooth[i]
		if falls.any(func(fall: Vector2) -> bool: return fall.distance_to(at) < FALL_GAP):
			continue
		if _sim.town.has_ramps and _stairs.any(func(cell: Vector2i) -> bool: return at.distance_to(cell) < RAMP_GAP):
			continue
		var is_rocky := Relief.rockiness(at) >= 0.8
		if rng.randf() < (FOOT_ROCKS if is_rocky else BANK_ROCKS):
			var spot := at + out * (rng.randf_range(0.35, 0.70) if is_rocky else rng.randf_range(0.0, 0.45))
			var size := rng.randf_range(0.8, 1.7) if is_rocky else rng.randf_range(0.7, 1.3)
			_add(places, "r_boulder_%d" % (rng.randi() % Rocks.BOULDERS), spot, Grid3D.height_at(spot) - 0.30 * size, rng.randf() * TAU, Vector3.ONE * size)


## หน้าของโมเดล (+Z) หันไปทาง out
static func _facing(out: Vector2) -> float:
	return atan2(out.x, out.y)
