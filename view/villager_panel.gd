class_name VillagerPanel
extends PanelContainer
## ทำเนียบชาวเมือง: หน้า ชื่อ สิ่งที่ทำ จุดเด่นตอนสู้ ทักษะเด่น อารมณ์ ความหิวและเหนื่อย กรองดูฮีโร่ คนว่างงาน หรือสายงานได้
## กดที่แถวแล้วกล้องไปหาคนนั้นและเปิดประวัติ อีกหน้าเป็นพงศาวดารของเมือง

signal person_chosen(villager: Villager)
signal closed

const REFRESH_SECONDS := 0.25
## สูงสุดก่อนเลื่อน คนน้อยหน้าต่างก็เตี้ยลงพอดีแถว
const HEIGHT := 440.0
const ROW_WIDTH := 392.0
const ROW_HEIGHT := 50.0
const GAP := 0
enum Show { ALL, HERO, IDLE, GATHERER, MAKER, KEEPER }
const SHOW_NAMES: Array[String] = ["ทั้งหมด", "ฮีโร่", "ว่างงาน", "หาของ", "งานช่าง", "ร้านและบริการ"]
const EMPTY: Array[String] = ["ยังไม่มีใครในเมือง", "ยังไม่มีฮีโร่ คนที่สู้ ฝึก หรือทำงานเดิมนานๆ จะได้เป็น", "ทุกคนมีงานทำ", "ยังไม่มีคนหาของ", "ยังไม่มีช่าง", "ยังไม่มีคนเฝ้าร้าน"]
## พื้นทองของแถวฮีโร่
const HERO_FILL := Color("fff5d6")

var _sim: Simulation
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _rows: Array[Button] = []
## ชิ้นในแถวที่ต้องอัปเดต: หน้า ชื่อ สิ่งที่ทำ อารมณ์ ทักษะ ระดับ หิว เหนื่อย งานประจำ
var _parts: Array[Array] = []
var _until_refresh := 0.0
var _log := ChroniclePage.new()
var _title: Label
var _show := Show.ALL
var _filters := HBoxContainer.new()
var _none := Kit.label("", 14, Kit.SOFT)


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override(&"separation", 6)
	var beside: Array[Control] = [tabs]
	column.add_child(Kit.header("ชาวเมือง", closed.emit, "ปิด", Kit.picture(&"people"), Kit.LINE_RED, beside))
	_title = column.find_child("Title", true, false)
	_create_filters(column)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.custom_minimum_size = Vector2(ROW_WIDTH * 2.0 + GAP, HEIGHT)
	column.add_child(_scroll)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pages)
	pages.add_child(_grid)
	pages.add_child(_none)
	_none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_none.custom_minimum_size.y = ROW_HEIGHT * 2.0
	_none.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pages.add_child(_log)
	_log.hide()
	var group := ButtonGroup.new()
	for page: Array in [[&"people", "ชาวบ้าน", _grid], [&"star", "พงศาวดาร", _log]]:
		var button := Kit.button(page[1], Kit.glyph(page[0]), Callable(), 13)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = page[2] == _grid
		button.toggled.connect(func(on: bool) -> void:
			page[2].visible = on
			_filters.get_parent().visible = _grid.visible
			_none.hide()
			_scroll.scroll_vertical = 0)
		tabs.add_child(button)
	_log.setup(sim)
	_log.person_chosen.connect(person_chosen.emit)
	_grid.columns = 2
	_grid.add_theme_constant_override(&"h_separation", GAP)
	_grid.add_theme_constant_override(&"v_separation", GAP)


func _create_filters(column: VBoxContainer) -> void:
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override(&"panel", Kit.patch(BuildBar.TAB_FILL, 0, 8, 6))
	column.add_child(strip)
	_filters.add_theme_constant_override(&"separation", 5)
	strip.add_child(_filters)
	var group := ButtonGroup.new()
	for kind: int in Show.values():
		var button := Kit.button(SHOW_NAMES[kind], Kit.glyph(&"star") if kind == Show.HERO else null, choose.bind(kind), 13)
		button.toggle_mode = true
		button.button_group = group
		button.button_pressed = kind == _show
		_filters.add_child(button)


