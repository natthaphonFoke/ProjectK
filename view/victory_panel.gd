class_name VictoryPanel
extends PanelContainer
## สรุปเมืองเมื่อปราสาทเสร็จ แล้วเล่นต่อได้ไม่จำกัด

var _text := Label.new()


func setup(sim: Simulation) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.custom_minimum_size.x = 420.0
	add_child(column)
	var title := Label.new()
	title.text = "ปราสาทของนครเสร็จแล้ว!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override(&"font_size", 28)
	title.add_theme_color_override(&"font_color", Color("ffe08a"))
	column.add_child(title)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	var button := Button.new()
	button.text = "เล่นต่อ"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 42.0
	button.pressed.connect(hide)
	column.add_child(button)
	sim.eras.won.connect(func() -> void:
		_text.text = summary(sim)
		show()
		reset_size.call_deferred())


static func summary(sim: Simulation) -> String:
	var people := sim.residents()
	var fallen := sim.chronicle.entries.filter(func(entry: Dictionary) -> bool:
		return entry.kind in [Chronicle.Kind.STARVED, Chronicle.Kind.KILLED, Chronicle.Kind.LOST_FAR])
	var friends := 0
	for who in people:
		friends += sim.bonds.friends_of(who).size()
	var lines := PackedStringArray([
		"จากคนสิบคนในทุ่งหญ้า สู่นครที่มีชาวเมือง %d คน ใน %d วัน" % [people.size(), sim.eras.won_day],
		"มิตรภาพ %d คู่  ฮีโร่ %d คน  บ้านงามและคฤหาสน์ %d หลัง" % [friends / 2, sim.heroes.count(), sim.town.homes_of_tier(1)],
		"ทุกคนอยู่กันครบ ไม่มีใครต้องจากไป" if fallen.is_empty() else "เราจะไม่ลืมผู้ที่จากไป %d คน" % fallen.size(),
		"ทั้งเมืองกำลังเตรียมงานฉลองที่ลานกลางเมือง",
	])
	return "\n".join(lines)
