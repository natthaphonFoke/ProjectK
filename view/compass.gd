class_name Compass
extends Control
## เข็มทิศมุมขวาล่าง เห็นเฉพาะตอนหันกล้องไปทางอื่น กดเพื่อหันกลับทิศเหนือ

signal pressed

const SIZE := 48.0
## หันไปเกินกี่องศาจึงโผล่มา
const TURNED := 8.0

var _rose := Kit.image(Kit.glyph(&"compass"), SIZE)


func _ready() -> void:
	tooltip_text = "กดเพื่อหันกล้องกลับทางเดิม (Home กลับกลางเมือง)"
	_rose.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rose)
	_rose.size = Vector2(SIZE, SIZE)
	_rose.pivot_offset = _rose.size / 2.0


## yaw เป็นองศา 0 คือหันเหนือ
func turn(yaw: float) -> void:
	_rose.rotation = deg_to_rad(yaw)
	visible = absf(wrapf(yaw, -180.0, 180.0)) > TURNED


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()
