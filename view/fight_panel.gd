class_name FightPanel
extends PanelContainer
## หน้าต่างดูฉากสู้ ปิดแล้วการสู้ยังดำเนินต่อเป็นเมฆต่อสู้ เปิดดูใหม่ได้เสมอ

signal closed

const FACE := 38.0
const VIEW := Vector2(900, 418)
const ENDING_SECONDS := 3.2

## เวลาในเกมเดินเร็วเท่าไร ฉากเดินตาม หยุดเกมฉากก็หยุด
var pace := 1.0
var _sim: Simulation
var _trip: Trip
var _view := FightView.new()
var _title: Label
var _faces := HBoxContainer.new()
var _foe_face := Kit.portrait(null, 52.0)
var _foe_bar := Kit.bar(&"red", 12.0)
var _foe_text := Kit.title("", 17)
var _our_bar := Kit.bar(&"green", 12.0)
var _over := Label.new()
var _back: Button
## จบแล้ว ค้างผลไว้ให้เห็นก่อนปิด
var _ending := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_back = Kit.button("ถอย", Kit.glyph(&"retreat"), func() -> void:
		if _trip and _trip.state == Trip.State.FIGHTING:
			_sim.expeditions.call_back(_trip), 14)
	_back.tooltip_text = "สั่งให้ทุกคนถอยกลับ"
	var small := Kit.button("เป็นเมฆต่อสู้", null, closed.emit, 14)
	small.tooltip_text = "ปิดหน้าต่างนี้ ปล่อยให้สู้กันไป จบแล้วมีใบรายงาน"
	var head := Kit.header("", closed.emit, "ปิด ปล่อยให้สู้ต่อ", Kit.glyph(&"swords"), Kit.LINE_RED, [_back, small] as Array[Control])
	_title = head.find_child("Title", true, false)
	column.add_child(head)
	column.add_child(_status())
	var frame := PanelContainer.new()
	frame.custom_minimum_size = VIEW
	frame.clip_contents = true
	frame.add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	column.add_child(frame)
	_view.setup(sim)
	frame.add_child(_view)
	_over.add_theme_font_override(&"font", preload("res://assets/fonts/title.tres"))
	_over.add_theme_font_size_override(&"font_size", 58)
	_over.add_theme_constant_override(&"outline_size", 18)
	_over.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_over.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.hide()
	frame.add_child(_over)
	sim.expeditions.fought.connect(_on_fought)
	hide()


## ซ้ายคือพลังของเรา ขวาคือที่เหลือของศัตรู
func _status() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	row.custom_minimum_size.y = 58.0
	var ours := VBoxContainer.new()
	ours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ours.alignment = BoxContainer.ALIGNMENT_CENTER
	ours.add_theme_constant_override(&"separation", 2)
	row.add_child(ours)
	_faces.add_theme_constant_override(&"separation", 3)
	ours.add_child(_faces)
	ours.add_child(_our_bar)
	row.add_child(Kit.image(Kit.glyph(&"swords"), 34.0))
	var theirs := VBoxContainer.new()
	theirs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	theirs.alignment = BoxContainer.ALIGNMENT_CENTER
	theirs.add_theme_constant_override(&"separation", 4)
	row.add_child(theirs)
	_foe_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	theirs.add_child(_foe_text)
	_foe_bar.fill_mode = ProgressBar.FILL_END_TO_BEGIN
	theirs.add_child(_foe_bar)
	row.add_child(_foe_face)
	return row


func trip() -> Trip:
	return _trip if visible else null


func watch(trip: Trip) -> void:
	_trip = trip
	_ending = 0.0
	_over.hide()
	_title.text = WorldMapPanel.trip_name(trip)
	_foe_face.texture = Portraits.of_foe(trip.foe_kind)
	for child in _faces.get_children():
		_faces.remove_child(child)
		child.queue_free()
	for who in trip.members:
		_faces.add_child(TeamPanel.face_button(who, FACE, false))
	show()
	_view.watch(trip)
	_refresh()


func _process(delta: float) -> void:
	if not visible or _trip == null:
		return
	_view.pace = pace
	if _ending > 0.0:
		_ending -= delta
		if _ending <= 0.0:
			closed.emit()
		return
	_refresh()


func _refresh() -> void:
	var health := 0.0
	for i in _trip.members.size():
		var who := _trip.members[i]
		health += who.health
		if i < _faces.get_child_count():
			var paint := (_faces.get_child(i).get_child(0) as TextureRect).material as ShaderMaterial
			paint.set_shader_parameter(&"health", who.health)
			paint.set_shader_parameter(&"grey", 0.0 if who.health > 0.0 else 0.85)
	_our_bar.value = health / maxf(_trip.members.size(), 1.0)
	var left := 0.0
	for foe in _trip.foes:
		left += maxf(foe, 0.0)
	_foe_bar.value = left / maxf(_trip.foe_count * Foe.HEALTH[_trip.foe_kind], 0.01)
	_foe_text.text = "%s เหลือ %d จาก %d%s" % [Foe.NAMES[_trip.foe_kind], _trip.foes.size(), _trip.foe_count, "  เสียงดังจนพวกมันใกล้ตามมา" if _sim.clamor.is_stirred(_trip.id) else ""]
	_back.disabled = _trip.state != Trip.State.FIGHTING


func _on_fought(trip: Trip) -> void:
	if not visible or trip != _trip:
		return
	_refresh()
	_view.finish(trip.has_won)
	_over.text = "ชนะแล้ว!" if trip.has_won else "ถอยก่อน"
	_over.add_theme_color_override(&"font_color", Color("ffd84a") if trip.has_won else Color("e6edf5"))
	_over.add_theme_color_override(&"font_outline_color", Color("5a2c10") if trip.has_won else Color("2c3644"))
	_over.show()
	_over.pivot_offset = VIEW / 2.0
	_over.scale = Vector2.ONE * 0.3
	_over.create_tween().tween_property(_over, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_ending = ENDING_SECONDS


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible and _trip:
		_trip = null
		_view.stop()
