class_name Duels
extends RefCounted
## ผู้ท้าดวล: ฮีโร่ของเมืองเพื่อนบ้านเดินมาท้าคนเก่งของเมือง 1 ต่อ 1 ทุกราว 4-6 วันเมื่อเมืองมีฮีโร่
## ผู้เล่นเลือกตัวแทนและท่า หรือขอผ่านก็ได้ไม่เสียอะไร แพ้เสียแค่เดิมพันก้อนเล็ก ไม่มีใครตาย เมืองไม่เสียหาย

## ผู้ท้าเดินเข้าเมืองมาแล้ว
signal coming(rival: Rival)
## ถึงที่ดวลและรอคำตอบ
signal came(rival: Rival)
signal accepted(champion: Villager, rival: Rival)
signal refused(rival: Rival)
signal began(champion: Villager, rival: Rival)
## ลงมือหนึ่งครั้ง
signal struck(attacker: Villager, defender: Villager, is_hit: bool, is_skill: bool)
signal rallied(who: Villager)
signal ended(result: Dictionary)
signal called_off(rival: Rival)
signal left(rival: Rival)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum State { AWAY, COMING, ASKING, GATHERING, FIGHTING, BOWING, LEAVING }

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_DUEL, Villager.Task.DUEL, Villager.Task.GO_TO_CHEER, Villager.Task.CHEER]
const FIRST_DAY := 4
## มาอีกหลังจากนี้กี่วัน มีหอกิลด์แล้วข่าวไปถึงเมืองอื่นเร็วขึ้น
const GAP := Vector2(4.0, 6.0)
const GUILD_GAP := Vector2(4.0, 5.0)
const HOURS := Vector2(8.0, 11.5)
## เลยเวลานี้แล้ววันนี้ไม่มา
const LATEST := 14.0
const CHECK_TICKS := 20
## วินาทีที่รอคำตอบ รอคนมามุง รอตัวแทนเดินมานานสุด และยืนคำนับกันหลังดวล
const PATIENCE := 120.0
const GATHER_SECONDS := 14.0
const MOST_WAIT := 90.0
const BOW_SECONDS := 7.0
## เดินเข้าเมืองหรือกลับนานเกินนี้คือทางตัน
const MOST_WALK := 240.0
## ตัวแทนต้องแข็งแรงเท่านี้
const READY := 0.7
const MOST_CANDIDATES := 5
const MOST_CROWD := 18
const FEWEST_CROWD := 8
const CROWD_RANGE := 34.0
const CROWD_RING := Vector2(1.9, 4.3)
## ลานดวลกว้างจากกลางกี่ช่อง
const RING := 2
## คนดูรอบรั้วเวทีประลอง นับจากกลางเวที มาได้มากสุดกี่คนและวางได้มากสุดกี่เหรียญ ตามเลเวล (ไม้ หิน) ช่องแรกไม่ใช้
const ARENA_RING := Vector2(2.6, 5.2)
const ARENA_CROWD: Array[int] = [0, 18, 18, 28]
const ARENA_BET: Array[int] = [0, 7, 7, 12]

## ผู้ท้าเก่งจนคนที่เก่งที่สุดของเมืองชนะได้ราวเท่านี้ คนที่มาแก้มือเก่งกว่าคนที่มาครั้งแรก
const FIRST_CHANCE := 0.64
const AGAIN_CHANCE := 0.52
## ถ้าเมืองอ่อนลงจนชนะได้น้อยกว่านี้ ผู้ท้าออมมือให้
const FAIR := 0.4
const MOST_EASE := 0.45
const GROW_STEPS := 40
const REVENGE_CHANCE := 0.6
## แพ้เพราะโดนชนะทางแล้วเปลี่ยนท่าครั้งหน้า
const LEARN_CHANCE := 0.6

