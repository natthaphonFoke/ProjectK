class_name RoadView
extends Node2D
## วาดถนนเป็นสีชั่วคราว

const ROAD_COLOR := Color("c2a878")

var town: Town:
	set(value):
		town = value
		town.changed.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if town == null:
		return
	for cell in town.road_cells():
		draw_colored_polygon(MapView.diamond(Iso.cell_to_world(cell)), ROAD_COLOR)
