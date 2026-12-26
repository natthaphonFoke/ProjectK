class_name HeroBar
extends VBoxContainer
## รายชื่อฮีโร่มุมซ้ายบน กดเพื่อดูประวัติและตามกล้องไป

signal hero_chosen(villager: Villager)

const REFRESH_SECONDS := 0.5

var _sim: Simulation
var _until_refresh := 0.0
var _buttons: Array[Button] = []
var _away := Button.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	_dress(_away)
	_away.disabled = true
	_away.hide()
	add_child(_away)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	# คนที่เดินทางอยู่สั่งอะไรไม่ได้ รวมเป็นบรรทัดเดียว ไม่บังหน้าจอ
	var heroes := _sim.villagers.filter(Heroes.is_hero)
	var away := _sim.residents().filter(func(who: Villager) -> bool: return Heroes.is_hero(who) and who not in heroes)
	while _buttons.size() < heroes.size():
		_add_button()
	for i in _buttons.size():
		var button := _buttons[i]
		button.visible = i < heroes.size()
		if not button.visible:
			continue
		var hero: Villager = heroes[i]
		button.set_meta(&"hero", hero)
		button.text = "★ %s  %s %d" % [hero.name, Heroes.NAMES[hero.hero], Heroes.level_of(hero)]
		if hero.health < 0.995:
			button.text += "  เลือด %d%%" % roundi(hero.health * 100.0)
		button.tooltip_text = "%s ระดับ %d\n%s\n%s" % [Heroes.NAMES[hero.hero], Heroes.level_of(hero), VillagerPanel.activity(hero), Heroes.HINTS[hero.hero]]
		button.modulate = Color("ff9a86") if hero.health < Battle.FIT else Color("ffe08a")
	_away.visible = not away.is_empty()
	_away.text = "★ ออกเดินทางอยู่ %d คน" % away.size()
	_away.tooltip_text = "\n".join(away.map(func(who: Villager) -> String: return "%s %s ระดับ %d" % [who.name, Heroes.NAMES[who.hero], Heroes.level_of(who)]))


func _add_button() -> void:
	var button := Button.new()
	_dress(button)
	button.pressed.connect(func() -> void: hero_chosen.emit(button.get_meta(&"hero")))
	_buttons.append(button)
	add_child(button)
	move_child(_away, -1)


static func _dress(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.add_theme_font_size_override(&"font_size", 13)
