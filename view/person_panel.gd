class_name PersonPanel
extends PanelContainer
## ประวัติของคนหนึ่ง: หน้าตา นิสัย อารมณ์ เพื่อน ทักษะ และเรื่องสำคัญทั้งชีวิต

## villager เป็น null เมื่อปิด
signal watched(villager: Villager, following: bool)

const REFRESH_SECONDS := 0.5
const WIDTH := 286.0
const HISTORY_HEIGHT := 132.0
## เว้นด้านล่างไว้ให้ปุ่มธง
const BELOW := 122.0
const FRIEND_FACE := 34.0
const FACE := 66.0
const STAT_GLYPHS: Array[StringName] = [&"strength", &"agility", &"vigor", &"armor"]
const MOST_FRIENDS := 7

const DEED_NAMES: Dictionary[int, String] = {
	Battle.Deed.FOUGHT: "สู้ %d ครั้ง", Battle.Deed.FELLED: "ล้มศัตรู %d", Battle.Deed.SAVED: "ช่วยชีวิต %d คน",
	Battle.Deed.CHAMPION: "เป็นยอดนักสู้ %d ศึก", Battle.Deed.DUEL_WON: "ชนะดวล %d ครั้ง"}
const DEED_GLYPHS: Dictionary[int, StringName] = {Battle.Deed.FOUGHT: &"shield", Battle.Deed.FELLED: &"swords", Battle.Deed.SAVED: &"heart",
	Battle.Deed.CHAMPION: &"star", Battle.Deed.DUEL_WON: &"stance_press"}
const BADGES: Array[StringName] = [&"rank_wood", &"rank_bronze", &"rank_silver", &"rank_gold"]

