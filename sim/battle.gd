class_name Battle
extends RefCounted
## ชาวบ้านเจอภัย: คนกล้าสู้เอง คนขี้กลัวหนีเข้าบ้าน ล้มแล้วยังช่วยทัน ผู้เล่นสั่งด้วยธงหนึ่งผืน

signal flag_changed
signal struck(villager: Villager, enemy: Foe, is_hit: bool)
## แรงที่ลงจริงในแต่ละครั้ง ใช้แสดงตัวเลขในหน้าต่างดูฉากสู้
signal hurt(villager: Villager, enemy: Foe, power: float)
signal wounded(villager: Villager, enemy: Foe, power: float)
## หอยามยิงธนู
signal tower_shot(tower: Building, enemy: Foe, is_hit: bool)
## ล้มบาดเจ็บสาหัส ต้องมีคนไปช่วยก่อนหมดเวลา
signal fell(villager: Villager)
signal saved(villager: Villager, helper: Villager)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Order { NONE, DEFEND, ATTACK, RETREAT }
enum Deed { FOUGHT, FELLED, SAVED, CHAMPION, DUEL_WON }

const TASKS: Array[Villager.Task] = [Villager.Task.FIGHT, Villager.Task.MUSTER, Villager.Task.FLEE, Villager.Task.HIDE,
	Villager.Task.DOWN, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY, Villager.Task.RECOVER]
## งานที่ยังเปลี่ยนใจตามเหตุการณ์ได้
const LOOSE: Array[Villager.Task] = [Villager.Task.FIGHT, Villager.Task.MUSTER, Villager.Task.FLEE, Villager.Task.HIDE]
const DAMAGE: Dictionary[int, float] = {-1: 0.05, Skills.Kind.AXE: 0.11, Skills.Kind.PICK: 0.10, Skills.Kind.SICKLE: 0.07, Skills.Kind.BOW: 0.09, Skills.Kind.CRAFT: 0.06}
const LEVEL_BONUS := 0.12
const STRIKE_TIME := 1.2
const HIT_CHANCE := 0.85
const REACH := 1.5
const BOW_REACH := 5.0
## สายตาตอนกลางวัน กลางคืน และของยามที่ถือโคม
const SIGHT := 8.0
const NIGHT_SIGHT := 4.5
const GUARD_SIGHT := 10.0
## ยามที่ฝึกจากหอพิทักษ์เห็นไกลขึ้นอีก
const HALL_SIGHT := 3.0
## หอยามเห็นไกลเท่ากันทั้งกลางวันและกลางคืน และยิงถึงเท่านี้
const TOWER_SIGHT := 17.0
const TOWER_REACH := 9.0
const TOWER_DAMAGE := 0.16
const TOWER_TIME := 2.2
## หัวขโมยย่องมา คนทั่วไปเห็นได้ใกล้กว่าปกติ
const SNEAK := 0.6
const DANGER := 7.0
const BOLD_RANGE := 15.0
## ฮีโร่ได้ข่าวแล้วไปทุกที่ในเมือง
const HERO_RANGE := 45.0
const SAFE := 11.0
const FIT := 0.5
const GIVE_UP := 0.35
const BRAVE_GIVE_UP := 0.2
const BOLD_LEVEL := 4
## คนที่ธงเรียกมา สัดส่วนของหมู่บ้านและอย่างน้อยกี่คน
const MILITIA_SHARE := 0.4
const MILITIA_MIN := 3
const DEFEND_RANGE := 10.0
const ATTACK_RANGE := 15.0
## อยู่ที่ธงแต่มีภัยมาใกล้ตัวเท่านี้ก็สู้
const SELF_DEFENSE := 4.5
## ธงเก็บเองเมื่อไม่มีภัยนานเท่านี้ (วินาที)
const FLAG_REST := 60.0
## ล้มแล้วรอความช่วยเหลือได้กี่วินาที
const RESCUE_TIME := 90.0
## ระดับท้าทายมีเวลาช่วยน้อยกว่า
const HARD_RESCUE_TIME := 20.0
const CARRY_PACE := 0.6
const RUN := 1.35
const SAVED_HEALTH := 0.15
const HEALED := 0.9
## วินาทีจากศูนย์จนหายดี: มีคนดูแลบนเตียง นอนหลับ และเดินไปมา
const HEAL_IN_BED := 450.0
const HEAL_ASLEEP := 500.0
const HEAL_AWAKE := 1200.0
const RESCUE_BOND := 0.4
const THINK_TICKS := 5

