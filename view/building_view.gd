class_name BuildingView
extends Node2D
## วาดอาคารหนึ่งหลังเป็นกล่องสีชั่วคราว จนกว่าจะมีภาพจริง
## ตำแหน่งโหนดคือกึ่งกลางฐาน เพื่อให้ y-sort เรียงหน้าหลังกับชาวบ้านได้ถูก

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

var building: Building
var _label := Node2D.new()
var _drawn_ready := 0


func _init(target: Building) -> void:
	building = target
	var corners := Iso.rect_corners(building.footprint())
	position = (corners[0] + corners[2]) / 2.0
	# ป้ายอยู่ชั้นบน เพื่อไม่ให้อาคารด้านหน้าบัง
	_label.z_index = 1
	_label.draw.connect(_draw_label)
	add_child(_label)


## ไร่เปลี่ยนจากสีดินเป็นสีรวงตามที่พืชโต
func _process(_delta: float) -> void:
	if building.type == BuildingTypes.FARM and int(building.ready) != _drawn_ready:
		_drawn_ready = int(building.ready)
		queue_redraw()


func refresh() -> void:
	queue_redraw()
	_label.queue_redraw()


func _draw() -> void:
	var color := COLORS[building.type] if building.connected else DISCONNECTED_COLOR
	if building.type == BuildingTypes.FARM and building.connected:
		color = Color("8a6a42").lerp(color, _drawn_ready / Production.MAX_READY)
	var base := Iso.rect_corners(building.footprint())
	for i in base.size():
		base[i] -= position
	var up := Vector2(0, -HEIGHTS[building.type])
	var top := PackedVector2Array([base[0] + up, base[1] + up, base[2] + up, base[3] + up])
	# แสงมาจากซ้ายบน ด้านขวาจึงมืดกว่า
	draw_colored_polygon(PackedVector2Array([base[3], base[2], top[2], top[3]]), color.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], top[1], top[2]]), color.darkened(0.4))
	draw_colored_polygon(top, color)
	top.append(top[0])
	draw_polyline(top, color.darkened(0.55), 1.5)


func _draw_label() -> void:
	var center := Vector2(0, -HEIGHTS[building.type])
	_draw_text(center + Vector2(0, 5), BuildingTypes.NAMES[building.type], Color.WHITE)
	if not building.connected:
		_draw_text(center + Vector2(0, -13), "ไม่ติดถนน", Color("ffd24a"))


func _draw_text(center: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var start := center - Vector2(100, 0)
	_label.draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 5, Color(0, 0, 0, 0.8))
	_label.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, color)
