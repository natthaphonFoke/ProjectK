class_name Goods
extends RefCounted
## ชนิดของทรัพยากรในคลัง

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { WOOD, STONE, CROPS, MEAT, BREAD, WOOL, CLOTH, ALE, ORE, TOOLS, FISH, FRUIT, PELT }

const NAMES: Dictionary[int, String] = {
	Kind.WOOD: "ไม้",
	Kind.STONE: "หิน",
	Kind.CROPS: "พืชผล",
	Kind.MEAT: "เนื้อสัตว์",
	Kind.BREAD: "ขนมปัง",
	Kind.WOOL: "ขนแกะ",
	Kind.CLOTH: "ผ้า",
	Kind.ALE: "เอล",
	Kind.ORE: "แร่เหล็ก",
	Kind.TOOLS: "เครื่องมือ",
	Kind.FISH: "ปลา",
	Kind.FRUIT: "ผลไม้",
	Kind.PELT: "หนังขน",
}

const FOODS: Array[Kind] = [Kind.CROPS, Kind.MEAT, Kind.BREAD, Kind.FISH, Kind.FRUIT]
## ของที่ต้องมีอาคารเฉพาะก่อนจึงมีใครหา
const CRAFTED: Dictionary[int, StringName] = {
	Kind.BREAD: &"bakery", Kind.WOOL: &"pasture", Kind.CLOTH: &"weaver", Kind.ALE: &"tavern",
	Kind.ORE: &"mine", Kind.TOOLS: &"smithy", Kind.FISH: &"fishery", Kind.FRUIT: &"orchard",
	# ไม่มีอาคารไหนทำได้ ต้องล้มสัตว์ร้าย
	Kind.PELT: &""}


## เช่น "ไม้ 20 หิน 10"
static func describe(amounts: Dictionary[int, int]) -> String:
	var parts := PackedStringArray()
	for kind in amounts:
		parts.append("%s %d" % [NAMES[kind], amounts[kind]])
	return " ".join(parts)