## เดิมพันของผู้ท้าตามเงินของเมือง คลังเมืองวางเท่ากัน รวมเป็นกองกลางที่ฝั่งชนะได้ทั้งกอง
const STAKE_SHARE := 0.06
const STAKE := Vector2i(12, 60)
## คนดูวางเงินเป็นส่วนของเงินในกระเป๋า มากสุดเท่านี้ มีเวทีแล้วกล้าวางมากขึ้น
const BET_SHARE := 0.12
const MOST_BET := 4
## เชียร์คนบ้านเดียวกันมากกว่าโอกาสชนะจริง ยิ่งเป็นเพื่อนยิ่งเชียร์
const HOME_CHEER := 0.12
const FRIEND_CHEER := 0.3
## คนทายถูกได้รางวัลเท่านี้ของเงินที่วาง จ่ายจากเงินฝั่งแพ้ไม่เกินครึ่ง ที่เหลือเข้าคลังเมือง
const PRIZE := 0.5
const MOST_PRIZE := 0.5
## เริ่มสู้ไปไม่เกินเท่านี้ยังวางเงินทัน วัดจากแรงที่เหลือของฝั่งที่น้อยกว่า
const BETS_OPEN := 0.7
## กิลด์เพิ่มเงินรางวัลให้ตัวแทนที่เป็นสมาชิก
const GUILD_SHARE := 0.35
const WIN_VALOR := 7.0
const LOSS_VALOR := 4.0
const RIVAL_VALOR := 6.0
const WIN_FRIENDSHIP := 0.04
const LOSS_FRIENDSHIP := 0.06
## เจ็บจริงหลังดวล ไม่ลดต่ำกว่าที่ยังไปสู้ภัยได้
const WIN_HURT := 0.06
const LOSS_HURT := 0.16
const LEAST_HEALTH := 0.6

var enabled := false
var state := State.AWAY
var next_tick := 0
## ผู้ท้าของแต่ละเมืองที่เคยมา (Region.Place -> Rival)
var rivals: Dictionary[int, Rival] = {}
## ผู้ท้าที่อยู่ในเมืองตอนนี้ null ถ้าไม่มี
var guest: Rival
## หมายเลขตัวแทนของเมือง และท่าที่เลือก
var champion := 0
var stance := Bout.Stance.PRESS
var stake := 0
## เงินที่คลังเมืองวางไปแล้ว 0 ถ้ายังไม่รับคำท้า
var ante := 0
## เดิมพันของคนดู หมายเลขคน -> [ฝั่ง 0 เรา 1 ผู้ท้า, เหรียญ]
var bets: Dictionary[int, Array] = {}
## ผู้ท้าออมมือเหลือแรงเท่านี้ 1 คือเต็มแรง
var ease := 1.0
var time_left := 0.0
var bout: Bout
## แรงของการลงมือครั้งล่าสุด อ่านได้ตอนที่ struck ส่งมา
var last_power := 0.0
## ที่ยืนของตัวแทนกับผู้ท้า
var ring := Town.NOWHERE
var spot := Town.NOWHERE
var _exit := Town.NOWHERE
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


# ===== เวลาเดิน

func tick(now: int, delta: float) -> void:
	if state == State.AWAY:
		if enabled and now % CHECK_TICKS == 0:
			_maybe_send(now)
		return
	var who := guest.who
	who.previous_position = who.position
	if who.is_walking():
		who.walk(delta, _sim.pathfinder)
	time_left -= delta * (_sim.attention.pace(Attention.Topic.DUEL, PATIENCE) if state == State.ASKING else 1.0)
	if state in [State.ASKING, State.GATHERING, State.FIGHTING, State.COMING] and not _sim.raids.is_calm():
		call_off()
		return
	match state:
		State.COMING:
			if who.cell() == spot and not who.is_walking():
				state = State.ASKING
				time_left = PATIENCE
				came.emit(guest)
			elif time_left <= 0.0 or not who.is_walking() and not who.walk_to(spot, _sim.pathfinder):
				call_off()
		State.ASKING:
			if time_left <= 0.0 or candidates().is_empty():
				refuse()
		State.GATHERING:
			_gather()
		State.FIGHTING:
			_fight(delta)
		State.BOWING:
			if time_left <= 0.0:
				_leave()
		State.LEAVING:
			if not who.is_walking():
				_go_away()
			elif time_left <= 0.0:
				_go_away()


