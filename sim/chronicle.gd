class_name Chronicle
extends RefCounted
## บันทึกของเมือง: ใครมา ใครจากไป และเหตุการณ์ใหญ่ เรียงจากเก่าไปใหม่

signal added(entry: Dictionary)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { FOUNDED, ARRIVED, STARVED, MOVED_OUT, RAID_WON, RAIDED, ROBBED, KILLED, SAVED, HERO, WANDERER, CONQUERED, LOST_FAR, STORY, FESTIVAL, ERA, CASTLE, SIEGE, HELPED_TOWN, SHOP, HUNTED, EXODUS, DIED_ILL, FIRE }

const TEXTS: Array[String] = [
	"ก่อตั้งหมู่บ้าน", "%s ย้ายเข้ามาอยู่", "%s อดอาหารจนเสียชีวิต", "%s ย้ายออกจากหมู่บ้าน",
	"ช่วยกันไล่%sไปได้", "%sบุกเข้ามา", "%s", "%s เสียชีวิตจากการต่อสู้", "%s",
	"%s", "%s ฮีโร่พเนจรมาอยู่ด้วย",
	"ปราบ%sได้สำเร็จ", "%s ไม่ได้กลับมาจากการเดินทาง", "%s", "จัดงานเทศกาล มีคนมา %s คน", "เติบโตเป็น%s", "สร้างปราสาทสำเร็จ", "ผ่านศึกใหญ่ ล้มผู้บุกรุกได้ %s ตัว",
	"ส่ง%s", "%s", "ยกพวกไปไล่%sถึงที่พัก", "อพยพมาจากเมือง%s มาตั้งต้นใหม่ที่นี่",
	"%s ป่วยหนักจนจากไป", "%s",
]
## เรื่องที่ไม่ลบแม้บันทึกเต็ม
const LASTING: Array[Kind] = [Kind.FOUNDED, Kind.STARVED, Kind.KILLED, Kind.HERO, Kind.WANDERER, Kind.CONQUERED, Kind.LOST_FAR, Kind.ERA, Kind.CASTLE, Kind.SIEGE, Kind.EXODUS, Kind.DIED_ILL]
const MAX_ENTRIES := 200

## tick ปัจจุบัน ตั้งโดย Simulation
var now := 0
## แต่ละเรื่องมี kind who tick
var entries: Array[Dictionary] = []


func add(kind: Kind, who := "") -> void:
	var entry := {"kind": kind, "who": who, "tick": now}
	entries.append(entry)
	if entries.size() > MAX_ENTRIES:
		_forget_one()
	added.emit(entry)


## วันที่ของเรื่อง เรื่องก่อนย้ายเมืองไม่มีวันของที่นี่
static func day_name(tick: int) -> String:
	return "วันที่ %d" % Simulation.day_at(tick) if tick >= 0 else "เมืองเดิม"


static func text(entry: Dictionary) -> String:
	var line := TEXTS[entry.kind]
	return line % entry.who if "%s" in line else line


func to_data() -> Array[Dictionary]:
	return entries.duplicate(true)


func load_data(data: Array) -> void:
	entries.assign(data.duplicate(true))


func _forget_one() -> void:
	for i in entries.size():
		if entries[i].kind not in LASTING:
			entries.remove_at(i)
			return
	entries.remove_at(1)
