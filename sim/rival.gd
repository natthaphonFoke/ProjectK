class_name Rival
extends RefCounted
## ฮีโร่ของเมืองเพื่อนบ้านที่มาท้าดวล จำได้ว่าเคยเจอใคร แพ้หรือชนะ แล้วกลับมาเก่งขึ้น

## ของแต่ละเมือง: ชื่อ ฉายา สายฮีโร่ และท่าที่ใช้ครั้งแรก
const FOLK: Dictionary[int, Array] = {
	Region.Place.SALT_BAY: ["สมุทร", "คลื่นเกลือ", Heroes.Kind.SWORDSMAN, Bout.Stance.PRESS],
	Region.Place.SILK_HILL: ["แพรวา", "ศรไหม", Heroes.Kind.RANGER, Bout.Stance.FEINT],
	Region.Place.GREY_MINE: ["ศิลา", "ค้อนเหมืองเทา", Heroes.Kind.HAMMER, Bout.Stance.GUARD],
	Region.Place.GRAIN_PLAIN: ["รวงทอง", "ลมทุ่ง", Heroes.Kind.REAPER, Bout.Stance.PRESS]}
## หมายเลขไม่ชนกับชาวเมืองและผู้บุกรุก หน้าตามาจากเลขนี้
const FIRST_ID := -101

var who := Villager.new()
var place := Region.Place.SALT_BAY
var stance := Bout.Stance.PRESS
## เคยชนะและแพ้คนเมืองเรากี่ครั้ง
var won := 0
var lost := 0
## ครั้งล่าสุด: ชื่อคนที่ดวลด้วย ผู้ท้าชนะไหม และวันที่ ว่างถ้าไม่เคยดวล
var last := {}
## ท่าที่เมืองเราเห็นครั้งล่าสุด -1 ถ้ายังไม่เคยเห็น
var seen := -1


static func of(from: Region.Place) -> Rival:
	var rival := Rival.new()
	rival.place = from
	rival.stance = FOLK[from][3]
	rival.who.id = FIRST_ID - from
	rival.who.name = FOLK[from][0]
	rival.who.hero = FOLK[from][2]
	rival.who.traits = [Traits.Kind.BRAVE]
	return rival


func title() -> String:
	return "%s %s" % [who.name, FOLK[place][1]]


func to_data() -> Dictionary:
	return {"who": who.to_data(), "place": place, "stance": stance, "won": won, "lost": lost, "last": last.duplicate(), "seen": seen}


static func from_data(data: Dictionary) -> Rival:
	var rival := Rival.new()
	rival.who.load_data(data.who)
	rival.place = data.place
	rival.stance = data.stance
	rival.won = data.won
	rival.lost = data.lost
	rival.last = data.last.duplicate()
	rival.seen = data.seen
	return rival
