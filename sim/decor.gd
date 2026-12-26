class_name Decor
extends RefCounted
## ของตกแต่งที่ผู้เล่นวางเองทีละช่อง คนเดินผ่านได้ บ้านใกล้ๆ ชอบ ยิ่งหลายแบบยิ่งดี

const FLOWERS := &"flowerbed"
const SEAT := &"park_seat"
const LAMP := &"park_lamp"
const TREE := &"blossom_tree"
const TOPIARY := &"topiary"
const BANNER := &"banner"
const WELL := &"well"
const STATUE := &"statue"

const NAMES: Dictionary[StringName, String] = {
	FLOWERS: "แปลงดอกไม้", SEAT: "ม้านั่ง", LAMP: "โคมไฟ", TREE: "ต้นไม้ดอก",
	TOPIARY: "ไม้ตัดแต่ง", BANNER: "ธงเมือง", WELL: "บ่อน้ำ", STATUE: "รูปปั้นผู้เฝ้าเมือง",
}
const COSTS: Dictionary[StringName, Dictionary] = {
	FLOWERS: {Goods.Kind.WOOD: 2}, SEAT: {Goods.Kind.WOOD: 4}, LAMP: {Goods.Kind.WOOD: 3, Goods.Kind.STONE: 2}, TREE: {Goods.Kind.WOOD: 3},
	TOPIARY: {Goods.Kind.WOOD: 2, Goods.Kind.STONE: 2}, BANNER: {Goods.Kind.WOOD: 3, Goods.Kind.CLOTH: 1}, WELL: {Goods.Kind.WOOD: 5, Goods.Kind.STONE: 12},
	STATUE: {Goods.Kind.STONE: 40, Goods.Kind.TOOLS: 2},
}
const HINTS: Dictionary[StringName, String] = {
	FLOWERS: "บ้านใกล้ๆ ชอบ ลากเพื่อปลูกหลายแปลง", SEAT: "คนว่างมานั่งเล่นได้หนึ่งคน", LAMP: "สว่างตอนกลางคืน", TREE: "ออกดอกในฤดูใบไม้ผลิ",
	TOPIARY: "พุ่มไม้ในกระถางหิน", BANNER: "ผ้าสีของเมืองโบกตามลม", WELL: "บ่อน้ำมีหลังคา", STATUE: "ผู้เฝ้าเมืองถือตะเกียง บ้านใกล้ๆ ชอบมาก",
}
## สร้างได้ตั้งแต่ยุคไหน (Eras.Era)
const ERAS: Dictionary[StringName, int] = {STATUE: 1}
## บ้านที่ห่างไม่เกินกี่ช่องจึงได้ชื่นชม
const RANGE := 5
## ผลต่ออารมณ์ของชิ้นแรก ชิ้นต่อไปของแบบเดิมได้ครึ่งหนึ่งของชิ้นก่อน
const BEAUTY: Dictionary[StringName, float] = {
	FLOWERS: 0.015, SEAT: 0.012, LAMP: 0.010, TREE: 0.015, TOPIARY: 0.012, BANNER: 0.010, WELL: 0.015, STATUE: 0.03}
const MOST := 0.08


static func cost_of(type: StringName) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(COSTS[type])
	return cost


## ผลต่ออารมณ์รวมของบ้านที่มีของแต่ละแบบอยู่ใกล้เท่านี้ชิ้น
static func beauty(counts: Dictionary[StringName, int]) -> float:
	var total := 0.0
	for type in counts:
		total += BEAUTY[type] * 2.0 * (1.0 - pow(0.5, counts[type]))
	return minf(total, MOST)
