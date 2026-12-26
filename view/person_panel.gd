class_name PersonPanel
extends PanelContainer
## ประวัติของคนหนึ่ง: นิสัย อารมณ์ เพื่อน ทักษะ และเรื่องสำคัญทั้งชีวิต

## villager เป็น null เมื่อปิด
signal watched(villager: Villager, following: bool)

const REFRESH_SECONDS := 0.5
const WIDTH := 330.0
const HISTORY_HEIGHT := 190.0

const DEED_NAMES: Dictionary[int, String] = {
	Battle.Deed.FOUGHT: "สู้ %d ครั้ง", Battle.Deed.FELLED: "ล้มศัตรู %d", Battle.Deed.SAVED: "ช่วยชีวิต %d คน"}

var person: Villager
var _sim: Simulation
var _name := Label.new()
var _follow := Button.new()
var _about := Label.new()
var _history := Label.new()
var _scroll := ScrollContainer.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.add_theme_font_size_override(&"font_size", 19)
	top.add_child(_name)
	_follow.text = "ตามดู"
	_follow.toggle_mode = true
	_follow.focus_mode = Control.FOCUS_NONE
	_follow.toggled.connect(func(on: bool) -> void: watched.emit(person, on))
	top.add_child(_follow)
	var close_button := Button.new()
	close_button.text = "ปิด"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(close)
	top.add_child(close_button)
	for label: Label in [_about, _history]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override(&"font_size", 14)
	column.add_child(_about)
	var heading := Label.new()
	heading.text = "เรื่องราวที่ผ่านมา"
	heading.modulate = Color("ffd24a")
	column.add_child(heading)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(_scroll)
	_history.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_history)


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
	_name.text = person.name if is_here else person.name + " (ไม่อยู่แล้ว)"
	_follow.disabled = not is_here
	_about.text = _about_text() if is_here else Traits.text(person.traits)
	var lines := PackedStringArray()
	for event in person.history:
		lines.append("วันที่ %d  %s" % [Simulation.day_at(event.tick), Memories.text(event)])
	lines.reverse()
	_history.text = "\n".join(lines) if lines else "ยังไม่มีเรื่องสำคัญ"
	_scroll.custom_minimum_size.y = minf(lines.size() * 23.0, HISTORY_HEIGHT)
	reset_size()


func _about_text() -> String:
	var lines := PackedStringArray()
	if Heroes.is_hero(person):
		lines.append("★ %s ระดับ %d  (%s)" % [Heroes.NAMES[person.hero], Heroes.level_of(person), Heroes.SKILL_NAMES[person.hero]])
		lines.append(Heroes.HINTS[person.hero])
	elif Heroes.readiness(person) > 0.0:
		lines.append("เส้นทางสู่ฮีโร่ %d%%" % floori(Heroes.readiness(person) * 100.0))
	var reason := VillagerPanel.reason_text(person)
	lines.append(VillagerPanel.activity(person) + (" เพราะ" + reason if reason else ""))
	lines.append("นิสัย: %s" % Traits.text(person.traits))
	var skills := PackedStringArray()
	for skill: int in Skills.Kind.values():
		skills.append("%s %d" % [Skills.NAMES[skill], person.skill_level(skill)])
	lines.append("ทักษะ: %s" % "  ".join(skills))
	lines.append("หิว %d%%  เหนื่อย %d%%" % [roundi(person.hunger * 100.0), roundi(person.tiredness * 100.0)])
	if person.health < 0.995:
		lines.append("พลังชีวิต %d%%" % roundi(person.health * 100.0))
	var deeds := PackedStringArray()
	for deed: int in DEED_NAMES:
		if person.deeds.has(deed):
			deeds.append(DEED_NAMES[deed] % person.deeds[deed])
	if deeds:
		lines.append("วีรกรรม: " + "  ".join(deeds))
	var housemates := _sim.villagers.filter(func(v: Villager) -> bool: return v.home == person.home and v != person)
	if _sim.town.buildings[person.home].type != BuildingTypes.COTTAGE:
		lines.append("พักที่ศาลากลาง ยังไม่มีบ้าน")
	elif housemates:
		lines.append("อยู่บ้านเดียวกับ " + ", ".join(housemates.map(func(v: Villager) -> String: return v.name)))
	var bonds := VillagerPanel.bonds_text(_sim, person, 4)
	if bonds:
		lines.append(bonds)
	lines.append("อารมณ์: %s" % Memories.level_name(person.mood))
	lines.append(VillagerPanel.mood_text(_sim, person, 5))
	if Departures.is_considering(person):
		lines.append("กำลังคิดจะย้ายออก")
	return "\n".join(lines)
