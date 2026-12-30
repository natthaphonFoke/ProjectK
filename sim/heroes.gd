class_name Heroes
extends RefCounted
## ฮีโร่เกิดได้สี่ทาง: ทำอาชีพเดิมวันแล้ววันเล่าจนเก่ง กล้าสู้ตอนภัยมา ลงทุนฝึกและดูแลตัวเองจนแข็งแรง หรือเป็นฮีโร่พเนจรที่ได้ยินชื่อเสียงของเมือง
## ยามสงบลาดตระเวน ฝึก และสอนชาวบ้าน เลือกเองจากคะแนนและนิสัย

## ชาวบ้านกลายเป็นฮีโร่
signal risen(villager: Villager)
signal leveled(villager: Villager)
## ใช้ความสามารถที่จุดนี้ ถ้าเป็นการรักษาคือที่ตัวเอง
signal used_skill(villager: Villager, at: Vector2)
signal posts_changed

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { AXEMAN, GUARDIAN, SWORDSMAN, RANGER, MAGE, HEALER, REAPER, HAMMER }

const NAMES: Array[String] = ["นักรบขวาน", "ผู้พิทักษ์", "นักดาบ", "นักธนู", "จอมเวท", "ผู้รักษา", "นักรบเคียว", "นักรบค้อน"]
const SKILL_NAMES: Array[String] = ["กวาดขวาน", "ท้าประจัญ", "แทงทะลวง", "ยิงเจาะ", "ลูกไฟ", "แสงรักษา", "เกี่ยวพายุ", "ทุบสะเทือน"]
const HINTS: Array[String] = [
	"กวาดขวานโดนศัตรูรอบตัวทุกตัว", "ดึงศัตรูมาหาตัวเองและทนกว่าใคร", "แทงทะลวงแรงเป็นพิเศษเป็นระยะ",
	"ยิงไกลและแม่น", "ลูกไฟระเบิดใส่ศัตรูเป็นกลุ่ม", "รักษาคนเจ็บรอบตัวระหว่างสู้ และดูแลคนป่วยให้หายเร็ว",
	"เกี่ยวศัตรูที่ยืนเรียงกันข้างหน้า แล้วฟื้นแรงจากที่เกี่ยวได้", "ทุบพื้นจนศัตรูรอบๆ ยืนไม่อยู่ชั่วขณะ",
]
## ฮีโร่ที่เกิดจากทักษะของชาวบ้าน จอมเวทมาจากฮีโร่พเนจรเท่านั้น
const FROM_SKILL: Dictionary[int, Kind] = {
	Skills.Kind.AXE: Kind.AXEMAN, Skills.Kind.PICK: Kind.GUARDIAN, Skills.Kind.SICKLE: Kind.SWORDSMAN, Skills.Kind.BOW: Kind.RANGER,
	Skills.Kind.CRAFT: Kind.HEALER}
## ฮีโร่ที่เกิดจากงานประจำ อาวุธคือเครื่องมือที่ใช้ทุกวัน
const FROM_TRADE: Dictionary[int, Kind] = {
	Goods.Kind.WOOD: Kind.AXEMAN, Goods.Kind.STONE: Kind.GUARDIAN, Goods.Kind.ORE: Kind.GUARDIAN, Goods.Kind.MEAT: Kind.RANGER, Goods.Kind.FISH: Kind.REAPER, Goods.Kind.FRUIT: Kind.REAPER, Goods.Kind.PELT: Kind.RANGER,
	Goods.Kind.CROPS: Kind.REAPER, Goods.Kind.WOOL: Kind.REAPER, Goods.Kind.TOOLS: Kind.HAMMER,
	Goods.Kind.BREAD: Kind.HEALER, Goods.Kind.ALE: Kind.HEALER, Goods.Kind.CLOTH: Kind.HEALER}
