class_name Raids
extends RefCounted
## ภัยจากนอกเมือง: หมาป่าตอนกลางคืน โจรป่าปล้นคลังตอนกลางวัน หัวขโมยย่องตอนทุกคนหลับ
## ยิ่งเมืองใหญ่ยิ่งมากันเยอะ มาถึงจากขอบแผนที่แล้วกลับออกทางขอบแผนที่

## from คือช่องที่เข้ามา หัวขโมยไม่ส่งสัญญาณนี้ เพราะไม่มีใครรู้ตัว
signal started(kind: Foe.Kind, count: int, from: Vector2i)
## ตัวแรกโผล่พ้นหมอก เมืองจึงรู้ตัว from คือช่องที่เห็น หัวขโมยไม่ส่งสัญญาณนี้
signal sighted(kind: Foe.Kind, count: int, from: Vector2i)
## มีคนเห็นเป็นครั้งแรก
signal spotted(foe: Foe)
signal struck(foe: Foe, victim: Villager)
signal fell(foe: Foe)
## ออกจากแผนที่ไปแล้ว ของที่ติดตัวไปอยู่ใน loot
signal escaped(foe: Foe)
## ผู้บุกรุกหมดแล้ว beaten คือจำนวนที่ล้มได้
signal ended(kind: Foe.Kind, beaten: int, lost: Dictionary)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Level { CALM, NORMAL, HARD }

const FIRST_DAY := 2
const FIRST_HOUR := 21.0
## ห่างกันกี่วัน
const GAP_MIN := 0.8
const GAP_MAX := 1.7
## ชั่วโมงที่แต่ละชนิดมา
const HOURS: Array[Vector2] = [Vector2(20.5, 26.0), Vector2(10.0, 17.0), Vector2(23.0, 27.0), Vector2(17.0, 21.0), Vector2(12.0, 17.0)]
const MIN_PEOPLE: Array[int] = [6, 24, 10, 18, 70]
const MIN_DAY: Array[int] = [2, 5, 3, 4, 9]
## สัดส่วนความบ่อยเมื่อมาได้หลายชนิด
const CHANCE: Array[float] = [1.0, 1.3, 0.7, 1.1, 0.4]
const PEOPLE_PER_FOE: Array[float] = [11.0, 10.0, 1000.0, 8.0, 80.0]
const MAX_FOES: Array[int] = [12, 12, 20]
## จำนวนผู้บุกรุกและระยะห่างระหว่างภัย ตามระดับ
const CROWD: Array[float] = [1.0, 1.0, 1.6]
const REST: Array[float] = [1.0, 1.0, 0.7]
## แรงโจมตีของผู้บุกรุก ตามระดับ
const FORCE: Array[float] = [1.0, 1.0, 1.7]
## ล้มไปเท่าสัดส่วนนี้แล้วที่เหลือหนี
const BREAKS := 0.5
const WEAK := 0.3
## ขนาดของพวกพเนจรเทียบกับที่ยกมาจากรัง
const STRAY_SIZE := 0.6
const HUNT_RANGE := 18.0
## บุกนานเกินนี้แล้วกลับ (วินาที)
const PATIENCE := 150.0
const THINK_TICKS := 5
const HIT_CHANCE := 0.8
## ชนิดที่มาคนเดียว
const LONERS: Array[Foe.Kind] = [Foe.Kind.THIEF, Foe.Kind.OGRE]

## ผู้เล่นเลือกตอนตั้งเมืองและเปลี่ยนได้เสมอ
var level := Level.NORMAL
## เมืองสงบไม่มีภัย
var peaceful: bool:
	get:
		return level == Level.CALM
	set(on):
		level = Level.CALM if on else Level.NORMAL
var foes: Array[Foe] = []
var next_kind := Foe.Kind.WOLF
var next_tick := 0
var _next_id := 1
var _party := 0
var _beaten := 0
var _party_kind := Foe.Kind.WOLF
var _lost: Dictionary[int, int] = {}
var _age := 0.0
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _battle: Battle
var region: Region
## ฝูงที่พักรออยู่นอกหมู่บ้านก่อนบุก
var packs: Packs
var fitness: Fitness
## กำแพงหน้าเมือง null ในเมืองทดสอบที่ไม่มีทั้งเกม
var walls: Ramparts
## ช่องนี้ยังอยู่ในหมอกไหม
var is_hidden := Callable()
## เมืองรู้แล้วว่ามีคนบุก
var is_sighted := false


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator, battle: Battle) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_battle = battle
	battle.raids = self
	next_tick = tick_of(FIRST_DAY, FIRST_HOUR)


