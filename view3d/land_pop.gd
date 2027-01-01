class_name LandPop
extends Node3D
## ที่ดินที่เพิ่งปั้นไม่เปลี่ยนรูปทันที: พื้น หญ้า ต้นไม้ และหินค่อยๆ ผุดขึ้นหรือยุบลงจากรูปเดิมแล้วเด้งเบาๆ
## บอกความต่างจากรูปเดิมให้ shader ผ่าน popped() ใน painted.gdshaderinc ทำทีละครั้ง ครั้งใหม่แทนครั้งเก่า
## พร้อมฝุ่นกับเศษหินบนดิน และละอองน้ำกับวงคลื่นบนน้ำ

const PARTS := Relief.STEPS
## รูปพื้นเปลี่ยนเลยขอบช่องที่ปั้นไปอีกกี่ช่อง
const AROUND := 4
## นานกี่วินาที เร็วแค่ไหน และเด้งกี่เรเดียนต่อวินาที
const LASTS := 1.0
const FADE := 5.2
const SWING := 7.5
## ท้องน้ำลึกกว่าพื้นรอบๆ เท่านี้ ใกล้เคียง bank_drop() ใน shader
const BED := 1.2
const MOST_BURSTS := 14
const DUST := Color(0.80, 0.70, 0.55, 0.62)
const SPRAY := Color(0.86, 0.96, 0.99, 0.85)
const CHIP := Color(0.62, 0.58, 0.55, 1.0)

var _world: WorldMap
var _box := Rect2i()
var _before := PackedFloat32Array()
## ช่องที่เป็นน้ำครั้งล่าสุดที่ดู
var _wet: Dictionary[Vector2i, bool] = {}
var _age := LASTS


func setup(world: WorldMap) -> void:
	_world = world
	# โลกใบใหญ่มีแต่บ้านกับทาง ยังไม่มีการปรับที่ดิน
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, Vector2i.ZERO if world.is_vast() else world.size)):
		if world.is_water(cell):
			_wet[cell] = true
	RenderingServer.global_shader_parameter_set(&"land_pop_left", 0.0)
	set_process(false)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(&"land_pop_left", 0.0)


## มีช่องที่เป็นน้ำ เคยเป็นน้ำ หรือติดน้ำ เรียกก่อน after()
func touches_water(cells: Array[Vector2i]) -> bool:
	return cells.any(func(cell: Vector2i) -> bool: return _wet.has(cell) or Water.is_by_water(cell, _world))


## เรียกก่อนพื้นเปลี่ยนรูป
func before(cells: Array[Vector2i]) -> void:
	_box = Rect2i(cells[0], Vector2i.ONE)
	for cell in cells:
		_box = _box.merge(Rect2i(cell, Vector2i.ONE))
	_box = _box.grow(AROUND)
	_before = _heights(func(cell: Vector2i) -> bool: return _wet.has(cell))


## เรียกหลังพื้นเปลี่ยนรูปแล้ว
func after(cells: Array[Vector2i]) -> void:
	var now := _heights(func(cell: Vector2i) -> bool: return _world.is_water(cell))
	var size := _box.size * PARTS
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RF)
	for y in size.y:
		for x in size.x:
			image.set_pixel(x, y, Color(_before[y * size.x + x] - now[y * size.x + x], 0, 0))
	var corner := (Vector2(_box.position) - Vector2(0.5, 0.5)) * Grid3D.CELL
	RenderingServer.global_shader_parameter_set(&"land_pop", _keep(ImageTexture.create_from_image(image)))
	RenderingServer.global_shader_parameter_set(&"land_pop_box", Vector4(corner.x, corner.y, _box.size.x * Grid3D.CELL, _box.size.y * Grid3D.CELL))
	_age = 0.0
	_tell()
	set_process(true)
	_burst(cells)
	for cell in cells:
		if _world.is_water(cell):
			_wet[cell] = true
		else:
			_wet.erase(cell)


## ความต่างที่เหลืออยู่ 1 คือรูปเดิม 0 คือรูปใหม่ เลยไปเป็นลบเล็กน้อยตอนเด้ง
static func left_at(age: float) -> float:
	return exp(-age * FADE) * cos(age * SWING) if age < LASTS else 0.0


