class_name SaveMenu
extends PanelContainer
## บันทึก โหลด และเริ่มเมืองใหม่ แต่ละเมืองมีไฟล์ของตัวเอง เมืองใหม่จึงไม่ทับเมืองเก่า

signal save_requested
signal load_requested(path: String)
signal new_town_requested
signal exodus_requested
signal level_chosen(level: Raids.Level)
signal title_requested
signal quit_requested
signal closed

const FOLDER := "user://saves"
const EXTENSION := ".save"
const AUTO_MARK := "_auto_"
const MAX_AUTOSAVES := 5
const LIST_HEIGHT := 260.0

var level_picker := LevelPicker.new()
var _scroll := ScrollContainer.new()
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


## ไฟล์นี้เป็นเมืองแบบเดียวกับเกมที่เปิดอยู่ไหม เมืองเกมเต็มไม่เปิดในเมืองที่มีแค่บ้านกับทาง (SimpleTown) และกลับกัน
static func fits(data: Dictionary) -> bool:
	return data.sim.get("town", {}).get("is_simple", false) == SimpleTown.is_chosen


## in_town เป็น false ที่หน้าแรก ซึ่งมีแต่รายชื่อเมืองให้โหลด
func setup(in_town := true) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	column.add_child(Kit.header("เมืองของฉัน", func() -> void:
		hide()
		closed.emit(), "ปิด", Kit.glyph(&"save"), Kit.LINE_GREEN))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	row.visible = in_town
	column.add_child(row)
	row.add_child(Kit.button("บันทึก (F5)", Kit.glyph(&"save"), save_requested.emit))
	row.add_child(Kit.button("เมืองใหม่", Kit.glyph(&"flag"), new_town_requested.emit))
	if not SimpleTown.is_chosen:
		row.add_child(Kit.button("อพยพ", Kit.glyph(&"retreat"), exodus_requested.emit))
	row.add_child(Kit.button("หน้าแรก", Kit.glyph(&"home"), title_requested.emit))
	row.add_child(Kit.button("ออกจากเกม", Kit.glyph(&"leave"), quit_requested.emit))
	level_picker.visible = in_town and not SimpleTown.is_chosen
	level_picker.chosen.connect(level_chosen.emit)
	column.add_child(level_picker)
	_scroll.custom_minimum_size = Vector2(520, LIST_HEIGHT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_list)
	visibility_changed.connect(refresh)


func refresh() -> void:
	if not visible:
		return
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var kept: Dictionary[String, bool] = {}
	for path in saved_paths():
		var result := SaveFile.read(path)
		if result.data.is_empty() or fits(result.data):
			_list.add_child(_create_row(path, result))
		else:
			kept[str(result.data.info.town_id)] = true
	if _list.get_child_count() == 0:
		var label := Kit.label("ยังไม่มีเมืองที่บันทึกไว้", 15, Kit.SOFT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(label)
	if not kept.is_empty():
		var note := Kit.label("%s %d เมืองยังเก็บไว้ครบ" % ["เมืองจากเกมเต็ม" if SimpleTown.is_chosen else "เมืองที่มีแค่บ้านกับทาง", kept.size()], 14, Kit.SOFT)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_list.add_child(note)
	# หน้าต่างสูงเท่าที่มีจริง ยาวเกินค่อยเลื่อน
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, LIST_HEIGHT)
	reset_size()


func _create_row(path: String, result: SaveFile.Result) -> Button:
	var button := Kit.button("", null, load_requested.emit.bind(path))
	button.theme_type_variation = &"CellButton"
	button.custom_minimum_size.y = 46.0
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12.0
	row.offset_right = -14.0
	row.add_theme_constant_override(&"separation", 8)
	button.add_child(row)
	if result.data.is_empty():
		row.add_child(Kit.image(Kit.glyph(&"alert"), 26.0))
		row.add_child(Kit.label("%s (%s)" % ["บันทึกจากเกมคนละรุ่น เปิดไม่ได้" if result.status == SaveFile.Status.OTHER_VERSION else "ไฟล์เสีย เปิดไม่ได้", path.get_file()], 14, Kit.BAD))
	else:
		var info: Dictionary = result.data.info
		var is_auto := AUTO_MARK in path
		row.add_child(Kit.image(Kit.picture(GoalPanel.ERA_PICTURES[clampi(result.data.sim.get("town", {}).get("era", 0), 0, Eras.LAST)]), 38.0))
		var when := Kit.label(info.saved_at, 15)
		when.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(when)
		row.add_child(Kit.image(Kit.picture(&"people"), 28.0))
		row.add_child(Kit.label(str(info.population), 15))
		row.add_child(Kit.image(Kit.glyph(&"time"), 18.0))
		row.add_child(Kit.label("%d:%02d ชม." % [int(info.minutes) / 60, int(info.minutes) % 60], 14, Kit.SOFT))
		var kind := Kit.label("อัตโนมัติ" if is_auto else "บันทึกเอง", 13, Kit.SOFT if is_auto else Kit.GOOD)
		kind.custom_minimum_size.x = 74.0
		kind.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(kind)
		button.tooltip_text = "โหลดเมืองนี้%s" % (" (จากฉบับสำรอง)" if result.status == SaveFile.Status.FROM_BACKUP else "")
	for part: Control in [row] + row.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button
