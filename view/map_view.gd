class_name MapView
extends Node2D
## วาดแผนที่ด้วยสีชั่วคราว จนกว่าจะมีภาพจริง
## แบ่งเป็นผืนย่อย เพื่อให้วาดใหม่เฉพาะส่วนที่เปลี่ยน

const CHUNK := 16
const COLORS: Dictionary[int, Color] = {
	WorldMap.Terrain.GRASS: Color("7fa650"),
	WorldMap.Terrain.FOREST: Color("3f6b3a"),
	WorldMap.Terrain.ROCK: Color("8d8a86"),
	WorldMap.Terrain.WATER: Color("4a86a8"),
	WorldMap.Terrain.CLIFF: Color("6f665c"),
	WorldMap.Terrain.SLOPE: Color("94a65c"),
	WorldMap.Terrain.PEAK: Color("b9bac2"),
}

var _world: WorldMap
var _chunks: Dictionary[Vector2i, Node2D] = {}


func setup(world: WorldMap) -> void:
	_world = world
	for y in range(0, world.size.y, CHUNK):
		for x in range(0, world.size.x, CHUNK):
			var chunk := Node2D.new()
			var area := Rect2i(x, y, CHUNK, CHUNK).intersection(Rect2i(Vector2i.ZERO, world.size))
			chunk.draw.connect(_draw_chunk.bind(chunk, area))
			_chunks[Vector2i(x, y) / CHUNK] = chunk
			add_child(chunk)
	world.terrain_changed.connect(func(cell: Vector2i) -> void: _chunks[cell / CHUNK].queue_redraw())
	world.land_changed.connect(func(cells: Array[Vector2i]) -> void:
		for cell in cells:
			_chunks[cell / CHUNK].queue_redraw())


func _draw_chunk(chunk: Node2D, area: Rect2i) -> void:
	for cell in Town.cells_in(area):
		var points := diamond(Iso.cell_to_world(cell))
		var terrain := _world.terrain_at(cell)
		# ความต่างของแต่ละช่องมาจากพิกัด วาดใหม่กี่ครั้งก็เหมือนเดิม
		var look := absi(hash(cell))
		chunk.draw_colored_polygon(points, COLORS[terrain].lightened(minf(_world.level_at(cell), 4.0) * 0.08).darkened((look % 100) / 1600.0))
		if terrain == WorldMap.Terrain.GRASS:
			_draw_tufts(chunk, Iso.cell_to_world(cell), look)
		points.append(points[0])
		chunk.draw_polyline(points, Color(0, 0, 0, 0.05), 1.0)


func _draw_tufts(chunk: Node2D, center: Vector2, look: int) -> void:
	for i in look % 4:
		var spot := center + Vector2((look >> (4 + i * 6)) % 31 - 15, (look >> (7 + i * 6)) % 15 - 7)
		for tip: Vector2 in [Vector2(-2, -4), Vector2(0, -5), Vector2(2, -4)]:
			chunk.draw_line(spot, spot + tip, Color("638c3f"), 1.0)


static func diamond(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -Iso.HALF.y),
		center + Vector2(Iso.HALF.x, 0),
		center + Vector2(0, Iso.HALF.y),
		center + Vector2(-Iso.HALF.x, 0),
	])
