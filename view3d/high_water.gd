class_name HighWater
extends Node3D
## ลำธารและแอ่งบนที่สูง ซึ่งทะเลผืนใหญ่ของ GroundView ไปไม่ถึง และน้ำตกทุกแห่ง

## ผิวน้ำเลยเข้าไปใต้ตลิ่งเท่านี้ส่วนของช่อง
const UNDER_BANK := 0.42
const LIP := 0.30
const WIDTH := 1.72
## ผืนน้ำตกแบ่งกี่ท่อน
const FOLDS := 10
const FOAM := 9
const SEEN := 170.0

var _sim: Simulation


func setup(sim: Simulation) -> void:
	_sim = sim
	if not sim.world.is_vast():
		reshape()


## โลกใบใหญ่วาดทีละผืนรอบกล้อง
var _holders: Dictionary[Rect2i, Node3D] = {}


func show_area(area: Rect2i) -> void:
	drop_area(area)
	var holder := Node3D.new()
	add_child(holder)
	_holders[area] = holder
	_draw(area, holder)


func drop_area(area: Rect2i) -> void:
	if _holders.has(area):
		_holders[area].queue_free()
		_holders.erase(area)


## วาดใหม่ทั้งหมด ใช้ตอนเริ่มและเมื่อผู้เล่นปรับที่ดิน
func reshape() -> void:
	if _sim.world.is_vast():
		for area: Rect2i in _holders.keys():
			show_area(area)
		return
	for child in get_children():
		child.queue_free()
	_draw(Rect2i(Vector2i.ZERO, _sim.world.size), self)


func _draw(area: Rect2i, holder: Node3D) -> void:
	if Grid3D.relief == null:
		return
	var sim := _sim
	var pools := SurfaceTool.new()
	pools.begin(Mesh.PRIMITIVE_TRIANGLES)
	var falls := SurfaceTool.new()
	falls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_falls := false
	var has_pools := false
	for cell in Town.cells_in(area):
		if not sim.town.is_water(cell):
			continue
		if sim.world.level_at(cell) > 0:
			_add_pool(pools, cell)
			has_pools = true
		for step in Town.NEIGHBORS:
			var below := cell + step
			if sim.town.is_water(below) and sim.world.level_at(below) < sim.world.level_at(cell):
				_add_fall(falls, cell, step)
				has_falls = true
	if has_pools:
		_show(holder, pools.commit(), Look.water())
	if has_falls:
		_show(holder, falls.commit(), Look.fall())


static func surface_at(world: WorldMap, cell: Vector2i) -> float:
	return world.level_at(cell) * Relief.RISE + GroundView.WATER_HEIGHT


func _show(holder: Node3D, mesh: Mesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	if material == Look.water():
		WaterMirror.hide_from(node)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(node)


## แผ่นน้ำเต็มช่อง ยื่นเข้าใต้ตลิ่งเฉพาะด้านที่พื้นสูงเท่ากัน ไม่โผล่ออกจากหน้าผา
func _add_pool(tool: SurfaceTool, cell: Vector2i) -> void:
	var world := _sim.world
	var y := surface_at(world, cell)
	var reach: Array[float] = []
	# ปากน้ำตก: ตลิ่งข้างๆ ลาดลงไปแล้ว แผ่นน้ำจึงไม่ยื่นออกข้าง
	var under := 0.06 if Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return _sim.town.is_water(cell + step) and world.level_at(cell + step) < world.level_at(cell)) else UNDER_BANK
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var next := cell + step
		var is_bank := not _sim.town.is_water(next) and (world.level_at(next) >= world.level_at(cell))
		reach.append(0.5 + (under if is_bank else 0.0))
	var from := (Vector2(cell) - Vector2(reach[0], reach[2])) * Grid3D.CELL
	var to := (Vector2(cell) + Vector2(reach[1], reach[3])) * Grid3D.CELL
	tool.set_normal(Vector3.UP)
	for corner: Vector2 in [from, Vector2(to.x, from.y), to, from, to, Vector2(from.x, to.y)]:
		tool.add_vertex(Vector3(corner.x, y, corner.y))


