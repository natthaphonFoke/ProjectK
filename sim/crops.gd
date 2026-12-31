class_name Crops
extends RefCounted
## พืชตามฤดู: แต่ละชนิดปลูกได้บางฤดู ชาวไร่เปลี่ยนพืชเองทุกฤดูตามดินของแปลง
## ดินธรรมดาและดินข้าวพักดินหน้าหนาว ดินผักปลูกกะหล่ำทนหนาวต่อได้

signal changed

enum Kind { NONE = -1, WHEAT, CABBAGE, CARROT, PUMPKIN, FRUIT }

const NAMES: Dictionary[Kind, String] = {
	Kind.NONE: "พักดิน", Kind.WHEAT: "ข้าว", Kind.CABBAGE: "กะหล่ำ", Kind.CARROT: "แครอท", Kind.PUMPKIN: "ฟักทอง", Kind.FRUIT: "ผลไม้"}
## ปลูกได้ในฤดูไหนบ้าง เรียงตาม Seasons.Kind
const GROWS: Dictionary[Kind, Array] = {
	Kind.WHEAT: [true, true, false, false],
	Kind.CABBAGE: [true, false, true, true],
	Kind.CARROT: [true, false, true, false],
	Kind.PUMPKIN: [false, true, true, false],
	Kind.FRUIT: [true, true, true, false],
}
## พืชที่ชาวไร่เลือกในแต่ละฤดู ไร่คนละแปลงได้คนละอย่างจึงมีของหลากหลาย
const ON_FIELD: Array[Array] = [[Kind.WHEAT], [Kind.WHEAT], [Kind.PUMPKIN, Kind.CARROT], [Kind.NONE]]
const ON_GREENS: Array[Array] = [[Kind.CARROT, Kind.CABBAGE], [Kind.PUMPKIN], [Kind.CARROT, Kind.CABBAGE], [Kind.CABBAGE]]
## อาคารที่ปลูกพืชตามฤดู
const GROWERS: Array[StringName] = [BuildingTypes.FARM, BuildingTypes.ORCHARD]
## ตัวคูณผลผลิตของไร่ในแต่ละฤดู ทั้งปีรวมได้เท่าเดิม (Seasons.GROWTH)
const FIELD_GROWTH: Array[float] = [1.1, 1.3, 1.5, 0.0]
const GREENS_GROWTH: Array[float] = [1.0, 1.15, 1.35, 0.4]

## เปิดจาก Simulation.go_live() ปิดอยู่ไร่ปลูกอย่างเดียวตามดินเหมือนเดิม
var enabled := false:
	set(value):
		if enabled != value:
			enabled = value
			changed.emit()
## ตั้งโดย Simulation
var season := Seasons.Kind.SPRING:
	set(value):
		if season != value:
			season = value
			if enabled:
				changed.emit()


## สิ่งที่ไร่หรือสวนนี้ปลูกในฤดูนั้น ไม่บอกฤดูคือตอนนี้
func of(building: Building, when := -1) -> Kind:
	return pick(building.type, building.land, building.id, season if when == -1 else when as Seasons.Kind)


## เหมือน of แต่ใช้กับแปลงที่ยังไม่ได้วางด้วย land คือ Virtues.Kind หรือ -1
func pick(type: StringName, land: int, id: int, when: Seasons.Kind) -> Kind:
	if type == BuildingTypes.ORCHARD:
		return Kind.FRUIT if GROWS[Kind.FRUIT][when] else Kind.NONE
	if type != BuildingTypes.FARM:
		return Kind.NONE
	var is_greens := land == Virtues.Kind.GREENS
	if not enabled:
		return [Kind.CABBAGE, Kind.CARROT, Kind.PUMPKIN][id % 3] as Kind if is_greens else Kind.WHEAT
	var choices: Array = (ON_GREENS if is_greens else ON_FIELD)[when]
	return choices[id % choices.size()]


func growth(building: Building, when: Seasons.Kind) -> float:
	if enabled and building.type == BuildingTypes.FARM:
		return (GREENS_GROWTH if building.land == Virtues.Kind.GREENS else FIELD_GROWTH)[when]
	return Seasons.growth(building.type, when)


## สิ่งที่ควรรู้ก่อนวางหรือตอนชี้ดูแปลง: ตอนนี้ปลูกอะไร ปีหนึ่งปลูกอะไรบ้าง และถ้าพักดินจะเริ่มปลูกเมื่อไร
func text_of(type: StringName, land: int, id: int, day: int) -> String:
	var now := pick(type, land, id, season)
	var text := "ตอนนี้ปลูก%s" % NAMES[now] if now != Kind.NONE else "หน้าหนาวพักดิน เริ่มปลูกอีกครั้งวันที่ %d" % Seasons.next_start(Seasons.Kind.SPRING, day)
	return text + "\nทั้งปี: " + year_text(type, land, id)


## เช่น "ใบไม้ผลิ ข้าว, ร้อน ข้าว, ใบไม้ร่วง ฟักทอง, หนาว พักดิน"
func year_text(type: StringName, land := -1, id := 0) -> String:
	return ", ".join(range(Seasons.Kind.size()).map(func(when: int) -> String:
		return "%s %s" % [Seasons.NAMES[when].trim_prefix("ฤดู"), NAMES[pick(type, land, id, when as Seasons.Kind)]]))
