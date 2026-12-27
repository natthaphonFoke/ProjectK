class_name TeamPanel
extends PanelContainer
## หน้าต่างจัดทีมไปสู้ ซ้ายคือแถวของเรา แนวหน้ากับแนวหลัง ขวาคือศัตรูและของที่จะได้ ล่างคือคนที่ไปได้
## ใช้กับสามเรื่อง: ถิ่นของศัตรูบนแผนที่โลก ฝูงที่มีคนเห็นใกล้เมือง และผู้บุกรุกที่กำลังบุกอยู่

signal closed
## ออกไปแล้ว trip เป็น null เมื่อเรียกคนไปสู้ภัยในเมือง
signal sent(trip: Trip)

enum Goal { LAIR, PACK, RAID }

const REFRESH_SECONDS := 0.4
const LEFT := 436.0
const RIGHT := 236.0
const FACE := 46.0
const PICK := 48.0
const PER_ROW := 12
const MOST_SHOWN := 24
const EMPTY := Color("eef1f4")
const ODDS_COLORS: Array[Color] = [Color("e4594b"), Color("f0a63a"), Color("8cc152"), Color("4aa64a")]
const LINE_NAMES: Array[String] = ["แนวหน้า", "แนวหลัง"]
const LINE_HINTS: Array[String] = ["รับแรงแทนแนวหลัง", "ยิงไกลและรักษา"]
const GO_TEXT: Array[String] = ["ออกเดินทาง", "ไปสู้", "ไปสู้เดี๋ยวนี้"]

## เปิดฉากสู้ให้ดูเองเมื่อเริ่มสู้ ไม่อย่างนั้นเป็นเมฆต่อสู้
var watches: bool = Settings.read("view", "watch_fights", false)
var _sim: Simulation
var _goal := Goal.LAIR
var _place := Region.Place.WOLF_GORGE
var _pack: Pack
var _team: Dictionary[int, bool] = {}
var _until_refresh := 0.0
var _title: Label
var _lines: Array[HBoxContainer] = []
var _foe_face := Kit.portrait(null, 84.0)
var _foe_name := Kit.title("", 19)
var _foe_note := Kit.label("", 12, Kit.SOFT)
var _prize := HBoxContainer.new()
var _road := Kit.label("", 12, Kit.SOFT)
var _gauge := Gauge.new()
var _pool := GridContainer.new()
var _go := Kit.button("", Kit.glyph(&"swords"), Callable(), 16)
var _watch := Kit.button("ดูฉากสู้", Kit.glyph(&"look"), Callable(), 14)
var _note := Kit.label("", 13, Kit.BAD)
## ใครไปได้บ้างที่วาดอยู่ เปลี่ยนเมื่อไรจึงวาดใหม่
var _shown := 0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var head := Kit.header("จัดทีมไปสู้", closed.emit, "ปิด", Kit.glyph(&"swords"), Kit.LINE_RED)
	_title = head.find_child("Title", true, false)
	column.add_child(head)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 0)
	column.add_child(sides)
	_add_ours(sides)
	_add_foe(sides)
	var middle := Kit.cell(false)
	column.add_child(middle)
	_gauge.custom_minimum_size = Vector2(LEFT + RIGHT - 16.0, 34.0)
	middle.add_child(_gauge)
	var under := Kit.cell(false)
	column.add_child(under)
	_pool.columns = PER_ROW
	_pool.add_theme_constant_override(&"h_separation", 7)
	_pool.add_theme_constant_override(&"v_separation", 6)
	under.add_child(_pool)
	_add_foot(column)
	visibility_changed.connect(_rebuild)
	sim.packs.changed.connect(_check_goal)
	hide()


func open_lair(place: Region.Place) -> void:
	_goal = Goal.LAIR
	_place = place
	_open()


func open_pack(pack: Pack) -> void:
	_goal = Goal.PACK
	_pack = pack
	_open()


## อีกนานแค่ไหนฝูงจะบุก
static func time_left(sim: Simulation) -> String:
	return "อีก %d ชั่วโมง" % maxi(roundi(sim.packs.days_left(sim.ticks) * 24.0), 1)


## ผู้บุกรุกที่กำลังบุกเมืองอยู่
func open_raid() -> void:
	_goal = Goal.RAID
	_open()


func _open() -> void:
	pick_best()
	show()
	_rebuild()


func pick_best() -> void:
	_team.clear()
	for who in _sim.expeditions.best_team(_kind(), _many()):
		_team[who.id] = true
	_rebuild()


func people() -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return _team.has(who.id))


