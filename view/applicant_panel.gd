class_name ApplicantPanel
extends VBoxContainer
## มุมซ้ายบนใต้นาฬิกา: ตั๋วเล็กของคนที่มาขออยู่ และตั๋วคนใหม่ที่รับเข้ามาแล้วแต่ยังไม่ได้ดู
## ชี้เมาส์เพื่ออ่านนิสัยกับความถนัด กดตั๋วคนใหม่เพื่อเปิดรายชื่อ

signal person_chosen(villager: Villager)
signal auto_changed(on: bool)

const FACE := 40.0
const WIDTH := 262.0

var _sim: Simulation
var _shown: Migration.Applicant
var _ask := PanelContainer.new()
var _face := Kit.portrait(null, FACE)
var _name := Kit.title("", 15)
var _skills := HBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)
var _news := PanelContainer.new()
var _news_text := Kit.title("", 15)
var _news_faces := HBoxContainer.new()
var _list := VBoxContainer.new()
var _open: Button
var _drawn := 0
var _autos: Array[CheckButton] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	_build_ask()
	_build_news()
	sim.migration.newcomers_changed.connect(func() -> void: _drawn = 0)


static func _pad(panel: PanelContainer) -> VBoxContainer:
	panel.theme_type_variation = &"TicketPanel"
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var pad := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		pad.add_theme_constant_override(side, 6)
	panel.add_child(pad)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH - 12.0
	column.add_theme_constant_override(&"separation", 4)
	pad.add_child(column)
	return column


func _build_ask() -> void:
	var column := _pad(_ask)
	add_child(_ask)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	row.add_child(_face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	words.add_child(top)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	top.add_child(_name)
	_skills.add_theme_constant_override(&"separation", 1)
	top.add_child(_skills)
	words.add_child(Kit.label("ขอย้ายเข้ามาอยู่", 12, Kit.SOFT))
	_time.max_value = Migration.PATIENCE
	words.add_child(_time)
	row.add_child(Kit.round_button(&"check", "รับเข้าเมือง", _sim.accept_applicant, 34.0))
	row.add_child(Kit.round_button(&"close", "ไม่รับ", _sim.migration.refuse, 28.0))
	column.add_child(_auto_switch())
	_ask.hide()


func _build_news() -> void:
	var column := _pad(_news)
	add_child(_news)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	row.add_child(Kit.image(Kit.glyph(&"welcome"), 30.0))
	_news_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_news_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_news_text)
	_news_faces.add_theme_constant_override(&"separation", -6)
	row.add_child(_news_faces)
	_open = Kit.round_button(&"look", "ดูว่าใครเข้ามาบ้าง", Callable(), 28.0)
	_open.toggle_mode = true
	_open.toggled.connect(func(on: bool) -> void:
		_drawn = 0
		if not on:
			_sim.migration.greet_all())
	row.add_child(_open)
	_list.add_theme_constant_override(&"separation", 2)
	column.add_child(_list)
	_news.hide()


## สวิตช์รับคนเอง อันเดียวกับปุ่มในแถบโหมด
func _auto_switch() -> CheckButton:
	var auto := CheckButton.new()
	auto.text = "รับทุกคนเอง ไม่ต้องถาม"
	auto.focus_mode = Control.FOCUS_NONE
	auto.add_theme_font_size_override(&"font_size", 12)
	auto.set_pressed_no_signal(_sim.migration.auto_accept)
	auto.tooltip_text = "คนใหม่จะมาเมื่อมีที่อยู่และอาหารพอเท่านั้น\nรับใครเข้ามาแล้วจะแจ้งไว้ตรงนี้"
	auto.toggled.connect(auto_changed.emit)
	_autos.append(auto)
	return auto


## ปรับสวิตช์ทุกอันให้ตรงกัน
func show_auto(on: bool) -> void:
	_autos = _autos.filter(is_instance_valid)
	for auto in _autos:
		auto.set_pressed_no_signal(on)


func _process(_delta: float) -> void:
	_show_applicant()
	_show_news()
	visible = _ask.visible or _news.visible


func _show_applicant() -> void:
	var person := _sim.migration.applicant
	_ask.visible = person != null and not _sim.migration.auto_accept
	if person == null:
		_shown = null
		return
	if person != _shown:
		_shown = person
		var guest := Villager.new()
		guest.id = _sim.next_villager_id()
		guest.name = person.name
		guest.hero = person.hero
		guest.practice = person.practice
		guest.traits = person.traits
		Minds.give(guest)
		_face.texture = Portraits.of(guest)
		_name.text = person.name
		_clear(_skills)
		_add_skill(_skills, guest, 20.0)
		_ask.tooltip_text = about(guest)
	_time.value = person.patience


func _show_news() -> void:
	var people: Array[Villager] = []
	for id in _sim.migration.newcomers:
		var who := _sim.battle.villager(id)
		if who:
			people.append(who)
	_news.visible = not people.is_empty()
	if people.is_empty():
		_open.set_pressed_no_signal(false)
		return
	var now := hash([people.map(func(who: Villager) -> int: return who.id), _open.button_pressed])
	if now == _drawn:
		return
	_drawn = now
	_news_text.text = "คนใหม่ %d คน" % people.size()
	_clear(_news_faces)
	_clear(_list)
	_news_faces.visible = not _open.button_pressed
	_list.visible = _open.button_pressed
	if not _open.button_pressed:
		for who in people.slice(-3):
			var face := Kit.portrait(who, 30.0)
			face.tooltip_text = about(who)
			face.mouse_filter = Control.MOUSE_FILTER_STOP
			_news_faces.add_child(face)
		return
	for who in people:
		_list.add_child(_row(who))
	var auto := _auto_switch()
	_list.add_child(auto)


func _row(who: Villager) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"CellButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 40.0
	button.tooltip_text = about(who) + "\nกดเพื่อไปหา"
	button.pressed.connect(person_chosen.emit.bind(who))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_right = -8.0
	row.add_theme_constant_override(&"separation", 6)
	button.add_child(row)
	var face := Kit.portrait(who, 34.0)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(face)
	var name := Kit.title(who.name, 14)
	row.add_child(name)
	var traits := Kit.label(Traits.text(who.traits), 12, Kit.SOFT)
	traits.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	traits.clip_text = true
	traits.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(traits)
	_add_skill(row, who, 22.0)
	for part: Control in button.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


static func _add_skill(row: Container, who: Villager, size: float) -> void:
	if Heroes.is_hero(who):
		row.add_child(Kit.image(Kit.glyph(&"star"), size))
	var best := who.best_skill()
	if best != -1:
		row.add_child(Kit.image(Kit.picture(Kit.SKILLS[best]), size))
		row.add_child(Kit.label(str(who.skill_level(best as Skills.Kind)), 13))


## นิสัย ความถนัด และความฝัน อ่านตอนชี้เมาส์
static func about(who: Villager) -> String:
	var lines := PackedStringArray([who.name])
	if Heroes.is_hero(who):
		lines.append("ฮีโร่พเนจร %s" % Heroes.NAMES[who.hero])
	for skill in who.practice:
		lines.append("%s ระดับ %d" % [Skills.NAMES[skill], Skills.level_for(who.practice[skill])])
	lines.append(Traits.hint(who.traits))
	lines.append("%s  %s" % [Minds.TALENT_NAMES[who.talent], Minds.DREAM_NAMES[who.dream]])
	return "\n".join(lines)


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
