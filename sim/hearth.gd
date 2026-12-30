class_name Hearth
extends RefCounted
## ฟืนก่อไฟตอนเย็น ไม้หมดคืนไหนบ้านก็หนาวคืนนั้น ฤดูหนาวใช้มากกว่าปกติ

## จำนวนคนที่ไฟหนึ่งกองให้ความอุ่นได้ต่อไม้หนึ่งหน่วย
const PEOPLE_PER_LOG := 2
const LIGHT_HOUR := 18.0

signal went_cold(people: int)

## ตั้งโดย Simulation
var season := Seasons.Kind.SPRING
var _town: Town
var _villagers: Array[Villager]
var _memories: Memories


func _init(town: Town, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_villagers = villagers
	_memories = memories


## ไม้ที่ต้องใช้คืนนี้ทั้งเมือง
func wood_needed() -> int:
	var total := 0
	for home in _residents():
		total += _logs(_residents()[home].size())
	return total


## เรียกวันละครั้งตอนเย็น บ้านที่ได้ไม้ก่อนคือบ้านที่สร้างก่อน
func light_all() -> void:
	var homes := _residents()
	var cold := 0
	for home in homes:
		if _town.stock.spend({Goods.Kind.WOOD: _logs(homes[home].size())}):
			continue
		for villager: Villager in homes[home].filter(func(who: Villager) -> bool: return not who.has_coat):
			_memories.record(villager, Memories.Kind.COLD_NIGHT)
			cold += 1
	if cold > 0:
		went_cold.emit(cold)


## ไม้ที่แต่ละหลังต้องใช้คืนนี้ เรียงตามลำดับที่ได้แจก
func logs_by_home() -> Dictionary[int, int]:
	var needs: Dictionary[int, int] = {}
	var homes := _residents()
	for home in homes:
		needs[home] = _logs(homes[home].size())
	return needs


func _logs(people: int) -> int:
	return ceili(float(people) / PEOPLE_PER_LOG) * Seasons.LOGS[season]


func _residents() -> Dictionary[int, Array]:
	var homes: Dictionary[int, Array] = {}
	for villager in _villagers:
		if not homes.has(villager.home):
			homes[villager.home] = []
		homes[villager.home].append(villager)
	homes.sort()
	return homes
