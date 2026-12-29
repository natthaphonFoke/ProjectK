class_name RuinsView
extends Node3D
## ซากโบราณในป่า: ซุ้มหินมีเถาวัลย์ ดอกแสงจันทร์รอบฐาน ละอองแสงตอนค่ำ และหีบเก่าที่ยังไม่มีใครเจอ

const KINDS := 3
const SIZE := 1.12
const GLOW := Color("9fd4f5")
const MOTES := 16
const FLOWERS := 5

var _sim: Simulation
var _shown: Array[Vector2i] = []
var _searched := -1
var _motes: Array[CPUParticles3D] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.town.changed.connect(refresh)
	sim.ruins.found.connect(func(_villager: Villager, _coins: int) -> void: refresh())
	sim.fog.changed.connect(func() -> void:
		_searched = -1
		refresh())
	refresh()


func reshape() -> void:
	_searched = -1
	refresh()


## power คือความมืด 0 กลางวัน ถึง 1 กลางคืน
func show_at(power: float) -> void:
	for motes in _motes:
		motes.emitting = power > 0.25


func refresh() -> void:
	var cells: Array[Vector2i] = []
	for cell in _sim.town.ruins():
		if not _sim.fog.enabled or _sim.fog.is_explored(cell):
			cells.append(cell)
	if cells == _shown and _searched == _sim.ruins.searched.size():
		return
	_shown = cells
	_searched = _sim.ruins.searched.size()
	_motes.clear()
	for child in get_children():
		child.queue_free()
	var stones: Dictionary[StringName, Array] = {}
	var flowers: Array[Transform3D] = []
	var chests: Array[Transform3D] = []
	for cell in cells:
		var at := Grid3D.to_world(Vector2(cell))
		var kind := absi(hash(cell * 7)) % KINDS
		var turn := _sim.town.decor_yaw(cell) + 0.35
		stones.get_or_add(StringName("r_ruin_%d" % kind), []).append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * SIZE), at))
		for i in FLOWERS:
			var around := turn + TAU * i / FLOWERS + 0.5
			var foot := at + Vector3(cos(around), 0, sin(around)) * (1.35 + 0.35 * (i % 2))
			foot.y = Grid3D.floor_under(foot)
			flowers.append(Transform3D(Basis(Vector3.UP, around * 3.0).scaled(Vector3.ONE * 0.8), foot))
		if _sim.ruins.has_chest(cell):
			var beside := at + Basis(Vector3.UP, turn) * Vector3(0.45, 0, 0.62 if kind < 2 else 0.95)
			beside.y = Grid3D.floor_under(beside)
			chests.append(Transform3D(Basis(Vector3.UP, turn + 0.4).scaled(Vector3.ONE * 1.15), beside))
		var motes := Puffs.create(MOTES, 5.0, GLOW, 0.13, null)
		motes.position = at + Vector3.UP * 0.9
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(1.9, 0.8, 1.9)
		motes.initial_velocity_min = 0.08
		motes.initial_velocity_max = 0.22
		motes.spread = 80.0
		motes.visibility_range_end = 90.0
		add_child(motes)
		_motes.append(motes)
	Rocks.spread(self, stones)
	_put(&"gmoon", flowers)
	_put(&"gchest", chests)


func _put(piece: StringName, places: Array[Transform3D]) -> void:
	if places.is_empty():
		return
	var colors: Array[Color] = []
	colors.resize(places.size())
	colors.fill(Color.WHITE)
	Look.scatter_mesh(self, HomeBuilder.mesh_of(piece), places, colors, BuildingModels.thing_material()).visibility_range_end = 90.0