const DAMAGE: Array[float] = [0.20, 0.14, 0.18, 0.16, 0.15, 0.09, 0.17, 0.22]
## โดนโจมตีแล้วเจ็บเหลือเท่าใด
const TOUGH: Array[float] = [0.70, 0.40, 0.60, 0.75, 0.85, 0.80, 0.68, 0.55]
const REACH: Array[float] = [1.5, 1.5, 1.5, 6.5, 6.0, 5.0, 1.8, 1.5]
## วินาทีระหว่างใช้ความสามารถ
const SKILL_TIME: Array[float] = [7.0, 6.0, 5.0, 6.0, 7.0, 6.0, 6.0, 8.0]
const SWEEP := 2.2
const TAUNT := 6.0
const PIERCE := 2.6
const AIMED := 2.2
const BLAST := 2.3
const BLAST_POWER := 1.5
const HEAL_RANGE := 6.0
const HEAL := 0.18
## เคียวเกี่ยวได้ไกลเท่านี้ข้างหน้า และฟื้นแรงต่อศัตรูหนึ่งตัวที่โดน
const REAP := 2.8
const REAP_HEAL := 0.05
## ค้อนทำให้ศัตรูในระยะนี้ยืนไม่อยู่กี่วินาที
const QUAKE := 2.4
const DAZE := 2.2
## ผู้รักษาอยู่ในเมืองแล้วคนที่นอนพักหายเร็วขึ้นเท่านี้
const CARE := 1.6
const MAX_LEVEL := 10
const LEVEL_POWER := 0.10
## ประสบการณ์ที่ใช้ขึ้นระดับถัดไปคูณด้วยระดับปัจจุบัน
const LEVEL_COST := 10.0
const FIGHT_VALOR := 0.35
const FELL_VALOR := 4.0
const SAVE_VALOR := 4.0
const TRAIN_VALOR := 0.03
## ฝึกอย่างเดียวได้ถึงระดับนี้ สูงกว่านี้ต้องสู้จริง
const TRAIN_LEVEL := 4
## ชำนาญเท่านี้และผ่านเรื่องมาพอ จึงจุดประกาย
const SPARK_LEVEL := 4
const SPARK_DEEDS := 3.0
## ทำงานประจำเดิมจนถึงระดับนี้ และต่อเนื่องกี่วัน จึงเป็นฮีโร่ของอาชีพนั้น คนที่ซ้อมเองใช้ระดับน้อยลง
const WORK_LEVEL := 6
const WORK_DAYS := 6
const WORK_AMBITION := 0.55
## ทุกคนที่กล้าสู้ถึงเท่านี้เป็นฮีโร่ได้ แม้ไม่ชำนาญอะไรเลย
const COURAGE_DEEDS := 5.0
## ลงทุนกับตัวเอง: แรง ไว อึด รวมกันถึงเท่านี้ และคุณภาพชีวิตดีถึงเท่านี้ จึงเป็นฮีโร่ สายมาจากอย่างที่ฝึกมากสุด
const INVEST_STATS := 6.0
const INVEST_LIFE := 0.55
const FROM_STAT: Array[Kind] = [Kind.SWORDSMAN, Kind.RANGER, Kind.GUARDIAN]
## ซ้อมเองหนึ่งวินาทีได้แรงบันดาลใจเท่านี้
const TRAIN_SPIRIT := 0.006
const PEOPLE_PER_HERO := 14.0
## ปราสาทรับฮีโร่ได้เพิ่ม
const CASTLE_HEROES := 2
const TASKS: Array[Villager.Task] = [Villager.Task.PATROL, Villager.Task.GO_TO_TRAIN, Villager.Task.TRAIN, Villager.Task.TEACH, Villager.Task.LEARN]
const TRAIN_SECONDS := Vector2(18.0, 32.0)
const PATROL_LEGS := 5
const PATROL_PACE := 0.7
const POST_RANGE := 9.0
const MAX_POSTS := 4
## ลาดตระเวนไกลถึงไหนเมื่อไม่มีธงเฝ้าย่าน
const PATROL_RANGE := 16.0
## สอนหนึ่งครั้งได้เท่ากับทำงานกี่รอบ และทำให้พร้อมเป็นฮีโร่ขึ้นเท่าใด
const LESSON_ROUNDS := 3
const LESSON_SPIRIT := 0.4
const MAX_SPIRIT := 1.2
const MAX_STUDENTS := 3
## ลานฝึกไกลกว่านี้ก็ซ้อมข้างบ้าน
const ALONE_REACH := 26.0
## ฮีโร่พเนจรมาหนึ่งคนต่อการชนะภัยเท่านี้ครั้ง ฮีโร่ส่วนใหญ่จึงยังเป็นชาวบ้านของเมือง
const FAME_NEEDED := 2
const WANDERER_CHANCE := 0.3

