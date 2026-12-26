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

const NAMES: Dictionary[StringName, String] = {
	TOWN_HALL: "ศาลากลาง",
	COTTAGE: "บ้าน",
	STOREHOUSE: "คลัง",
	WOODCUTTER: "โรงตัดไม้",
	QUARRY: "โรงหิน",
	FARM: "ไร่",
	HUNTER: "กระท่อมพราน",
	TRAINING_YARD: "ลานฝึก",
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
}

## ลำดับในเมนูก่อสร้าง ศาลากลางมีหลังเดียวและมีมาตั้งแต่เริ่มเกม
const BUILDABLE: Array[StringName] = [COTTAGE, STOREHOUSE, WOODCUTTER, QUARRY, FARM, HUNTER, TRAINING_YARD]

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
}

## ความจุต่อทรัพยากรหนึ่งชนิดที่อาคารเพิ่มให้คลังรวม
const STORAGE: Dictionary[StringName, int] = {
	TOWN_HALL: 100,
	STOREHOUSE: 100,
}

## จำนวนคนที่อยู่ได้
const HOUSING: Dictionary[StringName, int] = {
	TOWN_HALL: 10,
	COTTAGE: 4,
}

const COTTAGE_VARIANTS := 6
## คนที่อยู่เพิ่มได้ต่อบ้านหนึ่งหลังเมื่อรวมเป็นบ้านใหญ่ (รวมทั้งหลัง 20 คน)
const BLOCK_HOUSING_BONUS := 1

## ของที่ส่งเข้าคลังรวมได้ที่อาคารนี้ โรงตัดไม้และโรงหินช่วยให้ไม่ต้องขนไกล
const ACCEPTS: Dictionary[StringName, Array] = {
	TOWN_HALL: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT],
	STOREHOUSE: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT],
	WOODCUTTER: [Goods.Kind.WOOD],
	QUARRY: [Goods.Kind.STONE],
	HUNTER: [Goods.Kind.MEAT],
}

## อาหารที่มาเก็บได้จากอาคารนี้
const PRODUCES: Dictionary[StringName, Goods.Kind] = {
	FARM: Goods.Kind.CROPS,
	HUNTER: Goods.Kind.MEAT,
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
