class_name Prowess
extends RefCounted
## ค่าพลังแบบดูแวบเดียวรู้เรื่อง: โจมตี ป้องกัน อึด ไว ของคนที่หายดีและอิ่มแล้ว คิดจากตัวเลขเดียวกับที่ใช้สู้จริง

enum Power { ATTACK, DEFENCE, VIGOR, SPEED }

const NAMES: Array[String] = ["โจมตี", "ป้องกัน", "อึด", "ว่องไว"]
const STYLES: Array[String] = ["สายโจมตี", "สายป้องกัน", "สายอึด", "สายว่องไว"]
const GRADES: Array[String] = ["C", "B", "A", "S"]
## ตีหนึ่งครั้งได้เท่านี้คือแถบว่าง และแถบเต็ม ห่างกันเป็นเท่าๆ
const ATTACK_RANGE := Vector2(0.08, 0.36)
## ทนกว่าคนธรรมดากี่เท่าจึงแถบเต็ม
const MOST_TOUGH := 4.5
## แถบถึงเท่านี้จึงเรียกว่ามีสายของตัวเอง
const STANDS_OUT := 0.25


## 0 ถึง 1
static func score(who: Villager, side: Power) -> float:
	match side:
		Power.ATTACK:
			var hit := Battle.damage_of(who) / (0.7 + 0.3 * who.pace())
			return clampf(inverse_lerp(log(ATTACK_RANGE.x), log(ATTACK_RANGE.y), log(hit)), 0.0, 1.0)
		Power.DEFENCE:
			return clampf(log(1.0 / Heroes.soften(who, 1.0)) / log(MOST_TOUGH), 0.0, 1.0)
		Power.VIGOR:
			return clampf(who.stat(Fitness.Stat.VIGOR) / Fitness.MOST, 0.0, 1.0)
	return clampf(who.stat(Fitness.Stat.AGILITY) / Fitness.MOST, 0.0, 1.0)


static func grade(value: float) -> String:
	return GRADES[mini(int(value * GRADES.size()), GRADES.size() - 1)]


## ด้านที่เด่นที่สุด -1 ถ้ายังไม่เด่นด้านไหน
static func best_side(who: Villager) -> int:
	var best := -1
	var most := STANDS_OUT
	for side: int in Power.values():
		var value := score(who, side as Power)
		if value >= most and (best == -1 or value > most):
			best = side
			most = value
	return best


static func style(who: Villager) -> String:
	var best := best_side(who)
	return STYLES[best] if best != -1 else "ยังไม่ถนัดสู้"


## ได้เป็นยอดนักสู้ของศึกมากี่ครั้ง
static func titles(who: Villager) -> int:
	return who.deeds.get(Battle.Deed.CHAMPION, 0)