var person: Villager
var _sim: Simulation
var _head: PanelContainer
var _face := Kit.portrait(null, FACE)
var _name := Kit.title("", 19)
var _role := Kit.label("", 12, Color(1, 1, 1, 0.88))
var _doing := Kit.label("", 13)
var _mood := Kit.image(null, 32.0)
var _name_head: BaseButton
var _follow: Button
var _traits := HFlowContainer.new()
var _thought := Kit.label("", 13)
var _purse := Kit.label("", 14)
var _bars: Dictionary[StringName, ProgressBar] = {}
var _skills: Array[Label] = []
## แรง ไว อึด และเกราะ เรียงตาม Fitness.Stat แล้วต่อด้วยเกราะ
var _fit := HBoxContainer.new()
var _stats: Array[Label] = []
var _deeds := HBoxContainer.new()
var _friends := HBoxContainer.new()
var _causes := Kit.label("", 13)
var _home := Kit.label("", 13, Kit.SOFT)
var _history := Kit.label("", 13)
var _scroll := ScrollContainer.new()
## ชิ้นที่มีเฉพาะตอนคนนี้ยังอยู่ในเมือง
var _living: Array[Control] = []
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_follow = Kit.round_button(&"look", "ให้กล้องตามดู", Callable(), 26.0)
	_follow.toggle_mode = true
	_follow.toggled.connect(func(on: bool) -> void: watched.emit(person, on))
	_name_head = Kit.round_button(&"star", "แต่งตั้งเป็นหัวหน้าหมู่บ้าน", func() -> void:
		_sim.elder.name_head(person)
		_refresh(), 26.0)
	_head = Kit.header("", close, "ปิด", null, Kit.LINE_GREEN, [_name_head, _follow] as Array[Control])
	column.add_child(_head)
	var top := _head.get_child(0)
	var old := _head.find_child("Title", true, false)
	top.remove_child(old)
	old.queue_free()
	top.add_child(Kit.face_crest(_face, FACE))
	top.move_child(top.get_child(-1), 0)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -4)
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.add_theme_color_override(&"font_color", Color.WHITE)
	_role.mouse_filter = Control.MOUSE_FILTER_PASS
	words.add_child(_name)
	words.add_child(_role)
	top.add_child(words)
	top.move_child(words, 1)
	# ตอนนี้ทำอะไร และอารมณ์
	var now := Kit.cell(false, false)
	column.add_child(now)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 8)
	now.add_child(line)
	line.add_child(_mood)
	_doing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_doing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_child(_doing)
	# สิ่งที่คิดอยู่ กับเงินเก็บ
	var mind := Kit.cell(false)
	column.add_child(mind)
	var inside := HBoxContainer.new()
	inside.add_theme_constant_override(&"separation", 6)
	mind.add_child(inside)
	inside.add_child(Kit.image(Kit.glyph(&"dream"), 20.0))
	_thought.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_thought.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_thought.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inside.add_child(_thought)
	var coins := HBoxContainer.new()
	coins.add_theme_constant_override(&"separation", 1)
	coins.tooltip_text = "เงินเก็บของตัวเอง"
	coins.mouse_filter = Control.MOUSE_FILTER_PASS
	inside.add_child(coins)
	var coin := Kit.image(Kit.picture(&"coin"), 22.0)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coins.add_child(coin)
	coins.add_child(_purse)
	var needs := Kit.cell(false)
	column.add_child(needs)
	var bars := GridContainer.new()
	bars.columns = 2
	bars.add_theme_constant_override(&"h_separation", 14)
	bars.add_theme_constant_override(&"v_separation", 3)
	needs.add_child(bars)
	for need: Array in [[&"heart", &"red"], [&"food", &"green"], [&"rest", &"green"], [&"star", &"brass"]]:
		var pair := HBoxContainer.new()
		pair.add_theme_constant_override(&"separation", 5)
		pair.mouse_filter = Control.MOUSE_FILTER_PASS
		pair.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bars.add_child(pair)
		pair.add_child(Kit.image(Kit.glyph(need[0]), 16.0))
		var bar := Kit.bar(need[1], 8.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pair.add_child(bar)
		_bars[need[0]] = bar
	var skills := HBoxContainer.new()
	skills.add_theme_constant_override(&"separation", 0)
	column.add_child(skills)
	for skill: int in Skills.Kind.values():
		var cell := Kit.cell(skill < Skills.Kind.size() - 1)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = Skills.NAMES[skill]
		skills.add_child(cell)
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override(&"separation", -4)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(stack)
		var icon := Kit.image(Kit.picture(Kit.SKILLS[skill]), 28.0)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(icon)
		var level := Kit.title("", 16)
		stack.add_child(level)
		_skills.append(level)
	_fit.add_theme_constant_override(&"separation", 0)
	column.add_child(_fit)
	for i in STAT_GLYPHS.size():
		var cell := Kit.cell(i < STAT_GLYPHS.size() - 1)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_fit.add_child(cell)
		var pair := HBoxContainer.new()
		pair.alignment = BoxContainer.ALIGNMENT_CENTER
		pair.add_theme_constant_override(&"separation", 4)
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(pair)
		var icon := Kit.image(Kit.glyph(STAT_GLYPHS[i]), 22.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(icon)
		var number := Kit.title("", 15)
		pair.add_child(number)
		_stats.append(number)
	var facts := Kit.cell(false)
	column.add_child(facts)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 4)
	facts.add_child(list)
	list.add_child(_traits)
	list.add_child(_deeds)
	list.add_child(_friends)
	list.add_child(_home)
	list.add_child(_causes)
	for label: Label in [_causes, _history, _home]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var past := Kit.cell(false)
	column.add_child(past)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	past.add_child(_scroll)
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_history)
	_living = [now, mind, needs, skills, _fit, _deeds, _friends, _home, _causes]


## following ให้กล้องไปหาและตามคนนั้นเลย
func open(villager: Villager, following: bool) -> void:
	person = villager
	_follow.set_pressed_no_signal(following)
	show()
	_refresh()
	watched.emit(person, following)


