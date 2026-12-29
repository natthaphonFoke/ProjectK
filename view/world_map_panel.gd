class_name WorldMapPanel
extends PanelContainer
## หน้าต่างแผนที่โลก ซ้ายคือโต๊ะแผนที่ ขวาคือรายละเอียดของที่ที่เลือกและแบบฟอร์มส่งคน
## ถิ่นของศัตรูกดแล้วไปจัดทีมต่อที่ TeamPanel

signal team_requested(place: Region.Place)
signal watch_requested(trip: Trip)

const REFRESH_SECONDS := 0.4
const SIDE_WIDTH := 280.0
const ROW_HEIGHT := 50.0
const ERROR_TEXT: Dictionary[int, String] = {
	Expeditions.SendError.OK: "", Expeditions.SendError.NOBODY: "เลือกคนที่จะไปก่อน", Expeditions.SendError.TOO_MANY: "ไปได้ไม่เกิน 10 คน",
	Expeditions.SendError.NEEDED_AT_HOME: "ต้องเหลือคนอยู่เมืองอย่างน้อย 4 คน", Expeditions.SendError.NOT_FIT: "มีคนที่ยังไปไม่ไหว",
	Expeditions.SendError.NO_FOOD: "อาหารไม่พอเอาไปกินระหว่างทาง", Expeditions.SendError.NO_GOODS: "เลือกของที่จะเอาไปขายก่อน",
	Expeditions.SendError.TOO_HEAVY: "ของหนักเกินไป หนึ่งคนขนได้ 20", Expeditions.SendError.QUIET: "ที่นี่สงบอยู่ ยังไม่มีอะไรให้ปราบ",
	Expeditions.SendError.ALREADY_THERE: "มีกลุ่มของเราไปที่นี่แล้ว", Expeditions.SendError.NOT_ENOUGH_HANDS: "คนไม่พอหามคนเจ็บกลับ",
	Expeditions.SendError.NO_WAY_OUT: "ไม่มีทางเดินไปถึง", Expeditions.SendError.GONE: "ฝูงนี้ไปแล้ว",
}
const STATE_TEXT: Array[String] = ["กำลังเดินไปขอบเมือง", "กำลังไป", "กำลังสู้", "รอคนไปช่วย", "กำลังกลับ"]
const KIND_TEXT: Array[String] = ["คาราวานไป%s", "กลุ่มบุก%s", "กลุ่มช่วยที่%s", "กลุ่มไล่%s"]

var _sim: Simulation
var _view := RealmView.new()
var _side := VBoxContainer.new()
## ปุ่มส่งคนออกเดินทาง อยู่ใต้ส่วนที่เลื่อนได้จึงเห็นเสมอ
var _foot := VBoxContainer.new()
var _site := -1
## คนที่เลือกไว้ (หมายเลข)
var _chosen: Dictionary[int, bool] = {}
var _cargo: Dictionary[int, int] = {}
var _buy := -1
var _until_refresh := 0.0
## ป้ายและปุ่มที่ต้องอัปเดตตามเวลา
var _refreshers: Array[Callable] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	add_child(column)
	column.add_child(Kit.header("แผนที่โลก", hide, "ปิด (M)", Kit.glyph(&"map"), Kit.LINE_BLUE))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 12)
	column.add_child(row)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.clip_contents = true
	row.add_child(_view)
	_view.setup(sim)
	_view.site_chosen.connect(choose)
	_view.fight_chosen.connect(watch_requested.emit)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = SIDE_WIDTH
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var right := VBoxContainer.new()
	row.add_child(right)
	right.add_child(scroll)
	_foot.add_theme_constant_override(&"separation", 4)
	right.add_child(_foot)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_side)
	sim.expeditions.changed.connect(_rebuild)
	visibility_changed.connect(_rebuild)
	hide()


## เปิดดูที่นี้ site -1 คือเมืองเรา
func choose(site: int) -> void:
	_site = site
	_cargo.clear()
	_buy = -1
	_pick_best()
	_rebuild()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	for refresh in _refreshers:
		refresh.call()


