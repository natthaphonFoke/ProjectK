class_name SaveMenu
extends PanelContainer
## บันทึก โหลด และเริ่มเมืองใหม่ แต่ละเมืองมีไฟล์ของตัวเอง เมืองใหม่จึงไม่ทับเมืองเก่า

signal save_requested
signal load_requested(path: String)
signal new_town_requested
signal peace_chosen(on: bool)
signal title_requested
signal quit_requested

const FOLDER := "user://saves"
const EXTENSION := ".save"
const AUTO_MARK := "_auto_"
const MAX_AUTOSAVES := 5
const LIST_HEIGHT := 260.0

## เมืองนี้ไม่มีภัย
var peaceful: bool:
	set(on):
		_peace.set_pressed_no_signal(on)
var _peace := CheckButton.new()
var _list := VBoxContainer.new()


static func manual_path(town_id: String) -> String:
	return FOLDER.path_join(town_id + EXTENSION)


## แต่ละครั้งที่โหลดมีไฟล์อัตโนมัติของตัวเอง โหลดไฟล์เก่าผิดจึงไม่ทับความคืบหน้าล่าสุด
static func auto_path(town_id: String, session_id: String) -> String:
	return FOLDER.path_join(town_id + AUTO_MARK + session_id + EXTENSION)


## เก็บไฟล์อัตโนมัติล่าสุดของเมืองนี้ไว้ MAX_AUTOSAVES ไฟล์ ไฟล์ที่บันทึกเองไม่ถูกลบ
static func remove_old_autosaves(town_id: String) -> void:
	var automatic := saved_paths().filter(func(path: String) -> bool:
		return path.get_file().begins_with(town_id + AUTO_MARK))
	for path: String in automatic.slice(MAX_AUTOSAVES):
		for file: String in [path, path + ".bak"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)


## ไฟล์ทั้งหมดเรียงจากใหม่ไปเก่า รวมที่เหลือแต่ฉบับสำรอง
static func saved_paths() -> Array[String]:
	var found: Dictionary[String, int] = {}
	for file in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		var path := FOLDER.path_join(file.trim_suffix(".bak"))
		if path.ends_with(EXTENSION):
			found[path] = maxi(found.get(path, 0), FileAccess.get_modified_time(FOLDER.path_join(file)))
	var paths: Array[String] = found.keys()
	paths.sort_custom(func(a: String, b: String) -> bool: return found[a] > found[b])
	return paths


## in_town เป็น false ที่หน้าแรก ซึ่งมีแต่รายชื่อเมืองให้โหลด
func setup(in_town := true) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	if in_town:
		_add_button(row, "บันทึก (F5)", save_requested.emit)
		_add_button(row, "เมืองใหม่", new_town_requested.emit)
		_add_button(row, "หน้าแรก", title_requested.emit)
		_add_button(row, "ออกจากเกม", quit_requested.emit)
	_add_button(row, "ปิด", hide)
	_peace.visible = in_town
	_peace.text = "เมืองสงบ ไม่มีสัตว์ร้ายและโจร"
	_peace.focus_mode = Control.FOCUS_NONE
	_peace.toggled.connect(peace_chosen.emit)
	column.add_child(_peace)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(520, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not visible:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for path in saved_paths():
		var button := _add_button(_list, _describe(path), load_requested.emit.bind(path))
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if _list.get_child_count() == 0:
		var label := Label.new()
		label.text = "ยังไม่มีเมืองที่บันทึกไว้"
		_list.add_child(label)


func _describe(path: String) -> String:
	var result := SaveFile.read(path)
	match result.status:
		SaveFile.Status.DAMAGED, SaveFile.Status.MISSING:
			return "ไฟล์เสีย เปิดไม่ได้ (%s)" % path.get_file()
		SaveFile.Status.OTHER_VERSION:
			return "บันทึกจากเกมคนละรุ่น เปิดไม่ได้ (%s)" % path.get_file()
	var info: Dictionary = result.data.info
	return "%s   %d คน   เล่นมา %d นาที   %s%s" % [
		info.saved_at, info.population, info.minutes,
		"อัตโนมัติ" if AUTO_MARK in path else "บันทึกเอง",
		"   (ฉบับสำรอง)" if result.status == SaveFile.Status.FROM_BACKUP else ""]


func _add_button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button
