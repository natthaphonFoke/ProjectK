class_name YardView3D
extends Node3D
## ลานกองไฟหนึ่งลาน: วงหิน ม้านั่งท่อนซุง หม้อ เปลวไฟ ควัน และตัวโน้ตตอนร้องเพลง

## ระยะที่นั่งและที่ยืนทำอาหารจากกองไฟ หน่วยเป็นช่อง
const SEAT_DISTANCE := 0.64
const COOK_DISTANCE := 0.42
const STAND_DISTANCE := 1.3
const FIRE_COLOR := Color("ff9a45")
const POT_COLOR := Color("2c2a2b")
const REFRESH_SECONDS := 0.25
const DAY_LIGHT := 0.5

static var _note_texture: ImageTexture
static var _flame_mesh: QuadMesh

var yard: Yard
var _sim: Simulation
var _flame := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _smoke: CPUParticles3D
var _steam: CPUParticles3D
var _notes: CPUParticles3D
var _fire_sound := TownSounds.loop_at(&"loop_fire", -4.0)
var _lute_sound := TownSounds.loop_at(&"loop_lute", -2.0)
var _until_refresh := 0.0
var _burning := false
var _power := DAY_LIGHT


func _init(target: Yard, sim: Simulation) -> void:
	yard = target
	_sim = sim
	position = Grid3D.to_world(Vector2(yard.cell))
	_add_prop(&"campfire", Vector3.ZERO, 0.0)
	_add_prop(&"tripod", Vector3.ZERO, 0.0)
	for seat in yard.seats():
		if Neighborhoods.is_seat(sim.town, seat):
			var at := seat_offset(yard, seat, SEAT_DISTANCE) * Grid3D.CELL
			_add_prop(&"bench", Vector3(at.x, 0, at.y), atan2(at.x, at.y))
	var pot := MeshInstance3D.new()
	var bowl := SphereMesh.new()
	bowl.radius = 0.17
	bowl.height = 0.27
	bowl.radial_segments = 14
	bowl.rings = 7
	var iron := StandardMaterial3D.new()
	iron.albedo_color = POT_COLOR
	iron.roughness = 0.8
	bowl.material = iron
	pot.mesh = bowl
	pot.position.y = 0.56
	add_child(pot)
	_flame.mesh = flame_mesh()
	_flame.position.y = 0.06
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_light.light_color = FIRE_COLOR
	_light.omni_range = 7.0
	_light.position.y = 1.0
	add_child(_light)
	for sound: AudioStreamPlayer3D in [_fire_sound, _lute_sound]:
		sound.position.y = 1.0
		add_child(sound)
	_smoke = Puffs.create(10, 3.2, Color(0.75, 0.75, 0.78, 0.28), 0.5, null)
	add_child(_smoke)
	_smoke.position.y = 0.9
	_steam = Puffs.create(6, 1.4, Color(1, 1, 1, 0.35), 0.22, null)
	add_child(_steam)
	_steam.position.y = 0.72
	_notes = Puffs.create(5, 2.4, Color("fff0b0"), 0.24, note_picture())
	add_child(_notes)
	_notes.position.y = 1.2
	_notes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_notes.emission_ring_axis = Vector3.UP
	_notes.emission_ring_radius = 1.2
	_notes.emission_ring_inner_radius = 0.9
	_notes.emission_ring_height = 0.1


## เปลวไฟแผ่นเดียว ใช้กับกองไฟของอาคารค่ายด้วย
static func flame_mesh() -> QuadMesh:
	if _flame_mesh == null:
		_flame_mesh = QuadMesh.new()
		_flame_mesh.size = Vector2(0.62, 0.85)
		_flame_mesh.center_offset = Vector3(0, 0.42, 0)
		_flame_mesh.material = ShaderMaterial.new()
		(_flame_mesh.material as ShaderMaterial).shader = preload("res://view3d/flame.gdshader")
	return _flame_mesh


## ตำแหน่งจริงจากกลางกองไฟ คนนั่งเป็นวงกลมแม้ช่องจะเป็นสี่เหลี่ยม
static func seat_offset(target: Yard, seat: Vector2i, distance: float) -> Vector2:
	return Vector2(seat - target.cell).normalized() * distance


## power คือความสว่างของตะเกียงในเมือง 0 คือกลางวัน
func set_power(power: float) -> void:
	_power = DAY_LIGHT + power
	_until_refresh = 0.0


## delta คือเวลาจริง ไฟจึงไหวต่อแม้หยุดเกม
func show_at(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_until_refresh = REFRESH_SECONDS
		_refresh()
	if _burning:
		var time := Time.get_ticks_msec() / 1000.0 + yard.cell.x
		_light.light_energy = _power * (1.0 + 0.10 * sin(time * 9.0) + 0.07 * sin(time * 14.7))


func _refresh() -> void:
	var people := _sim.neighbors.people_at(yard)
	var cooking := people.any(func(v: Villager) -> bool: return v.task == Villager.Task.COOK)
	_burning = not people.is_empty() or _power > DAY_LIGHT
	_flame.visible = _burning
	_light.visible = _burning
	_smoke.emitting = _burning
	_steam.emitting = _burning and (cooking or yard.portions > 0)
	_set_playing(_fire_sound, _burning)
	_notes.emitting = people.any(func(v: Villager) -> bool:
		return v.task == Villager.Task.GATHERED and _sim.neighbors.mood_of(v, _sim.ticks) == Neighbors.Mood.PLAYING)
	_set_playing(_lute_sound, _notes.emitting)


static func _set_playing(sound: AudioStreamPlayer3D, on: bool) -> void:
	if sound.playing != on:
		sound.playing = on


func _add_prop(kind: StringName, at: Vector3, turn: float) -> void:
	var prop := MeshInstance3D.new()
	prop.mesh = NatureView.mesh_of(kind)
	prop.material_override = NatureView.material_of(&"rock_small")
	prop.position = at
	prop.rotation.y = turn
	add_child(prop)


## ตัวโน้ตดนตรี วาดเองเพราะฟอนต์อาจไม่มีตัวนี้
static func note_picture() -> ImageTexture:
	if _note_texture == null:
		var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		for y in 32:
			for x in 32:
				var head := Vector2((x - 11) / 6.0, (y - 25) / 4.5).length() < 1.0
				var stem := x >= 15 and x <= 17 and y >= 4 and y <= 25
				var flag := x >= 17 and x <= 24 and absf(y - 4 - (x - 17) * 1.1) < 3.0
				if head or stem or flag:
					image.set_pixel(x, y, Color.WHITE)
		_note_texture = ImageTexture.create_from_image(image)
	return _note_texture