func _kind() -> Trip.Kind:
	if _sim.expeditions.stranded_at(_site as Region.Place):
		return Trip.Kind.RESCUE
	return Trip.Kind.FIGHT if Region.is_lair(_site as Region.Place) else Trip.Kind.TRADE


static func trip_name(trip: Trip) -> String:
	return KIND_TEXT[trip.kind] % (Foe.NAMES[trip.foe_kind] if trip.kind == Trip.Kind.HUNT else Region.NAMES[trip.place])


## เลือกคนให้ก่อนตามความเหมาะสม ผู้เล่นเปลี่ยนเองได้ ทีมสู้เลือกที่ TeamPanel
func _pick_best() -> void:
	_chosen.clear()
	if _site == -1:
		return
	if _kind() == Trip.Kind.FIGHT:
		return
	var trips := _sim.expeditions
	var found := trips.candidates(_kind())
	var most := clampi(_sim.villagers.size() - Expeditions.KEEP_HOME, 0, Expeditions.MAX_PARTY)
	var count := 2
	if _kind() == Trip.Kind.RESCUE:
		count = trips.stranded_at(_site as Region.Place).hands_needed()
	for who in found.slice(0, mini(count, most)):
		_chosen[who.id] = true


func _people() -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return _chosen.has(who.id))


func _rebuild() -> void:
	_refreshers.clear()
	_foot.hide()
	for child in _foot.get_children():
		_foot.remove_child(child)
		child.queue_free()
	for child in _side.get_children():
		_side.remove_child(child)
		child.queue_free()
	if not visible:
		return
	if _site == -1:
		_show_index()
	else:
		_show_site(_site as Region.Place)
	_show_trips()
	_until_refresh = 0.0


## ดัชนีของทุกที่บนแผนที่ เมืองที่ค้าขายได้ก่อน แล้วรังของผู้บุกรุก
func _show_index() -> void:
	var table := VBoxContainer.new()
	table.add_theme_constant_override(&"separation", 0)
	_side.add_child(table)
	for lairs: bool in [false, true]:
		var head := Kit.label("ถิ่นของศัตรู" if lairs else "ค้าขาย", 12, Kit.LINE_RED if lairs else Kit.LINE_BLUE)
		head.custom_minimum_size.y = 24.0
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		table.add_child(head)
		for place: Region.Place in Region.Place.values():
			if Region.is_lair(place) == lairs:
				table.add_child(_index_row(place))


func _index_row(place: Region.Place) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"CellButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = ROW_HEIGHT
	button.pressed.connect(choose.bind(place))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6.0
	row.offset_right = -8.0
	row.add_theme_constant_override(&"separation", 8)
	button.add_child(row)
	row.add_child(_picture(place, 34.0))
	var name := Kit.title(Region.NAMES[place], 15)
	name.add_theme_color_override(&"font_color", Kit.INK)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	if Region.is_lair(place):
		var is_quiet := _sim.region.is_quiet(place, _sim.ticks)
		row.add_child(Kit.label("สงบ" if is_quiet else Foe.NAMES[Region.LAIR_FOES[place]], 12, Kit.GOOD if is_quiet else Kit.SOFT))
		if not is_quiet:
			row.add_child(Kit.title(str(_sim.region.foes_at(place)), 17))
	else:
		row.add_child(Kit.image(Kit.glyph(&"heart"), 16.0))
		var bar := Kit.bar(&"red", 6.0)
		bar.custom_minimum_size.x = 56.0
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.value = _sim.region.friendship[place]
		row.add_child(bar)
	button.tooltip_text = Region.HINTS[place]
	for part: Control in button.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return button


## ภาพเมือง ถิ่นของศัตรูเป็นหน้าของเจ้าถิ่น
static func _picture(place: Region.Place, size: float) -> TextureRect:
	if Kit.PLACES.has(place):
		return Kit.image(Kit.picture(Kit.PLACES[place]), size)
	var face := Kit.portrait(null, size)
	face.texture = Portraits.of_foe(Region.LAIR_FOES[place])
	return face


