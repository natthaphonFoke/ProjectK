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
const FENCE_WOOD := &"fence_wood"
const FENCE_STONE := &"fence_stone"
const PLANTER := &"flower_planter"
const ROSE_ARCH := &"rose_arch"
const SIGNPOST := &"signpost"
const BARRELS := &"barrels_cluster"
const VEGETABLES := &"vegetable_patch"
const WATTLE_GARDEN := &"wattle_garden"
const BEEHIVE := &"beehive_garden"
const LAUNDRY := &"laundry_line"
const FIREWOOD := &"firewood_stump"
const CRATES := &"crates_sacks"
const WAGON := &"wagon"
const NOTICE_BOARD := &"notice_board"
const MARKET_STALL := &"market_stall"
const FESTIVAL_ARCH := &"festival_arch"
const CAMPFIRE := &"campfire_camp"
const HERO_STATUE := &"hero_statue"
## รั้วที่ลากต่อกันเป็นแนวและหันตามทิศที่ลากได้
const FENCES: Array[StringName] = [FENCE_WOOD, FENCE_STONE]
## ของขวัญจากเมืองเพื่อนบ้าน สั่งมาวางได้เมื่อสนิทกัน จ่ายเป็นเหรียญ
const LIGHTHOUSE := &"lighthouse"
const SILK_ARCH := &"silk_arch"
const CRYSTAL := &"crystal"
const WINDMILL := &"windmill"
## มีอยู่ในป่าก่อนตั้งเมือง ผู้เล่นวางเองไม่ได้ รื้อได้หิน
const RUIN := &"ruin"

const NAMES: Dictionary[StringName, String] = {
	FLOWERS: "แปลงดอกไม้", SEAT: "ม้านั่ง", LAMP: "โคมไฟ", TREE: "ต้นไม้ดอก",
	TOPIARY: "ไม้ตัดแต่ง", BANNER: "เสาโล่ตราเมือง", WELL: "บ่อน้ำ", STATUE: "รูปปั้นผู้เฝ้าเมือง",
	FENCE_WOOD: "รั้วไม้", FENCE_STONE: "รั้วหิน", PLANTER: "สวนดอกไม้ขอบหิน", ROSE_ARCH: "ซุ้มกุหลาบ",
	SIGNPOST: "ป้ายบอกทาง", BARRELS: "ถังไม้",
	VEGETABLES: "แปลงผักสวนครัว", WATTLE_GARDEN: "สวนดอกไม้รั้วกิ่งไม้", BEEHIVE: "รังผึ้ง", LAUNDRY: "ราวตากผ้า", FIREWOOD: "กองฟืน", CRATES: "ลังกับกระสอบ", WAGON: "เกวียน",
	NOTICE_BOARD: "กระดานประกาศอาชีพ", MARKET_STALL: "แผงตลาดชุมชน", FESTIVAL_ARCH: "ซุ้มดอกไม้เทศกาล", CAMPFIRE: "กองไฟลานชุมชน", HERO_STATUE: "อนุสาวรีย์ผู้กล้า",
	LIGHTHOUSE: "ประภาคารน้อย", SILK_ARCH: "ซุ้มผ้าไหม", CRYSTAL: "ผลึกเหมืองเทา", WINDMILL: "กังหันน้อย",
	RUIN: "ซากโบราณ",
}
const COSTS: Dictionary[StringName, Dictionary] = {
	FLOWERS: {Goods.Kind.WOOD: 2}, SEAT: {Goods.Kind.WOOD: 4}, LAMP: {Goods.Kind.WOOD: 3, Goods.Kind.STONE: 2}, TREE: {Goods.Kind.WOOD: 3},
	TOPIARY: {Goods.Kind.WOOD: 2, Goods.Kind.STONE: 2}, BANNER: {Goods.Kind.WOOD: 3, Goods.Kind.STONE: 1}, WELL: {Goods.Kind.WOOD: 5, Goods.Kind.STONE: 12},
	STATUE: {Goods.Kind.STONE: 40, Goods.Kind.TOOLS: 2},
	FENCE_WOOD: {Goods.Kind.WOOD: 2}, FENCE_STONE: {Goods.Kind.STONE: 3}, PLANTER: {Goods.Kind.WOOD: 2, Goods.Kind.STONE: 1},
	ROSE_ARCH: {Goods.Kind.WOOD: 4}, SIGNPOST: {Goods.Kind.WOOD: 2}, BARRELS: {Goods.Kind.WOOD: 3},
	VEGETABLES: {Goods.Kind.WOOD: 3}, WATTLE_GARDEN: {Goods.Kind.WOOD: 3}, BEEHIVE: {Goods.Kind.WOOD: 3}, LAUNDRY: {Goods.Kind.WOOD: 3},
	FIREWOOD: {Goods.Kind.WOOD: 3}, CRATES: {Goods.Kind.WOOD: 3}, WAGON: {Goods.Kind.WOOD: 6},
	NOTICE_BOARD: {Goods.Kind.WOOD: 4, Goods.Kind.STONE: 2}, MARKET_STALL: {Goods.Kind.WOOD: 5, Goods.Kind.CLOTH: 1},
	FESTIVAL_ARCH: {Goods.Kind.WOOD: 6, Goods.Kind.CLOTH: 1}, CAMPFIRE: {Goods.Kind.WOOD: 4, Goods.Kind.STONE: 3},
	HERO_STATUE: {Goods.Kind.STONE: 18},
	LIGHTHOUSE: {}, SILK_ARCH: {}, CRYSTAL: {}, WINDMILL: {},
	RUIN: {Goods.Kind.STONE: 40},
}
const COINS: Dictionary[StringName, int] = {LIGHTHOUSE: 400, SILK_ARCH: 350, CRYSTAL: 500, WINDMILL: 450}
const GIFTS: Dictionary[StringName, Region.Place] = {
	LIGHTHOUSE: Region.Place.SALT_BAY, SILK_ARCH: Region.Place.SILK_HILL, CRYSTAL: Region.Place.GREY_MINE, WINDMILL: Region.Place.GRAIN_PLAIN}
