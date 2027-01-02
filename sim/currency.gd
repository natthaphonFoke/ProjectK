class_name Currency
extends RefCounted
## เงินสามระดับ (T164) เก็บเป็นทองแดงจำนวนเต็มตัวเดียวเสมอ แยกเป็นทอง เงิน ทองแดงเฉพาะตอนแสดงผล จึงไม่มีเศษทศนิยม

const COPPER_PER_GOLD := EconomyConfig.COPPER_PER_SILVER * EconomyConfig.SILVER_PER_GOLD
## เรียงจากใหญ่ไปเล็ก
const NAMES: Dictionary[StringName, String] = {&"gold": "ทอง", &"silver": "เงิน", &"copper": "ทองแดง"}


static func split(total_copper: int) -> Dictionary[StringName, int]:
	var left := maxi(total_copper, 0)
	return {&"gold": left / COPPER_PER_GOLD, &"silver": left % COPPER_PER_GOLD / EconomyConfig.COPPER_PER_SILVER, &"copper": left % EconomyConfig.COPPER_PER_SILVER}


static func join(gold: int, silver: int, copper: int) -> int:
	return gold * COPPER_PER_GOLD + silver * EconomyConfig.COPPER_PER_SILVER + copper


## เช่น "5 เงิน 20 ทองแดง" ไม่บอกระดับที่เป็นศูนย์ ไม่มีเงินเลยคือ "0 ทองแดง"
static func text(total_copper: int) -> String:
	var parts := split(total_copper)
	var words := PackedStringArray()
	for name in NAMES:
		if parts[name] > 0:
			words.append("%d %s" % [parts[name], NAMES[name]])
	return " ".join(words) if words else "0 %s" % NAMES[&"copper"]


## ครบทุกระดับ เช่น "0 ทอง 5 เงิน 0 ทองแดง"
static func full_text(total_copper: int) -> String:
	var parts := split(total_copper)
	return " ".join(NAMES.keys().map(func(name: StringName) -> String: return "%d %s" % [parts[name], NAMES[name]]))
