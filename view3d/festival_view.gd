class_name FestivalView
extends Node3D
## งานเทศกาลที่ลานกลางเมือง: เสาริบบิ้น สายใบไม้กับโคมไฟ สายไฟระยิบระยับรอบลานและหน้าศาลากลาง โต๊ะอาหาร วงดนตรี หิ่งห้อย และกลีบดอกไม้
## เสาตั้งตั้งแต่เช้าของวันงาน ทุกคนจึงรู้ว่าคืนนี้มีงาน

const POSTS := 6
## ความยาวของสายใบไม้ใน houses.py
const REACH := 5.0
const RISE_SPEED := 1.6
const LIGHT_COLOR := Color("ffa648")
const PETALS := Color("ffd9e4")
## สายไฟ: ปลายสายบนเสาแต่ละต้น ยอดเสากลาง ระยะห่างของดวงไฟ และสีอุ่นของหลอด
const POST_TOP := 2.66
const POLE_TOP := 4.72
const BULB_GAP := 0.34
const BULB_SIZE := 0.62
const LANTERN_SIZE := 1.5
const BULBS: Array[Color] = [Color("ffb648"), Color("ffd27a"), Color("ff9a4c"), Color("ffc45c"), Color("ffe3a8")]
const WIRE := Color("4a3a30")
## สายไฟหน้าศาลากลาง สูงและกว้างจากกลางหน้าบ้าน
const HALL_HIGH := 3.3
const HALL_WIDE := 2.5
const HALL_FAR := 12.0
const NOTES: Array[Color] = [Color("fff0b0"), Color("ffc27a"), Color("ffe6ef")]
## จังหวะเพลงใน make_sounds.py ครึ่งจังหวะยาวกี่วินาที
const HALF := 0.2

## ครึ่งจังหวะที่เท่าไรของเพลงตอนนี้ วงดนตรีและคนปรบมือขยับตามค่านี้
static var half_beats := 0.0

var _sim: Simulation
var _light := OmniLight3D.new()
var _music := TownSounds.loop_at(&"loop_dance", 0.0)
var _petals: CPUParticles3D
var _notes: Array[CPUParticles3D] = []
var _fireflies: CPUParticles3D
var _glow := ShaderMaterial.new()
var _things := Node3D.new()
var _shown_at := Town.NOWHERE
var _risen := 0.0


func _init(sim: Simulation) -> void:
	_sim = sim
	add_child(_things)
	_light.light_color = LIGHT_COLOR
	_light.omni_range = 15.0
	_light.omni_attenuation = 0.8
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
	for color in NOTES:
		var notes := Puffs.create(4, 2.6, color, 0.26, YardView3D.note_picture())
		notes.position.y = 1.15
		notes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		notes.emission_sphere_radius = 1.0
		notes.spread = 30.0
		_notes.append(notes)
		add_child(notes)
	_fireflies = Puffs.create(34, 6.0, Color("ffe08a"), 0.11, null)
	_fireflies.position.y = 1.3
	_fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fireflies.emission_box_extents = Vector3(7.5, 1.0, 7.5)
	_fireflies.spread = 180.0
	_fireflies.initial_velocity_min = 0.10
	_fireflies.initial_velocity_max = 0.34
	add_child(_fireflies)
	_glow.shader = preload("res://view3d/painted/fairy_light.gdshader")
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
	for notes in _notes:
		notes.emitting = festival.is_on
	_fireflies.emitting = visible and power > 0.35
	if not visible:
		return
	# ฟังจากเพลงจริง ถ้าเครื่องไม่มีเสียงให้เดินเอง
	var heard := _music.get_playback_position() / HALF if _music.playing else 0.0
	half_beats = heard if heard > 0.0 else half_beats + delta / HALF
	_glow.set_shader_parameter(&"now", Look.now)
	_glow.set_shader_parameter(&"dark", power)
	_risen = minf(_risen + delta * RISE_SPEED, 1.0)
	_things.scale = Vector3(1.0, 1.0 - pow(1.0 - _risen, 3.0) * 0.98, 1.0)
	_light.light_energy = (0.35 + 13.0 * power) * (1.0 if festival.is_on else 0.4)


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
	_string_lights(strings, posts)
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


