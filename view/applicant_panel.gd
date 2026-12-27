class_name ApplicantPanel
extends PanelContainer
## ถามผู้เล่นว่าจะรับคนที่มาขออยู่หรือไม่ เห็นหน้า ทักษะ และนิสัย

const FACE := 64.0

var _sim: Simulation
var _shown: Migration.Applicant
var _face := Kit.portrait(null, FACE)
var _name := Kit.label("", 18, Kit.TITLE)
var _skills := HBoxContainer.new()
var _traits := HBoxContainer.new()
var _time := Kit.bar(&"brass", 9.0)


func setup(sim: Simulation) -> void:
	_sim = sim
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	row.add_child(_face)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	row.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 10)
	column.add_child(top)
	top.add_child(_name)
	top.add_child(_skills)
	column.add_child(_traits)
	_time.max_value = Migration.PATIENCE
	column.add_child(_time)
	_time.tooltip_text = "เวลาที่รอคำตอบ"
	row.add_child(Kit.round_button(&"check", "รับเข้าเมือง", sim.accept_applicant, 46.0))
	row.add_child(Kit.round_button(&"close", "ปฏิเสธ", sim.migration.refuse, 38.0))


func _process(_delta: float) -> void:
	var person := _sim.migration.applicant
	visible = person != null
	if person == null:
		_shown = null
		return
	if person != _shown:
		_shown = person
		var guest := Villager.new()
		guest.id = _sim.next_villager_id()
		guest.hero = person.hero
		guest.practice = person.practice
		_face.texture = Portraits.of(guest)
		_name.text = person.name
		_name.tooltip_text = "ฮีโร่พเนจร %s\n%s" % [Heroes.NAMES[person.hero], Heroes.HINTS[person.hero]] if person.hero != -1 else "ขอย้ายเข้ามาอยู่"
		_name.mouse_filter = Control.MOUSE_FILTER_PASS
		_fill_skills(person)
		fill_traits(_traits, person.traits)
		if person.hero != -1:
			_skills.add_child(Kit.image(Kit.glyph(&"star"), 20.0))
			_skills.add_child(Kit.label(Heroes.NAMES[person.hero], 15, Kit.TITLE))
		reset_size()
	_time.value = person.patience


func _fill_skills(person: Migration.Applicant) -> void:
	_clear(_skills)
	for skill in person.practice:
		var icon := Kit.image(Kit.picture(Kit.SKILLS[skill]), 26.0)
		icon.tooltip_text = "%s ระดับ %d" % [Skills.NAMES[skill], Skills.level_for(person.practice[skill])]
		_skills.add_child(icon)
		_skills.add_child(Kit.label(str(Skills.level_for(person.practice[skill])), 15))


## นิสัยแต่ละข้อเป็นป้ายเล็ก ชี้เพื่ออ่านผล
static func fill_traits(row: Container, traits: Array[int]) -> void:
	_clear(row)
	for kind in traits:
		var only: Array[int] = [kind]
		var chip := PanelContainer.new()
		chip.theme_type_variation = &"NotePanel"
		chip.tooltip_text = Traits.hint(only)
		chip.add_child(Kit.label(Traits.text(only), 13, Kit.SOFT))
		row.add_child(chip)


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