## ยังไม่ถึงเวลาหรือยังไม่เหมาะ คืนโดยไม่ทำอะไร
func _maybe_send(now: int) -> void:
	if not _sim.heroes.count():
		return
	if next_tick == 0:
		# เมืองเพิ่งมีฮีโร่ ข่าวไปถึงเพื่อนบ้านวันรุ่งขึ้น
		_plan(1.0)
		return
	if now < next_tick or _sim.day() < FIRST_DAY:
		return
	var hour := _sim.hour()
	if hour < HOURS.x or hour > LATEST:
		if hour > LATEST:
			_plan(1.0)
		return
	if not _sim.raids.is_calm() or _sim.festival.on_day == _sim.day() or not _sim.stories.pending.is_empty() or _sim.siege.state in [Siege.State.COMING, Siege.State.FIGHTING] \
			or not candidates().any(Heroes.is_hero):
		return
	send(_choose_rival())


## ผู้ท้าจากเมืองนี้ออกเดินมาทันที คืน false ถ้าไม่มีทางเข้าหรือไม่มีที่ดวล
func send(place: Region.Place) -> bool:
	if state != State.AWAY:
		return false
	_find_ring()
	var gates: Array[Vector2i] = []
	if ring != Town.NOWHERE:
		gates.assign(_sim.world.edge_cells().filter(func(cell: Vector2i) -> bool: return _sim.pathfinder.is_reachable(ring, cell)))
	if gates.is_empty():
		_plan(1.0)
		return false
	guest = _rival_of(place)
	var who := guest.who
	_exit = gates[int(_luck(3) * gates.size())]
	who.drop_task()
	who.health = 1.0
	who.position = Vector2(_exit)
	who.previous_position = who.position
	_match_strength()
	stake = clampi(roundi(_sim.trade.coins * STAKE_SHARE), STAKE.x, STAKE.y)
	champion = 0
	ante = 0
	bets.clear()
	bout = null
	state = State.COMING
	time_left = MOST_WALK
	who.walk_to(spot, _sim.pathfinder)
	coming.emit(guest)
	return true


# ===== ใครท้าใคร

## คนที่ขึ้นดวลได้ เก่งที่สุดก่อน: ฮีโร่และสมาชิกกิลด์ที่ไม่เจ็บไม่ป่วย
func candidates() -> Array[Villager]:
	var found := _sim.villagers.filter(func(who: Villager) -> bool:
		return (Heroes.is_hero(who) or Guild.is_member(who)) and who.health >= READY and who.ill <= 0.0 and who.hunger < 1.0 \
			and who.task not in Battle.TASKS and who.task not in [Villager.Task.LEAVE, Villager.Task.SET_OUT])
	var might: Dictionary[int, float] = {}
	for who: Villager in found:
		might[who.id] = Bout.might_of(who) / Bout.toughness_of(who)
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return might[a.id] > might[b.id] if might[a.id] != might[b.id] else a.id < b.id)
	return found.slice(0, MOST_CANDIDATES)


## คนที่ก้าวออกมาเอง: เก่งที่สุดในคนที่ไม่กลัว null ถ้าไม่มีใคร
func volunteer() -> Villager:
	var able := candidates()
	for who in able:
		if Traits.Kind.TIMID not in who.traits or Heroes.is_hero(who):
			return who
	return able[0] if able else null


## โอกาสชนะที่เมืองรู้ ถ้ายังไม่รู้ท่าของผู้ท้าคิดแบบไม่มีใครชนะทางใคร
func chance_of(who: Villager, with: Bout.Stance) -> float:
	var edges := Bout.edges_of(with, known_stance() as Bout.Stance) if known_stance() != -1 else Vector2.ONE
	return Bout.chance(who, guest.who, edges * Vector2(1.0, ease))


## ท่าที่ผู้ท้าจะใช้เท่าที่เมืองรู้ กิลด์สืบมาให้ได้แน่ชัด ไม่มีกิลด์ก็จำจากครั้งก่อน -1 คือไม่รู้
func known_stance() -> int:
	if guest == null:
		return -1
	return guest.stance if is_scouted() else guest.seen


func is_scouted() -> bool:
	return _sim.guild.hall() != null


## ท่าที่ชนะทาง ใช้แนะนำผู้เล่น
static func answer_to(theirs: int) -> Bout.Stance:
	for mine: Bout.Stance in Bout.Stance.values():
		if theirs != -1 and Bout.BEATS[mine] == theirs:
			return mine
	return Bout.Stance.PRESS


