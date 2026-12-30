class_name PostingPanel
extends PanelContainer
## หน้าต่างประกาศรับคน ใช้ทุกเรื่องที่ต้องมีคนออกไป: สำรวจ ตามหาคนหาย ไล่ฝูง บุกถิ่นศัตรู คาราวาน
## เจ้าเมืองเลือกแค่รับกี่คนกับจ่ายเท่าไร ชาวบ้านมาลงชื่อเอง สูงคงที่จึงไม่ล้นจอ

signal closed
signal look_requested(cell: Vector2i)
signal watch_requested(trip: Trip)

const REFRESH_SECONDS := 0.4
const LEFT := 336.0
const RIGHT := 330.0
const TALL := 404.0
const FACE := 42.0
const LINES: Array[Color] = [Kit.LINE_GREEN, Kit.LINE_RED, Kit.LINE_RED, Kit.LINE_RED, Kit.LINE_BLUE, Kit.LINE_RED]

## เปิดฉากสู้ให้ดูเองเมื่อเริ่มสู้ ไม่อย่างนั้นเป็นเมฆต่อสู้
var watches: bool = Settings.read("view", "watch_fights", false)
var _sim: Simulation
var _kind := Postings.Kind.SCOUT
var _target := 0
var _want := 0
var _level := 1
var _cargo: Dictionary[int, int] = {}
var _buy := -1
var _wheel := ScoutPanel.new()
var _subject := VBoxContainer.new()
var _side := VBoxContainer.new()
var _foot := HBoxContainer.new()
var _head_slot := VBoxContainer.new()
var _refreshers: Array[Callable] = []
var _until_refresh := 0.0
## สิ่งที่วาดอยู่ เปลี่ยนเมื่อไรจึงวาดใหม่
var _shown := 0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_head_slot.add_theme_constant_override(&"separation", 0)
	column.add_child(_head_slot)
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 0)
	column.add_child(sides)
	var left := Kit.cell(true, false)
	sides.add_child(left)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size = Vector2(LEFT, TALL)
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_child(stack)
	_wheel.setup(sim)
	_wheel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_wheel)
	_subject.add_theme_constant_override(&"separation", 6)
	stack.add_child(_subject)
	var right := Kit.cell(false, false)
	sides.add_child(right)
	var words := VBoxContainer.new()
	words.custom_minimum_size = Vector2(RIGHT, TALL)
	words.add_theme_constant_override(&"separation", 8)
	right.add_child(words)
	_side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override(&"separation", 8)
	words.add_child(_side)
	_foot.add_theme_constant_override(&"separation", 6)
	words.add_child(_foot)
	_wheel.chosen.connect(func(at: int) -> void: _pick_way(at))
	visibility_changed.connect(_rebuild)
	sim.postings.changed.connect(_rebuild)
	sim.fog.changed.connect(func() -> void:
		if visible and _is_scouting():
			_wheel.draw_map()
			_rebuild())
	hide()


# ===== เปิดหน้าต่าง

func toggle_scout() -> void:
	if visible and _is_scouting():
		closed.emit()
	else:
		open_scout()


## ทิศที่ยังไม่เคยไปมากที่สุดเลือกไว้ให้ คณะที่หายมาก่อน
func open_scout() -> void:
	var best := 0
	var most := -1.0
	for i in FogOfWar.DIRS.size():
		var state := ScoutPanel.state_of(_sim, i)
		var worth: float = 9.0 if state.mark == ScoutPanel.Mark.LOST else 1.0 - state.part if state.mark == ScoutPanel.Mark.FREE else -0.5
		if worth > most:
			most = worth
			best = i
	_wheel.draw_map()
	_pick_way(best)
	show()


func open_search(mission_id: int) -> void:
	for mission in _sim.fog.missions:
		if int(mission.id) == mission_id:
			_wheel.draw_map()
			_pick_way(int(mission.dir_idx))
			show()


func open_pack(pack: Pack) -> void:
	_open(Postings.Kind.HUNT, pack.id)


func open_lair(place: Region.Place) -> void:
	_open(Postings.Kind.LAIR, place)


