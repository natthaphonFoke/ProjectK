class_name Crafts
extends RefCounted
## งานช่าง: ไปเบิกวัตถุดิบจากคลัง ถือไปที่โรงงาน ทำจนเสร็จ แล้วขนของสำเร็จกลับเข้าคลัง

## อาคาร -> ของที่ใช้ ของที่ได้ และวินาทีที่คนไม่มีทักษะใช้
const RECIPES: Dictionary[StringName, Dictionary] = {
	BuildingTypes.BAKERY: {"uses": Goods.Kind.CROPS, "amount": 4, "makes": Goods.Kind.BREAD, "yield": 8, "time": 24.0},
	BuildingTypes.WEAVER: {"uses": Goods.Kind.WOOL, "amount": 4, "makes": Goods.Kind.CLOTH, "yield": 2, "time": 28.0},
	BuildingTypes.TAVERN: {"uses": Goods.Kind.CROPS, "amount": 4, "makes": Goods.Kind.ALE, "yield": 6, "time": 24.0},
	BuildingTypes.SMITHY: {"uses": Goods.Kind.ORE, "amount": 4, "makes": Goods.Kind.TOOLS, "yield": 2, "time": 32.0},
}
const TASKS: Array[Villager.Task] = [Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT, Villager.Task.CRAFT]
const MAX_WORKERS := 2
## งานช่างหนึ่งรอบนับเป็นงานเก็บของเท่านี้รอบ
const LABOR := 1.5
## หมักเอลเมื่อมีอาหารพอทั้งหมู่บ้านอย่างน้อยเท่านี้มื้อ
const SPARE_MEALS := 3

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories


static func has_workshop(town: Town) -> bool:
	return town.buildings.values().any(func(building: Building) -> bool: return RECIPES.has(building.type))


static func recipe_of(type: StringName) -> Dictionary:
	return RECIPES[type] if RECIPES.has(type) else Shops.RECIPES[type]


## โรงงานทำต่อได้ไหม workers คือคนที่กำลังทำอยู่
func can_run(building: Building, workers: int) -> bool:
	if not building.connected or workers >= MAX_WORKERS:
		return false
	var recipe := RECIPES[building.type]
	if _town.stock.amount(recipe.uses) < recipe.amount:
		return false
	return recipe.makes != Goods.Kind.ALE or _town.stock.food() >= _villagers.size() * Needs.MEAL * SPARE_MEALS


## เริ่มงานที่โรงงาน spot คือช่องที่จะยืนทำ คืน false ถ้าไปเบิกของไม่ได้
func start(villager: Villager, building: Building, spot: Vector2i) -> bool:
	var recipe := recipe_of(building.type)
	var store := _town.nearest_drop_spot(villager, recipe.uses, _pathfinder)
	if store == Town.NOWHERE:
		return false
	villager.task = Villager.Task.FETCH_INPUT
	villager.work_kind = recipe.get("makes", recipe.uses)
	villager.work_building = building.id
	villager.work_cell = spot
	villager.rest_time = 0.0
	villager.walk_to(store, _pathfinder)
	return true


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	var building: Building = _town.buildings.get(villager.work_building)
	if building == null or not building.connected:
		villager.drop_task()
		return
	var recipe := recipe_of(building.type)
	match villager.task:
		Villager.Task.FETCH_INPUT:
			if villager.cell() != _town.nearest_drop_spot(villager, recipe.uses, _pathfinder) \
					or not _town.stock.spend({recipe.uses: recipe.amount}):
				villager.drop_task()
				return
			villager.carried_kind = recipe.uses
			villager.carried = recipe.amount
			villager.task = Villager.Task.CARRY_INPUT
			villager.walk_to(villager.work_cell, _pathfinder)
		Villager.Task.CARRY_INPUT:
			if villager.cell() == villager.work_cell:
				villager.task = Villager.Task.CRAFT
				villager.work_left = recipe.time / (1.0 + WorkSystem.SPEED_PER_LEVEL * villager.skill_level(Skills.Kind.CRAFT))
			elif not villager.walk_to(villager.work_cell, _pathfinder):
				villager.drop_task()
		Villager.Task.CRAFT:
			villager.work_left -= delta * WorkSystem.effort(villager)
			if villager.work_left <= 0.0:
				villager.labor += LABOR
				if Shops.RECIPES.has(building.type):
					# ค่าจ้างของร้านจ่ายเป็นรายวันตามใบประกาศ
					villager.sold += LABOR
					Shops.stock_shelf(villager, building)
					villager.carried = 0
					villager.drop_task()
				else:
					villager.carried_kind = recipe.makes
					villager.carried = recipe.yield
					villager.task = Villager.Task.HAUL
					villager.rest_time = 0.0
				_memories.practice(villager, Skills.Kind.CRAFT)


## เรียกเมื่อเมืองเปลี่ยน คนที่ถือวัตถุดิบอยู่ขนกลับคลัง
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in TASKS:
			var building: Building = _town.buildings.get(villager.work_building)
			if building == null or not building.connected:
				villager.drop_task()
