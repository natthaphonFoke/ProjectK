class_name ScoutPanel
extends PanelContainer
## หน้าต่างประกาศรับสมัครและจ้างคณะสำรวจออกฝ่าหมอก
## เลือกทิศทาง ปรับค่าจ้าง ดูว่าชาวบ้านคนไหนยอมเสี่ยงชีวิตเพราะนิสัย/อารมณ์/เพื่อนสนิท และอ่านรายงานเมื่อคณะกลับมา

signal look_requested(cell: Vector2i)

const WIDTH := 380.0
const BOUNTIES: Array[int] = [5, 10, 15, 25]

var _sim: Simulation
var _dir_idx := 0
var _bounty := FogOfWar.DEFAULT_BOUNTY
## คณะที่หายซึ่งกำลังจะส่งคนไปช่วย 0 คือสำรวจตามปกติ
var _rescue := 0
var _marks_box := VBoxContainer.new()
var _chosen: Array[int] = []
var _dir_box := GridContainer.new()
var _dir_title := Kit.label("", 12, Kit.SOFT)
var _bounty_box := HBoxContainer.new()
var _list := VBoxContainer.new()
var _missions_box := VBoxContainer.new()
var _report_label := Kit.label("", 12)
var _status := Kit.label("", 12, Kit.SOFT)
var _send_btn: Button
var _summary := Kit.label("", 12, Kit.TITLE)
var _market_quote := Kit.label("", 11, Kit.SOFT)


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"TicketPanel"
	hide()
	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(WIDTH, 0)
	root.add_theme_constant_override(&"separation", 6)
	add_child(root)
	var head := Kit.header("ส่งคณะสำรวจฝ่าหมอก", Callable(self, "hide"), "ปิดหน้าต่างสำรวจ", Kit.glyph(&"flag"), Kit.LINE_BROWN)
	root.add_child(head)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override(&"margin_left", 10)
	pad.add_theme_constant_override(&"margin_right", 10)
	pad.add_theme_constant_override(&"margin_top", 4)
	pad.add_theme_constant_override(&"margin_bottom", 10)
	root.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 6)
	pad.add_child(body)
	body.add_child(_summary)
	body.add_child(_missions_box)
	_dir_title.text = "1. เลือกทิศที่จะส่งคณะสำรวจ (แผนที่จะเปิดเมื่อคณะรอดกลับมา):"
	body.add_child(_dir_title)
	_dir_box.columns = 4
	_dir_box.add_theme_constant_override(&"h_separation", 4)
	_dir_box.add_theme_constant_override(&"v_separation", 4)
	body.add_child(_dir_box)
	body.add_child(Kit.label("2. ตั้งค่าจ้างต่อคน (มัดจำ 30% + จ่ายที่เหลือเมื่อกลับมา):", 12, Kit.SOFT))
	body.add_child(_market_quote)
	_bounty_box.add_theme_constant_override(&"separation", 4)
	body.add_child(_bounty_box)
	body.add_child(Kit.label("3. อาสาสมัคร (ขึ้นกับนิสัย ความกลัว และเพื่อนสนิท):", 12, Kit.SOFT))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH - 20.0, 175.0)
	scroll.add_child(_list)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 4)
	body.add_child(scroll)
	_send_btn = Kit.button("ส่งคณะสำรวจออกเดินทาง", null, _on_send, 13)
	body.add_child(_send_btn)
	body.add_child(_status)
	body.add_child(_marks_box)
	_report_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_report_label.custom_minimum_size.x = WIDTH - 20.0
	body.add_child(_report_label)
	sim.fog.changed.connect(_refresh)
	sim.fog.mission_returned.connect(func(_r: Dictionary) -> void: _refresh())
	_refresh()


## เปิดมาเพื่อส่งคนไปช่วยคณะที่ขาดการติดต่อ
func open_rescue(mission_id: int) -> void:
	_rescue = mission_id
	_chosen.clear()
	show()
	_refresh()


func toggle() -> void:
	visible = not visible
	if visible:
		_refresh()


