class_name YardView3D
extends Node3D
## ลานกองไฟหนึ่งลาน: วงหิน ม้านั่งท่อนซุง หม้อ เปลวไฟ ควัน และตัวโน้ตตอนร้องเพลง

## ระยะที่นั่งและที่ยืนทำอาหารจากกองไฟ หน่วยเป็นช่อง
const SEAT_DISTANCE := 0.64
const COOK_DISTANCE := 0.42
const FIRE_COLOR := Color("ff9a45")
const POT_COLOR := Color("2c2a2b")
const REFRESH_SECONDS := 0.25
const DAY_LIGHT := 0.5

static var _note_texture: ImageTexture

var yard: Yard
var _sim: Simulation
var _flame := MeshInstance3D.new()
var _light := OmniLight3D.new()
var _smoke: CPUParticles3D
var _steam: CPUParticles3D
var _notes: CPUParticles3D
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
	var quad := QuadMesh.new()
	quad.size = Vector2(0.62, 0.85)
	quad.center_offset = Vector3(0, 0.42, 0)
	quad.material = ShaderMaterial.new()
	(quad.material as ShaderMaterial).shader = preload("res://view3d/flame.gdshader")
	_flame.mesh = quad
	_flame.position.y = 0.06
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flame)
	_light.light_color = FIRE_COLOR
	_light.omni_range = 7.0
	_light.position.y = 1.0
	add_child(_light)
	_smoke = _particles(10, 3.2, Color(0.75, 0.75, 0.78, 0.28), 0.5, null)
	_smoke.position.y = 0.9
	_steam = _particles(6, 1.4, Color(1, 1, 1, 0.35), 0.22, null)
	_steam.position.y = 0.72
	_notes = _particles(5, 2.4, Color("fff0b0"), 0.24, _note())
	_notes.position.y = 1.2
	_notes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_notes.emission_ring_axis = Vector3.UP
	_notes.emission_ring_radius = 1.2
	_notes.emission_ring_inner_radius = 0.9
	_notes.emission_ring_height = 0.1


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
	_notes.emitting = people.any(func(v: Villager) -> bool:
		return v.task == Villager.Task.GATHERED and _sim.neighbors.mood_of(v, _sim.ticks) == Neighbors.Mood.PLAYING)


func _add_prop(kind: StringName, at: Vector3, turn: float) -> void:
	var prop := MeshInstance3D.new()
	prop.mesh = NatureView.mesh_of(kind)
	prop.material_override = NatureView.material_of(&"rock_small")
	prop.position = at
	prop.rotation.y = turn
	add_child(prop)


func _particles(amount: int, life: float, color: Color, size: float, texture: Texture2D) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture if texture else _puff()
	quad.material = material
	node.mesh = quad
	node.amount = amount
	node.lifetime = life
	node.emitting = false
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.direction = Vector3(0.25, 1, 0)
	node.spread = 12.0
	node.gravity = Vector3.ZERO
	node.initial_velocity_min = 0.35
	node.initial_velocity_max = 0.6
	node.scale_amount_min = 0.7
	node.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(color, 0.0))
	fade.set_color(1, Color(color, 0.0))
	fade.add_point(0.25, color)
	node.color_ramp = fade
	add_child(node)
	return node


static func _puff() -> GradientTexture2D:
	var texture := GradientTexture2D.new()
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = Gradient.new()
	texture.gradient.set_color(0, Color.WHITE)
	texture.gradient.set_color(1, Color(1, 1, 1, 0))
	return texture


## ตัวโน้ตดนตรี วาดเองเพราะฟอนต์อาจไม่มีตัวนี้
static func _note() -> ImageTexture:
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