## เงินที่คลังเมืองวางสมทบ เท่ากับของผู้ท้า หรือเท่าที่มี
func loss() -> int:
	return ante if state in [State.GATHERING, State.FIGHTING, State.BOWING] else mini(stake, _sim.trade.coins)


## กองกลางทั้งกอง ชนะได้หมด แพ้เสียหมด
func pot() -> int:
	return stake + loss()


## เงินที่คนดูวางข้างนี้ x คือกี่คน y คือกี่เหรียญ
func backing(side: int) -> Vector2i:
	var sum := Vector2i.ZERO
	for bet: Array in bets.values():
		if bet[0] == side:
			sum += Vector2i(1, bet[1])
	return sum


## ดวลจบไปแล้วกี่ครั้ง
func fought() -> int:
	var count := 0
	for rival: Rival in rivals.values():
		count += rival.won + rival.lost
	return count


## เวทีประลองที่ใช้ได้ null ถ้ายังไม่มี
func arena() -> Building:
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.ARENA and building.is_open():
			return building
	return null


func is_in_arena() -> bool:
	return ring != Town.NOWHERE and _sim.town.is_arena_floor(ring)


## เวทีที่ดวลครั้งนี้ใช้ null ถ้าสู้กันบนลานดิน
func _stage() -> Building:
	return arena() if is_in_arena() else null


func accept(who: Villager, with: Bout.Stance) -> bool:
	if state != State.ASKING or who not in candidates():
		return false
	champion = who.id
	stance = with
	ante = mini(stake, _sim.trade.coins)
	_sim.trade.earn(-ante)
	state = State.GATHERING
	time_left = MOST_WAIT
	_call_champion(who)
	_call_crowd()
	accepted.emit(who, guest)
	return true


## ขอผ่านอย่างสุภาพ ไม่เสียอะไร
func refuse() -> void:
	if state != State.ASKING:
		return
	refused.emit(guest)
	_leave()


## มีภัยหรือตัวแทนมาไม่ได้ ยกเลิกโดยไม่มีใครแพ้
func call_off() -> void:
	_give_back()
	called_off.emit(guest)
	_leave()


## แรงในสนามของคนนี้ 0 ถึง 1 คืน -1 ถ้าไม่ได้ดวลอยู่
func stamina_of(who: Villager) -> float:
	if bout == null or state not in [State.FIGHTING, State.BOWING]:
		return -1.0
	return bout.health[0] if who.id == champion else bout.health[1] if guest and who == guest.who else -1.0


## คู่ต่อสู้ของคนนี้ null ถ้าไม่ได้ดวลอยู่
func foe_of(who: Villager) -> Villager:
	if state not in [State.GATHERING, State.FIGHTING, State.BOWING]:
		return null
	return guest.who if who.id == champion else _sim.battle.villager(champion) if who == guest.who else null


## คนนี้ชนะดวลที่เพิ่งจบ ใช้ให้ภาพดีใจ
func is_winner(who: Villager) -> bool:
	return state == State.BOWING and bout != null and (who.id == champion) == (bout.winner() == 0)


## จุดกลางระหว่างสองคน
func middle() -> Vector2:
	return (Vector2(ring) + Vector2(spot)) / 2.0


# ===== คนมุง

## เรียกทุก tick เมื่อมีงานใน TASKS และไม่ได้กำลังเดิน
func advance(villager: Villager, _delta: float) -> void:
	if state not in [State.GATHERING, State.FIGHTING, State.BOWING]:
		villager.drop_task()
		return
	if villager.cell() != villager.work_cell and (not villager.walk_to(villager.work_cell, _sim.pathfinder) or not villager.is_walking()):
		villager.drop_task()
		return
	if villager.task == Villager.Task.GO_TO_CHEER:
		villager.task = Villager.Task.CHEER
		_bet(villager)


func crowd() -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.task in [Villager.Task.CHEER, Villager.Task.GO_TO_CHEER])


func _call_champion(who: Villager) -> void:
	who.drop_task()
	who.task = Villager.Task.GO_TO_DUEL
	who.work_cell = ring
	who.walk_to(ring, _sim.pathfinder)


