class_name TripCards
extends VBoxContainer
## ใต้หน้าฮีโร่มุมซ้ายบน: ทีมที่ออกไปสู้แต่ละกลุ่มเป็นตั๋วหนึ่งใบ กำลังสู้เห็นเป็นเมฆต่อสู้ กดเพื่อดูฉาก
## สู้จบแล้วตั๋วกลายเป็นใบรายงาน ปิดเองได้หรือหายเองเมื่อครบเวลา

signal watch_requested(trip: Trip)
signal person_chosen(villager: Villager)
signal look_requested(cell: Vector2i)
signal posting_chosen(posting: Dictionary)

const WIDTH := 262.0
const REFRESH_SECONDS := 0.25
const REPORT_SECONDS := 40.0
const FACE := 37.0
const PER_ROW := 6
## เหลือพลังเกินนี้ทุกคนถือว่าไม่มีใครเจ็บ
const EASY := 0.6

var _sim: Simulation
var _cards: Dictionary[int, PanelContainer] = {}
## งานอัปเดตของแต่ละตั๋ว
var _refreshers: Dictionary[int, Callable] = {}
var _states: Dictionary[int, Trip.State] = {}
var _reports: Array[PanelContainer] = []
var _until_refresh := 0.0
## ตั๋วของประกาศที่กำลังหาคน
var _sheets: Dictionary[int, PanelContainer] = {}
var _sheet_shown := 0
## ชนะโดยไม่มีใครเจ็บไม่ต้องมีใบรายงาน ข่าวบรรทัดเดียวพอ
var skips_easy := false


