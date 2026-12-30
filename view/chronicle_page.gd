class_name ChroniclePage
extends VBoxContainer
## หน้าพงศาวดาร: ศึกใหญ่เป็นตั๋วมีหน้ายอดนักสู้ เรื่องอื่นเป็นบรรทัดใต้วันของมัน ภัยเล็กซ่อนไว้จนกว่าจะขอดู

signal person_chosen(villager: Villager)

const FACE := 46.0
const CHAMPION_WIDTH := 150.0
const SHORT := 13
## ตราและสีของแต่ละเรื่อง ไม่อยู่ในนี้คือเรื่องธรรมดา
const MARKS: Dictionary[Chronicle.Kind, Array] = {
	Chronicle.Kind.FOUNDED: [&"flag", Kit.TITLE], Chronicle.Kind.EXODUS: [&"flag", Kit.TITLE], Chronicle.Kind.ERA: [&"tower", Kit.BLUE],
	Chronicle.Kind.CASTLE: [&"tower", Kit.BLUE], Chronicle.Kind.HERO: [&"star", Kit.TITLE], Chronicle.Kind.WANDERER: [&"star", Kit.TITLE],
	Chronicle.Kind.CONQUERED: [&"swords", Kit.GOOD], Chronicle.Kind.SIEGE: [&"swords", Kit.GOOD], Chronicle.Kind.SAVED: [&"heart", Kit.GOOD],
	Chronicle.Kind.STARVED: [&"heart", Kit.BAD], Chronicle.Kind.KILLED: [&"heart", Kit.BAD], Chronicle.Kind.LOST_FAR: [&"heart", Kit.BAD],
	Chronicle.Kind.DIED_ILL: [&"heart", Kit.BAD], Chronicle.Kind.FIRE: [&"alert", Kit.BAD], Chronicle.Kind.FESTIVAL: [&"festival", Kit.INK],
	Chronicle.Kind.DUEL: [&"swords", Kit.TITLE], Chronicle.Kind.DISCOVERY: [&"potion_heal", Kit.TITLE], Chronicle.Kind.SHOP: [&"hammer", Kit.INK], Chronicle.Kind.STORY: [&"letter", Kit.INK], Chronicle.Kind.HELPED_TOWN: [&"sack", Kit.INK],
	Chronicle.Kind.ARRIVED: [&"people", Kit.SOFT], Chronicle.Kind.MOVED_OUT: [&"leave", Kit.SOFT]}

var _sim: Simulation
var _small := CheckButton.new()
var _list := VBoxContainer.new()
var _is_stale := true


func setup(sim: Simulation) -> void:
	_sim = sim
	add_theme_constant_override(&"separation", 4)
	_small.text = "แสดงภัยเล็กๆ ด้วย"
	_small.focus_mode = Control.FOCUS_NONE
	_small.add_theme_font_size_override(&"font_size", SHORT)
	_small.size_flags_horizontal = Control.SIZE_SHRINK_END
	_small.toggled.connect(func(_on: bool) -> void: _fill())
	add_child(_small)
	_list.add_theme_constant_override(&"separation", 5)
	add_child(_list)
	sim.chronicle.added.connect(func(_entry: Dictionary) -> void:
		_is_stale = true
		_refresh.call_deferred())
	visibility_changed.connect(_refresh)


## เขียนใหม่เฉพาะตอนเปิดดูอยู่
func _refresh() -> void:
	if _is_stale and is_visible_in_tree():
		_fill()


func _fill() -> void:
	_is_stale = false
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	var day := ""
	for page in _sim.chronicle.pages(_small.button_pressed):
		if page.day != day:
			day = page.day
			var head := Kit.label(day, 14, Kit.TITLE)
			_list.add_child(head)
		_list.add_child(_line(page) if not page.entry.has("story") else _duel(page.entry) if page.entry.kind == Chronicle.Kind.DUEL else _battle(page.entry.story))


func _line(page: Dictionary) -> Control:
	var mark: Array = MARKS.get(page.entry.kind, [&"swords", Kit.SOFT])
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var gap := Control.new()
	gap.custom_minimum_size.x = 6.0
	row.add_child(gap)
	row.add_child(Kit.image(Kit.glyph(mark[0]), 18.0))
	var words := Kit.label(page.text, 14, mark[1])
	_wrap(words)
	row.add_child(words)
	return row


## ตั๋วของการดวล ซ้ายหน้าผู้ท้า ขวาตัวแทนของเมือง
func _duel(entry: Dictionary) -> Control:
	var story: Dictionary = entry.story
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var rival: Rival = _sim.duels.rivals.get(story.place)
	row.add_child(Kit.portrait(rival.who, FACE) if rival else Kit.image(Kit.glyph(&"swords"), FACE * 0.8))
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var name := Kit.title("%s ท้าดวล" % story.rival, 18)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Kit.tint(name, Kit.GOOD if story.won else Kit.WARN)
	words.add_child(name)
	var body := Kit.label(Duels.story_of(story), SHORT)
	_wrap(body)
	words.add_child(body)
	row.add_child(_person(story.champion, "ชนะดวล" if story.won else "ตัวแทนของเมือง", Bout.STANCE_NAMES[story.stance]))
	return card


## ตั๋วของศึกใหญ่ ซ้ายหน้าศัตรู กลางเรื่องราว ขวายอดนักสู้
func _battle(story: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = &"CardPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
	var foe := Kit.portrait(null, FACE)
	foe.texture = Portraits.of_foe(story.foes.keys()[0])
	row.add_child(foe)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var name := Kit.title(Sagas.title(story), 18)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Kit.tint(name, Kit.GOOD if story.won else Kit.BAD)
	words.add_child(name)
	var body := Kit.label(Sagas.body(story), SHORT)
	_wrap(body)
	words.add_child(body)
	if story.has("champion"):
		row.add_child(_champion(story))
	return card


func _champion(story: Dictionary) -> Control:
	return _person(story.champion, "ยอดนักสู้", Sagas.feat(story))


## หน้าคนที่กดไปดูประวัติได้ กับคำสั้นๆ ข้างๆ
func _person(about: Dictionary, role: String, note: String) -> Control:
	var box := HBoxContainer.new()
	box.custom_minimum_size.x = CHAMPION_WIDTH
	box.add_theme_constant_override(&"separation", 6)
	var who := _find(about)
	if who:
		var face := Kit.portrait(who, FACE)
		face.mouse_filter = Control.MOUSE_FILTER_STOP
		face.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		face.tooltip_text = "ดู %s" % who.name
		face.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				person_chosen.emit(who))
		box.add_child(face)
	else:
		box.add_child(Kit.image(Kit.glyph(&"star"), FACE * 0.7))
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -2)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(words)
	words.add_child(Kit.label(role, 11, Kit.SOFT))
	words.add_child(Kit.label(about.name, 15, Kit.TITLE))
	words.add_child(Kit.label(note, 11, Kit.SOFT))
	return box


## คนที่จากไปแล้วไม่มีหน้าให้ดู
func _find(champion: Dictionary) -> Villager:
	for who in _sim.residents():
		if who.id == champion.id and who.name == champion.name:
			return who
	return null


static func _wrap(label: Label) -> void:
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
