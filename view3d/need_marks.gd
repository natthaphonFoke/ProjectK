class_name NeedMarks
extends CanvasLayer
## ไอคอนเหนือหลังคาของทุกหลังที่ขาดอะไรอยู่ (sim/lacks.gd) ลอยตามอาคารบนจอ อยู่ใต้หน้าจอเมนู
## ชี้ที่ไอคอนแล้วขึ้นชื่ออาคารกับประโยคบอก อาคารที่ไม่ใช่บ้านมีตราบอกชนิดด้วย (BuildingSign)

const REFRESH_SECONDS := 0.5
## ไกลกว่านี้ไอคอนเล็กลงตามระยะ และไกลสุดเหลือเท่าไร
const NEAR := 46.0
const SMALLEST := 0.62
## ไอคอนที่ใกล้กันกว่านี้เหลืออันเดียว มองไกลจึงไม่รก ซูมเข้าแล้วแยกออกมาเอง
const APART := 30.0
## ตราของอาคารที่อยู่ชิดกันขยับออกข้างได้ทีละเท่านี้ ถ้ายังทับกันอยู่จึงซ่อน
const SIDESTEPS: Array[float] = [0.0, 1.0, -1.0, 2.0, -2.0]
const SIGN_ROOM := Vector2(30, 34)

var _sim: Simulation
var _buildings: Dictionary[int, BuildingView3D]
var _marks: Dictionary[int, NeedMark] = {}
var _signs: Dictionary[int, BuildingSign] = {}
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
		mark.scale = Vector2.ONE * _size_at(camera, view)
		mark.position = top - mark.pivot_offset + Vector2(0, sway)
		if mark.is_under(mouse):
			pointed = id
	pointed = _place_signs(camera, taken, mouse, pointed, delta)
	_show_bubble(pointed if get_viewport().gui_get_hovered_control() == null else -1)


static func _size_at(camera: Camera3D, view: BuildingView3D) -> float:
	return clampf(NEAR / camera.global_position.distance_to(view.crown()), SMALLEST, 1.0)


## ตราหลบป้ายแจ้งเตือนและหลบกันเอง คืนอาคารที่เมาส์ชี้
func _place_signs(camera: Camera3D, taken: PackedVector2Array, mouse: Vector2, pointed: int, delta: float) -> int:
	var spots := taken.duplicate()
	for id in _signs:
		var sign := _signs[id]
		var view: BuildingView3D = _buildings.get(id)
		var was_visible := sign.visible
		sign.visible = BuildingSign.is_shown and view != null and view.visible and not camera.is_position_behind(view.crown())
		if not sign.visible:
			continue
		var top := camera.unproject_position(view.crown())
		var scale_now := _size_at(camera, view)
		var room := SIGN_ROOM * scale_now
		var free := INF
		for step in SIDESTEPS:
			var spot := top + Vector2(step * room.x, 0)
			var is_taken := false
			for other in spots:
				if absf(other.x - spot.x) < room.x * 0.98 and absf(other.y - spot.y) < room.y:
					is_taken = true
					break
			if not is_taken:
				free = step * room.x
				spots.append(spot)
				break
		sign.visible = free != INF and HudRoom.is_free(Rect2(top + Vector2(free, 0) - Vector2(18, 44) * scale_now, Vector2(36, 44) * scale_now))
		if not sign.visible:
			continue
		# เลื่อนไปที่ใหม่อย่างนุ่มนวลตอนกล้องหมุน
		sign.aside = lerpf(sign.aside, free, 1.0 - exp(-12.0 * delta)) if was_visible else free
		sign.scale = Vector2.ONE * scale_now
		sign.position = top + Vector2(sign.aside, 0) - sign.pivot_offset
		if pointed < 0 and sign.is_under(mouse):
			pointed = id
	return pointed


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var lacks := Lacks.survey(_sim)
	for id: int in _marks.keys():
		if not lacks.has(id):
			_marks[id].queue_free()
			_marks.erase(id)
	_refresh_signs()
	for id in lacks:
		if not _marks.has(id):
			_marks[id] = NeedMark.new()
			add_child(_marks[id])
		_marks[id].tell(lacks[id].kind, lacks[id].goods, _sim.town.buildings[id].progress())


func _refresh_signs() -> void:
	for id: int in _signs.keys():
		if not _sim.town.buildings.has(id):
			_signs[id].queue_free()
			_signs.erase(id)
	for id in _sim.town.buildings:
		var building := _sim.town.buildings[id]
		if not _signs.has(id) and building.is_done() and BuildingSign.has(building.type):
			var sign := BuildingSign.new(building.type)
			_signs[id] = sign
			add_child(sign)
			# อยู่ใต้ป้ายแจ้งเตือน
			move_child(sign, 0)


func _show_bubble(id: int) -> void:
	_bubble.visible = id >= 0
	if id < 0:
		return
	var mark: Control = _marks[id] if _marks.has(id) and _marks[id].visible else _signs.get(id)
	if mark == null or not _sim.town.buildings.has(id):
		_bubble.hide()
		return
	_title.text = _sim.town.name_of(_sim.town.buildings[id])
	_line.text = mark.text if mark is NeedMark else ""
	_line.visible = not _line.text.is_empty()
	_bubble.reset_size()
	var room := get_viewport().get_visible_rect().size - _bubble.size
	var at := mark.position + mark.pivot_offset + Vector2(-_bubble.size.x / 2.0, -mark.size.y * mark.scale.y - _bubble.size.y - 6.0)
	_bubble.position = at.clamp(Vector2.ZERO, room)