func choose(kind: Show) -> void:
	_show = kind
	(_filters.get_child(kind) as Button).set_pressed_no_signal(true)
	_scroll.scroll_vertical = 0
	_until_refresh = 0.0


static func belongs(who: Villager, kind: Show) -> bool:
	if kind == Show.ALL:
		return true
	if Heroes.is_hero(who) or kind == Show.HERO:
		return Heroes.is_hero(who) and kind == Show.HERO
	match kind:
		Show.KEEPER:
			return who.post != &""
		Show.IDLE:
			return who.post == &"" and who.trade == -1
	return who.post == &"" and who.trade != -1 and (Skills.FOR_GOODS.get(who.trade, Skills.Kind.CRAFT) != Skills.Kind.CRAFT) == (kind == Show.GATHERER)


## แถวเพิ่มตามจำนวนคน แถวเดิมใช้ซ้ำ
func _create_row() -> void:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"CellButton"
	button.custom_minimum_size = Vector2(ROW_WIDTH, ROW_HEIGHT)
	button.pressed.connect(func() -> void: person_chosen.emit(button.get_meta(&"who")))
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 5.0
	row.offset_right = -9.0
	row.add_theme_constant_override(&"separation", 5)
	button.add_child(row)
	var face := Kit.portrait(null, 42.0)
	row.add_child(face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var name := Kit.label("", 16)
	var doing := Kit.label("", 12, Kit.SOFT)
	doing.clip_text = true
	doing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	top.add_child(name)
	var trade := Kit.label("", 12, Kit.BLUE)
	trade.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(trade)
	words.add_child(top)
	words.add_child(doing)
	var medal := StatCard.badge("", Kit.glyph(&"star"), Color("d0791a"), 11)
	words.add_child(medal)
	medal.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var side := Kit.image(null, 20.0)
	row.add_child(side)
	var grade := StatCard.grade_label(15)
	row.add_child(grade)
	var mood := Kit.image(null, 24.0)
	row.add_child(mood)
	var skill := Kit.image(null, 26.0)
	row.add_child(skill)
	var level := Kit.label("", 14)
	level.custom_minimum_size.x = 12.0
	row.add_child(level)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override(&"separation", 1)
	bars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bars)
	var needs: Array[ProgressBar] = []
	for symbol: StringName in [&"food", &"rest"]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override(&"separation", 3)
		bars.add_child(line)
		line.add_child(Kit.image(Kit.glyph(symbol), 14.0))
		var bar := Kit.bar(&"green", 8.0)
		bar.custom_minimum_size.x = 38.0
		line.add_child(bar)
		needs.append(bar)
	for part: Control in button.find_children("*", "Control", true, false):
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE if part not in [mood, skill, side] else Control.MOUSE_FILTER_PASS
	_grid.add_child(button)
	_rows.append(button)
	_parts.append([face, name, doing, mood, skill, level, needs[0], needs[1], trade, medal, side, grade])


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not is_visible_in_tree() or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	var everyone := _sim.residents()
	_title.text = "ชาวเมือง  %d" % everyone.size()
	if not _grid.visible:
		return
	# ฮีโร่อยู่บนสุด แล้วตามลำดับที่ย้ายเข้ามา
	var people: Array[Villager] = everyone.filter(Heroes.is_hero)
	people.append_array(everyone.filter(func(who: Villager) -> bool: return not Heroes.is_hero(who)))
	for kind: int in Show.values():
		(_filters.get_child(kind) as Button).text = "%s %d" % [SHOW_NAMES[kind], people.filter(belongs.bind(kind)).size()]
	people = people.filter(belongs.bind(_show))
	_none.text = EMPTY[_show]
	_none.visible = people.is_empty()
	while _rows.size() < people.size():
		_create_row()
	var lines := ceili(people.size() / 2.0)
	var high := minf(maxf(lines, 3) * (ROW_HEIGHT + GAP) - GAP, HEIGHT)
	# แถบเลื่อนมีที่ของตัวเอง ไม่ทับแถว
	_scroll.custom_minimum_size = Vector2(ROW_WIDTH * 2.0 + GAP + (12.0 if high >= HEIGHT else 0.0), high)
	reset_size()
	var top := _scroll.scroll_vertical - ROW_HEIGHT
	var bottom := _scroll.scroll_vertical + HEIGHT + ROW_HEIGHT
	for i in _rows.size():
		_rows[i].visible = i < people.size()
		var y := i / 2 * (ROW_HEIGHT + GAP)
		if _rows[i].visible:
			_rows[i].set_meta(&"who", people[i])
			# อัปเดตเฉพาะแถวที่เห็น
			if y > top and y < bottom:
				_fill(i, people[i])


