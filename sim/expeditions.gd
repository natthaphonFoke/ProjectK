class_name Expeditions
extends RefCounted
## ส่งคนออกนอกเมือง: ค้าขายกับเมืองเพื่อนบ้าน ปราบรัง และไปช่วยกลุ่มที่ติดอยู่
## คนที่ไปไม่อยู่ในรายชื่อชาวบ้านจนกว่าจะกลับ จึงไม่มีระบบไหนในเมืองยุ่งกับเขา

signal changed
signal set_out(trip: Trip)
signal sold(trip: Trip, coins: int)
signal ambushed(trip: Trip)
signal fought(trip: Trip)
signal got_stranded(trip: Trip)
signal returned(trip: Trip)
signal left_map(villager: Villager)
signal came_back(villager: Villager)
## ไม่มีใครไปช่วยทัน
signal lost(villager: Villager)

enum SendError { OK, NOBODY, TOO_MANY, NEEDED_AT_HOME, NOT_FIT, NO_FOOD, NO_GOODS, TOO_HEAVY, QUIET, ALREADY_THERE, NOT_ENOUGH_HANDS, NO_WAY_OUT }

const MAX_PARTY := 10
## ต้องเหลือคนอยู่เมืองอย่างน้อยเท่านี้
const KEEP_HOME := 4
const CARRY_EACH := 20
## ขายถึงที่ได้ราคาดีกว่ารอพ่อค้า
const ROAD_PRICE := 1.5
const BUY_PRICE := 1.15
const FRIENDSHIP_PER_TRIP := 0.03
const FRIENDSHIP_PER_GOODS := 0.0012
## โอกาสที่โจรดักคาราวานเมื่อค่ายโจรยังอยู่
const AMBUSH_CHANCE := 0.2
const AMBUSH_FOES := 2
const AMBUSH_AT := 0.5
## คนเจ็บเดินช้า
const HURT_PACE := 0.7
## วินาทีที่กลุ่มซึ่งล้มหมดรอความช่วยเหลือได้
const RESCUE_TIME := 600.0
const ROUND := 1.5
const FOE_HIT := 0.8
## ใช้ความสามารถเป็นระยะ คิดเฉลี่ยเป็นแรงโจมตีที่เพิ่มขึ้น
const HERO_FORCE := 1.35
## อาชีพที่โจมตีได้หลายตัว
const SWEEPERS: Array[Heroes.Kind] = [Heroes.Kind.AXEMAN, Heroes.Kind.MAGE]
const SWEEP_SHARE := 0.4
const TAUNT_CHANCE := 0.5
const HEAL_PER_ROUND := 0.05
## ศัตรูเหลือสัดส่วนนี้แล้วแตกหนี
const BREAKS := 0.25
const CONQUEST_FAME := 2
const ODDS: Array[float] = [0.8, 1.3, 2.2]
const ODDS_NAMES: Array[String] = ["เสี่ยงมาก", "สูสี", "ได้เปรียบ", "ได้เปรียบมาก"]
## คนที่ทำงานพวกนี้ไปไม่ได้
const BUSY: Array[Villager.Task] = [Villager.Task.DOWN, Villager.Task.RECOVER, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY,
	Villager.Task.LEAVE, Villager.Task.SET_OUT]

var trips: Array[Trip] = []
var _next_id := 1
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories
var _bonds: Bonds
var _battle: Battle
var _heroes: Heroes
var _region: Region
var _trade: Trade
var _chronicle: Chronicle


func _init(sim: Simulation, rng: RandomNumberGenerator) -> void:
	_town = sim.town
	_pathfinder = sim.pathfinder
	_villagers = sim.villagers
	_rng = rng
	_memories = sim.memories
	_bonds = sim.bonds
	_battle = sim.battle
	_heroes = sim.heroes
	_region = sim.region
	_trade = sim.trade
	_chronicle = sim.chronicle


## ทุกคนที่อยู่นอกแผนที่
func away() -> Array[Villager]:
	var found: Array[Villager] = []
	for trip in trips:
		found.append_array(trip.members)
	return found


func find(id: int) -> Trip:
	for found in trips:
		if found.id == id:
			return found
	return null


static func can_go(who: Villager) -> bool:
	return who.task not in BUSY and who.health >= Battle.FIT and who.hunger < 1.0