var sagas: Sagas
var raids: Raids
var walls: Ramparts
var order := Order.NONE
var flag := Town.NOWHERE
## คนที่ผู้เล่นเลือกเองให้ไปสู้ภัยที่บุกอยู่ (หมายเลข) เลิกเรียกเมื่อภัยหมด
var called: Dictionary[int, bool] = {}
var _flag_rest := 0.0
var _posts: Array[Vector2i] = []
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories
var _bonds: Bonds
var _rest: Rest
var heroes: Heroes
var fitness: Fitness
var potions: Potions
var guild: Guild


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator, memories: Memories,
		bonds: Bonds, rest: Rest) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_memories = memories
	_bonds = bonds
	_rest = rest


## ปักธงใหม่แทนธงเดิม คืน false ถ้าไม่มีทางเดินไปที่นั่น
func place_flag(kind: Order, cell: Vector2i) -> bool:
	if not _town.world.in_bounds(cell):
		return false
	flag = _pathfinder.nearest_walkable(cell)[0]
	order = kind
	_flag_rest = FLAG_REST
	_posts.clear()
	flag_changed.emit()
	return true


func clear_flag() -> void:
	if order == Order.NONE:
		return
	order = Order.NONE
	flag = Town.NOWHERE
	flag_changed.emit()


## เรียกคนพวกนี้ไปสู้ผู้บุกรุกในเมืองทันที แม้ปกติไม่กล้าหรืออยู่ไกล
func call_up(people: Array[Villager]) -> void:
	for who in people:
		called[who.id] = true


func villager(id: int) -> Villager:
	for found in _villagers:
		if found.id == id:
			return found
	return null


## โจมตีได้: อยู่นอกบ้านและยังยืนไหว
static func is_target(who: Villager) -> bool:
	return not who.indoors and who.task != Villager.Task.DOWN and who.task != Villager.Task.RECOVER


static func is_dead(who: Villager) -> bool:
	return who.task == Villager.Task.DOWN and who.partner == 0 and who.down_time <= 0.0


static func is_brave(who: Villager) -> bool:
	return Traits.Kind.BRAVE in who.traits


static func damage_of(who: Villager) -> float:
	if Heroes.is_hero(who):
		return Heroes.damage_of(who)
	var skill := who.best_skill()
	var level := who.skill_level(skill as Skills.Kind) if skill != -1 else 0
	return DAMAGE[skill] * (1.0 + LEVEL_BONUS * level) * (0.7 + 0.3 * who.pace()) * Heroes.strike_of(who)


static func reach_of(who: Villager) -> float:
	if Heroes.is_hero(who):
		return Heroes.REACH[who.hero]
	return BOW_REACH if who.best_skill() == Skills.Kind.BOW else REACH


static func can_fight(who: Villager) -> bool:
	if Heroes.is_hero(who):
		return who.health >= FIT
	return Traits.Kind.TIMID not in who.traits and who.health >= FIT and who.hunger < 1.0


## เรียกทุก tick ก่อนชาวบ้านขยับ
func update(now: int, delta: float, hour: float) -> void:
	var has_foes := not raids.foes.is_empty()
	if not has_foes and not called.is_empty():
		called.clear()
	if order != Order.NONE:
		_flag_rest = FLAG_REST if has_foes else _flag_rest - delta
		if _flag_rest <= 0.0:
			clear_flag()
	var has_healer := _villagers.any(func(who: Villager) -> bool: return who.hero == Heroes.Kind.HEALER and is_target(who))
	var ward := fitness.ward_pace() if fitness else 1.0
	for who in _villagers:
		if who.skill_wait > 0.0:
			who.skill_wait -= delta
		if who.health < 1.0 and who.task != Villager.Task.DOWN and who.task != Villager.Task.FIGHT:
			var time := HEAL_IN_BED if who.task == Villager.Task.RECOVER else HEAL_ASLEEP if who.task == Villager.Task.SLEEP else HEAL_AWAKE
			var care := ward * (Heroes.CARE if has_healer else 1.0) if who.task == Villager.Task.RECOVER else 1.0
			who.health = minf(who.health + delta * care * (1.0 + Fitness.MENDING * who.stat(Fitness.Stat.VIGOR)) / time, 1.0)
		if who.task == Villager.Task.FIGHT:
			_strike(who, delta)
	if has_foes:
		_shoot_from_towers(delta)
	if now % THINK_TICKS == 0:
		if has_foes:
			_look_out(Rest.is_late(hour))
		_give_orders()
		_send_help()


