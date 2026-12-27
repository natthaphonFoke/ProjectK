class_name ApplicantPanel
extends PanelContainer
## ถามผู้เล่นว่าจะรับคนที่มาขออยู่หรือไม่ เห็นหน้า ทักษะ และนิสัย

const FACE := 64.0

var _sim: Simulation
var _shown: Migration.Applicant
var _face := Kit.portrait(null, FACE)
var _name: Label
var _skills := HBoxContainer.new()
var _traits := HBoxContainer.new()
var _mind := HBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var head := Kit.header("", Callable(), "", null, Kit.LINE_GREEN)
	_name = head.find_child("Title", true, false)
	_name.mouse_filter = Control.MOUSE_FILTER_PASS
	head.get_child(0).add_child(Kit.face_crest(_face, FACE))
	head.get_child(0).move_child(head.get_child(0).get_child(-1), 0)
	var small := Kit.label("ขอย้ายเข้ามาอยู่", 13, Color(1, 1, 1, 0.86))
	head.get_child(0).add_child(small)
	column.add_child(head)
	_time.max_value = Migration.PATIENCE
	_time.tooltip_text = "เวลาที่รอคำตอบ"
	column.add_child(_time)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	column.add_child(row)
	var body := Kit.cell(true, false)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 3)
	body.add_child(facts)
	facts.add_child(_skills)
	facts.add_child(_traits)
	facts.add_child(_mind)
	var stub := HBoxContainer.new()
	stub.add_theme_constant_override(&"separation", 6)
	stub.alignment = BoxContainer.ALIGNMENT_CENTER
	stub.custom_minimum_size = Vector2(104.0, 58.0)
	row.add_child(stub)
	stub.add_child(Kit.round_button(&"check", "รับเข้าเมือง", sim.accept_applicant, 44.0))
	stub.add_child(Kit.round_button(&"close", "ปฏิเสธ", sim.migration.refuse, 32.0))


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
		guest.traits = person.traits
		Minds.give(guest)
		_face.texture = Portraits.of(guest)
		_name.text = person.name
		_name.tooltip_text = "ฮีโร่พเนจร %s\n%s" % [Heroes.NAMES[person.hero], Heroes.HINTS[person.hero]] if person.hero != -1 else "ขอย้ายเข้ามาอยู่"
		_fill_skills(person)
		fill_traits(_traits, person.traits)
		_clear(_mind)
		add_mind(_mind, guest)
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


## ฝีมือที่ติดตัวมาและความฝัน (Minds) ต่อจากนิสัย
static func add_mind(row: Container, who: Villager) -> void:
	for chip: Array in [[Minds.TALENT_NAMES[who.talent], "เรียนรู้และทำงาน%s" % ["ช้ากว่าคนอื่น", "ได้ตามปกติ", "เร็วกว่าคนอื่น"][who.talent], Kit.BLUE if who.talent == 2 else Kit.SOFT],
			[Minds.DREAM_NAMES[who.dream], "ความฝัน มีผลต่องานที่เลือกทำเอง", Kit.TITLE]]:
		var made := PanelContainer.new()
		made.theme_type_variation = &"NotePanel"
		made.tooltip_text = chip[1]
		made.add_child(Kit.label(chip[0], 13, chip[2]))
		row.add_child(made)


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
