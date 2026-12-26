class_name StockBar
extends PanelContainer
## แถบแสดงประชากรและทรัพยากร สีเหลืองคือเต็ม

const FULL_COLOR := Color("ffd24a")
const BLOCKER_TEXT: Dictionary[int, String] = {
	Migration.Blocker.NONE: "",
	Migration.Blocker.NO_HOUSING: "สร้างบ้านเพิ่มเพื่อให้มีคนย้ายเข้ามา",
	Migration.Blocker.NO_FOOD: "อาหารน้อย จึงยังไม่มีใครย้ายเข้ามา",
}

var _sim: Simulation
var _population: Label
var _hint: Label
var _labels: Dictionary[int, Label] = {}


func setup(sim: Simulation) -> void:
	_sim = sim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 14)
	column.add_child(row)
	_population = _add_label(row)
	for kind: int in Goods.Kind.values():
		_labels[kind] = _add_label(row)
	_hint = _add_label(column)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_size_override(&"font_size", 13)


func _add_label(parent: Control) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", 15)
	parent.add_child(label)
	return label


func _process(_delta: float) -> void:
	var population := _sim.villagers.size()
	var housing := _sim.migration.housing()
	_population.text = "คน %d/%d" % [population, housing]
	_population.modulate = FULL_COLOR if population >= housing else Color.WHITE
	_hint.text = BLOCKER_TEXT[_sim.migration.blocker(population)]
	_hint.visible = not _hint.text.is_empty()
	var stock := _sim.town.stock
	for kind in _labels:
		_labels[kind].text = "%s %d/%d" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity]
		_labels[kind].modulate = FULL_COLOR if stock.free_space(kind) == 0 else Color.WHITE