func setup(sim: Simulation) -> void:
	_sim = sim
	add_theme_constant_override(&"separation", 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sim.expeditions.reported.connect(_add_report)


func _process(delta: float) -> void:
	for card in _reports.duplicate() if is_visible_in_tree() else []:
		if card.get_global_rect().has_point(get_global_mouse_position()):
			continue
		card.set_meta(&"left", card.get_meta(&"left") - delta)
		card.modulate.a = clampf(card.get_meta(&"left") / 0.6, 0.0, 1.0)
		if card.get_meta(&"left") <= 0.0:
			_drop_report(card)
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	refresh()


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var seen: Dictionary[int, bool] = {}
	for trip in _sim.expeditions.trips:
		if trip.kind == Trip.Kind.TRADE and trip.state != Trip.State.FIGHTING or trip.kind == Trip.Kind.HUNT and trip.state == Trip.State.RETURNING:
			continue
		seen[trip.id] = true
		if not _cards.has(trip.id) or _states[trip.id] != trip.state:
			_place_card(trip)
		_refreshers[trip.id].call()
	for id: int in _cards.keys():
		if not seen.has(id):
			_cards[id].queue_free()
			_cards.erase(id)
	_refresh_sheets()
	visible = not _cards.is_empty() or not _reports.is_empty() or not _sheets.is_empty()


func _place_card(trip: Trip) -> void:
	var at := -1
	if _cards.has(trip.id):
		at = _cards[trip.id].get_index()
		remove_child(_cards[trip.id])
		_cards[trip.id].queue_free()
	var card := _fight_card(trip) if trip.state == Trip.State.FIGHTING else _road_card(trip)
	add_child(card)
	if at >= 0:
		move_child(card, at)
	_cards[trip.id] = card
	_states[trip.id] = trip.state


## ตั๋วขาว หัวสีมีภาพ ขวาคือข้อความสองบรรทัดกับแถบ
func _ticket(line: Color, picture: Control) -> VBoxContainer:
	var card := PanelContainer.new()
	card.theme_type_variation = &"TicketPanel"
	card.custom_minimum_size.x = WIDTH
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var pad := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		pad.add_theme_constant_override(side, 5)
	card.add_child(pad)
	pad.add_child(row)
	card.set_meta(&"row", row)
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	words.set_meta(&"card", card)
	return words


func _road_card(trip: Trip) -> PanelContainer:
	var face := Kit.portrait(null, 40.0)
	face.texture = Portraits.of_foe(Region.LAIR_FOES[trip.place] if trip.kind == Trip.Kind.FIGHT else trip.foe_kind) if trip.kind != Trip.Kind.RESCUE else Kit.glyph(&"heart")
	var words := _ticket(Kit.LINE_RED, face)
	words.add_child(_name(WorldMapPanel.trip_name(trip)))
	var line := Kit.label("", 12, Kit.SOFT)
	words.add_child(line)
	var bar := Kit.bar(&"brass", 6.0)
	words.add_child(bar)
	var card: PanelContainer = words.get_meta(&"card")
	if trip.state in [Trip.State.GATHERING, Trip.State.GOING]:
		card.get_meta(&"row").add_child(Kit.round_button(&"undo", "เรียกกลับ", func() -> void: _sim.expeditions.call_back(trip), 28.0))
	var start := _gap_to(trip)
	_refreshers[trip.id] = func() -> void:
		line.text = WorldMapPanel.progress_text(trip)
		match trip.state:
			Trip.State.GATHERING:
				bar.value = 1.0 - _gap_to(trip) / maxf(start, 0.1) if trip.kind == Trip.Kind.HUNT else 0.0
			Trip.State.STRANDED:
				bar.value = trip.time_left / Expeditions.RESCUE_TIME
				Kit.paint_bar(bar, &"red")
			_:
				bar.value = trip.far
	return card


## ประกาศที่ติดอยู่ ลงชื่อแล้วกี่คน กดเพื่อเปิดใบ
func _refresh_sheets() -> void:
	var now := hash(_sim.postings.open.map(func(posting: Dictionary) -> Array: return [posting.id, posting.signed.size(), posting.want, posting.pay, posting.held, posting.is_told]))
	if now == _sheet_shown:
		return
	_sheet_shown = now
	for id: int in _sheets.keys():
		_sheets[id].queue_free()
	_sheets.clear()
	for posting in _sim.postings.open:
		var picture := PostingPanel.picture_of(_sim, posting.kind, posting.target)
		var face := Kit.portrait(null, 36.0) if Postings.is_fight(posting.kind) else Kit.image(null, 36.0)
		face.texture = picture
		var words := _ticket(Kit.LINE_BROWN, face)
		words.add_child(_name(PostingPanel.title_of(_sim, posting.kind, posting.target)))
		words.add_child(Kit.label(posting.held if posting.held else "ลงชื่อแล้ว %d จาก %d คน" % [posting.signed.size(), posting.want], 12, Kit.WARN if posting.held else Kit.SOFT))
		var bar := Kit.bar(&"brass", 6.0)
		bar.max_value = 1.0
		bar.value = posting.signed.size() / float(posting.want)
		words.add_child(bar)
		var card: PanelContainer = words.get_meta(&"card")
		card.get_meta(&"row").add_child(Kit.round_button(&"look", "ดูใบประกาศ", posting_chosen.emit.bind(posting), 28.0))
		_sheets[posting.id] = card
		add_child(card)


func count() -> int:
	return _cards.size() + _sheets.size() + _reports.size()


func reports() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for card in _reports:
		found.append(card.get_meta(&"report"))
	return found


## คนที่ไกลที่สุดยังห่างจุดรวมพลเท่าไร
func _gap_to(trip: Trip) -> float:
	var most := 0.0
	for who in _sim.villagers:
		if who.id in trip.waiting:
			most = maxf(most, who.position.distance_to(trip.exit))
	return most


## เมฆต่อสู้กับแถบพลังของสองฝ่าย กดได้ทั้งใบ
func _fight_card(trip: Trip) -> PanelContainer:
	var words := _ticket(Kit.LINE_RED, FightCloud.new(66.0))
	words.add_child(_name(WorldMapPanel.trip_name(trip)))
	var bars: Array[ProgressBar] = []
	var counts: Array[Label] = []
	for color: StringName in [&"green", &"red"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		words.add_child(row)
		row.add_child(Kit.image(Kit.glyph(&"people") if color == &"green" else Portraits.of_foe(trip.foe_kind), 17.0))
		var bar := Kit.bar(color, 7.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		var count := Kit.title("", 14)
		count.custom_minimum_size.x = 20.0
		row.add_child(count)
		bars.append(bar)
		counts.append(count)
	var card: PanelContainer = words.get_meta(&"card")
	card.tooltip_text = "กำลังสู้กันอยู่ กดเพื่อดูฉากสู้"
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			watch_requested.emit(trip))
	card.get_meta(&"row").add_child(Kit.round_button(&"look", "ดูฉากสู้", watch_requested.emit.bind(trip), 30.0))
	for part: Control in words.find_children("*", "Control", true, false) + [words, card.get_meta(&"row"), card.get_child(0)]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refreshers[trip.id] = func() -> void:
		var health := 0.0
		for who in trip.members:
			health += who.health
		var left := 0.0
		for foe in trip.foes:
			left += maxf(foe, 0.0)
		bars[0].value = health / maxf(trip.members.size(), 1.0)
		bars[1].value = left / maxf(trip.foe_count * Foe.HEALTH[trip.foe_kind], 0.01)
		counts[0].text = str(Skirmish.standing(trip).size())
		counts[1].text = str(trip.foes.size())
	return card


static func _name(text: String) -> Label:
	var name := Kit.title(text, 15)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.clip_text = true
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return name


## ใบรายงาน: ผล หน้าทุกคนกับพลังที่เหลือ ล้มได้กี่ตัว ใครขึ้นระดับ และของที่ได้
func _add_report(report: Dictionary) -> void:
	var won: bool = report.won
	if skips_easy and won and report.people.all(func(person: Dictionary) -> bool: return person.health > EASY):
		return
	var card := PanelContainer.new()
	card.set_meta(&"report", report)
	card.theme_type_variation = &"WindowPanel"
	card.custom_minimum_size.x = WIDTH
	card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 5)
	card.add_child(column)
	column.add_child(Kit.header("ชนะ%s" % Foe.NAMES[report.foe_kind] if won else "สู้%sไม่ไหว" % Foe.NAMES[report.foe_kind], _drop_report.bind(card), "ปิด",
		Kit.glyph(&"star" if won else &"retreat"), Kit.LINE_AMBER if won else Kit.LINE_SLATE))
	var sum := HBoxContainer.new()
	sum.add_theme_constant_override(&"separation", 4)
	column.add_child(sum)
	var face := Kit.portrait(null, 30.0)
	face.texture = Portraits.of_foe(report.foe_kind)
	sum.add_child(face)
	sum.add_child(Kit.title("%d/%d" % [report.foes - report.left, report.foes], 16))
	sum.add_child(Kit.label("ไล่ไปได้", 12, Kit.SOFT))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sum.add_child(gap)
	sum.add_child(Kit.image(Kit.glyph(&"time"), 17.0))
	sum.add_child(Kit.label("%d วิ" % roundi(report.seconds), 13))
	column.add_child(Kit.divider(WIDTH - 24.0, true))
	var faces := GridContainer.new()
	# เจ็ดคนขึ้นไปแบ่งสองแถวให้เท่ากัน
	var many: int = report.people.size()
	faces.columns = clampi(many if many <= PER_ROW else ceili(many / 2.0), 1, PER_ROW)
	faces.add_theme_constant_override(&"h_separation", 5)
	faces.add_theme_constant_override(&"v_separation", 3)
	column.add_child(faces)
	for person: Dictionary in report.people:
		faces.add_child(_report_face(person))
	if won and (report.coins > 0 or not report.loot.is_empty()):
		column.add_child(Kit.divider(WIDTH - 24.0, true))
		var prize := Kit.price(report.loot, 15, report.coins)
		prize.alignment = BoxContainer.ALIGNMENT_BEGIN
		column.add_child(prize)
	column.add_child(Kit.label(_ending(report), 12, Kit.SOFT))
	card.set_meta(&"left", REPORT_SECONDS)
	_reports.append(card)
	add_child(card)
	show()
	while _reports.size() > 2:
		_drop_report(_reports[0])


static func _ending(report: Dictionary) -> String:
	if report.stranded:
		return "ล้มกันเกินครึ่ง กลับเองไม่ได้ ส่งคนไปช่วยด่วน"
	if report.kind == Trip.Kind.TRADE:
		return "คาราวานเดินทางต่อ" if report.won else "กำลังเดินทางกลับ"
	return "ทุกคนกำลังกลับบ้าน"


func _report_face(person: Dictionary) -> Control:
	var who: Villager = person.who
	var cell := VBoxContainer.new()
	cell.add_theme_constant_override(&"separation", 0)
	var button := TeamPanel.face_button(who, FACE, person.grown > 0)
	button.pressed.connect(person_chosen.emit.bind(who))
	cell.add_child(button)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override(&"separation", 1)
	cell.add_child(line)
	if person.grown > 0:
		line.add_child(Kit.image(Kit.glyph(&"star"), 13.0))
		line.add_child(Kit.label("+%d" % person.grown, 12, Kit.GOOD))
		button.tooltip_text += "\nกลับถึงบ้านแล้วจะเป็นระดับ %d" % (person.level + person.grown)
	elif person.health <= 0.0:
		line.add_child(Kit.label("ล้ม", 12, Kit.BAD))
	else:
		line.add_child(Kit.image(Kit.glyph(&"swords"), 13.0))
		line.add_child(Kit.label(str(person.felled), 12))
	button.tooltip_text += "\nล้มได้ %d ตัว" % person.felled
	return cell


func _drop_report(card: PanelContainer) -> void:
	_reports.erase(card)
	card.queue_free()
