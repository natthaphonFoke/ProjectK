class_name DuelPanel
extends PanelContainer
## คำท้าดวล: เห็นหน้าผู้ท้า ประวัติที่เคยเจอกัน เลือกตัวแทนกับท่า แล้วรับหรือขอผ่าน ระหว่างดวลเหลือแถบแรงของสองฝ่าย

signal look_requested(cell: Vector2i)

const WIDTH := 486.0
const TOP := 104.0
const FACE := 58.0
## ตอนคำนับ แถบประกาศผลขึ้นที่เดียวกัน หน้านี้จึงหลบให้
const SHOWN: Array[Duels.State] = [Duels.State.ASKING, Duels.State.GATHERING, Duels.State.FIGHTING]
const SMALL_FACE := 50.0
const REFRESH_SECONDS := 0.2
const STANCES: Array[StringName] = [&"stance_press", &"stance_guard", &"stance_feint"]

var _sim: Simulation
var _face := Kit.portrait(null, FACE)
var _head: Control
var _name: Label
var _about := Kit.label("", 13, Color(1, 1, 1, 0.88))
var _time := Kit.bar(&"brass", 5.0)
var _words := Kit.label("", 15)
var _people := HBoxContainer.new()
var _clue := Kit.label("", 13, Kit.SOFT)
var _ways: Array[Button] = []
var _stakes := Kit.label("", 13)
var _accept: Button
var _asking := VBoxContainer.new()
var _fighting := HBoxContainer.new()
var _sides: Array[Dictionary] = []
var _note := Kit.label("", 13, Kit.SOFT)
var _champion := 0
var _stance := Bout.Stance.PRESS
var _is_asked := false
## ปิดไว้ก่อนได้ คลิกผู้ท้าแล้วเปิดใหม่
var _is_folded := false
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	offset_top = TOP
	offset_bottom = TOP
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var look := Kit.round_button(&"look", "ไปดูที่ลานดวล", func() -> void: look_requested.emit(_sim.duels.ring), 26.0)
	_head = Kit.header("", _fold, "ไว้ก่อน คลิกที่ผู้ท้าเพื่อเปิดใหม่", null, Kit.LINE_RED, [look] as Array[Control])
	var top := _head.get_child(0)
	_name = _head.find_child("Title", true, false)
	top.add_child(Kit.face_crest(_face, FACE))
	top.move_child(top.get_child(-1), 0)
	top.add_child(_about)
	top.move_child(_about, _name.get_index() + 1)
	column.add_child(_head)
	_time.max_value = Duels.PATIENCE
	_time.tooltip_text = "เวลาที่รอคำตอบ"
	column.add_child(_time)
	_asking.add_theme_constant_override(&"separation", 0)
	column.add_child(_asking)
	_build_question()
	_build_fight(column)
	sim.duels.came.connect(func(_rival: Rival) -> void:
		_is_folded = false
		_fill())
	sim.duels.accepted.connect(func(_who: Villager, _rival: Rival) -> void: _fill())
	sim.duels.left.connect(func(_rival: Rival) -> void: hide())
	_fill()


## เปิดใหม่หลังพับไว้ คืน false ถ้าตอนนี้ไม่มีอะไรให้ตอบ
func open() -> bool:
	_is_folded = false
	_fill()
	return visible


func _fold() -> void:
	_is_folded = true
	hide()