## ธงเฝ้าย่านที่ผู้เล่นปัก
var posts: Array[Vector2i] = []
## จำนวนครั้งที่เมืองไล่ภัยไปได้
var fame := 0
## ฮีโร่พเนจรที่เคยมาอยู่แล้ว
var settled := 0
## ชาวเมืองทุกคนรวมคนที่เดินทางอยู่ ตั้งโดย Simulation
var everyone: Callable
## ค่าฝึก ตั้งโดย Simulation
var fitness: Fitness
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories
var _bonds: Bonds


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator, memories: Memories, bonds: Bonds) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_memories = memories
	_bonds = bonds


static func is_hero(villager: Villager) -> bool:
	return villager.hero != -1


static func level_of(villager: Villager) -> int:
	var level := 1
	var left := villager.valor
	while level < MAX_LEVEL and left >= LEVEL_COST * level:
		left -= LEVEL_COST * level
		level += 1
	return level


static func power_of(villager: Villager) -> float:
	return 1.0 + LEVEL_POWER * (level_of(villager) - 1)


static func damage_of(villager: Villager) -> float:
	return DAMAGE[villager.hero] * power_of(villager) * (0.7 + 0.3 * villager.pace()) * strike_of(villager)


## แรงและอาวุธที่ลงทุนไว้ทำให้ตีแรงขึ้นกี่เท่า ใช้กับชาวบ้านด้วย
static func strike_of(villager: Villager) -> float:
	return (1.0 + Fitness.DAMAGE * villager.stat(Fitness.Stat.STRENGTH)) * Fitness.GEAR_DAMAGE[villager.gear]


## ดาเมจที่รับจริงหลังหักความทนของฮีโร่ เกราะ ความอึด และการหลบ
static func soften(villager: Villager, damage: float) -> float:
	damage *= Fitness.resist_of(villager)
	return damage * TOUGH[villager.hero] / (1.0 + 0.04 * (level_of(villager) - 1)) if is_hero(villager) else damage


func count() -> int:
	return everyone.call().filter(is_hero).size()


func limit() -> int:
	return 1 + int(everyone.call().size() / PEOPLE_PER_HERO) + (CASTLE_HEROES if _town.count_of(BuildingTypes.CASTLE) > 0 else 0)


## ความพร้อมของคนธรรมดาที่จะเป็นฮีโร่ 1 คือพร้อมแล้ว ใช้ทางที่ใกล้ที่สุด
static func readiness(villager: Villager) -> float:
	return maxf(maxf(by_deeds(villager), by_work(villager)), by_investment(villager))


## ทางของความกล้า: คนชำนาญใช้วีรกรรมน้อยกว่าคนที่ไม่ชำนาญอะไร คนขี้กลัวไม่เลือกทางนี้
static func by_deeds(villager: Villager) -> float:
	if Traits.Kind.TIMID in villager.traits:
		return 0.0
	var skill := villager.best_skill()
	var fought: float = villager.deeds.get(Battle.Deed.FELLED, 0) + 1.5 * villager.deeds.get(Battle.Deed.SAVED, 0) \
		+ 0.5 * villager.deeds.get(Battle.Deed.FOUGHT, 0)
	var skilled := minf(villager.skill_level(skill as Skills.Kind) / float(SPARK_LEVEL), 1.0) if skill != -1 else 0.0
	return maxf(skilled * minf((fought + villager.spirit) / SPARK_DEEDS, 1.0), minf(fought / COURAGE_DEEDS, 1.0))


## ทางของงาน: อาชีพเดิมวันแล้ววันเล่า เฉพาะคนที่ฝันหรือทะเยอทะยานพอ
static func by_work(villager: Villager) -> float:
	if villager.trade == -1 or Traits.Kind.TIMID in villager.traits \
			or (villager.dream not in [Minds.Dream.HERO, Minds.Dream.MASTER] and villager.ambition < WORK_AMBITION):
		return 0.0
	var need := WORK_LEVEL - int(villager.spirit)
	var level := minf(villager.skill_level(Skills.FOR_GOODS[villager.trade]) / float(need), 1.0)
	return (level + minf(villager.trade_days / float(WORK_DAYS), 1.0)) / 2.0


