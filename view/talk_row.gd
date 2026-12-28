class_name TalkRow
extends Control
## แถวของโหมดพูดคุย: หน้าคนที่ควรไปหาก่อน เรียงจากหนักใจที่สุด อยู่สองข้างปุ่มโหมด (ModeBar)

signal chosen(villager: Villager)

const REFRESH_SECONDS := 1.5
## ซ้ายมีปุ่มชาวเมืองอยู่แล้วหนึ่ง
const FACES := Vector2i(3, 4)

var left := HBoxContainer.new()
var right := HBoxContainer.new()
var everyone: ToolCard
var _sim: Simulation
var _faces: Array[ToolCard] = []
var _shown: Array[Villager] = []
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row: HBoxContainer in [left, right]:
		row.add_theme_constant_override(&"separation", 4)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	everyone = ToolCard.new(Kit.glyph(&"people"), ModeBar.CARD, "", "ชาวเมือง")
	everyone.toggle_mode = false
	everyone.tooltip_text = "ชาวเมืองทุกคนและบันทึกของเมือง"
	left.add_child(everyone)
	for i in FACES.x + FACES.y:
		var card := ToolCard.new(Kit.glyph(&"people"), ModeBar.CARD, "", " ")
		card.toggle_mode = false
		card.pressed.connect(func() -> void: chosen.emit(_shown[i]))
		(left if i < FACES.x else right).add_child(card)
		_faces.append(card)
	for card: ToolCard in _faces + [everyone]:
		card.custom_minimum_size.y = card.across + ToolCard.NAME_SPACE


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0 and left.is_visible_in_tree():
		refresh()


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	_shown = _sim.talks.callers(_faces.size())
	for i in _faces.size():
		_faces[i].visible = i < _shown.size()
		if not _faces[i].visible:
			continue
		var who := _shown[i]
		_faces[i].show_face(who)
		_faces[i].rename(who.name)
		_faces[i].has_news = _sim.talks.urgency(who) >= Talks.PRESSING
		_faces[i].tooltip_text = "%s  %s\n“%s”" % [who.name, Memories.level_name(who.mood), _sim.talks.greeting(who)]