func _build_question() -> void:
	var words := MarginContainer.new()
	words.add_theme_constant_override(&"margin_top", 9)
	words.add_theme_constant_override(&"margin_bottom", 9)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size.x = WIDTH
	words.add_child(_words)
	_asking.add_child(words)
	var line := Kit.cell(false)
	_asking.add_child(line)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 5)
	line.add_child(list)
	list.add_child(_heading("ก้าวออกมาขอสู้แทนหมู่บ้าน"))
	_people.add_theme_constant_override(&"separation", 6)
	_people.alignment = BoxContainer.ALIGNMENT_CENTER
	list.add_child(_people)
	var ways := Kit.cell(false)
	_asking.add_child(ways)
	var second := VBoxContainer.new()
	second.add_theme_constant_override(&"separation", 5)
	ways.add_child(second)
	second.add_child(_heading("ให้สู้แบบไหน"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	second.add_child(row)
	var group := ButtonGroup.new()
	for stance: Bout.Stance in Bout.Stance.values():
		var button := Kit.button(Bout.STANCE_NAMES[stance], Kit.glyph(STANCES[stance]), Callable(), 15)
		button.toggle_mode = true
		button.button_group = group
		button.tooltip_text = Bout.STANCE_HINTS[stance]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 40.0
		button.pressed.connect(func() -> void:
			_stance = stance
			_fill_people())
		row.add_child(button)
		_ways.append(button)
	_clue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	second.add_child(_clue)
	var end := Kit.cell(false)
	_asking.add_child(end)
	var last := HBoxContainer.new()
	last.add_theme_constant_override(&"separation", 8)
	end.add_child(last)
	_stakes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stakes.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	last.add_child(_stakes)
	last.add_child(Kit.button("ขอผ่าน", null, func() -> void: _sim.duels.refuse(), 15))
	_accept = Kit.button("รับคำท้า", Kit.glyph(&"swords"), func() -> void:
		var who := _sim.battle.villager(_champion)
		if who:
			_sim.duels.accept(who, _stance), 15)
	last.add_child(_accept)
	for button: Button in [_accept, last.get_child(1)]:
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.custom_minimum_size = Vector2(96.0, 40.0)


func _build_fight(column: VBoxContainer) -> void:
	var box := MarginContainer.new()
	box.add_theme_constant_override(&"margin_top", 9)
	box.add_theme_constant_override(&"margin_bottom", 9)
	column.add_child(box)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 4)
	box.add_child(stack)
	_fighting.add_theme_constant_override(&"separation", 10)
	stack.add_child(_fighting)
	for side in 2:
		var face := Kit.portrait(null, SMALL_FACE)
		var name := Kit.title("", 16)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		var bar := Kit.bar(&"green" if side == 0 else &"red", 12.0)
		bar.max_value = 1.0
		if side == 1:
			bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_theme_constant_override(&"separation", 0)
		words.add_child(name)
		words.add_child(bar)
		var parts: Array[Control] = [face, words]
		if side == 1:
			parts.reverse()
			_fighting.add_child(Kit.image(Kit.glyph(&"swords"), 34.0))
		for part in parts:
			_fighting.add_child(part)
		_sides.append({"face": face, "name": name, "bar": bar})
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(_note)


static func _heading(text: String) -> Label:
	var made := Kit.label(text, 13, Kit.SOFT)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	var duels := _sim.duels
	if _is_folded or duels.state not in SHOWN:
		visible = false
		return
	if duels.state == Duels.State.ASKING:
		_time.value = duels.time_left
		# ตัวแทนอาจเจ็บหรือออกจากเมืองระหว่างรอ
		var who := duels.volunteer()
		if (who.id if who else 0) != _champion:
			_fill_people()
	else:
		_show_fight()


func _fill() -> void:
	var duels := _sim.duels
	visible = not _is_folded and duels.state in SHOWN
	if not visible:
		return
	var rival := duels.guest
	_is_asked = duels.state == Duels.State.ASKING
	_asking.visible = _is_asked
	# ระหว่างดวลเหลือแถบเตี้ยๆ จะได้ไม่บังลาน
	_head.visible = _is_asked
	_time.visible = _is_asked
	_fighting.get_parent().get_parent().visible = not _is_asked
	_face.texture = Portraits.of(rival.who)
	_name.text = rival.title()
	_about.text = "%s ระดับ %d  %s" % [Heroes.NAMES[rival.who.hero], Heroes.level_of(rival.who), Region.NAMES[rival.place]]
	if _is_asked:
		_words.text = greeting(rival, duels.ease < 0.93)
		_stance = Duels.answer_to(duels.known_stance())
		_ways[_stance].set_pressed_no_signal(true)
		_clue.text = _clue_text()
		_stakes.text = _stakes_text()
		_champion = 0
		_fill_people()
	else:
		_show_fight()
	_until_refresh = 0.0
	reset_size.call_deferred()


## คำทักทายเปลี่ยนตามที่เคยเจอกัน
static func greeting(rival: Rival, is_easing: bool) -> String:
	var text := "“ได้ยินว่าเมืองนี้มีคนเก่ง ข้าเดินมาจาก%sเพื่อขอลองฝีมือสักยก สู้จนกว่าจะมีคนยอมแพ้ ไม่เอาถึงตาย”" % Region.NAMES[rival.place]
	if not rival.last.is_empty():
		text = "“คราวก่อนข้าชนะ %s มาได้ วันนี้มีใครกล้ารับมืออีกไหม”" % rival.last.name if rival.last.won \
			else "“คราวก่อนข้าแพ้ %s กลับไปฝึกมาใหม่แล้ว วันนี้ขอแก้มือ”" % rival.last.name
	if is_easing:
		text += "\nเห็นว่าเมืองยังเล็ก จึงจะออมมือให้"
	if rival.won + rival.lost > 0:
		text += "\nเจอกันแล้ว %d ครั้ง เมืองเราชนะ %d" % [rival.won + rival.lost, rival.lost]
	return text


func _clue_text() -> String:
	var known := _sim.duels.known_stance()
	if known == -1:
		return "ยังไม่มีใครรู้ทางของเขา ถ้ามีหอกิลด์จะสืบมาให้ก่อน"
	return "%sจะ%s ลอง%sดู" % ["กิลด์สืบมาว่าเขา" if _sim.duels.is_scouted() else "ครั้งก่อนเขา%s ครั้งนี้อาจ" % Bout.STANCE_NAMES[known], Bout.STANCE_NAMES[known], Bout.STANCE_NAMES[Duels.answer_to(known)]]


func _stakes_text() -> String:
	var stake := _sim.duels.stake
	var share := roundi(stake * Duels.CHAMPION_SHARE)
	var text := "ชนะ เมืองได้ %d ตัวแทนได้ %d เหรียญ" % [stake - share, share]
	if _sim.duels.is_scouted():
		text += "\nสมาชิกกิลด์ได้เพิ่มอีก %d" % roundi(stake * Duels.GUILD_SHARE)
	return text + "\nแพ้ เมืองเสีย %d เหรียญ" % _sim.duels.loss()


func _fill_people() -> void:
	for child in _people.get_children():
		_people.remove_child(child)
		child.queue_free()
	var first := _sim.duels.volunteer()
	# ใส่ทีละคน เพราะ [first] if ... else [] ได้รายการที่ไม่มีชนิด เกมหยุดทันที
	var people: Array[Villager] = []
	if first:
		people.append(first)
	var odds: Dictionary[int, float] = {}
	for who in people:
		odds[who.id] = _sim.duels.chance_of(who, _stance)
	if not odds.has(_champion):
		_champion = 0
		for who in people:
			if _champion == 0 or odds[who.id] > odds[_champion]:
				_champion = who.id
	_accept.disabled = _champion == 0
	var group := ButtonGroup.new()
	for who in people:
		_people.add_child(_card(who, odds[who.id], group))


func _card(who: Villager, odds: float, group: ButtonGroup) -> Button:
	var card := Kit.button("", null, func() -> void: _champion = who.id)
	card.toggle_mode = true
	card.button_group = group
	card.set_pressed_no_signal(who.id == _champion)
	card.custom_minimum_size = Vector2(88.0, 118.0)
	card.tooltip_text = "%s\nแรง %d ไว %d อึด %d  %s" % [Heroes.HINTS[who.hero] if Heroes.is_hero(who) else "สมาชิกกิลด์",
		int(who.strength), int(who.agility), int(who.vigor), Fitness.GEAR_NAMES[who.gear]]
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override(&"separation", -2)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)
	var face := Kit.portrait(who, SMALL_FACE)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(face)
	var name := Kit.title(who.name, 14)
	stack.add_child(name)
	stack.add_child(_heading("%s %d" % [Heroes.NAMES[who.hero], Heroes.level_of(who)] if Heroes.is_hero(who) else "สมาชิกกิลด์"))
	(stack.get_child(-1) as Label).add_theme_font_size_override(&"font_size", 11)
	var chance := Kit.title(odds_text(odds), 13)
	Kit.tint(chance, Kit.GOOD if odds >= 0.55 else Kit.WARN if odds >= 0.35 else Kit.BAD)
	stack.add_child(chance)
	return card


## บอกเป็นคำกับตัวเลขกลมๆ เพราะเป็นแค่การคาด
static func odds_text(odds: float) -> String:
	return "ชนะราว %d%%" % clampi(roundi(odds * 20.0) * 5, 5, 95)


func _show_fight() -> void:
	var duels := _sim.duels
	var who := _sim.battle.villager(duels.champion)
	if who == null or duels.guest == null:
		return
	var people: Array[Villager] = [who, duels.guest.who]
	for side in 2:
		var part := _sides[side]
		(part.face as TextureRect).texture = Portraits.of(people[side])
		(part.name as Label).text = people[side].name
		(part.bar as ProgressBar).value = duels.bout.health[side] if duels.bout else people[side].health
	_note.text = "ชาวเมืองกำลังมามุงดู" if duels.state == Duels.State.GATHERING else "%s สู้แบบ%s" % [who.name, Bout.STANCE_NAMES[duels.stance]]
