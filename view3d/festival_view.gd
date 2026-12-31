class_name FestivalView
extends Node3D
## งานเทศกาลที่ลานกลางเมือง: เสาริบบิ้น สายใบไม้กับโคมไฟ โต๊ะอาหาร ดนตรี และกลีบดอกไม้
## เสาตั้งตั้งแต่เช้าของวันงาน ทุกคนจึงรู้ว่าคืนนี้มีงาน

const POSTS := 6
## ความยาวของสายธงใน houses.py
const REACH := 5.0
const RISE_SPEED := 1.6
const LIGHT_COLOR := Color("ffc27a")
const PETALS := Color("ffd9e4")

var _sim: Simulation
var _light := OmniLight3D.new()
var _music := TownSounds.loop_at(&"loop_dance", 0.0)
var _petals: CPUParticles3D
var _things := Node3D.new()
var _shown_at := Town.NOWHERE
var _risen := 0.0


func _init(sim: Simulation) -> void:
	_sim = sim
	add_child(_things)
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 17.0
	_light.position.y = 3.6
	add_child(_light)
	_music.position.y = 1.5
	add_child(_music)
	_petals = Puffs.create(46, 5.0, PETALS, 0.16, null)
	_petals.position.y = 4.8
	_petals.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_petals.emission_sphere_radius = 4.0
	_petals.direction = Vector3.DOWN
	_petals.gravity = Vector3(0.2, -0.75, 0.1)
	add_child(_petals)
	hide()


## power คือความมืด 0 กลางวัน ถึง 1 กลางคืน
func show_at(power: float, delta: float) -> void:
	var festival := _sim.festival
	var at := festival.stage(_sim.day())
	if at != _shown_at:
		_shown_at = at
		_risen = 0.0
		if at != Town.NOWHERE:
			_set_up(at)
	visible = at != Town.NOWHERE
	_petals.emitting = festival.is_on
	if _music.playing != festival.is_on:
		_music.playing = festival.is_on
	if not visible:
		return
	_risen = minf(_risen + delta * RISE_SPEED, 1.0)
	_things.scale = Vector3(1.0, 1.0 - pow(1.0 - _risen, 3.0) * 0.98, 1.0)
	_light.light_energy = (0.35 + 2.6 * power) * (1.0 if festival.is_on else 0.4)


func _set_up(at: Vector2i) -> void:
	position = Grid3D.to_world(Vector2(at))
	for child in _things.get_children():
		child.queue_free()
	_put(&"maypole", [Transform3D.IDENTITY])
	var posts: Array[Transform3D] = []
	var strings: Array[Transform3D] = []
	for i in POSTS:
		var turn := TAU * i / POSTS + 0.3
		var foot := Vector3(cos(turn), 0, -sin(turn)) * REACH
		var cell := Grid3D.to_cell(position + foot)
		if not _sim.pathfinder.is_walkable(cell):
			continue
		strings.append(Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO))
		posts.append(Transform3D(Basis(Vector3.UP, turn + PI * 0.5), foot))
	_put(&"bunting", strings)
	_put(&"festpost", posts)
	var tables: Array[Transform3D] = []
	for step in Festival.TABLES:
		if _sim.pathfinder.is_walkable(at + step):
			tables.append(Transform3D(Basis(Vector3.UP, 0.25 * step.x).scaled(Vector3.ONE * 1.35), Vector3(step.x, 0, step.y) * Grid3D.CELL))
	_put(&"feast", tables)


func _put(kind: StringName, places: Array[Transform3D]) -> void:
	if places.is_empty():
		return
	var colors: Array[Color] = []
	colors.resize(places.size())
	colors.fill(Color.WHITE)
	Look.scatter_mesh(_things, BuildingModels.thing(kind), places, colors, BuildingModels.thing_material())