## คนที่ไปได้ เหมาะที่สุดก่อน
func candidates(kind: Trip.Kind) -> Array[Villager]:
	var found: Array[Villager] = _villagers.filter(can_go)
	var score: Dictionary[int, float] = {}
	for who in found:
		score[who.id] = _score(who, kind)
	found.sort_custom(func(a: Villager, b: Villager) -> bool:
		return score[a.id] > score[b.id] if score[a.id] != score[b.id] else a.id < b.id)
	return found


## อาหารที่ต้องเอาไปด้วย
static func provisions(place: Region.Place, people: int) -> int:
	return people * Needs.MEAL * ceili(Region.TRAVEL[place] * 2.0 / Needs.SECONDS_TO_STARVE)


func check_send(kind: Trip.Kind, place: Region.Place, people: Array[Villager], cargo: Dictionary[int, int] = {}, now := 0) -> SendError:
	if people.is_empty():
		return SendError.NOBODY
	if people.size() > MAX_PARTY:
		return SendError.TOO_MANY
	if _villagers.size() - people.size() < KEEP_HOME:
		return SendError.NEEDED_AT_HOME
	if not people.all(can_go):
		return SendError.NOT_FIT
	if _exit_for(people[0]) == Town.NOWHERE:
		return SendError.NO_WAY_OUT
	match kind:
		Trip.Kind.TRADE:
			var weight := 0
			for goods in cargo:
				weight += cargo[goods]
			if weight == 0 or not _town.stock.missing(cargo).is_empty():
				return SendError.NO_GOODS
			if weight > people.size() * CARRY_EACH:
				return SendError.TOO_HEAVY
		Trip.Kind.FIGHT:
			if _region.is_quiet(place, now):
				return SendError.QUIET
			if trips.any(func(other: Trip) -> bool: return other.place == place and other.state != Trip.State.RETURNING):
				return SendError.ALREADY_THERE
		Trip.Kind.RESCUE:
			var stuck := stranded_at(place)
			if stuck == null or trips.any(func(other: Trip) -> bool: return other.target == stuck.id):
				return SendError.ALREADY_THERE
			if people.size() < stuck.hands_needed():
				return SendError.NOT_ENOUGH_HANDS
	var food := provisions(place, people.size())
	for goods in cargo:
		if goods in Goods.FOODS:
			food += cargo[goods]
	return SendError.OK if _town.stock.food() >= food else SendError.NO_FOOD


## คืน null ถ้าส่งไม่ได้
func send(kind: Trip.Kind, place: Region.Place, people: Array[Villager], now: int, cargo: Dictionary[int, int] = {}, buy := -1) -> Trip:
	if check_send(kind, place, people, cargo, now) != SendError.OK:
		return null
	var trip := Trip.new()
	trip.id = _next_id
	_next_id += 1
	trip.kind = kind
	trip.place = place
	if kind == Trip.Kind.RESCUE:
		var stuck := stranded_at(place)
		trip.target = stuck.id
		trip.goal = stuck.far
	elif kind == Trip.Kind.TRADE:
		_town.stock.spend(cargo)
		trip.cargo = cargo.duplicate()
		trip.buy = buy
		trip.will_be_ambushed = _region.sends(Foe.Kind.BANDIT, now) and _rng.randf() < AMBUSH_CHANCE
	_pack_food(provisions(place, people.size()))
	trip.exit = _exit_for(people[0])
	for who in people:
		trip.waiting.append(who.id)
		_send_off(who, trip.exit)
	trips.append(trip)
	changed.emit()
	return trip


## สั่งกลับกลางทาง
func call_back(trip: Trip) -> void:
	match trip.state:
		Trip.State.GATHERING:
			for who in _villagers:
				if who.id in trip.waiting and who.task == Villager.Task.SET_OUT:
					who.drop_task()
			trip.waiting.clear()
			_turn_back(trip)
		Trip.State.GOING:
			_turn_back(trip)
		Trip.State.FIGHTING:
			_retreat(trip)
	changed.emit()


func stranded_at(place: Region.Place) -> Trip:
	for trip in trips:
		if trip.place == place and trip.state == Trip.State.STRANDED:
			return trip
	return null


## ราคาที่ขายได้ทั้งหมดถ้าไปถึง
func worth(place: Region.Place, cargo: Dictionary[int, int]) -> int:
	var total := 0.0
	for goods in cargo:
		total += cargo[goods] * Trade.PRICES[goods] / float(Trade.LOT)
	return roundi(total * ROAD_PRICE * (1.0 + Region.FRIENDLY_PRICE * _region.friendship[place]))


