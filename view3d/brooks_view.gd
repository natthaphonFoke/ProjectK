class_name BrooksView
extends Node3D
## ลำธารเล็กของ Soils: น้ำไหลตามร่อง น้ำตกบางๆ ตรงขอบผา หินกับกกริมตลิ่ง
## ลอดหายไปใต้ถนนและอาคาร

const WIDTHS := Vector2(0.36, 0.66)
## ผิวน้ำต่ำกว่าที่ราบเท่านี้
const SURFACE := 0.17
const FALL_WIDTH := 0.95
## น้ำตกออกมาหน้าหินเท่านี้
const FALL_OUT := 0.42
const STONE_CHANCE := 0.36
const REED_CHANCE := 0.16
const SEEN := 170.0

var _sim: Simulation
var _soils: Soils
## ที่เก็บชิ้นของแต่ละสาย และท่อนที่ถูกทับตอนวาด
var _holders: Dictionary[Brooks.Brook, Node3D] = {}
var _covers: Dictionary[Brooks.Brook, Array] = {}
## ช่องที่พื้นเปลี่ยนตั้งแต่วาดครั้งก่อน ว่างคือวาดทุกสาย
var _touched: Dictionary[Vector2i, bool] = {}


func setup(sim: Simulation, soils: Soils) -> void:
	_sim = sim
	_soils = soils
	if sim.world.is_vast():
		for brook in soils.brooks:
			for point in brook.points:
				var region := Nearby.region_of(Vector2i(point.round()))
				if brook not in _passing.get_or_add(region, []):
					_passing[region].append(brook)
		return
	reshape()


## โลกใบใหญ่วาดสายที่ผ่านผืนรอบกล้อง ผืน -> ลำธาร
var _passing: Dictionary[Vector2i, Array] = {}


func show_region(region: Vector2i) -> void:
	for brook: Brooks.Brook in _passing.get(region, []):
		if not _holders.has(brook):
			_raise(brook)


## เก็บสายที่ไม่เหลือผืนไหนใช้
func drop_region(region: Vector2i, nearby: Nearby) -> void:
	for brook: Brooks.Brook in _passing.get(region, []):
		if _holders.has(brook) and not brook.points.size() == 0 and not _passing.keys().any(func(other: Vector2i) -> bool: return other != region and nearby.has(other) and brook in _passing[other]):
			_holders[brook].queue_free()
			_holders.erase(brook)
			_covers.erase(brook)


## จุดที่ลำธารตกผาจริง -1 คือไม่มี หรือมีของทับอยู่
static func fall_of(brook: Brooks.Brook) -> int:
	if brook.fall < 0:
		return -1
	var best := -1
	var most := 0.0
	for i in range(maxi(0, brook.fall - 6), mini(brook.points.size() - 1, brook.fall + 7)):
		var drop := Grid3D.height_at(brook.points[i]) - Grid3D.height_at(brook.points[i + 1])
		if drop > most:
			most = drop
			best = i
	return best if best >= 0 and not brook.covered[best] and not brook.covered[best + 1] else -1


## วาดใหม่ทั้งหมด ใช้ตอนเริ่ม เมื่อผู้เล่นปรับที่ดิน และเมื่อมีของมาทับลำธาร
## บอกช่องที่เปลี่ยนผ่าน touch() ไว้ก่อน จะวาดใหม่เฉพาะสายที่ผ่านแถวนั้นหรือถูกทับเพิ่ม
func reshape() -> void:
	for brook: Brooks.Brook in _holders.keys():
		if brook not in _soils.brooks:
			_holders[brook].queue_free()
			_holders.erase(brook)
			_covers.erase(brook)
	for brook in _soils.brooks:
		if _holders.has(brook) and not _touched.is_empty() and _covers[brook] == brook.covered and not _is_touched(brook):
			continue
		if _sim.world.is_vast() and not _holders.has(brook):
			continue
		_raise(brook)
	_touched.clear()


func _raise(brook: Brooks.Brook) -> void:
	if _holders.has(brook):
		_holders[brook].queue_free()
	var holder := Node3D.new()
	add_child(holder)
	_holders[brook] = holder
	_covers[brook] = brook.covered.duplicate()
	_draw(brook, holder)


func touch(cells: Array[Vector2i]) -> void:
	for cell in cells:
		_touched[cell] = true


func _is_touched(brook: Brooks.Brook) -> bool:
	for point in brook.points:
		if _touched.has(Vector2i(point.round())):
			return true
	return false


func _draw(brook: Brooks.Brook, holder: Node3D) -> void:
	var water := SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	var falls := SurfaceTool.new()
	falls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_falls := false
	var stones: Dictionary[StringName, Array] = {}
	var reeds: Array[Transform3D] = []
	var count := brook.points.size()
	var fall := fall_of(brook)
	if fall >= 0:
		var level := _level(brook.points[mini(fall + 4, count - 1)])
		var out := Vector3(brook.out.x, 0, brook.out.y)
		var edge := Vector3(brook.points[fall].x, 0, brook.points[fall].y) * Grid3D.CELL
		HighWater.add_fall(falls, edge + out * FALL_OUT, out, (level + 1) * Relief.RISE - SURFACE + 0.02, level * Relief.RISE - SURFACE, FALL_WIDTH, FALL_OUT + 0.7, hash(edge))
		has_falls = true
	var from := 0
	while from < count:
		var to := from
		while to < count and brook.covered[to] == brook.covered[from] and not (to == fall + 1 and from <= fall and fall >= 0):
			to += 1
		if not brook.covered[from] and to - from > 1:
			# ปลายแถบมุดใต้ดินต่อไปอีกหน่อย ปากท่อจึงไม่เห็นรอยตัด
			var under := 0 if fall >= 0 and from == fall + 1 else 2
			var beyond := 0 if fall >= 0 and to == fall + 1 else 2
			_lay(water, brook, maxi(0, from - under), mini(count, to + beyond), fall)
		from = to
	_dress(brook, fall, stones, reeds)
	_show(holder, water.commit(), Look.brook())
	if has_falls:
		_show(holder, falls.commit(), Look.fall())
	Rocks.spread(holder, stones)
	var blocks: Dictionary[Vector2i, Array] = {}
	for reed in reeds:
		blocks.get_or_add(Vector2i((Vector2(reed.origin.x, reed.origin.z) / Rocks.BLOCK).floor()), []).append(reed)
	for block in blocks:
		var here: Array[Transform3D] = []
		here.assign(blocks[block])
		var colors: Array[Color] = []
		colors.resize(here.size())
		colors.fill(Color.WHITE)
		var many := Look.scatter_mesh(holder, HomeBuilder.mesh_of(&"l_reeds"), here, colors, BuildingModels.thing_material())
		many.visibility_range_end = Rocks.SMALL_SEEN
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _level(point: Vector2) -> int:
	return _sim.world.level_at(Vector2i(point.round()))


