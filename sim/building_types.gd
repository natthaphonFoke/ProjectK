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
const FISHERY := &"fishery"
const ORCHARD := &"orchard"
const TRAINING_YARD := &"training_yard"
const BAKERY := &"bakery"
const PASTURE := &"pasture"
const WEAVER := &"weaver"
const TAVERN := &"tavern"
const MINE := &"mine"
const SMITHY := &"smithy"
const SCHOOL := &"school"
const CHAPEL := &"chapel"
const FOUNTAIN := &"fountain"
const THEATER := &"theater"
const WATCHTOWER := &"watchtower"
const CASTLE := &"castle"
const KITCHEN := &"kitchen"
const CARVER := &"carver"
const TAILOR := &"tailor"
const ARMORY := &"armory"
const HERBALIST := &"herbalist"
const BELL_HALL := &"bell_hall"
const GUARD_HALL := &"guard_hall"
const INFIRMARY := &"infirmary"
const GUILD_HALL := &"guild_hall"
const POTION_SHOP := &"potion_shop"
const ARENA := &"arena"
const RAMPART := &"rampart"
## แปลงบ้าน 3x3 ช่องและบ่อน้ำกลางหมู่บ้าน 2x2 ช่อง มีเฉพาะเมืองแบบ SimpleTown ผู้เล่นวางเองทีละอัน ไม่ใช้ของและแรงงาน (Town.place_plot)
const HOMESTEAD := &"homestead"
const VILLAGE_WELL := &"village_well"
## โรงตัดไม้แบบแปลง 4x4 ช่อง (T145, T150) คนละอันกับ WOODCUTTER ของเกมเต็ม ยังไม่มีคนทำงาน
const LUMBER_CAMP := &"lumber_camp"
## โรงหินแบบแปลง 4x4 ช่อง (T146, T150) คนละอันกับ QUARRY ของเกมเต็ม ยังไม่มีคนทำงาน
const STONE_YARD := &"stone_yard"
## โกดังแบบแปลง 4x4 ช่อง (T152) คนละอันกับ STOREHOUSE ของเกมเต็ม
const WAREHOUSE := &"warehouse"
## ตลาดและศาลากลางแบบแปลง 6x6 ช่อง เหมืองแร่ 4x4 ช่อง (T163) คนละอันกับ TOWN_HALL และ MINE ของเกมเต็ม ยังไม่มีงานในเกม คนแวะเดินเล่นได้
const MARKET_SQUARE := &"market_square"
const MEETING_HALL := &"meeting_hall"
const ORE_MINE := &"ore_mine"
## แปลงที่มีทางเข้าทั้งสี่ทิศ
const OPEN_PLOTS: Array[StringName] = [MARKET_SQUARE, MEETING_HALL]
const PLOTS: Dictionary[StringName, String] = {HOMESTEAD: "บ้าน", VILLAGE_WELL: "บ่อน้ำ", LUMBER_CAMP: "โรงตัดไม้", STONE_YARD: "โรงหิน", WAREHOUSE: "โกดัง", MARKET_SQUARE: "ตลาด", MEETING_HALL: "ศาลากลาง", ORE_MINE: "เหมืองแร่"}
## โรงที่อัปเกรดได้ ถึง Building.tier เท่าไร (0 คือเลเวล 1) ตอนนี้ไม่ใช้ของ (Town.improve)
const PLOT_TIERS: Dictionary[StringName, int] = {HOMESTEAD: 1, LUMBER_CAMP: 1, STONE_YARD: 1}
## ขนาดของโรงในเซฟก่อน T150 ถ้ารอบโรงไม่ว่างก็คงขนาดนี้ไว้
const OLD_SIZES: Dictionary[StringName, int] = {LUMBER_CAMP: 3, STONE_YARD: 3}
## คำนับตอนบอกว่าจะรื้ออะไรบ้าง
const PLOT_UNITS: Dictionary[StringName, String] = {HOMESTEAD: "หลัง", VILLAGE_WELL: "บ่อ", LUMBER_CAMP: "โรง", STONE_YARD: "โรง", WAREHOUSE: "หลัง", MARKET_SQUARE: "แห่ง", MEETING_HALL: "หลัง", ORE_MINE: "แห่ง"}
## แปลงบ้านจัดไว้กี่แบบ เกมเลือกให้ไม่ซ้ำกับแปลงข้างๆ
const HOMESTEAD_VARIANTS := 4