## เรียกทุก tick เมื่อมีงานใน TASKS และไม่ได้กำลังเดิน
func advance(who: Villager, delta: float) -> void:
	match who.task:
		Villager.Task.FLEE:
			who.task = Villager.Task.HIDE
			who.indoors = who.cell() in Town.adjacent_cells(_town.buildings[who.home])
		Villager.Task.DOWN:
			_wait_for_help(who, delta)
		Villager.Task.GO_TO_RESCUE:
			_reach_wounded(who)
		Villager.Task.CARRY:
			_bring_home(who)
		Villager.Task.RECOVER:
			_recover(who)


## คนที่กำลังหามหรือกำลังไปช่วยคนเจ็บ คนที่หามอยู่มาก่อน
func helpers() -> Array[Villager]:
	var found: Array[Villager] = []
	for task: Villager.Task in [Villager.Task.CARRY, Villager.Task.GO_TO_RESCUE]:
		for who in _villagers:
			if who.task == task and villager(who.partner):
				found.append(who)
	return found


## คนที่ล้มรอความช่วยเหลือได้กี่วินาที
func rescue_time() -> float:
	return HARD_RESCUE_TIME if raids.level == Raids.Level.HARD else RESCUE_TIME


## คนที่ถูกหามขยับตามคนหามแม้ไม่ได้เดินเอง
func _wait_for_help(who: Villager, delta: float) -> void:
	var helper := villager(who.partner) if who.partner else null
	if helper and helper.task == Villager.Task.CARRY and helper.partner == who.id:
		who.position = helper.position
		return
	who.partner = 0
	who.down_time -= delta


func _reach_wounded(who: Villager) -> void:
	var wounded := villager(who.partner)
	if wounded == null or wounded.task != Villager.Task.DOWN or wounded.partner:
		who.partner = 0
		who.drop_task()
		return
	if who.position.distance_to(wounded.position) > REACH:
		if not who.walk_to(wounded.cell(), _pathfinder) or not who.is_walking():
			who.partner = 0
			who.drop_task()
		return
	carry_home(who, wounded)


## หามคนเจ็บที่อยู่ตรงนี้กลับบ้าน
func carry_home(who: Villager, wounded: Villager) -> void:
	who.task = Villager.Task.CARRY
	who.partner = wounded.id
	wounded.partner = who.id
	wounded.position = who.position
	var door := _rest.door_of(wounded)
	who.work_cell = who.cell() if door == Town.NOWHERE else door
	who.walk_to(who.work_cell, _pathfinder)


func _bring_home(who: Villager) -> void:
	var wounded := villager(who.partner)
	if wounded == null or wounded.partner != who.id:
		who.partner = 0
		who.drop_task()
		return
	if who.cell() != who.work_cell and who.walk_to(who.work_cell, _pathfinder) and who.is_walking():
		return
	wounded.position = who.position
	wounded.previous_position = who.position
	wounded.partner = 0
	wounded.health = SAVED_HEALTH
	wounded.task = Villager.Task.RECOVER
	wounded.indoors = who.cell() in Town.adjacent_cells(_town.buildings[wounded.home])
	who.partner = 0
	who.deeds[Deed.SAVED] = who.deeds.get(Deed.SAVED, 0) + 1
	who.drop_task()
	_memories.record(wounded, Memories.Kind.RESCUED, who.name)
	_memories.record(who, Memories.Kind.SAVED_LIFE, wounded.name)
	_bonds.bring_closer(who, wounded, RESCUE_BOND)
	saved.emit(wounded, who)
	heroes.gain(who, Heroes.SAVE_VALOR)
	heroes.spark(who)


## คนในบ้านป้อนข้าวให้ จึงกินโดยไม่ต้องลุก
func _recover(who: Villager) -> void:
	who.tiredness = 0.0
	if who.hunger >= Needs.HUNGRY:
		for kind in Goods.FOODS:
			if _town.stock.amount(kind) >= Needs.MEAL:
				_town.stock.spend({kind: Needs.MEAL})
				who.hunger = 0.0
				who.starving_time = 0.0
				break
	if who.health >= HEALED:
		who.drop_task()


