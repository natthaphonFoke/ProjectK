class_name Shifts
extends RefCounted
## กะทำงาน: ยามเมือง คนเฝ้าโรงเตี๊ยม และนักปรุงยาตื่นกลางคืนและนอนกลางวัน คนทำขนมปังลุกมาอบตั้งแต่เช้ามืด
## โรงเตี๊ยมที่มีคนเฝ้ากะดึกเปิดถึงตีสอง คนที่ยังไม่อยากนอนแวะไปนั่งได้

signal changed(villager: Villager)

const CHECK_TICKS := 200
## หมู่บ้านเล็กกว่านี้ยังไม่แบ่งกะ
const MIN_PEOPLE := 8
const TAVERN_HOURS := Vector2(20.0, 2.0)
const BAKERY_HOURS := Vector2(2.0, 7.5)
const TURN_SECONDS := 45.0
## ดึกกว่านี้ไม่มีใครออกไปโรงเตี๊ยมแล้ว
const LAST_CALL := 1.0
## โอกาสที่คืนนี้จะออกไปนั่งโรงเตี๊ยมต่อ
const OUT_CHANCE := 0.25
const OUT_LIKED := 0.35
const TOO_TIRED := 0.9
const NAMES: Array[String] = ["กะกลางวัน", "กะดึก", "กะเช้ามืด"]
const BREWING := "คิดค้นและปรุงยาตอนกลางคืนที่เงียบ"
const WORK_NAMES: Dictionary[int, String] = {Villager.Shift.NIGHT: "เปิดโรงเตี๊ยมถึงตีสอง", Villager.Shift.DAWN: "อบขนมปังตั้งแต่เช้ามืด"}

var enabled := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## อยู่ในช่วงเวลาที่อาจข้ามเที่ยงคืน
static func is_within(hour: float, hours: Vector2) -> bool:
	return fposmod(hour - hours.x, 24.0) < fposmod(hours.y - hours.x, 24.0)


## คนที่ต้องตื่นทำงานตอนกลางคืนด้วยงานของตัวเอง
static func is_guard(villager: Villager) -> bool:
	return villager.post == BuildingTypes.GUARD_HALL


## กะนี้ของคนนี้ทำอะไร ว่างถ้าเป็นกะกลางวัน
static func work_of(villager: Villager) -> String:
	return BREWING if villager.shift == Villager.Shift.NIGHT and Potions.is_alchemist(villager) else WORK_NAMES.get(villager.shift, "")


func tick(now: int) -> void:
	if enabled and now % CHECK_TICKS == 0:
		update()


## แบ่งกะใหม่ คนที่ทำกะเดิมอยู่แล้วได้ทำต่อ
func update() -> void:
	var on_shift: Dictionary[int, int] = {}
	if _sim.villagers.size() >= MIN_PEOPLE:
		for villager in _sim.villagers:
			if is_guard(villager) and _is_fit(villager):
				on_shift[villager.id] = Villager.Shift.NIGHT
		if not _open(BuildingTypes.TAVERN).is_empty():
			_pick(on_shift, _sim.jobs.workers_of(Goods.Kind.ALE), 1, Villager.Shift.NIGHT, Traits.Kind.NIGHT_OWL, Traits.Kind.EARLY_BIRD)
		_pick(on_shift, _sim.potions.night_staff(), 1, Villager.Shift.NIGHT, Traits.Kind.NIGHT_OWL, Traits.Kind.EARLY_BIRD)
		_pick(on_shift, _sim.jobs.workers_of(Goods.Kind.BREAD), _open(BuildingTypes.BAKERY).size(), Villager.Shift.DAWN, Traits.Kind.EARLY_BIRD, Traits.Kind.NIGHT_OWL)
	for villager in _sim.villagers:
		var shift: int = on_shift.get(villager.id, Villager.Shift.DAY)
		if villager.shift != shift:
			villager.shift = shift
			changed.emit(villager)


## คนที่ออกไปนั่งโรงเตี๊ยมตอนดึกแทนที่จะเข้านอน คืน false ถ้าคืนนี้ไม่ไป
func seek_night_out(villager: Villager, hour: float) -> bool:
	if not enabled or villager.shift != Villager.Shift.DAY or not is_within(hour, Vector2(Rest.BEDTIME, LAST_CALL)) \
			or villager.tiredness >= TOO_TIRED or villager.ill > 0.0 or villager.purse < Wages.DRINK_PRICE:
		return false
	var chance := OUT_CHANCE
	if Traits.Kind.NIGHT_OWL in villager.traits or Traits.Kind.SOCIABLE in villager.traits:
		chance += OUT_LIKED
	if Traits.Kind.EARLY_BIRD in villager.traits or Traits.Kind.LONER in villager.traits:
		chance -= OUT_CHANCE
	return _luck_tonight(villager) < chance and _sim.tavern.visit_late(villager, late_tavern())


