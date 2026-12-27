class_name ForestView
extends Node2D
## วาดต้นไม้บนช่องป่า อยู่ใต้ TownView เพื่อเรียงหน้าหลังกับอาคารและชาวบ้าน
## ช่องที่ x + y เท่ากันอยู่แถวเดียวกันบนจอ จึงใช้หนึ่งโหนดต่อแถวแทนหนึ่งโหนดต่อต้น

const PINE := preload("res://assets/nature/pine.png")
## ต้นไม้อยู่ค่อนไปด้านหลังช่อง คนที่ทำงานในช่องนั้นจึงยืนหน้าต้นไม้
const BACK := 7.0
const MARKED_COLOR := Color(1.35, 1.2, 0.75)

var _world: WorldMap
var _zones: WorkZones
var _rows: Array[Node2D] = []


func setup(world: WorldMap, zones: WorkZones) -> void:
	_world = world
	_zones = zones
	y_sort_enabled = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for sum in world.size.x + world.size.y - 1:
		var row := Node2D.new()
		row.position.y = sum * Iso.HALF.y - BACK
		row.draw.connect(_draw_row.bind(row, sum))
		_rows.append(row)
		add_child(row)
	world.terrain_changed.connect(func(cell: Vector2i) -> void: _rows[cell.x + cell.y].queue_redraw())
	world.land_changed.connect(func(cells: Array[Vector2i]) -> void:
		for cell in cells:
			_rows[cell.x + cell.y].queue_redraw())
	zones.changed.connect(func() -> void:
		for row in _rows:
			row.queue_redraw())


func _draw_row(row: Node2D, sum: int) -> void:
	for x in range(maxi(0, sum - _world.size.y + 1), mini(sum, _world.size.x - 1) + 1):
		var cell := Vector2i(x, sum - x)
		if _world.terrain_at(cell) != WorldMap.Terrain.FOREST:
			continue
		# ความต่างของแต่ละต้นมาจากพิกัด วาดใหม่กี่ครั้งก็เหมือนเดิม
		var look := hash(cell)
		var size := PINE.get_size() / BuildingView.ART_SCALE * (0.8 + (look % 100) / 250.0)
		var foot := Vector2(Iso.cell_to_world(cell).x + (look / 100) % 17 - 8, 0)
		var shade := 1.1 + ((look / 2000) % 100) / 400.0
		var color := Color(shade, shade, shade)
		if _zones.has(cell):
			color *= MARKED_COLOR
		row.draw_set_transform(foot, 0.0, Vector2(1.0, 0.5))
		row.draw_circle(Vector2.ZERO, size.x * 0.32, Color(0, 0, 0, 0.25))
		row.draw_set_transform(foot, 0.0, Vector2(-1.0 if look % 2 else 1.0, 1.0))
		row.draw_texture_rect(PINE, Rect2(-size.x / 2.0, -size.y, size.x, size.y), false, color)
	row.draw_set_transform(Vector2.ZERO)
