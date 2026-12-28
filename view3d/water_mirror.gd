class_name WaterMirror
extends SubViewport
## เงาสะท้อนจริงในน้ำ: กล้องอีกตัวมองขึ้นมาจากใต้ผิวน้ำ water.gdshader เอาภาพนี้ไปทำให้พลิ้วเป็นรอยพู่กัน
## วาดเฉพาะตอนที่เห็นน้ำอยู่บนจอ น้ำที่อยู่คนละระดับกับกระจกใช้เงาแบบประมาณในตัว shader แทน

## ของที่ไม่ต้องสะท้อน: ผิวน้ำเอง หมอก เครื่องหมายบนพื้น สะพานกับคน
## สะพานลอยสูงจากน้ำ เงาสะท้อนจึงหลุดไปไกลเป็นซี่ๆ ดูเหมือนมีเงาสองอัน เหลือแต่เงาแดดที่ชัด
const HIDDEN_LAYER := 1 << 19
## ภาพสะท้อนละเอียดเท่านี้ของจอ พลิ้วอยู่แล้วจึงไม่ต้องคมเท่าฉาก
const DETAIL := 0.5
const MOST := 1280
## มองหาน้ำกี่จุดบนจอ และทุกกี่เฟรม
const LOOKS := Vector2i(9, 6)
const LOOK_EVERY := 5
## ผ่านไปเท่านี้โดยไม่เห็นน้ำจึงหยุดวาด
const LINGER := 0.5

var _sim: Simulation
var _eye := Camera3D.new()
## แสงเดียวกับฉากแต่ไม่มีฟ้าและหมอก ตรงที่ไม่สะท้อนอะไรจึงว่างจริงๆ
var _air := Environment.new()
var _level := 0
var _unseen := 0.0
var _frame := 0


func setup(sim: Simulation) -> void:
	_sim = sim
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	handle_input_locally = false
	gui_disable_input = true
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_eye.cull_mask = 0xFFFFF & ~HIDDEN_LAYER
	_air.background_mode = Environment.BG_COLOR
	_air.background_color = Color.BLACK
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_eye.environment = _air
	add_child(_eye)
	Look.water().set_shader_parameter(&"mirror", get_texture())


static func hide_from(thing: VisualInstance3D) -> void:
	thing.layers = HIDDEN_LAYER


## ซ่อนทั้งตัวและทุกชิ้นที่ติดอยู่
static func hide_all_from(thing: Node) -> void:
	if thing is VisualInstance3D:
		hide_from(thing as VisualInstance3D)
	for part: VisualInstance3D in thing.find_children("*", "VisualInstance3D", true, false):
		hide_from(part)


## เรียกทุกเฟรมหลังกล้องขยับแล้ว
func follow(camera: Camera3D, air: Environment, delta: float) -> void:
	_frame += 1
	if _frame % LOOK_EVERY == 1:
		var level := _water_on_screen(camera)
		_unseen = 0.0 if level >= 0 else _unseen + delta * LOOK_EVERY
		if level >= 0:
			_level = level
	var is_on := _unseen < LINGER
	render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_on else SubViewport.UPDATE_DISABLED
	var at := _level * Relief.RISE + GroundView.WATER_HEIGHT
	var water := Look.water()
	water.set_shader_parameter(&"mirror_at", at if is_on else -1000.0)
	RenderingServer.global_shader_parameter_set(&"mirror_plane", at)
	if not is_on:
		return
	var screen := Vector2(camera.get_viewport().get_visible_rect().size) * camera.get_viewport().get_final_transform().get_scale()
	var wanted := Vector2i((screen * minf(DETAIL, MOST / maxf(screen.x, 1.0))).max(Vector2(16, 16)))
	if size != wanted:
		size = wanted
	_air.ambient_light_color = air.ambient_light_color
	_air.ambient_light_energy = air.ambient_light_energy
	_eye.fov = camera.fov
	_eye.near = camera.near
	_eye.far = camera.far
	_eye.global_transform = mirrored(camera.global_transform, at)


## กลับด้านเหนือใต้ผิวน้ำ แล้วพลิกแกนตั้งให้แกนยังเป็นมือขวา ภาพที่ได้จึงกลับหัว shader อ่านกลับให้
static func mirrored(eye: Transform3D, at: float) -> Transform3D:
	var flip := Vector3(1, -1, 1)
	return Transform3D(Basis(eye.basis.x * flip, -(eye.basis.y * flip), eye.basis.z * flip), Vector3(eye.origin.x, 2.0 * at - eye.origin.y, eye.origin.z))


## ระดับของน้ำที่เห็นมากที่สุดบนจอ -1 คือไม่เห็นน้ำ
func _water_on_screen(camera: Camera3D) -> int:
	var counts: Dictionary[int, int] = {}
	var screen := camera.get_viewport().get_visible_rect().size
	for y in LOOKS.y:
		for x in LOOKS.x:
			var spot := screen * Vector2((x + 0.5) / LOOKS.x, (y + 0.5) / LOOKS.y)
			var from := camera.project_ray_origin(spot)
			var way := camera.project_ray_normal(spot)
			if way.y > -0.02:
				continue
			var ground := from - way * (from.y / way.y)
			var cell := Grid3D.to_cell(ground)
			if not _sim.world.in_bounds(cell):
				counts[0] = counts.get(0, 0) + 1
			elif _sim.town.is_water(cell):
				var level := _sim.world.level_at(cell)
				counts[level] = counts.get(level, 0) + 1
	var best := -1
	for level in counts:
		if best < 0 or counts[level] > counts[best]:
			best = level
	return best
