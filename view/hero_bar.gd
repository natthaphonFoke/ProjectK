class_name HeroBar
extends GridContainer
## ภาพหน้าฮีโร่มุมซ้ายบน วงแหวนคือพลังชีวิต ตัวเลขคือระดับ กดเพื่อดูประวัติและตามกล้องไป

signal hero_chosen(villager: Villager)

const REFRESH_SECONDS := 0.5
const SIZE := 52.0

var _sim: Simulation
var _until_refresh := 0.0
var _buttons: Array[Button] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	columns = 5
	add_theme_constant_override(&"h_separation", 6)
	add_theme_constant_override(&"v_separation", 6)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	# คนที่เดินทางอยู่สั่งอะไรไม่ได้ อยู่ท้ายแถวและเป็นสีจาง
	var heroes := _sim.villagers.filter(Heroes.is_hero)
	var here := heroes.size()
	heroes.append_array(_sim.residents().filter(func(who: Villager) -> bool: return Heroes.is_hero(who) and who not in heroes))
	while _buttons.size() < heroes.size():
		_add_button()
	for i in _buttons.size():
		_buttons[i].visible = i < heroes.size()
		if _buttons[i].visible:
			_fill(_buttons[i], heroes[i], i < here)


func _fill(button: Button, hero: Villager, is_here: bool) -> void:
	var face: TextureRect = button.get_child(0)
	if button.get_meta(&"hero", null) != hero:
		button.set_meta(&"hero", hero)
	face.texture = Portraits.of(hero)
	(face.material as ShaderMaterial).set_shader_parameter(&"health", hero.health)
	(face.material as ShaderMaterial).set_shader_parameter(&"grey", 0.0 if is_here else 0.85)
	button.disabled = not is_here
	button.modulate.a = 1.0 if is_here else 0.75
	(button.get_child(1).get_child(0) as Label).text = str(Heroes.level_of(hero))
	button.tooltip_text = "%s\n%s ระดับ %d  พลังชีวิต %d%%\n%s\n%s" % [hero.name, Heroes.NAMES[hero.hero], Heroes.level_of(hero), roundi(hero.health * 100.0),
		VillagerPanel.activity(hero) if is_here else "ออกเดินทางอยู่", Heroes.HINTS[hero.hero]]


func _add_button() -> void:
	var button := Button.new()
	button.theme_type_variation = &"PlainButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(SIZE, SIZE)
	button.pressed.connect(func() -> void: hero_chosen.emit(button.get_meta(&"hero")))
	var face := Kit.portrait(null, SIZE)
	face.size = Vector2(SIZE, SIZE)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(face)
	var badge := PanelContainer.new()
	badge.theme_type_variation = &"NotePanel"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.position = Vector2(SIZE - 21.0, SIZE - 19.0)
	badge.add_child(Kit.label("", 12, Kit.TITLE))
	button.add_child(badge)
	_buttons.append(button)
	add_child(button)
