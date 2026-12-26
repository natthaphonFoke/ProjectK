class_name TargetPanel
extends PanelContainer
## ให้ผู้เล่นตั้งว่าจะเริ่มและหยุดหาของแต่ละชนิดเมื่อไร

const CHANGE := 10

var _town: Town
var _stock: Stockpile
var _grid := GridContainer.new()
var _low: Dictionary[int, Label] = {}
var _high: Dictionary[int, Label] = {}
var _status: Dictionary[int, Label] = {}
## ทุกช่องในแถวของของแต่ละชนิด
var _rows: Dictionary[int, Array] = {}


func setup(town: Town) -> void:
	_town = town
	_stock = town.stock
	_grid.columns = 8
	_grid.add_theme_constant_override(&"h_separation", 8)
	add_child(_grid)
	for text: String in ["", "", "เริ่มเมื่อต่ำกว่า", "", "", "หยุดเมื่อถึง", "", ""]:
		_add_label(text)
	for kind: int in Skills.FOR_GOODS:
		var first := _grid.get_child_count()
		_add_label(Goods.NAMES[kind])
		_low[kind] = _add_stepper(kind, 1, 0)
		_high[kind] = _add_stepper(kind, 0, 1)
		_status[kind] = _add_label("")
		_status[kind].custom_minimum_size.x = 70
		_rows[kind] = _grid.get_children().slice(first)
	_stock.changed.connect(_refresh)
	town.changed.connect(_show_rows)
	_show_rows()
	_refresh()


## ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานแล้ว
func _show_rows() -> void:
	for kind in _rows:
		for part: Control in _rows[kind]:
			part.visible = _town.can_get(kind)


func _add_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", 14)
	_grid.add_child(label)
	return label


func _add_stepper(kind: Goods.Kind, low_step: int, high_step: int) -> Label:
	_add_button("−", kind, -low_step, -high_step)
	var label := _add_label("")
	_add_button("+", kind, low_step, high_step)
	return label


func _add_button(text: String, kind: Goods.Kind, low_step: int, high_step: int) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(30, 28)
	button.pressed.connect(func() -> void:
		var low := _stock.low_target(kind) + low_step * CHANGE
		var high := _stock.high_target(kind) + high_step * CHANGE
		# ไม่ให้สองเป้าชนกัน
		if low >= 0 and low < high:
			_stock.set_targets(kind, low, high))
	_grid.add_child(button)


func _refresh() -> void:
	for kind in _low:
		_low[kind].text = str(_stock.low_target(kind))
		_high[kind].text = str(_stock.high_target(kind))
		_status[kind].text = "กำลังหา" if _stock.wants(kind) else "พอแล้ว"
		_status[kind].modulate = Color("9be27a") if _stock.wants(kind) else Color("ffd24a")
