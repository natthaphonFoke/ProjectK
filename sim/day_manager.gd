class_name DayManager
extends RefCounted
## นับวันของ SimpleTown (T167) จากเวลาที่เล่น เริ่มวันที่ 1 ภาพในเมืองยังเป็นกลางวันตลอด ความยาววันอยู่ที่ EconomyConfig.DAY_SECONDS

signal day_changed(day: int)

var day := 1
## วินาทีที่ผ่านไปของวันนี้
var seconds := 0.0


func tick(delta: float) -> void:
	seconds += delta
	while seconds >= EconomyConfig.DAY_SECONDS:
		seconds -= EconomyConfig.DAY_SECONDS
		day += 1
		day_changed.emit(day)


func to_data() -> Dictionary:
	return {"day": day, "seconds": seconds}


func load_data(data: Dictionary) -> void:
	day = data.get("day", 1)
	seconds = data.get("seconds", 0.0)
