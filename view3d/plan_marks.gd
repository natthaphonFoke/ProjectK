class_name PlanMarks
extends CanvasLayer
## ป้ายเล็กเหนือตัวแบบที่มีคนเสนอ และเหนือไซต์ที่กำลังสร้าง บอกว่าเป็นอะไรและไปถึงไหนแล้ว
## ไซต์ที่ยังไม่มีใครลงแรงมีปุ่มย้ายที่ บ้านในย่านไม่ขึ้นป้าย เพราะมีหลายหลังพร้อมกัน

signal move_requested(site: Building)

const REFRESH_SECONDS := 0.4
const HIGH := 0.8
## ซูมออกไกลกว่านี้ป้ายหาย เหลือแต่ภาพเมือง
const FAR := 75.0

var _sim: Simulation
var _spot_of: Callable
var _plans: PlanView
var _idea: PanelContainer
var _until_refresh := 0.0
var _pills: Array[PanelContainer] = []
var _sites: Array[Building] = []
var _spots: Array[Vector3] = []


## spot_of(building) คืนจุดเหนือหลังคาของไซต์
func _init(sim: Simulation, spot_of: Callable, plans: PlanView) -> void:
	_plans = plans
	_sim = sim
	_spot_of = spot_of
	layer = 0
	_idea = _pill()


## ข้อเสนอที่กำลังรอคำตอบ เรื่องของหัวหน้าหมู่บ้านมาก่อน ว่างถ้าไม่มี
static func proposal(sim: Simulation) -> Dictionary:
	var top := sim.counsel.top()
	if not top.is_empty():
		return top if int(top.kind) in Counsel.BUILDS and top.cell != Town.NOWHERE else {}
	return sim.initiatives.pending


static func name_of(item: Dictionary) -> String:
	var target := StringName(item.get("target", &""))
	return BuildingTypes.NAMES.get(target, Decor.NAMES.get(target, ""))


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()
	var camera := get_viewport().get_camera_3d()
	_idea.visible = not _plans.title.is_empty()
	if _idea.visible:
		(_idea.get_child(0).get_child(0) as Label).text = _plans.title
		_idea.reset_size()
		_put(_idea, camera, _plans.top + Vector3.UP * HIGH)
	for i in _spots.size():
		_put(_pills[i], camera, _spots[i])


static func _put(pill: PanelContainer, camera: Camera3D, spot: Vector3) -> void:
	pill.visible = camera != null and not camera.is_position_behind(spot) and camera.global_position.distance_to(spot) < FAR
	if pill.visible:
		pill.position = (camera.unproject_position(spot) - Vector2(pill.size.x / 2.0, pill.size.y)).round()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	_sites = _sim.town.sites().filter(func(site: Building) -> bool: return not site.in_quarter and not site.awaits_ground)
	_spots.clear()
	for i in _sites.size():
		if _pills.size() <= i:
			_add_pill()
		var site := _sites[i]
		_spots.append(_spot_of.call(site) + Vector3.UP * HIGH)
		var row := _pills[i].get_child(0)
		var can_move := _sim.town.can_move_site(site)
		(row.get_child(0) as Label).text = BuildingTypes.name_of(site.type)
		(row.get_child(1) as Label).text = "กำลังเคลียร์พื้นที่" if _sim.town.is_wooded(site) else "รอคนมาสร้าง" if can_move else "%d%%" % int(site.progress() * 100.0)
		row.get_child(2).visible = can_move
		_pills[i].reset_size()
	for i in range(_sites.size(), _pills.size()):
		_pills[i].hide()


func _pill() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"PillPanel"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 6)
	row.add_child(Kit.title("", 13))
	row.add_child(Kit.label("", 12, Kit.SOFT))
	for part: Control in row.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)
	add_child(pill)
	return pill


func _add_pill() -> void:
	var pill := _pill()
	var at := _pills.size()
	var move := Kit.button("ย้าย", null, func() -> void: move_requested.emit(_sites[at]), 12)
	move.tooltip_text = "ยังไม่มีใครลงแรง ย้ายไปที่อื่นได้โดยไม่เสียของ"
	pill.get_child(0).add_child(move)
	_pills.append(pill)
