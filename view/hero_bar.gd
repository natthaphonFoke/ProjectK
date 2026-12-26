class_name HeroBar
extends VBoxContainer
## รายชื่อฮีโร่มุมซ้ายบน กดเพื่อดูประวัติและตามกล้องไป

signal hero_chosen(villager: Villager)

const REFRESH_SECONDS := 0.5

var _sim: Simulation
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	var heroes := _sim.residents().filter(Heroes.is_hero)
	while get_child_count() < heroes.size():
		_add_button()
	for i in get_child_count():
		var button: Button = get_child(i)
		button.visible = i < heroes.size()
		if not button.visible:
			continue
		var hero: Villager = heroes[i]
		button.set_meta(&"hero", hero)
		button.text = "★ %s  %s ระดับ %d" % [hero.name, Heroes.NAMES[hero.hero], Heroes.level_of(hero)]
		if hero.health < 0.995:
			button.text += "  เลือด %d%%" % roundi(hero.health * 100.0)
		var is_away := hero not in _sim.villagers
		if is_away:
			button.text += "  (ออกเดินทาง)"
		button.disabled = is_away
		button.tooltip_text = "%s\n%s" % [VillagerPanel.activity(hero), Heroes.HINTS[hero.hero]]
		button.modulate = Color("ff9a86") if hero.health < Battle.FIT else Color("ffe08a")


func _add_button() -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override(&"font_size", 14)
	button.pressed.connect(func() -> void: hero_chosen.emit(button.get_meta(&"hero")))
	add_child(button)