func _kind() -> Foe.Kind:
	match _goal:
		Goal.PACK:
			return _pack.kind
		Goal.RAID:
			var seen := _raiders()
			return seen[0].kind if seen else Foe.Kind.WOLF
	return Region.LAIR_FOES[_place]


func _many() -> int:
	match _goal:
		Goal.PACK:
			return _pack.count
		Goal.RAID:
			return _raiders().size()
	return _sim.region.foes_at(_place)


func _raiders() -> Array[Foe]:
	return _sim.raids.foes.filter(func(enemy: Foe) -> bool: return enemy.spotted)


## ฝูงไปแล้วหรือภัยหมดแล้ว หน้าต่างปิดเอง
func _check_goal() -> void:
	if visible and (_goal == Goal.PACK and _sim.packs.find(_pack.id) == null or _goal == Goal.RAID and _raiders().is_empty()):
		closed.emit()


func _add_ours(sides: Control) -> void:
	var cell := Kit.cell(true, false)
	sides.add_child(cell)
	var rows := VBoxContainer.new()
	rows.custom_minimum_size.x = LEFT
	rows.add_theme_constant_override(&"separation", 6)
	cell.add_child(rows)
	for i in LINE_NAMES.size():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		rows.add_child(row)
		var words := VBoxContainer.new()
		words.custom_minimum_size.x = 104.0
		words.add_theme_constant_override(&"separation", -2)
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(words)
		var name := Kit.title(LINE_NAMES[i], 15)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(name)
		var hint := Kit.label(LINE_HINTS[i], 11, Kit.SOFT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(hint)
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 3)
		line.custom_minimum_size.y = FACE + 6.0
		row.add_child(line)
		_lines.append(line)


func _add_foe(sides: Control) -> void:
	var cell := Kit.cell(false, false)
	sides.add_child(cell)
	var row := HBoxContainer.new()
	row.custom_minimum_size.x = RIGHT
	row.add_theme_constant_override(&"separation", 10)
	cell.add_child(row)
	_foe_face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_foe_face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_foe_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(_foe_name)
	_foe_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_foe_note)
	_prize.add_theme_constant_override(&"separation", 2)
	_prize.tooltip_text = "ได้เมื่อชนะ"
	words.add_child(_prize)
	_road.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_road)


func _add_foot(column: Control) -> void:
	var cell := Kit.cell(false)
	column.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	row.add_child(Kit.button("จัดให้", Kit.glyph(&"star"), pick_best, 14))
	row.add_child(Kit.button("เอาออกหมด", Kit.glyph(&"undo"), func() -> void:
		_team.clear()
		_rebuild(), 14))
	_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_note.size_flags_vertical = Control.SIZE_FILL
	row.add_child(_note)
	_watch.toggle_mode = true
	_watch.tooltip_text = "เปิดฉากสู้ให้ดูเมื่อเริ่มสู้\nไม่เลือกก็เห็นเป็นเมฆต่อสู้ ทำอย่างอื่นไปก่อนได้ และกดเมฆเพื่อดูเมื่อไรก็ได้"
	_watch.button_pressed = watches
	_watch.toggled.connect(func(on: bool) -> void:
		watches = on
		Settings.write("view", "watch_fights", on))
	row.add_child(_watch)
	_go.pressed.connect(_send)
	_go.custom_minimum_size = Vector2(150.0, 36.0)
	row.add_child(_go)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	_check_goal()
	if visible:
		_refresh()


func _rebuild() -> void:
	if not visible or _sim == null:
		return
	_shown = 0
	_refresh()


func _refresh() -> void:
	var team := people()
	var kind := _kind()
	var many := _many()
	var pool := _sim.expeditions.candidates(Trip.Kind.FIGHT).slice(0, MOST_SHOWN)
	# คนที่เลือกไว้แต่ไปไม่ได้แล้ว
	for id: int in _team.keys():
		if not team.any(func(who: Villager) -> bool: return who.id == id and Expeditions.can_go(who)):
			_team.erase(id)
	var now := hash([_team.keys(), pool.map(func(who: Villager) -> int: return who.id), kind, many, _goal])
	if now != _shown:
		_shown = now
		_draw_team(people())
		_draw_pool(pool)
	_foe_face.texture = Portraits.of_foe(kind)
	_foe_name.text = "%s %d" % [Foe.NAMES[kind], many]
	_tell_goal(kind, many, team.size())
	_gauge.show_odds(Skirmish.odds(team, kind, many))
	var problem := _problem(team)
	_go.disabled = problem != ""
	_go.text = GO_TEXT[_goal]
	_note.text = problem
	reset_size.call_deferred()