func _show_site(place: Region.Place) -> void:
	var region := _sim.region
	var head := HBoxContainer.new()
	head.add_theme_constant_override(&"separation", 8)
	_side.add_child(head)
	head.add_child(_picture(place, 58.0))
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(words)
	var name := Kit.title(Region.NAMES[place], 19)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(name)
	_label(words, Region.HINTS[place], 12, 0.8)
	var back := Kit.round_button(&"undo", "กลับไปดูทุกที่", choose.bind(-1), 28.0)
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	head.add_child(back)
	if not Region.is_lair(place):
		var scene := TextureRect.new()
		scene.texture = TownPictures.of(place)
		scene.custom_minimum_size = Vector2(SIDE_WIDTH, SIDE_WIDTH * TownPictures.SIZE.y / TownPictures.SIZE.x)
		scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		scene.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_side.add_child(scene)
		var style := _label(_side, Region.CULTURE_NAMES[Region.CULTURES[place]] + (" มีปราสาทของเจ้าเมืองใหญ่" if place == Region.CAPITAL else ""), 12, 0.8)
		style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side.add_child(Kit.divider(SIDE_WIDTH, true))
	var kind := _kind()
	if kind == Trip.Kind.RESCUE:
		var stuck := _sim.expeditions.stranded_at(place)
		var note := _label(_side, "", 15)
		Kit.tint(note, Kit.BAD)
		_refreshers.append(func() -> void:
			note.text = "คนของเราล้มอยู่ %d คน ต้องไปถึงภายใน %d วินาที ใช้คนอย่างน้อย %d คน" % [
				stuck.fallen().size(), ceili(stuck.time_left), stuck.hands_needed()])
	elif kind == Trip.Kind.TRADE:
		var friendship := HBoxContainer.new()
		friendship.alignment = BoxContainer.ALIGNMENT_CENTER
		_side.add_child(friendship)
		friendship.add_child(Kit.image(Kit.glyph(&"heart"), 20.0))
		var bar := Kit.bar(&"red", 11.0)
		bar.custom_minimum_size.x = 110.0
		bar.value = region.friendship[place]
		friendship.add_child(bar)
		friendship.add_child(Kit.label(region.level_name(place), 14))
		_show_goods(place)
	elif region.is_quiet(place, _sim.ticks):
		var note := _label(_side, "", 15)
		Kit.tint(note, Kit.GOOD)
		_refreshers.append(func() -> void:
			note.text = "สงบอยู่ พวกนี้จะไม่มาบุกเมืองอีก %.1f วัน" % ((region.quiet_until[place] - _sim.ticks) * Simulation.STEP / Simulation.DAY_SECONDS))
		return
	else:
		var foe := Region.LAIR_FOES[place]
		_side.add_child(Kit.title("%s %d" % [Foe.NAMES[foe], region.foes_at(place)], 20))
		var loot := region.loot_at(place)
		var prize := Kit.price(loot, 15, region.coins_at(place))
		prize.tooltip_text = "ได้เมื่อชนะ"
		prize.mouse_filter = Control.MOUSE_FILTER_PASS
		prize.add_child(Kit.image(Kit.glyph(&"star"), 18.0))
		prize.move_child(prize.get_child(-1), 0)
		_side.add_child(prize)
		_side.add_child(Kit.label("เดินทางเที่ยวละ %d วินาที" % roundi(Region.TRAVEL[place]), 13, Kit.SOFT))
		_foot.show()
		var go := Kit.button("จัดทีมไปสู้", Kit.glyph(&"swords"), team_requested.emit.bind(place))
		go.custom_minimum_size = Vector2(SIDE_WIDTH, 40.0)
		_foot.add_child(go)
		_refreshers.append(func() -> void:
			var is_there := _sim.expeditions.trips.any(func(trip: Trip) -> bool: return trip.kind == Trip.Kind.FIGHT and trip.place == place and trip.state != Trip.State.RETURNING)
			go.disabled = is_there
			go.text = ERROR_TEXT[Expeditions.SendError.ALREADY_THERE] if is_there else "จัดทีมไปสู้")
		return
	_show_people(kind)
	_show_send(kind, place)