func is_calm() -> bool:
	return foes.is_empty()


## การบุกครั้งนี้มากันกี่ตัว และชนิดที่มาหลังสุด
func party() -> int:
	return _party if not foes.is_empty() else 0


func party_kind() -> Foe.Kind:
	return _party_kind


func foe(id: int) -> Foe:
	for found in foes:
		if found.id == id:
			return found
	return null


func tick(now: int, delta: float) -> void:
	if foes.is_empty():
		if not peaceful and now >= next_tick:
			_start(now)
		return
	_age += delta
	if not is_sighted:
		_sight()
	for enemy: Foe in foes.duplicate():
		enemy.previous_position = enemy.position
		enemy.is_struck = false
		enemy.cooldown = maxf(enemy.cooldown - delta, 0.0)
		enemy.dazed = maxf(enemy.dazed - delta, 0.0)
		if (now + enemy.id) % THINK_TICKS == 0:
			_think(enemy)
		_act(enemy, delta)


## เรียกผู้บุกรุกมาทันที ใช้ตอนถึงเวลาและในชุดทดสอบ คืน false ถ้าไม่มีทางเข้า camp คือที่พักถ้าไม่ได้มาจากขอบแผนที่
func send(kind: Foe.Kind, count: int, camp := Town.NOWHERE) -> bool:
	var goal := _loot_spot(null, kind)
	if goal == Town.NOWHERE:
		return false
	var entrances := _town.world.edge_cells() if camp == Town.NOWHERE else _pathfinder.nearest_walkable(camp, count + 4)
	entrances = entrances.filter(func(cell: Vector2i) -> bool: return _pathfinder.is_reachable(goal, cell))
	if entrances.is_empty():
		return false
	# เมืองมีกำแพงด้านไหน ภัยส่วนใหญ่มาทางนั้น
	if camp == Town.NOWHERE and kind != Foe.Kind.THIEF and walls and walls.wall() and _rng.randf() < Ramparts.DRAW:
		var ahead := entrances.filter(func(cell: Vector2i) -> bool: return walls.faces(cell))
		if not ahead.is_empty():
			entrances = ahead
	var from: Vector2i = entrances[_rng.randi_range(0, entrances.size() - 1)] if camp == Town.NOWHERE else entrances[0]
	entrances.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := a.distance_squared_to(from)
		var db := b.distance_squared_to(from)
		return da < db if da != db else a < b)
	if foes.is_empty():
		_party = 0
		_beaten = 0
		_age = 0.0
		_lost.clear()
		is_sighted = false
	_party += count
	_party_kind = kind
	for i in count:
		var enemy := Foe.new()
		enemy.id = _next_id
		_next_id += 1
		enemy.kind = kind
		enemy.health = Foe.HEALTH[kind]
		enemy.position = Vector2(entrances[i % entrances.size()])
		enemy.previous_position = enemy.position
		foes.append(enemy)
		enemy.walk_to(goal, _pathfinder)
	if kind != Foe.Kind.THIEF:
		started.emit(kind, count, from)
	return true


func _sight() -> void:
	for enemy in foes:
		if enemy.kind != Foe.Kind.THIEF and not (is_hidden.is_valid() and is_hidden.call(enemy.cell())):
			is_sighted = true
			sighted.emit(enemy.kind, foes.size(), enemy.cell())
			return


## เรียกโดย Battle เมื่อชาวบ้านโจมตีถูก
func hurt(enemy: Foe, damage: float) -> void:
	enemy.health -= damage
	enemy.is_struck = true
	enemy.spotted = true
	if enemy.health <= 0.0:
		foes.erase(enemy)
		_beaten += 1
		if enemy.loot > 0:
			_town.stock.deliver(enemy.loot_kind, enemy.loot)
		fell.emit(enemy)
		if _beaten >= ceili(_party * BREAKS):
			for other in foes:
				_leave(other)
		_check_end()
	elif enemy.health < WEAK or enemy.kind == Foe.Kind.THIEF:
		_leave(enemy)