## ทางของการลงทุน: จ่ายค่าฝึก กินดี ใช้ยา และอยู่ดี ไม่ต้องเคยสู้หรือทำงานเดิมมานาน
static func by_investment(villager: Villager) -> float:
	var body := minf((villager.strength + villager.agility + villager.vigor) / INVEST_STATS, 1.0)
	return body * (0.5 + 0.5 * minf(villager.life / INVEST_LIFE, 1.0))


## พร้อมแล้วหลายคนแต่ที่ว่างมีน้อย คนที่ทำมามากที่สุดได้ก่อน
static func by_merit(people: Array[Villager]) -> Array[Villager]:
	var merit := func(who: Villager) -> float:
		return by_deeds(who) + by_work(who) + by_investment(who) + (who.strength + who.agility + who.vigor) / (Fitness.MOST * 3.0)
	var found := people.filter(func(who: Villager) -> bool: return not is_hero(who) and readiness(who) >= 1.0)
	found.sort_custom(func(a: Villager, b: Villager) -> bool:
		var first: float = merit.call(a)
		var second: float = merit.call(b)
		return first > second if first != second else a.id < b.id)
	return found


## สายฮีโร่ของคนนี้: เครื่องมือของงานประจำ ไม่มีก็ทักษะที่เก่ง ไม่เก่งอะไรเลยก็หยิบดาบ
static func kind_for(villager: Villager) -> Kind:
	if by_investment(villager) >= 1.0 and by_deeds(villager) < 1.0 and by_work(villager) < 1.0:
		var best := Fitness.Stat.STRENGTH
		for stat: Fitness.Stat in Fitness.Stat.values():
			if villager.trained(stat) > villager.trained(best):
				best = stat
		return FROM_STAT[best]
	if villager.trade != -1:
		return FROM_TRADE[villager.trade]
	var skill := villager.best_skill()
	return FROM_SKILL[skill] if skill != -1 and villager.skill_level(skill as Skills.Kind) >= SPARK_LEVEL else Kind.SWORDSMAN


## เรียกหลังล้มศัตรู ช่วยชีวิตใคร หรือหมดวันทำงาน คืน true ถ้าเหตุการณ์นี้จุดประกาย
func spark(villager: Villager) -> bool:
	if is_hero(villager) or readiness(villager) < 1.0 or count() >= limit():
		return false
	rise(villager, kind_for(villager))
	return true


## ชาวบ้านคนนี้กลายเป็นฮีโร่ ทุกคนรับรู้
func rise(villager: Villager, kind: Kind) -> void:
	raise(villager, kind)
	villager.trade = -1
	_memories.record(villager, Memories.Kind.BECAME_HERO, NAMES[villager.hero])
	for friend in _bonds.friends_of(villager):
		_memories.record(friend, Memories.Kind.PROUD_OF, villager.name)
	risen.emit(villager)


func raise(villager: Villager, kind: Kind) -> void:
	villager.hero = kind
	villager.skill_wait = 0.0


func gain(villager: Villager, valor: float) -> void:
	if not is_hero(villager):
		return
	var before := level_of(villager)
	villager.valor += valor
	if level_of(villager) > before:
		leveled.emit(villager)


## ปักหรือถอนธงเฝ้าย่าน ใกล้ธงเดิมคือถอนออก คืน false ถ้าปักไม่ได้
func toggle_post(cell: Vector2i) -> bool:
	for post in posts:
		if post.distance_to(cell) <= 2.0:
			posts.erase(post)
			posts_changed.emit()
			return true
	if posts.size() >= MAX_POSTS or not _pathfinder.is_walkable(cell):
		return false
	posts.append(cell)
	posts_changed.emit()
	return true


