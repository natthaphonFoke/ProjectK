class_name Needs
extends RefCounted
## ความหิวและการกิน

## วินาทีจากอิ่มจนหิวจัด
const SECONDS_TO_STARVE := 240.0
## เริ่มหาอะไรกินเมื่อความหิวถึงระดับนี้ (0 อิ่ม, 1 หิวจัด)
const HUNGRY := 0.6
const MEAL := 2
const EAT_TIME := 2.0
## หิวจัดนานเท่านี้จึงจำว่าเคยอด และจำว่าเกือบตาย
const HUNGRY_MEMORY := 20.0
const NEAR_DEATH_MEMORY := 150.0
## วินาทีที่ทนหิวจัดได้ก่อนตาย
const SECONDS_TO_DEATH := 240.0

var discipline: Discipline
var _town: Town
var _pathfinder: Pathfinder
var _memories: Memories


func _init(town: Town, pathfinder: Pathfinder, memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_memories = memories


func grow_hungry(villager: Villager, delta: float) -> void:
	if villager.task == Villager.Task.DOWN:
		return
	var rate := Rest.SLEEPING_HUNGER if villager.task in [Villager.Task.SLEEP, Villager.Task.RECOVER] else 1.0
	villager.hunger = minf(villager.hunger + delta * rate * Traits.factor(villager.traits, Traits.APPETITE) / SECONDS_TO_STARVE, 1.0)
	if villager.hunger >= 1.0:
		var before := villager.starving_time
		villager.starving_time += delta
		if before < HUNGRY_MEMORY and villager.starving_time >= HUNGRY_MEMORY:
			_memories.record(villager, Memories.Kind.WENT_HUNGRY)
		if before < NEAR_DEATH_MEMORY and villager.starving_time >= NEAR_DEATH_MEMORY:
			_memories.record(villager, Memories.Kind.NEARLY_STARVED)


func is_dead(villager: Villager) -> bool:
	return villager.starving_time >= SECONDS_TO_DEATH


## ไปกินถ้าหิวและมีอาหาร คืน false ถ้ายังไม่ต้องกินหรือไม่มีอะไรกิน
func seek_food(villager: Villager) -> bool:
	if villager.hunger < HUNGRY or _best_food() == -1:
		return false
	var spot := _town.nearest_drop_spot(villager, _best_food(), _pathfinder)
	if spot == Town.NOWHERE:
		return false
	villager.task = Villager.Task.GO_TO_EAT
	villager.rest_time = 0.0
	villager.walk_to(spot, _pathfinder)
	return true


## เรียกทุก tick เมื่อมาถึงที่กินแล้ว
func advance(villager: Villager, delta: float) -> void:
	if villager.task == Villager.Task.GO_TO_EAT:
		# ที่กินอาจถูกรื้อหรือทางขาดระหว่างเดินมา
		var kind := _best_food()
		if kind == -1 or _town.nearest_drop_spot(villager, kind, _pathfinder) != villager.cell():
			villager.drop_task()
			return
		villager.task = Villager.Task.EAT
		villager.work_left = EAT_TIME
		return
	villager.work_left -= delta
	if villager.work_left > 0.0:
		return
	# คนอื่นอาจกินหมดไปก่อน
	var food := _best_food()
	if food != -1 and discipline and not discipline.pay_meal(villager):
		_town.stock.spend({food: Discipline.SOUP})
		discipline.eat_soup(villager)
		villager.meals += 1
		villager.starving_time = 0.0
	elif food != -1:
		var kinds := 0
		for kind in Goods.FOODS:
			if _town.stock.amount(kind) >= MEAL:
				kinds += 1
		_town.stock.spend({food: MEAL})
		if food == Goods.Kind.BREAD:
			_memories.record(villager, Memories.Kind.FRESH_BREAD)
		if kinds >= 3:
			_memories.record(villager, Memories.Kind.VARIED_MEAL)
		villager.hunger = 0.0
		villager.meals += 1
		villager.starving_time = 0.0
	villager.drop_task()


## ขนมปังก่อน ไม่มีแล้วกินอาหารที่เหลือมากที่สุด คืน -1 ถ้าไม่พอหนึ่งมื้อ
func _best_food() -> int:
	if _town.stock.amount(Goods.Kind.BREAD) >= MEAL:
		return Goods.Kind.BREAD
	var best := -1
	for kind in Goods.FOODS:
		if _town.stock.amount(kind) >= MEAL and (best == -1 or _town.stock.amount(kind) > _town.stock.amount(best)):
			best = kind
	return best
