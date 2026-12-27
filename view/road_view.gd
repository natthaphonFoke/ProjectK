class_name RoadView
extends Node2D
## วาดถนนและของตกแต่งเป็นรูปง่ายๆ

const ROAD_COLOR := Color("c2a878")
const DECK_COLOR := Color("9a7146")
const DECOR_COLOR := Color("d98a9a")

var town: Town:
	set(value):
		town = value
		town.changed.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if town == null:
		return
	for cell in town.road_cells():
		draw_colored_polygon(MapView.diamond(Iso.cell_to_world(cell)), DECK_COLOR if town.is_water(cell) else ROAD_COLOR)
	for cell in town.decor_cells():
		draw_circle(Iso.cell_to_world(cell), 12.0, DECOR_COLOR)
