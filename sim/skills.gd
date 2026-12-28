class_name Skills
extends RefCounted
## ทักษะของชาวบ้าน เพิ่มจากการลงมือทำจริงเท่านั้น

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { AXE, PICK, SICKLE, BOW, CRAFT }

## ทักษะเก็บของจากธรรมชาติ ใช้ได้ตั้งแต่เริ่มเมือง
const GATHERING := 4

const NAMES: Dictionary[int, String] = {
	Kind.AXE: "ขวาน",
	Kind.PICK: "อีเต้อ",
	Kind.SICKLE: "เคียว",
	Kind.BOW: "ธนู",
	Kind.CRAFT: "งานช่าง",
}
## ทักษะที่ใช้เก็บของแต่ละชนิด
const FOR_GOODS: Dictionary[int, Kind] = {
	Goods.Kind.WOOD: Kind.AXE,
	Goods.Kind.STONE: Kind.PICK,
	Goods.Kind.CROPS: Kind.SICKLE,
	Goods.Kind.MEAT: Kind.BOW,
	Goods.Kind.BREAD: Kind.CRAFT,
	Goods.Kind.WOOL: Kind.SICKLE,
	Goods.Kind.CLOTH: Kind.CRAFT,
	Goods.Kind.ALE: Kind.CRAFT,
	Goods.Kind.ORE: Kind.PICK,
	Goods.Kind.TOOLS: Kind.CRAFT,
	Goods.Kind.FISH: Kind.SICKLE,
	Goods.Kind.FRUIT: Kind.SICKLE,
}
const MAX_LEVEL := 10


## จำนวนรอบงานสะสมที่ต้องทำเพื่อถึงระดับนั้น (ระดับ 1 = 2, ระดับ 5 = 50, ระดับ 10 = 200)
static func rounds_for(level: int) -> int:
	return 2 * level * level


static func level_for(rounds: int) -> int:
	var level := 0
	while level < MAX_LEVEL and rounds >= rounds_for(level + 1):
		level += 1
	return level
