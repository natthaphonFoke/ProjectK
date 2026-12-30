class_name Region
extends RefCounted
## โลกรอบเมือง: เมืองเพื่อนบ้านกับไมตรีที่มีต่อกัน และรังของผู้บุกรุก
## รังที่ปราบแล้วสงบไปหลายวัน ระหว่างนั้นพวกนั้นไม่มาบุกเมือง

signal changed
## ไมตรีเพิ่งถึงขั้นเมืองพี่เมืองน้อง
signal became_close(place: Place)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Place { SALT_BAY, SILK_HILL, GREY_MINE, GRAIN_PLAIN, WOLF_GORGE, RED_CAMP, GOBLIN_DEN, OGRE_CAVE }

const TOWNS: Array[Place] = [Place.SALT_BAY, Place.SILK_HILL, Place.GREY_MINE, Place.GRAIN_PLAIN]
const LAIRS: Array[Place] = [Place.WOLF_GORGE, Place.RED_CAMP, Place.GOBLIN_DEN, Place.OGRE_CAVE]
const NAMES: Array[String] = ["ท่าเกลือ", "เนินไหม", "เหมืองเทา", "ทุ่งรวง", "โตรกหมาป่า", "ค่ายโจรเขาแดง", "โพรงก็อบลิน", "ถ้ำยักษ์"]
const HINTS: Array[String] = [
	"เมืองท่าริมทะเล มีปลาเค็มและผ้าจากแดนไกล", "เมืองช่างทอบนเนินเขา",
	"เมืองขุดแร่ในหุบเขา คนงานหิวอยู่เสมอ", "ทุ่งข้าวกว้างไกล ขาดไม้และหิน",
	"ฝูงหมาป่าอาศัยอยู่ในโตรกหินทางเหนือ", "พวกโจรซ่อนของที่ปล้นมาไว้ที่นี่",
	"ก็อบลินขุดโพรงใต้เนิน ออกมาขโมยของเป็นฝูง", "ครอบครัวยักษ์เฝ้าสมบัติเก่า ชาวบ้านธรรมดาสู้ไม่ไหว ต้องมีฮีโร่ไปด้วยหลายคน",
]
## วัฒนธรรมของแต่ละเมือง บ้านจึงหน้าตาไม่เหมือนกัน และเมืองใหญ่ที่สุดที่มีปราสาท
enum Culture { STONE, TIMBER, SNOW }
const CULTURES: Dictionary[int, Culture] = {
	Place.SALT_BAY: Culture.STONE, Place.SILK_HILL: Culture.TIMBER, Place.GREY_MINE: Culture.SNOW, Place.GRAIN_PLAIN: Culture.STONE}
const CULTURE_NAMES: Array[String] = ["บ้านหินลานอบอุ่น", "บ้านไม้หลังคาชัน", "บ้านหินคลุมหิมะ"]
const CAPITAL := Place.SALT_BAY
## วินาทีที่เดินไปถึงหนึ่งเที่ยว
const TRAVEL: Array[float] = [150.0, 110.0, 180.0, 130.0, 70.0, 130.0, 95.0, 200.0]
## ของที่เมืองนั้นรับซื้อ
const WANTS: Array[Array] = [
	[Goods.Kind.WOOD, Goods.Kind.BREAD, Goods.Kind.ALE, Goods.Kind.WOOL, Goods.Kind.FRUIT],
	[Goods.Kind.WOOL, Goods.Kind.ALE, Goods.Kind.STONE, Goods.Kind.MEAT, Goods.Kind.TOOLS, Goods.Kind.FISH, Goods.Kind.PELT],
	[Goods.Kind.BREAD, Goods.Kind.MEAT, Goods.Kind.ALE, Goods.Kind.WOOD, Goods.Kind.FISH, Goods.Kind.FRUIT, Goods.Kind.PELT],
	[Goods.Kind.STONE, Goods.Kind.CLOTH, Goods.Kind.WOOD, Goods.Kind.MEAT, Goods.Kind.TOOLS],
]
## ของที่เมืองนั้นมีขาย
const OFFERS: Array[Array] = [
	[Goods.Kind.MEAT, Goods.Kind.CLOTH, Goods.Kind.FISH], [Goods.Kind.CLOTH, Goods.Kind.BREAD, Goods.Kind.FRUIT],
	[Goods.Kind.STONE, Goods.Kind.WOOD, Goods.Kind.ORE], [Goods.Kind.CROPS, Goods.Kind.WOOL],
]
## ใครอยู่ในรัง กี่ตัว และมีอะไรให้เก็บ
const LAIR_FOES: Dictionary[int, Foe.Kind] = {
	Place.WOLF_GORGE: Foe.Kind.WOLF, Place.RED_CAMP: Foe.Kind.BANDIT, Place.GOBLIN_DEN: Foe.Kind.GOBLIN, Place.OGRE_CAVE: Foe.Kind.OGRE}
