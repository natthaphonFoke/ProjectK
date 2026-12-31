class_name RescueCards
extends VBoxContainer
## ใบเล็กใต้แถบเตือนภัย ใบละหนึ่งคู่: ใครกำลังไปช่วยหรือหามใคร และใกล้ถึงบ้านแค่ไหน กดแล้วกล้องตามคู่นั้นไป ถึงบ้านแล้วใบหายเอง

signal chosen(helper: Villager)

const REFRESH_SECONDS := 0.2
const MOST := 3

var _sim: Simulation
var _until_refresh := 0.0
## ทางทั้งหมดตอนเริ่มหาม ตามเลขของคนหาม
var _ways: Dictionary[int, float] = {}
var _cards: Array[Button] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	add_theme_constant_override(&"separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in MOST:
		_cards.append(_create_card())


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_until_refresh = REFRESH_SECONDS
		refresh()


func refresh() -> void:
	var helpers := _sim.battle.helpers()
	var ways: Dictionary[int, float] = {}
	for who in helpers:
		if who.task == Villager.Task.CARRY:
			ways[who.id] = maxf(_ways.get(who.id, 0.0), who.way_left())
	_ways = ways
	visible = not helpers.is_empty()
	for i in MOST:
		_cards[i].visible = i < helpers.size()
		if _cards[i].visible:
			_fill(_cards[i], helpers[i], helpers.size() - MOST if i == MOST - 1 else 0)


## หามมาแล้วกี่ส่วนของทาง
func part_done(helper: Villager) -> float:
	var whole: float = _ways.get(helper.id, 0.0)
	return clampf(1.0 - helper.way_left() / whole, 0.0, 1.0) if whole > 0.0 else 1.0


func _fill(card: Button, helper: Villager, more: int) -> void:
	var hurt := _sim.battle.villager(helper.partner)
	var is_carrying := helper.task == Villager.Task.CARRY
	card.set_meta(&"who", helper)
	(card.find_child("Helper", true, false) as TextureRect).texture = Portraits.of(helper)
	(card.find_child("Hurt", true, false) as TextureRect).texture = Portraits.of(hurt)
	(card.find_child("Words", true, false) as Label).text = "%s%s %s%s" % [helper.name, " หาม" if is_carrying else " กำลังไปช่วย", hurt.name, "  และอีก %d" % more if more > 0 else ""]
	var bar: ProgressBar = card.find_child("Way", true, false)
	bar.value = part_done(helper) if is_carrying else hurt.down_time / _sim.battle.rescue_time()
	Kit.paint_bar(bar, &"green" if is_carrying else &"red")
	card.tooltip_text = "%s\nกดเพื่อตามไปดู" % ("ถึงบ้านแล้ว %d%% ของทาง" % roundi(part_done(helper) * 100.0) if is_carrying else "ต้องไปถึงใน %d วินาที" % ceili(hurt.down_time))


func _create_card() -> Button:
	var card := Button.new()
	card.focus_mode = Control.FOCUS_NONE
	card.custom_minimum_size = Vector2(236.0, 42.0)
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	card.pressed.connect(func() -> void: chosen.emit(card.get_meta(&"who")))
	add_child(card)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 5.0
	row.offset_right = -10.0
	row.add_theme_constant_override(&"separation", 5)
	card.add_child(row)
	for name: String in ["Helper", "Hurt"]:
		var face := Kit.portrait(null, 32.0)
		face.name = name
		row.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override(&"separation", 1)
	row.add_child(words)
	var text := Kit.label("", 13)
	text.name = "Words"
	text.clip_text = true
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(text)
	var way := HBoxContainer.new()
	way.add_theme_constant_override(&"separation", 3)
	words.add_child(way)
	var bar := Kit.bar(&"green", 7.0)
	bar.name = "Way"
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	way.add_child(bar)
	way.add_child(Kit.image(Kit.glyph(&"home"), 15.0))
	for part: Control in card.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card
