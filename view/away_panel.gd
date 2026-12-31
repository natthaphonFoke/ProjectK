class_name AwayPanel
extends VBoxContainer
## คณะสำรวจและคาราวานที่อยู่ข้างนอก: ใครไป ทิศไหน กลับราวกี่โมง คณะที่หายยังไม่รู้จนกว่าจะเลยนัด

signal search_requested(mission: int)

const WIDTH := 262.0
const REFRESH_SECONDS := 0.5

var _sim: Simulation
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	add_theme_constant_override(&"separation", 0)
	refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()


## แต่ละกลุ่ม: title line left และ search ถ้าส่งคนไปช่วยได้ left ติดลบคือไม่รู้เวลา
static func groups(sim: Simulation) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for mission in sim.fog.missions:
		if mission.get("is_over", false):
			continue
		var names := ", ".join(mission.member_names)
		var title := "สำรวจ%s" % mission.dir_name
		if not mission.waiting.is_empty():
			found.append({"title": title, "line": names + "\nกำลังเดินออกจากเมือง", "left": 1.0})
		elif mission.lost and mission.told:
			var days := sim.fog.days_left(mission)
			found.append({"title": title, "line": "%s\nขาดการติดต่อ เสบียงเหลือ %d วัน" % [names, ceili(days)], "left": clampf(days / FogOfWar.SUPPLIES_DAYS, 0.0, 1.0), "search": int(mission.id)})
		else:
			var left := back_in(sim, mission)
			found.append({"title": title, "line": "%s\n%s" % [names, "กลับราว %s" % NewsPanel.time_text(sim.ticks + roundi(left / Simulation.STEP), sim.ticks) if left > 0.0 else "เลยเวลานัดแล้ว"], "left": clampf(left / float(mission.duration), 0.0, 1.0)})
	for trip in sim.expeditions.trips:
		if trip.kind == Trip.Kind.TRADE and trip.state != Trip.State.FIGHTING:
			found.append({"title": WorldMapPanel.trip_name(trip), "line": WorldMapPanel.progress_text(trip), "left": -1.0})
	return found


## อีกกี่วินาทีจะถึงเวลานัด คณะที่หายนับต่อเหมือนยังเดินอยู่
static func back_in(sim: Simulation, mission: Dictionary) -> float:
	var left := float(mission.duration) - float(mission.elapsed)
	return left - (sim.ticks - int(mission.lost_tick)) * Simulation.STEP if mission.lost else left


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var found := groups(_sim)
	visible = not found.is_empty()
	while get_child_count() > found.size():
		var last := get_child(-1)
		remove_child(last)
		last.queue_free()
	for i in found.size():
		if i >= get_child_count():
			add_child(_row(i > 0))
		var cell := get_child(i)
		var words := cell.get_child(0).get_child(0)
		(words.get_child(0) as Label).text = found[i].title
		(words.get_child(1) as Label).text = found[i].line
		var bar: ProgressBar = words.get_child(2)
		bar.visible = found[i].left >= 0.0
		bar.value = found[i].left
		var search: Button = cell.get_child(0).get_child(1)
		search.visible = found[i].has("search")
		search.set_meta(&"mission", found[i].get("search", 0))


func _row(has_line: bool) -> PanelContainer:
	var cell := Kit.cell(false, has_line)
	cell.custom_minimum_size.x = WIDTH
	var row := HBoxContainer.new()
	cell.add_child(row)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var title := Kit.title("", 15)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(title)
	var line := Kit.label("", 12, Kit.SOFT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size.x = WIDTH - 60.0
	words.add_child(line)
	words.add_child(Kit.bar(&"brass", 5.0))
	var search := Kit.round_button(&"search", "ส่งคนไปช่วย", Callable(), 30.0)
	search.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	search.pressed.connect(func() -> void: search_requested.emit(search.get_meta(&"mission")))
	row.add_child(search)
	return cell
