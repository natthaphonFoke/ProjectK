class_name Neighbors
extends RefCounted
## ชีวิตที่ลานกองไฟ: ทำอาหารหม้อรวม กินด้วยกัน นั่งคุย และร้องเพลง

enum Mood { SITTING, TALKING, SINGING, PLAYING }

const TASKS: Array[Villager.Task] = [
	Villager.Task.FETCH_FOOD, Villager.Task.BRING_FOOD, Villager.Task.COOK,
	Villager.Task.GO_TO_YARD, Villager.Task.GATHERED, Villager.Task.SUPPER,
]
const COOKING: Array[Villager.Task] = [Villager.Task.FETCH_FOOD, Villager.Task.BRING_FOOD, Villager.Task.COOK]
## วินาทีจากเพิ่งพบเพื่อนจนอยากพบเพื่อนที่สุด
const SECONDS_TO_LONELY := 300.0
## อยากพบเพื่อนถึงระดับนี้จะพักงานไปที่ลาน ถ้ามีคนอยู่ก่อนแล้วไปเร็วขึ้น ถ้าไม่มีงานไปได้เลย
const LONELY := 0.8
const JOIN := 0.4
const IDLE := 0.15
## เห็นเพื่อนนั่งอยู่แล้วแวะไปง่ายขึ้น
const JOIN_FRIEND := 0.25
## วินาทีที่หายคิดถึงเพื่อนจากเต็มที่จนหมด
const SECONDS_TO_CHEER := 15.0
const COOK_TIME := 5.0
const SUPPER_TIME := 4.0
## หม้อรวมใช้อาหารคนละหน่วย ประหยัดกว่าแยกกันกินครึ่งหนึ่ง (Needs.MEAL)
const POT := 4
## คนใจดีเริ่มทำอาหารให้เพื่อนบ้านตั้งแต่หิวเท่านี้
const KIND_HUNGER := 0.45
## หิวขนาดนี้แล้วไม่รอหม้อรวม ไปกินที่คลังเลย
const TOO_HUNGRY := 0.95
const SONG_GROUP := 3
## สลับร้องเพลงกับคุยทุกกี่ tick
const SONG_TICKS := 120
## คนยืนมองหาที่นั่งว่างทุกกี่ tick
const SWAP_TICKS := 25

## ดึกแล้ว คนนอนดึกที่ยังตื่นอยู่จะนั่งที่กองไฟจนถึงเวลานอน
var is_late := false
## ช่วงหัวค่ำที่ทุกคนเลิกงานแล้วมานั่งด้วยกันจนเข้านอน
var is_evening := false
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories
## ตั้งโดย Simulation
var bonds: Bonds
var discipline: Discipline


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories


func grow_lonely(villager: Villager, delta: float) -> void:
	if villager.task not in [Villager.Task.GATHERED, Villager.Task.SLEEP]:
		villager.loneliness = minf(villager.loneliness + delta * Traits.factor(villager.traits, Traits.LONELINESS) / SECONDS_TO_LONELY, 1.0)


## ไปกินหรือทำหม้อรวม คืน false ถ้ายังไม่หิว ไม่มีลาน หรือไม่มีอาหาร
func seek_meal(villager: Villager) -> bool:
	var starts_at := KIND_HUNGER if Traits.Kind.KIND in villager.traits else Needs.HUNGRY
	if villager.hunger < starts_at or villager.hunger >= TOO_HUNGRY:
		return false
	var yard := _town.yard_of(villager.home)
	if yard == null:
		return false
	var coming := yard.portions
	var eaters := 0
	for other in _members(yard):
		if other != villager:
			coming += POT if other.task in COOKING else 0
			eaters += int(other.hunger >= Needs.HUNGRY and other.task in TASKS)
	if coming > eaters:
		return villager.hunger >= Needs.HUNGRY and _go_to_yard(villager, yard, Villager.Task.GO_TO_YARD)
	if coming > 0 or Traits.Kind.GREEDY in villager.traits:
		return false
	var kind := _ingredient()
	if kind == -1 or _free_seat(villager, yard) == Town.NOWHERE:
		return false
	var spot := _town.nearest_drop_spot(villager, kind, _pathfinder)
	if spot == Town.NOWHERE:
		return false
	villager.task = Villager.Task.FETCH_FOOD
	villager.work_cell = spot
	villager.walk_to(spot, _pathfinder)
	return true