func _fill(index: int, who: Villager) -> void:
	var parts := _parts[index]
	parts[0].texture = Portraits.of(who)
	(parts[0].material as ShaderMaterial).set_shader_parameter(&"health", who.health if who.health < 0.995 else -1.0)
	parts[1].text = who.name
	Kit.tint(parts[1], Kit.TITLE if Heroes.is_hero(who) else Kit.INK)
	var is_here := who in _sim.villagers
	var is_hero := Heroes.is_hero(who)
	_rows[index].disabled = not is_here
	_rows[index].modulate.a = 1.0 if is_here else 0.6
	_rows[index].self_modulate = HERO_FILL if is_hero else Color.WHITE
	parts[2].text = activity(who) if is_here else "ออกเดินทางอยู่"
	parts[2].visible = not is_hero
	parts[8].text = "" if is_hero else trade_name(who)
	parts[9].visible = is_hero
	if is_hero:
		(parts[9].get_child(0).get_child(1) as Label).text = "%s Lv %d%s" % [Heroes.NAMES[who.hero], Heroes.level_of(who), "  MVP %d" % Prowess.titles(who) if Prowess.titles(who) > 0 else ""]
	var best_side := Prowess.best_side(who)
	parts[10].texture = Kit.glyph(StatCard.ICONS[best_side]) if best_side != -1 else null
	parts[10].tooltip_text = "%s\n%s" % [Prowess.style(who), "  ".join(Prowess.Power.values().map(func(side: int) -> String: return "%s %s" % [Prowess.NAMES[side], Prowess.grade(Prowess.score(who, side))]))]
	if best_side != -1:
		StatCard.show_grade(parts[11], Prowess.score(who, best_side))
	else:
		parts[11].text = ""
	parts[3].texture = Kit.mood_picture(who.mood)
	parts[3].tooltip_text = "%s\n%s" % [Memories.level_name(who.mood), mood_text(_sim, who)]
	var best := who.best_skill()
	parts[4].modulate.a = 1.0 if best != -1 else 0.0
	parts[5].text = str(who.skill_level(best as Skills.Kind)) if best != -1 else ""
	if best != -1:
		parts[4].texture = Kit.picture(Kit.SKILLS[best])
		parts[4].tooltip_text = "  ".join(Skills.Kind.values().map(func(skill: int) -> String: return "%s %d" % [Skills.NAMES[skill], who.skill_level(skill)]))
	fill_need(parts[6], who.hunger, Needs.HUNGRY)
	fill_need(parts[7], who.tiredness, 1.0)
	var reason := reason_text(who)
	var bonds := bonds_text(_sim, who, 4)
	_rows[index].tooltip_text = "%s%s\n%s\n%s%s" % [parts[2].text, " เพราะ" + reason if reason else "", _sim.minds.thought(who), Traits.text(who.traits), "\n" + bonds if bonds else ""]


## งานประจำ หรืออาชีพฮีโร่ ว่างเปล่าถ้ายังไม่มี
static func trade_name(who: Villager) -> String:
	return Heroes.NAMES[who.hero] if Heroes.is_hero(who) else Obsession.title_of(who) if who.is_master else Shops.title_of(who) if who.post != &"" else Jobs.TITLES.get(who.trade, "")


## แถบเต็มคืออิ่มหรือสดชื่น สีแดงเมื่อถึงระดับ warning
static func fill_need(bar: ProgressBar, value: float, warning: float) -> void:
	bar.value = clampf(1.0 - value, 0.0, 1.0)
	Kit.paint_bar(bar, &"red" if value >= warning else &"brass" if value >= warning * 0.7 else &"green")