## กำแพงหน้าเมืองยาวได้ตั้งแต่เท่านี้ถึงเท่านี้ (ช่อง) ราคาใน COSTS เป็นของความยาวปกติ
const WALL_LENGTHS := Vector2i(9, 30)
const WALL_USUAL := 16
const WALL_DEPTH := 2
## ครึ่งความกว้างของช่องประตูที่เดินผ่านได้ (ช่อง)
const WALL_WAY := 0.75

const NAMES: Dictionary[StringName, String] = {
	TOWN_HALL: "ศาลากลาง",
	COTTAGE: "บ้าน",
	STOREHOUSE: "คลัง",
	WOODCUTTER: "โรงตัดไม้",
	QUARRY: "โรงหิน",
	FARM: "ไร่",
	HUNTER: "กระท่อมพราน",
	FISHERY: "กระท่อมประมง",
	ORCHARD: "สวนผลไม้",
	TRAINING_YARD: "ลานฝึก",
	BAKERY: "โรงอบขนมปัง",
	PASTURE: "คอกแกะ",
	WEAVER: "โรงทอผ้า",
	TAVERN: "โรงเตี๊ยม",
	MINE: "เหมืองเหล็ก",
	SMITHY: "โรงตีเหล็ก",
	SCHOOL: "โรงเรียน",
	CHAPEL: "วิหารระฆัง",
	FOUNTAIN: "น้ำพุ",
	THEATER: "โรงละคร",
	WATCHTOWER: "หอยาม",
	CASTLE: "ปราสาท",
	KITCHEN: "ครัวเชฟ",
	CARVER: "ร้านแกะสลัก",
	TAILOR: "ร้านตัดเสื้อ",
	ARMORY: "ร้านดาบและเกราะ",
	HERBALIST: "โรงปรุงยา",
	BELL_HALL: "หอระฆังไฟ",
	GUARD_HALL: "หอพิทักษ์",
	INFIRMARY: "โรงหมอ",
	GUILD_HALL: "หอกิลด์",
	POTION_SHOP: "ร้านขายยา",
	ARENA: "เวทีประลอง",
	RAMPART: "กำแพงหน้าเมือง",
}

const SIZES: Dictionary[StringName, int] = {
	TOWN_HALL: 3,
	COTTAGE: 2,
	STOREHOUSE: 3,
	WOODCUTTER: 2,
	QUARRY: 2,
	FARM: 3,
	HUNTER: 2,
	FISHERY: 2,
	ORCHARD: 3,
	TRAINING_YARD: 3,
	BAKERY: 2,
	PASTURE: 3,
	WEAVER: 2,
	TAVERN: 3,
	MINE: 3,
	SMITHY: 2,
	SCHOOL: 3,
	CHAPEL: 3,
	FOUNTAIN: 2,
	THEATER: 3,
	WATCHTOWER: 2,
	CASTLE: 5,
	KITCHEN: 2,
	CARVER: 2,
	TAILOR: 2,
	ARMORY: 3,
	HERBALIST: 2,
	BELL_HALL: 2,
	GUARD_HALL: 3,
	INFIRMARY: 3,
	GUILD_HALL: 3,
	POTION_SHOP: 3,
	ARENA: 5,
	RAMPART: WALL_DEPTH,
	HOMESTEAD: 3,
	VILLAGE_WELL: 2,
	LUMBER_CAMP: 4,
	STONE_YARD: 4,
	WAREHOUSE: 4,
	MARKET_SQUARE: 6,
	MEETING_HALL: 6,
	ORE_MINE: 4,
}

