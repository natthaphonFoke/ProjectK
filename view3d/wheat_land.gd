class_name WheatLand
extends RefCounted
## ทุ่งข้าวรอบไร่: ข้าวจากแปลงลามออกไปบนที่ว่างรอบๆ จนเป็นทุ่งใหญ่ ขอบโค้งไม่เท่ากัน
## เป็นภาพอย่างเดียว ไม่ให้ผลผลิต ไม่กันที่ สร้างอะไรทับก็ได้ คิดใหม่ทุกครั้งที่เมืองเปลี่ยนจึงไม่ต้องบันทึก

## ลามไกลจากแปลงกี่ช่อง และขอบเว้าแหว่งได้กี่ช่อง
const REACH := 4
const RAGGED := 2.4
## เว้นรอบบ้านและรอบอาคารอื่นกี่ช่อง
const FROM_HOMES := 2
const FROM_OTHERS := 1


static func cells(town: Town) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	var farms: Array[Building] = []
	var others: Array[Rect2i] = []
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.FARM and building.is_done():
			farms.append(building)
		elif building.type != BuildingTypes.FARM:
			others.append(building.footprint().grow(FROM_HOMES if Surroundings.SIDES.get(building.type, Surroundings.Ground.HOME) == Surroundings.Ground.HOME else FROM_OTHERS))
	if farms.is_empty():
		return found
	others.append_array(town.courts().fields)
	for farm in farms:
		var whole := farm.footprint().grow(REACH)
		var near := others.filter(func(rect: Rect2i) -> bool: return rect.intersects(whole))
		for cell in Town.cells_in(whole):
			if found.has(cell) or town.check_cell(cell) != Town.BuildError.OK:
				continue
			if _distance(cell, farm.footprint()) > _reach_at(cell):
				continue
			if near.any(func(rect: Rect2i) -> bool: return rect.has_point(cell)):
				continue
			if Neighborhoods.around(cell).all(func(beside: Vector2i) -> bool: return town.world.terrain_at(beside) != WorldMap.Terrain.WATER):
				found[cell] = true
	# ช่องที่หลุดไปอยู่เดี่ยวๆ ไม่เป็นทุ่ง
	for cell: Vector2i in found.keys():
		if not Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return found.has(cell + step)):
			found.erase(cell)
	return found


## พื้นที่ขุดไว้แต่ไม่ได้ปลูกอะไร
const BARE := -2


## ไร่บนดินผักปลูกผักเป็นร่องแทนข้าว แต่ละไร่ปลูกอย่างเดียวจากสามอย่าง -1 คือข้าว
## ผลเป็นเลขของร่องผัก (p_greens_N) -1 คือข้าว BARE คือพักดิน พืชเปลี่ยนตามฤดู (Crops)
static func greens_of(town: Town, farm: Building) -> int:
	match town.crops.of(farm):
		Crops.Kind.WHEAT:
			return -1
		Crops.Kind.CABBAGE:
			return 0
		Crops.Kind.CARROT:
			return 1
		Crops.Kind.PUMPKIN:
			return 2
	return BARE


## ช่องรอบไร่ที่เป็นแปลงผัก และผักอะไร ช่องที่อยู่ใกล้หลายไร่เป็นของไร่ที่ใกล้สุด
static func greens(town: Town, land: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, int]:
	var found: Dictionary[Vector2i, int] = {}
	var farms: Array[Building] = []
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.FARM and building.is_done():
			farms.append(building)
	if not farms.any(func(farm: Building) -> bool: return greens_of(town, farm) != -1):
		return found
	for cell in land:
		var nearest: Building = null
		var least := INF
		for farm in farms:
			var far := _distance(cell, farm.footprint())
			if far < least:
				least = far
				nearest = farm
		if greens_of(town, nearest) != -1:
			found[cell] = greens_of(town, nearest)
	return found


## พื้นที่เป็นฟางทอง: ทุ่งรอบๆ และตัวแปลงของไร่ที่สร้างเสร็จ ไม่รวมแปลงผัก
static func straw(town: Town) -> Dictionary[Vector2i, bool]:
	var found := cells(town)
	for cell in greens(town, found):
		found.erase(cell)
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.FARM and building.is_done() and greens_of(town, building) == -1:
			for cell in building.cells():
				found[cell] = true
	return found


## ช่องริมทุ่ง ข้าวบางลงและมีดอกแดงแซม
static func is_rim(town: Town, cell: Vector2i, land: Dictionary[Vector2i, bool]) -> bool:
	return Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return not land.has(cell + step) and not is_farm(town.building_at(cell + step)))


static func is_farm(building: Building) -> bool:
	return building != null and building.type == BuildingTypes.FARM


static func _distance(cell: Vector2i, from: Rect2i) -> float:
	var nearest := cell.clamp(from.position, from.end - Vector2i.ONE)
	return Vector2(cell - nearest).length()


## เลขของช่องกว้างๆ จึงเว้าเป็นโค้งใหญ่ ไม่ใช่ฟันปลา
static func _reach_at(cell: Vector2i) -> float:
	return REACH + 0.6 - RAGGED * (0.5 + 0.5 * sin(cell.x * 0.83 + sin(cell.y * 0.47) * 2.0) * cos(cell.y * 0.71 + 1.3))