## อารมณ์และเรื่องที่มีผลอยู่ + ทำให้ดีขึ้น - ทำให้แย่ลง
static func mood_text(sim: Simulation, villager: Villager, most := 20) -> String:
	var lines := PackedStringArray()
	for cause in sim.memories.causes(villager).slice(0, most):
		lines.append(("+ " if cause.effect > 0.0 else "- ") + cause.text)
	return "\n".join(lines)


## เพื่อนและคนที่ไม่ถูกกัน ว่างเปล่าถ้ายังไม่สนิทกับใคร
static func bonds_text(sim: Simulation, villager: Villager, most := 20) -> String:
	var lines := PackedStringArray()
	var groups := {
		"เพื่อนรัก": sim.bonds.friends_of(villager, Bonds.CLOSE),
		"เพื่อน": sim.bonds.friends_of(villager).filter(func(v: Villager) -> bool: return sim.bonds.between(villager, v) < Bonds.CLOSE),
		"ไม่ถูกกับ": sim.bonds.rivals_of(villager),
	}
	for title: String in groups:
		if groups[title]:
			var names: Array = groups[title].slice(0, most).map(func(v: Villager) -> String: return v.name)
			lines.append("%s: %s" % [title, ", ".join(names)])
	return "\n".join(lines)


static func _making(villager: Villager) -> String:
	return Shops.WARES[villager.post] if Shops.WARES.has(villager.post) else Goods.NAMES[villager.work_kind]