const LAIR_COUNT: Dictionary[int, int] = {Place.WOLF_GORGE: 5, Place.RED_CAMP: 8, Place.GOBLIN_DEN: 12, Place.OGRE_CAVE: 5}
const LAIR_COINS: Dictionary[int, int] = {Place.WOLF_GORGE: 30, Place.RED_CAMP: 150, Place.GOBLIN_DEN: 90, Place.OGRE_CAVE: 500}
const LAIR_LOOT: Dictionary[int, Dictionary] = {
	Place.WOLF_GORGE: {Goods.Kind.MEAT: 20, Goods.Kind.PELT: 14}, Place.RED_CAMP: {Goods.Kind.ALE: 20, Goods.Kind.CLOTH: 10},
	Place.GOBLIN_DEN: {Goods.Kind.PELT: 16, Goods.Kind.TOOLS: 6}, Place.OGRE_CAVE: {Goods.Kind.PELT: 40, Goods.Kind.CLOTH: 30}}
## ปราบครั้งหนึ่งแล้วกลับมาแข็งแรงขึ้นเท่านี้ ทั้งจำนวนและสมบัติ
const GROWTH := 0.25
const MAX_LEVEL := 6
## วันที่รังสงบหลังถูกปราบ
const QUIET_DAYS := 4.0
## ไมตรีเต็มที่ ราคาดีขึ้นเท่านี้
const FRIENDLY_PRICE := 0.25
const LEVELS: Array[float] = [0.25, 0.6]
const LEVEL_NAMES: Array[String] = ["คนแปลกหน้า", "คู่ค้า", "เมืองพี่เมืองน้อง"]

## 0 ถึง 1 ของแต่ละเมือง
var friendship: Array[float] = [0.0, 0.0, 0.0, 0.0]
## รังถูกปราบมาแล้วกี่ครั้ง
var beaten: Dictionary[int, int] = {}
## รังที่สงบอยู่ และ tick ที่จะกลับมา
var quiet_until: Dictionary[int, int] = {}


static func is_lair(place: Place) -> bool:
	return place in LAIRS


func befriend(place: Place, amount: float) -> void:
	var was_close := is_close(place)
	friendship[place] = clampf(friendship[place] + amount, 0.0, 1.0)
	changed.emit()
	if is_close(place) and not was_close:
		became_close.emit(place)


func is_close(place: Place) -> bool:
	return level_of(place) == LEVELS.size()


func level_of(place: Place) -> int:
	return LEVELS.filter(func(level: float) -> bool: return friendship[place] >= level).size()


func level_name(place: Place) -> String:
	return LEVEL_NAMES[level_of(place)]


func is_quiet(place: Place, now: int) -> bool:
	return quiet_until.get(place, 0) > now


## พวกนี้มาบุกเมืองได้หรือไม่ หัวขโมยเป็นพวกเดียวกับโจร
func sends(kind: Foe.Kind, now: int) -> bool:
	var home := Foe.Kind.BANDIT if kind == Foe.Kind.THIEF else kind
	return not is_quiet(LAIR_FOES.find_key(home), now)


func foes_at(place: Place) -> int:
	return roundi(LAIR_COUNT[place] * _strength(place))


func coins_at(place: Place) -> int:
	return roundi(LAIR_COINS[place] * _strength(place))


func loot_at(place: Place) -> Dictionary[int, int]:
	var loot: Dictionary[int, int] = {}
	for kind: int in LAIR_LOOT[place]:
		loot[kind] = roundi(LAIR_LOOT[place][kind] * _strength(place))
	return loot


func calm(place: Place, now: int, days: float) -> void:
	quiet_until[place] = maxi(quiet_until.get(place, 0), now + roundi(days * Simulation.DAY_SECONDS / Simulation.STEP))
	changed.emit()


func conquer(place: Place, now: int) -> void:
	beaten[place] = beaten.get(place, 0) + 1
	quiet_until[place] = now + roundi(QUIET_DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	changed.emit()


func to_data() -> Dictionary:
	return {"friendship": friendship.duplicate(), "beaten": beaten.duplicate(), "quiet_until": quiet_until.duplicate()}


func load_data(data: Dictionary) -> void:
	friendship.assign(data.get("friendship", friendship))
	beaten.assign(data.get("beaten", {}))
	quiet_until.assign(data.get("quiet_until", {}))


func _strength(place: Place) -> float:
	return 1.0 + GROWTH * mini(beaten.get(place, 0), MAX_LEVEL)
