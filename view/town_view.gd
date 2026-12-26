class_name TownView
extends Node2D
## วาดถนนและอาคารเป็นกล่องสีชั่วคราว จนกว่าจะมีภาพจริง

const ROAD_COLOR := Color("c2a878")
const DISCONNECTED_COLOR := Color("77736e")
const COLORS: Dictionary[StringName, Color] = {
	BuildingTypes.TOWN_HALL: Color("b5482f"),
	BuildingTypes.COTTAGE: Color("d08a4e"),
	BuildingTypes.STOREHOUSE: Color("8a5a3c"),
	BuildingTypes.WOODCUTTER: Color("5f7f3a"),
	BuildingTypes.QUARRY: Color("6d7f8f"),
	BuildingTypes.FARM: Color("e0c04c"),
	BuildingTypes.HUNTER: Color("8d4f6b"),
}
const HEIGHTS: Dictionary[StringName, float] = {
	BuildingTypes.TOWN_HALL: 64.0,
	BuildingTypes.COTTAGE: 32.0,
	BuildingTypes.STOREHOUSE: 40.0,
	BuildingTypes.WOODCUTTER: 28.0,
	BuildingTypes.QUARRY: 28.0,
	BuildingTypes.FARM: 6.0,
	BuildingTypes.HUNTER: 28.0,
}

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
	var ordered: Array[Building] = town.buildings.values()
	ordered.sort_custom(func(a: Building, b: Building) -> bool: return _depth(a) < _depth(b))
	for building in ordered:
		_draw_building(building)
	# ป้ายวาดทีหลังสุด เพื่อไม่ให้อาคารด้านหน้าบัง
	for building in ordered:
		_draw_label(building)


func _depth(building: Building) -> int:
	return building.origin.x + building.origin.y + building.size


func _draw_building(building: Building) -> void:
	var color := COLORS[building.type] if building.connected else DISCONNECTED_COLOR
	var base := Iso.rect_corners(building.footprint())
	var up := Vector2(0, -HEIGHTS[building.type])
	var top := PackedVector2Array([base[0] + up, base[1] + up, base[2] + up, base[3] + up])
	# แสงมาจากซ้ายบน ด้านขวาจึงมืดกว่า
	draw_colored_polygon(PackedVector2Array([base[3], base[2], top[2], top[3]]), color.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], top[1], top[2]]), color.darkened(0.4))
	draw_colored_polygon(top, color)
	top.append(top[0])
	draw_polyline(top, color.darkened(0.55), 1.5)


func _draw_label(building: Building) -> void:
	var base := Iso.rect_corners(building.footprint())
	var center := (base[0] + base[2]) / 2.0 - Vector2(0, HEIGHTS[building.type])
	_draw_text(center + Vector2(0, 5), BuildingTypes.NAMES[building.type], Color.WHITE)
	if not building.connected:
		_draw_text(center + Vector2(0, -13), "ไม่ติดถนน", Color("ffd24a"))


func _draw_text(center: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var start := center - Vector2(100, 0)
	draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 5, Color(0, 0, 0, 0.8))
	draw_string(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, color)