## คนเห็นหัวขโมยแล้วมันจะหนี ชนิดอื่นไม่สน
func notice(enemy: Foe) -> void:
	if enemy.spotted:
		return
	enemy.spotted = true
	spotted.emit(enemy)
	if enemy.kind == Foe.Kind.THIEF:
		_leave(enemy)


func map_changed() -> void:
	for enemy in foes:
		enemy.map_changed(_pathfinder)


func to_data() -> Dictionary:
	return {
		"level": level, "foes": foes.map(func(f: Foe) -> Dictionary: return f.to_data()), "next_kind": next_kind,
		"next_tick": next_tick, "next_id": _next_id, "party": _party, "beaten": _beaten, "party_kind": _party_kind,
		"lost": _lost.duplicate(), "age": _age, "is_sighted": is_sighted,
	}


## ไฟล์ที่บันทึกก่อนมีภัย จะเจอครั้งแรกในคืนถัดไป
func load_data(data: Dictionary, now: int) -> void:
	if data.is_empty():
		next_tick = maxi(tick_of(FIRST_DAY, FIRST_HOUR), tick_of(Simulation.day_at(now) + 1, FIRST_HOUR))
		return
	# ไฟล์เก่ามีแค่สงบหรือไม่สงบ
	level = data.level if data.has("level") else Level.CALM if data.peaceful else Level.NORMAL
	foes.clear()
	for saved: Dictionary in data.foes:
		var enemy := Foe.new()
		enemy.load_data(saved)
		foes.append(enemy)
	next_kind = data.next_kind
	next_tick = data.next_tick
	_next_id = data.next_id
	_party = data.party
	_beaten = data.beaten
	_party_kind = data.party_kind
	_lost.assign(data.lost)
	_age = data.age
	is_sighted = data.get("is_sighted", true)


## tick ของเวลานั้นในวันที่ day
static func tick_of(day: int, hour: float) -> int:
	return roundi(((day - 1) * 24.0 + hour - Simulation.START_HOUR) / 24.0 * Simulation.DAY_SECONDS / Simulation.STEP)


## พวกนี้จะมาจริงหรือไม่เมื่อถึงเวลา
func will_come(kind: Foe.Kind, when: int) -> bool:
	return _villagers.size() >= MIN_PEOPLE[kind] and Simulation.day_at(when) >= MIN_DAY[kind] and (region.sends(kind, when) or _strays(kind))


## luck ราว 1.0 คือมากันตามปกติ
func size_of(kind: Foe.Kind, when: int, luck: float) -> int:
	if kind in LONERS:
		return 1
	var many := _villagers.size() / PEOPLE_PER_FOE[kind] * luck * CROWD[level] * (1.0 if region.sends(kind, when) else STRAY_SIZE)
	if fitness:
		many *= fitness.renown()
	return clampi(1 + roundi(many), 2, MAX_FOES[level])


func _start(now: int) -> void:
	if packs and packs.march(now):
		return
	if will_come(next_kind, now):
		send(next_kind, size_of(next_kind, now, _rng.randf_range(0.8, 1.25)))
	plan(now)


## เมืองที่โตแล้วยังเจอพวกพเนจรกลุ่มเล็กแม้ปราบรังไปแล้ว ยกเว้นยักษ์
func _strays(kind: Foe.Kind) -> bool:
	return _town.era > 0 and kind != Foe.Kind.OGRE


