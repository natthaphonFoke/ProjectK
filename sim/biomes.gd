class_name Biomes
extends RefCounted
## โซนภูมิประเทศของแผนที่ใหญ่ แยกเป็นผืนๆ รอบที่ราบลุ่มแม่น้ำกลางแผนที่ แต่ละแผนที่สุ่มว่าโซนไหนอยู่ตรงไหน
## ตอนนี้ต่างกันแค่หน้าตา วางของได้เหมือนกันทุกโซน เมืองเก่าแผนที่เล็กเป็นที่ราบทั้งผืน

## ห้าโซนแรกเรียงจากต่ำไปสูง ภาพไล่สีจากโซนหนึ่งไปอีกโซนด้วยเลขตัวเดียว (Soils, zone_of ใน painted.gdshaderinc)
## LAKE มีแต่ช่องน้ำ ฝั่งของทะเลสาบเป็น PLAIN
enum Kind { WETLAND, PLAIN, FOREST, PLATEAU, SNOW, LAKE }

const NAMES: Dictionary[int, String] = {
	Kind.WETLAND: "ที่ชุ่มน้ำ",
	Kind.PLAIN: "ที่ราบลุ่มแม่น้ำ",
	Kind.FOREST: "เนินป่า",
	Kind.PLATEAU: "ที่ราบสูง",
	Kind.SNOW: "ภูเขาหิมะ",
	Kind.LAKE: "ทะเลสาบ",
}
## แผนที่กว้างตั้งแต่เท่านี้แบ่งโซน
const SMALLEST := 96


static func fits(size: Vector2i) -> bool:
	return mini(size.x, size.y) >= SMALLEST


## 0 ที่ชุ่มน้ำ ถึง 1 ภูเขาหิมะ
static func tone(kind: Kind) -> float:
	return (Kind.PLAIN if kind == Kind.LAKE else kind) / 4.0
