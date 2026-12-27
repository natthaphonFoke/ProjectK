class_name StockBar
extends PanelContainer
## แถบบนกลาง: ภาพของแต่ละอย่างกับจำนวน คน เหรียญ และของในคลัง ของที่เต็มแล้วตัวเลขเป็นสีส้ม

const BLOCKER_TEXT: Dictionary[int, String] = {
	Migration.Blocker.NONE: "",
	Migration.Blocker.NO_HOUSING: "สร้างบ้านเพิ่มเพื่อให้มีคนย้ายเข้ามา",
	Migration.Blocker.NO_FOOD: "อาหารน้อย จึงยังไม่มีใครย้ายเข้ามา",
	Migration.Blocker.CROWDED: "คนเต็มยุคนี้แล้ว ทำเป้าหมายมุมขวาให้ครบเพื่อเติบโตต่อ",
}
const BLOCKER_PICTURES: Dictionary[int, StringName] = {
	Migration.Blocker.NO_HOUSING: &"tile_homes", Migration.Blocker.NO_FOOD: &"bread", Migration.Blocker.CROWDED: &"card_castle"}
const ICON := 27.0

var _sim: Simulation
var _population: Label
var _coins: Label
## สิ่งที่ทำให้ยังไม่มีคนย้ายเข้ามา ภาพเล็กข้างจำนวนคน
var _blocker := Kit.image(null, 18.0)
var _people_cell: Control
var _cells: Dictionary[int, HBoxContainer] = {}
var _labels: Dictionary[int, Label] = {}
## ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานหรือมีของแล้ว
var _used: Dictionary[int, bool] = {}


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.town.changed.connect(_find_used)
	_find_used()
	custom_minimum_size.y = 42.0
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	_population = _add_cell(row, Kit.picture(&"people"), "")
	_people_cell = _population.get_parent()
	_people_cell.add_child(_blocker)
	_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins = _add_cell(row, Kit.picture(&"coin"), "เหรียญ\nได้จากการขายของ ภาษี และคำขอของเพื่อนบ้าน")
	var line := ColorRect.new()
	line.color = Color(Kit.SOFT, 0.35)
	line.custom_minimum_size = Vector2(1.5, 22.0)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	for kind: int in Goods.Kind.values():
		_labels[kind] = _add_cell(row, Kit.picture(Kit.GOODS[kind]), Goods.NAMES[kind])
		_cells[kind] = _labels[kind].get_parent()


static func _add_cell(row: Control, picture: Texture2D, tip: String) -> Label:
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override(&"separation", 2)
	cell.tooltip_text = tip
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(cell)
	var icon := Kit.image(picture, ICON)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(icon)
	var number := Kit.label("", 14)
	cell.add_child(number)
	return number


func _find_used() -> void:
	for kind: int in Goods.Kind.values():
		_used[kind] = _sim.town.can_get(kind)


func _process(_delta: float) -> void:
	var population := _sim.residents().size()
	var housing := _sim.migration.housing()
	_put(_population, "%d/%d" % [population, housing])
	Kit.tint(_population, Kit.WARN if population >= housing else Kit.INK)
	var blocker := _sim.migration.blocker(population)
	var hint := BLOCKER_TEXT[blocker]
	if blocker == Migration.Blocker.CROWDED and _sim.town.era == Eras.LAST:
		hint = "นครเต็มแล้ว อยู่ด้วยกัน %d คน" % population
	_blocker.visible = blocker != Migration.Blocker.NONE
	if _blocker.visible:
		_blocker.texture = Kit.picture(BLOCKER_PICTURES[blocker])
		# เต้นเบาๆ ให้สังเกตว่ามีเรื่องต้องทำ
		_blocker.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 420.0)
	_people_cell.tooltip_text = "คนในเมือง %d คน มีที่อยู่ %d คน%s" % [population, housing, "\n" + hint if hint else ""]
	_put(_coins, str(_sim.trade.coins))
	var stock := _sim.town.stock
	for kind in _labels:
		_cells[kind].visible = _used[kind] or stock.amount(kind) > 0
		_put(_labels[kind], str(stock.amount(kind)))
		var is_full := stock.free_space(kind) == 0
		Kit.tint(_labels[kind], Kit.WARN if is_full else Kit.INK)
		_cells[kind].tooltip_text = "%s %d เก็บได้ %d%s" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity, "\nเต็มแล้ว สร้างโกดังเพิ่มเพื่อเก็บได้มากขึ้น" if is_full else ""]
	reset_size()


static func _put(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text
