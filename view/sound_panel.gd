class_name SoundPanel
extends PanelContainer
## ปรับความดังทั้งเกม จำค่าไว้ข้ามการเปิดเกม

const FILE := "user://settings.cfg"
const DEFAULT := 0.7

var _slider := HSlider.new()


func _ready() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	var label := Label.new()
	label.text = "ความดัง"
	row.add_child(label)
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.custom_minimum_size = Vector2(180, 24)
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.focus_mode = Control.FOCUS_NONE
	row.add_child(_slider)
	var settings := ConfigFile.new()
	settings.load(FILE)
	_slider.value = settings.get_value("sound", "volume", DEFAULT)
	_apply(_slider.value)
	_slider.value_changed.connect(_apply)
	_slider.drag_ended.connect(func(_changed: bool) -> void: _remember())


func _apply(volume: float) -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, volume <= 0.0)


func _remember() -> void:
	var settings := ConfigFile.new()
	settings.load(FILE)
	settings.set_value("sound", "volume", _slider.value)
	settings.save(FILE)
