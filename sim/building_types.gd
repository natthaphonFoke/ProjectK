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

const NAMES: Dictionary[StringName, String] = {
	TOWN_HALL: "ศาลากลาง",
	COTTAGE: "บ้าน",
	STOREHOUSE: "คลัง",
	WOODCUTTER: "โรงตัดไม้",
	QUARRY: "โรงหิน",
	FARM: "ไร่",
	HUNTER: "กระท่อมพราน",
}

const SIZES: Dictionary[StringName, int] = {
	TOWN_HALL: 3,
	COTTAGE: 2,
	STOREHOUSE: 3,
	WOODCUTTER: 2,
	QUARRY: 2,
	FARM: 3,
	HUNTER: 2,
}

## ลำดับในเมนูก่อสร้าง ศาลากลางมีหลังเดียวและมีมาตั้งแต่เริ่มเกม
const BUILDABLE: Array[StringName] = [COTTAGE, STOREHOUSE, WOODCUTTER, QUARRY, FARM, HUNTER]
