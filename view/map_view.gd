class_name MapView
extends Node2D
## วาดแผนที่ด้วยสีชั่วคราว จนกว่าจะมีภาพจริง

const COLORS: Dictionary[int, Color] = {
	WorldMap.Terrain.GRASS: Color("7fa650"),
	WorldMap.Terrain.FOREST: Color("3f6b3a"),
	WorldMap.Terrain.ROCK: Color("8d8a86"),
	WorldMap.Terrain.WATER: Color("4a86a8"),
}

var world: WorldMap


func _draw() -> void:
	if world == null:
		return
	for y in world.size.y:
		for x in world.size.x:
			var cell := Vector2i(x, y)
			var points := diamond(Iso.cell_to_world(cell))
			draw_colored_polygon(points, COLORS[world.terrain_at(cell)])
			points.append(points[0])
			draw_polyline(points, Color(0, 0, 0, 0.12), 1.0)


static func diamond(center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		center + Vector2(0, -Iso.HALF.y),
		center + Vector2(Iso.HALF.x, 0),
		center + Vector2(0, Iso.HALF.y),
		center + Vector2(-Iso.HALF.x, 0),
	])