## ลำดับในเมนูก่อสร้าง ศาลากลางมีหลังเดียวและมีมาตั้งแต่เริ่มเกม
const BUILDABLE: Array[StringName] = [COTTAGE, STOREHOUSE, WOODCUTTER, QUARRY, FARM, HUNTER, FISHERY, ORCHARD, TRAINING_YARD, BAKERY, PASTURE, WEAVER, TAVERN,
	MINE, SMITHY, SCHOOL, CHAPEL, FOUNTAIN, THEATER, WATCHTOWER, CASTLE, KITCHEN, CARVER, TAILOR, ARMORY, HERBALIST, BELL_HALL, GUARD_HALL, INFIRMARY, GUILD_HALL, POTION_SHOP, ARENA, RAMPART]
## สร้างได้ตั้งแต่ยุคไหน (Eras.Era) ที่ไม่มีในนี้สร้างได้ตั้งแต่เริ่ม
const ERAS: Dictionary[StringName, int] = {MINE: 1, SMITHY: 1, SCHOOL: 1, CHAPEL: 1, FOUNTAIN: 1, THEATER: 1, WATCHTOWER: 1, CASTLE: 2, ARMORY: 1, GUARD_HALL: 1, GUILD_HALL: 1}
## เปิดเมื่อเมืองคิดค้นได้เอง ไม่ขึ้นกับยุค (Unlocks)
const DISCOVERED: Array[StringName] = [POTION_SHOP, ARENA]
## สร้างได้หลังเดียว
const SINGLE: Array[StringName] = [TOWN_HALL, CASTLE, GUILD_HALL, ARENA, RAMPART]

## ค่าก่อสร้าง ถนนสร้างฟรี
const COSTS: Dictionary[StringName, Dictionary] = {
	TOWN_HALL: {},
	COTTAGE: {Goods.Kind.WOOD: 15, Goods.Kind.STONE: 5},
	STOREHOUSE: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 20},
	WOODCUTTER: {Goods.Kind.WOOD: 15},
	QUARRY: {Goods.Kind.WOOD: 20},
	FARM: {Goods.Kind.WOOD: 20},
	HUNTER: {Goods.Kind.WOOD: 15},
	FISHERY: {Goods.Kind.WOOD: 18},
	ORCHARD: {Goods.Kind.WOOD: 24},
	TRAINING_YARD: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 15},
	BAKERY: {Goods.Kind.WOOD: 25, Goods.Kind.STONE: 20},
	PASTURE: {Goods.Kind.WOOD: 25},
	WEAVER: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 15},
	TAVERN: {Goods.Kind.WOOD: 40, Goods.Kind.STONE: 25},
	MINE: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 20},
	SMITHY: {Goods.Kind.WOOD: 40, Goods.Kind.STONE: 50},
	SCHOOL: {Goods.Kind.WOOD: 80, Goods.Kind.STONE: 50, Goods.Kind.TOOLS: 6},
	CHAPEL: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 100, Goods.Kind.TOOLS: 8},
	FOUNTAIN: {Goods.Kind.STONE: 60, Goods.Kind.TOOLS: 4},
	THEATER: {Goods.Kind.WOOD: 55, Goods.Kind.STONE: 45, Goods.Kind.CLOTH: 8},
	WATCHTOWER: {Goods.Kind.WOOD: 50, Goods.Kind.STONE: 60},
	CASTLE: {Goods.Kind.WOOD: 250, Goods.Kind.STONE: 300, Goods.Kind.CLOTH: 40, Goods.Kind.TOOLS: 60},
	KITCHEN: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 20},
	CARVER: {Goods.Kind.WOOD: 35, Goods.Kind.STONE: 10},
	TAILOR: {Goods.Kind.WOOD: 35, Goods.Kind.STONE: 15},
	ARMORY: {Goods.Kind.WOOD: 50, Goods.Kind.STONE: 40},
	HERBALIST: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 15},
	BELL_HALL: {Goods.Kind.WOOD: 30, Goods.Kind.STONE: 25},
	GUARD_HALL: {Goods.Kind.WOOD: 45, Goods.Kind.STONE: 50},
	INFIRMARY: {Goods.Kind.WOOD: 45, Goods.Kind.STONE: 40},
	GUILD_HALL: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 35, Goods.Kind.CLOTH: 4},
	POTION_SHOP: {Goods.Kind.WOOD: 40, Goods.Kind.STONE: 30},
	ARENA: {Goods.Kind.WOOD: 50, Goods.Kind.STONE: 30},
	RAMPART: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 105},
	HOMESTEAD: {},
	VILLAGE_WELL: {},
	LUMBER_CAMP: {},
	STONE_YARD: {},
	WAREHOUSE: {},
	MARKET_SQUARE: {},
	MEETING_HALL: {},
	ORE_MINE: {},
}
## แรงงานก่อสร้าง หน่วยเป็นวินาทีของหนึ่งคน
const LABOR: Dictionary[StringName, float] = {
	COTTAGE: 70.0,
	STOREHOUSE: 110.0,
	WOODCUTTER: 50.0,
	QUARRY: 60.0,
	FARM: 70.0,
	HUNTER: 40.0,
	FISHERY: 45.0,
	ORCHARD: 65.0,
	TRAINING_YARD: 80.0,
	BAKERY: 80.0,
	PASTURE: 60.0,
	WEAVER: 80.0,
	TAVERN: 120.0,
	MINE: 130.0,
	SMITHY: 110.0,
	SCHOOL: 180.0,
	CHAPEL: 240.0,
	FOUNTAIN: 90.0,
	THEATER: 150.0,
	WATCHTOWER: 140.0,
	CASTLE: 2200.0,
	KITCHEN: 90.0,
	CARVER: 80.0,
	TAILOR: 90.0,
	ARMORY: 130.0,
	HERBALIST: 85.0,
	BELL_HALL: 90.0,
	GUARD_HALL: 130.0,
	INFIRMARY: 130.0,
	GUILD_HALL: 140.0,
	POTION_SHOP: 110.0,
	ARENA: 120.0,
	RAMPART: 320.0,
}