## ของที่เมืองนั้นรับซื้อ กดบวกลบเพื่อจัดของขึ้นเกวียน
func _show_goods(place: Region.Place) -> void:
	for goods: Goods.Kind in Region.WANTS[place]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		_side.add_child(row)
		row.add_child(Kit.goods_icon(goods, 32.0))
		var have := Kit.label("", 14, Kit.SOFT)
		have.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(have)
		row.add_child(Kit.round_button(&"minus", "เอาลง", _load_cart.bind(goods, -Trade.LOT), 28.0))
		var amount := Kit.label("", 16)
		amount.custom_minimum_size.x = 34.0
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(amount)
		row.add_child(Kit.round_button(&"plus", "ขนไปขาย", _load_cart.bind(goods, Trade.LOT), 28.0))
		_refreshers.append(func() -> void:
			have.text = "มี %d" % _sim.town.stock.amount(goods)
			amount.text = str(_cargo.get(goods, 0)))
	var choice := OptionButton.new()
	choice.focus_mode = Control.FOCUS_NONE
	choice.add_item("ขากลับไม่ซื้ออะไร")
	for goods: Goods.Kind in Region.OFFERS[place]:
		choice.add_item("ขากลับซื้อ%sด้วยเงินที่ขายได้" % Goods.NAMES[goods])
		if goods == _buy:
			choice.select(choice.item_count - 1)
	choice.item_selected.connect(func(index: int) -> void: _buy = -1 if index == 0 else Region.OFFERS[place][index - 1])
	_side.add_child(choice)


func _load_cart(goods: Goods.Kind, change: int) -> void:
	var others := 0
	for kind in _cargo:
		if kind != goods:
			others += _cargo[kind]
	var most := mini(_sim.town.stock.amount(goods), Expeditions.MAX_PARTY * Expeditions.CARRY_EACH - others)
	_cargo[goods] = clampi(_cargo.get(goods, 0) + change, 0, most / Trade.LOT * Trade.LOT)
	if _cargo[goods] == 0:
		_cargo.erase(goods)
	# เพิ่มคนให้พอขน
	var weight: int = others + _cargo.get(goods, 0)
	for who: Villager in _sim.expeditions.candidates(Trip.Kind.TRADE):
		if _chosen.size() * Expeditions.CARRY_EACH >= weight:
			break
		_chosen[who.id] = true
	_rebuild()


func _show_people(kind: Trip.Kind) -> void:
	var title := _label(_side, "", 15)
	_refreshers.append(func() -> void: title.text = "ใครไป (%d คน)" % _people().size())
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override(&"h_separation", 4)
	flow.add_theme_constant_override(&"v_separation", 4)
	_side.add_child(flow)
	for who: Villager in _sim.expeditions.candidates(kind).slice(0, 18):
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(50.0, 50.0)
		var face := Kit.portrait(who, 44.0)
		face.position = Vector2(3.0, 3.0)
		face.size = Vector2(44.0, 44.0)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(face.material as ShaderMaterial).set_shader_parameter(&"health", who.health if who.health < 0.995 or Heroes.is_hero(who) else -1.0)
		button.add_child(face)
		button.button_pressed = _chosen.has(who.id)
		var best := who.best_skill()
		button.tooltip_text = "%s\n%s  พลังชีวิต %d%%" % [who.name, Heroes.NAMES[who.hero] + " ระดับ %d" % Heroes.level_of(who) if Heroes.is_hero(who)
			else "%s ระดับ %d" % [Skills.NAMES[best], who.skill_level(best as Skills.Kind)] if best != -1 else "ยังไม่ถนัดอะไร", roundi(who.health * 100.0)]
		button.toggled.connect(func(on: bool) -> void:
			if on:
				_chosen[who.id] = true
			else:
				_chosen.erase(who.id)
			_until_refresh = 0.0)
		flow.add_child(button)