## เทียบกำลังสองฝ่าย มากกว่า 1 คือเราได้เปรียบ
func odds(place: Region.Place, people: Array[Villager]) -> float:
	var force := 0.0
	var toughness := 0.0
	for who in people:
		force += _force_of(who) * (1.0 + SWEEP_SHARE if who.hero in SWEEPERS else 1.0) * Battle.HIT_CHANCE / Battle.STRIKE_TIME
		toughness += maxf(who.health - _give_up(who), 0.0) / Heroes.soften(who, 1.0)
	var kind: Foe.Kind = Region.LAIR_FOES[place]
	var many := _region.foes_at(place)
	return force * toughness / (many * Foe.DAMAGE[kind] * FOE_HIT / Foe.STRIKE_TIME[kind] * many * Foe.HEALTH[kind] * (1.0 - BREAKS))


static func odds_level(value: float) -> int:
	return ODDS.filter(func(limit: float) -> bool: return value >= limit).size()


## เรียกทุก tick ก่อนชาวบ้านขยับ
func tick(now: int, delta: float) -> void:
	for trip: Trip in trips.duplicate():
		match trip.state:
			Trip.State.GATHERING:
				_gather(trip)
			Trip.State.GOING:
				trip.far = minf(trip.far + delta / Region.TRAVEL[trip.place], trip.goal)
				if trip.will_be_ambushed and trip.far >= AMBUSH_AT:
					trip.will_be_ambushed = false
					_start_fight(trip, Foe.Kind.BANDIT, AMBUSH_FOES)
					ambushed.emit(trip)
				elif trip.far >= trip.goal:
					_arrive(trip)
			Trip.State.FIGHTING:
				trip.round_left -= delta
				if trip.round_left <= 0.0:
					trip.round_left = ROUND
					_fight(trip, now)
			Trip.State.STRANDED:
				trip.time_left -= delta
				if trip.time_left <= 0.0:
					_give_up_hope(trip)
			Trip.State.RETURNING:
				trip.far -= delta / Region.TRAVEL[trip.place] * (HURT_PACE if trip.fallen() else 1.0)
				if trip.far <= 0.0:
					_come_home(trip, now)


func to_data() -> Dictionary:
	return {"next_id": _next_id, "trips": trips.map(func(trip: Trip) -> Dictionary: return trip.to_data())}


func load_data(data: Dictionary) -> void:
	_next_id = data.get("next_id", 1)
	trips.clear()
	for saved: Dictionary in data.get("trips", []):
		var trip := Trip.new()
		trip.load_data(saved)
		trips.append(trip)


static func _score(who: Villager, kind: Trip.Kind) -> float:
	var brave := 1.3 if Battle.is_brave(who) else 0.3 if Traits.Kind.TIMID in who.traits else 1.0
	var power := _force_of(who) * brave / Heroes.soften(who, 1.0) * who.health
	# ฮีโร่ไปค้าขายเป็นคนสุดท้าย เพราะเมืองต้องการคนเฝ้า
	return -power if kind == Trip.Kind.TRADE and Heroes.is_hero(who) else power


static func _force_of(who: Villager) -> float:
	return Battle.damage_of(who) * (HERO_FORCE if Heroes.is_hero(who) else 1.0)


static func _give_up(who: Villager) -> float:
	return Battle.BRAVE_GIVE_UP if Battle.is_brave(who) or Heroes.is_hero(who) else Battle.GIVE_UP


func _send_off(who: Villager, exit: Vector2i) -> void:
	who.drop_task()
	if who.carried > 0:
		_town.stock.deliver(who.carried_kind, who.carried)
		who.carried = 0
	who.partner = 0
	who.target = 0
	who.task = Villager.Task.SET_OUT
	who.walk_to(exit, _pathfinder)


## ช่องขอบแผนที่ที่ใกล้ที่สุด
func _exit_for(who: Villager) -> Vector2i:
	var best := Town.NOWHERE
	for cell in _town.world.edge_cells():
		if (best == Town.NOWHERE or who.position.distance_squared_to(cell) < who.position.distance_squared_to(best)) \
				and _pathfinder.is_reachable(who.cell(), cell):
			best = cell
	return best


func _pack_food(meals: int) -> void:
	var left := meals
	# ของที่มีมากที่สุดก่อน
	while left > 0:
		var best: Goods.Kind = Goods.FOODS[0]
		for kind in Goods.FOODS:
			if _town.stock.amount(kind) > _town.stock.amount(best):
				best = kind
		var taken := mini(left, _town.stock.amount(best))
		if taken == 0:
			return
		_town.stock.spend({best: taken})
		left -= taken


