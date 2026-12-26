class_name BuildingTypes
extends RefCounted
## ข้อมูลอาคารทุกชนิด
## ฐานเป็นสี่เหลี่ยมจัตุรัสเสมอ เพื่อให้ลำดับการวาดมุมเฉียงถูกต้องโดยเรียงจากจุดกึ่งกลาง

const TOWN_HALL := &"town_hall"
const COTTAGE := &"cottage"
const STOREHOUSE := &"storehouse"
const WOODCUTTER := &"woodcutter"
const QUARRY := &"quarry"
const FARM := &"farm"
const HUNTER := &"hunter"
const TRAINING_YARD := &"training_yard"
const BAKERY := &"bakery"
const PASTURE := &"pasture"
const WEAVER := &"weaver"
const TAVERN := &"tavern"

const NAMES: Dictionary[StringName, String] = {
	TOWN_HALL: "ศาลากลาง",
	COTTAGE: "บ้าน",
	STOREHOUSE: "คลัง",
	WOODCUTTER: "โรงตัดไม้",
	QUARRY: "โรงหิน",
	FARM: "ไร่",
	HUNTER: "กระท่อมพราน",
	TRAINING_YARD: "ลานฝึก",
	BAKERY: "โรงอบขนมปัง",
	PASTURE: "คอกแกะ",
	WEAVER: "โรงทอผ้า",
	TAVERN: "โรงเตี๊ยม",
}

const SIZES: Dictionary[StringName, int] = {
	TOWN_HALL: 3,
	COTTAGE: 2,
	STOREHOUSE: 3,
	WOODCUTTER: 2,
	QUARRY: 2,
	FARM: 3,
	HUNTER: 2,
	TRAINING_YARD: 3,
	BAKERY: 2,
	PASTURE: 3,
	WEAVER: 2,
	TAVERN: 3,
}

## ลำดับในเมนูก่อสร้าง ศาลากลางมีหลังเดียวและมีมาตั้งแต่เริ่มเกม
const BUILDABLE: Array[StringName] = [COTTAGE, STOREHOUSE, WOODCUTTER, QUARRY, FARM, HUNTER, TRAINING_YARD, BAKERY, PASTURE, WEAVER, TAVERN]

## ค่าก่อสร้าง ถนนสร้างฟรี
const COSTS: Dictionary[StringName, Dictionary] = {
	TOWN_HALL: {},
	COTTAGE: {Goods.Kind.WOOD: 15, Goods.Kind.STONE: 5},
	STOREHOUSE: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 20},
	WOODCUTTER: {Goods.Kind.WOOD: 15},
	QUARRY: {Goods.Kind.WOOD: 20},
	FARM: {Goods.Kind.WOOD: 20},
	HUNTER: {Goods.Kind.WOOD: 15},
	TRAINING_YARD: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 15},
	BAKERY: {Goods.Kind.WOOD: 25, Goods.Kind.STONE: 20},
	PASTURE: {Goods.Kind.WOOD: 25},
	WEAVER: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 15},
	TAVERN: {Goods.Kind.WOOD: 40, Goods.Kind.STONE: 25},
}
## แรงงานก่อสร้าง หน่วยเป็นวินาทีของหนึ่งคน
const LABOR: Dictionary[StringName, float] = {
	COTTAGE: 70.0,
	STOREHOUSE: 110.0,
	WOODCUTTER: 50.0,
	QUARRY: 60.0,
	FARM: 70.0,
	HUNTER: 40.0,
	TRAINING_YARD: 80.0,
	BAKERY: 80.0,
	PASTURE: 60.0,
	WEAVER: 80.0,
	TAVERN: 120.0,
}

## ความจุต่อทรัพยากรหนึ่งชนิดที่อาคารเพิ่มให้คลังรวม
const STORAGE: Dictionary[StringName, int] = {
	TOWN_HALL: 100,
	STOREHOUSE: 100,
}

## จำนวนคนที่อยู่ได้
## คำอธิบายสั้นๆ บนปุ่มก่อสร้าง
const HINTS: Dictionary[StringName, String] = {
	COTTAGE: "ที่อยู่ 5 คน วางชิดกัน 4 หลังรวมเป็นบ้านใหญ่",
	STOREHOUSE: "เก็บของได้มากขึ้น และเป็นจุดส่งของ",
	WOODCUTTER: "จุดส่งไม้ใกล้เขตตัดไม้",
	QUARRY: "จุดส่งหินใกล้เขตขุดหิน",
	FARM: "ปลูกพืชผลไว้กิน อบขนมปัง และหมักเอล",
	HUNTER: "ได้เนื้อสัตว์ ยิ่งมีป่ารอบมากยิ่งได้มาก",
	TRAINING_YARD: "ฮีโร่ซ้อมและสอนชาวบ้าน",
	BAKERY: "พืชผล 4 อบเป็นขนมปัง 8 คนชอบกินมากกว่า",
	PASTURE: "เลี้ยงแกะเอาขนไปทอผ้า",
	WEAVER: "ขนแกะ 4 ทอเป็นผ้า 2 ใช้ยกระดับบ้าน",
	TAVERN: "หมักเอล ตอนเย็นคนมาคุยกัน ได้เพื่อนต่างบ้าน และยกระดับบ้านได้",
	&"upgrade": "คลิกบ้านเพื่อทำให้งามขึ้น อยู่ได้เพิ่ม 2 คนและมีความสุขขึ้น ต้องมีโรงเตี๊ยมก่อน",
}
const HOUSING: Dictionary[StringName, int] = {
	TOWN_HALL: 10,
	COTTAGE: 4,
}

const COTTAGE_VARIANTS := 6
## คนที่อยู่เพิ่มได้ต่อบ้านหนึ่งหลังเมื่อรวมเป็นบ้านใหญ่ (รวมทั้งหลัง 20 คน)
const BLOCK_HOUSING_BONUS := 1
## ยกระดับบ้านแล้วอยู่ได้เพิ่ม ต้องมีโรงเตี๊ยมในเมืองก่อน
const FINE_HOUSING_BONUS := 2
const MAX_TIER := 1
const UPGRADE_COST: Dictionary[int, int] = {Goods.Kind.WOOD: 20, Goods.Kind.STONE: 15, Goods.Kind.CLOTH: 6}

## ของที่ส่งเข้าคลังรวมได้ที่อาคารนี้ โรงตัดไม้และโรงหินช่วยให้ไม่ต้องขนไกล
const ACCEPTS: Dictionary[StringName, Array] = {
	TOWN_HALL: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT,
		Goods.Kind.BREAD, Goods.Kind.WOOL, Goods.Kind.CLOTH, Goods.Kind.ALE],
	STOREHOUSE: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT,
		Goods.Kind.BREAD, Goods.Kind.WOOL, Goods.Kind.CLOTH, Goods.Kind.ALE],
	WOODCUTTER: [Goods.Kind.WOOD],
	QUARRY: [Goods.Kind.STONE],
	HUNTER: [Goods.Kind.MEAT],
}

## ของที่มาเก็บได้จากอาคารนี้
const PRODUCES: Dictionary[StringName, Goods.Kind] = {
	FARM: Goods.Kind.CROPS,
	HUNTER: Goods.Kind.MEAT,
	PASTURE: Goods.Kind.WOOL,
}


static func cost_of(type: StringName) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(COSTS[type])
	return cost


## รื้อแล้วได้ของคืนครึ่งหนึ่ง ปัดเศษลง
static func refund_of(type: StringName) -> Dictionary[int, int]:
	var refund := cost_of(type)
	for kind in refund:
		refund[kind] /= 2
	return refund