## งานของกะตัวเอง คืน false ถ้าไม่ใช่เวลาหรือไม่มีอะไรให้ทำ
func seek_duty(villager: Villager, hour: float) -> bool:
	if not enabled or is_guard(villager) or villager.ill > 0.0:
		return false
	match villager.shift:
		Villager.Shift.NIGHT:
			return is_within(hour, TAVERN_HOURS) and _sim.shops.go_near(villager, BuildingTypes.HERBALIST if Potions.is_alchemist(villager) else BuildingTypes.TAVERN, Villager.Task.PERFORM, TURN_SECONDS)
		Villager.Shift.DAWN:
			return is_within(hour, BAKERY_HOURS) and _bake(villager)
	return false


## โรงเตี๊ยมที่มีคนเฝ้ากะดึกอยู่ตอนนี้ null ถ้าไม่มี
func late_tavern() -> Building:
	for villager in _sim.villagers:
		if is_keeping(villager) and not villager.is_walking():
			return _sim.town.buildings.get(villager.work_building)
	return null


static func is_keeping(villager: Villager) -> bool:
	return villager.shift == Villager.Shift.NIGHT and villager.task == Villager.Task.PERFORM and not is_guard(villager) and not Potions.is_alchemist(villager)


## คนกะดึกและกะเช้ามืดที่ลุกมาทำงานอยู่ ไม่นับคนที่เฝ้ายาม
func working() -> int:
	return _sim.villagers.filter(func(who: Villager) -> bool:
		return who.shift != Villager.Shift.DAY and who.task not in Rest.TASKS and who.task not in [Villager.Task.NONE, Villager.Task.WATCH]).size()


func to_data() -> Dictionary:
	return {"enabled": enabled}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)


## เลือกจากคนที่ทำงานนี้ได้ เอาคนที่ทำกะนี้อยู่แล้วก่อน แล้วจึงดูนิสัย
func _pick(on_shift: Dictionary[int, int], people: Array[Villager], count: int, shift: Villager.Shift, likes: Traits.Kind, hates: Traits.Kind) -> void:
	var able := people.filter(func(who: Villager) -> bool: return _is_fit(who) and not on_shift.has(who.id))
	var rank := func(who: Villager) -> int:
		return who.id + (0 if who.shift == shift else 1000000) + (0 if likes in who.traits else 200000 if hates in who.traits else 100000)
	able.sort_custom(func(a: Villager, b: Villager) -> bool: return rank.call(a) < rank.call(b))
	for who: Villager in able.slice(0, count):
		on_shift[who.id] = shift


func _is_fit(villager: Villager) -> bool:
	return villager.ill <= 0.0 and villager.health >= 0.5 and not Heroes.is_hero(villager)


func _open(type: StringName) -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.type == type and building.connected and building.is_open():
			found.append(building)
	return found


func _bake(villager: Villager) -> bool:
	var stock := _sim.town.stock
	if not stock.wants(Goods.Kind.BREAD) or stock.amount(Goods.Kind.BREAD) >= stock.stop_amount(Goods.Kind.BREAD):
		return false
	for bakery in _open(BuildingTypes.BAKERY):
		var bakers := _sim.villagers.filter(func(other: Villager) -> bool: return other != villager and other.task in Crafts.TASKS and other.work_building == bakery.id).size()
		var spot := _sim.shops.spot_at(bakery, villager)
		if spot != Town.NOWHERE and _sim.crafts.can_run(bakery, bakers) and _sim.crafts.start(villager, bakery, spot):
			villager.reason = Villager.Reason.TRADE
			return true
	return false


## เลขเสี่ยงโชคเดียวตลอดคืน เปลี่ยนตอนแปดโมงเช้า ไม่ใช้ตัวสุ่มของเกม
func _luck_tonight(villager: Villager) -> float:
	return float(hash(Vector3i(int(_sim.seconds_played() / Simulation.DAY_SECONDS), villager.id, 31)) % 10007) / 10007.0
