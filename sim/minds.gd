class_name Minds
extends RefCounted
## ความคิดของแต่ละคน: ฝีมือที่ติดตัวมา ความฝัน และแรงใจทำงาน
## คนมีฝันซ้อมเอง ทำงานดึก และเลือกงานที่ถนัดเอง คนไม่มีแรงใจนั่งเล่นกินของคนอื่น จนเพื่อนบ้านทนไม่ไหวแล้วว่าเอา

## คนที่ถูกว่าเรื่องไม่ช่วยงาน และคนที่ลุกขึ้นมาช่วยงานจนเพื่อนบ้านยอมรับ
signal scolded(idler: Villager, by: Villager)
signal reformed(villager: Villager)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Dream { HERO, MASTER, RICH, FRIENDS, EASY }

const DREAM_NAMES: Array[String] = ["อยากเป็นฮีโร่", "อยากเป็นยอดฝีมือ", "อยากมีบ้านหลังงาม", "อยากอยู่กับเพื่อนๆ", "อยากอยู่สบายๆ"]
## ฝีมือที่ติดตัวมา 0 ถึง 2
const TALENT_NAMES: Array[String] = ["เรียนรู้ช้า", "ฝีมือทั่วไป", "เก่งเป็นพิเศษ"]
## เรียนรู้เร็วแค่ไหน และทำงานเร็วแค่ไหนตามฝีมือ
const LEARNING: Array[float] = [0.6, 1.0, 1.7]
const SPEED: Array[float] = [0.92, 1.0, 1.12]
## งานที่ถนัดเรียนรู้เร็วขึ้นเท่านี้
const GIFT_LEARNING := 1.3
## แรงใจทำงานต่ำสุด และที่ลดเพราะแต่ละเรื่อง
const LOWEST_DRIVE := 0.2
const LAZY_COST := 0.45
const EASY_COST := 0.2
const DULL_COST := 0.15
const SAD_COST := 0.15
const UNPAID_COST := 0.12
## มีเงินพอใช้แล้วพักบ้าง เงินหมดกระเป๋าแล้วขยันขึ้น
const WELL_OFF := 14
const WELL_OFF_COST := 0.25
const BROKE := 1
const BROKE_PUSH := 0.15
## ถูกเพื่อนบ้านว่าแล้วลุกมาทำงานมากขึ้นเท่านี้
const SHAME_PUSH := 0.35
const SHAMED := 2.0
const IDLE_FROM := 8.0
const IDLE_SECONDS := Vector2(24.0, 46.0)
const IDLE_REACH := 6
const SEAT_REACH := 14.0
## นั่งเล่นรวมกันเกินนี้ในวันเดียวและทำงานน้อยกว่าคนอื่น เพื่อนบ้านเริ่มไม่พอใจ
const TOO_IDLE := 65.0
const ONLOOKERS := 5
## วันที่แทบไม่มีงานให้ทำ ไม่มีใครว่าใคร
const BUSY_DAY := 3.0
const ANNOYED := 0.09
const FORGIVEN := 0.08
## เย็นๆ คนที่อยากเป็นฮีโร่ซ้อมเอง
const PRACTICE_HOURS := Vector2(16.0, 21.0)
const PRACTICE_CHANCE := 0.45
const LATE_CHANCE := 0.6

var wages: Wages
var discipline: Discipline
var fitness: Fitness
var is_calm := true
## ชาวบ้านเลือกเองว่าจะทำงานแค่ไหน จากเงินในกระเป๋า
var is_freelance := false
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories
var _bonds: Bonds
var _heroes: Heroes


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories, bonds: Bonds, heroes: Heroes) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories
	_bonds = bonds
	_heroes = heroes