func _process(delta: float) -> void:
	_age += delta
	_tell()
	if _age >= LASTS:
		set_process(false)


func _tell() -> void:
	RenderingServer.global_shader_parameter_set(&"land_pop_left", left_at(_age))


## ภาพที่ shader ใช้อยู่ต้องไม่ถูกทิ้งก่อน
var _held: Texture2D
func _keep(texture: Texture2D) -> Texture2D:
	_held = texture
	return texture


func _heights(is_wet: Callable) -> PackedFloat32Array:
	var size := _box.size * PARTS
	var wet := PackedFloat32Array()
	var wide := _box.size.x + 2
	wet.resize(wide * (_box.size.y + 2))
	for y in _box.size.y + 2:
		for x in wide:
			wet[y * wide + x] = float(is_wet.call(_box.position + Vector2i(x - 1, y - 1)))
	var heights := PackedFloat32Array()
	heights.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / PARTS - Vector2(0.5, 0.5)
			var cell := Vector2i(at.floor())
			var part := at - Vector2(cell)
			var i := (cell.y + 1) * wide + cell.x + 1
			var deep := lerpf(lerpf(wet[i], wet[i + 1], part.x), lerpf(wet[i + wide], wet[i + wide + 1], part.x), part.y)
			heights[y * size.x + x] = Grid3D.height_at(Vector2(_box.position) + at) - BED * smoothstep(0.35, 0.95, deep)
	return heights


## คนกำลังขุดช่องนี้อยู่
func kick_up(cell: Vector2i) -> void:
	var place := Grid3D.to_world(Vector2(cell))
	if _world.is_water(cell):
		place.y = _world.level_at(cell) * Relief.RISE + GroundView.WATER_HEIGHT + 0.06
		_puff(place, 5, SPRAY, 0.4, Vector2(1.0, 1.9), 7.5)
	else:
		_puff(place + Vector3.UP * 0.15, 3, DUST, 0.7, Vector2(0.5, 1.1), 0.0)
		_puff(place + Vector3.UP * 0.15, 3, CHIP, 0.12, Vector2(1.6, 2.6), 9.5)


func _burst(cells: Array[Vector2i]) -> void:
	var gap := maxi(1, ceili(cells.size() / float(MOST_BURSTS)))
	for i in range(0, cells.size(), gap):
		var cell := cells[i]
		var place := Grid3D.to_world(Vector2(cell))
		if _wet.has(cell) or _world.is_water(cell):
			place.y = _world.level_at(cell) * Relief.RISE + GroundView.WATER_HEIGHT + 0.06
			_puff(place, 9, SPRAY, 0.55, Vector2(1.6, 3.0), 7.5)
			_ring(place, (i / gap % 3) * 0.12)
		else:
			_puff(place + Vector3.UP * 0.2, 6, DUST, 1.1, Vector2(0.8, 1.9), 0.0)
			_puff(place + Vector3.UP * 0.2, 4, CHIP, 0.16, Vector2(2.2, 3.8), 9.5)


func _puff(place: Vector3, count: int, color: Color, size: float, speed: Vector2, fall: float) -> void:
	var puff := Puffs.create(count, 1.1 if fall == 0.0 else 0.75, color, size, null)
	puff.one_shot = true
	puff.explosiveness = 0.85
	puff.spread = 70.0 if fall == 0.0 else 38.0
	puff.initial_velocity_min = speed.x
	puff.initial_velocity_max = speed.y
	puff.gravity = Vector3.DOWN * fall
	puff.position = place
	add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


## วงคลื่นบางๆ แผ่ออกแล้วจาง
func _ring(place: Vector3, wait: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.93
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 4
	ring.mesh = torus
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.93, 0.98, 1.0, 0.0)
	ring.material_override = material
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position = place
	ring.scale = Vector3(0.3, 0.05, 0.3)
	add_child(ring)
	var tween := ring.create_tween().set_parallel()
	tween.tween_property(ring, ^"scale", Vector3(2.1, 0.05, 2.1), 1.25).set_delay(wait).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(material, ^"albedo_color:a", 0.75, 0.12).set_delay(wait)
	tween.tween_property(material, ^"albedo_color:a", 0.0, 1.0).set_delay(wait + 0.25)
	tween.chain().tween_callback(ring.queue_free)
