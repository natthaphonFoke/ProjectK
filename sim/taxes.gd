class_name Taxes
extends RefCounted
## ทุกเย็นบ้านที่ยกระดับแล้วเบิกของดีจากคลังไปใช้ และจ่ายภาษีเป็นเหรียญ ของไม่พอก็ไม่จ่าย
## ของที่ล้นคลังจึงกลายเป็นเงินของเมืองได้โดยไม่ต้องรอพ่อค้า

## homes คือหลังที่จ่าย short คือหลังที่ของไม่พอ
signal collected(coins: int, homes: int, short: int)

const HOUR := 18.0
## ของที่ใช้ต่อหลังต่อวัน และเหรียญที่จ่าย ตามระดับบ้าน
const USES: Array[Dictionary] = [{}, {Goods.Kind.ALE: 1}, {Goods.Kind.ALE: 1, Goods.Kind.CLOTH: 1}]
const COINS: Array[int] = [0, 4, 11]

var _town: Town
var _trade: Trade


func _init(town: Town, trade: Trade) -> void:
	_town = town
	_trade = trade


## บ้านในย่านใช้และจ่ายตามขนาด กระท่อมเล็กไม่เบิกอะไร ใส่ at เพื่อถามของขั้นอื่น
static func uses_of(home: Building, at := -1) -> Dictionary[int, int]:
	var needs: Dictionary[int, int] = {}
	var tier := home.tier if at < 0 else at
	for kind: int in USES[tier]:
		var amount := floori(USES[tier][kind] * _share(home))
		if amount > 0:
			needs[kind] = amount
	return needs


static func coins_of(home: Building, at := -1) -> int:
	return floori(COINS[home.tier if at < 0 else at] * _share(home))


static func _share(home: Building) -> float:
	return home.area() / float(BuildingTypes.HOME_CELLS) if (home.in_quarter or home.locked_plot) else 1.0


## lived_in คือบ้านที่มีคนอยู่ คืนเหรียญที่เก็บได้
func collect(lived_in: Dictionary[int, bool]) -> int:
	var total := 0
	var paid := 0
	var short := 0
	for home: Building in _town.buildings.values():
		if home.type != BuildingTypes.COTTAGE or home.tier == 0 or not home.connected or not lived_in.has(home.id):
			continue
		if _town.stock.spend(uses_of(home)):
			total += coins_of(home)
			paid += 1
		else:
			short += 1
	if total > 0:
		_trade.earn(total)
	if paid + short > 0:
		collected.emit(total, paid, short)
	return total
