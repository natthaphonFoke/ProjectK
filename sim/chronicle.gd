class_name Chronicle
extends RefCounted
## บันทึกของเมือง: ใครมา ใครจากไป และเหตุการณ์ใหญ่ เรียงจากเก่าไปใหม่

signal added(entry: Dictionary)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { FOUNDED, ARRIVED, STARVED, MOVED_OUT, RAID_WON, RAIDED, ROBBED, KILLED, SAVED, HERO, WANDERER, CONQUERED, LOST_FAR, STORY, FESTIVAL, ERA, CASTLE, SIEGE, HELPED_TOWN, SHOP, HUNTED, EXODUS, DIED_ILL, FIRE, BATTLE, DISCOVERY, DUEL }

const TEXTS: Array[String] = [
	"ก่อตั้งหมู่บ้าน", "%s ย้ายเข้ามาอยู่", "%s อดอาหารจนเสียชีวิต", "%s ย้ายออกจากหมู่บ้าน",
	"ช่วยกันไล่%sไปได้", "%sบุกเข้ามา", "%s", "%s เสียชีวิตจากการต่อสู้", "%s",
	"%s", "%s ฮีโร่พเนจรมาอยู่ด้วย",
	"ปราบ%sได้สำเร็จ", "%s ไม่ได้กลับมาจากการเดินทาง", "%s", "จัดงานเทศกาล มีคนมา %s คน", "เติบโตเป็น%s", "สร้างปราสาทสำเร็จ", "ผ่านศึกใหญ่ ล้มผู้บุกรุกได้ %s ตัว",
	"ส่ง%s", "%s", "ยกพวกไปไล่%sถึงที่พัก", "อพยพมาจากเมือง%s มาตั้งต้นใหม่ที่นี่",
	"%s ป่วยหนักจนจากไป", "%s", "%s", "%s", "%s",
]
## เรื่องที่ไม่ลบแม้บันทึกเต็ม
const LASTING: Array[Kind] = [Kind.FOUNDED, Kind.STARVED, Kind.KILLED, Kind.HERO, Kind.WANDERER, Kind.CONQUERED, Kind.LOST_FAR, Kind.ERA, Kind.CASTLE, Kind.SIEGE, Kind.EXODUS, Kind.DIED_ILL, Kind.BATTLE, Kind.DISCOVERY, Kind.DUEL]
## ภัยเล็กที่หน้าพงศาวดารซ่อนไว้
const SMALL: Array[Kind] = [Kind.RAID_WON, Kind.RAIDED, Kind.ROBBED, Kind.HUNTED]
## เรื่องที่เกิดทีละหลายคนในวันเดียว
const MERGED: Dictionary[Kind, String] = {
	Kind.ARRIVED: "มีคนย้ายเข้ามา %d คน", Kind.SAVED: "ช่วยชีวิตกันไว้ได้ %d คน", Kind.KILLED: "เสียชีวิตจากการต่อสู้ %d คน",
	Kind.MOVED_OUT: "ย้ายออกไป %d คน"}
const MAX_ENTRIES := 200

## tick ปัจจุบัน ตั้งโดย Simulation
var now := 0
## แต่ละเรื่องมี kind who tick และ story ถ้าเป็นศึกใหญ่ (Sagas)
var entries: Array[Dictionary] = []


func add(kind: Kind, who := "", story := {}) -> void:
	var entry := {"kind": kind, "who": who, "tick": now}
	if not story.is_empty():
		entry.story = story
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


static func is_small(entry: Dictionary) -> bool:
	return entry.kind in SMALL and not entry.has("story")


## เรื่องสำหรับหน้าพงศาวดาร ใหม่สุดก่อน เรื่องใน MERGED ของวันเดียวกันรวมเป็นบรรทัดเดียว แต่ละเรื่องมี day text entry
func pages(with_small := false) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var merged: Dictionary[String, Dictionary] = {}
	for i in range(entries.size() - 1, -1, -1):
		var entry := entries[i]
		if is_small(entry) and not with_small:
			continue
		var page := {"day": day_name(entry.tick), "entry": entry, "text": text(entry)}
		if MERGED.has(entry.kind):
			var key := "%s %d" % [page.day, entry.kind]
			if merged.has(key):
				merged[key].names.push_front(entry.who)
				continue
			page.names = [entry.who]
			merged[key] = page
		found.append(page)
	for page: Dictionary in merged.values():
		if page.names.size() > 1:
			page.text = MERGED[page.entry.kind] % page.names.size()
			# เรื่องช่วยชีวิตเก็บเป็นทั้งประโยค ไม่ใช่ชื่อ
			if page.entry.kind != Kind.SAVED:
				page.text += ": " + Sagas.names_text(page.names, 6)
	return found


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