## คนว่างมาก่อน ถ้ายังน้อยไปคนทำงานใกล้ๆ วางมือมาดู
func _call_crowd() -> void:
	var seats: Array[Vector2i] = []
	var center := middle()
	var is_staged := _stage() != null
	var reach := ARENA_RING if is_staged else CROWD_RING
	for cell in Town.cells_in(Rect2i(ring, Vector2i.ONE).grow(ceili(reach.y) + 1)):
		var far := center.distance_to(cell)
		if far >= reach.x and far <= reach.y and not _sim.town.is_arena_floor(cell) and _sim.pathfinder.is_reachable(ring, cell) and not _sim.town.decor_at(cell):
			seats.append(cell)
	seats.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return center.distance_squared_to(a) < center.distance_squared_to(b))
	var near := _sim.villagers.filter(func(who: Villager) -> bool:
		return who.id != champion and not who.indoors and who.carried == 0 and who.hunger < Needs.HUNGRY and who.tiredness < 1.0 \
			and who.position.distance_to(center) <= CROWD_RANGE and _sim.pathfinder.is_reachable(ring, who.cell()))
	near.sort_custom(func(a: Villager, b: Villager) -> bool:
		var first := a.position.distance_squared_to(center)
		var second := b.position.distance_squared_to(center)
		return first < second if first != second else a.id < b.id)
	var free := near.filter(func(who: Villager) -> bool:
		return who.task == Villager.Task.NONE or who.task in Leisure.TASKS or who.task in Neighbors.TASKS or who.task in Heroes.TASKS or who.task == Villager.Task.LOAF)
	var called := free.slice(0, ARENA_CROWD[_stage().level] if is_staged else MOST_CROWD)
	for who: Villager in near:
		if called.size() >= FEWEST_CROWD:
			break
		if who not in called and who.task in [Villager.Task.GATHER, Villager.Task.GO_TO_WORK]:
			called.append(who)
	for i in mini(called.size(), seats.size()):
		var who: Villager = called[i]
		who.drop_task()
		who.task = Villager.Task.GO_TO_CHEER
		who.work_cell = seats[i]
		who.walk_to(seats[i], _sim.pathfinder)


# ===== เดิมพัน

## มาถึงแล้วเลือกข้างจากฝีมือที่เห็นกับความผูกพัน แล้ววางเงินส่วนน้อยของที่มี
func _bet(who: Villager) -> void:
	if bets.has(who.id) or bout != null and minf(bout.health[0], bout.health[1]) < BETS_OPEN:
		return
	var hero := _sim.battle.villager(champion)
	var coins := clampi(roundi(who.purse * BET_SHARE), 0, ARENA_BET[_stage().level] if _stage() else MOST_BET)
	if hero == null or coins <= 0:
		return
	var lean := chance_of(hero, stance) + HOME_CHEER + (FRIEND_CHEER if hero in _sim.bonds.friends_of(who) else 0.0)
	who.purse -= coins
	bets[who.id] = [0 if _luck(100 + who.id) < lean else 1, coins]


## จ่ายคนทายถูกจากเงินฝั่งแพ้ ที่เหลือเข้าคลังเมือง
func _settle_bets(side: int) -> Dictionary:
	var won := backing(side)
	var lost := backing(1 - side)
	var most := floori(lost.y * MOST_PRIZE)
	var rate := minf(PRIZE, most / float(maxi(won.y, 1)))
	var paid := 0
	for id: int in bets:
		var who := _sim.battle.villager(id)
		if who and bets[id][0] == side:
			var prize := mini(roundi(bets[id][1] * rate), most - paid)
			paid += prize
			who.purse += int(bets[id][1]) + prize
	bets.clear()
	_sim.trade.earn(lost.y - paid)
	return {"right": won.x, "wrong": lost.x, "paid": paid, "town": lost.y - paid}


## ยกเลิก ทุกคนได้เงินคืนครบ
func _give_back() -> void:
	for id: int in bets:
		var who := _sim.battle.villager(id)
		if who:
			who.purse += int(bets[id][1])
	bets.clear()
	if ante:
		_sim.trade.earn(ante)
	ante = 0


# ===== ดวล

