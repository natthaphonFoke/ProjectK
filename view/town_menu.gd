class_name TownMenu
extends PanelContainer
## เมนูของเมือง: เริ่มเมืองใหม่ กลับหน้าแรก หรือออก เกมยังไม่มีระบบบันทึก (เจ้าของสั่งเอาของเดิมออกใน T164) จึงเตือนไว้ในหน้านี้

signal new_town_requested
signal exodus_requested
signal level_chosen(level: Raids.Level)
signal title_requested
signal quit_requested
signal closed

const WARNING := "เกมยังไม่มีระบบบันทึก เริ่มเมืองใหม่หรือออกแล้วเมืองนี้จะหายไป"

var level_picker := LevelPicker.new()


func setup() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	column.add_child(Kit.header("เมืองของฉัน", func() -> void:
		hide()
		closed.emit(), "ปิด", Kit.glyph(&"flag"), Kit.LINE_GREEN))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	row.add_child(Kit.button("เมืองใหม่", Kit.glyph(&"flag"), new_town_requested.emit))
	if not SimpleTown.is_chosen:
		row.add_child(Kit.button("อพยพ", Kit.glyph(&"retreat"), exodus_requested.emit))
	row.add_child(Kit.button("หน้าแรก", Kit.glyph(&"home"), title_requested.emit))
	row.add_child(Kit.button("ออกจากเกม", Kit.glyph(&"leave"), quit_requested.emit))
	level_picker.visible = not SimpleTown.is_chosen
	level_picker.chosen.connect(level_chosen.emit)
	column.add_child(level_picker)
	var note := Kit.label(WARNING, 14, Kit.WARN)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
