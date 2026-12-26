class_name Goods
extends RefCounted
## ชนิดของทรัพยากรในคลัง

enum Kind { WOOD, STONE, CROPS, MEAT }

const NAMES: Dictionary[int, String] = {
	Kind.WOOD: "ไม้",
	Kind.STONE: "หิน",
	Kind.CROPS: "พืชผล",
	Kind.MEAT: "เนื้อสัตว์",
}

const FOODS: Array[Kind] = [Kind.CROPS, Kind.MEAT]


## เช่น "ไม้ 20 หิน 10"
static func describe(amounts: Dictionary[int, int]) -> String:
	var parts := PackedStringArray()
	for kind in amounts:
		parts.append("%s %d" % [NAMES[kind], amounts[kind]])
	return " ".join(parts)
