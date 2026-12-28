class_name Seasons
extends RefCounted
## ฤดูกาลคิดจากวันที่เสมอจึงไม่ต้องบันทึก ฤดูละ 3 วัน เมืองใหม่เริ่มฤดูใบไม้ผลิ และเจอหนาวแรกในวันที่ 10

enum Kind { SPRING, SUMMER, AUTUMN, WINTER }

const NAMES: Array[String] = ["ฤดูใบไม้ผลิ", "ฤดูร้อน", "ฤดูใบไม้ร่วง", "ฤดูหนาว"]
const DAYS := 3
## ชั่วโมงของเช้าวันแรกที่ทั้งเมืองรู้ว่าเปลี่ยนฤดูแล้ว
const NOTICE_HOUR := 7.0
## ตัวคูณของที่เกิดเองในแต่ละฤดู
const GROWTH: Dictionary[StringName, Array] = {
	BuildingTypes.FARM: [1.0, 1.15, 1.35, 0.4],
	BuildingTypes.HUNTER: [1.0, 1.0, 1.1, 0.8],
	BuildingTypes.FISHERY: [1.05, 1.15, 1.0, 0.45],
	BuildingTypes.ORCHARD: [0.75, 1.35, 1.45, 0.0],
	BuildingTypes.PASTURE: [1.0, 1.1, 1.0, 0.7],
}
## ฟืนต่อกองไฟ
const LOGS: Array[int] = [1, 1, 1, 2]
## โอกาสที่ภัยครั้งต่อไปจะเป็นหมาป่า เทียบกับปกติ
const WOLVES: Array[float] = [1.0, 0.8, 1.0, 2.2]


static func of(day: int) -> Kind:
	return (day - 1) / DAYS % Kind.size() as Kind


## วันแรกของฤดูนั้นครั้งถัดไป นับวันนี้ด้วยถ้าเป็นวันแรกพอดี
static func next_start(kind: Kind, day: int) -> int:
	var year := DAYS * Kind.size()
	return day + posmod(kind * DAYS + 1 - day, year)


static func day_of_year(day: int) -> int:
	return (day - 1) % (DAYS * Kind.size()) + 1


static func is_first_day(day: int) -> bool:
	return (day - 1) % DAYS == 0


static func growth(type: StringName, season: Kind) -> float:
	return GROWTH[type][season] if GROWTH.has(type) else 1.0


## เวลาของปีแบบต่อเนื่อง 0 ถึง 4 เลขเต็มคือเที่ยงคืนที่เปลี่ยนฤดู ใช้ไล่สีภาพ
static func time_of_year(seconds: float) -> float:
	var days := (Simulation.START_HOUR + seconds * 24.0 / Simulation.DAY_SECONDS) / 24.0
	return fposmod(days / DAYS, float(Kind.size()))