## เลือกครั้งต่อไปจากชนิดที่เมืองขนาดนี้เจอได้
func plan(now: int) -> void:
	var day := Simulation.day_at(now)
	var total := 0.0
	var possible: Array[int] = []
	for kind: int in Foe.Kind.values():
		if _villagers.size() >= MIN_PEOPLE[kind] and day + 1 >= MIN_DAY[kind] and (region.sends(kind, now) or _strays(kind)):
			possible.append(kind)
			total += _chance(kind, day)
	var pick := _rng.randf() * total
	next_kind = Foe.Kind.WOLF
	for kind in possible:
		pick -= _chance(kind, day)
		if pick <= 0.0:
			next_kind = kind as Foe.Kind
			break
	var earliest := now + int(_rng.randf_range(GAP_MIN, GAP_MAX) * REST[level] * Simulation.DAY_SECONDS / Simulation.STEP)
	var hour := _rng.randf_range(HOURS[next_kind].x, HOURS[next_kind].y)
	next_tick = tick_of(Simulation.day_at(earliest), hour)
	if next_tick < earliest:
		next_tick += roundi(Simulation.DAY_SECONDS / Simulation.STEP)


## หมาป่าหิวในฤดูหนาว
static func _chance(kind: int, day: int) -> float:
	return CHANCE[kind] * (Seasons.WOLVES[Seasons.of(day)] if kind == Foe.Kind.WOLF else 1.0)


## ตัดสินใจใหม่ว่าจะไปทางไหน
func _think(enemy: Foe) -> void:
	if enemy.mode == Foe.Mode.LEAVING:
		if not enemy.is_walking():
			_leave(enemy)
		return
	if _age > PATIENCE:
		_leave(enemy)
		return
	enemy.victim = 0
	var is_held := walls != null and walls.holds(enemy)
	var prey := _nearest_prey(enemy, HUNT_RANGE if enemy.kind == Foe.Kind.WOLF else Foe.REACH, is_held)
	if enemy.taunted_by:
		var guardian := _battle.villager(enemy.taunted_by)
		if guardian and Battle.is_target(guardian) and not (is_held and not walls.faces(guardian.position)) and _pathfinder.is_reachable(enemy.cell(), guardian.cell()):
			prey = guardian
		else:
			enemy.taunted_by = 0
	if prey:
		enemy.victim = prey.id
		if enemy.position.distance_to(prey.position) > Foe.REACH:
			enemy.mode = Foe.Mode.COMING
			enemy.walk_to(prey.cell(), _pathfinder, true)
		return
	if enemy.mode == Foe.Mode.LOOTING:
		return
	if is_held and _break_in(enemy):
		return
	if enemy.mode == Foe.Mode.BREAKING:
		enemy.mode = Foe.Mode.COMING
	var goal := _loot_spot(enemy, enemy.kind)
	if goal == Town.NOWHERE:
		_leave(enemy)
	elif enemy.cell() == goal and not enemy.is_walking():
		enemy.mode = Foe.Mode.LOOTING
		enemy.wait = Foe.LOOT_TIME[enemy.kind]
	elif not enemy.is_walking() or enemy.path[-1] != goal:
		enemy.walk_to(goal, _pathfinder, true)


## ไปทุบประตูกำแพงก่อน คืน false ถ้าไปหน้าประตูไม่ได้
func _break_in(enemy: Foe) -> bool:
	var spot := walls.strike_spot(enemy)
	if spot == Town.NOWHERE:
		return false
	enemy.mode = Foe.Mode.COMING
	if enemy.cell() == spot and not enemy.is_walking():
		enemy.mode = Foe.Mode.BREAKING
	elif not enemy.is_walking() or enemy.path[-1] != spot:
		return enemy.walk_to(spot, _pathfinder, true)
	return true


func _act(enemy: Foe, delta: float) -> void:
	if enemy.victim:
		var victim := _battle.villager(enemy.victim)
		if victim and Battle.is_target(victim) and enemy.position.distance_to(victim.position) <= Foe.REACH:
			enemy.path.clear()
			if enemy.cooldown <= 0.0 and enemy.dazed <= 0.0:
				enemy.cooldown = Foe.STRIKE_TIME[enemy.kind]
				if _rng.randf() < HIT_CHANCE:
					_battle.wound(victim, Foe.DAMAGE[enemy.kind] * FORCE[level], enemy)
				struck.emit(enemy, victim)
			return
	if enemy.is_walking():
		enemy.walk(delta, _pathfinder)
	if enemy.mode == Foe.Mode.BREAKING and enemy.victim == 0 and enemy.cooldown <= 0.0 and enemy.dazed <= 0.0 and walls and walls.is_standing():
		enemy.cooldown = Foe.STRIKE_TIME[enemy.kind]
		walls.hit(enemy, FORCE[level])
	if enemy.mode == Foe.Mode.LOOTING and enemy.victim == 0:
		enemy.wait -= delta
		if enemy.wait <= 0.0:
			_take_loot(enemy)
	elif enemy.mode == Foe.Mode.LEAVING and not enemy.is_walking() and _is_edge(enemy.cell()):
		foes.erase(enemy)
		if enemy.loot > 0:
			_lost[enemy.loot_kind] = _lost.get(enemy.loot_kind, 0) + enemy.loot
		escaped.emit(enemy)
		_check_end()


