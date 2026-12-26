class_name WorldMap
extends RefCounted
## ข้อมูลพื้นที่ของแผนที่ ไม่เกี่ยวกับการแสดงผล

enum Terrain { GRASS, FOREST, ROCK, WATER }

var size: Vector2i
var _cells: PackedByteArray


func _init(map_size: Vector2i, map_seed: int) -> void:
	size = map_size
	_cells.resize(size.x * size.y)
	_generate(map_seed)


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## นอกแผนที่ถือเป็นน้ำ
func terrain_at(cell: Vector2i) -> Terrain:
	if not in_bounds(cell):
		return Terrain.WATER
	return _cells[cell.y * size.x + cell.x] as Terrain


func _generate(map_seed: int) -> void:
	var height := FastNoiseLite.new()
	height.seed = map_seed
	height.frequency = 0.05
	var growth := FastNoiseLite.new()
	growth.seed = map_seed + 1
	growth.frequency = 0.09
	var center := Vector2(size - Vector2i.ONE) / 2.0
	var clearing := minf(size.x, size.y) * 0.12
	for y in size.y:
		for x in size.x:
			var terrain := Terrain.GRASS
			# เว้นลานกลางแผนที่ไว้ตั้งหมู่บ้านเสมอ
			if Vector2(x, y).distance_to(center) > clearing:
				if height.get_noise_2d(x, y) < -0.3:
					terrain = Terrain.WATER
				elif height.get_noise_2d(x, y) > 0.3:
					terrain = Terrain.ROCK
				elif growth.get_noise_2d(x, y) > 0.1:
					terrain = Terrain.FOREST
			_cells[y * size.x + x] = terrain