func _gather() -> void:
	var who := _sim.battle.villager(champion)
	if who == null or who.task in Battle.TASKS or time_left <= 0.0:
		call_off()
		return
	if who.task not in TASKS:
		_call_champion(who)
	if guest.who.cell() != spot and not guest.who.is_walking():
		guest.who.walk_to(spot, _sim.pathfinder)
	if who.is_walking() or who.cell() != ring or guest.who.is_walking() or time_left > MOST_WAIT - GATHER_SECONDS:
		return
	who.task = Villager.Task.DUEL
	guest.who.task = Villager.Task.DUEL
	bout = Bout.between(who, guest.who, Bout.edges_of(stance, guest.stance) * Vector2(1.0, ease), hash([_sim.ticks, who.id, guest.place]))
	state = State.FIGHTING
	began.emit(who, guest)


func _fight(delta: float) -> void:
	var who := _sim.battle.villager(champion)
	if who == null or who.task != Villager.Task.DUEL:
		call_off()
		return
	var sides: Array[Villager] = [who, guest.who]
	for blow in bout.step(delta):
		last_power = blow.power
		struck.emit(sides[blow.side], sides[1 - blow.side], blow.is_hit, blow.is_skill)
		if blow.rallied:
			rallied.emit(sides[1 - blow.side])
	if bout.winner() != -1:
		_finish(who, bout.winner() == 0)


func _finish(who: Villager, is_won: bool) -> void:
	var rival := guest
	var pool := pot()
	var coins := stake if is_won else -ante
	var share := 0
	var betting := _settle_bets(0 if is_won else 1)
	ante = 0
	if is_won:
		if Guild.is_member(who) and is_scouted():
			share = roundi(stake * GUILD_SHARE)
		who.purse += share
		_sim.trade.earn(pool)
		_sim.heroes.fame += 1
		_sim.guild.credit(who, Guild.DUEL_GLORY)
		who.deeds[Battle.Deed.DUEL_WON] = who.deeds.get(Battle.Deed.DUEL_WON, 0) + 1
		_sim.memories.record(who, Memories.Kind.DUEL_WON, rival.title())
	else:
		_sim.memories.record(who, Memories.Kind.DUEL_LOST, rival.title())
	who.health = maxf(who.health - (WIN_HURT if is_won else LOSS_HURT), minf(who.health, LEAST_HEALTH))
	_sim.heroes.gain(who, WIN_VALOR if is_won else LOSS_VALOR)
	_sim.region.befriend(rival.place, WIN_FRIENDSHIP if is_won else LOSS_FRIENDSHIP)
	for fan in crowd():
		fan.loneliness = 0.0
		_sim.memories.record(fan, Memories.Kind.WATCHED_DUEL)
	rival.won += int(not is_won)
	rival.lost += int(is_won)
	rival.who.valor += RIVAL_VALOR
	rival.seen = rival.stance
	var used := rival.stance
	if is_won and Bout.BEATS[stance] == rival.stance and _luck(5) < LEARN_CHANCE:
		# โดนอ่านทางออก ครั้งหน้าเปลี่ยนท่าที่ชนะทางเรา
		rival.stance = answer_to(stance)
	rival.last = {"name": who.name, "won": not is_won, "day": _sim.day()}
	var result := {"duel": true, "won": is_won, "place": rival.place, "rival": rival.title(), "hero": rival.who.hero, "level": Heroes.level_of(rival.who),
		"champion": {"id": who.id, "name": who.name}, "stance": stance, "theirs": used, "coins": coins, "share": share, "pot": pool, "bets": betting, "wins": rival.lost, "losses": rival.won}
	_sim.chronicle.add(Chronicle.Kind.DUEL, headline(result), result)
	state = State.BOWING
	time_left = BOW_SECONDS
	guest.who.task = Villager.Task.NONE
	ended.emit(result)


static func headline(result: Dictionary) -> String:
	return "%s ดวลชนะ %s จาก%s" % [result.champion.name, result.rival, Region.NAMES[result.place]] if result.won \
		else "%s แพ้ดวลให้ %s จาก%s" % [result.champion.name, result.rival, Region.NAMES[result.place]]


