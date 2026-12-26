class_name Region
extends RefCounted
## โลกรอบเมือง: เมืองเพื่อนบ้าน สิ่งที่แต่ละเมืองอยากได้และมีขาย และไมตรีที่มีต่อกัน

signal changed

enum Place { SALT_BAY, SILK_HILL, GREY_MINE, GRAIN_PLAIN }

const NAMES: Array[String] = ["ท่าเกลือ", "เนินไหม", "เหมืองเทา", "ทุ่งรวง"]
const HINTS: Array[String] = [
	"เมืองท่าริมทะเล มีปลาเค็มและผ้าจากแดนไกล", "เมืองช่างทอบนเนินเขา",
	"เมืองขุดแร่ในหุบเขา คนงานหิวอยู่เสมอ", "ทุ่งข้าวกว้างไกล ขาดไม้และหิน",
]
## ของที่เมืองนั้นรับซื้อ
const WANTS: Array[Array] = [
	[Goods.Kind.WOOD, Goods.Kind.BREAD, Goods.Kind.ALE, Goods.Kind.WOOL],
	[Goods.Kind.WOOL, Goods.Kind.ALE, Goods.Kind.STONE, Goods.Kind.MEAT],
	[Goods.Kind.BREAD, Goods.Kind.MEAT, Goods.Kind.ALE, Goods.Kind.WOOD],
	[Goods.Kind.STONE, Goods.Kind.CLOTH, Goods.Kind.WOOD, Goods.Kind.MEAT],
]
## ของที่เมืองนั้นมีขาย
const OFFERS: Array[Array] = [
	[Goods.Kind.MEAT, Goods.Kind.CLOTH], [Goods.Kind.CLOTH, Goods.Kind.BREAD],
	[Goods.Kind.STONE, Goods.Kind.WOOD], [Goods.Kind.CROPS, Goods.Kind.WOOL],
]
## ไมตรีเต็มที่ ราคาดีขึ้นเท่านี้
const FRIENDLY_PRICE := 0.25
const LEVELS: Array[float] = [0.25, 0.6]
const LEVEL_NAMES: Array[String] = ["คนแปลกหน้า", "คู่ค้า", "เมืองพี่เมืองน้อง"]

## 0 ถึง 1
var friendship: Array[float] = [0.0, 0.0, 0.0, 0.0]


func befriend(place: Place, amount: float) -> void:
	friendship[place] = clampf(friendship[place] + amount, 0.0, 1.0)
	changed.emit()


func level_name(place: Place) -> String:
	return LEVEL_NAMES[LEVELS.filter(func(level: float) -> bool: return friendship[place] >= level).size()]


func to_data() -> Dictionary:
	return {"friendship": friendship.duplicate()}


func load_data(data: Dictionary) -> void:
	friendship.assign(data.get("friendship", friendship))