func close() -> void:
	if person:
		person = null
		hide()
		watched.emit(null, false)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if visible and person and _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var is_here := person in _sim.villagers
	_face.texture = Portraits.of(person)
	(_face.material as ShaderMaterial).set_shader_parameter(&"grey", 0.0 if is_here else 0.9)
	_name.text = person.name
	_follow.disabled = not is_here
	ApplicantPanel.fill_traits(_traits, person.traits)
	ApplicantPanel.add_mind(_traits, person)
	for part in _living:
		part.visible = is_here
	_role.text = "%s ระดับ %d" % [Heroes.NAMES[person.hero], Heroes.level_of(person)] if Heroes.is_hero(person) else _trade_text()
	_role.tooltip_text = "%s\n%s" % [Heroes.SKILL_NAMES[person.hero], Heroes.HINTS[person.hero]] if Heroes.is_hero(person) else ""
	if person.craze != -1 and not Heroes.is_hero(person):
		_role.text = (_role.text + "\n" if person.trade != -1 or person.post != &"" else "") + _craze_text()
	if _sim.elder.is_head(person):
		_role.text = "หัวหน้าหมู่บ้าน  " + _role.text
	_name_head.visible = _sim.elder.enabled and is_here and not _sim.elder.is_head(person)
	if not is_here:
		_role.text = (_role.text + " ไม่อยู่แล้ว").strip_edges()
	else:
		_show_life()
	var lines := PackedStringArray()
	for event in person.history:
		lines.append("%s  %s" % [Chronicle.day_name(event.tick), Memories.text(event)])
	lines.reverse()
	_history.text = "\n".join(lines) if lines else "ยังไม่มีเรื่องสำคัญ"
	_scroll.custom_minimum_size.y = 0.0
	var room := get_viewport_rect().size.y - BELOW - global_position.y - get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(lines.size() * 22.0, 22.0, clampf(room, 44.0, HISTORY_HEIGHT))
	reset_size()


## งานประจำกับจำนวนวันที่ทำต่อเนื่อง
func _trade_text() -> String:
	var text := _job_text()
	return text + "  " + Shifts.NAMES[person.shift] if person.shift != Villager.Shift.DAY and person in _sim.villagers else text


func _job_text() -> String:
	if person.post != &"":
		return Shops.title_of(person) + ("  %d วัน" % person.post_days if person.post_days > 0 else "")
	if person.trade == -1:
		return "ยังไม่มีงานประจำ" if person in _sim.villagers else ""
	return Jobs.TITLES[person.trade] + ("  %d วันติดต่อกัน" % person.trade_days if person.trade_days > 0 else "")


## คลั่งวิชาอะไร ฝึกถึงไหน และเป็นศิษย์ของใคร
func _craze_text() -> String:
	var text := Obsession.title_of(person)
	if person.is_master or text == "":
		return text
	var mentor := _sim.obsession.mentor_of(person)
	return "%s ฝึกไปแล้ว %d%%%s" % [text, int(person.mastery * 100.0), " ศิษย์ของ " + mentor.name if mentor else ""]


