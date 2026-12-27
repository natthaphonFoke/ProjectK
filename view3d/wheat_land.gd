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
			others.append(building.footprint().grow(FROM_HOMES if Surroundings.SIDES[building.type] == Surroundings.Ground.HOME else FROM_OTHERS))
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


## พื้นที่เป็นฟางทอง: ทุ่งรอบๆ และตัวแปลงของไร่ที่สร้างเสร็จ
static func straw(town: Town) -> Dictionary[Vector2i, bool]:
	var found := cells(town)
	for building: Building in town.buildings.values():
		if building.type == BuildingTypes.FARM and building.is_done():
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