func _show_send(kind: Trip.Kind, place: Region.Place) -> void:
	var trips := _sim.expeditions
	_foot.show()
	var info := _label(_foot, "", 14)
	var odds := _label(_foot, "", 16)
	odds.visible = kind == Trip.Kind.TRADE
	var send := _button(_foot, "", _send.bind(kind, place))
	send.custom_minimum_size.y = 36
	_refreshers.append(func() -> void:
		var people := _people()
		var food := Expeditions.provisions(place, people.size())
		info.text = "เดินทางเที่ยวละ %d วินาที  ใช้อาหาร %d" % [roundi(Region.TRAVEL[place]), food]
		if kind == Trip.Kind.TRADE:
			odds.text = "ขายได้ %d เหรียญ" % trips.worth(place, _cargo)
			Kit.tint(odds, Kit.TITLE)
			if _sim.region.sends(Foe.Kind.BANDIT, _sim.ticks):
				info.text += "\nทางอาจมีโจรดัก ปราบค่ายโจรก่อนจะปลอดภัยกว่า"
		var error := trips.check_send(kind, place, people, _cargo, _sim.ticks)
		send.disabled = error != Expeditions.SendError.OK
		send.text = ERROR_TEXT[error] if send.disabled else ["ส่งคาราวาน", "ส่งไปสู้", "ส่งไปช่วย"][kind])


func _send(kind: Trip.Kind, place: Region.Place) -> void:
	if _sim.expeditions.send(kind, place, _people(), _sim.ticks, _cargo, _buy):
		choose(-1)


func _show_trips() -> void:
	var outside := _sim.expeditions.trips.filter(func(trip: Trip) -> bool: return trip.kind != Trip.Kind.HUNT)
	if outside.is_empty():
		return
	_side.add_child(Kit.divider(170.0, true))
	_label(_side, "คนที่อยู่ข้างนอก", 16)
	for trip: Trip in outside:
		var row := HBoxContainer.new()
		_side.add_child(row)
		var line := _label(row, "", 14)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var back := Kit.round_button(&"undo", "เรียกกลับ", _sim.expeditions.call_back.bind(trip), 32.0)
		row.add_child(back)
		back.visible = trip.state in [Trip.State.GATHERING, Trip.State.GOING, Trip.State.FIGHTING]
		_refreshers.append(func() -> void:
			line.text = "%s %d คน\n%s" % [trip_name(trip), trip.members.size() + trip.waiting.size(), progress_text(trip)])


static func progress_text(trip: Trip) -> String:
	if trip.kind == Trip.Kind.HUNT and trip.state == Trip.State.GATHERING:
		return "กำลังเดินไปรวมตัว เหลือ %d คน" % trip.waiting.size()
	match trip.state:
		Trip.State.GOING:
			return "กำลังไป อีก %d วินาที" % ceili((trip.goal - trip.far) * Region.TRAVEL[trip.place])
		Trip.State.RETURNING:
			return "กำลังกลับ อีก %d วินาที" % ceili(trip.far * Region.TRAVEL[trip.place] / (Expeditions.HURT_PACE if trip.fallen() else 1.0))
		Trip.State.FIGHTING:
			return "กำลังสู้ %s เหลือ %d ยืนไหว %d คน" % [Foe.NAMES[trip.foe_kind], trip.foes.size(), trip.able().size()]
		Trip.State.STRANDED:
			return "รอคนไปช่วย อีก %d วินาที" % ceili(trip.time_left)
	return STATE_TEXT[trip.state]


func _title(text: String) -> void:
	_side.add_child(Kit.title(text, 19))


func _label(parent: Control, text: String, font_size: int, alpha := 1.0) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	if alpha < 1.0:
		Kit.tint(label, Kit.SOFT)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", 15)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
