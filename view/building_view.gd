class_name BuildingView
extends Node2D
## วาดอาคารหนึ่งหลัง แบบที่ยังไม่มีภาพจริงวาดเป็นรูปทรงสี
## ตำแหน่งโหนดคือกึ่งกลางฐาน เพื่อให้ y-sort เรียงหน้าหลังกับชาวบ้านได้ถูก

const DISCONNECTED_COLOR := Color("77736e")
const COLORS: Dictionary[StringName, Color] = {
	BuildingTypes.FARM: Color("e0c04c"),
	BuildingTypes.FISHERY: Color("5b8fa6"),
	BuildingTypes.ORCHARD: Color("8db558"),
	BuildingTypes.TRAINING_YARD: Color("cbb489"),
	BuildingTypes.BAKERY: Color("d9a066"),
	BuildingTypes.PASTURE: Color("a9c46c"),
	BuildingTypes.WEAVER: Color("8f86c0"),
	BuildingTypes.TAVERN: Color("b06a4a"),
	BuildingTypes.MINE: Color("8f8a86"),
	BuildingTypes.SMITHY: Color("7a6f72"),
	BuildingTypes.SCHOOL: Color("7fa8a8"),
	BuildingTypes.CHAPEL: Color("c8cfe0"),
	BuildingTypes.FOUNTAIN: Color("8fc8d8"),
	BuildingTypes.THEATER: Color("a85c74"),
	BuildingTypes.WATCHTOWER: Color("a08a78"),
	BuildingTypes.RAMPART: Color("9a8468"),
	BuildingTypes.CASTLE: Color("d8cfb8"),
	BuildingTypes.KITCHEN: Color("c88a5a"),
	BuildingTypes.CARVER: Color("8a8f78"),
	BuildingTypes.TAILOR: Color("a07898"),
	BuildingTypes.ARMORY: Color("76727c"),
	BuildingTypes.HERBALIST: Color("6a8f8a"),
	BuildingTypes.BELL_HALL: Color("b0604a"),
	BuildingTypes.GUARD_HALL: Color("66788f"),
	BuildingTypes.INFIRMARY: Color("5f8878"),
	BuildingTypes.POTION_SHOP: Color("8a5a78"),
	BuildingTypes.GUILD_HALL: Color("8e433c"),
	BuildingTypes.ARENA: Color("cbb489"),
}
const HEIGHTS: Dictionary[StringName, float] = {
	BuildingTypes.TOWN_HALL: 110.0,
	BuildingTypes.COTTAGE: 32.0,
	BuildingTypes.STOREHOUSE: 90.0,
	BuildingTypes.WOODCUTTER: 28.0,
	BuildingTypes.QUARRY: 28.0,
	BuildingTypes.FARM: 6.0,
	BuildingTypes.HUNTER: 28.0,
	BuildingTypes.FISHERY: 28.0,
	BuildingTypes.ORCHARD: 24.0,
	BuildingTypes.TRAINING_YARD: 8.0,
	BuildingTypes.BAKERY: 34.0,
	BuildingTypes.PASTURE: 6.0,
	BuildingTypes.WEAVER: 32.0,
	BuildingTypes.TAVERN: 60.0,
	BuildingTypes.MINE: 24.0,
	BuildingTypes.SMITHY: 32.0,
	BuildingTypes.SCHOOL: 48.0,
	BuildingTypes.CHAPEL: 90.0,
	BuildingTypes.FOUNTAIN: 10.0,
	BuildingTypes.THEATER: 64.0,
	BuildingTypes.WATCHTOWER: 80.0,
	BuildingTypes.CASTLE: 120.0,
	BuildingTypes.RAMPART: 50.0,
	BuildingTypes.KITCHEN: 34.0,
	BuildingTypes.CARVER: 34.0,
	BuildingTypes.TAILOR: 34.0,
	BuildingTypes.ARMORY: 56.0,
	BuildingTypes.HERBALIST: 44.0,
	BuildingTypes.BELL_HALL: 60.0,
	BuildingTypes.GUARD_HALL: 56.0,
	BuildingTypes.INFIRMARY: 60.0,
	BuildingTypes.POTION_SHOP: 60.0,
	BuildingTypes.GUILD_HALL: 66.0,
	BuildingTypes.ARENA: 14.0,
}

