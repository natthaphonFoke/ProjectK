class_name VictoryPanel
extends PanelContainer
## สรุปเมืองเมื่อปราสาทเสร็จ แล้วเล่นต่อได้ไม่จำกัด

var _numbers := HBoxContainer.new()
var _text := Kit.label("", 16)


func setup(sim: Simulation) -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 12)
	column.custom_minimum_size.x = 460.0
	add_child(column)
	column.add_child(Kit.image(Kit.picture(&"scene_castle"), 150.0))
	column.add_child(Kit.title("ปราสาทของนครเสร็จแล้ว!", 28))
	column.add_child(Kit.divider(240.0))
	_numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	_numbers.add_theme_constant_override(&"separation", 6)
	column.add_child(_numbers)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	var button := Kit.button("เล่นต่อ", Kit.glyph(&"play"), hide, 18)
	button.custom_minimum_size = Vector2(200.0, 42.0)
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
	for fact: Array in [[Kit.picture(&"people"), people.size(), "ชาวเมือง"], [Kit.glyph(&"heart"), friends / 2, "คู่ที่เป็นเพื่อนกัน"],
			[Kit.glyph(&"star"), sim.heroes.count(), "ฮีโร่"], [Kit.picture(&"tile_homes"), sim.town.homes_of_tier(1), "บ้านงามและคฤหาสน์"]]:
		var icon := Kit.image(fact[0], 40.0)
		icon.tooltip_text = fact[2]
		_numbers.add_child(icon)
		var number := Kit.label(str(fact[1]), 22, Kit.TITLE)
		number.custom_minimum_size.x = 46.0
		_numbers.add_child(number)
	_text.text = summary(sim)


static func summary(sim: Simulation) -> String:
	var fallen := sim.chronicle.entries.filter(func(entry: Dictionary) -> bool:
		return entry.kind in [Chronicle.Kind.STARVED, Chronicle.Kind.KILLED, Chronicle.Kind.LOST_FAR])
	return "\n".join([
		"จากคนสิบคนในทุ่งหญ้า สู่นครที่มีชาวเมือง %d คน ใน %d วัน" % [sim.residents().size(), sim.eras.won_day],
		"ทุกคนอยู่กันครบ ไม่มีใครต้องจากไป" if fallen.is_empty() else "เราจะไม่ลืมผู้ที่จากไป %d คน" % fallen.size(),
		"ทั้งเมืองกำลังเตรียมงานฉลองที่ลานกลางเมือง",
	])
