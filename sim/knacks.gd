class_name Knacks
extends RefCounted
## ความเก่งและความชอบของแต่ละคนต่อแต่ละงาน (T164) สองเรื่องนี้ไม่เกี่ยวกัน คนเก่งที่ไม่ชอบก็มี
## เก็บใน Villager.knacks: งาน -> {aptitude, preference, discovered, trial_progress} ค่าจริงสุ่มตั้งแต่เกิด ผู้เล่นรู้เมื่อส่งของครบเที่ยว
## เพิ่มอาชีพใหม่: ต่อท้าย Work ใส่ชื่อใน NAMES แล้วใส่ใน ROLLED คนเดิมที่ยังไม่มีค่าของงานนั้นได้ค่าจาก roll()

## ต่อท้ายเท่านั้น
enum Work { LOGGING, MINING, BUILDING, FARMING, CRAFTING }
enum Aptitude { INEPT, AVERAGE, SKILLED, GIFTED }
enum Preference { DISLIKES, NEUTRAL, LIKES, LOVES }

const NAMES: Dictionary[int, String] = {Work.LOGGING: "ตัดไม้", Work.MINING: "ขุดหิน", Work.BUILDING: "ก่อสร้าง", Work.FARMING: "ทำไร่", Work.CRAFTING: "งานช่าง"}
const APTITUDE_NAMES: Array[String] = ["ไม่ถนัด", "พอใช้", "เก่ง", "มีพรสวรรค์"]
const PREFERENCE_NAMES: Array[String] = ["ไม่ชอบ", "เฉยๆ", "ชอบ", "รัก"]
## งานที่มีในเกมตอนนี้
const ROLLED: Array[Work] = [Work.LOGGING, Work.MINING]
const WORK_OF: Dictionary[int, Work] = {Goods.Kind.WOOD: Work.LOGGING, Goods.Kind.STONE: Work.MINING}
## งานที่ยังไม่เคยสุ่มให้คนนี้ เช่น คนของเกมเต็ม
const PLAIN := {"aptitude": Aptitude.AVERAGE, "preference": Preference.NEUTRAL, "discovered": false, "trial_progress": 0}


## สุ่มให้ครบทุกงานใน ROLLED งานที่มีค่าแล้วไม่เปลี่ยน
static func roll(villager: Villager, rng: RandomNumberGenerator) -> void:
	for work in ROLLED:
		if not villager.knacks.has(work):
			villager.knacks[work] = {"aptitude": rng.rand_weighted(EconomyConfig.APTITUDE_ODDS), "preference": rng.rand_weighted(EconomyConfig.PREFERENCE_ODDS), "discovered": false, "trial_progress": 0}


static func of(villager: Villager, work: Work) -> Dictionary:
	return villager.knacks.get(work, PLAIN)


static func aptitude_of(villager: Villager, work: Work) -> Aptitude:
	return of(villager, work).aptitude as Aptitude


static func preference_of(villager: Villager, work: Work) -> Preference:
	return of(villager, work).preference as Preference


static func is_known(villager: Villager, work: Work) -> bool:
	return of(villager, work).discovered


static func trips_of(villager: Villager, work: Work) -> int:
	return of(villager, work).trial_progress


## ทำงานนี้เร็วเป็นกี่เท่าของคนทั่วไป
static func speed_of(villager: Villager, work: Work) -> float:
	return EconomyConfig.APTITUDE_SPEED[aptitude_of(villager, work)]


static func reveal(villager: Villager, work: Work) -> void:
	if villager.knacks.has(work):
		villager.knacks[work].discovered = true


## ส่งของครบหนึ่งเที่ยว คืน true ถ้าเพิ่งรู้ความถนัดจากเที่ยวนี้
static func add_trip(villager: Villager, work: Work) -> bool:
	if not villager.knacks.has(work) or is_known(villager, work):
		return false
	villager.knacks[work].trial_progress += 1
	if villager.knacks[work].trial_progress < EconomyConfig.DISCOVERY_TRIPS_REQUIRED:
		return false
	reveal(villager, work)
	return true


## สำหรับหน้าจอ: "เก่ง · ไม่ชอบ" หรือ "?" ถ้ายังไม่รู้
static func text(villager: Villager, work: Work) -> String:
	if not is_known(villager, work):
		return "?"
	return "%s · %s" % [APTITUDE_NAMES[aptitude_of(villager, work)], PREFERENCE_NAMES[preference_of(villager, work)]]


static func news(villager: Villager, work: Work) -> String:
	return "ค้นพบแล้ว: %s มีความเก่งระดับ %s และ%sในงาน%s" % [villager.name, APTITUDE_NAMES[aptitude_of(villager, work)], PREFERENCE_NAMES[preference_of(villager, work)], NAMES[work]]