## ฝีมือ ความถนัด และความฝัน ได้จากหมายเลขของคนกับนิสัย คนเดิมจึงได้ผลเดิมเสมอ
static func give(villager: Villager) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = villager.id * 6151 + 13
	var traits := villager.traits
	var is_lazy := Traits.Kind.LAZY in traits
	var roll := rng.randf() + (0.12 if Traits.Kind.DILIGENT in traits else -0.15 if is_lazy else 0.0)
	villager.talent = 0 if roll < 0.2 else 1 if roll < 0.8 else 2
	var gift := villager.best_skill()
	var other := rng.randi_range(0, Skills.Kind.size() - 1)
	villager.gift = gift if gift != -1 else other
	villager.ambition = clampf(rng.randf() + (villager.talent - 1) * 0.15 + (0.25 if Traits.Kind.DILIGENT in traits else -0.35 if is_lazy else 0.0), 0.0, 1.0)
	var wants: Array[float] = [
		0.0 if Traits.Kind.TIMID in traits else villager.ambition * (2.2 if Traits.Kind.BRAVE in traits else 0.6) * (1.4 if villager.talent == 2 else 1.0),
		0.2 + villager.ambition * (1.6 if Traits.Kind.DILIGENT in traits else 0.9),
		0.35 + (1.0 if Traits.Kind.GREEDY in traits else 0.0),
		0.0 if Traits.Kind.LONER in traits else 0.3 + (0.8 if Traits.Kind.SOCIABLE in traits else 0.0) + (0.5 if Traits.Kind.KIND in traits else 0.0),
		(1.0 - villager.ambition) * 0.5 + (1.2 if is_lazy else 0.0),
	]
	var total := 0.0
	for want in wants:
		total += want
	var pick := rng.randf() * total
	villager.dream = Dream.EASY
	for dream in wants.size():
		pick -= wants[dream]
		if pick < 0.0:
			villager.dream = dream
			break


static func speed_of(villager: Villager) -> float:
	return SPEED[villager.talent]


static func learning_of(villager: Villager, skill: int) -> float:
	return LEARNING[villager.talent] * (GIFT_LEARNING if skill == villager.gift else 1.0)


## 1 คือทำงานทุกครั้งที่ว่าง ต่ำกว่านั้นคือโอกาสที่จะลุกไปทำงาน
func drive_of(villager: Villager) -> float:
	if Heroes.is_hero(villager) or Traits.Kind.DILIGENT in villager.traits:
		return 1.0
	var drive := 1.0
	if Traits.Kind.LAZY in villager.traits:
		drive -= LAZY_COST
	if villager.dream == Dream.EASY:
		drive -= EASY_COST
	if villager.talent == 0 and villager.ambition < 0.35:
		drive -= DULL_COST
	if villager.mood < Memories.SAD:
		drive -= SAD_COST
	if villager.unpaid > 0:
		drive -= UNPAID_COST * (2.0 if villager.dream == Dream.RICH else 1.0)
	if wages:
		drive += Wages.DRIVE[wages.wage] * (2.0 if villager.dream == Dream.RICH else 1.0)
	if villager.shame >= SHAMED:
		drive += SHAME_PUSH
	if is_freelance and villager.dream != Dream.RICH:
		if villager.purse >= WELL_OFF:
			drive -= WELL_OFF_COST
		elif villager.purse <= BROKE:
			drive += BROKE_PUSH
	return clampf(drive, LOWEST_DRIVE, 1.0)


## ไม่มีแรงใจทำงานตอนนี้ หาที่นั่งเล่น คืน false ถ้าจะทำงานตามปกติ
func seek_idle(villager: Villager, hour: float) -> bool:
	if hour < IDLE_FROM or hour >= Simulation.EVENING or _everyone_is_needed() or (discipline and discipline.is_warned(villager)) or _luck(villager, 1) < drive_of(villager):
		return false
	var spot := _idle_spot(villager)
	if spot == Town.NOWHERE:
		return false
	villager.task = Villager.Task.LOAF
	villager.work_cell = spot
	villager.work_building = 0
	villager.work_left = lerpf(IDLE_SECONDS.x, IDLE_SECONDS.y, _luck(villager, 2))
	villager.rest_time = 0.0
	villager.walk_to(spot, _pathfinder)
	return true