## เรียกโดย Raids เมื่อผู้บุกรุกโจมตีถูก
func wound(who: Villager, damage: float, enemy: Foe) -> void:
	var power := Heroes.soften(who, damage)
	who.health -= power
	wounded.emit(who, enemy, power)
	if sagas:
		sagas.took(who, damage)
	_memories.record(who, Memories.Kind.WOUNDED, Foe.NAMES[enemy.kind])
	if who.health > 0.0:
		if potions:
			potions.heal(who)
		if who.task not in TASKS:
			who.drop_task()
		return
	who.health = 0.0
	who.carried = 0
	who.partner = 0
	who.drop_task()
	who.task = Villager.Task.DOWN
	who.down_time = rescue_time()
	_memories.record(who, Memories.Kind.FELL, Foe.NAMES[enemy.kind])
	fell.emit(who)


## เมืองเปลี่ยน บ้านของคนเจ็บอาจถูกรื้อ เพื่อนบ้านย้ายไปที่ใหม่ให้
func map_changed() -> void:
	_posts.clear()
	for who in _villagers:
		if who.task in [Villager.Task.RECOVER, Villager.Task.HIDE] and who.indoors \
				and who.cell() not in Town.adjacent_cells(_town.buildings[who.home]):
			var door := _rest.door_of(who)
			if door != Town.NOWHERE:
				who.position = Vector2(door)
				who.previous_position = who.position


func to_data() -> Dictionary:
	return {"order": order, "flag": flag, "flag_rest": _flag_rest, "called": called.duplicate()}


func load_data(data: Dictionary) -> void:
	order = data.get("order", Order.NONE)
	flag = data.get("flag", Town.NOWHERE)
	_flag_rest = data.get("flag_rest", 0.0)
	called.assign(data.get("called", {}))


## ใครเห็นผู้บุกรุกบ้าง ยามเห็นไกลกว่าคนอื่นมากในตอนกลางคืน
func _look_out(is_night: bool) -> void:
	for enemy: Foe in raids.foes.duplicate():
		if enemy.spotted:
			continue
		if _towers().any(func(tower: Building) -> bool: return _top_of(tower).distance_to(enemy.position) <= TOWER_SIGHT) or walls and walls.sees(enemy.position):
			raids.notice(enemy)
			continue
		for who in _villagers:
			if who.indoors or who.task in [Villager.Task.SLEEP, Villager.Task.DOWN]:
				continue
			var sight := NIGHT_SIGHT if is_night else SIGHT
			if who.task == Villager.Task.WATCH or who.task == Villager.Task.PATROL:
				sight = GUARD_SIGHT + (HALL_SIGHT if who.post == BuildingTypes.GUARD_HALL else 0.0)
			elif enemy.kind == Foe.Kind.THIEF:
				sight *= SNEAK
			if who.position.distance_to(enemy.position) <= sight:
				raids.notice(enemy)
				break


func _give_orders() -> void:
	var seen: Array[Foe] = raids.foes.filter(func(enemy: Foe) -> bool: return enemy.spotted)
	if seen.is_empty() and order == Order.NONE:
		for who in _villagers:
			if who.task in LOOSE:
				who.target = 0
				who.drop_task()
		return
	var attackers: Dictionary[int, int] = {}
	for who in _villagers:
		if who.task == Villager.Task.FIGHT:
			attackers[who.target] = attackers.get(who.target, 0) + 1
	var militia := _militia()
	for who in _villagers:
		if who.task in [Villager.Task.DOWN, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY, Villager.Task.RECOVER, Villager.Task.LEAVE, Villager.Task.SET_OUT]:
			continue
		var post := militia.find(who)
		if post != -1:
			var limit := DEFEND_RANGE if order == Order.DEFEND else ATTACK_RANGE
			var enemy := _choose(who, seen.filter(func(f: Foe) -> bool:
				return f.position.distance_to(flag) <= limit or f.position.distance_to(who.position) <= SELF_DEFENSE), attackers, INF)
			if enemy:
				_fight(who, enemy)
			else:
				_muster(who, post)
			continue
		if who.task == Villager.Task.MUSTER:
			who.drop_task()
		_choose_alone(who, seen, attackers)


