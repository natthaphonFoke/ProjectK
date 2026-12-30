class_name ScoutPanel
extends Control
## วงแผนที่ 8 ทิศ เมืองอยู่ตรงกลาง ใช้เลือกทิศที่จะส่งคนไปสำรวจ
## แต่ละทิศบอกว่าเปิดแผนที่แล้วเท่าไร มีประกาศหรือมีคณะออกไปแล้วกี่คน คณะที่หายขึ้นสีแดง

signal chosen(dir_idx: int)

enum Mark { FREE, POSTED, OUT, LOST }

const ACROSS := 330.0
const RADIUS := 152.0
const CHIP := Vector2(66.0, 34.0)
const SLICE := TAU / 8.0
const FOG := Color("e3e8ee")
const GROUND: Array[Color] = [Color("bcd694"), Color("86b066"), Color("bdb4aa"), Color("92c7de"), Color("a59d94"), Color("cfcaa0"), Color("f0f3f6")]
const ROOF := Color("d9824f")
const MARKS: Array[Color] = [Color("7d766f"), Color("b56a06"), Color("2c74b8"), Color("cf3a2c")]
const SIDES: Dictionary[int, String] = {0: "เหนือ", 2: "ตะวันออก", 4: "ใต้", 6: "ตะวันตก"}

var picked := 0
var _sim: Simulation
var _map: ImageTexture
var _hovered := -1
## สถานะของแต่ละทิศ {mark, people, part}
var _states: Array[Dictionary] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	custom_minimum_size = Vector2(ACROSS, ACROSS)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_exited.connect(func() -> void:
		_hovered = -1
		queue_redraw())


## วาดแผนที่ใหม่จากช่องที่เปิดแล้ว เรียกตอนเปิดหน้าต่างหรือแผนที่เปลี่ยน
func draw_map() -> void:
	var world := _sim.world
	var reach := maxi(world.size.x, world.size.y) / 2
	var image := Image.create(reach * 2, reach * 2, false, Image.FORMAT_RGB8)
	image.fill(FOG)
	var corner := world.heart - Vector2i(reach, reach)
	for y in reach * 2:
		for x in reach * 2:
			var cell := corner + Vector2i(x, y)
			if world.in_bounds(cell) and not _sim.fog.is_hidden(cell):
				image.set_pixel(x, y, ROOF if _sim.town.building_at(cell) else GROUND[world.terrain_at(cell)])
	image.resize(reach * 4, reach * 4, Image.INTERPOLATE_BILINEAR)
	_map = ImageTexture.create_from_image(image)
	refresh()


func refresh() -> void:
	_states.clear()
	for i in FogOfWar.DIRS.size():
		_states.append(state_of(_sim, i))
	queue_redraw()


## ทิศนี้เป็นอย่างไรอยู่ คณะที่หายมาก่อน แล้วคณะที่ออกไป แล้วประกาศ
static func state_of(sim: Simulation, dir_idx: int) -> Dictionary:
	var state := {"mark": Mark.FREE, "people": 0, "part": sim.fog.explored_ratio(dir_idx), "mission": {}, "posting": {}}
	var posting := sim.postings.about(Postings.Kind.SCOUT, dir_idx)
	if posting:
		state.merge({"mark": Mark.POSTED, "people": posting.signed.size(), "part": posting.signed.size() / float(posting.want), "posting": posting}, true)
	for mission in sim.fog.missions:
		if int(mission.dir_idx) != dir_idx or mission.get("is_over", false):
			continue
		var is_lost: bool = mission.get("lost", false) and mission.told
		if is_lost or state.mark != Mark.LOST:
			state.merge({"mark": Mark.LOST if is_lost else Mark.OUT, "people": mission.member_names.size(),
				"part": clampf(float(mission.elapsed) / maxf(float(mission.duration), 0.1), 0.0, 1.0), "mission": mission}, true)
	return state


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var at := _slice_at((event as InputEventMouse).position)
		if at != _hovered:
			_hovered = at
			tooltip_text = _hint(at) if at >= 0 else ""
			queue_redraw()
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and at >= 0:
			picked = at
			chosen.emit(at)
			queue_redraw()
			accept_event()


func _slice_at(at: Vector2) -> int:
	var way := at - size / 2.0
	if way.length() < 22.0 or way.length() > ACROSS / 2.0 + 6.0:
		return -1
	return posmod(roundi((way.angle() + PI / 2.0) / SLICE), 8)


