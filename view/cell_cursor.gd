class_name CellCursor
extends Node2D
## กรอบแสดงช่องที่เมาส์ชี้อยู่


func _draw() -> void:
	var points := MapView.diamond(Vector2.ZERO)
	points.append(points[0])
	draw_polyline(points, Color.WHITE, 2.0)
