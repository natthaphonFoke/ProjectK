class_name NeedMarks
extends CanvasLayer
## ไอคอนเหนือหลังคาของทุกหลังที่ขาดอะไรอยู่ (sim/lacks.gd) ลอยตามอาคารบนจอ อยู่ใต้หน้าจอเมนู
## ชี้ที่ไอคอนแล้วขึ้นชื่ออาคารกับประโยคบอก

const REFRESH_SECONDS := 0.5
## ไกลกว่านี้ไอคอนเล็กลงตามระยะ และไกลสุดเหลือเท่าไร
const NEAR := 46.0
const SMALLEST := 0.62
## ไอคอนที่ใกล้กันกว่านี้เหลืออันเดียว มองไกลจึงไม่รก ซูมเข้าแล้วแยกออกมาเอง
const APART := 30.0

var _sim: Simulation
var _buildings: Dictionary[int, BuildingView3D]
var _marks: Dictionary[int, NeedMark] = {}
var _until_refresh := 0.0
var _bubble := PanelContainer.new()
var _title := Label.new()
var _line := Label.new()


func _init(sim: Simulation, buildings: Dictionary[int, BuildingView3D]) -> void:
	_sim = sim
	_buildings = buildings
	# ภาพของเมืองอยู่ใต้ชั้น 0 เมนูอยู่ชั้น 1
	layer = 0
	_bubble.theme_type_variation = &"NotePanel"
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.z_index = 1
	_bubble.hide()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override(&"separation", 0)
	_title.add_theme_color_override(&"font_color", Kit.TITLE)
	rows.add_child(_title)
	rows.add_child(_line)
	_bubble.add_child(rows)
	add_child(_bubble)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var sway := sin(Time.get_ticks_msec() / 520.0) * 1.6
	var mouse := get_viewport().get_mouse_position()
	var pointed := -1
	var taken := PackedVector2Array()
	for id in _marks:
		var mark := _marks[id]
		var view: BuildingView3D = _buildings.get(id)
		mark.visible = view != null and view.visible and not camera.is_position_behind(view.crown())
		if not mark.visible:
			continue
		var top := camera.unproject_position(view.crown())
		mark.visible = HudRoom.is_free(Rect2(top - Vector2(18, 40), Vector2(36, 40)))
		for other in taken:
			if other.distance_squared_to(top) < APART * APART:
				mark.visible = false
				break
		if not mark.visible:
			continue
		taken.append(top)
		mark.scale = Vector2.ONE * clampf(NEAR / camera.global_position.distance_to(view.crown()), SMALLEST, 1.0)
		mark.position = top - mark.pivot_offset + Vector2(0, sway)
		if mark.is_under(mouse):
			pointed = id
	_show_bubble(pointed if get_viewport().gui_get_hovered_control() == null else -1)


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var lacks := Lacks.survey(_sim)
	for id: int in _marks.keys():
		if not lacks.has(id):
			_marks[id].queue_free()
			_marks.erase(id)
	for id in lacks:
		if not _marks.has(id):
			_marks[id] = NeedMark.new()
			add_child(_marks[id])
		_marks[id].tell(lacks[id].kind, lacks[id].goods, _sim.town.buildings[id].progress())


func _show_bubble(id: int) -> void:
	_bubble.visible = id >= 0
	if id < 0:
		return
	var mark := _marks[id]
	_title.text = _sim.town.name_of(_sim.town.buildings[id])
	_line.text = mark.text
	_bubble.reset_size()
	var room := get_viewport().get_visible_rect().size - _bubble.size
	var at := mark.position + mark.pivot_offset + Vector2(-_bubble.size.x / 2.0, -(NeedMark.ACROSS + NeedMark.TAIL) * mark.scale.y - _bubble.size.y - 6.0)
	_bubble.position = at.clamp(Vector2.ZERO, room)
