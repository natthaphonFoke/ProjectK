class_name Housing
extends RefCounted
## ใครอยู่บ้านไหน คนที่ยังไม่มีบ้านพักที่ศาลากลางไปก่อน


static func capacity_of(building: Building) -> int:
	# เต็นท์กางที่ไหนก็นอนได้ ไม่ต้องมีถนน
	return places_of(building) if building.connected or building.is_tent else 0


## ที่อยู่ในอาคารนี้ถ้าติดถนนแล้ว ใส่ at เพื่อถามว่าถ้าเป็นขั้นนั้นจะอยู่ได้กี่คน
static func places_of(building: Building, at := -1) -> int:
	var tier := building.tier if at < 0 else at
	if building.is_tent and at < 0:
		return tent_places(building.area())
	if building.in_quarter:
		var area := building.area()
		return BuildingTypes.HOME_PLACES[area] + BuildingTypes.home_bonus(area) * tier + HomeGrowth.places(area) * building.grown if building.is_done() else building.kept
	if not building.is_open():
		return 0
	if building.type == BuildingTypes.HOMESTEAD:
		return Strollers.places_at(tier)
	return BuildingTypes.HOUSING.get(building.type, 0) + (BuildingTypes.BLOCK_HOUSING_BONUS if building.is_merged() else 0) \
		+ BuildingTypes.FINE_HOUSING_BONUS * tier


## เต็นท์อยู่ได้ครึ่งเดียวของบ้านบนที่ดินเท่ากัน
static func tent_places(area: int) -> int:
	return ceili(BuildingTypes.HOME_PLACES[area] / 2.0)


static func total(town: Town) -> int:
	var places := 0
	for building: Building in town.buildings.values():
		places += capacity_of(building)
	return places


## คนที่มีบ้านแล้วไม่ย้าย บ้านที่สร้างก่อนเต็มก่อน เพื่อนบ้านจึงไม่กระจายกัน
static func settle(town: Town, villagers: Array[Villager]) -> void:
	var free: Dictionary[int, int] = {}
	var hall := 0
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			hall = building.id
		elif capacity_of(building) > 0:
			free[building.id] = capacity_of(building)
	var homeless: Array[Villager] = []
	for villager in villagers:
		if free.get(villager.home, 0) > 0:
			free[villager.home] -= 1
		else:
			homeless.append(villager)
	for villager in homeless:
		villager.home = hall
		for id in free:
			if free[id] > 0:
				villager.home = id
				free[id] -= 1
				break
