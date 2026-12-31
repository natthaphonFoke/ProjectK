class_name Uplift
extends RefCounted
## เมืองขึ้นเลเวลแล้ว ช่างไล่เปลี่ยนอาคารเก่าให้เข้ากับเมืองทีละหลัง ศาลากลางก่อนเป็นงานใหญ่ของทั้งหมู่บ้าน
## ระหว่างเปลี่ยนอาคารยังใช้งานได้ ใช้ของเท่าส่วนต่าง

## เริ่มเปลี่ยนหลังใหม่
signal began(building: Building)
signal raised(building: Building)

const CHECK_TICKS := 50
## ของที่ต้องเหลือในคลังหลังจ่าย เปลี่ยนศาลากลางไม่ต้องเหลือ
const LEFT_OVER := 12

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	_sim.construction.finished.connect(func(building: Building) -> void:
		if building.was_raised:
			building.was_raised = false
			raised.emit(building))


func tick(now: int) -> void:
	var town := _sim.town
	if not town.has_levels or now % CHECK_TICKS != 0 or not _sim.raids.is_calm():
		return
	if town.buildings.values().any(func(building: Building) -> bool: return building.is_rising):
		return
	var next := next_up()
	if next == null:
		return
	var is_hall := next.type == BuildingTypes.TOWN_HALL
	var cost := BuildingLevels.raise_cost(next.type, next.level, next.level + 1)
	for kind in cost:
		if town.stock.amount(kind) < cost[kind] + (0 if is_hall else LEFT_OVER) + town.quarter.reserve.get(kind, 0):
			town.stock.request(kind)
			return
	town.start_raise(next)
	next.is_urgent = is_hall
	began.emit(next)


## หลังที่ควรเปลี่ยนต่อไป ศาลากลางก่อน แล้วหลังที่เก่าสุด null ถ้าทุกหลังทันเมืองแล้ว
func next_up() -> Building:
	var best: Building = null
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.COTTAGE or building.level >= _sim.town.build_level(building.type):
			continue
		if building.type == BuildingTypes.TOWN_HALL:
			return building if building.is_done() else null
		if building.is_done() and building.on_road and not building.is_burning and (best == null or building.id < best.id):
			best = building
	return best


## อาคารที่ยังไม่ทันเลเวลของเมือง
func left() -> int:
	return _sim.town.buildings.values().filter(func(building: Building) -> bool:
		return building.type != BuildingTypes.COTTAGE and building.level < _sim.town.build_level(building.type)).size()