## เย็นๆ คนที่อยากเป็นฮีโร่ไปซ้อมที่ลานฝึกหรือข้างบ้าน
func seek_practice(villager: Villager, hour: float) -> bool:
	if villager.dream != Dream.HERO or Heroes.is_hero(villager) or Traits.Kind.TIMID in villager.traits or villager.spirit >= Heroes.MAX_SPIRIT \
			or hour < PRACTICE_HOURS.x or hour >= PRACTICE_HOURS.y or _luck(villager, 3) >= PRACTICE_CHANCE:
		return false
	return _heroes.train_alone(villager)


## คนอยากเก่งหรืออยากมีเงินทำงานต่ออีกรอบก่อนไปนั่งกับเพื่อน
func works_late(villager: Villager, hour: float) -> bool:
	return hour >= Simulation.EVENING and hour < Simulation.FIRESIDE and villager.trade != -1 and villager.dream in [Dream.MASTER, Dream.RICH] \
		and _luck(villager, 4) < villager.ambition * LATE_CHANCE


## เรียกทุก tick เมื่อนั่งเล่นอยู่และไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	villager.idle += delta
	villager.work_left -= delta
	if villager.work_left <= 0.0:
		villager.drop_task()


## ตกเย็นเพื่อนบ้านคุยกันว่าใครทำใครไม่ทำ เรียกก่อนล้างยอดของวัน
func judge() -> void:
	var total := 0.0
	var count := 0
	for villager in _villagers:
		if not Heroes.is_hero(villager):
			total += villager.labor
			count += 1
	if count < 3 or total <= 0.0:
		return
	var usual := total / count
	if usual < BUSY_DAY:
		return
	for villager in _villagers:
		if Heroes.is_hero(villager) or villager.health < 0.95:
			continue
		if villager.idle >= TOO_IDLE and villager.labor < usual:
			_grumble(villager, usual)
		elif villager.shame > 0.0 and villager.labor >= usual * 0.8:
			if villager.shame >= SHAMED:
				_forgive(villager, usual)
			villager.shame = 0.0


## สิ่งที่คิดอยู่ตอนนี้ หนึ่งประโยค
func thought(villager: Villager) -> String:
	if fitness and villager.task != Villager.Task.LOAF and fitness.is_saving(villager):
		return "เก็บเงินซื้อ%s ขาดอีก %d เหรียญ" % [Fitness.GEAR_NAMES[villager.gear + 1], fitness.gear_price(villager) - fitness.spare_of(villager)]
	if villager.task == Villager.Task.LOAF:
		return "ขอนั่งเล่นก่อน คนอื่นทำกันอยู่แล้ว" if villager.shame < SHAMED else "รู้ว่าเพื่อนบ้านไม่พอใจ แต่ยังไม่อยากลุก"
	if villager.shame >= SHAMED:
		return "เพื่อนบ้านว่าแล้ว ต้องลุกไปช่วยงานบ้าง"
	if discipline and discipline.is_on_soup(villager):
		return "เงินหมดแล้ว ได้กินแค่ข้าวต้ม ต้องหางานทำ"
	if villager.unpaid > 0:
		return "ทำงานแล้วแต่เมืองยังไม่มีเงินจ่าย"
	if Heroes.is_hero(villager):
		return "จะดูแลทุกคนที่นี่ให้ปลอดภัย"
	if villager.is_master:
		return "ยังมีอะไรให้เรียนรู้อีกมาก"
	if villager.craze != -1:
		return Obsession.THOUGHTS[villager.craze]
	match villager.dream:
		Dream.HERO:
			var ready := Heroes.readiness(villager)
			return "อีกนิดเดียวก็เป็นฮีโร่ได้แล้ว" if ready >= 0.75 else "ซ้อมทุกเย็น วันหนึ่งต้องเป็นฮีโร่ให้ได้"
		Dream.MASTER:
			return "จะเป็น%sที่เก่งที่สุดในเมือง" % Jobs.TITLES[villager.trade] if villager.trade != -1 else "อยากใช้%sที่ถนัด รอเมืองเปิดงาน" % Skills.NAMES[villager.gift]
		Dream.RICH:
			return "มีเงินเก็บ %d เหรียญ อยากได้บ้านหลังงาม" % villager.purse if villager.purse > 0 else "ต้องเก็บเงินให้ได้บ้านหลังงาม"
		Dream.FRIENDS:
			return "มีเพื่อนดีๆ อยู่ด้วยก็พอแล้ว" if not _bonds.friends_of(villager).is_empty() else "อยากมีเพื่อนสนิทสักคน"
	return "อยู่สบายๆ แบบนี้ก็ดีแล้ว"