## คนที่ธงไม่ได้เรียก ตัดสินใจเองจากระยะและนิสัย
func _choose_alone(who: Villager, seen: Array[Foe], attackers: Dictionary[int, int]) -> void:
	if called.has(who.id) and who.health >= (GIVE_UP if who.task == Villager.Task.FIGHT else FIT):
		var enemy := _choose(who, seen, attackers, INF)
		if enemy:
			_fight(who, enemy)
			return
	var nearest := INF
	for enemy in seen:
		nearest = minf(nearest, enemy.position.distance_to(who.position))
	if order == Order.RETREAT:
		if not who.indoors and (nearest < INF or who.task in LOOSE):
			_flee(who)
		return
	var is_fighting := who.task == Villager.Task.FIGHT
	var is_hero := Heroes.is_hero(who)
	var is_bold := is_hero or is_brave(who) or who.task == Villager.Task.WATCH or is_fighting \
		or who.best_skill() != -1 and who.skill_level(who.best_skill() as Skills.Kind) >= BOLD_LEVEL
	var range := HERO_RANGE if is_hero else BOLD_RANGE if is_bold else DANGER
	if nearest <= range and (_may_go_on(who) if is_fighting else can_fight(who)) and (is_bold or not who.indoors):
		_fight(who, _choose(who, seen, attackers, range))
	elif nearest <= DANGER and not who.indoors:
		_flee(who)
	elif who.task in LOOSE and nearest > SAFE:
		who.target = 0
		who.drop_task()


static func _may_go_on(who: Villager) -> bool:
	return who.health > (BRAVE_GIVE_UP if is_brave(who) or Heroes.is_hero(who) else GIVE_UP)


## ใกล้ที่สุดก่อน แต่กระจายกันไปถ้ามีคนรุมอยู่แล้ว
func _choose(who: Villager, seen: Array, attackers: Dictionary[int, int], limit: float) -> Foe:
	var best: Foe = null
	var best_score := INF
	for enemy: Foe in seen:
		var distance := enemy.position.distance_to(who.position)
		if distance > limit or not _pathfinder.is_reachable(who.cell(), enemy.cell()):
			continue
		var others: int = attackers.get(enemy.id, 0) - int(who.task == Villager.Task.FIGHT and who.target == enemy.id)
		var score := distance + others * 2.5
		if score < best_score:
			best = enemy
			best_score = score
	return best


func _fight(who: Villager, enemy: Foe) -> void:
	if enemy == null:
		return
	if who.task != Villager.Task.FIGHT:
		who.drop_task()
		who.task = Villager.Task.FIGHT
		who.work_left = 0.0
	who.target = enemy.id
	if who.position.distance_to(enemy.position) > reach_of(who):
		who.walk_to(_beside(who, enemy), _pathfinder, true)


## ช่องข้างผู้บุกรุกที่ยังไม่มีคนยืน ถ้ามันกำลังเดินอยู่ก็วิ่งเข้าหาตรงๆ
func _beside(who: Villager, enemy: Foe) -> Vector2i:
	if enemy.is_walking():
		return enemy.cell()
	var best := enemy.cell()
	var nearest := INF
	for cell in Neighborhoods.around(enemy.cell()):
		var distance := who.position.distance_squared_to(cell)
		if distance < nearest and _pathfinder.is_walkable(cell) and not _villagers.any(func(other: Villager) -> bool:
				return other != who and other.task == Villager.Task.FIGHT and other.cell() == cell):
			nearest = distance
			best = cell
	return best


func _strike(who: Villager, delta: float) -> void:
	who.work_left -= delta
	var enemy := raids.foe(who.target)
	if enemy == null or who.position.distance_to(enemy.position) > reach_of(who):
		return
	who.path.clear()
	if who.work_left > 0.0:
		return
	who.work_left = STRIKE_TIME
	var is_hit := _rng.randf() < HIT_CHANCE
	var is_first := not who.memories.any(func(memory: Dictionary) -> bool:
		return memory.kind == Memories.Kind.FOUGHT and _memories.now - memory.tick < Memories.SAME_EVENT_TICKS)
	_memories.record(who, Memories.Kind.FOUGHT, Foe.NAMES[enemy.kind])
	if is_first:
		who.deeds[Deed.FOUGHT] = who.deeds.get(Deed.FOUGHT, 0) + 1
	var power := damage_of(who)
	if Heroes.is_hero(who) and who.skill_wait <= 0.0:
		who.skill_wait = Heroes.SKILL_TIME[who.hero]
		power = _use_skill(who, enemy, power)
		is_hit = true
	struck.emit(who, enemy, is_hit)
	if is_hit:
		_hurt(who, enemy, power)