## ความละเอียดของภาพเทียบกับขนาดในเกมที่ซูม 1 เท่า เผื่อให้คมตอนซูมเข้า
const ART_SCALE := 3.0
## ภาพจริง ใช้ชื่อชนิดอาคาร ส่วนบ้านต่อท้ายด้วยลำดับแบบใน COTTAGE_STYLES
## ภาพต้องผ่าน tools/cut_sprite.gd และเปิด mipmaps ในไฟล์ .import แบบที่ไม่มีภาพจะวาดเป็นรูปทรงสี
const ART: Dictionary[StringName, Texture2D] = {
	BuildingTypes.TOWN_HALL: preload("res://assets/buildings/town_hall.png"),
	BuildingTypes.STOREHOUSE: preload("res://assets/buildings/storehouse.png"),
	BuildingTypes.QUARRY: preload("res://assets/buildings/quarry.png"),
	BuildingTypes.HUNTER: preload("res://assets/buildings/hunter.png"),
	&"cottage_0": preload("res://assets/buildings/cottage_thatched.png"),
	&"cottage_3": preload("res://assets/buildings/cottage_timber.png"),
	BuildingTypes.WOODCUTTER: preload("res://assets/buildings/woodcutter.png"),
}

## ชื่อ สีผนัง และสีหลังคาของบ้านแต่ละแบบ
const COTTAGE_STYLES: Array[Array] = [
	["บ้านมุงจาก", Color("ecdcb4"), Color("d9ac4a")],
	["บ้านไม้ซุง", Color("a86f42"), Color("5f8a4a")],
	["บ้านหิน", Color("aeb2b4"), Color("5b7391")],
	["บ้านกรอบไม้", Color("f0e6d2"), Color("b8553a")],
]
## บ้านใหญ่ที่รวมจากบ้าน 4 หลัง
const BLOCK_STYLES: Array[Array] = [
	["เรือนใหญ่", Color("f0e6d2"), Color("a8432f")],
	["บ้านตระกูลช่าง", Color("a86f42"), Color("3f7a5c")],
	["คฤหาสน์หิน", Color("bcc0c2"), Color("43597d")],
]

var building: Building
var _label := Node2D.new()
var _drawn_ready := 0


func _init(target: Building) -> void:
	building = target
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# ป้ายอยู่ชั้นบน เพื่อไม่ให้อาคารด้านหน้าบัง
	_label.z_index = 1
	_label.draw.connect(_draw_label)
	add_child(_label)
	refresh()


## ไร่เปลี่ยนจากสีดินเป็นสีรวงตามที่พืชโต
func _process(_delta: float) -> void:
	if building.type == BuildingTypes.FARM and int(building.ready) != _drawn_ready:
		_drawn_ready = int(building.ready)
		queue_redraw()


func refresh() -> void:
	var corners := Iso.rect_corners(_rect())
	position = (corners[0] + corners[2]) / 2.0
	# บ้านใหญ่วาดครั้งเดียวจากหลังที่เป็นตัวแทน
	visible = not building.is_merged() or building.is_block_anchor()
	queue_redraw()
	_label.queue_redraw()


func _rect() -> Rect2i:
	return building.block if building.is_merged() else building.footprint()


func _style() -> Array:
	if building.is_merged():
		return BLOCK_STYLES[building.id % BLOCK_STYLES.size()]
	return COTTAGE_STYLES[building.variant % COTTAGE_STYLES.size()]


func _art() -> Texture2D:
	if building.type == BuildingTypes.COTTAGE:
		return null if building.is_merged() or building.in_quarter else ART.get(StringName("cottage_%d" % (building.variant % COTTAGE_STYLES.size())))
	return ART.get(building.type)


func _draw() -> void:
	var art := _art()
	if art:
		_draw_art(art)
		return
	if building.type == BuildingTypes.COTTAGE:
		_draw_house()
		return
	var color := COLORS[building.type] if building.connected else DISCONNECTED_COLOR
	if building.type == BuildingTypes.FARM and building.connected:
		color = Color("8a6a42").lerp(color, _drawn_ready / Production.MAX_READY)
	var base := _local_corners()
	var up := Vector2(0, -HEIGHTS[building.type])
	var top := PackedVector2Array([base[0] + up, base[1] + up, base[2] + up, base[3] + up])
	# แสงมาจากซ้ายบน ด้านขวาจึงมืดกว่า
	draw_colored_polygon(PackedVector2Array([base[3], base[2], top[2], top[3]]), color.darkened(0.2))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], top[1], top[2]]), color.darkened(0.4))
	draw_colored_polygon(top, color)
	top.append(top[0])
	draw_polyline(top, color.darkened(0.55), 1.5)
	if building.type == BuildingTypes.FARM:
		_draw_crops(up)