func _show_life() -> void:
	_thought.text = _sim.minds.thought(person)
	_purse.text = str(person.purse)
	var reason := VillagerPanel.reason_text(person)
	_doing.text = VillagerPanel.activity(person) + (" เพราะ" + reason if reason else "")
	_mood.texture = Kit.mood_picture(person.mood)
	_mood.tooltip_text = "อารมณ์: %s" % Memories.level_name(person.mood)
	_bars[&"heart"].value = person.health
	(_bars[&"heart"].get_parent() as Control).tooltip_text = "พลังชีวิต %d%%" % roundi(person.health * 100.0)
	VillagerPanel.fill_need(_bars[&"food"], person.hunger, Needs.HUNGRY)
	(_bars[&"food"].get_parent() as Control).tooltip_text = "หิว %d%%" % roundi(person.hunger * 100.0)
	VillagerPanel.fill_need(_bars[&"rest"], person.tiredness, 1.0)
	(_bars[&"rest"].get_parent() as Control).tooltip_text = "เหนื่อย %d%%" % roundi(person.tiredness * 100.0)
	var ready := Heroes.readiness(person)
	var path: Control = _bars[&"star"].get_parent()
	path.visible = not Heroes.is_hero(person) and ready > 0.0
	_bars[&"star"].value = ready
	path.tooltip_text = _path_text(ready)
	for skill: int in Skills.Kind.values():
		_skills[skill].text = str(person.skill_level(skill))
		Kit.tint(_skills[skill], Kit.TITLE if person.best_skill() == skill else Kit.SOFT)
	_show_fitness()
	_show_deeds()
	_show_friends()
	var housemates := _sim.villagers.filter(func(v: Villager) -> bool: return v.home == person.home and v != person)
	if _sim.town.buildings[person.home].type != BuildingTypes.COTTAGE:
		_home.text = "พักที่ศาลากลาง ยังไม่มีบ้าน"
	else:
		_home.text = "อยู่บ้านเดียวกับ " + ", ".join(housemates.map(func(v: Villager) -> String: return v.name))
		_home.visible = not housemates.is_empty()
	var causes := VillagerPanel.mood_text(_sim, person, 3)
	if Departures.is_considering(person):
		causes = "กำลังคิดจะย้ายออก\n" + causes
	_causes.text = causes.strip_edges()
	Kit.tint(_causes, Kit.BAD if Departures.is_considering(person) else Kit.INK)
	_causes.visible = _causes.text != ""


## ตัวเลขสีเขียวคือกำลังเก่งขึ้นชั่วคราวจากจานพิเศษ
func _show_fitness() -> void:
	_fit.visible = _sim.fitness.enabled
	if not _fit.visible:
		return
	for stat: int in Fitness.Stat.values():
		var hint := "%s %.1f จาก %d\n%s" % [Fitness.NAMES[stat], person.trained(stat), int(Fitness.MOST), Fitness.HINTS[stat]]
		if stat == Fitness.Stat.STRENGTH and person.tonic_left > 0.0:
			hint += "\nดื่มยาเพิ่มแรง เพิ่มอีก %d แต้มชั่วคราว" % int(Potions.TONIC)
		if person.boost == stat:
			hint += "\nกิน%sมา เพิ่มอีก %d แต้มชั่วคราว" % [Fitness.DISHES[stat], int(Fitness.BOOST)]
		_show_stat(stat, str(int(person.stat(stat))), hint, Kit.GOOD if person.stat(stat) > person.trained(stat) else Kit.TITLE if person.trained(stat) >= 1.0 else Kit.SOFT)
	var gear := Fitness.GEAR_NAMES[person.gear]
	if person.gear > 0:
		gear += "\nโดนตีเจ็บเหลือ %d%% ตีแรงขึ้น %d%%" % [roundi(Fitness.GEAR_TOUGH[person.gear] * 100.0), roundi(Fitness.GEAR_DAMAGE[person.gear] * 100.0 - 100.0)]
	if _sim.fitness.wants_gear(person):
		gear += "\nขั้นต่อไป %s ราคา %d เหรียญ ซื้อที่ร้านดาบและเกราะ" % [Fitness.GEAR_NAMES[person.gear + 1], _sim.fitness.gear_price(person)]
	if person.has_coat:
		gear += "\nใส่%s เกราะ +1 เจ็บเหลือ %d%% และไม่หนาวหน้าหนาว" % [Fitness.COAT_NAME, roundi(Fitness.COAT_TOUGH * 100.0)]
	var armor := Fitness.armor_of(person)
	_show_stat(Fitness.Stat.size(), str(armor), gear, Kit.TITLE if armor > 0 else Kit.SOFT)
	(_purse.get_parent() as Control).tooltip_text = "เงินเก็บของตัวเอง\n" + _life_text()


