class_name ResourceRegistry
extends RefCounted
## ทะเบียนของทุกชนิดที่ซื้อขายได้ (T167) ชื่อ หมวด ราคาเต็ม และที่เก็บของศาลากลางอยู่ที่นี่ที่เดียว เพิ่มของใหม่คือเพิ่มแถวใน ITEMS
## ราคาลดตามความเต็มของคลัง (EconomyConfig.PRICE_TIERS) คิดทีละหน่วย หน่วยที่ทำให้คลังเต็ม 51% จึงถูกลง ไม่ใช่ทั้งรอบ

enum Category { RAW_MATERIAL, PROCESSED, CONSUMABLE }

const WOOD := &"wood"
const STONE := &"stone"
## kind คือชนิดใน Stockpile
const ITEMS: Dictionary[StringName, Dictionary] = {
	WOOD: {"id": WOOD, "kind": Goods.Kind.WOOD, "display_name_th": "ไม้", "category": Category.RAW_MATERIAL, "base_price_copper": 4, "town_hall_cap": 100},
	STONE: {"id": STONE, "kind": Goods.Kind.STONE, "display_name_th": "หิน", "category": Category.RAW_MATERIAL, "base_price_copper": 5, "town_hall_cap": 100},
}


static func ids() -> Array[StringName]:
	return ITEMS.keys()


static func id_of(kind: int) -> StringName:
	for id in ITEMS:
		if ITEMS[id].kind == kind:
			return id
	return &""


static func kind_of(id: StringName) -> Goods.Kind:
	return ITEMS[id].kind


static func name_of(id: StringName) -> String:
	return ITEMS[id].display_name_th


static func base_price(id: StringName) -> int:
	return ITEMS[id].base_price_copper


static func town_hall_cap(id: StringName) -> int:
	return ITEMS[id].town_hall_cap


## ระดับราคาเมื่อคลังมีของ amount จาก cap ลำดับใน EconomyConfig.PRICE_TIERS
static func tier_at(amount: int, cap: int) -> int:
	for i in EconomyConfig.PRICE_TIERS.size():
		if amount * 100 <= int(EconomyConfig.PRICE_TIERS[i][0]) * cap:
			return i
	return EconomyConfig.PRICE_TIERS.size() - 1


## ทองแดงต่อหน่วยของระดับนั้น ปัดเป็นจำนวนเต็มใกล้สุด
static func price_at(id: StringName, tier: int) -> int:
	return maxi((base_price(id) * int(EconomyConfig.PRICE_TIERS[tier][1]) + 50) / 100, EconomyConfig.LEAST_PRICE)


## ค่าของ quantity หน่วยถัดไปเมื่อคลังมีอยู่แล้ว current_stock ไม่ใส่ cap คือที่เก็บของศาลากลางอย่างเดียว
static func calculate_marginal_cost(id: StringName, current_stock: int, quantity: int, cap := 0) -> int:
	var room := cap if cap > 0 else town_hall_cap(id)
	var sum := 0
	for unit in range(current_stock + 1, current_stock + quantity + 1):
		sum += price_at(id, tier_at(unit, room))
	return sum