func _take_loot(enemy: Foe) -> void:
	var kind := _wanted(enemy.kind)
	if kind != -1:
		enemy.loot_kind = kind as Goods.Kind
		enemy.loot = mini(Foe.LOOT[enemy.kind], _town.stock.amount(enemy.loot_kind))
		_town.stock.spend({enemy.loot_kind: enemy.loot})
	_leave(enemy)


func _leave(enemy: Foe) -> void:
	if enemy.mode == Foe.Mode.LEAVING and enemy.is_walking():
		return
	enemy.mode = Foe.Mode.LEAVING
	enemy.victim = 0
	var best := Town.NOWHERE
	for cell in _town.world.edge_cells():
		if (best == Town.NOWHERE or enemy.position.distance_squared_to(cell) < enemy.position.distance_squared_to(best)) \
				and _pathfinder.is_reachable(enemy.cell(), cell):
			best = cell
	if best == Town.NOWHERE:
		# ถูกล้อมไว้ หายไปตรงนั้น
		foes.erase(enemy)
		escaped.emit(enemy)
		_check_end()
		return
	enemy.walk_to(best, _pathfinder, true)


## คนที่อยู่นอกบ้านและยังยืนไหว ใกล้ที่สุด
## is_held คือยังเข้าประตูไม่ได้ เห็นแต่คนที่ออกมานอกกำแพง
func _nearest_prey(enemy: Foe, reach: float, is_held := false) -> Villager:
	var best: Villager = null
	var nearest := reach * reach
	for villager in _villagers:
		var distance := enemy.position.distance_squared_to(villager.position)
		if distance <= nearest and Battle.is_target(villager) and not (is_held and not walls.faces(villager.position)) and _pathfinder.is_reachable(enemy.cell(), villager.cell()):
			nearest = distance
			best = villager
	return best


## หมาป่ามาหาเนื้อ คนมาหาของที่มีมากที่สุด คืน -1 ถ้าไม่มีอะไรให้เอา
func _wanted(kind: Foe.Kind) -> int:
	if kind == Foe.Kind.WOLF:
		return Goods.Kind.MEAT if _town.stock.amount(Goods.Kind.MEAT) > 0 else -1
	var best := -1
	for goods: int in Goods.Kind.values():
		if _town.stock.amount(goods) > 0 and (best == -1 or _town.stock.amount(goods) > _town.stock.amount(best)):
			best = goods
	return best


## ช่องข้างคลังหรือศาลากลางที่ใกล้ที่สุด enemy เป็น null ใช้ถามว่ามีที่ให้มาหรือไม่
func _loot_spot(enemy: Foe, _kind: Foe.Kind) -> Vector2i:
	var best := Town.NOWHERE
	var nearest := INF
	for building: Building in _town.buildings.values():
		if building.type not in [BuildingTypes.TOWN_HALL, BuildingTypes.STOREHOUSE] or not building.is_open():
			continue
		for cell in Town.adjacent_cells(building):
			if not _pathfinder.is_walkable(cell) or enemy and not _pathfinder.is_reachable(enemy.cell(), cell):
				continue
			var distance := enemy.position.distance_squared_to(cell) if enemy else 0.0
			if distance < nearest:
				nearest = distance
				best = cell
	return best


func _is_edge(cell: Vector2i) -> bool:
	var size := _town.world.size
	return cell.x == 0 or cell.y == 0 or cell.x == size.x - 1 or cell.y == size.y - 1


func _check_end() -> void:
	if foes.is_empty():
		ended.emit(_party_kind, _beaten, _lost.duplicate())
