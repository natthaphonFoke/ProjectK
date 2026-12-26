class_name WorldMapPanel
extends PanelContainer
## หน้าต่างแผนที่โลก ซ้ายคือโต๊ะแผนที่ ขวาคือรายละเอียดของที่ที่เลือกและแบบฟอร์มส่งคน

const REFRESH_SECONDS := 0.4
const SIDE_WIDTH := 330.0
const ERROR_TEXT: Dictionary[int, String] = {
	Expeditions.SendError.OK: "", Expeditions.SendError.NOBODY: "เลือกคนที่จะไปก่อน", Expeditions.SendError.TOO_MANY: "ไปได้ไม่เกิน 10 คน",
	Expeditions.SendError.NEEDED_AT_HOME: "ต้องเหลือคนอยู่เมืองอย่างน้อย 4 คน", Expeditions.SendError.NOT_FIT: "มีคนที่ยังไปไม่ไหว",
	Expeditions.SendError.NO_FOOD: "อาหารไม่พอเอาไปกินระหว่างทาง", Expeditions.SendError.NO_GOODS: "เลือกของที่จะเอาไปขายก่อน",
	Expeditions.SendError.TOO_HEAVY: "ของหนักเกินไป หนึ่งคนขนได้ 20", Expeditions.SendError.QUIET: "ที่นี่สงบอยู่ ยังไม่มีอะไรให้ปราบ",
	Expeditions.SendError.ALREADY_THERE: "มีกลุ่มของเราไปที่นี่แล้ว", Expeditions.SendError.NOT_ENOUGH_HANDS: "คนไม่พอหามคนเจ็บกลับ",
	Expeditions.SendError.NO_WAY_OUT: "ไม่มีทางออกจากเมือง",
}
const ODDS_COLORS: Array[Color] = [Color("ff7a66"), Color("ffd24a"), Color("c8e08a"), Color("9be27a")]
const STATE_TEXT: Array[String] = ["กำลังเดินไปขอบเมือง", "กำลังไป", "กำลังสู้", "รอคนไปช่วย", "กำลังกลับ"]
const KIND_TEXT: Array[String] = ["คาราวานไป%s", "กลุ่มปราบ%s", "กลุ่มช่วยที่%s"]

var _sim: Simulation
var _view := RealmView.new()
var _side := VBoxContainer.new()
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
	var back: StyleBoxFlat = get_theme_stylebox(&"panel").duplicate()
	back.bg_color.a = 1.0
	add_theme_stylebox_override(&"panel", back)
	var column := VBoxContainer.new()
	add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label(top, "แผนที่โลก", 20)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "ปิด (M)", hide)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override(&"separation", 12)
	column.add_child(row)
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.clip_contents = true
	row.add_child(_view)
	_view.setup(sim)
	_view.site_chosen.connect(choose)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = SIDE_WIDTH
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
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


## เลือกคนให้ก่อนตามความเหมาะสม ผู้เล่นเปลี่ยนเองได้
func _pick_best() -> void:
	_chosen.clear()
	if _site == -1:
		return
	var trips := _sim.expeditions
	var found := trips.candidates(_kind())
	var most := clampi(_sim.villagers.size() - Expeditions.KEEP_HOME, 0, Expeditions.MAX_PARTY)
	var count := 2
	match _kind():
		Trip.Kind.FIGHT:
			count = 1
			while count < most and count < found.size() \
					and Expeditions.odds_level(trips.odds(_site as Region.Place, found.slice(0, count))) < Expeditions.ODDS.size():
				count += 1
		Trip.Kind.RESCUE:
			count = trips.stranded_at(_site as Region.Place).hands_needed()
	for who in found.slice(0, mini(count, most)):
		_chosen[who.id] = true


func _people() -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return _chosen.has(who.id))


func _rebuild() -> void:
	_refreshers.clear()
	for child in _side.get_children():
		_side.remove_child(child)
		child.queue_free()
	if not visible:
		return
	if _site == -1:
		_label(_side, "เมืองของเรา", 18)
		_label(_side, "กดชื่อเมืองบนแผนที่เพื่อส่งคาราวานไปค้าขาย หรือกดรังของผู้บุกรุกเพื่อส่งคนไปปราบ รังที่ปราบแล้วจะไม่มาบุกเมืองเราหลายวัน", 14, 0.8)
	else:
		_show_site(_site as Region.Place)
	_show_trips()
	_until_refresh = 0.0


