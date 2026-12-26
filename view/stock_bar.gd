class_name StockBar
extends PanelContainer
## แถบแสดงจำนวนทรัพยากรและความจุ สีเหลืองคือเต็มคลัง

var _stock: Stockpile
var _labels: Dictionary[int, Label] = {}


func setup(stock: Stockpile) -> void:
	_stock = stock
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 28)
	add_child(row)
	for kind: int in Goods.Kind.values():
		var label := Label.new()
		row.add_child(label)
		_labels[kind] = label
	stock.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	for kind in _labels:
		_labels[kind].text = "%s %d/%d" % [Goods.NAMES[kind], _stock.amount(kind), _stock.capacity]
		_labels[kind].modulate = Color("ffd24a") if _stock.free_space(kind) == 0 else Color.WHITE