func open_rescue(place: Region.Place) -> void:
	_open(Postings.Kind.RESCUE, place)


func open_caravan(place: Region.Place, cargo: Dictionary[int, int], buy: int) -> void:
	_cargo = cargo.duplicate()
	_buy = buy
	_open(Postings.Kind.CARAVAN, place)


func open_posting(posting: Dictionary) -> void:
	if posting.kind == Postings.Kind.SCOUT:
		_wheel.draw_map()
		_pick_way(posting.target)
		show()
	elif posting.kind == Postings.Kind.SEARCH:
		open_search(posting.target)
	else:
		_open(posting.kind, posting.target)


func _open(kind: Postings.Kind, target: int) -> void:
	_kind = kind
	_target = target
	_reset()
	show()


func _pick_way(at: int) -> void:
	_wheel.picked = at
	var state := ScoutPanel.state_of(_sim, at)
	var is_lost: bool = state.mark == ScoutPanel.Mark.LOST
	_kind = Postings.Kind.SEARCH if is_lost else Postings.Kind.SCOUT
	_target = int(state.mission.id) if is_lost else at
	_reset()


func _reset() -> void:
	_want = 0
	_level = 1
	_shown = 0
	_rebuild()


func _is_scouting() -> bool:
	return _kind in [Postings.Kind.SCOUT, Postings.Kind.SEARCH]


# ===== ข้อความที่ใช้ร่วมกับตั๋วและใบประกาศ

static func title_of(sim: Simulation, kind: Postings.Kind, target: int) -> String:
	match kind:
		Postings.Kind.SCOUT:
			return "สำรวจ%s" % FogOfWar.DIRS[target].name
		Postings.Kind.SEARCH:
			for mission in sim.fog.missions:
				if int(mission.id) == target:
					return "ตามหาคณะทาง%s" % mission.dir_name
			return "ตามหาคนหาย"
		Postings.Kind.HUNT:
			var pack := sim.packs.find(target)
			return "ไล่%s" % (Foe.many(pack.kind, pack.count) if pack else "ฝูง")
		Postings.Kind.LAIR:
			return "บุก%s" % Region.NAMES[target]
		Postings.Kind.CARAVAN:
			return "คาราวานไป%s" % Region.NAMES[target]
	return "ช่วยคนที่%s" % Region.NAMES[target]


static func picture_of(sim: Simulation, kind: Postings.Kind, target: int) -> Texture2D:
	match kind:
		Postings.Kind.HUNT:
			var pack := sim.packs.find(target)
			return Portraits.of_foe(pack.kind if pack else Foe.Kind.WOLF)
		Postings.Kind.LAIR:
			return Portraits.of_foe(Region.LAIR_FOES[target])
		Postings.Kind.CARAVAN:
			return Kit.picture(Kit.PLACES[target]) if Kit.PLACES.has(target) else Kit.glyph(&"sack")
		Postings.Kind.SCOUT:
			return Kit.glyph(&"compass")
	return Kit.glyph(&"heart")


## ตอนนี้ประกาศรออะไรอยู่
static func status_of(sim: Simulation, posting: Dictionary) -> String:
	if posting.held:
		return posting.held
	var many: int = posting.signed.size()
	if many >= posting.want:
		return "ครบแล้ว กำลังจะออกเดินทาง" if sim.hour() >= Postings.LEAVE_HOURS.x and sim.hour() < Postings.LEAVE_HOURS.y else "ครบแล้ว ออกเดินทางเช้านี้"
	if many == 0:
		return "ยังไม่มีใครมา ลองเพิ่มค่าจ้าง" if posting.is_told else "รอคนมาอ่านที่กระดาน"
	return "ไม่ครบก็ออกเช้าวันพรุ่งนี้เท่าที่มี"


# ===== วาด

func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	if _kind == Postings.Kind.HUNT and _sim.packs.find(_target) == null or _kind == Postings.Kind.RESCUE and _sim.expeditions.stranded_at(_target) == null:
		closed.emit()
		return
	if _is_scouting():
		_wheel.refresh()
	if _state_hash() != _shown:
		_rebuild()
	for refresh in _refreshers:
		refresh.call()


