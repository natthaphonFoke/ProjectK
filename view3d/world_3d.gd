class_name World3DView
extends Node3D
## ภาพ 3D ของเมือง มีเมธอดชุดเดียวกับ view/world_2d.gd ให้ view/main.gd เรียก
## ปุ่ม T เปลี่ยนเวลากลางวัน เย็น กลางคืน (ยังเป็นแค่ภาพ ไม่มีผลกับเกม)

const ZONE_COLOR := Color(1.0, 0.85, 0.3)
const GHOST_OK := Color(0.45, 1.0, 0.45, 0.45)
const GHOST_BAD := Color(1.0, 0.25, 0.2, 0.5)
## ระยะบนจอที่ถือว่าชี้โดนคน
const PICK_PIXELS := 26.0

var camera := GameCamera3D.new()
var daylight := Daylight.new()
var _sim: Simulation
var _build: BuildController
var _ground := GroundView.new()
var _zones := MarksView.new(0.035)
var _preview := MarksView.new(0.055)
var _cursor := MarksView.new(0.045)
var _cursor_cell := Vector2i(-9999, -9999)
var _buildings: Dictionary[int, BuildingView3D] = {}
var _villagers: Array[VillagerView3D] = []
var _yards: Dictionary[Vector2i, YardView3D] = {}
var _ghost: Node3D
## ชนิด แบบ และขนาดของตัวอย่างที่แสดงอยู่
var _ghost_kind: Array = []
var _ghost_overlay := StandardMaterial3D.new()


## info คือข้อมูลที่ view_state() เคยคืนไว้ ว่างเปล่าถ้าเป็นเมืองใหม่
func setup(sim: Simulation, build: BuildController, info: Dictionary) -> void:
	_sim = sim
	_build = build
	add_child(daylight)
	_ground.setup(sim)
	add_child(_ground)
	var nature := NatureView.new()
	add_child(nature)
	nature.setup(sim)
	for marks: MarksView in [_zones, _cursor, _preview]:
		add_child(marks)
	_ghost_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	camera.limit = Vector2(sim.world.size) * Grid3D.CELL
	var view: Dictionary = info.get("camera3d", {})
	camera.focus = view.get("focus", Vector3(camera.limit.x, 0, camera.limit.y) / 2.0)
	camera.yaw = view.get("yaw", GameCamera3D.HOME_YAW)
	camera.pitch = view.get("pitch", GameCamera3D.HOME_PITCH)
	camera.distance = view.get("distance", GameCamera3D.HOME_DISTANCE)
	add_child(camera)
	camera.snap()
	camera.make_current()
	for villager in sim.villagers:
		_add_villager(villager)
	sim.villager_joined.connect(_add_villager)
	sim.villager_died.connect(_remove_villager)
	_sync_buildings(false)
	sim.town.changed.connect(_sync_buildings.bind(true))
	sim.zones.changed.connect(_show_zones)
	_show_zones()
	build.preview_changed.connect(_show_preview)


func view_state() -> Dictionary:
	return {"camera3d": {
		"focus": camera.focus, "yaw": camera.yaw, "pitch": camera.pitch, "distance": camera.distance}}


func hovered_cell() -> Vector2i:
	var mouse := get_viewport().get_mouse_position()
	return Grid3D.to_cell(Grid3D.ground_point(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)))


func hovered_villager() -> Villager:
	var mouse := get_viewport().get_mouse_position()
	var nearest: Villager = null
	var best := PICK_PIXELS
	for view in _villagers:
		var middle := view.position + Vector3(0, 0.6, 0)
		if camera.is_position_behind(middle):
			continue
		var gap := camera.unproject_position(middle).distance_to(mouse)
		if gap < best:
			best = gap
			nearest = view.villager
	return nearest


func show_villagers(fraction: float, delta: float) -> void:
	for view in _villagers:
		view.show_at(fraction, delta, camera.is_position_in_frustum(view.position))
	daylight.follow(camera.distance)
	for yard: YardView3D in _yards.values():
		yard.show_at(get_process_delta_time())
	var cell := hovered_cell()
	if cell != _cursor_cell:
		_cursor_cell = cell
		var marks: Array[Dictionary] = []
		if _sim.world.in_bounds(cell):
			marks.append({"rect": Rect2i(cell, Vector2i.ONE), "color": Color(1, 1, 1, 0.8), "filled": false})
		_cursor.show_marks(marks)


func set_time(time: Daylight.Phase) -> void:
	daylight.set_time(time)
	for view: BuildingView3D in _buildings.values():
		_light(view)
	for yard: YardView3D in _yards.values():
		yard.set_power(daylight.lamp_power)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_T:
		set_time((daylight.time + 1) % Daylight.Phase.size() as Daylight.Phase)


func _light(view: BuildingView3D) -> void:
	view.lamp.light_energy = daylight.lamp_power
	view.lamp.visible = daylight.lamp_power > 0.0 and view.building.connected


func _add_villager(villager: Villager) -> void:
	var view := VillagerView3D.new(villager, _sim)
	_villagers.append(view)
	add_child(view)


func _remove_villager(villager: Villager) -> void:
	for view: VillagerView3D in _villagers.filter(func(v: VillagerView3D) -> bool: return v.villager == villager):
		_villagers.erase(view)
		view.queue_free()


func _sync_buildings(animate: bool) -> void:
	for id: int in _buildings.keys():
		if not _sim.town.buildings.has(id):
			_buildings[id].queue_free()
			_buildings.erase(id)
	for id in _sim.town.buildings:
		var is_new := not _buildings.has(id)
		if is_new:
			_buildings[id] = BuildingView3D.new(_sim.town.buildings[id])
			add_child(_buildings[id])
		_buildings[id].refresh()
		_light(_buildings[id])
		if is_new and animate:
			_buildings[id].rise()
	for yard: YardView3D in _yards.values():
		yard.queue_free()
	_yards.clear()
	for yard in _sim.town.yards:
		var view := YardView3D.new(yard, _sim)
		view.set_power(daylight.lamp_power)
		_yards[yard.cell] = view
		add_child(view)


func _show_zones() -> void:
	var marks: Array[Dictionary] = []
	for cell in _sim.zones.cells():
		var rect := Rect2i(cell, Vector2i.ONE)
		marks.append({"rect": rect, "color": Color(ZONE_COLOR, 0.20), "filled": true})
		marks.append({"rect": rect, "color": Color(ZONE_COLOR, 0.55), "filled": false})
	_zones.show_marks(marks)


func _show_preview() -> void:
	_preview.show_marks(_build.marks())
	_ground.show_grid(_build.tool != BuildController.Tool.NONE)
	var planned := _build.planned_building()
	var kind := [planned.type, planned.variant] if planned else []
	if kind != _ghost_kind:
		_ghost_kind = kind
		if _ghost:
			_ghost.queue_free()
			_ghost = null
		if planned:
			_ghost = BuildingModels.create(planned)
			for mesh: MeshInstance3D in BuildingModels.meshes(_ghost):
				mesh.material_overlay = _ghost_overlay
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ghost)
	if planned:
		_ghost_overlay.albedo_color = GHOST_OK if _build.can_place() else GHOST_BAD
		_ghost.position = Grid3D.rect_center(planned.footprint())
		_ghost.rotation.y = planned.facing * PI / 2.0
