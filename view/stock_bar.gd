class_name StockBar
extends PanelContainer
## แถบแสดงประชากรและทรัพยากร สีเหลืองคือเต็ม

const FULL_COLOR := Color("ffd24a")
const COIN_COLOR := Color("ffe9a8")
const BLOCKER_TEXT: Dictionary[int, String] = {
	Migration.Blocker.NONE: "",
	Migration.Blocker.NO_HOUSING: "สร้างบ้านเพิ่มเพื่อให้มีคนย้ายเข้ามา",
	Migration.Blocker.NO_FOOD: "อาหารน้อย จึงยังไม่มีใครย้ายเข้ามา",
	Migration.Blocker.CROWDED: "คนเต็มยุคนี้แล้ว ทำเป้าหมายมุมขวาให้ครบเพื่อเติบโตต่อ",
}

var _sim: Simulation
var _population: Label
var _coins: Label
var _capacity: Label
var _hint: Label
var _labels: Dictionary[int, Label] = {}
## ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานหรือมีของแล้ว
var _used: Dictionary[int, bool] = {}


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.town.changed.connect(_find_used)
	_find_used()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var row := _add_row(column)
	_population = _add_label(row)
	_coins = _add_label(row)
	_coins.modulate = COIN_COLOR
	var second := _add_row(column)
	for kind: int in Goods.Kind.values():
		_labels[kind] = _add_label(row if kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.ORE, Goods.Kind.TOOLS] else second)
	_capacity = _add_label(row)
	_capacity.modulate = Color(1, 1, 1, 0.65)
	_hint = _add_label(column)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override(&"font_size", 13)


func _add_row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 14)
	parent.add_child(row)
	return row


func _find_used() -> void:
	for kind: int in Goods.Kind.values():
		_used[kind] = _sim.town.can_get(kind)


func _add_label(parent: Control) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", 15)
	parent.add_child(label)
	return label


func _process(_delta: float) -> void:
	var population := _sim.residents().size()
	var housing := _sim.migration.housing()
	_population.text = "คน %d/%d" % [population, housing]
	_population.modulate = FULL_COLOR if population >= housing else Color.WHITE
	var blocker := _sim.migration.blocker(population)
	_hint.text = BLOCKER_TEXT[blocker]
	if blocker == Migration.Blocker.CROWDED and _sim.town.era == Eras.LAST:
		_hint.text = "นครเต็มแล้ว อยู่ด้วยกัน %d คน" % population
	_hint.visible = not _hint.text.is_empty()
	_coins.text = "เหรียญ %d" % _sim.trade.coins
	var stock := _sim.town.stock
	_capacity.text = "เก็บได้ชนิดละ %d" % stock.capacity
	for kind in _labels:
		_labels[kind].visible = _used[kind] or stock.amount(kind) > 0
		_labels[kind].text = "%s %d" % [Goods.NAMES[kind], stock.amount(kind)]
		_labels[kind].modulate = FULL_COLOR if stock.free_space(kind) == 0 else Color.WHITE