func _state_hash() -> int:
	var posting := _sim.postings.about(_kind, _target)
	var trip := _trip()
	return hash([_kind, _target, posting.get("id", 0), posting.get("signed", []), posting.get("pay", 0), posting.get("want", 0), posting.get("held", ""),
		trip.id if trip else 0, trip.state if trip else 0, _mission().get("id", 0), _wheel.picked, _sim.villagers.size() / 4, int(_sim.hour() * 2.0) if posting.is_empty() else 0])


## คณะสำรวจที่อยู่ในทิศที่เลือก
func _mission() -> Dictionary:
	if not _is_scouting():
		return {}
	return ScoutPanel.state_of(_sim, _wheel.picked).mission


func _trip() -> Trip:
	match _kind:
		Postings.Kind.HUNT:
			var pack := _sim.packs.find(_target)
			return _sim.expeditions.hunters_of(pack) if pack else null
		Postings.Kind.LAIR, Postings.Kind.CARAVAN, Postings.Kind.RESCUE:
			var kind: Trip.Kind = {Postings.Kind.LAIR: Trip.Kind.FIGHT, Postings.Kind.CARAVAN: Trip.Kind.TRADE, Postings.Kind.RESCUE: Trip.Kind.RESCUE}[_kind]
			for trip in _sim.expeditions.trips:
				if trip.kind == kind and trip.place == _target and trip.state != Trip.State.RETURNING:
					return trip
	return null


