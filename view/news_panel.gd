class_name NewsPanel
extends VBoxContainer
## รายการข่าวย้อนหลังสามวัน ใหม่สุดอยู่บน กดบรรทัดที่รู้ที่เกิดเหตุแล้วกล้องไปดู

signal look_requested(cell: Vector2i)

const WIDTH := 330.0
const HIGH := 330.0

var _sim: Simulation
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()
var _is_stale := true


func setup(sim: Simulation) -> void:
	_sim = sim
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size.x = WIDTH
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_rows)
	add_child(_scroll)
	sim.news.changed.connect(func() -> void:
		_is_stale = true
		visible = not sim.news.entries.is_empty())
	visible = not sim.news.entries.is_empty()


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	_sim.news.read_all()
	if _is_stale:
		_is_stale = false
		_fill()
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, HIGH)


static func time_text(tick: int, now: int) -> String:
	var hour := fposmod(Simulation.START_HOUR + tick * Simulation.STEP * 24.0 / Simulation.DAY_SECONDS, 24.0)
	var ago := Simulation.day_at(now) - Simulation.day_at(tick)
	return "%s%02d:%02d" % ["เมื่อวาน " if ago == 1 else "%d วันก่อน " % ago if ago > 1 else "", int(hour), int(fposmod(hour, 1.0) * 60.0)]


func _fill() -> void:
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for i in range(_sim.news.entries.size() - 1, -1, -1):
		_rows.add_child(_row(_sim.news.entries[i], _rows.get_child_count() > 0))


func _row(story: Dictionary, has_line: bool) -> PanelContainer:
	var color := MessageLog.TONES[clampi(story.tone, 0, MessageLog.TONES.size() - 1)]
	var cell := Kit.cell(false, has_line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 7)
	cell.add_child(row)
	var icon := Kit.image(Kit.glyph(MessageLog.GLYPHS.get(color, &"look")), 18.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	var text := Kit.label(story.text, 13, Kit.BAD if color == Kit.BAD else Kit.INK)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	row.add_child(Kit.label(time_text(story.tick, _sim.ticks), 11, Kit.SOFT))
	for part: Control in row.get_children() + [row]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	if story.at != Town.NOWHERE:
		cell.tooltip_text = "กดเพื่อไปดูที่เกิดเหตุ"
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var click := event as InputEventMouseButton
			if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
				look_requested.emit(story.at))
	return cell
