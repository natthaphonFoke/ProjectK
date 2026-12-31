class_name AlertPanel
extends PanelContainer
## แถบเตือนภัยทางซ้ายใต้นาฬิกา อยู่บนสุดของแถวเสมอ บอกว่าเหลือผู้บุกรุกกี่ตัวและใครรอความช่วยเหลือ กดเพื่อย้ายกล้องไปดู

signal look_requested(cell: Vector2i)
signal team_requested
signal watch_requested

const REFRESH_SECONDS := 0.25

## ป้ายใหญ่กำลังบอกเรื่องเดียวกันอยู่ไหม ถ้าใช่ แถบรอขึ้นหลังป้ายหาย
var is_held := Callable()
var _sim: Simulation
var _foe_cell: PanelContainer
var _foe_text := Kit.title("", 15)
var _fallen_cell: PanelContainer
var _face := Kit.portrait(null, 34.0)
var _time := Kit.bar(&"red", 11.0)
var _fallen_text := Kit.label("", 15, Kit.BAD)
var _noise := Kit.bar(&"brass", 5.0)
var _watch: Button
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"TicketPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	add_child(row)
	row.add_child(Kit.stub(Kit.glyph(&"swords"), Kit.LINE_RED))
	_foe_cell = Kit.cell(true, false)
	row.add_child(_foe_cell)
	var foes := HBoxContainer.new()
	foes.add_theme_constant_override(&"separation", 8)
	_foe_cell.add_child(foes)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 1)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	foes.add_child(words)
	words.add_child(_foe_text)
	_noise.max_value = 1.0
	_noise.tooltip_text = "เสียงการต่อสู้ ดังเต็มแล้วพวกอื่นแถวนี้จะตามมา"
	words.add_child(_noise)
	foes.add_child(Kit.round_button(&"alert", "ตีระฆัง เรียกคนกล้ามาช่วยกันสู้", team_requested.emit, 30.0))
	_fallen_cell = Kit.cell(true, false)
	row.add_child(_fallen_cell)
	var fallen := HBoxContainer.new()
	fallen.add_theme_constant_override(&"separation", 7)
	_fallen_cell.add_child(fallen)
	fallen.add_child(_face)
	fallen.add_child(_fallen_text)
	_time.custom_minimum_size.x = 64.0
	_time.max_value = Battle.RESCUE_TIME
	fallen.add_child(_time)
	var last := Kit.cell(false, false)
	row.add_child(last)
	var ways := HBoxContainer.new()
	ways.add_theme_constant_override(&"separation", 6)
	last.add_child(ways)
	_watch = Kit.round_button(&"swords", "ดูฉากต่อสู้", watch_requested.emit, 30.0)
	ways.add_child(_watch)
	ways.add_child(Kit.round_button(&"look", "ไปดู", func() -> void:
		var cell := _where()
		if cell != Town.NOWHERE:
			look_requested.emit(cell), 30.0))
	hide()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	var lines := PackedStringArray()
	var foes := _known_foes()
	for kind: Foe.Kind in Foe.Kind.values():
		var count := foes.filter(func(enemy: Foe) -> bool: return enemy.kind == kind).size()
		if count > 0:
			lines.append("%s %d" % [Foe.NAMES[kind], count])
	_foe_cell.visible = not foes.is_empty()
	_watch.visible = _foe_cell.visible and _sim.villagers.any(func(who: Villager) -> bool: return who.task == Villager.Task.FIGHT)
	_foe_text.text = "  ".join(lines)
	_noise.value = _sim.clamor.level_of(0)
	_noise.visible = _noise.value > 0.05
	var fallen := _fallen()
	_fallen_cell.visible = not fallen.is_empty()
	if not fallen.is_empty():
		var first := fallen[0]
		_face.texture = Portraits.of(first)
		(_face.material as ShaderMaterial).set_shader_parameter(&"health", 0.0)
		_time.value = first.down_time
		_fallen_text.text = "%s%s %d วิ" % [first.name, " +%d" % (fallen.size() - 1) if fallen.size() > 1 else "", ceili(first.down_time)]
		_fallen_cell.tooltip_text = "บาดเจ็บสาหัส %d คน %s ช่วยได้อีก %d วินาที" % [fallen.size(), first.name, ceili(first.down_time)]
	visible = (_foe_cell.visible or _fallen_cell.visible) and (visible or not is_held.is_valid() or not is_held.call())
	reset_size()


## หัวขโมยที่ยังไม่มีใครเห็นและพวกที่ยังอยู่ในหมอกไม่ขึ้นเตือน ตัวที่ใกล้เมืองที่สุดมาก่อน
func _known_foes() -> Array[Foe]:
	var found := _sim.raids.foes.filter(func(enemy: Foe) -> bool: return (enemy.spotted or enemy.kind != Foe.Kind.THIEF) and not _sim.fog.is_hidden(enemy.cell()))
	found.sort_custom(func(a: Foe, b: Foe) -> bool: return a.position.distance_squared_to(_sim.world.heart) < b.position.distance_squared_to(_sim.world.heart))
	return found


## คนที่เหลือเวลาน้อยที่สุดมาก่อน
func _fallen() -> Array[Villager]:
	var found := _sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.DOWN and v.partner == 0)
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return a.down_time < b.down_time)
	return found


func _where() -> Vector2i:
	var fallen := _fallen()
	if not fallen.is_empty():
		return fallen[0].cell()
	var foes := _known_foes()
	return foes[0].cell() if not foes.is_empty() else Town.NOWHERE