func _show_site(place: Region.Place) -> void:
	var region := _sim.region
	_label(_side, Region.NAMES[place], 18)
	_label(_side, Region.HINTS[place], 14, 0.8)
	var kind := _kind()
	if kind == Trip.Kind.RESCUE:
		var stuck := _sim.expeditions.stranded_at(place)
		var note := _label(_side, "", 15)
		note.modulate = Color("ff9a86")
		_refreshers.append(func() -> void:
			note.text = "คนของเราล้มอยู่ %d คน ต้องไปถึงภายใน %d วินาที ใช้คนอย่างน้อย %d คน" % [
				stuck.fallen().size(), ceili(stuck.time_left), stuck.hands_needed()])
	elif kind == Trip.Kind.TRADE:
		_label(_side, "ไมตรี: %s" % region.level_name(place), 15)
		_show_goods(place)
	elif region.is_quiet(place, _sim.ticks):
		var note := _label(_side, "", 15)
		note.modulate = Color("a8d8a0")
		_refreshers.append(func() -> void:
			note.text = "สงบอยู่ พวกนี้จะไม่มาบุกเมืองอีก %.1f วัน" % ((region.quiet_until[place] - _sim.ticks) * Simulation.STEP / Simulation.DAY_SECONDS))
		return
	else:
		var foe := Region.LAIR_FOES[place]
		_label(_side, "มี%s %d ตัว" % [Foe.NAMES[foe], region.foes_at(place)], 15)
		var loot := region.loot_at(place)
		_label(_side, "ชนะแล้วได้ เหรียญ %d %s" % [region.coins_at(place), " ".join(loot.keys().map(func(goods: int) -> String: return "%s %d" % [Goods.NAMES[goods], loot[goods]]))], 14, 0.8)
	_show_people(kind)
	_show_send(kind, place)


## ของที่เมืองนั้นรับซื้อ กดบวกลบเพื่อจัดของขึ้นเกวียน
func _show_goods(place: Region.Place) -> void:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 8)
	_side.add_child(grid)
	for goods: Goods.Kind in Region.WANTS[place]:
		var name_label := _label(grid, "", 14)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_button(grid, "−", _load_cart.bind(goods, -Trade.LOT))
		var amount := _label(grid, "", 15)
		amount.autowrap_mode = TextServer.AUTOWRAP_OFF
		amount.custom_minimum_size.x = 26
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_button(grid, "+", _load_cart.bind(goods, Trade.LOT))
		_refreshers.append(func() -> void:
			name_label.text = "ขาย%s (มี %d)" % [Goods.NAMES[goods], _sim.town.stock.amount(goods)]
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
	_side.add_child(flow)
	for who: Villager in _sim.expeditions.candidates(kind).slice(0, 18):
		var button := Button.new()
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", 13)
		button.button_pressed = _chosen.has(who.id)
		var best := who.best_skill()
		button.text = ("★ " if Heroes.is_hero(who) else "") + who.name
		button.tooltip_text = "%s  เลือด %d%%" % [Heroes.NAMES[who.hero] + " ระดับ %d" % Heroes.level_of(who) if Heroes.is_hero(who)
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
	var info := _label(_side, "", 14)
	var odds := _label(_side, "", 16)
	odds.visible = kind != Trip.Kind.RESCUE
	var send := _button(_side, "", _send.bind(kind, place))
	send.custom_minimum_size.y = 36
	_refreshers.append(func() -> void:
		var people := _people()
		var food := Expeditions.provisions(place, people.size())
		info.text = "เดินทางเที่ยวละ %d วินาที  ใช้อาหาร %d" % [roundi(Region.TRAVEL[place]), food]
		if kind == Trip.Kind.TRADE:
			odds.text = "ขายได้ %d เหรียญ" % trips.worth(place, _cargo)
			odds.modulate = StockBar.COIN_COLOR
			if _sim.region.sends(Foe.Kind.BANDIT, _sim.ticks):
				info.text += "\nทางอาจมีโจรดัก ปราบค่ายโจรก่อนจะปลอดภัยกว่า"
		elif kind == Trip.Kind.FIGHT and not people.is_empty():
			var level := Expeditions.odds_level(trips.odds(place, people))
			odds.text = "โอกาสชนะ: %s" % Expeditions.ODDS_NAMES[level]
			odds.modulate = ODDS_COLORS[level]
		var error := trips.check_send(kind, place, people, _cargo, _sim.ticks)
		send.disabled = error != Expeditions.SendError.OK
		send.text = ERROR_TEXT[error] if send.disabled else ["ส่งคาราวาน", "ส่งไปปราบ", "ส่งไปช่วย"][kind])


func _send(kind: Trip.Kind, place: Region.Place) -> void:
	if _sim.expeditions.send(kind, place, _people(), _sim.ticks, _cargo, _buy):
		choose(-1)


func _show_trips() -> void:
	if _sim.expeditions.trips.is_empty():
		return
	_side.add_child(HSeparator.new())
	_label(_side, "คนที่อยู่ข้างนอก", 16)
	for trip in _sim.expeditions.trips:
		var row := HBoxContainer.new()
		_side.add_child(row)
		var line := _label(row, "", 14)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var back := _button(row, "เรียกกลับ", _sim.expeditions.call_back.bind(trip))
		back.visible = trip.state in [Trip.State.GATHERING, Trip.State.GOING, Trip.State.FIGHTING]
		_refreshers.append(func() -> void:
			line.text = "%s %d คน\n%s" % [KIND_TEXT[trip.kind] % Region.NAMES[trip.place], trip.members.size() + trip.waiting.size(), _progress(trip)])


static func _progress(trip: Trip) -> String:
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


func _label(parent: Control, text: String, font_size: int, alpha := 1.0) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override(&"font_size", font_size)
	label.modulate.a = alpha
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override(&"font_size", 14)
	button.pressed.connect(action)
	parent.add_child(button)
	return button