static func _clear(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _rebuild() -> void:
	if not visible or _sim == null:
		return
	if _is_scouting():
		# คณะเพิ่งหายหรือเพิ่งมีคนไปช่วย
		var is_lost: bool = ScoutPanel.state_of(_sim, _wheel.picked).mark == ScoutPanel.Mark.LOST
		if is_lost != (_kind == Postings.Kind.SEARCH):
			_pick_way(_wheel.picked)
			return
	_shown = _state_hash()
	_refreshers.clear()
	for box: Control in [_head_slot, _side, _foot, _subject]:
		_clear(box)
	_head_slot.add_child(Kit.header("ส่งคนไปสำรวจ" if _is_scouting() else title_of(_sim, _kind, _target), closed.emit, "ปิด",
		Kit.glyph(&"flag" if _is_scouting() else &"sack" if _kind == Postings.Kind.CARAVAN else &"swords" if Postings.is_fight(_kind) else &"heart"), LINES[_kind]))
	_wheel.visible = _is_scouting()
	_subject.visible = not _is_scouting()
	if _subject.visible:
		_fill_subject()
	else:
		_wheel.refresh()
	var posting := _sim.postings.about(_kind, _target)
	var mission := _mission()
	var trip := _trip()
	if _is_scouting():
		_heading(FogOfWar.DIRS[_wheel.picked].name)
	if posting:
		_show_posting(posting)
	elif trip:
		_show_trip(trip)
	elif mission and (_kind == Postings.Kind.SCOUT or _sim.fog.is_being_rescued(mission)):
		_show_mission(mission)
	else:
		_show_form()
	reset_size.call_deferred()


func _heading(text: String, size := 19) -> Label:
	var made := Kit.title(text, size)
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_side.add_child(made)
	return made


func _note(text: String, color := Kit.SOFT, size := 13) -> Label:
	var made := Kit.label(text, size, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(made)
	return made


func _button(text: String, symbol: Texture2D, action: Callable, is_main := false) -> Button:
	var made := Kit.button(text, symbol, action, 15 if is_main else 13)
	made.custom_minimum_size.y = 40.0
	if is_main:
		made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_foot.add_child(made)
	return made


## ด้านซ้ายของเรื่องที่ไม่ใช่สำรวจ: ภาพ จะเจออะไร และได้อะไร
func _fill_subject() -> void:
	var face := Kit.portrait(null, 128.0) if Postings.is_fight(_kind) else Kit.image(null, 128.0)
	face.texture = picture_of(_sim, _kind, _target)
	face.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_subject.add_child(face)
	var lines := PackedStringArray()
	var loot: Dictionary[int, int] = {}
	var coins := 0
	match _kind:
		Postings.Kind.HUNT:
			var pack := _sim.packs.find(_target)
			if pack:
				_subject.add_child(Kit.title(Foe.many(pack.kind, pack.count), 20))
				lines.append("พักอยู่นอกหมู่บ้าน %sจะบุกเรา" % TeamPanel.time_left(_sim))
				loot = Packs.loot_of(pack.kind, pack.count)
				coins = Packs.coins_of(pack.kind, pack.count)
				_subject.add_child(Kit.button("ดูจุด", Kit.glyph(&"look"), look_requested.emit.bind(pack.spot), 13))
				_subject.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		Postings.Kind.LAIR:
			_subject.add_child(Kit.title("%s %d" % [Foe.NAMES[Region.LAIR_FOES[_target]], _sim.region.foes_at(_target)], 20))
			lines.append("ชนะแล้วพวกนี้จะไม่มาบุกเราอีกหลายวัน")
			loot = _sim.region.loot_at(_target)
			coins = _sim.region.coins_at(_target)
		Postings.Kind.CARAVAN:
			loot = _cargo
			coins = _sim.expeditions.worth(_target, _cargo)
			lines.append("ขนของพวกนี้ไปขาย%s" % (" ขากลับซื้อ%s" % Goods.NAMES[_buy] if _buy >= 0 else ""))
		Postings.Kind.RESCUE:
			var stuck := _sim.expeditions.stranded_at(_target)
			if stuck:
				_subject.add_child(Kit.title("ล้มอยู่ %d คน" % stuck.fallen().size(), 20))
				lines.append("ต้องใช้คนหามอย่างน้อย %d คน" % stuck.hands_needed())
	if not loot.is_empty() or coins:
		var prize := HBoxContainer.new()
		prize.alignment = BoxContainer.ALIGNMENT_CENTER
		prize.add_theme_constant_override(&"separation", 3)
		_subject.add_child(prize)
		prize.add_child(Kit.label("ได้เมื่อชนะ" if Postings.is_fight(_kind) else "ขายได้ราว", 13, Kit.SOFT))
		prize.add_child(Kit.price(loot if Postings.is_fight(_kind) else {}, 16, coins))
	if not Postings.is_fight(_kind) and not loot.is_empty():
		_subject.add_child(Kit.price(loot, 16))
		_subject.get_child(-1).alignment = BoxContainer.ALIGNMENT_CENTER
	if _kind in [Postings.Kind.LAIR, Postings.Kind.CARAVAN, Postings.Kind.RESCUE]:
		lines.append("เดินทางเที่ยวละ %d วินาที" % roundi(Region.TRAVEL[_target]))
	var about := Kit.label("\n".join(lines), 13, Kit.SOFT)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subject.add_child(about)


## ยังไม่ได้ติดประกาศ: รับกี่คน จ่ายเท่าไร ตั้งค่าแนะนำไว้ให้แล้ว
func _show_form() -> void:
	var plan := _sim.postings.plan(_kind, _target, _want, _cargo)
	_want = plan.want
	var pays := levels_of(plan.pay)
	var draft := plan.duplicate()
	draft.pay = pays[_level]
	var likely := _sim.postings.interested(draft)
	var team := _sim.postings.team_for(draft)
	if _kind == Postings.Kind.SCOUT:
		_note("เปิดแผนที่แล้ว %d%%" % roundi(_sim.fog.explored_ratio(_target) * 100.0))
	elif _kind == Postings.Kind.SEARCH:
		var mission := _mission()
		_note("%s ขาดการติดต่อ เสบียงเหลือราว %d วัน เพื่อนและคนในบ้านจะไปโดยไม่คิดค่าจ้าง" % [", ".join(mission.member_names), maxi(ceili(_sim.fog.days_left(mission)), 0)], Kit.BAD)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	_side.add_child(row)
	var name := Kit.label("รับกี่คน", 15)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var most := Postings.most_of(_kind)
	for way: int in [-1, 1]:
		var step := Kit.round_button(&"minus" if way < 0 else &"plus", "ลด" if way < 0 else "เพิ่ม", _change.bind(way, most), 32.0)
		step.disabled = _want + way < 1 or _want + way > most
		row.add_child(step)
		if way < 0:
			var number := Kit.title(str(_want), 21)
			number.custom_minimum_size.x = 34.0
			row.add_child(number)
	_side.add_child(Kit.label("ค่าจ้างต่อคน", 15))
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override(&"separation", 6)
	_side.add_child(ways)
	var group := ButtonGroup.new()
	for i in pays.size():
		var button := Kit.button("%s %d" % [Postings.LEVEL_NAMES[i], pays[i]], Kit.picture(&"coin"), func() -> void:
			_level = i
			_rebuild(), 14)
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(i == _level)
		button.custom_minimum_size.y = 40.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ways.add_child(button)
	if likely:
		_note("น่าจะมีคนสนใจราว %d คน" % likely.size(), Kit.GOOD if likely.size() >= _want else Kit.WARN, 15)
		_add_faces(team)
	else:
		_note("ค่าจ้างเท่านี้ยังไม่มีใครสนใจ", Kit.BAD, 15)
	_show_chance(team)
	var share := _sim.postings.share_away(mini(_want, maxi(team.size(), 1)))
	if share > Postings.MANY_AWAY:
		_note("คนจะออกไป %d%% ของเมือง งานในเมืองจะช้าลง" % roundi(share * 100.0), Kit.WARN)
	var room := _sim.postings.room_left()
	if room < _want:
		_note("ตอนนี้ออกไปได้อีก %d คน ที่เหลือต้องอยู่เฝ้าเมือง" % room, Kit.WARN)
	if Postings.is_fight(_kind):
		_add_watch()
	var pay: int = pays[_level]
	var go := _button("ติดประกาศรับ %d คน" % _want, Kit.glyph(&"letter"), func() -> void:
		_sim.postings.post(_kind, _target, _want, pay, _cargo, _buy), true)
	go.disabled = room == 0
	go.tooltip_text = "รวมค่าจ้าง %d เหรียญ มัดจำ 30%% ตอนออกเดินทาง ที่เหลือจ่ายตอนกลับ" % (pay * _want)


func _change(way: int, most: int) -> void:
	_want = clampi(_want + way, 1, most)
	_rebuild()


static func levels_of(fair: int) -> Array[int]:
	var low := maxi(floori(fair * Postings.LEVELS[0]), 1)
	return [mini(low, fair - 1) if fair > 1 else 1, maxi(fair, 2), maxi(ceili(fair * Postings.LEVELS[2]), fair + 2)]


func _add_faces(people: Array[Villager], empty := 0) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 4)
	row.add_theme_constant_override(&"v_separation", 4)
	_side.add_child(row)
	for who in people:
		row.add_child(TeamPanel.face_button(who, FACE, false))
	for i in empty:
		row.add_child(TeamPanel.Slot.new(FACE))


## เรื่องสู้บอกโอกาสชนะ เรื่องสำรวจบอกความเสี่ยง
func _show_chance(people: Array[Villager]) -> void:
	if Postings.is_fight(_kind):
		var gauge := TeamPanel.Gauge.new()
		gauge.custom_minimum_size = Vector2(RIGHT, 34.0)
		gauge.show_odds(_sim.postings.odds_with({"kind": _kind, "target": _target}, people) if people else 0.0)
		_side.add_child(gauge)
	elif _is_scouting() and _sim.fog.is_risky and people:
		var ids: Array[int] = []
		for who in people:
			ids.append(who.id)
		var mission := _mission()
		var risk := _sim.fog.risk_of(mission.route, ids, true) if _kind == Postings.Kind.SEARCH and mission else _sim.fog.risk_towards(_wheel.picked, ids)
		var level := 0 if risk < 0.18 else 1 if risk < 0.35 else 2
		var note := _note("เสี่ยง%s" % ["น้อย", "ปานกลาง", "มาก"][level], [Kit.GOOD, Kit.WARN, Kit.BAD][level], 14)
		note.mouse_filter = Control.MOUSE_FILTER_PASS
		note.tooltip_text = "ไปหลายคน มีฮีโร่หรือคนกล้าไปด้วย เสี่ยงน้อยลง"


func _add_watch() -> void:
	var watch := CheckButton.new()
	watch.text = "เปิดฉากสู้ให้ดูเมื่อเริ่ม"
	watch.focus_mode = Control.FOCUS_NONE
	watch.add_theme_font_size_override(&"font_size", 13)
	watch.button_pressed = watches
	watch.toggled.connect(func(on: bool) -> void:
		watches = on
		Settings.write("view", "watch_fights", on))
	_side.add_child(watch)


## ประกาศติดอยู่: ใครลงชื่อแล้ว รออะไร และปุ่มสามปุ่ม
func _show_posting(posting: Dictionary) -> void:
	var people := _sim.postings.people_of(posting)
	_note("ติดประกาศอยู่ จ่ายคนละ %d เหรียญ" % posting.pay, Kit.INK, 14)
	_heading("ลงชื่อแล้ว %d จาก %d คน" % [people.size(), posting.want], 17)
	_add_faces(people, maxi(posting.want - people.size(), 0))
	var status := _note("", Kit.TITLE, 14)
	_refreshers.append(func() -> void: status.text = status_of(_sim, posting))
	_show_chance(people)
	if Postings.is_fight(_kind):
		_add_watch()
	var go := _button("ไปเลย", Kit.glyph(&"next"), func() -> void: _sim.postings.go_now(posting), true)
	go.disabled = people.is_empty()
	go.tooltip_text = "ออกเดินทางเดี๋ยวนี้ด้วยคนที่ลงชื่อแล้ว"
	if people.size() < posting.want and posting.pay < Postings.MOST_PAY:
		_button("เพิ่มค่าจ้าง", Kit.picture(&"coin"), func() -> void: _sim.postings.raise_pay(posting))
	_button("ปลดประกาศ", Kit.glyph(&"close"), func() -> void: _sim.postings.take_down(posting))
	for refresh in _refreshers:
		refresh.call()


func _show_mission(mission: Dictionary) -> void:
	var is_lost: bool = mission.get("lost", false) and mission.told
	_heading("มีคนไปช่วยแล้ว" if is_lost else "ออกไปแล้ว %d คน" % mission.member_names.size(), 17)
	_note(", ".join(mission.member_names), Kit.INK, 14)
	var bar := Kit.bar(&"red" if is_lost else &"blue", 10.0)
	bar.max_value = 1.0
	_side.add_child(bar)
	var where := _note("", Kit.SOFT, 14)
	_refreshers.append(func() -> void:
		bar.value = clampf(float(mission.elapsed) / maxf(float(mission.duration), 0.1), 0.0, 1.0)
		where.text = "รอชุดที่ไปช่วย" if is_lost else "กำลังเดินทางกลับ" if mission.returning else "กำลังเดินหน้าในหมอก กลับมาแล้วแผนที่จึงเปิด")
	_refreshers[-1].call()
	var gate := Town.NOWHERE
	for cell: Vector2i in mission.route:
		if not _sim.fog.is_hidden(cell):
			gate = cell
	if gate != Town.NOWHERE:
		_button("ดูทางที่ไป", Kit.glyph(&"look"), look_requested.emit.bind(gate), true)


func _show_trip(trip: Trip) -> void:
	_heading("ออกไปแล้ว %d คน" % (trip.members.size() + trip.waiting.size()), 17)
	var going: Array[Villager] = trip.members.duplicate()
	going.append_array(_sim.villagers.filter(func(who: Villager) -> bool: return who.id in trip.waiting))
	_add_faces(going)
	var where := _note("", Kit.SOFT, 14)
	_refreshers.append(func() -> void: where.text = WorldMapPanel.progress_text(trip))
	_refreshers[-1].call()
	if trip.state == Trip.State.FIGHTING:
		_button("ดูฉากสู้", Kit.glyph(&"look"), watch_requested.emit.bind(trip), true)
	elif trip.state in [Trip.State.GATHERING, Trip.State.GOING]:
		_button("เรียกกลับ", Kit.glyph(&"undo"), _sim.expeditions.call_back.bind(trip), true)