## เลือกกิจกรรมยามสงบ คืน false ถ้าอยากทำงานเดิมหรือพักตามปกติ
func seek(villager: Villager, hour: float) -> bool:
	if not is_hero(villager) or villager.health < Battle.HEALED or hour >= Simulation.EVENING or hour < Rest.WAKE_TIME:
		return false
	var traits := villager.traits
	var yard := _yard_for(villager)
	var patrol := 1.0 * (1.3 if Battle.is_brave(villager) else 1.0) * (1.4 if posts else 1.0)
	var train := 0.0
	var teach := 0.0
	if yard:
		train = 0.8 * (1.5 if Traits.Kind.DILIGENT in traits else 0.5 if Traits.Kind.LAZY in traits else 1.0) \
			* (1.0 if level_of(villager) < TRAIN_LEVEL else 0.35)
		teach = 0.6 * (1.6 if Traits.Kind.KIND in traits or Traits.Kind.SOCIABLE in traits else 0.4 if Traits.Kind.LONER in traits else 1.0)
	var work := 0.35 * (1.6 if Traits.Kind.DILIGENT in traits else 1.0)
	var roll := _rng.randf() * (patrol + train + teach + work)
	if roll < patrol:
		return _start_patrol(villager)
	if roll < patrol + train + teach:
		return _go_to_yard(villager, yard, Villager.Task.TRAIN if roll < patrol + train else Villager.Task.TEACH)
	return false


## ชาวบ้านว่างไปเรียนกับฮีโร่ที่กำลังสอนอยู่ คืน false ถ้าไม่มีใครสอนหรือที่เต็ม
func seek_lesson(villager: Villager) -> bool:
	if is_hero(villager) or Traits.Kind.TIMID in villager.traits or villager.spirit >= MAX_SPIRIT:
		return false
	for teacher in _villagers:
		if teacher.task != Villager.Task.TEACH or teacher.work_left < 8.0:
			continue
		var students := _villagers.filter(func(other: Villager) -> bool: return other.partner == teacher.id and other.task in TASKS)
		if students.size() < MAX_STUDENTS and teacher.position.distance_to(villager.position) < 18.0:
			var yard: Building = _town.buildings.get(teacher.work_building)
			if yard and _go_to_yard(villager, yard, Villager.Task.LEARN):
				villager.partner = teacher.id
				return true
	return false


## คนธรรมดาที่อยากเป็นฮีโร่ซ้อมเองที่ลานฝึก ไม่มีลานก็ข้างบ้านตัวเอง
func train_alone(villager: Villager) -> bool:
	var place := _yard_for(villager)
	if place == null or place.middle().distance_to(villager.position) > ALONE_REACH:
		place = _town.buildings.get(villager.home)
	return place != null and _go_to_yard(villager, place, Villager.Task.TRAIN)


## ไปฝึกที่ลานฝึกเท่านั้น คืน false ถ้าไม่มีลานหรือที่เต็ม
func go_train(villager: Villager) -> bool:
	var yard := _yard_for(villager)
	return yard != null and _go_to_yard(villager, yard, Villager.Task.TRAIN)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	match villager.task:
		Villager.Task.PATROL:
			_patrol(villager, delta)
		Villager.Task.GO_TO_TRAIN:
			if villager.cell() != villager.work_cell or not _town.buildings.has(villager.work_building):
				villager.drop_task()
				return
			villager.task = villager.next_task as Villager.Task
			villager.work_left = _rng.randf_range(TRAIN_SECONDS.x, TRAIN_SECONDS.y)
			if villager.course != -1:
				fitness.begin_course(villager)
		Villager.Task.TRAIN, Villager.Task.TEACH, Villager.Task.LEARN:
			_practice(villager, delta)


## เรียกเมื่อเมืองเปลี่ยน
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in TASKS and villager.task != Villager.Task.PATROL and not _town.buildings.has(villager.work_building):
			villager.drop_task()
	var before := posts.size()
	posts.assign(posts.filter(func(post: Vector2i) -> bool: return _pathfinder.is_walkable(post)))
	if posts.size() != before:
		posts_changed.emit()


func to_data() -> Dictionary:
	return {"posts": posts.duplicate(), "fame": fame, "settled": settled}


func load_data(data: Dictionary) -> void:
	posts.assign(data.get("posts", []))
	fame = data.get("fame", 0)
	settled = data.get("settled", 0)


## ฮีโร่พเนจรที่อยากมาอยู่ -1 ถ้ายังไม่มีใครสนใจเมืองนี้
func wanderer() -> int:
	if fame < FAME_NEEDED * (settled + 1) or count() >= limit() or _rng.randf() >= WANDERER_CHANCE:
		return -1
	# อาชีพที่เมืองยังไม่มีมาก่อน
	var missing: Array[int] = []
	for kind: int in Kind.values():
		if not everyone.call().any(func(v: Villager) -> bool: return v.hero == kind):
			missing.append(kind)
	return missing[_rng.randi_range(0, missing.size() - 1)] if missing else _rng.randi_range(0, Kind.size() - 1)


