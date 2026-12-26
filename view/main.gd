extends Node2D

const MAP_SIZE := Vector2i(64, 64)
const MAP_SEED := 1
const TERRAIN_NAMES: Dictionary[int, String] = {
	WorldMap.Terrain.GRASS: "ทุ่งหญ้า",
	WorldMap.Terrain.FOREST: "ป่า",
	WorldMap.Terrain.ROCK: "หิน",
	WorldMap.Terrain.WATER: "น้ำ",
}

var sim := Simulation.new(MAP_SIZE, MAP_SEED)
var _pending_time := 0.0

@onready var _map: MapView = $Map
@onready var _zones: ZoneView = $Zones
@onready var _roads: RoadView = $Roads
@onready var _town_view: TownView = $Town
@onready var _build: BuildController = $Build
@onready var _build_bar: BuildBar = $UI/BuildBar
@onready var _stock_bar: StockBar = $UI/StockBar
@onready var _cursor: CellCursor = $Cursor
@onready var _camera: GameCamera = $Camera
@onready var _info: Label = $UI/Info


func _ready() -> void:
	_map.setup(sim.world)
	_zones.zones = sim.zones
	_roads.town = sim.town
	_town_view.setup(sim)
	_build.sim = sim
	_build_bar.setup(_build)
	_stock_bar.setup(sim.town.stock)
	_camera.position = Iso.cell_to_world(MAP_SIZE / 2)


func _process(delta: float) -> void:
	# จำกัดเวลาที่ไล่ตาม กันเกมค้างหลังเครื่องกระตุก
	_pending_time = minf(_pending_time + delta, 0.5)
	while _pending_time >= Simulation.STEP:
		_pending_time -= Simulation.STEP
		sim.tick()
	_town_view.show_villagers(_pending_time / Simulation.STEP)
	_update_info()


func _update_info() -> void:
	var cell := Iso.world_to_cell(get_global_mouse_position())
	_cursor.visible = sim.world.in_bounds(cell)
	_cursor.position = Iso.cell_to_world(cell)
	_info.text = "%s  %s" % [cell, TERRAIN_NAMES[sim.world.terrain_at(cell)]] if _cursor.visible else ""
	if sim.world.remaining_at(cell) > 0:
		_info.text += " (%s เหลือ %d)" % [Goods.NAMES[sim.world.goods_at(cell)], sim.world.remaining_at(cell)]
	var villager := _town_view.villager_near(get_global_mouse_position())
	if villager:
		_info.text += "\n%s: %s" % [villager.name, _activity(villager)]
	var problem := _build.problem_text()
	if problem:
		_info.text += "\n" + problem


func _activity(villager: Villager) -> String:
	match villager.task:
		Villager.Task.GO_TO_WORK:
			return "กำลังไปเก็บ" + Goods.NAMES[sim.world.goods_at(villager.work_cell)]
		Villager.Task.GATHER:
			return "กำลังเก็บ" + Goods.NAMES[sim.world.goods_at(villager.work_cell)]
		Villager.Task.HAUL:
			var load_text := "%s %d" % [Goods.NAMES[villager.carried_kind], villager.carried]
			return ("กำลังขน" if villager.is_walking() else "รอส่ง") + load_text
	return "กำลังเดินเล่น" if villager.is_walking() else "ยืนพัก"
