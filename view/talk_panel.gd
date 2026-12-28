class_name TalkPanel
extends PanelContainer
## คุยกับชาวบ้านหนึ่งคน: หน้า คำที่พูด คำถามสี่ข้อ และให้กำลังใจวันละครั้ง คำตอบมาจาก Talks

signal closed
## ขอดูประวัติเต็มของคนนี้
signal details_requested(villager: Villager)
signal look_requested(cell: Vector2i)

const FACE := 74.0
const WIDTH := 430.0
## ตัวหนังสือออกมาวินาทีละกี่ตัว เหมือนกำลังพูด
const LETTERS := 55.0

var person: Villager
var _sim: Simulation
var _face := Kit.portrait(null, FACE)
var _name := Kit.title("", 18)
var _role := Kit.label("", 12, Color(1, 1, 1, 0.88))
var _mood := Kit.image(null, 24.0)
var _words := Kit.label("", 17)
var _cheer: Button
var _said := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	hide()
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	var more := Kit.round_button(&"search", "ดูประวัติเต็ม", func() -> void: details_requested.emit(person), 26.0)
	var head := Kit.header("", close, "ปิด", null, Kit.LINE_GREEN, [_mood, more] as Array[Control])
	column.add_child(head)
	var row: HBoxContainer = head.find_child("Title", true, false).get_parent()
	head.find_child("Title", true, false).hide()
	var place := Kit.face_crest(_face, FACE)
	row.add_child(place)
	row.move_child(place, 0)
	_name.add_theme_color_override(&"font_color", Color.WHITE)
	row.add_child(_name)
	row.move_child(_name, 1)
	_role.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_role)
	row.move_child(_role, 2)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.custom_minimum_size = Vector2(WIDTH, 52.0)
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	column.add_child(_words)
	var asks := GridContainer.new()
	asks.columns = 2
	asks.add_theme_constant_override(&"h_separation", 6)
	asks.add_theme_constant_override(&"v_separation", 6)
	column.add_child(asks)
	for topic in Talks.ASKS.size():
		var ask := Kit.button(Talks.ASKS[topic], null, func() -> void: _say(_sim.talks.answer(person, topic as Talks.Topic)), 14)
		ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ask.focus_mode = Control.FOCUS_NONE
		asks.add_child(ask)
	_cheer = Kit.button("ให้กำลังใจ", Kit.glyph(&"heart"), _give_cheer, 15)
	_cheer.focus_mode = Control.FOCUS_NONE
	column.add_child(_cheer)
	for gone: Signal in [sim.villager_died, sim.villager_left]:
		gone.connect(func(who: Villager) -> void:
			if who == person:
				close())


func open(villager: Villager) -> void:
	person = villager
	_face.texture = Portraits.of(villager)
	(_face.material as ShaderMaterial).set_shader_parameter(&"health", villager.health)
	_name.text = villager.name
	var trade := VillagerPanel.trade_name(villager)
	_role.text = trade if trade else "ยังไม่มีงานประจำ"
	_say(_sim.talks.greeting(villager))
	_refresh()
	show()
	reset_size()
	look_requested.emit(Vector2i(villager.position.round()))


func close() -> void:
	person = null
	hide()
	closed.emit()


func _say(words: String) -> void:
	_words.text = "“%s”" % words
	_words.visible_characters = 0
	_said = 0.0
	reset_size.call_deferred()


func _give_cheer() -> void:
	var thanks := _sim.talks.cheer(person)
	if thanks:
		_say(thanks)
	_refresh()


func _refresh() -> void:
	_mood.texture = Kit.mood_picture(person.mood)
	_mood.tooltip_text = Memories.level_name(person.mood)
	_cheer.disabled = not _sim.talks.can_cheer(person)
	_cheer.tooltip_text = "วันนี้ให้กำลังใจไปแล้ว พรุ่งนี้มาใหม่ได้" if _cheer.disabled else "อารมณ์ดีขึ้นราวหนึ่งวันครึ่ง ให้ได้วันละครั้งต่อคน"


func _process(delta: float) -> void:
	if visible and _words.visible_characters >= 0:
		_said += delta * LETTERS
		_words.visible_characters = int(_said) if _said < _words.text.length() else -1