## วันแรกทุกคนตั้งใจ และตอนอดอยากหรือมีภัยไม่มีใครนั่งเฉย
func _everyone_is_needed() -> bool:
	return Simulation.day_at(_memories.now) <= 1 or not is_calm or _town.stock.food() < _villagers.size() * Needs.MEAL


## ม้านั่งใกล้ๆ ก่อน ไม่มีก็ใต้ต้นไม้หรือสนามหญ้าแถวนั้น
func _idle_spot(villager: Villager) -> Vector2i:
	var here := villager.cell()
	var best := Town.NOWHERE
	var nearest := SEAT_REACH
	for seat in _town.seats():
		var distance := villager.position.distance_to(seat)
		if distance < nearest and _is_free(villager, seat) and _pathfinder.is_reachable(here, seat):
			nearest = distance
			best = seat
	if best != Town.NOWHERE:
		return best
	var shade: Array[Vector2i] = []
	var open: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(here, Vector2i.ONE).grow(IDLE_REACH)):
		if not _pathfinder.is_walkable(cell) or _town.has_road(cell) or _town.check_cell(cell) != Town.BuildError.OK \
				or not _is_free(villager, cell) or not _pathfinder.is_reachable(here, cell):
			continue
		var has_tree := Town.NEIGHBORS.any(func(step: Vector2i) -> bool:
			return _town.world.in_bounds(cell + step) and _town.world.terrain_at(cell + step) == WorldMap.Terrain.FOREST)
		(shade if has_tree else open).append(cell)
	var spots := shade if shade else open
	return spots[int(_luck(villager, 5) * spots.size())] if spots else Town.NOWHERE


func _is_free(villager: Villager, cell: Vector2i) -> bool:
	return not _villagers.any(func(other: Villager) -> bool:
		return other != villager and other.work_cell == cell and (other.task == Villager.Task.LOAF or other.task in Leisure.TASKS))


## คนที่ทำงานหนักและอยู่ใกล้เขาไม่พอใจ บ่อยเข้าก็ว่าต่อหน้า
func _grumble(idler: Villager, usual: float) -> void:
	var seen := _onlookers(idler, usual)
	if seen.is_empty():
		return
	for other in seen:
		var bother := 0.3 if Traits.Kind.KIND in other.traits else 1.5 if Traits.Kind.DILIGENT in other.traits else 1.0
		_memories.record(other, Memories.Kind.FED_IDLER, idler.name)
		_bonds.strain(other, idler, ANNOYED * bother)
	idler.shame += 1.0
	if idler.shame >= SHAMED:
		var by := seen[0]
		for other in seen:
			if _bonds.between(other, idler) < _bonds.between(by, idler):
				by = other
		_memories.record(idler, Memories.Kind.SCOLDED, by.name)
		scolded.emit(idler, by)


func _forgive(villager: Villager, usual: float) -> void:
	_memories.record(villager, Memories.Kind.TURNED_OVER)
	for other in _onlookers(villager, usual):
		_bonds.bring_closer(villager, other, FORGIVEN)
	reformed.emit(villager)


func _onlookers(villager: Villager, usual: float) -> Array[Villager]:
	var yard := _town.yard_of(villager.home)
	var found: Array[Villager] = _villagers.filter(func(other: Villager) -> bool:
		return other != villager and not Heroes.is_hero(other) and other.labor >= usual * 0.8 \
			and (other.home == villager.home or (yard != null and other.home in yard.homes) or (villager.trade != -1 and other.trade == villager.trade)))
	return found.slice(0, ONLOOKERS)


## เลขเสี่ยงโชค 0 ถึง 1 จากเวลาและหมายเลขคน ไม่ใช้ตัวสุ่มของเกม จึงไม่ต้องบันทึกเพิ่ม
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_memories.now, villager.id, salt)) % 10007) / 10007.0
