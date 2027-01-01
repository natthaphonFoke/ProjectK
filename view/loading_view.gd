class_name LoadingView
extends CanvasLayer
## ฉากบังระหว่างปั้นโลกใบใหญ่ งานอยู่ในเธรด แถบจึงเดินและหน้าต่างไม่ค้าง

const SKY := Color("dfe9ea")
## แถบเดินไปหาเป้าหมายด้วยความเร็วนี้ต่อวินาที ไม่กระโดด
const EASE := 1.4
const FADE := 0.5

var _bar := Kit.bar()
var _line := Kit.label("", 15)
var _root := ColorRect.new()
var _goal := 0.0


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.color = SKY
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(middle)
	var board := PanelContainer.new()
	board.theme_type_variation = &"WindowPanel"
	middle.add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.custom_minimum_size.x = 340.0
	board.add_child(column)
	var castle := Kit.image(Kit.picture(&"scene_castle"), 150.0)
	castle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(castle)
	var title := Kit.title("กำลังสร้างโลก", 26)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	_bar.max_value = 1.0
	_bar.step = 0.0
	column.add_child(_bar)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_line)


## ถึงขั้นไหนแล้ว และขั้นนี้จะพาแถบไปถึงเท่าไร
func tell(text: String, goal: float) -> void:
	_line.text = text
	_goal = goal


func _process(delta: float) -> void:
	_bar.value = lerpf(_bar.value, _goal, 1.0 - exp(-EASE * delta * 0.35))


func leave() -> void:
	_bar.value = 1.0
	var tween := create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
