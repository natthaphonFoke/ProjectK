class_name Skies
extends RefCounted
## คืนฝนดาวตก ปีละครั้งกลางฤดูร้อน คนที่ยังอยู่ข้างนอกได้ดูด้วยกัน

signal began(watching: int)

## วันที่เท่าไรของปี
const DAY_OF_YEAR := 5
const BEGIN := 20.6
const END := 3.4
## ดูไปสักพักแล้วจึงจำได้
const REMEMBER_HOUR := 21.4

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func is_star_day(day: int) -> bool:
	return Seasons.day_of_year(day) == DAY_OF_YEAR


## ดาวกำลังตกอยู่หรือไม่ หลังเที่ยงคืนยังเป็นคืนเดิม
func is_falling() -> bool:
	var hour := _sim.hour()
	return is_star_day(_sim.day()) if hour >= BEGIN else hour < END and is_star_day(_sim.day() - 1)


func tick(now: int) -> void:
	if not is_star_day(Simulation.day_at(now)):
		return
	if now == Raids.tick_of(Simulation.day_at(now), BEGIN):
		began.emit(_watchers().size())
	if now == Raids.tick_of(Simulation.day_at(now), REMEMBER_HOUR):
		for villager in _watchers():
			_sim.memories.record(villager, Memories.Kind.STARGAZED)


func _watchers() -> Array[Villager]:
	return _sim.villagers.filter(func(villager: Villager) -> bool: return not villager.indoors and villager.task != Villager.Task.SLEEP)