## สายไฟจากเสาต้นหนึ่งไปอีกต้นรอบลาน ขึ้นไปยอดเสากลาง และข้ามไปขึงหน้าศาลากลาง
func _string_lights(garlands: Array[Transform3D], posts: Array[Transform3D]) -> void:
	var lines: Array[PackedVector3Array] = []
	var tops: Array[Vector3] = []
	for post in posts:
		tops.append(post.origin + Vector3(0, POST_TOP, 0))
	var crown := Vector3(0, POLE_TOP, 0)
	for i in tops.size():
		var next := tops[(i + 1) % tops.size()]
		# เสาข้างๆ หายไปเพราะมีของขวาง ไม่ขึงข้ามกลางลาน
		if tops.size() > 1 and tops[i].distance_to(next) < REACH * 1.2:
			lines.append(_hang(tops[i], next, 0.55))
		lines.append(_hang(crown, tops[i], 0.75))
	var front := _hall_front()
	if front:
		var ends: Array[Vector3] = [front[0], front[1]]
		lines.append(_hang(ends[0], ends[1], 0.45))
		for end in ends:
			lines.append(_hang(crown, end, 0.9))
	_wire(lines)
	var bulbs := PackedVector3Array()
	for line in lines:
		bulbs.append_array(line.slice(1, line.size() - 1))
	_light_up(bulbs, BULB_SIZE)
	# โคมในสายใบไม้และโคมบนเสา ตำแหน่งตรงกับ houses.py
	var lanterns := PackedVector3Array()
	for post in posts:
		lanterns.append(post * Vector3(0, 2.20, 0.30))
	for garland in garlands:
		for i: int in [4, 9, 14]:
			var t := (i + 0.7) / 15.6
			lanterns.append(garland * Vector3(REACH * t, 4.08 - 1.68 * t - 1.7 * t * (1.0 - t), 0))
	_light_up(lanterns, LANTERN_SIZE)


## สองมุมบนของหน้าศาลากลาง เทียบกับเสา ว่างถ้าอยู่ไกลเกินขึงสาย
func _hall_front() -> Array[Vector3]:
	for building: Building in _sim.town.buildings.values():
		if building.type != BuildingTypes.TOWN_HALL:
			continue
		var middle := Grid3D.to_world(building.middle()) - position
		if middle.length() > HALL_FAR:
			return []
		var turn := Basis(Vector3.UP, building.yaw())
		var ahead := turn * Vector3(0, 0, building.footprint().size.y * Grid3D.CELL * 0.5 + 0.12)
		var side := turn * Vector3(HALL_WIDE * 0.5, 0, 0)
		return [middle + ahead - side + Vector3(0, HALL_HIGH, 0), middle + ahead + side + Vector3(0, HALL_HIGH, 0)]
	return []


## สายหย่อนตรงกลาง จุดห่างเท่ากับระยะดวงไฟ
static func _hang(from: Vector3, to: Vector3, sag: float) -> PackedVector3Array:
	var count := maxi(roundi(from.distance_to(to) / BULB_GAP), 2)
	var points := PackedVector3Array()
	for i in count + 1:
		var t := i / float(count)
		points.append(from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0))
	return points


func _wire(lines: Array[PackedVector3Array]) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in lines:
		for i in line.size() - 1:
			var way := line[i + 1] - line[i]
			var side := way.cross(Vector3.UP).normalized() * 0.011
			for thick: Vector3 in [side, Vector3(0, 0.011, 0)]:
				for corner: Vector3 in [line[i] - thick, line[i] + thick, line[i + 1] + thick, line[i] - thick, line[i + 1] + thick, line[i + 1] - thick]:
					tool.add_vertex(corner)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_color = WIRE
	var made := MeshInstance3D.new()
	made.mesh = tool.commit()
	made.material_override = paint
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_things.add_child(made)


func _light_up(spots: PackedVector3Array, size: float) -> void:
	if spots.is_empty():
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = 25
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), spots[i]))
		many.set_instance_color(i, BULBS[i % BULBS.size()])
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), 0.0, 0.0))
	var made := MultiMeshInstance3D.new()
	made.multimesh = many
	made.material_override = _glow
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_things.add_child(made)
