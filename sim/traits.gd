class_name Traits
extends RefCounted
## นิสัยติดตัว คนละ 2 อย่าง นิสัยที่ตรงข้ามกันไม่อยู่ในคนเดียวกัน
## ค่าของทุกนิสัยรวมอยู่ที่นี่ ระบบอื่นถามผ่านฟังก์ชันด้านล่าง

enum Kind { DILIGENT, LAZY, NIGHT_OWL, EARLY_BIRD, SOCIABLE, LONER, BRAVE, TIMID, KIND, GREEDY }

const PER_PERSON := 2
const NAMES: Array[String] = ["ขยัน", "ขี้เกียจ", "นอนดึก", "ตื่นเช้า", "ชอบเพื่อน", "รักสันโดษ", "กล้าหาญ", "ขี้กลัว", "ใจดี", "โลภ"]
const HINTS: Array[String] = [
	"ทำงานเร็ว พักน้อย", "ทำงานช้า พักบ่อย ตื่นสาย",
	"อยู่ข้างกองไฟจนดึก ตื่นสาย", "เข้านอนและตื่นก่อนคนอื่น",
	"คิดถึงเพื่อนเร็ว", "ไม่ค่อยอยากพบใคร",
	"อาสาเฝ้ายาม ไปทำงานไกลได้ เสียใจน้อย", "ไม่ยอมเฝ้ายาม ชอบทำงานใกล้ๆ เสียใจมาก",
	"ทำอาหารให้เพื่อนบ้านก่อนตัวเองหิว กินน้อย", "กินจุ ไม่ทำอาหารให้ใคร",
]
## เข้านอนและตื่นเร็วหรือช้ากว่าปกติกี่ชั่วโมง
const BED_SHIFT: Dictionary[int, float] = {Kind.NIGHT_OWL: 2.0, Kind.EARLY_BIRD: -1.0}
const WAKE_SHIFT: Dictionary[int, float] = {Kind.NIGHT_OWL: 1.5, Kind.EARLY_BIRD: -1.0, Kind.LAZY: 0.75}
const WORK_SPEED: Dictionary[int, float] = {Kind.DILIGENT: 1.2, Kind.LAZY: 0.85}
## ตัวคูณความคิดถึงเพื่อน และความคิดถึงที่ทำให้พักงานไปหา
const LONELINESS: Dictionary[int, float] = {Kind.SOCIABLE: 1.5, Kind.LONER: 0.5}
const BREAK: Dictionary[int, float] = {Kind.DILIGENT: 1.2, Kind.LAZY: 0.75}
const APPETITE: Dictionary[int, float] = {Kind.KIND: 0.9, Kind.GREEDY: 1.15}
## ระยะที่ยอมเดินไปทำงาน
const REACH: Dictionary[int, float] = {Kind.BRAVE: 1.5, Kind.TIMID: 0.6}

## เรื่องร้ายกระทบใจแค่ไหน
const WORRY: Dictionary[int, float] = {Kind.BRAVE: 0.75, Kind.TIMID: 1.3}


## สุ่มจากคู่ตรงข้ามคนละคู่
static func pick(rng: RandomNumberGenerator) -> Array[int]:
	var pairs := range(Kind.size() / 2)
	var traits: Array[int] = []
	for i in PER_PERSON:
		var pair: int = pairs.pop_at(rng.randi_range(0, pairs.size() - 1))
		traits.append(pair * 2 + rng.randi_range(0, 1))
	return traits


## สำหรับคนจากไฟล์ที่บันทึกก่อนมีนิสัย ได้ผลเดิมทุกครั้งที่โหลด
static func for_id(id: int) -> Array[int]:
	var rng := RandomNumberGenerator.new()
	rng.seed = id * 7919
	return pick(rng)


static func factor(traits: Array[int], table: Dictionary[int, float]) -> float:
	var result := 1.0
	for kind in traits:
		result *= table.get(kind, 1.0)
	return result


static func shift(traits: Array[int], table: Dictionary[int, float]) -> float:
	var result := 0.0
	for kind in traits:
		result += table.get(kind, 0.0)
	return result


## นิสัยอยู่เป็นคู่ คู่ละสองค่าติดกัน
static func opposite(kind: int) -> int:
	return kind ^ 1


static func text(traits: Array[int]) -> String:
	return " ".join(traits.map(func(kind: int) -> String: return NAMES[kind]))


static func hint(traits: Array[int]) -> String:
	return "\n".join(traits.map(func(kind: int) -> String: return "%s: %s" % [NAMES[kind], HINTS[kind]]))