## รอทุกคนเดินไปถึงขอบแผนที่ คนที่บาดเจ็บกลางทางไม่ได้ไป
func _gather(trip: Trip) -> void:
	for id: int in trip.waiting.duplicate():
		var who := _battle.villager(id)
		if who == null or who.task != Villager.Task.SET_OUT and not can_go(who):
			trip.waiting.erase(id)
		elif who.task != Villager.Task.SET_OUT:
			_send_off(who, trip.exit)
		elif not who.is_walking():
			if who.cell() == trip.exit:
				trip.waiting.erase(id)
				_villagers.erase(who)
				trip.members.append(who)
				left_map.emit(who)
			elif not who.walk_to(trip.exit, _pathfinder):
				trip.exit = _exit_for(who)
				if trip.exit == Town.NOWHERE:
					who.drop_task()
					trip.waiting.erase(id)
	if not trip.waiting.is_empty():
		return
	if trip.members.is_empty():
		_turn_back(trip)
		return
	trip.state = Trip.State.GOING
	set_out.emit(trip)
	changed.emit()


func _arrive(trip: Trip) -> void:
	match trip.kind:
		Trip.Kind.TRADE:
			_sell(trip)
			_turn_back(trip)
		Trip.Kind.FIGHT:
			_start_fight(trip, Region.LAIR_FOES[trip.place], _region.foes_at(trip.place))
		Trip.Kind.RESCUE:
			var stuck := find(trip.target)
			if stuck and stuck.state == Trip.State.STRANDED:
				_pick_up(trip, stuck)
			_turn_back(trip)
	changed.emit()


func _sell(trip: Trip) -> void:
	trip.coins += worth(trip.place, trip.cargo)
	var weight := 0
	for goods in trip.cargo:
		weight += trip.cargo[goods]
	trip.cargo.clear()
	var earned := trip.coins
	if trip.buy != -1:
		var price: float = Trade.PRICES[trip.buy] / float(Trade.LOT) * BUY_PRICE
		var amount := mini(floori(trip.coins / price), trip.members.size() * CARRY_EACH)
		trip.cargo[trip.buy] = amount
		trip.coins -= ceili(amount * price)
	_region.befriend(trip.place, FRIENDSHIP_PER_TRIP + FRIENDSHIP_PER_GOODS * weight)
	trip.has_won = true
	sold.emit(trip, earned)


func _pick_up(trip: Trip, stuck: Trip) -> void:
	var helpers := trip.able()
	var fallen := stuck.fallen()
	for i in fallen.size():
		var helper := helpers[i % helpers.size()]
		_memories.record(helper, Memories.Kind.SAVED_LIFE, fallen[i].name)
		helper.deeds[Battle.Deed.SAVED] = helper.deeds.get(Battle.Deed.SAVED, 0) + 1
		trip.valor[helper.id] = trip.valor.get(helper.id, 0.0) + Heroes.SAVE_VALOR
		_bonds.bring_closer(helper, fallen[i], Battle.RESCUE_BOND)
	trip.members.append_array(stuck.members)
	trip.valor.merge(stuck.valor)
	trip.has_won = true
	stuck.members.clear()
	trips.erase(stuck)


func _start_fight(trip: Trip, kind: Foe.Kind, count: int) -> void:
	trip.state = Trip.State.FIGHTING
	trip.foe_kind = kind
	trip.foe_count = count
	trip.foes.clear()
	for i in count:
		trip.foes.append(Foe.HEALTH[kind])
	trip.round_left = ROUND
	for who in trip.members:
		who.deeds[Battle.Deed.FOUGHT] = who.deeds.get(Battle.Deed.FOUGHT, 0) + 1
		_memories.record(who, Memories.Kind.FOUGHT, Foe.NAMES[kind])
	changed.emit()