static func activity(villager: Villager) -> String:
	match villager.task:
		Villager.Task.GO_TO_WORK:
			return "กำลังไปเก็บ" + Goods.NAMES[villager.work_kind]
		Villager.Task.GATHER:
			return "กำลังเก็บ" + Goods.NAMES[villager.work_kind]
		Villager.Task.HAUL:
			var load_text := "%s %d" % [Goods.NAMES[villager.carried_kind], villager.carried]
			return ("กำลังขน" if villager.is_walking() else "รอส่ง") + load_text
		Villager.Task.GO_TO_EAT:
			return "กำลังไปกินข้าว"
		Villager.Task.EAT:
			return "กำลังกินข้าว"
		Villager.Task.FETCH_FOOD:
			return "กำลังไปเอาอาหารมาทำหม้อรวม"
		Villager.Task.BRING_FOOD:
			return "กำลังถืออาหารไปที่ลาน"
		Villager.Task.COOK:
			return "กำลังทำอาหารให้เพื่อนบ้าน"
		Villager.Task.GO_TO_YARD:
			return "กำลังไปที่ลานกองไฟ"
		Villager.Task.GATHERED:
			return "นั่งกับเพื่อนบ้าน"
		Villager.Task.SUPPER:
			return "กินข้าวกับเพื่อนบ้าน"
		Villager.Task.GO_TO_BED:
			return "กำลังกลับไปนอน"
		Villager.Task.GO_TO_REST_SPOT:
			return "กำลังไปพักผ่อน"
		Villager.Task.GARDEN:
			return "กำลังดูแลสวนหน้าบ้าน"
		Villager.Task.FISH:
			return "กำลังตกปลา"
		Villager.Task.SIT:
			return "กำลังนั่งเล่นริมน้ำพุ" if villager.work_building else "กำลังนั่งเล่นบนม้านั่ง"
		Villager.Task.LOAF:
			return "กำลังไปหาที่นั่งเล่น" if villager.is_walking() else "นั่งเล่น ไม่ช่วยงาน"
		Villager.Task.GO_TO_WATER:
			return "กำลังหาบถังไปตักน้ำ"
		Villager.Task.DRAW_WATER:
			return "กำลังตักน้ำ"
		Villager.Task.BRING_WATER:
			return "กำลังหาบน้ำกลับบ้าน"
		Villager.Task.GO_TO_BUILD:
			return "กำลังไปช่วยก่อสร้าง"
		Villager.Task.BUILD:
			return "กำลังก่อสร้าง"
		Villager.Task.GO_TO_DIG:
			return "กำลังไปทำงานปรับที่ดิน"
		Villager.Task.DIG:
			return "กำลังปรับที่ดิน"
		Villager.Task.LEAVE:
			return "กำลังย้ายออกจากหมู่บ้าน"
		Villager.Task.MEET_TRADER:
			return "กำลังคุยกับพ่อค้าแทนทั้งหมู่บ้าน"
		Villager.Task.SIGN_UP:
			return "กำลังไปลงชื่อที่กระดานประกาศ"
		Villager.Task.FOLLOW_TRACKS:
			return "กำลังตามรอยเท้าออกไปดู"
		Villager.Task.REPORT:
			return "เห็นศัตรู กำลังวิ่งกลับมาบอกหัวหน้าหมู่บ้าน"
		Villager.Task.SET_OUT:
			return "กำลังออกเดินทางไกล"
		Villager.Task.GO_TO_FESTIVAL:
			return "กำลังไปงานเทศกาล"
		Villager.Task.CELEBRATE:
			return "กำลังสนุกในงานเทศกาล"
		Villager.Task.WATCH:
			return "กำลังเฝ้ายาม"
		Villager.Task.PATROL:
			return "กำลังลาดตระเวน"
		Villager.Task.GO_TO_TRAIN:
			return "กำลังไปลานฝึก"
		Villager.Task.TRAIN:
			if villager.course != -1:
				return "จ่ายค่าฝึก กำลังฝึกความ" + Fitness.NAMES[villager.course]
			return "กำลังฝึกฝีมือ" if Heroes.is_hero(villager) else "ซ้อมอาวุธคนเดียว"
		Villager.Task.TEACH:
			return "กำลังสอนชาวบ้าน"
		Villager.Task.LEARN:
			return "กำลังเรียนกับฮีโร่"
		Villager.Task.FETCH_INPUT:
			return "กำลังไปเบิกของมาทำ" + _making(villager)
		Villager.Task.CARRY_INPUT:
			return "กำลังขน%sไปทำ%s" % [Goods.NAMES[villager.carried_kind], _making(villager)]
		Villager.Task.CRAFT:
			return "กำลังทำ" + _making(villager)
		Villager.Task.GO_TO_STUDY:
			return "กำลังไป" + Obsession.DOING[villager.craze]
		Villager.Task.STUDY:
			return Obsession.DOING[villager.craze] + ("กับที่อาจารย์สอน" if villager.mentor else "จนลืมเวลา")
		Villager.Task.GO_TO_SHOP:
			return "กำลังไปที่ร้าน"
		Villager.Task.SHOP:
			return "กำลังเลือกซื้อของ"
		Villager.Task.PERFORM:
			if Shifts.is_keeping(villager):
				return "กำลังไปเปิดโรงเตี๊ยมกะดึก" if villager.is_walking() else "เฝ้าโรงเตี๊ยมกะดึก เล่นพิณให้แขก"
			if Potions.is_brewing(villager):
				return "กำลังเคี่ยวยาหน้าโรงปรุงยา"
			return "กำลังแสดงที่โรงละคร" if villager.post == BuildingTypes.THEATER else "ประจำอยู่ที่" + BuildingTypes.NAMES.get(villager.post, "งาน")
		Villager.Task.GO_TO_CARE:
			return "กำลังไปหาหมอ" if villager.ill > 0.0 else "กำลังไปโรงหมอ"
		Villager.Task.CARE:
			return "ให้หมอยาดูอาการ" if villager.ill > 0.0 else "ให้ผู้ดูแลทำแผลและคลายเหนื่อย"
		Villager.Task.GO_TO_FIRE:
			return "กำลังวิ่งไปช่วยดับไฟ"
		Villager.Task.DOUSE:
			return "กำลังสาดน้ำดับไฟ"
		Villager.Task.JOIN_GUILD:
			return "กำลังไปสมัครที่หอกิลด์" if villager.is_walking() else "เขียนใบสมัครที่หอกิลด์"
		Villager.Task.GO_TO_DUEL:
			return "กำลังไปรับคำท้า" if villager.is_walking() else "ยืนรอในลานดวล"
		Villager.Task.DUEL:
			return "กำลังดวล"
		Villager.Task.GO_TO_CHEER:
			return "กำลังไปดูคู่ดวล"
		Villager.Task.CHEER:
			return "มุงดูและเชียร์คู่ดวล"
		Villager.Task.GO_TO_TAVERN:
			return "กำลังไปโรงเตี๊ยม"
		Villager.Task.DRINK:
			return "นั่งดื่มและคุยที่โรงเตี๊ยม"
		Villager.Task.FIGHT:
			return "กำลังสู้"
		Villager.Task.MUSTER:
			return "ยืนประจำที่ธง"
		Villager.Task.FLEE:
			return "กำลังหนีกลับบ้าน"
		Villager.Task.HIDE:
			return "หลบอยู่ในบ้าน"
		Villager.Task.DOWN:
			return "บาดเจ็บสาหัส มีคนกำลังหามกลับบ้าน" if villager.partner else "บาดเจ็บสาหัส รอคนมาช่วย"
		Villager.Task.GO_TO_RESCUE:
			return "กำลังไปช่วยคนเจ็บ"
		Villager.Task.CARRY:
			return "กำลังหามคนเจ็บกลับบ้าน"
		Villager.Task.RECOVER:
			return "นอนพักรักษาตัว"
		Villager.Task.SLEEP:
			return "หลับอยู่" if villager.indoors else "หลับอยู่กลางแจ้ง"
	return "กำลังเดินเล่น" if villager.is_walking() else "ยืนพัก"