func _add_fall(tool: SurfaceTool, cell: Vector2i, step: Vector2i) -> void:
	var world := _sim.world
	var edge := Vector3(cell.x + step.x * 0.5, 0, cell.y + step.y * 0.5) * Grid3D.CELL
	add_fall(tool, edge, Vector3(step.x, 0, step.y), surface_at(world, cell), surface_at(world, cell + step), WIDTH, 0.45, hash(cell))


## ม่านน้ำโค้งออกจากปากผาแล้วตกตรงถึงผิวน้ำล่าง edge คือกลางปากผา back คือน้ำบนผาเริ่มก่อนถึงปากเท่าไร
static func add_fall(tool: SurfaceTool, edge: Vector3, out: Vector3, high: float, low: float, width: float, back: float, seed_of: int) -> void:
	var drop := high - low
	var across := Vector3(-out.z, 0, out.x)
	var rows: Array[Vector3] = [edge - out * back + Vector3.UP * (high + 0.01)]
	for i in FOLDS + 1:
		var part := float(i) / FOLDS
		rows.append(edge + out * (LIP * 0.2 + (LIP + drop * 0.07) * sqrt(part)) + Vector3.UP * (high + 0.02 - (drop + 0.25) * pow(part, 1.25)))
	var run := 0.0
	for i in rows.size() - 1:
		var next := run + rows[i].distance_to(rows[i + 1])
		var normal := (rows[i + 1] - rows[i]).cross(across).normalized()
		normal *= signf(normal.dot(out + Vector3.UP))
		var half := across * width / 2.0 * (1.0 + 0.06 * i / rows.size())
		for corner: Array in [[rows[i] - half, 0.0, run], [rows[i] + half, 1.0, run], [rows[i + 1] + half, 1.0, next], [rows[i] - half, 0.0, run], [rows[i + 1] + half, 1.0, next], [rows[i + 1] - half, 0.0, next]]:
			tool.set_normal(normal)
			tool.set_uv(Vector2(corner[1], corner[2]))
			tool.set_uv2(Vector2(0.0, drop + 0.6))
			tool.add_vertex(corner[0])
		run = next
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_of
	var count := int((FOAM + drop * 1.5) * width / WIDTH) + 1
	for i in count:
		var side := lerpf(-1.0, 1.0, (i + 0.5) / count) * width * 0.55 + rng.randf_range(-0.12, 0.12)
		var middle := edge + across * side + out * (LIP + drop * 0.07 + rng.randf_range(-0.12, 0.42)) + Vector3.UP * (low + rng.randf_range(-0.05, 0.06))
		_add_puff(tool, middle, rng.randf_range(0.14, 0.27) * (1.0 + drop * 0.05), rng.randf())


## ฟองหนึ่งก้อน ครึ่งบนของทรงกลมเหลี่ยมๆ
static func _add_puff(tool: SurfaceTool, middle: Vector3, size: float, seed_of: float) -> void:
	const SIDES := 10
	for i in SIDES:
		var a := TAU * (i + seed_of) / SIDES
		var b := TAU * (i + 1 + seed_of) / SIDES
		var rings: Array[Vector3] = []
		for angle: float in [a, b]:
			for lift: Vector2 in [Vector2(1.0, 0.0), Vector2(0.72, 0.62)]:
				rings.append(Vector3(cos(angle) * lift.x, lift.y, sin(angle) * lift.x))
		for normal: Vector3 in [rings[0], rings[2], rings[3], rings[0], rings[3], rings[1], rings[1], rings[3], Vector3.UP * 0.9]:
			tool.set_normal(normal.normalized())
			tool.set_uv(Vector2(0.0, 0.35 + 0.65 * normal.y))
			tool.set_uv2(Vector2(1.0, seed_of))
			tool.add_vertex(middle + normal * size)
