class_name Treasury
extends RefCounted
## เงินของผู้เล่น (T164) เก็บที่ Trade.coins ที่เดียวกับระบบเงินเดิม ค่าก่อสร้าง ค่าเช่า และการรับซื้อจึงใช้เงินก้อนเดียวกัน ไม่มีทางติดลบ

var total_copper: int:
	get:
		return _trade.coins
	set(value):
		_trade.earn(value - _trade.coins)
var _trade: Trade


func _init(trade: Trade) -> void:
	_trade = trade


func can_afford(copper: int) -> bool:
	return copper <= total_copper


## จ่ายครบหรือไม่จ่ายเลย
func spend(copper: int) -> bool:
	if copper < 0 or not can_afford(copper):
		return false
	_trade.earn(-copper)
	return true


func earn(copper: int) -> void:
	_trade.earn(maxi(copper, 0))