## ความจุต่อทรัพยากรหนึ่งชนิดที่อาคารเพิ่มให้คลังรวม
const STORAGE: Dictionary[StringName, int] = {
	TOWN_HALL: 100,
	STOREHOUSE: 100,
}
## คลังในเกมจริงจุมากกว่าเมืองทดสอบเท่านี้ (Town.is_roomy)
const ROOMY := 1.5

## คำอธิบายสั้นๆ บนปุ่มก่อสร้าง
const HINTS: Dictionary[StringName, String] = {
	COTTAGE: "ที่อยู่ 5 คน วางชิดกัน 4 หลังรวมเป็นบ้านใหญ่",
	STOREHOUSE: "เก็บของได้มากขึ้น และเป็นจุดส่งของ",
	WOODCUTTER: "คนมาตัดไม้รอบโรงก่อน แล้วค่อยขยายออกไป",
	QUARRY: "คนมาขุดหินรอบโรงก่อน แล้วค่อยขยายออกไป",
	FARM: "ปลูกพืชผลไว้กินและทำขนมปัง\nชาวไร่เปลี่ยนพืชเองตามฤดู หน้าหนาวพักดิน มีแต่ดินผักดีที่ปลูกกะหล่ำทนหนาวได้",
	HUNTER: "ได้เนื้อสัตว์ ยิ่งมีป่ารอบมากยิ่งได้มาก",
	FISHERY: "วางติดน้ำเพื่อจับปลา เป็นอาหารอีกชนิด หน้าหนาวได้น้อยลง",
	ORCHARD: "ปลูกต้นผลไม้ ออกผลดกช่วงหน้าร้อนและใบไม้ร่วง หน้าหนาวพักต้น",
	TRAINING_YARD: "ฮีโร่ซ้อมและสอนชาวบ้าน คนมีเงินจ่ายค่าฝึกให้แรง ไว และอึดขึ้น",
	BAKERY: "พืชผล 4 อบเป็นขนมปัง 8 คนชอบกินมากกว่า",
	PASTURE: "เลี้ยงแกะเอาขนไปทอผ้า",
	WEAVER: "ขนแกะ 4 ทอเป็นผ้า 2 ใช้ยกระดับบ้าน",
	TAVERN: "หมักเอล ตอนเย็นคนมาคุยกัน ได้เพื่อนต่างบ้าน และยกระดับบ้านได้",
	MINE: "ขุดแร่เหล็ก ยิ่งมีหินรอบมากยิ่งได้มาก เสียงดังมาก",
	SMITHY: "แร่เหล็ก 4 ตีเป็นเครื่องมือ 2 ใช้สร้างอาคารยุคเมืองและขายได้แพง",
	SCHOOL: "ทุกคนเก่งขึ้นเร็วสองเท่า",
	CHAPEL: "เสียงระฆังทำให้บ้านรอบๆ สบายใจ",
	FOUNTAIN: "ลานสวยที่บ้านใกล้ๆ ชอบ คนว่างมานั่งเล่น",
	THEATER: "ที่เที่ยวตอนเย็นอีกแห่ง คนมาชมละคร ฟังดนตรี และรู้จักเพื่อนใหม่โดยไม่ต้องใช้เอล",
	WATCHTOWER: "เห็นภัยจากไกลทั้งกลางวันกลางคืน และยิงธนูช่วยเมื่อเข้าใกล้",
	CASTLE: "เป้าหมายใหญ่ของนคร ทั้งเมืองภูมิใจ และมีฮีโร่ได้เพิ่ม 2 คน",
	KITCHEN: "เชฟเอาพืชผลมาทำของอร่อยขาย ถ้าคลังมีเนื้อ ปลา หรือขนมปัง ทำจานพิเศษที่กินแล้วเก่งขึ้นทั้งวัน",
	CARVER: "เอาไม้มาแกะเป็นของแต่งบ้านขาย",
	TAILOR: "เอาผ้ามาตัดเสื้อขาย ต้องมีโรงทอผ้าก่อน",
	ARMORY: "เอาเครื่องมือมาทำดาบและเกราะ ฮีโร่และคนกล้าเก็บเงินซื้อเกราะที่ดีขึ้นทีละขั้น ต้องมีโรงตีเหล็กก่อน",
	HERBALIST: "หมอยาดูแลคนป่วย ปลูกสมุนไพร คิดสูตรยาและปรุงยา แล้วเอายาไปส่งโรงหมอ รับได้ 2 คน ครบแล้วคนหนึ่งปรุงกะดึก",
	BELL_HALL: "ตีระฆังเรียกคนทั้งเมืองมาดับไฟ คนประจำหอดับไฟเก่ง",
	GUARD_HALL: "ยามเดินตรวจทุกคืน เห็นหัวขโมยก่อนถึงคลัง",
	INFIRMARY: "ผู้ดูแลทำแผลและคลายความเหนื่อย มียาจากโรงปรุงยาแล้วแผลหายไวขึ้นเกือบสามเท่า คนไม่มีเงินรักษาฟรี",
	GUILD_HALL: "คนกล้ามาสมัครเอง ล้มศัตรูแล้วได้เงินรางวัลและตราที่สูงขึ้น กิลด์สืบทางของผู้ท้าดวลให้และเพิ่มเงินรางวัลเมื่อชนะ",
	POTION_SHOP: "ขายยาที่โรงปรุงยาทำได้ให้ชาวบ้านและนักสู้พกไว้ใช้เอง เงินเข้าเมือง ต้องมีคนขายประจำ",
	ARENA: "ผู้ท้าดวลมาสู้กันที่นี่ คนมามุงได้มากขึ้นและกล้าวางเดิมพันมากขึ้น เงินของฝั่งที่ทายผิดเข้าคลังเมือง",
	RAMPART: "กดค้างแล้วลากเป็นแนวขวางทางที่ภัยมา ได้กำแพง ประตู หอคอยสังเกตที่เตือนภัยแต่ไกล และหอธนูยิงช่วย พวกที่มาทางนี้ต้องพังประตูก่อน เริ่มเป็นไม้แล้วแข็งแรงขึ้นตามเมือง",
	HOMESTEAD: "แปลง 3x3 ช่อง มี 4 แบบ\nเกมสลับแบบให้เอง หน้าบ้านหันหาทางเอง กด R หมุนเองได้",
	VILLAGE_WELL: "บ่อน้ำกลางหมู่บ้าน 2x2 ช่อง",
	LUMBER_CAMP: "คนในบ้านมาตัดไม้แถวนี้ไปเก็บ\nวางใกล้ป่า คนงานเดินไปตัดรอบโรง คลิกที่โรงเพื่ออัปเกรด กด R หมุนเองได้",
	STONE_YARD: "คนในบ้านมาขุดก้อนหินเอาหิน\nวางใกล้ก้อนหิน คนงานเดินไปขุดรอบโรง คลิกที่โรงเพื่ออัปเกรด กด R หมุนเองได้",
	WAREHOUSE: "เก็บไม้และหินได้มากขึ้น\nคนงานเอาของมาส่งที่นี่ได้ วางใกล้ป่าหรือหินจะขนใกล้ขึ้น กด R หมุนเองได้",
	MARKET_SQUARE: "ลานตลาด เข้าได้ทั้ง 4 ทิศ\nชาวบ้านแวะมาเดินเล่น ตอนนี้ยังไม่มีการซื้อขาย กด R หมุนเองได้",
	MEETING_HALL: "ศาลาใหญ่ เข้าได้ทั้ง 4 ทิศ\nชาวบ้านแวะมาเดินเล่น ตอนนี้ยังเป็นอาคารประดับเมือง กด R หมุนเองได้",
	ORE_MINE: "ปากเหมืองกับโรงหลอม\nชาวบ้านแวะมาดูได้ ตอนนี้ยังไม่ผลิตแร่ กด R หมุนเองได้",
	&"upgrade": "คลิกบ้านเพื่อทำให้งามขึ้น อยู่ได้เพิ่ม 2 คน มีความสุขขึ้น และจ่ายภาษีทุกเย็นถ้ามีเอลให้ใช้ ต้องมีโรงเตี๊ยมก่อน\nยุคเมืองยกระดับซ้ำเป็นคฤหาสน์ได้ ใช้เอลและผ้า จ่ายภาษีมากขึ้น",
}
## จำนวนคนที่อยู่ได้
const HOUSING: Dictionary[StringName, int] = {
	TOWN_HALL: 10,
	COTTAGE: 4,
}

