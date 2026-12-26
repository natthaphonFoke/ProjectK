extends Node2D

const MAP_SIZE := Vector2i(64, 64)
const MAP_SEED := 1
const TERRAIN_NAMES: Dictionary[int, String] = {
	WorldMap.Terrain.GRASS: "ทุ่งหญ้า",
	WorldMap.Terrain.FOREST: "ป่า",
	WorldMap.Terrain.ROCK: "หิน",
	WorldMap.Terrain.WATER: "น้ำ",
}

var world := WorldMap.new(MAP_SIZE, MAP_SEED)
var town := Town.new(world)

@onready var _map: MapView = $Map
@onready var _town_view: TownView = $Town
@onready var _build: BuildController = $Build
@onready var _build_bar: BuildBar = $UI/BuildBar
@onready var _stock_bar: StockBar = $UI/StockBar
@onready var _cursor: CellCursor = $Cursor
@onready var _camera: GameCamera = $Camera
@onready var _info: Label = $UI/Info


func _ready() -> void:
	_map.world = world
	_map.queue_redraw()
	town.place_building(BuildingTypes.TOWN_HALL, MAP_SIZE / 2 - Vector2i.ONE)
	_town_view.town = town
	_build.town = town
	_build_bar.setup(_build)
	_stock_bar.setup(town.stock)
	_camera.position = Iso.cell_to_world(MAP_SIZE / 2)


func _process(_delta: float) -> void:
	var cell := Iso.world_to_cell(get_global_mouse_position())
	_cursor.visible = world.in_bounds(cell)
	_cursor.position = Iso.cell_to_world(cell)
	_info.text = "%s  %s" % [cell, TERRAIN_NAMES[world.terrain_at(cell)]] if _cursor.visible else ""
	var problem := _build.problem_text()
	if problem:
		_info.text += "\n" + problem
