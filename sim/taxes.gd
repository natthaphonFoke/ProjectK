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


## lived_in คือบ้านที่มีคนอยู่
func collect(lived_in: Dictionary[int, bool]) -> void:
	var total := 0
	var paid := 0
	var short := 0
	for home: Building in _town.buildings.values():
		if home.type != BuildingTypes.COTTAGE or home.tier == 0 or not home.connected or not lived_in.has(home.id):
			continue
		var needs: Dictionary[int, int] = {}
		needs.assign(USES[home.tier])
		if _town.stock.spend(needs):
			total += COINS[home.tier]
			paid += 1
		else:
			short += 1
	if total > 0:
		_trade.earn(total)
	if paid + short > 0:
		collected.emit(total, paid, short)