## เหตุผลที่ทำสิ่งนั้นอยู่ ว่างเปล่าถ้ายังไม่เคยเลือกงาน
static func reason_text(villager: Villager) -> String:
	if villager.task in [Villager.Task.GO_TO_EAT, Villager.Task.EAT]:
		return "หิว"
	if villager.task == Villager.Task.GO_TO_BED:
		return "เหนื่อยจนทำงานต่อไม่ไหว" if villager.tiredness >= 1.0 else "เพิ่งออกกะ" if villager.shift == Villager.Shift.NIGHT else "ต้องตื่นเช้ามืด" if villager.shift == Villager.Shift.DAWN else "ดึกแล้ว"
	if villager.task == Villager.Task.SLEEP:
		return "" if villager.indoors else "ไปไม่ถึงบ้าน"
	if villager.task in Battle.TASKS or villager.task in Heroes.TASKS:
		return ""
	if villager.task in Festival.TASKS:
		return ""
	if villager.task in Obsession.TASKS:
		return "หลงใหลจนหยุดไม่ได้"
	if villager.task == Villager.Task.LEAVE:
		return "ทุกข์ใจมานานเกินไป"
	if villager.task == Villager.Task.LOAF:
		return "ยังไม่อยากทำงาน"
	if villager.task in Water.TASKS:
		return "น้ำในโอ่งที่บ้านเหลือน้อย"
	if villager.task == Villager.Task.WATCH:
		return "กล้าหาญ" if Traits.Kind.BRAVE in villager.traits else "ถึงเวรเฝ้ายาม"
	if villager.task in Neighbors.TASKS:
		return "หิว" if villager.hunger >= Needs.HUNGRY else "อยากพบเพื่อนบ้าน"
	if villager.task == Villager.Task.HAUL and not villager.is_walking():
		return "คลังเต็มหรือไม่มีทางไป"
	var goods := Goods.NAMES[villager.work_kind]
	match villager.reason:
		Villager.Reason.ONLY_JOB:
			return "เป็นงานเดียวที่มี"
		Villager.Reason.FAMINE:
			return "อาหารไม่พอทั้งหมู่บ้าน"
		Villager.Reason.NEEDED:
			return goods + "ขาดกว่าอย่างอื่น"
		Villager.Reason.SKILLED:
			return "ถนัดงานนี้"
		Villager.Reason.TRADE:
			return "เป็นงานประจำของตัวเอง"
		Villager.Reason.NEAR:
			return "อยู่ใกล้"
		Villager.Reason.BUILDING:
			return "มีอาคารที่ยังสร้างไม่เสร็จ"
		Villager.Reason.CLEARING:
			return "ถางที่ไว้สร้างบ้านและอาคาร"
		Villager.Reason.GROUNDWORK:
			return "รับจ้างปรับที่ดิน"
		Villager.Reason.NO_JOBS:
			return "ไม่มีงานให้ทำ"
		Villager.Reason.STOCK_FULL:
			return "ของถึงเป้าแล้ว"
	return ""