## เงินที่ได้หรือเสีย รวมเงินเดิมพันของคนดูที่เข้าคลัง บันทึกเก่าไม่มีกองกลาง
static func money_text(result: Dictionary) -> String:
	var text := "คลังได้กองกลาง %d เหรียญ" % result.get("pot", result.coins) if result.won else "คลังเสียเดิมพัน %d เหรียญ" % -result.coins
	if result.share > 0:
		text += " กิลด์ให้รางวัลตัวแทน %d" % result.share
	var betting: Dictionary = result.get("bets", {})
	if betting.get("town", 0) > 0:
		text += " และได้จากคนที่ทายผิดอีก +%d" % betting.town
	return text


## หนึ่งถึงสองประโยคสำหรับพงศาวดาร
static func story_of(result: Dictionary) -> String:
	var ways := "%s เลือก%s อีกฝ่าย%s" % [result.champion.name, Bout.STANCE_NAMES[result.stance], Bout.STANCE_NAMES[result.theirs]]
	var money := money_text(result)
	return "%s  %s  เจอกันแล้ว %d ครั้ง เมืองเราชนะ %d" % [ways, money, result.wins + result.losses, result.wins]


func _leave() -> void:
	for who in _sim.villagers:
		if who.task in TASKS:
			who.drop_task()
	state = State.LEAVING
	time_left = MOST_WALK
	guest.who.drop_task()
	guest.who.walk_to(_exit, _sim.pathfinder)


func _go_away() -> void:
	var gone := guest
	state = State.AWAY
	guest = null
	bout = null
	champion = 0
	ease = 1.0
	var gap := GUILD_GAP if is_scouted() else GAP
	_plan(lerpf(gap.x, gap.y, _luck(7)))
	left.emit(gone)


func _plan(days: float) -> void:
	next_tick = Raids.tick_of(_sim.day() + roundi(days), lerpf(HOURS.x, HOURS.y, _luck(9)))


# ===== ความเก่งของผู้ท้า

func _rival_of(place: Region.Place) -> Rival:
	if not rivals.has(place):
		rivals[place] = Rival.of(place)
	return rivals[place]


## คนที่เพิ่งแพ้มักกลับมาแก้มือ ไม่อย่างนั้นเป็นเมืองที่ไม่ได้มานานที่สุด
func _choose_rival() -> Region.Place:
	var best := Region.TOWNS[0]
	var oldest := INF
	for place in Region.TOWNS:
		var rival: Rival = rivals.get(place)
		if rival and rival.last.get("won", true) == false and _sim.day() - int(rival.last.day) >= int(GAP.y) + 1 and _luck(20 + place) < REVENGE_CHANCE:
			return place
		# เมืองที่ยังไม่เคยมาเรียงตามเลขสุ่มของเมืองเรา
		var day: float = rival.last.get("day", 0) if rival else -1.0 - float(hash([_sim.world.heart, place]) % 100) / 100.0
		if day < oldest:
			oldest = day
			best = place
	return best


## ฝึกมาจนสูสีกับคนเก่งที่สุดของเมือง เก่งขึ้นอย่างเดียวไม่มีถอย ถ้าเมืองอ่อนลงก็ออมมือให้
func _match_strength() -> void:
	ease = 1.0
	var best := candidates()
	if best.is_empty():
		return
	var who := guest.who
	var goal := FIRST_CHANCE if guest.last.is_empty() else AGAIN_CHANCE
	var focus := Fitness.HERO_FOCUS[who.hero]
	for i in GROW_STEPS:
		if _best_chance(best) <= goal:
			break
		who.valor += Heroes.LEVEL_COST * 0.5
		who.train(focus if i % 3 == 0 else i % Fitness.Stat.size(), 0.4)
		# เกราะเปลี่ยนผลมาก เพิ่มเฉพาะตอนที่ยังห่างกันเยอะ
		if i % 8 == 7 and _best_chance(best) > goal + 0.2:
			who.gear = mini(who.gear + 1, Fitness.HERO_GEAR)
	while ease > MOST_EASE and _best_chance(best) < FAIR:
		ease -= 0.05


func _best_chance(people: Array[Villager]) -> float:
	var best := 0.0
	for who in people.slice(0, 2):
		best = maxf(best, Bout.chance(who, guest.who, Vector2(1.0, ease)))
	return best


# ===== ที่ดวล

