class_name Tips
extends RefCounted
## คำแนะนำทำเลของทุกอาคาร: ตรงไหนดี ตรงไหนควรเลี่ยง อ่านจบใน 2-3 วินาที
## ข้อควรเลี่ยงของเสียง ควัน กลิ่น น้ำเสีย คิดจากตารางของระบบนั้นเอง จึงตรงกับเกมเสมอแม้ปรับตัวเลข

const GOOD: Dictionary[StringName, String] = {
	BuildingTypes.TOWN_HALL: "ใจกลางเมือง ทุกทางต้องต่อถึงที่นี่",
	BuildingTypes.COTTAGE: "ติดถนน ใกล้น้ำหรือบ่อน้ำ และใกล้สวนสวยๆ",
	BuildingTypes.STOREHOUSE: "ใกล้ที่ทำงาน คนขนของเดินสั้นลง",
	BuildingTypes.WOODCUTTER: "ติดป่า ตัดแล้วส่งไม้ที่โรงได้เลย",
	BuildingTypes.QUARRY: "ติดกองหิน ขุดแล้วส่งหินที่โรงได้เลย",
	BuildingTypes.FARM: "บนดินข้าวดีหรือดินผักดี ได้เพิ่ม {bonus}%",
	BuildingTypes.HUNTER: "ชายป่าทึบ ป่ารอบๆ ยิ่งมากยิ่งล่าได้มาก",
	BuildingTypes.FISHERY: "ริมน้ำกว้าง น้ำรอบๆ ยิ่งมากยิ่งได้ปลามาก",
	BuildingTypes.ORCHARD: "บนเนินผลไม้ ได้เพิ่ม {bonus}%",
	BuildingTypes.ARENA: "ที่โล่งใกล้ย่านบ้าน คนเดินมาดูได้ทัน และยืนล้อมได้รอบ",
	BuildingTypes.TRAINING_YARD: "ใกล้ย่านบ้าน คนมาฝึกได้ทุกวันไม่ต้องเดินไกล",
	BuildingTypes.BAKERY: "ใกล้คลังและไร่ ขนพืชผลมาอบได้ไว",
	BuildingTypes.PASTURE: "ตรงที่ลมดี ได้เพิ่ม {bonus}%",
	BuildingTypes.WEAVER: "ใกล้คลังและคอกแกะ ขนขนแกะมาทอได้ไว",
	BuildingTypes.TAVERN: "กลางย่านบ้าน ตอนเย็นคนเดินมาถึงไว",
	BuildingTypes.MINE: "ตรงที่แร่เยอะ ได้เพิ่ม {bonus}% และมีหินรอบๆ",
	BuildingTypes.SMITHY: "ใกล้คลังและเหมือง ขนแร่มาตีได้ไว",
	BuildingTypes.SCHOOL: "ตรงไหนก็ได้ที่ติดถนน ช่วยคนทั้งเมืองเท่ากัน",
	BuildingTypes.CHAPEL: "กลางย่านบ้าน บ้านในระยะ {cheer} ช่องสบายใจขึ้น",
	BuildingTypes.FOUNTAIN: "ชิดบ้านหลายหลัง บ้านในระยะ {cheer} ช่องชอบ",
	BuildingTypes.THEATER: "กลางย่านบ้าน บ้านในระยะ {cheer} ช่องชอบ",
	BuildingTypes.WATCHTOWER: "ขอบเมืองด้านที่ภัยมา เห็นก่อนและยิงได้ก่อน",
	BuildingTypes.CASTLE: "ที่กว้างติดถนน บ้านทั้งเมืองภูมิใจ",
	BuildingTypes.KITCHEN: "ริมถนนใกล้บ้านและคลัง ลูกค้าเดินสั้น",
	BuildingTypes.CARVER: "ริมถนนใกล้บ้านและคลัง ลูกค้าเดินสั้น",
	BuildingTypes.TAILOR: "ริมถนนใกล้บ้านและคลัง ลูกค้าเดินสั้น",
	BuildingTypes.ARMORY: "ริมถนนใกล้บ้านและคลัง ลูกค้าเดินสั้น",
	BuildingTypes.HERBALIST: "ใกล้โรงหมอ ส่งยาถึงไว",
	BuildingTypes.BELL_HALL: "กลางเมือง คนประจำหอไปถึงไฟได้ทุกทิศ",
	BuildingTypes.GUARD_HALL: "ใกล้คลังและย่านบ้าน ยามถึงตัวโจรไว",
	BuildingTypes.INFIRMARY: "ใกล้ย่านบ้าน คนเจ็บเดินไม่ไกล",
	BuildingTypes.GUILD_HALL: "ริมถนนใหญ่ใกล้ลานฝึก นักสู้แวะง่าย",
	BuildingTypes.POTION_SHOP: "ริมถนนใกล้บ้าน ลูกค้าเดินสั้น",
	BuildingTypes.RAMPART: "ขวางทางเข้าเมือง ให้หน้ากำแพงหันออกนอก",
}
## ข้อควรเลี่ยงที่ไม่ได้มาจากเสียงและมลพิษ
const BAD: Dictionary[StringName, String] = {
	BuildingTypes.TOWN_HALL: "ปล่อยให้ทางขาด อาคารที่ไม่ติดทางใช้งานไม่ได้",
	BuildingTypes.COTTAGE: "ใต้ลมโรงงานหรือชิดโรงงาน จะโดนเสียงและควัน",
	BuildingTypes.STOREHOUSE: "ปลายเมืองที่ไม่มีใครทำงาน เดินไกลเปล่าๆ",
	BuildingTypes.FARM: "หวังพึ่งไร่ตอนหนาว ดินธรรมดาพักดินทั้งฤดู",
	BuildingTypes.FISHERY: "ริมลำธารแคบ มีปลาน้อย",
	BuildingTypes.ORCHARD: "หวังพึ่งผลไม้ตอนหนาว ต้นไม้พักทั้งฤดู",
}
const FALLBACK := "ไกลบ้านคนใช้ เดินนานกว่าจะถึง"
const NO_ROAD := "ที่ไม่ติดถนน จะยังใช้งานไม่ได้"