## บ้านในย่านที่ระบายไว้ ตามจำนวนช่องของที่ดิน หลังใหญ่คุ้มกว่าหลังเล็ก
const HOME_PLACES: Dictionary[int, int] = {1: 1, 2: 2, 4: 4, 6: 7, 9: 11, 16: 20}
const HOME_COSTS: Dictionary[int, Dictionary] = {
	1: {Goods.Kind.WOOD: 4, Goods.Kind.STONE: 1}, 2: {Goods.Kind.WOOD: 8, Goods.Kind.STONE: 2}, 4: {Goods.Kind.WOOD: 15, Goods.Kind.STONE: 5},
	6: {Goods.Kind.WOOD: 23, Goods.Kind.STONE: 8}, 9: {Goods.Kind.WOOD: 34, Goods.Kind.STONE: 12}, 16: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 20}}
const HOME_LABOR: Dictionary[int, float] = {1: 20.0, 2: 38.0, 4: 70.0, 6: 100.0, 9: 150.0, 16: 260.0}
## บ้านขนาดปกติกว้างกี่ช่อง ค่ายกระดับและภาษีของหลังอื่นคิดเทียบกับหลังนี้
const HOME_CELLS := 4

## ถนนข้ามน้ำต่อช่อง รื้อแล้วได้คืนครึ่งหนึ่ง
const BRIDGE_COST: Dictionary[int, int] = {Goods.Kind.WOOD: 3}
## บันไดหินขึ้นหน้าผาหนึ่งช่อง
const STAIRS_COST: Dictionary[int, int] = {Goods.Kind.STONE: 8}

