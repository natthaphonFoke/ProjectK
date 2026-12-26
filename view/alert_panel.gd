class_name AlertPanel
extends PanelContainer
## แถบเตือนภัยใต้แถบคลัง บอกว่าเหลือผู้บุกรุกกี่ตัวและใครรอความช่วยเหลือ กดเพื่อย้ายกล้องไปดู

signal look_requested(cell: Vector2i)

const REFRESH_SECONDS := 0.25

var _sim: Simulation
var _text := Label.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	add_child(row)
	_text.modulate = Color("ff9a86")
	row.add_child(_text)
	var button := Button.new()
	button.text = "ไปดู"
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func() -> void:
		var cell := _where()
		if cell != Town.NOWHERE:
			look_requested.emit(cell))
	row.add_child(button)
	hide()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	var lines := PackedStringArray()
	var foes := _known_foes()
	if not foes.is_empty():
		for kind: Foe.Kind in Foe.Kind.values():
			var count := foes.filter(func(enemy: Foe) -> bool: return enemy.kind == kind).size()
			if count > 0:
				lines.append("%s %d %s" % [Foe.NAMES[kind], count, "คน" if kind in [Foe.Kind.BANDIT, Foe.Kind.THIEF] else "ตัว"])
	var fallen := _fallen()
	if not fallen.is_empty():
		var least: float = fallen.map(func(v: Villager) -> float: return v.down_time).min()
		lines.append("บาดเจ็บสาหัส %d คน ช่วยได้อีก %d วินาที" % [fallen.size(), ceili(least)])
	visible = not lines.is_empty()
	_text.text = "  ".join(lines)
	reset_size()


## หัวขโมยที่ยังไม่มีใครเห็นไม่ขึ้นเตือน
func _known_foes() -> Array[Foe]:
	return _sim.raids.foes.filter(func(enemy: Foe) -> bool: return enemy.spotted or enemy.kind != Foe.Kind.THIEF)


func _fallen() -> Array[Villager]:
	return _sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.DOWN and v.partner == 0)


func _where() -> Vector2i:
	var fallen := _fallen()
	if not fallen.is_empty():
		return fallen[0].cell()
	var foes := _known_foes()
	return foes[0].cell() if not foes.is_empty() else Town.NOWHERE