## ไปนั่งกับเพื่อนบ้าน คืน false ถ้ายังไม่อยากไปหรือทั้งเมืองกำลังขาดอาหาร
func seek_company(villager: Villager, has_work: bool) -> bool:
	var yard := _town.yard_of(villager.home)
	var stays_up := _stays_up(villager)
	if yard == null or (villager.loneliness < IDLE and not stays_up) or _town.stock.food() < _villagers.size() * Needs.MEAL:
		return false
	if has_work and not stays_up and villager.loneliness < _break_level(villager):
		if villager.loneliness < (JOIN_FRIEND if _has_friend_at(villager, yard) else JOIN) or _company(yard) == 0:
			return false
	return _go_to_yard(villager, yard, Villager.Task.GO_TO_YARD)


## คิดถึงเพื่อนเท่าใดจึงพักงานไปหา คนเศร้าไปเร็วขึ้น
func _break_level(villager: Villager) -> float:
	return LONELY * Traits.factor(villager.traits, Traits.BREAK) * (0.6 if villager.mood < Memories.SAD else 1.0)


func _stays_up(villager: Villager) -> bool:
	return is_evening or _is_awake_owl(villager)


func _is_awake_owl(villager: Villager) -> bool:
	return is_late and Traits.Kind.NIGHT_OWL in villager.traits


## เรียกทุก tick เมื่อทำกิจกรรมที่ลานและไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float, hour: float) -> void:
	var yard := _town.yard_of(villager.home)
	if yard == null:
		villager.drop_task()
		return
	if villager.task in [Villager.Task.FETCH_FOOD, Villager.Task.BRING_FOOD, Villager.Task.GO_TO_YARD] \
			and villager.cell() != villager.work_cell:
		if not villager.walk_to(villager.work_cell, _pathfinder):
			villager.drop_task()
		return
	match villager.task:
		Villager.Task.FETCH_FOOD:
			_take_food(villager, yard)
		Villager.Task.BRING_FOOD:
			villager.task = Villager.Task.COOK
			villager.work_left = COOK_TIME
		Villager.Task.COOK:
			villager.work_left -= delta
			if villager.work_left <= 0.0:
				yard.portions += villager.carried
				villager.carried = 0
				_memories.record(villager, Memories.Kind.COOKED)
				villager.task = Villager.Task.GATHERED
		Villager.Task.GO_TO_YARD:
			villager.task = Villager.Task.GATHERED
		Villager.Task.GATHERED:
			_sit(villager, yard, delta, hour)
		Villager.Task.SUPPER:
			villager.work_left -= delta
			if villager.work_left <= 0.0:
				if discipline and not discipline.pay_meal(villager):
					discipline.eat_soup(villager)
				else:
					villager.hunger = 0.0
				villager.meals += 1
				villager.starving_time = 0.0
				if people_at(yard).size() > 1:
					_memories.record(villager, Memories.Kind.SHARED_MEAL)
				villager.task = Villager.Task.GATHERED


## บรรยากาศของคนที่นั่งอยู่ คิดจากคนรอบกองไฟ คนที่มาก่อนตามลำดับเป็นคนเล่นพิณ
func mood_of(villager: Villager, ticks: int) -> Mood:
	var yard := _town.yard_of(villager.home)
	if yard == null:
		return Mood.SITTING
	var seated := _members(yard).filter(func(v: Villager) -> bool: return v.task == Villager.Task.GATHERED)
	if seated.size() < 2:
		return Mood.PLAYING if _is_awake_owl(villager) else Mood.SITTING
	if seated.size() < SONG_GROUP or (ticks / SONG_TICKS + yard.cell.x) % 2 == 0:
		return Mood.TALKING
	return Mood.PLAYING if seated[0] == villager else Mood.SINGING


## เรียกเมื่อเมืองเปลี่ยน คนที่ถืออาหารอยู่จะเอาไปคืนคลัง
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task not in TASKS or villager.task == Villager.Task.FETCH_FOOD:
			continue
		var yard := _town.yard_of(villager.home)
		if yard == null or not (yard.is_standing(villager.work_cell) and _can_stand(villager.work_cell) if _town.big_yards and yard.is_standing(villager.work_cell) else villager.work_cell in yard.seats() and Neighborhoods.is_seat(_town, villager.work_cell)):
			villager.drop_task()