const COTTAGE_VARIANTS := 6
## คนที่อยู่เพิ่มได้ต่อบ้านหนึ่งหลังเมื่อรวมเป็นบ้านใหญ่ (รวมทั้งหลัง 20 คน)
const BLOCK_HOUSING_BONUS := 1
## ยกระดับบ้านแล้วอยู่ได้เพิ่ม ต้องมีโรงเตี๊ยมในเมืองก่อน
const FINE_HOUSING_BONUS := 2
const MAX_TIER := 2
const TIER_NAMES: Array[String] = ["บ้าน", "บ้านงาม", "คฤหาสน์"]
## ยกระดับไปขั้นนั้นได้ตั้งแต่ยุคไหน
const TIER_ERAS: Array[int] = [0, 0, 1]
const UPGRADE_COSTS: Array[Dictionary] = [{},
	{Goods.Kind.WOOD: 20, Goods.Kind.STONE: 15, Goods.Kind.CLOTH: 6},
	{Goods.Kind.WOOD: 25, Goods.Kind.STONE: 30, Goods.Kind.CLOTH: 10, Goods.Kind.TOOLS: 4}]

## ของที่ส่งเข้าคลังรวมได้ที่อาคารนี้ โรงตัดไม้และโรงหินช่วยให้ไม่ต้องขนไกล
const ACCEPTS: Dictionary[StringName, Array] = {
	TOWN_HALL: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT,
		Goods.Kind.BREAD, Goods.Kind.WOOL, Goods.Kind.CLOTH, Goods.Kind.ALE,
		Goods.Kind.ORE, Goods.Kind.TOOLS, Goods.Kind.FISH, Goods.Kind.FRUIT, Goods.Kind.PELT],
	STOREHOUSE: [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT,
		Goods.Kind.BREAD, Goods.Kind.WOOL, Goods.Kind.CLOTH, Goods.Kind.ALE,
		Goods.Kind.ORE, Goods.Kind.TOOLS, Goods.Kind.FISH, Goods.Kind.FRUIT, Goods.Kind.PELT],
	WOODCUTTER: [Goods.Kind.WOOD],
	QUARRY: [Goods.Kind.STONE],
	HUNTER: [Goods.Kind.MEAT],
	FISHERY: [Goods.Kind.FISH],
}

