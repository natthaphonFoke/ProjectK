class_name Trip
extends RefCounted
## คนกลุ่มหนึ่งที่เดินทางออกนอกเมือง

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { TRADE, FIGHT, RESCUE, HUNT }
enum State { GATHERING, GOING, FIGHTING, STRANDED, RETURNING }

const FIELDS: Array[String] = ["id", "kind", "place", "state", "waiting", "far", "goal", "cargo", "buy", "coins",
	"foes", "foe_kind", "foe_count", "time_left", "target", "will_be_ambushed", "valor", "has_won", "exit", "round_left",
	"foe_ids", "dazed", "taunted_by", "taunt_left", "before", "felled", "seconds"]

var id := 0
var kind := Kind.TRADE
var place := Region.Place.SALT_BAY
var state := State.GATHERING
## คนที่ออกจากแผนที่แล้ว
var members: Array[Villager] = []
## หมายเลขคนที่ยังเดินไปขอบแผนที่
var waiting: Array[int] = []
## 0 อยู่ที่เมืองเรา, 1 ถึงที่หมาย
var far := 0.0
var goal := 1.0
var cargo: Dictionary[int, int] = {}
## ของที่จะซื้อกลับ -1 คือไม่ซื้อ
var buy := -1
var coins := 0
## พลังชีวิตของศัตรูที่ยังเหลือ และหมายเลขของแต่ละตัวเรียงตรงกัน
var foes: Array[float] = []
var foe_ids: Array[int] = []
## วินาทีที่ศัตรูแต่ละตัวยังมึน และผู้พิทักษ์ที่กำลังท้าพวกมัน
var dazed: Dictionary[int, float] = {}
var taunted_by := 0
var taunt_left := 0.0
## พลังชีวิตของแต่ละคนก่อนสู้ จำนวนที่ล้มได้ และสู้มากี่วินาที ใช้ในรายงาน
var before: Dictionary[int, float] = {}
var felled: Dictionary[int, int] = {}
var seconds := 0.0
var foe_kind := Foe.Kind.WOLF
var foe_count := 0
## วินาทีที่ยังไปช่วยทัน
var time_left := 0.0
## หมายเลขกลุ่มที่ไปช่วย หรือฝูงที่ไปสู้
var target := 0
var will_be_ambushed := false
## ประสบการณ์ที่ได้ รับเมื่อกลับถึงเมือง
var valor: Dictionary[int, float] = {}
var has_won := false
## ช่องที่ออกจากแผนที่ ถ้าไปสู้ฝูงใกล้เมืองคือจุดรวมพล
var exit := Vector2i.ZERO
var round_left := 0.0


func fallen() -> Array[Villager]:
	return members.filter(func(who: Villager) -> bool: return who.health <= 0.0)


func able() -> Array[Villager]:
	return members.filter(func(who: Villager) -> bool: return who.health > 0.0)


## ต้องมีคนไปช่วยอีกกี่คนจึงหามคนเจ็บกลับได้หมด
func hands_needed() -> int:
	return maxi(fallen().size() - able().size(), 1)


func to_data() -> Dictionary:
	var data := {"members": members.map(func(who: Villager) -> Dictionary: return who.to_data())}
	for field in FIELDS:
		var value: Variant = get(field)
		data[field] = value.duplicate() if value is Array or value is Dictionary else value
	return data


func load_data(data: Dictionary) -> void:
	for saved: Dictionary in data.members:
		var who := Villager.new()
		who.load_data(saved)
		members.append(who)
	for field in FIELDS:
		if not data.has(field):
			continue
		var value: Variant = data[field]
		if value is Array or value is Dictionary:
			get(field).assign(value)
		else:
			set(field, value)
