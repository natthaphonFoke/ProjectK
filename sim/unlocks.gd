class_name Unlocks
extends RefCounted
## อาคารกลางเกมเปิดทีละหลังตั้งแต่ยังเป็นหมู่บ้าน เมื่อเมืองพร้อมใช้จริง ไม่ต้องรอเป็นเมืองแล้วเปิดพร้อมกันหมด
## เปิดแล้วเปิดเลย (Town.opened) และบอกได้ว่าแต่ละหลังรออะไรอยู่

const CHECK_TICKS := 50
## คนกี่คนจึงเปิด
const PEOPLE: Dictionary[StringName, int] = {
	BuildingTypes.MINE: 18, BuildingTypes.GUARD_HALL: 20, BuildingTypes.WATCHTOWER: 22, BuildingTypes.SCHOOL: 25, BuildingTypes.CHAPEL: 30}
## เปิดเมื่อมีอาคารนี้แล้ว
const AFTER: Dictionary[StringName, StringName] = {BuildingTypes.SMITHY: BuildingTypes.MINE, BuildingTypes.ARMORY: BuildingTypes.SMITHY}
## เปิดก่อนกำหนดเมื่อมีคนเจ็บจากการสู้แล้ว
const AFTER_WOUNDS: Array[StringName] = [BuildingTypes.GUARD_HALL, BuildingTypes.WATCHTOWER]

var enabled := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS or _sim.town.is_camp:
		return
	for type: StringName in PEOPLE.keys() + AFTER.keys() + [BuildingTypes.GUILD_HALL, BuildingTypes.POTION_SHOP, BuildingTypes.ARENA]:
		if not _sim.town.opened.has(type) and _is_ready(type):
			_sim.town.open_up(type)


func _is_ready(type: StringName) -> bool:
	if type == BuildingTypes.GUILD_HALL:
		return _sim.heroes.count() > 0
	if type == BuildingTypes.ARENA:
		return _sim.duels.fought() > 0
	if type == BuildingTypes.POTION_SHOP:
		return _sim.medicine.knows_any()
	if AFTER.has(type):
		return _sim.town.has_any(AFTER[type])
	return _sim.residents().size() >= PEOPLE[type] or type in AFTER_WOUNDS and _sim.medicine.has_wounds


## อาคารนี้รออะไรอยู่ เช่น "เปิดเมื่อมีคน 20 คน (ตอนนี้ 14)" ว่างถ้าไม่ได้เปิดด้วยระบบนี้
func text_of(type: StringName) -> String:
	if not enabled or type not in BuildingTypes.DISCOVERED and not BuildingTypes.ERAS.has(type):
		return ""
	if _sim.town.is_camp:
		return "เปิดหลังค่ายเป็นหมู่บ้าน แล้ว%s" % _reason(type) if _reason(type) else ""
	return "เปิดเมื่อ%s" % _reason(type) if _reason(type) else ""


func _reason(type: StringName) -> String:
	if type == BuildingTypes.GUILD_HALL:
		return "มีฮีโร่คนแรก"
	if type == BuildingTypes.ARENA:
		return "มีคนมาดวลครั้งแรกแล้ว"
	if type == BuildingTypes.POTION_SHOP:
		return "%sคิดสูตรยาแรกได้" % BuildingTypes.NAMES[BuildingTypes.HERBALIST]
	if AFTER.has(type):
		return "มี%sแล้ว" % BuildingTypes.NAMES[AFTER[type]]
	if PEOPLE.has(type):
		return "มีคน %d คน (ตอนนี้ %d)%s" % [PEOPLE[type], _sim.residents().size(), " หรือหลังมีคนเจ็บจากการสู้" if type in AFTER_WOUNDS else ""]
	return ""


func to_data() -> Dictionary:
	return {"enabled": enabled, "opened": _sim.town.opened.keys()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	for type: StringName in data.get("opened", []):
		_sim.town.opened[type] = true