static func good_of(type: StringName) -> String:
	return GOOD.get(type, "").format({"bonus": roundi(Virtues.BONUS * 100.0), "cheer": Surroundings.CHEER_RANGES.get(type, 0)})


static func bad_of(type: StringName) -> String:
	if BAD.has(type):
		return BAD[type]
	var harms := PackedStringArray()
	if Surroundings.RANGES.has(type):
		harms.append("เสียงดังไกล %d ช่อง" % Surroundings.RANGES[type])
	if Pollution.SMOKE.has(type):
		harms.append("ควันลอยตามลมไกล %d ช่อง" % roundi(Pollution.SMOKE_REACH))
	if Pollution.SMELL.has(type):
		harms.append("กลิ่นไปไกล %d ช่อง" % roundi(Pollution.SMELL_REACH))
	if type in Pollution.FOULS:
		harms.append("น้ำเสียไหลลงท้ายน้ำ" if harms else "ใกล้ลำธารที่คนตักน้ำ น้ำเสียจะไหลลงไป")
	if harms.is_empty():
		return FALLBACK if Shops.WARES.has(type) or type in NEEDS_PEOPLE else NO_ROAD
	return ("ชิดบ้าน " if type != BuildingTypes.WEAVER else "") + " ".join(harms)


## ที่ที่คนต้องเดินมาหา
const NEEDS_PEOPLE: Array[StringName] = [BuildingTypes.TAVERN, BuildingTypes.THEATER, BuildingTypes.INFIRMARY, BuildingTypes.TRAINING_YARD, BuildingTypes.CHAPEL,
	BuildingTypes.FOUNTAIN, BuildingTypes.POTION_SHOP, BuildingTypes.GUILD_HALL, BuildingTypes.ARENA]