func _sit(villager: Villager, yard: Yard, delta: float, hour: float) -> void:
	if villager.hunger >= Needs.HUNGRY:
		if yard.portions > 0:
			yard.portions -= 1
			villager.task = Villager.Task.SUPPER
			villager.work_left = SUPPER_TIME
		elif villager.hunger >= TOO_HUNGRY or not _members(yard).any(func(v: Villager) -> bool: return v.task in COOKING):
			villager.drop_task()
		return
	# อิ่มแล้วและดึกจนไม่มีใครมานั่งด้วย กลับไปนอนดีกว่านั่งคนเดียว
	if Rest.is_night_for(villager, hour) and people_at(yard).size() <= 1:
		villager.drop_task()
		return
	# มีที่นั่งว่างแล้ว คนยืนเข้าไปนั่ง
	if yard.is_standing(villager.work_cell) and (_memories.now + villager.id) % SWAP_TICKS == 0:
		var seat := _free_seat(villager, yard)
		if seat != Town.NOWHERE and not yard.is_standing(seat):
			_go_to_yard(villager, yard, Villager.Task.GO_TO_YARD)
			return
	if (_memories.now + villager.id) % Memories.CHECK_TICKS == 0 and mood_of(villager, _memories.now) in [Mood.SINGING, Mood.PLAYING]:
		_memories.record(villager, Memories.Kind.SANG)
	villager.loneliness -= delta / SECONDS_TO_CHEER
	if villager.loneliness <= 0.0:
		villager.loneliness = 0.0
		if not _stays_up(villager) or villager.tiredness >= 1.0 or Rest.is_night_for(villager, hour):
			villager.drop_task()


func _take_food(villager: Villager, yard: Yard) -> void:
	var kind := _ingredient()
	if kind == -1 or _town.nearest_drop_spot(villager, kind, _pathfinder) != villager.cell():
		villager.drop_task()
		return
	_town.stock.spend({kind: POT})
	villager.carried_kind = kind
	villager.carried = POT
	if not _go_to_yard(villager, yard, Villager.Task.BRING_FOOD):
		villager.drop_task()


func _go_to_yard(villager: Villager, yard: Yard, task: Villager.Task) -> bool:
	var seat := _free_seat(villager, yard)
	if seat == Town.NOWHERE:
		return false
	villager.task = task
	villager.work_cell = seat
	villager.rest_time = 0.0
	villager.walk_to(seat, _pathfinder)
	return true


## ที่นั่งว่างที่ใกล้ที่สุด
func _free_seat(villager: Villager, yard: Yard) -> Vector2i:
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _members(yard):
		if other != villager and other.task in TASKS:
			taken[other.work_cell] = true
	var best := Town.NOWHERE
	for seat in yard.seats():
		if not taken.has(seat) and Neighborhoods.is_seat(_town, seat) and _pathfinder.is_reachable(villager.cell(), seat) \
				and (best == Town.NOWHERE or villager.position.distance_squared_to(seat) < villager.position.distance_squared_to(best)):
			best = seat
	if best != Town.NOWHERE or not _town.big_yards:
		return best
	# วงในเต็ม ยืนล้อมข้างหลัง ยืนอยู่แล้วก็อยู่ที่เดิม
	if yard.is_standing(villager.cell()) and not taken.has(villager.cell()) and _can_stand(villager.cell()):
		return villager.cell()
	for place in yard.standing():
		if not taken.has(place) and _can_stand(place) and _pathfinder.is_reachable(villager.cell(), place) \
				and (best == Town.NOWHERE or villager.position.distance_squared_to(place) < villager.position.distance_squared_to(best)):
			best = place
	return best


func _can_stand(place: Vector2i) -> bool:
	return _pathfinder.is_walkable(place) and not _town.is_water(place) and _town.decor_at(place) == &"" and not _town.has_road(place)


func is_standing(villager: Villager) -> bool:
	var yard := _town.yard_of(villager.home) if villager.task in TASKS else null
	return yard != null and yard.is_standing(villager.work_cell)


## คนที่อยู่รอบกองไฟแล้ว
func people_at(yard: Yard) -> Array[Villager]:
	return _members(yard).filter(func(v: Villager) -> bool:
		return v.task in [Villager.Task.COOK, Villager.Task.GATHERED, Villager.Task.SUPPER])


func _members(yard: Yard) -> Array[Villager]:
	return _villagers.filter(func(v: Villager) -> bool: return v.home in yard.homes)


func _has_friend_at(villager: Villager, yard: Yard) -> bool:
	return people_at(yard).any(func(v: Villager) -> bool: return v != villager and bonds.between(villager, v) >= Bonds.FRIEND)


func _company(yard: Yard) -> int:
	return _members(yard).filter(func(v: Villager) -> bool: return v.task in TASKS).size()


## อาหารที่เหลือมากที่สุด คืน -1 ถ้าไม่พอหนึ่งหม้อ
func _ingredient() -> int:
	var best := -1
	for kind in Goods.FOODS:
		if _town.stock.amount(kind) >= POT and (best == -1 or _town.stock.amount(kind) > _town.stock.amount(best)):
			best = kind
	return best
