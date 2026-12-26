class_name Town
extends RefCounted
## ถนนและอาคารทั้งหมดบนแผนที่

signal changed

enum BuildError { OK, OUT_OF_BOUNDS, BAD_TERRAIN, OCCUPIED, CANT_AFFORD }

const NOWHERE := Vector2i(-1, -1)
const NEIGHBORS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

var world: WorldMap
var stock := Stockpile.new(BuildingTypes.STORAGE[BuildingTypes.TOWN_HALL])
var buildings: Dictionary[int, Building] = {}
var _roads: Dictionary[Vector2i, bool] = {}
var _building_at: Dictionary[Vector2i, int] = {}
var _next_id := 1


func _init(world_map: WorldMap) -> void:
	world = world_map


func has_road(cell: Vector2i) -> bool:
	return _roads.has(cell)


func road_cells() -> Array[Vector2i]:
	return _roads.keys()


## คืน null ถ้าไม่มีอาคารในช่องนั้น
func building_at(cell: Vector2i) -> Building:
	return buildings.get(_building_at.get(cell, 0))


func check_cell(cell: Vector2i) -> BuildError:
	if not world.in_bounds(cell):
		return BuildError.OUT_OF_BOUNDS
	if world.terrain_at(cell) != WorldMap.Terrain.GRASS:
		return BuildError.BAD_TERRAIN
	if _roads.has(cell) or _building_at.has(cell):
		return BuildError.OCCUPIED
	return BuildError.OK


func check_building(type: StringName, origin: Vector2i) -> BuildError:
	var size := BuildingTypes.SIZES[type]
	for cell in cells_in(Rect2i(origin, Vector2i(size, size))):
		var error := check_cell(cell)
		if error != BuildError.OK:
			return error
	if not stock.missing(BuildingTypes.cost_of(type)).is_empty():
		return BuildError.CANT_AFFORD
	return BuildError.OK


## คืน null ถ้าวางไม่ได้
func place_building(type: StringName, origin: Vector2i) -> Building:
	if check_building(type, origin) != BuildError.OK:
		return null
	stock.spend(BuildingTypes.cost_of(type))
	var building := Building.new()
	building.id = _next_id
	_next_id += 1
	building.type = type
	building.origin = origin
	building.size = BuildingTypes.SIZES[type]
	buildings[building.id] = building
	for cell in cells_in(building.footprint()):
		_building_at[cell] = building.id
	_after_change()
	return building


## ช่องที่มีถนนอยู่แล้วถือว่าผ่าน
func check_road(cell: Vector2i) -> BuildError:
	return BuildError.OK if _roads.has(cell) else check_cell(cell)


## วางทั้งแนวหรือไม่วางเลย ถ้ามีช่องใดวางไม่ได้จะคืน false
func place_road(path: Array[Vector2i]) -> bool:
	if path.is_empty():
		return false
	for cell in path:
		if check_road(cell) != BuildError.OK:
			return false
	for cell in path:
		_roads[cell] = true
	_after_change()
	return true


func can_demolish(cell: Vector2i) -> bool:
	if _roads.has(cell):
		return true
	var building := building_at(cell)
	return building != null and building.type != BuildingTypes.TOWN_HALL


func demolish(cell: Vector2i) -> bool:
	if not can_demolish(cell):
		return false
	var refund: Dictionary[int, int] = {}
	if not _roads.erase(cell):
		var building := building_at(cell)
		for part in cells_in(building.footprint()):
			_building_at.erase(part)
		buildings.erase(building.id)
		refund = BuildingTypes.refund_of(building.type)
	_after_change()
	for kind in refund:
		stock.add(kind, refund[kind])
	return true


## แนวถนนรูปตัว L จากจุดเริ่มไปจุดจบ เดินตามด้านที่ยาวกว่าก่อน ไม่มีช่องซ้ำ
static func road_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [from]
	var delta := to - from
	var x_first := absi(delta.x) >= absi(delta.y)
	var corner := Vector2i(to.x, from.y) if x_first else Vector2i(from.x, to.y)
	var cell := from
	for target: Vector2i in [corner, to]:
		while cell != target:
			cell += (target - cell).sign()
			path.append(cell)
	return path


static func cells_in(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells


## ช่องข้างอาคารที่รับและจ่ายของชนิดนี้ ซึ่งใกล้ชาวบ้านที่สุด คืน NOWHERE ถ้าไปไม่ถึงสักที่
func nearest_drop_spot(villager: Villager, kind: Goods.Kind, pathfinder: Pathfinder) -> Vector2i:
	var best := NOWHERE
	for building: Building in buildings.values():
		if building.connected and kind in BuildingTypes.ACCEPTS.get(building.type, []):
			for cell in adjacent_cells(building):
				if pathfinder.is_reachable(villager.cell(), cell) and (best == NOWHERE \
						or villager.position.distance_squared_to(cell) < villager.position.distance_squared_to(best)):
					best = cell
	return best


func _after_change() -> void:
	_refresh_connections()
	_refresh_capacity()
	changed.emit()


## เมืองมีความจุพื้นฐานเท่าศาลากลางเสมอ คลังที่ไม่ติดถนนไม่นับ
func _refresh_capacity() -> void:
	var total := BuildingTypes.STORAGE[BuildingTypes.TOWN_HALL]
	for building: Building in buildings.values():
		if building.connected and building.type != BuildingTypes.TOWN_HALL:
			total += BuildingTypes.STORAGE.get(building.type, 0)
	if total != stock.capacity:
		stock.capacity = total


func _refresh_connections() -> void:
	var reached: Dictionary[Vector2i, bool] = {}
	var frontier: Array[Vector2i] = []
	for building: Building in buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			for cell in adjacent_cells(building):
				if _roads.has(cell):
					reached[cell] = true
					frontier.append(cell)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step in NEIGHBORS:
			var next := cell + step
			if _roads.has(next) and not reached.has(next):
				reached[next] = true
				frontier.append(next)
	for building: Building in buildings.values():
		building.connected = building.type == BuildingTypes.TOWN_HALL \
			or adjacent_cells(building).any(func(cell: Vector2i) -> bool: return reached.has(cell))


## ช่องที่ติดด้านของอาคาร ไม่นับมุมทแยง
static func adjacent_cells(building: Building) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var rect := building.footprint()
	for i in building.size:
		cells.append(Vector2i(rect.position.x + i, rect.position.y - 1))
		cells.append(Vector2i(rect.position.x + i, rect.end.y))
		cells.append(Vector2i(rect.position.x - 1, rect.position.y + i))
		cells.append(Vector2i(rect.end.x, rect.position.y + i))
	return cells
