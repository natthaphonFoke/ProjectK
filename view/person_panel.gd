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
const MOST_FRIENDS := 7

const DEED_NAMES: Dictionary[int, String] = {
	Battle.Deed.FOUGHT: "สู้ %d ครั้ง", Battle.Deed.FELLED: "ล้มศัตรู %d", Battle.Deed.SAVED: "ช่วยชีวิต %d คน"}
const DEED_GLYPHS: Dictionary[int, StringName] = {Battle.Deed.FOUGHT: &"shield", Battle.Deed.FELLED: &"swords", Battle.Deed.SAVED: &"heart"}

var person: Villager
var _sim: Simulation
var _face := Kit.portrait(null, 84.0)
var _name := Kit.label("", 20, Kit.TITLE)
var _role := Kit.label("", 14)
var _doing := Kit.label("", 13, Kit.SOFT)
var _mood := Kit.image(null, 34.0)
var _follow: Button
var _traits := HBoxContainer.new()
var _bars: Dictionary[StringName, ProgressBar] = {}
var _skills: Array[Label] = []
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
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 5)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	column.add_child(top)
	top.add_child(_face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_theme_constant_override(&"separation", 0)
	top.add_child(words)
	words.add_child(_name)
	words.add_child(_role)
	_role.mouse_filter = Control.MOUSE_FILTER_PASS
	_role.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(_doing)
	_doing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var buttons := VBoxContainer.new()
	top.add_child(buttons)
	buttons.add_child(Kit.round_button(&"close", "ปิด", close, 28.0))
	_follow = Kit.round_button(&"look", "ให้กล้องตามดู", Callable(), 28.0)
	_follow.toggle_mode = true
	_follow.toggled.connect(func(on: bool) -> void: watched.emit(person, on))
	buttons.add_child(_follow)
	column.add_child(_traits)
	var state := HBoxContainer.new()
	state.add_theme_constant_override(&"separation", 10)
	column.add_child(state)
	state.add_child(_mood)
	var bars := VBoxContainer.new()
	bars.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars.add_theme_constant_override(&"separation", 2)
	state.add_child(bars)
	for need: Array in [[&"heart", &"red"], [&"food", &"green"], [&"rest", &"green"], [&"star", &"brass"]]:
		var line := HBoxContainer.new()
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		bars.add_child(line)
		line.add_child(Kit.image(Kit.glyph(need[0]), 16.0))
		var bar := Kit.bar(need[1], 10.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(bar)
		_bars[need[0]] = bar
	var skills := HBoxContainer.new()
	skills.alignment = BoxContainer.ALIGNMENT_CENTER
	skills.add_theme_constant_override(&"separation", 3)
	column.add_child(skills)
	for skill: int in Skills.Kind.values():
		var icon := Kit.image(Kit.picture(Kit.SKILLS[skill]), 30.0)
		icon.tooltip_text = Skills.NAMES[skill]
		skills.add_child(icon)
		var level := Kit.label("", 15)
		level.custom_minimum_size.x = 18.0
		skills.add_child(level)
		_skills.append(level)
	column.add_child(_deeds)
	column.add_child(_friends)
	column.add_child(_home)
	column.add_child(_causes)
	for label: Label in [_causes, _history, _home]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(Kit.divider(170.0, true))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_history)
	_living = [_doing, state, skills, _deeds, _friends, _home, _causes]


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
	for part in _living:
		part.visible = is_here
	_role.visible = Heroes.is_hero(person) or not is_here
	_role.text = "%s ระดับ %d" % [Heroes.NAMES[person.hero], Heroes.level_of(person)] if Heroes.is_hero(person) else ""
	_role.tooltip_text = "%s\n%s" % [Heroes.SKILL_NAMES[person.hero], Heroes.HINTS[person.hero]] if Heroes.is_hero(person) else ""
	if not is_here:
		_role.text = (_role.text + " ไม่อยู่แล้ว").strip_edges()
	else:
		_show_life()
	var lines := PackedStringArray()
	for event in person.history:
		lines.append("วันที่ %d  %s" % [Simulation.day_at(event.tick), Memories.text(event)])
	lines.reverse()
	_history.text = "\n".join(lines) if lines else "ยังไม่มีเรื่องสำคัญ"
	_scroll.custom_minimum_size.y = 0.0
	var room := get_viewport_rect().size.y - BELOW - global_position.y - get_combined_minimum_size().y
	_scroll.custom_minimum_size.y = clampf(lines.size() * 22.0, 22.0, clampf(room, 44.0, HISTORY_HEIGHT))
	reset_size()


func _show_life() -> void:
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
	path.tooltip_text = "เส้นทางสู่ฮีโร่ %d%%" % floori(ready * 100.0)
	for skill: int in Skills.Kind.values():
		_skills[skill].text = str(person.skill_level(skill))
		Kit.tint(_skills[skill], Kit.TITLE if person.best_skill() == skill else Kit.SOFT)
	_show_deeds()
	_show_friends()
	var housemates := _sim.villagers.filter(func(v: Villager) -> bool: return v.home == person.home and v != person)
	if _sim.town.buildings[person.home].type != BuildingTypes.COTTAGE:
		_home.text = "พักที่ศาลากลาง ยังไม่มีบ้าน"
	else:
		_home.text = "อยู่บ้านเดียวกับ " + ", ".join(housemates.map(func(v: Villager) -> String: return v.name))
		_home.visible = not housemates.is_empty()
	var causes := VillagerPanel.mood_text(_sim, person, 4)
	if Departures.is_considering(person):
		causes = "กำลังคิดจะย้ายออก\n" + causes
	_causes.text = causes.strip_edges()
	Kit.tint(_causes, Kit.BAD if Departures.is_considering(person) else Kit.INK)
	_causes.visible = _causes.text != ""


func _show_deeds() -> void:
	_clear(_deeds)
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
