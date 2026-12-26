class_name GameCamera
extends Camera2D
## WASD/ลูกศรเลื่อน, ลากเมาส์กลางหรือขวา, ลูกกลิ้งซูมเข้าหาเมาส์

const SPEED := 900.0
const ZOOM_STEP := 1.15
const ZOOM_MIN := 0.3
const ZOOM_MAX := 2.5


func _process(delta: float) -> void:
	var direction := Vector2(
		_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
		_axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))
	position += direction.limit_length() * SPEED * delta / zoom.x


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if event.button_mask & (MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
			position -= event.relative / zoom.x
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_by(ZOOM_STEP)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_by(1.0 / ZOOM_STEP)


func _axis(neg_a: Key, neg_b: Key, pos_a: Key, pos_b: Key) -> float:
	var negative := Input.is_physical_key_pressed(neg_a) or Input.is_physical_key_pressed(neg_b)
	var positive := Input.is_physical_key_pressed(pos_a) or Input.is_physical_key_pressed(pos_b)
	return float(positive) - float(negative)


func _zoom_by(factor: float) -> void:
	var offset_from_center := get_viewport().get_mouse_position() - get_viewport_rect().size / 2.0
	var old_zoom := zoom.x
	var new_zoom := clampf(old_zoom * factor, ZOOM_MIN, ZOOM_MAX)
	position += offset_from_center * (1.0 / old_zoom - 1.0 / new_zoom)
	zoom = Vector2(new_zoom, new_zoom)
