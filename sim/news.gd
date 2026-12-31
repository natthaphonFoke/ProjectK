class_name News
extends RefCounted
## ข่าวของเมืองที่อ่านย้อนหลังได้ เรื่องชนิดเดียวกันที่มาใกล้กันรวมเป็นบรรทัดเดียว เก็บสามวันล่าสุด

signal changed

const KEEP_DAYS := 3
const MOST := 60
## เรื่องชนิดเดียวกันภายในกี่ชั่วโมงเกมรวมเป็นบรรทัดเดียว
const GROUP_HOURS := 4.0

## ใหม่สุดอยู่ท้าย แต่ละเรื่องมี text tone tick at count group
var entries: Array[Dictionary] = []
var unread := 0


## many คือข้อความเมื่อรวมหลายเรื่อง มี %d เป็นจำนวน tone เป็นเลขของสีที่หน้าจอใช้
func add(now: int, text: String, tone := 0, at := Town.NOWHERE, group := "", many := "") -> void:
	var recent := now - roundi(GROUP_HOURS / 24.0 * Simulation.DAY_SECONDS / Simulation.STEP)
	for i in range(entries.size() - 1, -1, -1):
		var old := entries[i]
		if old.tick < recent:
			break
		if group and old.group == group or not group and old.text == text:
			entries.remove_at(i)
			var count: int = old.count + 1
			entries.append({"text": many % count if many else text, "tone": tone, "tick": now, "at": at, "count": count, "group": group})
			unread = maxi(unread, 1)
			changed.emit()
			return
	entries.append({"text": text, "tone": tone, "tick": now, "at": at, "count": 1, "group": group})
	unread += 1
	var oldest := now - roundi(KEEP_DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	while entries.size() > MOST or entries[0].tick < oldest:
		entries.pop_front()
	unread = mini(unread, entries.size())
	changed.emit()


func read_all() -> void:
	if unread > 0:
		unread = 0
		changed.emit()


func to_data() -> Dictionary:
	return {"entries": entries.duplicate(true), "unread": unread}


func load_data(data: Dictionary) -> void:
	entries.assign(data.get("entries", []))
	unread = data.get("unread", 0)