## ลานโล่งหน้าหอกิลด์ ไม่มีก็แถวศาลากลาง ยิ่งโล่งยิ่งดี
func _find_ring() -> void:
	ring = Town.NOWHERE
	spot = Town.NOWHERE
	var halls := _sim.town.hall_cells().filter(_sim.pathfinder.is_walkable)
	if halls.is_empty():
		return
	var stage := arena()
	if stage:
		var floor: Array[Vector2i] = stage.cells().filter(func(cell: Vector2i) -> bool: return _sim.town.is_arena_floor(cell) and _sim.pathfinder.is_reachable(halls[0], cell))
		floor.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return stage.middle().distance_squared_to(a) < stage.middle().distance_squared_to(b))
		for cell in floor:
			if cell + Vector2i.RIGHT in floor:
				ring = cell
				spot = cell + Vector2i.RIGHT
				return
	var hall := _sim.guild.hall()
	var center := _sim.world.heart + Vector2i(0, 4)
	if hall:
		center = Vector2i((hall.middle() + Vector2.from_angle(PI / 2.0 - hall.yaw()) * 4.0).round())
	var cells := _sim.pathfinder.nearest_walkable(center, 260).filter(func(cell: Vector2i) -> bool: return _sim.pathfinder.is_reachable(halls[0], cell))
	for reach in [RING, 1, 0, -1]:
		for cell: Vector2i in cells:
			# รอบสุดท้ายยอมยืนใต้ต้นไม้ ดีกว่าไม่มีที่ดวล
			if _is_open(cell, maxi(reach, 0), reach >= 0) and _is_open(cell + Vector2i.RIGHT, maxi(reach, 0), reach >= 0):
				ring = cell
				spot = cell + Vector2i.RIGHT
				return


## clear คือไม่มีต้นไม้หรือก้อนหินบังด้วย
func _is_open(cell: Vector2i, reach: int, clear := true) -> bool:
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(reach)):
		if not _sim.pathfinder.is_walkable(near) or _sim.town.decor_at(near) or _sim.town.is_water(near) or (clear and _sim.world.terrain_at(near) in [WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK]):
			return false
	return true


## เรียกเมื่อเมืองเปลี่ยน มีของมาสร้างทับลานก็หาที่ใหม่
func map_changed() -> void:
	if guest == null:
		return
	guest.who.map_changed(_sim.pathfinder)
	if state in [State.COMING, State.ASKING, State.GATHERING] and not (_is_open(ring, 0, false) and _is_open(spot, 0, false)):
		_find_ring()
		if ring == Town.NOWHERE:
			call_off()
			return
		if state != State.COMING:
			guest.who.walk_to(spot, _sim.pathfinder)


# ===== บันทึก

func to_data() -> Dictionary:
	return {"enabled": enabled, "state": state, "next_tick": next_tick, "rivals": rivals.values().map(func(rival: Rival) -> Dictionary: return rival.to_data()),
		"guest": guest.place if guest else -1, "champion": champion, "stance": stance, "stake": stake, "ante": ante, "bets": bets, "ease": ease, "time_left": time_left,
		"bout": bout.to_data() if bout else {}, "ring": ring, "spot": spot, "exit": _exit}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	state = data.get("state", State.AWAY)
	next_tick = data.get("next_tick", 0)
	rivals.clear()
	for saved: Dictionary in data.get("rivals", []):
		var rival := Rival.from_data(saved)
		rivals[rival.place] = rival
	guest = rivals.get(data.get("guest", -1))
	champion = data.get("champion", 0)
	stance = data.get("stance", Bout.Stance.PRESS)
	stake = data.get("stake", 0)
	ante = data.get("ante", 0)
	bets.assign(data.get("bets", {}))
	ease = data.get("ease", 1.0)
	time_left = data.get("time_left", 0.0)
	var saved_bout: Dictionary = data.get("bout", {})
	bout = Bout.from_data(saved_bout) if not saved_bout.is_empty() else null
	ring = data.get("ring", Town.NOWHERE)
	spot = data.get("spot", Town.NOWHERE)
	_exit = data.get("exit", Town.NOWHERE)


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Fitness
func _luck(salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, salt, 8009)) % 10007) / 10007.0
