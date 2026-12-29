class_name ExodusPanel
extends PanelContainer
## พาคนที่เหลือไปตั้งเมืองใหม่: ใครไปบ้าง ขนอะไรไปได้ และปุ่มออกเดินทาง

signal departed

const WIDTH := 440.0

var _sim: Simulation
var _text := Kit.label("", 14)
var _goods := HBoxContainer.new()
var _numbers := HBoxContainer.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	column.add_child(Kit.header("อพยพไปตั้งเมืองใหม่", hide, "ปิด", Kit.picture(&"card_wagon"), Kit.LINE_BROWN))
	_text.custom_minimum_size.x = WIDTH
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	for row: HBoxContainer in [_numbers, _goods]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override(&"separation", 8)
		column.add_child(row)
	var note := Kit.label("เมืองนี้บันทึกไว้ให้ กลับมาเปิดเล่นต่อได้", 12, Kit.SOFT)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override(&"separation", 8)
	column.add_child(buttons)
	buttons.add_child(Kit.button("อยู่ที่นี่ต่อ", Kit.glyph(&"home"), hide, 16))
	buttons.add_child(Kit.button("ออกเดินทาง", Kit.glyph(&"flag_red"), func() -> void:
		hide()
		departed.emit(), 16))
	for button: Button in buttons.get_children():
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 40.0


func open() -> void:
	var people := _sim.exodus.survivors()
	if people.is_empty():
		_text.text = "ไม่เหลือใครที่นี่แล้ว แต่คนเดินทางที่ได้ยินเรื่องของเมืองนี้พร้อมจะเริ่มใหม่ในที่ใหม่"
	else:
		var names := people.slice(0, 6).map(func(who: Villager) -> String: return who.name)
		_text.text = "%s%s\nจะออกเดินทางด้วยกัน ความทรงจำ เพื่อน และฝีมือไปด้วยทั้งหมด" % [", ".join(names), " และอีก %d คน" % (people.size() - 6) if people.size() > 6 else ""]
	for row: HBoxContainer in [_numbers, _goods]:
		for child in row.get_children():
			row.remove_child(child)
			child.queue_free()
	_add(_numbers, Kit.picture(&"people"), str(people.size()), "คนที่ไปด้วยกัน")
	_add(_numbers, Kit.picture(&"coin"), str(_sim.exodus.coins_kept()), "เหรียญที่ขนไปได้")
	var goods := _sim.exodus.load_of(people.size())
	for kind in goods:
		_add(_goods, Kit.picture(Kit.GOODS[kind]), str(goods[kind]), Goods.NAMES[kind])
	show()
	# ป้ายหลายบรรทัดรู้ความสูงหลังจัดหน้าแล้วหนึ่งเฟรม
	await get_tree().process_frame
	reset_size()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)


static func _add(row: HBoxContainer, picture: Texture2D, text: String, hint: String) -> void:
	var icon := Kit.image(picture, 30.0)
	icon.tooltip_text = hint
	row.add_child(icon)
	row.add_child(Kit.label(text, 15))
