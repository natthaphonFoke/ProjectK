class_name BuildPreview
extends Node2D
## วาดตัวอย่างของ BuildController ในภาพ 2D

var controller: BuildController:
	set(value):
		controller = value
		controller.preview_changed.connect(queue_redraw)


func _draw() -> void:
	if controller == null:
		return
	for mark in controller.marks():
		var points := Iso.rect_corners(mark.rect)
		if mark.filled:
			draw_colored_polygon(points, mark.color)
		else:
			points.append(points[0])
			draw_polyline(points, mark.color, 2.5)
