class_name Medicine
extends RefCounted
## สายการรักษา 3 ขั้น: โรงหมอทำแผลได้แต่ช้า > โรงปรุงยาคิดสูตรจากสมุนไพรในสวนและส่งยาให้โรงหมอ > ร้านขายยาขายให้ชาวบ้านกับนักสู้พกเอง
## แต่ละขั้นหัวหน้าหมู่บ้านมาขอเมื่อถึงเวลา พร้อมกับลานฝึกเมื่อมีคนอยากเก่งขึ้น ตัวยาอยู่ใน Potions

const CHECK_TICKS := 50
## ทำแผลเปล่ากับทำแผลพร้อมยาสมานแผลหนึ่งขวด แผลดีขึ้นเท่าใด
const PLAIN_HEAL := 0.22
const POTION_HEAL := 0.6
## โรงหมอเก็บยาได้กี่ขวดต่อหลัง และส่งให้ครั้งละไม่เกินเท่านี้
const WARD := 4
const LOAD := 2
## สมุนไพรที่สวนของโรงปรุงยาหนึ่งหลังออกต่อวัน หน้าหนาวเหลือเท่าใด และเก็บได้มากสุดกี่กำต่อหลัง
const HERBS_A_DAY := 16.0
const WINTER_HERBS := 0.4
const MOST_HERBS := 16.0
## ชาวบ้านทั่วไปซื้อยาสมานแผลติดบ้านเมื่อมีเงินเหลือเท่านี้
const HOUSEHOLD := 10
## ขอลานฝึกเมื่อมีคนอยากเก่งขึ้นเท่านี้คน คนไม่มีเงินซ้อมกันเองได้ผลเท่านี้ของที่จ่ายค่าฝึก
const EAGER := 4
const SPAR := 0.5

var enabled := false
## เคยมีคนเจ็บจากการสู้แล้ว
var has_wounds := false
## ยาสมานแผลที่โรงหมอ และสมุนไพรที่เก็บได้
var ward := 0
var herbs := 4.0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS:
		return
	if not has_wounds:
		has_wounds = _sim.villagers.any(func(who: Villager) -> bool: return who.health < Battle.HEALED and who.ill <= 0.0)
	var gardens := _open(BuildingTypes.HERBALIST)
	if gardens > 0:
		var pace := WINTER_HERBS if _sim.season() == Seasons.Kind.WINTER else 1.0
		herbs = minf(herbs + HERBS_A_DAY * gardens * pace * CHECK_TICKS * Simulation.STEP / Simulation.DAY_SECONDS, MOST_HERBS * gardens)


func _open(type: StringName) -> int:
	return _sim.town.buildings.values().filter(func(building: Building) -> bool: return building.type == type and building.is_open()).size()


func _has(type: StringName) -> bool:
	return _sim.town.buildings.values().any(func(building: Building) -> bool: return building.type == type)


func knows_any() -> bool:
	return Potions.Kind.values().any(_sim.potions.is_known)


# ===== สมุนไพร

func has_herbs() -> bool:
	return herbs >= 1.0


func take_herb() -> bool:
	if not has_herbs():
		return false
	herbs -= 1.0
	return true


# ===== ยาของโรงหมอ

## โรงหมอยังรับยาได้อีกกี่ขวด
func ward_room() -> int:
	return maxi(_open(BuildingTypes.INFIRMARY) * WARD - ward, 0)


## มียาบนชั้นและโรงหมอยังขาด นักปรุงยาคนหนึ่งเดินเอาไปส่ง
func wants_delivery(by: Villager) -> bool:
	return enabled and _sim.potions.shelf[Potions.Kind.HEAL] > 0 and ward_room() > 0 \
		and not _sim.villagers.any(func(other: Villager) -> bool: return other != by and Potions.is_alchemist(other) and _sim.fitness.is_infirmary(other.work_building))


func deliver() -> void:
	var many := mini(mini(LOAD, ward_room()), _sim.potions.shelf[Potions.Kind.HEAL])
	_sim.potions.shelf[Potions.Kind.HEAL] -= many
	ward += many
	_sim.potions.changed.emit()


## ผู้ดูแลทำแผลให้ แผลดีขึ้นเท่าใด คนที่มาพักเพราะเหนื่อยไม่ใช้ยา
func heal_of(villager: Villager) -> float:
	if villager.health >= Battle.HEALED or ward <= 0:
		return PLAIN_HEAL
	ward -= 1
	return POTION_HEAL


# ===== ร้านขายยา

func is_shop_open() -> bool:
	return _open(BuildingTypes.POTION_SHOP) > 0 and not _sim.shops.staff_of(BuildingTypes.POTION_SHOP).is_empty()


# ===== เรื่องที่ฝากหัวหน้ามาขอ

func card(is_resting: Callable) -> Dictionary:
	var town := _sim.town
	if not enabled or _sim.elder.head() == null:
		return {}
	for step: Dictionary in [_brewery(), _shop(), _yard()]:
		if step.is_empty() or _has(step.target) or not town.is_known(step.target) or is_resting.call("care:" + step.target) or _sim.counsel.cards.any(func(card: Dictionary) -> bool: return card.get("target", &"") is StringName and card.get("target", &"") == step.target) or _sim.initiatives.pending.get("target", &"") == step.target:
			continue
		step.merge({"kind": Counsel.Kind.CARE, "topic": "care:" + step.target, "cell": _sim.initiatives.spot_for(step.target), "time_left": Petitions.SECONDS})
		return step
	return {}


func _brewery() -> Dictionary:
	if _open(BuildingTypes.INFIRMARY) == 0 or not has_wounds:
		return {}
	return {"target": BuildingTypes.HERBALIST, "people": [_sim.elder.head().id], "what": "โรงหมอทำแผลได้แล้ว แต่ยังหายช้า",
		"why": "ถ้ามีโรงปรุงยา จะปลูกสมุนไพรและคิดสูตรยาสมานแผลกับยาเพิ่มแรง แล้วส่งยาให้โรงหมอ คนเจ็บหายไวขึ้นเกือบสามเท่า"}


func _shop() -> Dictionary:
	if not knows_any():
		return {}
	var known := Potions.Kind.values().filter(_sim.potions.is_known).map(func(kind: int) -> String: return Potions.NAMES[kind])
	return {"target": BuildingTypes.POTION_SHOP, "people": [_sim.elder.head().id], "what": "คิดสูตร%sได้แล้ว" % "กับ".join(known.slice(0, 2)),
		"why": "เปิดร้านขายยา ชาวบ้านกับนักสู้จะได้ซื้อพกไว้ใช้เองตอนสู้และออกสำรวจ เงินที่ขายได้เข้าเมือง"}


func _yard() -> Dictionary:
	if not has_wounds:
		return {}
	var eager := _sim.residents().filter(Fitness.wants_to_grow)
	if eager.size() < EAGER:
		return {}
	return {"target": BuildingTypes.TRAINING_YARD, "people": eager.slice(0, 4).map(func(who: Villager) -> int: return who.id), "what": "มีคนอยากฝึกสู้ %d คน" % eager.size(),
		"why": "มีลานฝึกแล้วไปซ้อมได้ทุกวัน แรงขึ้น ไวขึ้น และอึดขึ้น คนไม่มีเงินก็ซ้อมกันเองได้ แต่เก่งช้ากว่า"}


func to_data() -> Dictionary:
	return {"enabled": enabled, "has_wounds": has_wounds, "ward": ward, "herbs": herbs}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	has_wounds = data.get("has_wounds", false)
	ward = data.get("ward", 0)
	herbs = data.get("herbs", 4.0)