func _fight(trip: Trip, now: int) -> void:
	var front := _front(trip)
	for who in front:
		if trip.foes.is_empty() or _rng.randf() >= Battle.HIT_CHANCE:
			continue
		var damage := _force_of(who) * ROUND / Battle.STRIKE_TIME
		if who.hero in SWEEPERS and trip.foes.size() > 1:
			trip.foes[1] -= damage * SWEEP_SHARE
		trip.foes[0] -= damage
		trip.valor[who.id] = trip.valor.get(who.id, 0.0) + Heroes.FIGHT_VALOR
		if trip.foes[0] <= 0.0:
			trip.foes.pop_front()
			trip.valor[who.id] += Heroes.FELL_VALOR
			who.deeds[Battle.Deed.FELLED] = who.deeds.get(Battle.Deed.FELLED, 0) + 1
			_memories.record(who, Memories.Kind.FELLED, Foe.NAMES[trip.foe_kind])
		if who.hero == Heroes.Kind.HEALER:
			var weakest := front[0]
			for other in front:
				if other.health < weakest.health:
					weakest = other
			weakest.health = minf(weakest.health + HEAL_PER_ROUND * Heroes.power_of(who), 1.0)
	if trip.foes.size() <= trip.foe_count * BREAKS:
		_win(trip, now)
		return
	for i in trip.foes.size():
		front = _front(trip)
		if front.is_empty():
			break
		if _rng.randf() >= FOE_HIT:
			continue
		var victim := front[_rng.randi_range(0, front.size() - 1)]
		for who in front:
			if who.hero == Heroes.Kind.GUARDIAN and _rng.randf() < TAUNT_CHANCE:
				victim = who
		victim.health = maxf(victim.health - Heroes.soften(victim, Foe.DAMAGE[trip.foe_kind] * ROUND / Foe.STRIKE_TIME[trip.foe_kind]), 0.0)
		_memories.record(victim, Memories.Kind.WOUNDED if victim.health > 0.0 else Memories.Kind.FELL, Foe.NAMES[trip.foe_kind])
	if _front(trip).is_empty():
		_retreat(trip)


## คนที่ยังสู้ไหว คนเจ็บหนักถอยไปข้างหลังเอง
static func _front(trip: Trip) -> Array[Villager]:
	return trip.members.filter(func(who: Villager) -> bool: return who.health > _give_up(who))


func _win(trip: Trip, now: int) -> void:
	trip.has_won = true
	trip.foes.clear()
	for who in trip.members:
		_memories.record(who, Memories.Kind.WON, Foe.NAMES[trip.foe_kind])
	if trip.kind == Trip.Kind.FIGHT:
		trip.coins += _region.coins_at(trip.place)
		trip.cargo = _region.loot_at(trip.place)
		_region.conquer(trip.place, now)
		_heroes.fame += CONQUEST_FAME
		_chronicle.add(Chronicle.Kind.CONQUERED, Region.NAMES[trip.place])
		_turn_back(trip)
	else:
		# ไล่โจรที่ดักไปได้ เดินทางต่อ
		trip.state = Trip.State.GOING
	fought.emit(trip)
	changed.emit()


## ถอยถ้ายังหามคนล้มได้หมด ไม่อย่างนั้นติดอยู่ที่นั่นจนกว่าจะมีคนไปช่วย
func _retreat(trip: Trip) -> void:
	trip.has_won = false
	trip.foes.clear()
	trip.cargo.clear()
	if trip.fallen().size() > trip.able().size():
		trip.state = Trip.State.STRANDED
		trip.time_left = RESCUE_TIME
		got_stranded.emit(trip)
	else:
		_turn_back(trip)
	fought.emit(trip)
	changed.emit()


func _give_up_hope(trip: Trip) -> void:
	for who in trip.fallen():
		trip.members.erase(who)
		lost.emit(who)
	if trip.members.is_empty():
		trips.erase(trip)
	else:
		_turn_back(trip)
	changed.emit()


func _turn_back(trip: Trip) -> void:
	trip.state = Trip.State.RETURNING


func _come_home(trip: Trip, _now: int) -> void:
	trips.erase(trip)
	for kind in trip.cargo:
		_town.stock.add(kind, trip.cargo[kind])
	_trade.coins += trip.coins
	var gate := trip.exit
	if not _pathfinder.is_reachable(_pathfinder.nearest_walkable(_town.world.size / 2 + Vector2i(3, 3))[0], gate):
		gate = _pathfinder.nearest_walkable(_town.world.size / 2 + Vector2i(3, 3))[0]
	var helpers := trip.able()
	for who in trip.members:
		who.task = Villager.Task.NONE
		who.position = Vector2(gate)
		who.previous_position = who.position
		who.path.clear()
		who.rest_time = 0.0
		who.hunger = 0.4
		who.tiredness = maxf(who.tiredness, 0.5)
		_villagers.append(who)
	for who in trip.fallen():
		who.task = Villager.Task.DOWN
		who.down_time = Battle.RESCUE_TIME
		if not helpers.is_empty():
			_battle.carry_home(helpers.pop_back(), who)
	for who in trip.members:
		came_back.emit(who)
		if trip.valor.has(who.id):
			_heroes.gain(who, trip.valor[who.id])
		if who.health > 0.0:
			_heroes.spark(who)
	returned.emit(trip)
	changed.emit()