func _towers() -> Array:
	return _town.buildings.values().filter(func(building: Building) -> bool: return building.type == BuildingTypes.WATCHTOWER and building.connected)


static func _top_of(tower: Building) -> Vector2:
	return tower.middle()


## ready ของหอยามคือวินาทีก่อนยิงครั้งต่อไป
func _shoot_from_towers(delta: float) -> void:
	for tower: Building in _towers():
		_shoot_from(tower, _top_of(tower), delta, TOWER_REACH, TOWER_TIME, TOWER_DAMAGE)
	var wall := walls.wall() if walls else null
	if wall:
		_shoot_from(wall, Ramparts.archers_of(wall), delta, Ramparts.BOW_REACH, Ramparts.BOW_TIME, Ramparts.BOW_DAMAGE[wall.level])


func _shoot_from(tower: Building, top: Vector2, delta: float, reach: float, time: float, damage: float) -> void:
	tower.ready = maxf(tower.ready - delta, 0.0)
	if tower.ready > 0.0:
		return
	var goal: Foe = null
	var nearest := reach
	for enemy in raids.foes:
		var distance := top.distance_to(enemy.position)
		if enemy.spotted and distance <= nearest:
			goal = enemy
			nearest = distance
	if goal == null:
		return
	tower.ready = time
	var is_hit := _rng.randf() < HIT_CHANCE
	tower_shot.emit(tower, goal, is_hit)
	if is_hit:
		raids.hurt(goal, damage)


func _hurt(who: Villager, enemy: Foe, power: float) -> void:
	if enemy.health <= 0.0:
		return
	if sagas:
		sagas.hit(who, enemy, power)
	hurt.emit(who, enemy, power)
	raids.hurt(enemy, power)
	heroes.gain(who, Heroes.FIGHT_VALOR)
	if enemy.health <= 0.0:
		who.deeds[Deed.FELLED] = who.deeds.get(Deed.FELLED, 0) + 1
		_memories.record(who, Memories.Kind.FELLED, Foe.NAMES[enemy.kind])
		if guild:
			guild.reward(who, enemy.kind)
		heroes.gain(who, Heroes.FELL_VALOR)
		heroes.spark(who)


## ความสามารถของฮีโร่แต่ละอาชีพ คืนแรงที่ใช้กับเป้าหมายหลัก
func _use_skill(who: Villager, enemy: Foe, power: float) -> float:
	var center := who.position
	match who.hero:
		Heroes.Kind.AXEMAN, Heroes.Kind.MAGE:
			var is_mage := who.hero == Heroes.Kind.MAGE
			center = enemy.position if is_mage else who.position
			var reach := Heroes.BLAST if is_mage else Heroes.SWEEP
			power *= Heroes.BLAST_POWER if is_mage else 1.2
			for other: Foe in raids.foes.duplicate():
				if other != enemy and other.position.distance_to(center) <= reach:
					_hurt(who, other, power * 0.8)
		Heroes.Kind.REAPER:
			# เกี่ยวเป็นแนวไปทางเป้าหมาย
			var way := (enemy.position - who.position).normalized()
			power *= 1.3
			for other: Foe in raids.foes.duplicate():
				var ahead := (other.position - who.position).dot(way)
				if other != enemy and ahead > 0.0 and ahead <= Heroes.REAP and absf((other.position - who.position).cross(way)) <= 1.0:
					_hurt(who, other, power * 0.9)
					who.health = minf(who.health + Heroes.REAP_HEAL, 1.0)
			who.health = minf(who.health + Heroes.REAP_HEAL, 1.0)
		Heroes.Kind.HAMMER:
			for other: Foe in raids.foes.duplicate():
				if other.position.distance_to(who.position) <= Heroes.QUAKE:
					other.dazed = Heroes.DAZE
					if other != enemy:
						_hurt(who, other, power * 0.5)
		Heroes.Kind.GUARDIAN:
			for other in raids.foes:
				if other.position.distance_to(who.position) <= Heroes.TAUNT and other.mode != Foe.Mode.LEAVING:
					other.taunted_by = who.id
		Heroes.Kind.SWORDSMAN:
			power *= Heroes.PIERCE
		Heroes.Kind.RANGER:
			power *= Heroes.AIMED
			center = enemy.position
		Heroes.Kind.HEALER:
			for other in _villagers:
				if other.health < 1.0 and is_target(other) and other.position.distance_to(who.position) <= Heroes.HEAL_RANGE:
					other.health = minf(other.health + Heroes.HEAL * Heroes.power_of(who), 1.0)
	heroes.used_skill.emit(who, center)
	return power


