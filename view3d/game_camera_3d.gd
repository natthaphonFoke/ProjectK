class_name GameCamera3D
extends Camera3D
## WASD/ลูกศรเลื่อน, Q E หรือลากเมาส์กลาง/ขวาหมุน, ลูกกลิ้งซูม, Home กลับมุมเดิม

const SPIN_SPEED := 100.0
const DISTANCE_MIN := 7.0
const DISTANCE_MAX := 90.0
## แผนที่ที่แบ่งโซนซูมออกได้ไกลกว่า
const DISTANCE_MAX_BIG := 130.0
const PITCH_MIN := 12.0
const PITCH_MAX := 85.0
const HOME_YAW := 35.0
const HOME_PITCH := 42.0
const HOME_DISTANCE := 34.0
const SMOOTH := 14.0
const RISE_SMOOTH := 4.0
## กล้องอยู่เหนือพื้นใต้ตัวเองอย่างน้อยเท่านี้ ไม่มุดเข้าภูเขา
const HEADROOM := 2.0

## จุดบนพื้นที่กล้องมอง
var focus := Vector3.ZERO
## กลางหมู่บ้าน กด Home แล้วกลับมาที่นี่
var home := Vector3.ZERO
var yaw := HOME_YAW
var pitch := HOME_PITCH
var distance := HOME_DISTANCE
## ขอบเขตที่จุดมองไปได้
var limit := Vector2(128, 128)
## ซูมออกได้ไกลสุด
var furthest := DISTANCE_MAX
## ตามคนที่เลือกอยู่ เลื่อนกล้องเองเมื่อไรก็เลิกตาม
var following := false
var _shown_distance := HOME_DISTANCE


func _ready() -> void:
	fov = 35.0
	near = 0.5
	far = 600.0


## ใช้ตอนโหลดเกม ไม่ให้กล้องค่อยๆ เลื่อนไปหา
func snap() -> void:
	focus.y = Grid3D.floor_under(focus)
	_shown_distance = distance
	_place()


func _process(delta: float) -> void:
	var direction := Vector3(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), 0.0,
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)).limit_length()
	if direction != Vector3.ZERO:
		following = false
	focus += Basis(Vector3.UP, deg_to_rad(yaw)) * direction * (distance * 0.75 + 4.0) * delta
	focus.x = clampf(focus.x, 0.0, limit.x)
	focus.z = clampf(focus.z, 0.0, limit.y)
	# จุดมองขึ้นลงตามเนินอย่างนุ่มนวล
	focus.y = lerpf(focus.y, Grid3D.floor_under(focus), 1.0 - exp(-RISE_SMOOTH * delta))
	yaw += (float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))) * SPIN_SPEED * delta
	_shown_distance = lerpf(_shown_distance, distance, 1.0 - exp(-SMOOTH * delta))
	_place()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
			yaw -= event.relative.x * 0.35
			pitch = clampf(pitch + event.relative.y * 0.25, PITCH_MIN, PITCH_MAX)
	elif event is InputEventMouseButton and event.pressed:
		# หน้าต่างที่เลื่อนจนสุดแล้วปล่อยลูกกลิ้งหลุดมาถึงตรงนี้ เมาส์อยู่บนหน้าต่างหรือปุ่มจึงไม่ซูม
		if get_viewport().gui_get_hovered_control() != null:
			return
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance / 1.12, DISTANCE_MIN)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * 1.12, furthest)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_HOME:
		go_home()


## กลับไปมุมมองเริ่มเกม
func go_home() -> void:
	yaw = HOME_YAW
	pitch = HOME_PITCH
	distance = HOME_DISTANCE
	focus = home
	following = false


func _axis(neg_a: Key, neg_b: Key, pos_a: Key, pos_b: Key) -> float:
	var negative := Input.is_physical_key_pressed(neg_a) or Input.is_physical_key_pressed(neg_b)
	var positive := Input.is_physical_key_pressed(pos_a) or Input.is_physical_key_pressed(pos_b)
	return float(positive) - float(negative)


func _place() -> void:
	basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(-pitch))
	position = focus + basis.z * _shown_distance
	position.y = maxf(position.y, Grid3D.floor_under(position) + HEADROOM)
