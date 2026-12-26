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


func _draw_chunk(chunk: Node2D, area: Rect2i) -> void:
	for cell in Town.cells_in(area):
		var points := diamond(Iso.cell_to_world(cell))
		chunk.draw_colored_polygon(points, COLORS[_world.terrain_at(cell)])
		points.append(points[0])
		chunk.draw_polyline(points, Color(0, 0, 0, 0.12), 1.0)


static func diamond(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -Iso.HALF.y),
		center + Vector2(Iso.HALF.x, 0),
		center + Vector2(0, Iso.HALF.y),
		center + Vector2(-Iso.HALF.x, 0),
	])
