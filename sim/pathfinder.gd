class_name Pathfinder
extends RefCounted
## หาเส้นทางบนแผนที่ อ้อมน้ำและอาคาร และเลือกถนนเมื่อเร็วกว่า

## เวลาเดินผ่านหนึ่งช่องเทียบกับถนน ห้ามมีค่าต่ำกว่า 1 ไม่อย่างนั้น A* จะไม่ได้ทางที่เร็วที่สุด
const ROAD_COST := 1.0
const TERRAIN_COSTS: Dictionary[int, float] = {
	WorldMap.Terrain.GRASS: 1.6,
	WorldMap.Terrain.FOREST: 2.5,
	WorldMap.Terrain.ROCK: 2.5,
}

var _grid := AStarGrid2D.new()


func _init(town: Town) -> void:
	_grid.region = Rect2i(Vector2i.ZERO, town.world.size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	rebuild(town)


func rebuild(town: Town) -> void:
	for cell in Town.cells_in(_grid.region):
		var terrain := town.world.terrain_at(cell)
		var solid := terrain == WorldMap.Terrain.WATER or town.building_at(cell) != null
		_grid.set_point_solid(cell, solid)
		if not solid:
			_grid.set_point_weight_scale(cell, ROAD_COST if town.has_road(cell) else TERRAIN_COSTS[terrain])


func is_walkable(cell: Vector2i) -> bool:
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


func cost_at(cell: Vector2i) -> float:
	return _grid.get_point_weight_scale(cell)


## รวมช่องเริ่มและช่องจบ ว่างเปล่าถ้าไปไม่ถึง
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	if not is_walkable(from) or not is_walkable(to):
		return []
	return _grid.get_id_path(from, to)


## ช่องเดินได้ที่ใกล้ที่สุดจำนวน count ช่อง เรียงจากใกล้ไปไกล
func nearest_walkable(center: Vector2i, count := 1) -> Array[Vector2i]:
	var cells: Array[Vector2i] = Town.cells_in(_grid.region).filter(is_walkable)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := a.distance_squared_to(center)
		var db := b.distance_squared_to(center)
		return da < db if da != db else a < b)
	return cells.slice(0, count)
