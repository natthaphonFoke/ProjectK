class_name Foe
extends Traveler
## ผู้บุกรุกหนึ่งตัว ค่าพลังของแต่ละชนิดรวมอยู่ที่นี่

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { WOLF, BANDIT, THIEF, GOBLIN, OGRE }
## BREAKING คือกำลังทุบประตูกำแพง (Ramparts)
enum Mode { COMING, LOOTING, LEAVING, BREAKING }

const NAMES: Array[String] = ["หมาป่า", "โจรป่า", "หัวขโมย", "ก็อบลิน", "ยักษ์"]
const HEALTH: Array[float] = [0.9, 1.3, 0.7, 0.6, 5.5]
const DAMAGE: Array[float] = [0.10, 0.13, 0.06, 0.07, 0.28]
const STRIKE_TIME: Array[float] = [1.6, 1.6, 1.8, 1.3, 2.4]
const SPEED: Array[float] = [2.7, 2.0, 2.0, 2.3, 1.3]
## ตอนหนีวิ่งเร็วขึ้น
const RUN := 1.35
## ขนของหรือคาบเนื้อไปได้ครั้งละเท่าใด และใช้เวลากี่วินาที
const LOOT: Array[int] = [6, 12, 15, 6, 40]
const LOOT_TIME: Array[float] = [5.0, 4.0, 6.0, 3.0, 8.0]
const REACH := 1.5
const DAZED_PACE := 0.2
const SAVED_FIELDS: Array[String] = [
	"id", "kind", "mode", "position", "previous_position", "path", "health", "cooldown", "victim",
	"loot_kind", "loot", "wait", "spotted", "is_struck", "taunted_by", "dazed",
]

var id: int
var kind := Kind.WOLF
var mode := Mode.COMING
var health := 1.0
## วินาทีก่อนโจมตีครั้งต่อไป
var cooldown := 0.0
## หมายเลขคนที่กำลังไล่ เป็น 0 ถ้าไม่มี
var victim := 0
var loot_kind := Goods.Kind.WOOD
var loot := 0
## วินาทีที่เหลือของการหยิบของ
var wait := 0.0
## มีชาวบ้านเห็นแล้ว
var spotted := false
var is_struck := false
## หมายเลขผู้พิทักษ์ที่ดึงความสนใจไว้
var taunted_by := 0
## วินาทีที่ยังมึนจากค้อน เดินช้าและตีไม่ได้
var dazed := 0.0


static func many(of: Kind, count: int) -> String:
	return "%s %d %s" % [NAMES[of], count, "คน" if of in [Kind.BANDIT, Kind.THIEF] else "ตัว"]


func speed() -> float:
	return SPEED[kind] * (RUN if mode == Mode.LEAVING else 1.0) * (DAZED_PACE if dazed > 0.0 else 1.0)


func to_data() -> Dictionary:
	var data := {}
	for field in SAVED_FIELDS:
		var value: Variant = get(field)
		data[field] = value.duplicate() if value is Array else value
	return data


func load_data(data: Dictionary) -> void:
	for field in SAVED_FIELDS:
		if field == "path":
			path.assign(data.path)
		elif data.has(field):
			set(field, data[field])