func _show(holder: Node3D, mesh: Mesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = SEEN * 2.0
	holder.add_child(node)


## แถบน้ำตามเส้นโค้ง กว้างขึ้นเมื่อไหลไกลออกไป UV.x ข้ามลำธาร UV.y ระยะตามน้ำ UV2.x ความกว้าง
func _lay(tool: SurfaceTool, brook: Brooks.Brook, from: int, to: int, fall: int) -> void:
	var count := brook.points.size()
	var rows: Array[Array] = []
	for i in range(from, to):
		var along := (brook.points[mini(i + 2, count - 1)] - brook.points[maxi(i - 2, 0)]).normalized()
		var half := lerpf(WIDTHS.x, WIDTHS.y, minf(1.0, i / 40.0)) * (0.90 + 0.20 * sin(i * 0.19 + brook.points[0].x) + 0.07 * sin(i * 0.9))
		half *= brook.strength(i)
		var level := _level(brook.points[i])
		if fall >= 0 and i > fall and i < fall + 5:
			level = _level(brook.points[mini(fall + 5, count - 1)])
		# ลงไปหาผิวของแหล่งน้ำใหญ่ที่ปลายทาง
		var y := level * Relief.RISE - lerpf(SURFACE, -GroundView.WATER_HEIGHT + 0.03, smoothstep(count - 7.0, count - 2.0, i))
		rows.append([Vector3(brook.points[i].x * Grid3D.CELL, y, brook.points[i].y * Grid3D.CELL), Vector3(-along.y, 0, along.x) * half, i * Brooks.BEAT * Grid3D.CELL, half])
	tool.set_normal(Vector3.UP)
	for i in rows.size() - 1:
		var a := rows[i]
		var b := rows[i + 1]
		for corner: Array in [[a, -1.0], [a, 1.0], [b, 1.0], [a, -1.0], [b, 1.0], [b, -1.0]]:
			tool.set_uv(Vector2(corner[1], corner[0][2]))
			tool.set_uv2(Vector2(corner[0][3], 0.0))
			tool.add_vertex(corner[0][0] + corner[0][1] * corner[1])


## หินก้อนมนกับกกริมตลิ่ง หินขนาบสองข้างน้ำตกและปากท่อใต้ถนน
func _dress(brook: Brooks.Brook, fall: int, stones: Dictionary[StringName, Array], reeds: Array[Transform3D]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(brook.points[0]) + 9
	var count := brook.points.size()
	# ต้นน้ำผุดจากใต้โขดหิน
	if not brook.covered[0]:
		for angle: float in [0.4, 1.9, 3.3, 5.0]:
			_put_stone(stones, brook.points[0] + Vector2.from_angle(angle) * rng.randf_range(0.16, 0.30), rng.randf_range(0.45, 0.8), rng)
	for i in count - 2:
		var is_mouth := brook.covered[i] != brook.covered[i + 1]
		var is_foot := fall >= 0 and i == fall + 3
		var pick := rng.randf()
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var size := rng.randf_range(0.28, 0.58)
		var far := rng.randf_range(0.40, 0.56)
		if brook.covered[i] and not is_mouth:
			continue
		var along := (brook.points[mini(i + 2, count - 1)] - brook.points[maxi(i - 2, 0)]).normalized()
		var across := Vector2(-along.y, along.x)
		if is_mouth or is_foot:
			for way: float in [-1.0, 1.0]:
				_put_stone(stones, brook.points[i] + across * way * 0.42, rng.randf_range(0.42, 0.66), rng)
			if is_mouth:
				# หินทับหลังปากท่อ
				var dry := brook.points[i] if brook.covered[i] else brook.points[i + 1]
				for way: float in [-0.17, 0.17]:
					_put_stone(stones, dry + across * way, rng.randf_range(0.28, 0.36), rng)
		elif i % 2 == 0 and pick < STONE_CHANCE and (fall < 0 or absi(i - fall) > 3):
			_put_stone(stones, brook.points[i] + across * side * far, size, rng)
		elif i % 2 == 0 and pick > 1.0 - REED_CHANCE:
			var at := brook.points[i] + across * side * 0.38
			reeds.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 0.9)), Grid3D.to_world(at)))


func _put_stone(stones: Dictionary[StringName, Array], at: Vector2, size: float, rng: RandomNumberGenerator) -> void:
	var part := StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS) if rng.randf() < 0.7 else "r_pebbles_%d" % (rng.randi() % Rocks.PEBBLES))
	stones.get_or_add(part, []).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size * (1.0 if part.begins_with("r_b") else 1.7)), Grid3D.to_world(at) - Vector3.UP * 0.06))
