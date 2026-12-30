class_name VictoryPanel
extends PanelContainer
## สรุปเมืองเมื่อปราสาทเสร็จ แล้วเล่นต่อได้ไม่จำกัด

var _numbers := GridContainer.new()
var _text := Kit.label("", 14)


func setup(sim: Simulation) -> void:
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	column.custom_minimum_size.x = 440.0
	add_child(column)
	var head := Kit.band(Kit.LINE_BLUE, Kit.WINDOW_ACROSS, Kit.WINDOW_DOWN, Kit.WINDOW_ROUND)
	column.add_child(head)
	var top := VBoxContainer.new()
	top.add_theme_constant_override(&"separation", -4)
	head.add_child(top)
	# ปราสาทตั้งพ้นขอบบนของป้าย
	var spot := Control.new()
	spot.custom_minimum_size.y = 84.0
	top.add_child(spot)
	var castle := Kit.image(Kit.picture(&"scene_castle"), 0.0)
	castle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	castle.offset_left = -98.0
	castle.offset_right = 98.0
	castle.offset_top = -172.0
	castle.offset_bottom = 6.0
	spot.add_child(castle)
	var name := Kit.title("ปราสาทของนครเสร็จแล้ว!", 27)
	name.add_theme_color_override(&"font_color", Color.WHITE)
	top.add_child(name)
	_numbers.columns = 4
	_numbers.add_theme_constant_override(&"h_separation", 0)
	column.add_child(_numbers)
	column.add_child(Kit.divider(0.0, true))
	var words := MarginContainer.new()
	words.add_theme_constant_override(&"margin_top", 10)
	words.add_theme_constant_override(&"margin_bottom", 10)
	column.add_child(words)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(_text)
	var button := Kit.button("เล่นต่อ", Kit.glyph(&"play"), hide, 17)
	button.custom_minimum_size = Vector2(180.0, 38.0)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(button)
	sim.eras.won.connect(func() -> void:
		_fill(sim)
		show()
		reset_size.call_deferred())


func _fill(sim: Simulation) -> void:
	var people := sim.residents()
	var friends := 0
	for who in people:
		friends += sim.bonds.friends_of(who).size()
	for child in _numbers.get_children():
		_numbers.remove_child(child)
		child.queue_free()
	for fact: Array in [[Kit.picture(&"people"), people.size(), "ชาวเมือง"], [Kit.glyph(&"heart"), friends / 2, "คู่เพื่อน"],
			[Kit.glyph(&"star"), sim.heroes.count(), "ฮีโร่"], [Kit.picture(&"tile_homes"), sim.town.homes_of_tier(1), "บ้านงาม"]]:
		var cell := Kit.cell(_numbers.get_child_count() < 3, false)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_numbers.add_child(cell)
		var facts := VBoxContainer.new()
		facts.add_theme_constant_override(&"separation", -3)
		cell.add_child(facts)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override(&"separation", 5)
		facts.add_child(line)
		line.add_child(Kit.image(fact[0], 30.0))
		line.add_child(Kit.title(str(fact[1]), 24))
		var word := Kit.label(fact[2], 11, Kit.SOFT)
		word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		facts.add_child(word)
	_text.text = summary(sim)


static func summary(sim: Simulation) -> String:
	var fallen := sim.chronicle.entries.filter(func(entry: Dictionary) -> bool:
		return entry.kind in [Chronicle.Kind.STARVED, Chronicle.Kind.DIED_ILL, Chronicle.Kind.KILLED, Chronicle.Kind.LOST_FAR])
	return "\n".join([
		"จากคนสิบคนในทุ่งหญ้า สู่นครที่มีชาวเมือง %d คน ใน %d วัน" % [sim.residents().size(), sim.eras.won_day],
		"ทุกคนอยู่กันครบ ไม่มีใครต้องจากไป" if fallen.is_empty() else "เราจะไม่ลืมผู้ที่จากไป %d คน" % fallen.size(),
		"ทั้งเมืองกำลังเตรียมงานฉลองที่ลานกลางเมือง",
	])