const HINTS: Dictionary[StringName, String] = {
	FLOWERS: "บ้านใกล้ๆ ชอบ ลากเพื่อปลูกหลายแปลง", SEAT: "คนว่างมานั่งเล่นได้หนึ่งคน", LAMP: "สว่างตอนกลางคืน", TREE: "ออกดอกในฤดูใบไม้ผลิ",
	TOPIARY: "พุ่มไม้ในกระถางหิน", BANNER: "โล่กลมตราเมืองบนเสาไม้", WELL: "บ้านในแปดช่องมาตักน้ำไปใช้ได้", STATUE: "ผู้เฝ้าเมืองถือตะเกียง บ้านใกล้ๆ ชอบมาก",
	FENCE_WOOD: "ลากต่อเป็นแนวรั้วรอบสวนหรือคอก คนต้องเดินอ้อม ล้อมครบวงแล้วมีประตูเปิดให้เอง", FENCE_STONE: "แนวกำแพงหินเตี้ย ลากต่อกันได้ คนต้องเดินอ้อม ล้อมครบวงแล้วมีช่องประตูให้เอง",
	PLANTER: "สวนดอกไม้ขอบหินมอสส์และเถาวัลย์ แต่งข้างบ้านและริมทางเดิน", ROSE_ARCH: "ซุ้มดอกกุหลาบสำหรับทางเข้าสวนและลาน",
	SIGNPOST: "ป้ายบอกทางไม้ตรงทางแยก", BARRELS: "กลุ่มถังไม้แต่งข้างร้านและโรงเตี๊ยม",
	VEGETABLES: "แปลงผักสวนครัวขอบท่อนไม้พร้อมค้างผัก แต่งย่านบ้านให้อบอุ่น", WATTLE_GARDEN: "สวนดอกไม้และสมุนไพรในรั้วกิ่งไม้สาน พร้อมตะกร้าและบัวรดน้ำ",
	BEEHIVE: "รังผึ้งในสวน แต่งข้างสวนผลไม้และทุ่งดอกไม้",
	LAUNDRY: "ราวตากผ้าหลากสี ทำให้ซอกซอยบ้านมีชีวิตชีวา", FIREWOOD: "กองฟืนกับตอไม้ปักขวาน เหมาะกับข้างบ้านและโรงตัดไม้",
	CRATES: "ลังสินค้าและกระสอบ แต่งหน้าคลังและย่านการค้า", WAGON: "เกวียนไม้จอดข้างถนนหรือลานคลังสินค้า",
	NOTICE_BOARD: "กระดานติดใบประกาศรับสมัครอาชีพและคณะสำรวจกลางหมู่บ้าน",
	MARKET_STALL: "แผงผ้าใบขายผักผลไม้และขนมปังประจำลานชุมชน",
	FESTIVAL_ARCH: "ซุ้มใบไม้ ดอกไม้ และโคมไฟสำหรับทางเข้าลานกลางเมืองและเทศกาล",
	CAMPFIRE: "กองไฟวงหินพร้อมหม้อต้มและขอนไม้นั่งคุยกันยามเย็น",
	HERO_STATUE: "รูปสลักหินเชิดชูฮีโร่ของเรา ชี้ดูเพื่ออ่านจารึกเรื่องของเมือง",
	LIGHTHOUSE: "ส่องไฟตอนกลางคืน ของขวัญจากท่าเกลือ", SILK_ARCH: "ผ้าไหมหลากสีปลิวตามลม ของขวัญจากเนินไหม",
	CRYSTAL: "เรืองแสงตอนกลางคืน ของขวัญจากเหมืองเทา", WINDMILL: "ใบพัดหมุนตามลม ของขวัญจากทุ่งรวง",
	RUIN: "ไม่มีใครรู้ว่าใครสร้างไว้ คนที่เดินผ่านอาจเจอหีบเก่า",
}
## สร้างได้ตั้งแต่ยุคไหน (Eras.Era)
const ERAS: Dictionary[StringName, int] = {STATUE: 1}
## บ้านที่ห่างไม่เกินกี่ช่องจึงได้ชื่นชม
const RANGE := 5
## ผลต่ออารมณ์ของชิ้นแรก ชิ้นต่อไปของแบบเดิมได้ครึ่งหนึ่งของชิ้นก่อน
const BEAUTY: Dictionary[StringName, float] = {
	FLOWERS: 0.015, SEAT: 0.012, LAMP: 0.010, TREE: 0.015, TOPIARY: 0.012, BANNER: 0.010, WELL: 0.015, STATUE: 0.03,
	FENCE_WOOD: 0.010, FENCE_STONE: 0.012, PLANTER: 0.015, ROSE_ARCH: 0.015, SIGNPOST: 0.010, BARRELS: 0.010,
	VEGETABLES: 0.014, WATTLE_GARDEN: 0.015, BEEHIVE: 0.012, LAUNDRY: 0.011, FIREWOOD: 0.010, CRATES: 0.010, WAGON: 0.014,
	NOTICE_BOARD: 0.014, MARKET_STALL: 0.018, FESTIVAL_ARCH: 0.020, CAMPFIRE: 0.016, HERO_STATUE: 0.026,
	LIGHTHOUSE: 0.03, SILK_ARCH: 0.03, CRYSTAL: 0.03, WINDMILL: 0.03, RUIN: 0.03}
const MOST := 0.08


## เช่น "ไม้ 3 หิน 2" หรือ "400 เหรียญ"
static func describe_cost(type: StringName) -> String:
	return "%d เหรียญ" % COINS[type] if COINS.has(type) else Goods.describe(cost_of(type))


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