func _hint(at: int) -> String:
	var state := _states[at]
	return "%s\n%s" % [FogOfWar.DIRS[at].name, ["เปิดแผนที่แล้ว %d%%" % roundi(state.part * 100.0), "ติดประกาศอยู่ ลงชื่อแล้ว %d คน" % state.people,
		"ออกไปแล้ว %d คน" % state.people, "ขาดการติดต่อ %d คน" % state.people][state.mark]]


static func _way(at: int) -> Vector2:
	return Vector2.from_angle(at * SLICE - PI / 2.0)


func _draw() -> void:
	if _map == null or _states.is_empty():
		return
	var middle := size / 2.0
	draw_circle(middle, RADIUS + 5.0, Kit.EDGE, true, -1.0, true)
	draw_circle(middle, RADIUS + 3.0, Color.WHITE, true, -1.0, true)
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	for i in 72:
		var way := Vector2.from_angle(i * TAU / 72.0)
		points.append(middle + way * RADIUS)
		places.append(Vector2(0.5, 0.5) + way * 0.5)
	draw_colored_polygon(points, Color.WHITE, places, _map)
	for i in 8:
		var way := Vector2.from_angle((i + 0.5) * SLICE - PI / 2.0)
		draw_line(middle + way * 24.0, middle + way * RADIUS, Color(1, 1, 1, 0.75), 1.6, true)
		if _states[i].mark == Mark.LOST:
			_paint_slice(i, Color(MARKS[Mark.LOST], 0.28))
	if _hovered >= 0 and _hovered != picked:
		_paint_slice(_hovered, Color(1, 1, 1, 0.35))
	_paint_slice(picked, Color(Kit.RING, 0.32))
	_ring_slice(picked)
	draw_circle(middle, 17.0, Color.WHITE, true, -1.0, true)
	draw_texture_rect(Kit.glyph(&"home"), Rect2(middle - Vector2.ONE * 11.0, Vector2.ONE * 22.0), false)
	for i in 8:
		_draw_chip(i, middle + _way(i) * (RADIUS - 44.0))


func _slice_points(at: int) -> PackedVector2Array:
	var middle := size / 2.0
	var points := PackedVector2Array([middle])
	for i in 13:
		points.append(middle + Vector2.from_angle((at - 0.5 + i / 12.0) * SLICE - PI / 2.0) * RADIUS)
	return points


func _paint_slice(at: int, color: Color) -> void:
	draw_colored_polygon(_slice_points(at), color)


func _ring_slice(at: int) -> void:
	var points := _slice_points(at)
	points.append(points[0])
	draw_polyline(points, Kit.RING, 3.0, true)


## ป้ายขาวของทิศ บรรทัดบนคือชื่อหรือจำนวนคน ล่างคือแถบ
func _draw_chip(at: int, middle: Vector2) -> void:
	var state := _states[at]
	var color := MARKS[state.mark]
	var box := StyleBoxFlat.new()
	box.bg_color = Color(1, 1, 1, 0.94)
	box.set_corner_radius_all(8)
	box.shadow_color = Color(0, 0, 0, 0.14)
	box.shadow_size = 2
	box.anti_aliasing_size = 0.7
	if state.mark != Mark.FREE:
		box.border_color = color
		box.set_border_width_all(2)
	var rect := Rect2(middle - CHIP / 2.0, CHIP)
	draw_style_box(box, rect)
	var font := get_theme_default_font()
	var text: String = [SIDES.get(at, "%d%%" % roundi(state.part * 100.0)), "ลงชื่อ %d" % state.people, "ไป %d คน" % state.people, "หาย %d คน" % state.people][state.mark]
	draw_string(font, Vector2(rect.position.x, rect.position.y + 17.0), text, HORIZONTAL_ALIGNMENT_CENTER, CHIP.x, 13, Kit.INK if state.mark == Mark.FREE else color)
	var track := Rect2(rect.position + Vector2(9.0, 23.0), Vector2(CHIP.x - 18.0, 5.0))
	draw_rect(track, Kit.EDGE)
	draw_rect(Rect2(track.position, Vector2(track.size.x * clampf(state.part, 0.0, 1.0), track.size.y)), Kit.BARS[&"green"] if state.mark == Mark.FREE else color)