## ของที่มาเก็บได้จากอาคารนี้
const PRODUCES: Dictionary[StringName, Goods.Kind] = {
	FARM: Goods.Kind.CROPS,
	HUNTER: Goods.Kind.MEAT,
	FISHERY: Goods.Kind.FISH,
	ORCHARD: Goods.Kind.FRUIT,
	PASTURE: Goods.Kind.WOOL,
	MINE: Goods.Kind.ORE,
}


static func name_of(type: StringName) -> String:
	return PLOTS[type] if PLOTS.has(type) else NAMES[type]


static func cost_of(type: StringName) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(COSTS[type])
	return cost


## ค่ายกระดับจนถึงขั้น tier
static func upgrade_cost(tier: int) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(UPGRADE_COSTS[mini(tier, MAX_TIER)])
	return cost


## ค่ายกระดับบ้านในย่านตามขนาดที่ดิน ปัดเศษขึ้น
static func home_upgrade_cost(area: int, tier: int) -> Dictionary[int, int]:
	var cost := upgrade_cost(tier)
	for kind in cost:
		cost[kind] = ceili(cost[kind] * area / float(HOME_CELLS))
	return cost


## คนที่อยู่เพิ่มได้ต่อหนึ่งขั้นของบ้านในย่าน
static func home_bonus(area: int) -> int:
	return maxi(roundi(FINE_HOUSING_BONUS * area / float(HOME_CELLS)), 1)


## รื้อแล้วได้ของคืนครึ่งหนึ่ง ปัดเศษลง
static func refund_of(type: StringName, level := BuildingLevels.LAST) -> Dictionary[int, int]:
	var refund := BuildingLevels.cost(type, level)
	for kind in refund:
		refund[kind] /= 2
	return refund


## ลานทรายในเวทีประลองกับช่องประตูด้านหน้า คนเดินเข้าได้ ที่เหลือเป็นรั้วและที่นั่ง
const ARENA_FLOOR := 1.6
const ARENA_GATE := 0.6


static func is_arena_floor(at: Vector2) -> bool:
	return maxf(absf(at.x), absf(at.y)) <= ARENA_FLOOR or absf(at.x) <= ARENA_GATE and at.y > 0.0