func _refresh() -> void:
	if _sim == null:
		return
	var fog := _sim.fog
	_summary.text = "เปิดแผนที่แล้ว %d%% | จุดที่เห็นจริง %d | ข่าวลือเสียงได้ยิน (?) %d" % [
		roundi(fog.total_explored_ratio() * 100.0), fog.sightings.size(), fog.rumors.size()]
	for c in _dir_box.get_children():
		c.queue_free()
	for i in FogOfWar.DIRS.size():
		var pct := roundi(fog.explored_ratio(i) * 100.0)
		var short_name: String = ["เหนือ", "ตอ.เฉียงเหนือ", "ตะวันออก", "ตอ.เฉียงใต้", "ใต้", "ตต.เฉียงใต้", "ตะวันตก", "ตต.เฉียงเหนือ"][i]
		var btn := Kit.button("%s %d%%" % [short_name, pct], null, func() -> void:
			_dir_idx = i
			_refresh(), 11)
		btn.toggle_mode = true
		btn.button_pressed = (i == _dir_idx)
		_dir_box.add_child(btn)
	var lost: Array[Dictionary] = fog.lost_missions().filter(func(m: Dictionary) -> bool: return not fog.is_being_rescued(m))
	var target: Dictionary = {}
	for m in lost:
		if int(m.id) == _rescue:
			target = m
			_dir_idx = int(m.dir_idx)
	if target.is_empty():
		_rescue = 0
	_dir_box.visible = target.is_empty()
	_dir_title.visible = target.is_empty()
	var quote := _sim.market.scout_bounty_quote(_dir_idx)
	var rec := int(quote.recommended)
	_market_quote.text = "ตลาดภารกิจ: แนะนำ %d เหรียญ/คน (×%.2f — %s)" % [rec, float(quote.multiplier), str(quote.tag)]
	Kit.tint(_market_quote, Kit.WARN if float(quote.multiplier) >= 1.25 else Kit.GOOD if float(quote.multiplier) <= 0.85 else Kit.SOFT)
	for c in _bounty_box.get_children():
		c.queue_free()
	for amt in BOUNTIES:
		var b := Kit.button("%d เหรียญ" % amt, null, func() -> void:
			_bounty = amt
			_refresh(), 11)
		b.toggle_mode = true
		b.button_pressed = (amt == _bounty)
		_bounty_box.add_child(b)
	var rec_btn := Kit.button("ตลาด (%d)" % rec, null, func() -> void:
		_bounty = rec
		_refresh(), 11)
	rec_btn.toggle_mode = true
	rec_btn.button_pressed = (_bounty == rec and rec not in BOUNTIES)
	_bounty_box.add_child(rec_btn)
	# กรองคนที่ไม่สมัครแล้วหรือออกไปสำรวจแล้วออกจาก _chosen
	var cands := fog.candidates(_bounty, _chosen)
	var valid_chosen: Array[int] = []
	for cid in _chosen:
		for item in cands:
			if int(item.id) == cid and bool(item.willing):
				valid_chosen.append(cid)
				break
	_chosen = valid_chosen
	cands = fog.candidates(_bounty, _chosen)
	for c in _list.get_children():
		c.queue_free()
	for item in cands:
		var row := VBoxContainer.new()
		row.add_theme_constant_override(&"separation", 1)
		var top := HBoxContainer.new()
		var cb := CheckBox.new()
		var vid := int(item.id)
		var tag := "★ " if bool(item.is_hero) else ""
		cb.text = "%s%s (%s) — เรียก %d เหรียญ" % [tag, str(item.name), str(item.traits_text), int(item.ask_coins)]
		cb.add_theme_font_size_override(&"font_size", 12)
		cb.disabled = not bool(item.willing)
		cb.button_pressed = vid in _chosen
		cb.toggled.connect(func(on: bool) -> void:
			if on and vid not in _chosen and _chosen.size() < FogOfWar.MAX_SCOUTS:
				_chosen.append(vid)
			elif not on:
				_chosen.erase(vid)
			_refresh())
		top.add_child(cb)
		row.add_child(top)
		var q := Kit.label("   “%s”" % str(item.quote), 11, Kit.GOOD if bool(item.willing) else Kit.SOFT)
		q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(q)
		_list.add_child(row)
	var total := _bounty * _chosen.size()
	var dep := maxi(1, ceili(float(total) * 0.30)) if not _chosen.is_empty() else 0
	_send_btn.disabled = _chosen.is_empty()
	var danger := ""
	if fog.is_risky and not _chosen.is_empty():
		var risk := fog.risk_of(target.route, _chosen, true) if target else fog.risk_towards(_dir_idx, _chosen)
		danger = " | เสี่ยง%s" % ("น้อย" if risk < 0.18 else "ปานกลาง" if risk < 0.35 else "มาก")
	_send_btn.tooltip_text = "ไปหลายคน มีฮีโร่หรือคนกล้าไปด้วย เสี่ยงน้อยลง\nอาจบาดเจ็บ กลับช้า หรือขาดการติดต่อ"
	_send_btn.text = "%s%s (%d คน | มัดจำ %d%s)" % ["ช่วยคณะที่" if target else "ส่งไป", FogOfWar.DIRS[_dir_idx].name, _chosen.size(), dep, danger] if not _chosen.is_empty() else "เลือกอาสาสมัครที่ยินดีไป (1-%d คน)" % FogOfWar.MAX_SCOUTS
	for c in _missions_box.get_children():
		c.queue_free()
	if not fog.missions.is_empty():
		_missions_box.add_child(Kit.label("คณะที่กำลังเดินทาง (รอให้กลับมาก่อนจึงจะเปิดแผนที่):", 12, Kit.TITLE))
		for m: Dictionary in fog.missions:
			if bool(m.get("lost", false)) and bool(m.told):
				var row := HBoxContainer.new()
				var words := Kit.label("• %s (%s): ขาดการติดต่อ %s" % [str(m.dir_name), ", ".join(m.member_names),
					"มีคนไปช่วยแล้ว" if fog.is_being_rescued(m) else "เสบียงเหลือราว %d วัน" % maxi(ceili(fog.days_left(m)), 0)], 11, Kit.BAD)
				words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(words)
				if not fog.is_being_rescued(m):
					var is_target := int(m.id) == _rescue
					row.add_child(Kit.button("ยกเลิก" if is_target else "ส่งคนไปช่วย", null, open_rescue.bind(0 if is_target else int(m.id)), 11))
				_missions_box.add_child(row)
				continue
			var pct := clampi(roundi(float(m.elapsed) / maxf(float(m.duration), 0.1) * 100.0), 0, 100)
			var phase := "กำลังเดินทางกลับ" if bool(m.returning) else "กำลังบุกฝ่าหมอก"
			_missions_box.add_child(Kit.label("• %s (%s): %s (%d%%)" % [
				str(m.dir_name), ", ".join(m.member_names), phase, pct], 11, Kit.SOFT))
	for c in _marks_box.get_children():
		c.queue_free()
	var moving := fog.sightings.filter(func(s: Dictionary) -> bool: return s.kind == &"pack")
	if not moving.is_empty():
		_marks_box.add_child(Kit.label("ข่าวฝูงนอกเมือง (เดินย้ายที่ได้):", 12, Kit.TITLE))
		for s: Dictionary in moving:
			_marks_box.add_child(Kit.button(fog.age_text(s), null, look_requested.emit.bind(s.cell), 11))
	if not fog.last_report.is_empty():
		var rep := fog.last_report
		var lines: PackedStringArray = [
			"รายงานล่าสุด — %s (วันที่ %d): เปิดพื้นที่ +%d ช่อง" % [str(rep.dir_name), int(rep.day), int(rep.cells_revealed)]
		]
		if str(rep.hurt):
			lines.append("  • %s บาดเจ็บกลับมา" % rep.hurt)
		if rep.found:
			lines.append("  • ช่วยกลับมาได้: %s" % ", ".join(rep.found))
		for s_item: Dictionary in rep.sightings:
			lines.append("  • เห็นจริง: %s" % str(s_item.label))
		for r_item: Dictionary in rep.rumors:
			lines.append("  • ? ได้ยิน: %s" % str(r_item.label))
		_report_label.text = "\n".join(lines)
	else:
		_report_label.text = ""


func _on_send() -> void:
	var res := _sim.fog.send_rescue(_rescue, _chosen, _bounty) if _rescue else _sim.fog.dispatch(_dir_idx, _chosen, _bounty)
	if bool(res.ok):
		_chosen.clear()
		_rescue = 0
		_status.text = "ส่งคณะออกเดินทางแล้ว! ต้องรอคณะกลับมาถึงจะเปิดแผนที่ได้"
	else:
		_status.text = str(res.get("reason", "ส่งไม่ได้"))
	_refresh()
