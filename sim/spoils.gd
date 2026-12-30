class_name Spoils
extends RefCounted
## ของดรอป: ล้มสัตว์ร้ายที่บุกเมืองได้แล้ว ชาวบ้านเก็บหนังขนและเงินจากสนามเข้าคลัง ที่ออกไปล่านอกเมืองขนกลับมากับคณะ
## หนังขนหาที่อื่นไม่ได้ ร้านตัดเสื้อเอาไปบุเสื้อขน (Shops) หรือขายพ่อค้าได้ราคาดี

## สู้จบแล้วเก็บของได้
signal gathered(coins: int, loot: Dictionary)

var enabled := false
## ล้มไปแล้วในการบุกครั้งนี้: ชนิด -> ตัว
var _felled: Dictionary[int, int] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.fell.connect(func(enemy: Foe) -> void: _felled[enemy.kind] = _felled.get(enemy.kind, 0) + 1)
	sim.raids.ended.connect(func(_kind: Foe.Kind, _beaten: int, _lost: Dictionary) -> void: _gather())


func _gather() -> void:
	var coins := 0
	var loot: Dictionary[int, int] = {}
	for kind in _felled:
		coins += Packs.coins_of(kind as Foe.Kind, _felled[kind])
		var found := Packs.loot_of(kind as Foe.Kind, _felled[kind])
		for goods in found:
			loot[goods] = loot.get(goods, 0) + found[goods]
	_felled.clear()
	if not enabled or coins == 0 and loot.is_empty():
		return
	_sim.trade.earn(coins)
	for goods in loot.keys():
		loot[goods] = _sim.town.stock.add(goods as Goods.Kind, loot[goods])
		if loot[goods] == 0:
			loot.erase(goods)
	gathered.emit(coins, loot)


func to_data() -> Dictionary:
	return {"enabled": enabled, "felled": _felled.duplicate()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_felled.assign(data.get("felled", {}))