func _muster(who: Villager, post: int) -> void:
	if _posts.is_empty():
		_posts = _pathfinder.nearest_walkable(flag, 40)
	if who.task != Villager.Task.MUSTER:
		who.drop_task()
		who.task = Villager.Task.MUSTER
	who.target = 0
	var spot := _posts[post % _posts.size()]
	if who.cell() != spot and (not who.is_walking() or who.path[-1] != spot):
		who.walk_to(spot, _pathfinder)


## คนที่แข็งแรงที่สุดก่อน คนขี้กลัวและคนเจ็บไม่ถูกเรียก
func _militia() -> Array[Villager]:
	var found: Array[Villager] = []
	if order != Order.DEFEND and order != Order.ATTACK:
		return found
	found = _villagers.filter(func(who: Villager) -> bool:
		var is_ready := _may_go_on(who) if who.task in [Villager.Task.FIGHT, Villager.Task.MUSTER] else can_fight(who)
		return is_ready and who.task not in [Villager.Task.DOWN, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY,
			Villager.Task.RECOVER, Villager.Task.LEAVE, Villager.Task.SET_OUT] and _pathfinder.is_reachable(who.cell(), flag))
	var strength: Dictionary[int, float] = {}
	for who in found:
		if Heroes.is_hero(who):
			strength[who.id] = 1.0 + Heroes.level_of(who)
			continue
		strength[who.id] = DAMAGE[who.best_skill()] * (1.0 + LEVEL_BONUS * who.skill_level(who.best_skill() as Skills.Kind) if who.best_skill() != -1 else 1.0) \
			* (1.3 if is_brave(who) else 1.0)
	found.sort_custom(func(a: Villager, b: Villager) -> bool:
		return strength[a.id] > strength[b.id] if strength[a.id] != strength[b.id] else a.id < b.id)
	return found.slice(0, maxi(MILITIA_MIN, roundi(_villagers.size() * MILITIA_SHARE)))


func _flee(who: Villager) -> void:
	if who.task in [Villager.Task.FLEE, Villager.Task.HIDE]:
		return
	who.target = 0
	who.drop_task()
	who.task = Villager.Task.FLEE
	var door := _rest.door_of(who)
	if door != Town.NOWHERE:
		who.walk_to(door, _pathfinder)


## ส่งคนที่ใกล้ที่สุดไปช่วยคนล้ม เพื่อนรีบไปก่อนคนอื่น
func _send_help() -> void:
	for wounded in _villagers:
		if wounded.task != Villager.Task.DOWN or wounded.partner:
			continue
		var is_risky := raids.foes.any(func(enemy: Foe) -> bool: return enemy.position.distance_to(wounded.position) < 4.0)
		var best: Villager = null
		var best_score := INF
		for who in _villagers:
			if who.partner == wounded.id and who.task == Villager.Task.GO_TO_RESCUE:
				best = null
				break
			if who == wounded or who.health < FIT or who.task in [Villager.Task.DOWN, Villager.Task.RECOVER, Villager.Task.GO_TO_RESCUE,
					Villager.Task.CARRY, Villager.Task.FIGHT, Villager.Task.LEAVE, Villager.Task.SET_OUT]:
				continue
			var bond := _bonds.between(who, wounded)
			if is_risky and not is_brave(who) and bond < Bonds.CLOSE or not _pathfinder.is_reachable(who.cell(), wounded.cell()):
				continue
			var score := who.position.distance_to(wounded.position) - bond * 8.0 + (6.0 if who.task == Villager.Task.SLEEP else 0.0)
			if score < best_score:
				best = who
				best_score = score
		if best:
			best.drop_task()
			best.task = Villager.Task.GO_TO_RESCUE
			best.partner = wounded.id
			best.walk_to(wounded.cell(), _pathfinder)
