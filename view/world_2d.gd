extends Node2D
## ภาพ 2D ของเมือง มีเมธอดชุดเดียวกับ view3d/world_3d.gd ให้ view/main.gd เรียก

@onready var _town_view: TownView = $Town
@onready var _cursor: CellCursor = $Cursor
@onready var _camera: GameCamera = $Camera
var _sim: Simulation
var _followed: Villager
var _danger := DangerView.new()


## info คือข้อมูลที่ view_state() เคยคืนไว้ ว่างเปล่าถ้าเป็นเมืองใหม่
func setup(sim: Simulation, build: BuildController, info: Dictionary) -> void:
	_sim = sim
	$Map.setup(sim.world)
	$Zones.zones = sim.zones
	$Roads.town = sim.town
	_town_view.setup(sim)
	$Preview.controller = build
	_danger.sim = sim
	add_child(_danger)
	_camera.position = info.get("camera", Iso.cell_to_world(sim.world.size / 2))
	_camera.zoom = info.get("zoom", Vector2.ONE)


func view_state() -> Dictionary:
	return {"camera": _camera.position, "zoom": _camera.zoom}


func hovered_cell() -> Vector2i:
	return Iso.world_to_cell(get_global_mouse_position())


func hovered_villager() -> Villager:
	return _town_view.villager_near(get_global_mouse_position())


func show_villagers(fraction: float, delta: float) -> void:
	_town_view.show_villagers(fraction, delta)
	if _followed:
		_camera.position = Iso.cell_to_world(_followed.position)
	var cell := hovered_cell()
	_cursor.visible = _sim.world.in_bounds(cell)
	_cursor.position = Iso.cell_to_world(cell)


## ให้กล้องตามคน null คือเลิกตาม
func watch(villager: Villager, following: bool) -> void:
	_followed = villager if following else null


## ภาพ 2D ไม่มีเส้นรอบบ้านที่เลือก
func choose(_building: Building) -> void:
	pass


func go_home() -> void:
	look_at_cell(_sim.world.size / 2)


func look_at_cell(cell: Vector2i) -> void:
	_followed = null
	_camera.position = Iso.cell_to_world(cell)


## เกม 2D ไม่มีแสงตามเวลา
func time_note() -> String:
	return ""
