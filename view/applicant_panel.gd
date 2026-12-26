class_name ApplicantPanel
extends PanelContainer
## ถามผู้เล่นว่าจะรับคนที่มาขออยู่หรือไม่

var _sim: Simulation
var _text := Label.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	row.add_child(_text)
	_add_button(row, "รับ", sim.accept_applicant)
	_add_button(row, "ปฏิเสธ", sim.migration.refuse)


func _add_button(row: HBoxContainer, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(72, 32)
	button.pressed.connect(action)
	row.add_child(button)


func _process(_delta: float) -> void:
	var person := _sim.migration.applicant
	visible = person != null
	if person == null:
		return
	var skills := PackedStringArray()
	for skill in person.practice:
		skills.append("%s ระดับ %d" % [Skills.NAMES[skill], Skills.level_for(person.practice[skill])])
	var title := "★ ฮีโร่พเนจร %s: " % Heroes.NAMES[person.hero] if person.hero != -1 else ""
	_text.modulate = Color("ffe08a") if title else Color.WHITE
	_text.text = title + "%s (%s, %s) ขอย้ายเข้ามาอยู่  รออีก %d วินาที" % [person.name, ", ".join(skills), Traits.text(person.traits), ceili(person.patience)]
