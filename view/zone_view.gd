class_name ZoneView
extends Node2D
## วาดเครื่องหมายบนช่องที่อยู่ในเขตงาน

const COLOR := Color(1.0, 0.85, 0.3)

var zones: WorkZones:
	set(value):
		zones = value
		zones.changed.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if zones == null:
		return
	for cell in zones.cells():
		var points := MapView.diamond(Iso.cell_to_world(cell))
		draw_colored_polygon(points, Color(COLOR, 0.22))
		points.append(points[0])
		draw_polyline(points, Color(COLOR, 0.8), 1.5)