func _tell_goal(kind: Foe.Kind, many: int, going: int) -> void:
	match _goal:
		Goal.LAIR:
			_title.text = "บุก%s" % Region.NAMES[_place]
			_foe_note.text = "อยู่ที่%s" % Region.NAMES[_place]
			Kit.fill_price(_prize, _sim.region.loot_at(_place), 14, _sim.region.coins_at(_place))
			_road.text = "เดินทาง %d วินาที ใช้อาหาร %d" % [roundi(Region.TRAVEL[_place]), Expeditions.provisions(_place, going)]
		Goal.PACK:
			_title.text = "ไล่%s" % Foe.NAMES[kind]
			_foe_note.text = "พักอยู่นอกหมู่บ้าน %sจะบุกเรา" % time_left(_sim)
			Kit.fill_price(_prize, Packs.loot_of(kind, many), 14, Packs.coins_of(kind, many))
			_road.text = ""
		Goal.RAID:
			_title.text = "รับมือ%s" % Foe.NAMES[kind]
			_foe_note.text = "กำลังบุกหมู่บ้านอยู่ คนที่เลือกจะวิ่งไปสู้ทันที"
			Kit.fill_price(_prize, {}, 14, 0)
			_road.text = ""
	_road.visible = _road.text != ""
	_prize.visible = _prize.get_child_count() > 0
	_watch.visible = _goal != Goal.RAID


## ว่างคือไปได้
func _problem(team: Array[Villager]) -> String:
	match _goal:
		Goal.LAIR:
			return WorldMapPanel.ERROR_TEXT[_sim.expeditions.check_send(Trip.Kind.FIGHT, _place, team, {} as Dictionary[int, int], _sim.ticks)]
		Goal.PACK:
			return WorldMapPanel.ERROR_TEXT[_sim.expeditions.check_hunt(_pack, team)]
	return "" if team else WorldMapPanel.ERROR_TEXT[Expeditions.SendError.NOBODY]


func _draw_team(team: Array[Villager]) -> void:
	for i in _lines.size():
		var line := _lines[i]
		for child in line.get_children():
			line.remove_child(child)
			child.queue_free()
		var here := team.filter(func(who: Villager) -> bool: return Skirmish.is_back(who) == (i == 1))
		var size := FACE if here.size() <= 6 else 316.0 / here.size() - 3.0
		for who: Villager in here:
			var button := face_button(who, size, false)
			button.pressed.connect(_toggle.bind(who.id))
			button.tooltip_text += "\nกดเพื่อเอาออก"
			line.add_child(button)
		for empty in maxi(3 - here.size(), 0):
			line.add_child(Slot.new(FACE))


func _draw_pool(pool: Array) -> void:
	for child in _pool.get_children():
		_pool.remove_child(child)
		child.queue_free()
	for who: Villager in pool:
		var button := face_button(who, PICK, _team.has(who.id))
		button.pressed.connect(_toggle.bind(who.id))
		_pool.add_child(button)


func _toggle(id: int) -> void:
	if _team.has(id):
		_team.erase(id)
	elif _team.size() < Expeditions.MAX_PARTY:
		_team[id] = true
	_refresh()


## หน้าคนในวงกลม ฮีโร่มีเลขระดับ คนที่ฝันอยากเป็นฮีโร่มีดาว ใช้ในใบรายงานด้วย
static func face_button(who: Villager, size: float, picked: bool) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"PlainButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(size, size)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var face := Kit.portrait(who, size)
	face.size = Vector2.ONE * size
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(face.material as ShaderMaterial).set_shader_parameter(&"health", who.health)
	button.add_child(face)
	var is_hero := Heroes.is_hero(who)
	var is_keen := not is_hero and who.dream == Minds.Dream.HERO
	button.add_child(Badge.new(size, str(Heroes.level_of(who)) if is_hero else "★" if is_keen else "", picked))
	var skill := who.best_skill()
	var what := "%s ระดับ %d\n%s" % [Heroes.NAMES[who.hero], Heroes.level_of(who), Heroes.HINTS[who.hero]] if is_hero \
		else "%s ระดับ %d" % [Skills.NAMES[skill], who.skill_level(skill as Skills.Kind)] if skill != -1 else "ยังไม่ถนัดอะไร"
	button.tooltip_text = "%s\n%s\n%s  พลังชีวิต %d%%%s" % [who.name, what, LINE_NAMES[int(Skirmish.is_back(who))], roundi(who.health * 100.0),
		"\nอยากเป็นฮีโร่ อาสาไปด้วย" if is_keen else ""]
	return button