func _start_patrol(villager: Villager) -> bool:
	villager.task = Villager.Task.PATROL
	villager.work_left = PATROL_LEGS
	villager.rest_time = 0.0
	villager.work_cell = _least_watched(villager)
	return true


## ธงเฝ้าย่านที่มีฮีโร่ดูแลน้อยที่สุด ไม่มีธงใช้ศาลากลาง
func _least_watched(villager: Villager) -> Vector2i:
	var best := _town.world.heart
	var fewest := INF
	for post in posts:
		var guards := _villagers.filter(func(other: Villager) -> bool:
			return other != villager and other.task == Villager.Task.PATROL and other.work_cell == post).size()
		var score := guards * 100.0 + villager.position.distance_to(post)
		if score < fewest:
			fewest = score
			best = post
	return best


func _patrol(villager: Villager, delta: float) -> void:
	villager.rest_time -= delta
	if villager.rest_time > 0.0:
		return
	villager.work_left -= 1.0
	if villager.work_left < 0.0:
		villager.drop_task()
		return
	villager.rest_time = _rng.randf_range(1.0, 3.5)
	var reach := POST_RANGE if villager.work_cell in posts else PATROL_RANGE
	for attempt in 6:
		var spot := villager.work_cell + Vector2i((Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(reach * 0.5, reach)).round())
		if _pathfinder.is_reachable(villager.cell(), spot):
			villager.walk_to(spot, _pathfinder)
			return


func _practice(villager: Villager, delta: float) -> void:
	villager.work_left -= delta
	if villager.task == Villager.Task.TRAIN and not is_hero(villager):
		villager.spirit = minf(villager.spirit + TRAIN_SPIRIT * delta, MAX_SPIRIT)
	elif villager.task == Villager.Task.TRAIN and level_of(villager) < TRAIN_LEVEL:
		gain(villager, TRAIN_VALOR * delta * Traits.factor(villager.traits, Traits.WORK_SPEED))
	if villager.task == Villager.Task.LEARN and not _villagers.any(func(other: Villager) -> bool:
			return other.id == villager.partner and other.task == Villager.Task.TEACH):
		villager.work_left = minf(villager.work_left, 0.0)
	if villager.work_left > 0.0:
		return
	if villager.course != -1:
		fitness.finish_course(villager)
	if villager.task == Villager.Task.LEARN:
		var teacher: Array[Villager] = _villagers.filter(func(other: Villager) -> bool: return other.id == villager.partner)
		var skill := villager.best_skill()
		if skill != -1:
			villager.practice[skill] += LESSON_ROUNDS
		villager.spirit = minf(villager.spirit + LESSON_SPIRIT, MAX_SPIRIT)
		if teacher:
			_memories.record(villager, Memories.Kind.TAUGHT_BY, teacher[0].name)
			_bonds.bring_closer(villager, teacher[0], 0.06)
	villager.drop_task()


func _go_to_yard(villager: Villager, yard: Building, task: Villager.Task) -> bool:
	var best := Town.NOWHERE
	var nearest := INF
	for cell in Town.adjacent_cells(yard):
		if not _pathfinder.is_reachable(villager.cell(), cell) or _villagers.any(func(other: Villager) -> bool:
				return other != villager and other.task in TASKS and other.work_cell == cell):
			continue
		var distance := villager.position.distance_squared_to(cell)
		if distance < nearest:
			nearest = distance
			best = cell
	if best == Town.NOWHERE:
		return false
	villager.task = Villager.Task.GO_TO_TRAIN
	villager.next_task = task
	villager.course = -1
	villager.work_building = yard.id
	villager.work_cell = best
	villager.rest_time = 0.0
	villager.walk_to(best, _pathfinder)
	return true


func _yard_for(villager: Villager) -> Building:
	var best: Building = null
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.TRAINING_YARD and building.connected and (best == null
				or villager.position.distance_squared_to(building.origin) < villager.position.distance_squared_to(best.origin)):
			best = building
	return best