func _show_stat(i: int, text: String, hint: String, color: Color) -> void:
	_stats[i].text = text
	Kit.tint(_stats[i], color)
	(_fit.get_child(i) as Control).tooltip_text = hint


## คุณภาพชีวิตและที่มา
func _life_text() -> String:
	var life := _sim.fitness.life_of(person)
	return "คุณภาพชีวิต %d%%\nบ้าน %d  อาหาร %d  บริการ %d" % [roundi(_sim.fitness.quality_of(person) * 100.0), roundi(life.home * 100.0), roundi(life.food * 100.0), roundi(life.care * 100.0)]


## ใกล้เป็นฮีโร่ทางไหนแค่ไหน
func _path_text(ready: float) -> String:
	if ready >= 1.0:
		return "พร้อมเป็นฮีโร่แล้ว" + (" รอที่ว่าง (เมืองนี้มีได้ %d คน)" % _sim.heroes.limit() if _sim.heroes.count() >= _sim.heroes.limit() else "")
	return "เส้นทางสู่ฮีโร่ %d%%\nสู้และช่วยคน %d%%\nงานประจำ %d%%\nฝึกและดูแลตัวเอง %d%%" % [floori(ready * 100.0), floori(Heroes.by_deeds(person) * 100.0),
		floori(Heroes.by_work(person) * 100.0), floori(Heroes.by_investment(person) * 100.0)]


func _show_deeds() -> void:
	_clear(_deeds)
	if Guild.is_member(person):
		var badge := Kit.image(Kit.glyph(BADGES[person.rank]), 24.0)
		badge.tooltip_text = "สมาชิกกิลด์นักผจญภัย %s ผลงาน %d%s" % [Guild.RANKS[person.rank], int(person.glory),
			"\nอีก %d ได้%s" % [Guild.short_of(person), Guild.RANKS[person.rank + 1]] if Guild.short_of(person) > 0 else ""]
		_deeds.add_child(badge)
	for kind: Potions.Kind in Potions.Kind.values():
		if Potions.carried(person, kind) > 0:
			var bottle := Kit.image(Kit.potion(kind), 20.0)
			bottle.tooltip_text = "พก%s\n%s" % [Potions.NAMES[kind], Potions.HINTS[kind]]
			_deeds.add_child(bottle)
			_deeds.add_child(Kit.label(str(Potions.carried(person, kind)), 14))
	for deed: int in DEED_NAMES:
		if person.deeds.has(deed):
			var icon := Kit.image(Kit.glyph(DEED_GLYPHS[deed]), 20.0)
			icon.tooltip_text = DEED_NAMES[deed] % person.deeds[deed]
			_deeds.add_child(icon)
			_deeds.add_child(Kit.label(str(person.deeds[deed]), 14))
	_deeds.visible = _deeds.get_child_count() > 0


## หน้าเพื่อนเรียงต่อกัน คนที่ไม่ถูกกันอยู่ท้ายแถวและเป็นสีจาง
func _show_friends() -> void:
	_clear(_friends)
	var friends := _sim.bonds.friends_of(person).slice(0, MOST_FRIENDS)
	var rivals := _sim.bonds.rivals_of(person).slice(0, MOST_FRIENDS - friends.size())
	if friends:
		_friends.add_child(Kit.image(Kit.glyph(&"heart"), 18.0))
	for other: Villager in friends + rivals:
		if other == (rivals[0] if rivals else null):
			_friends.add_child(Kit.image(Kit.glyph(&"close"), 15.0))
		var face := Kit.portrait(other, FRIEND_FACE)
		face.tooltip_text = "%s (%s)" % [other.name, "ไม่ถูกกัน" if other in rivals else "เพื่อนรัก" if _sim.bonds.between(person, other) >= Bonds.CLOSE else "เพื่อน"]
		(face.material as ShaderMaterial).set_shader_parameter(&"grey", 0.8 if other in rivals else 0.0)
		_friends.add_child(face)
	_friends.visible = _friends.get_child_count() > 0


static func _clear(box: Container) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