## กอข้าวเป็นแถว สูงขึ้นและเหลืองขึ้นตามที่พร้อมเก็บ
func _draw_crops(up: Vector2) -> void:
	var growth := _drawn_ready / Production.MAX_READY
	var color := Color("6f9a3c").lerp(Color("e8c552"), growth)
	if not building.connected:
		color = DISCONNECTED_COLOR.lightened(0.2)
	var steps := building.size * 4
	for i in range(1, steps * 2 - 1):
		for x in range(maxi(0, i - steps + 1), mini(i, steps - 1) + 1):
			var spot := (Vector2(x, i - x) + Vector2(0.5, 0.5)) / 4.0 - Vector2(building.size, building.size) / 2.0
			var foot := Iso.point_to_world(spot) + up
			var height := 3.0 + 8.0 * growth
			draw_line(foot, foot + Vector2(-1.5, -height), color.darkened(0.25), 1.5)
			draw_line(foot, foot + Vector2(1.5, -height), color, 1.5)


## มุมล่างของฐานอยู่กึ่งกลางขอบล่างของภาพ
func _draw_art(texture: Texture2D) -> void:
	var size := texture.get_size() / ART_SCALE
	var top_left := _local_corners()[2] - Vector2(size.x / 2.0, size.y)
	draw_texture_rect(texture, Rect2(top_left, size), false, Color.WHITE if building.connected else Color(0.6, 0.6, 0.6))


func _local_corners() -> PackedVector2Array:
	var corners := Iso.rect_corners(_rect())
	for i in corners.size():
		corners[i] -= position
	return corners


## ผนังและหลังคาทรงปั้นหยา ถอยจากขอบที่ดินเล็กน้อยให้เห็นว่าเป็นคนละหลัง
func _draw_house() -> void:
	var style := _style()
	var wall: Color = style[1] if building.connected else DISCONNECTED_COLOR
	var roof: Color = style[2] if building.connected else DISCONNECTED_COLOR.darkened(0.2)
	var base := _local_corners()
	for i in base.size():
		base[i] *= 0.86
	var is_large := building.is_merged() or building.footprint().get_area() > 9
	var wall_height := Vector2(0, -30.0 if is_large else -16.0)
	var apex := Vector2(0, -92.0 if is_large else -48.0)
	var eaves := PackedVector2Array()
	for corner in base:
		eaves.append(corner * 1.12 + wall_height)
	draw_colored_polygon(PackedVector2Array([base[3], base[2], base[2] + wall_height, base[3] + wall_height]), wall.darkened(0.1))
	draw_colored_polygon(PackedVector2Array([base[2], base[1], base[1] + wall_height, base[2] + wall_height]), wall.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([eaves[0], eaves[3], apex]), roof.lightened(0.15))
	draw_colored_polygon(PackedVector2Array([eaves[0], eaves[1], apex]), roof.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([eaves[3], eaves[2], apex]), roof)
	draw_colored_polygon(PackedVector2Array([eaves[2], eaves[1], apex]), roof.darkened(0.25))
	draw_polyline(PackedVector2Array([eaves[3], eaves[2], eaves[1]]), roof.darkened(0.5), 1.5)
	draw_line(eaves[2], apex, roof.darkened(0.5), 1.5)


func _draw_label() -> void:
	var center := Vector2(0, -HEIGHTS[building.type])
	var title: String = "" if building.in_quarter else _style()[0] if building.type == BuildingTypes.COTTAGE else BuildingTypes.NAMES[building.type]
	# อาคารที่มีภาพดูออกอยู่แล้ว ชี้เมาส์ดูชื่อได้ที่มุมซ้ายบน
	if _art() == null and building.type != BuildingTypes.FARM:
		_draw_text(center + Vector2(0, 5), title, Color.WHITE)
	if not building.is_done():
		_draw_text(center + Vector2(0, -13), "กำลังสร้าง", Color("ffd24a"))
	elif not building.on_road:
		_label.draw_circle(center + Vector2(0, -20), 15.0, Kit.PAPER, true, -1.0, true)
		_label.draw_texture_rect(Kit.picture(&"tile_road"), Rect2(center + Vector2(-11, -30), Vector2(22, 20)), false)


func _draw_text(center: Vector2, text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var start := center - Vector2(100, 0)
	_label.draw_string_outline(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 5, Color(0, 0, 0, 0.8))
	_label.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, color)