func _send() -> void:
	var team := people()
	var trip: Trip = null
	match _goal:
		Goal.LAIR:
			trip = _sim.expeditions.send(Trip.Kind.FIGHT, _place, team, _sim.ticks)
		Goal.PACK:
			trip = _sim.expeditions.hunt(_pack, team)
		Goal.RAID:
			_sim.battle.call_up(team)
	if trip or _goal == Goal.RAID:
		closed.emit()
		sent.emit(trip)


## วงว่างในแถว
class Slot extends Control:
	func _init(across: float) -> void:
		custom_minimum_size = Vector2(across, across)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size / 2.0, size.x / 2.0 - 2.0, EMPTY, true, -1.0, true)
		for i in 12:
			draw_arc(size / 2.0, size.x / 2.0 - 2.0, i * TAU / 12.0, (i + 0.55) * TAU / 12.0, 6, Color("c9d0d8"), 1.6, true)


## วงทองของคนที่เลือก และป้ายเลขระดับมุมล่างขวา
class Badge extends Control:
	var _text := ""
	var _picked := false

	func _init(across: float, text: String, picked: bool) -> void:
		size = Vector2.ONE * across
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_text = text
		_picked = picked

	func _draw() -> void:
		var middle := size / 2.0
		if _picked:
			draw_arc(middle, size.x / 2.0 - 0.5, 0, TAU, 48, Kit.RING, 3.4, true)
		if _text == "":
			return
		var is_star := _text == "★"
		var radius := maxf(size.x * 0.17, 6.5)
		var spot := middle + Vector2.ONE * size.x * 0.33
		draw_circle(spot, radius + 1.5, Color.WHITE, true, -1.0, true)
		draw_circle(spot, radius, Kit.RING if is_star else Kit.BADGE, true, -1.0, true)
		var font: Font = preload("res://assets/fonts/title.tres")
		var tall := roundi(radius * 1.35)
		draw_string(font, spot + Vector2(-radius, radius * 0.48), _text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, tall, Color.WHITE)


## มาตรวัดโอกาสชนะ สี่ช่วงสี เข็มเลื่อนตามกำลังของทีม
class Gauge extends Control:
	var _odds := 0.0
	var _at := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_odds(odds: float) -> void:
		_odds = odds

	func _process(delta: float) -> void:
		var goal := _place_of(_odds)
		if absf(goal - _at) > 0.001:
			_at = lerpf(_at, goal, 1.0 - exp(-9.0 * delta))
			queue_redraw()

	## สี่ช่วงกว้างเท่ากัน ตำแหน่งในช่วงมาจากค่าจริง
	static func _place_of(odds: float) -> float:
		var limits: Array[float] = [0.0, Expeditions.ODDS[0], Expeditions.ODDS[1], Expeditions.ODDS[2], Expeditions.ODDS[2] * 1.8]
		for i in 4:
			if odds < limits[i + 1]:
				return (i + inverse_lerp(limits[i], limits[i + 1], odds)) / 4.0
		return 0.985

	func _draw() -> void:
		var font := get_theme_default_font()
		var tall := 9.0
		var top := 20.0
		var part := size.x / 4.0
		var level := clampi(int(_at * 4.0), 0, 3)
		for i in 4:
			var box := StyleBoxFlat.new()
			box.bg_color = ODDS_COLORS[i] if i == level else ODDS_COLORS[i].lerp(Color.WHITE, 0.55)
			if i == 0:
				box.corner_radius_top_left = 5
				box.corner_radius_bottom_left = 5
			elif i == 3:
				box.corner_radius_top_right = 5
				box.corner_radius_bottom_right = 5
			draw_style_box(box, Rect2(part * i + 1.0, top, part - 2.0, tall))
			draw_string(font, Vector2(part * i, 14.0), Expeditions.ODDS_NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, part, 13 if i == level else 12,
				ODDS_COLORS[i].darkened(0.28) if i == level else Kit.SOFT.lerp(Color.WHITE, 0.25))
		var spot := Vector2(_at * size.x, top + tall / 2.0)
		draw_circle(spot + Vector2(0, 1), 8.5, Color(0, 0, 0, 0.18), true, -1.0, true)
		draw_circle(spot, 8.0, Color.WHITE, true, -1.0, true)
		draw_circle(spot, 5.2, ODDS_COLORS[level], true, -1.0, true)
