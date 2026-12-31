class_name TownTrees
extends Node3D
## ต้นไม้ในเมือง ขึ้นเองเมื่อบ้านสร้างเสร็จ: แทรกตามมุมระหว่างบ้าน หลังบ้าน และข้างทาง
## ตำแหน่งคิดจากผังเมืองทุกครั้ง จึงไม่ต้องบันทึก และไม่กีดขวางคนเดิน

## ย่านเขียวเป็นพุ่มกลม ย่านดอกไม้เป็นต้นสูงเพรียวสีชมพู เหลืองนวล และแทน
const GREENS: Array[Color] = [Color("7db56a"), Color("9cc268"), Color("68aa78"), Color("8dbb74")]
const BLOOMS: Array[Color] = [Color("ee95a6"), Color("e8a2b4"), Color("cdbb78"), Color("cfae92"), Color("b7c46a")]
const LEAFY: Array[StringName] = [&"p_round", &"p_oval", &"p_fruit", &"p_round", &"p_orange", &"p_fruit"]
## ช่องกี่ช่องรอบบ้านที่ต้นไม้ขึ้นได้
const REACH := 1
## โอกาสขึ้นที่มุมระหว่างบ้าน และที่ว่างรอบนอก
const BETWEEN := 0.86
const OUTSIDE := 0.34
const CLUMP := 0.22
const CORNERS: Array[Vector2i] = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
## ห่างกันอย่างน้อยกี่ช่อง
const SPACING := 0.86
## ใกล้ผนังหรือของที่ตั้งอยู่กว่านี้ (หน่วยช่อง) ไม่มีที่ให้ลำต้น
const TIGHT := 0.17
## ห่างจากกลางทางเดินอย่างน้อยเท่านี้
const OFF_PATH := 0.40
const NUDGE := 0.16
## หน้าอาคารสำคัญโล่งไว้ให้เห็น หน้าบ้านโล่งแค่ตรงประตู (ส่วนของความกว้าง ลึกกี่ช่อง)
const HALL_FRONT := Vector2(0.95, 2.4)
const HOME_FRONT := Vector2(0.45, 0.9)
const CHUNK := 16
const FAR := 72.0
const SPROUT_SECONDS := 1.6


class Planted:
	var kind: StringName
	var place: Transform3D
	var color: Color


var _sim: Simulation
var _soils: Soils
var _footings: Footings
var _trees: Dictionary[Vector2i, Planted] = {}
var _births: Dictionary[Vector2i, float] = {}
var _chunks: Dictionary[Vector2i, Node3D] = {}


func setup(sim: Simulation, soils: Soils, footings: Footings) -> void:
	_sim = sim
	_soils = soils
	_footings = footings
	_trees = _grow()
	for key in _trees:
		_draw_chunk(_chunk_of(key))


## เรียกหลังรอยฐานของบ้านและของทุกชิ้นวาดเสร็จ (GroundView.show_feet)
func refresh() -> void:
	var before := _trees
	_trees = _grow()
	var dirty: Dictionary[Vector2i, bool] = {}
	for key in before.merged(_trees):
		var old: Planted = before.get(key)
		var now: Planted = _trees.get(key)
		if old and now and old.place.is_equal_approx(now.place) and old.kind == now.kind:
			continue
		dirty[_chunk_of(key)] = true
		if now == null:
			_births.erase(key)
		elif old == null:
			_births[key] = Look.now + 0.3 + posmod(hash(key), 100) / 100.0 * SPROUT_SECONDS
	for chunk in dirty:
		_draw_chunk(chunk, true)


## ที่ดินเปลี่ยนรูป ความสูงของทุกต้นคิดใหม่
func reshape() -> void:
	_trees = _grow()
	for chunk: Vector2i in _chunks.keys():
		_draw_chunk(chunk, true)


## จุดที่มีต้นไม้ หน่วยเป็นช่อง
func spots() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for tree: Planted in _trees.values():
		found.append(Vector2(tree.place.origin.x, tree.place.origin.z) / Grid3D.CELL)
	return found


## ทุกครึ่งช่องรอบบ้านเป็นที่ขึ้นได้ ต้นที่ได้เลขดีกว่าได้ที่ก่อน สร้างบ้านเพิ่มแล้วต้นเดิมจึงไม่ย้าย
func _grow() -> Dictionary[Vector2i, Planted]:
	var town := _sim.town
	if not town.arranges_itself:
		return {}
	var homes: Dictionary[Vector2i, bool] = {}
	var others: Dictionary[Vector2i, bool] = {}
	for building: Building in town.buildings.values():
		if town.has_plain_homes if building.type == BuildingTypes.COTTAGE else Surroundings.SIDES[building.type] != Surroundings.Ground.HOME:
			for cell in Town.cells_in(building.footprint()):
				others[cell] = true
		else:
			for cell in Town.cells_in(building.footprint()):
				homes[cell] = true
	for court in town.courts().courts:
		for cell in court.cells:
			others[cell] = true
	for yard in town.yards:
		others[yard.cell] = true
	var lanes: Dictionary[Vector2i, bool] = {}
	if town.quarter.plan:
		lanes = town.quarter.plan.lanes
	var fronts: Array[Array] = []
	for building: Building in town.buildings.values():
		var clear := HOME_FRONT if building.type == BuildingTypes.COTTAGE else HALL_FRONT
		var half := Vector2(building.front()) / 2.0
		fronts.append([building.middle(), building.yaw(), half.x * clear.x, half.y + clear.y])
	# ช่องที่ขึ้นได้ 1 คือที่ของบ้านหรือทางเดิน 0 คือที่ว่างรอบๆ
	var open: Dictionary[Vector2i, int] = {}
	for home in homes:
		for y in range(home.y - REACH, home.y + REACH + 1):
			for x in range(home.x - REACH, home.x + REACH + 1):
				var cell := Vector2i(x, y)
				if not open.has(cell) and town.world.in_bounds(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.GRASS and not others.has(cell):
					open[cell] = int(homes.has(cell) or lanes.has(cell))
	# เลขสุ่มของจุดอยู่หลักบน ลำดับอยู่หลักล่าง เรียงเป็นจำนวนเต็มเร็วกว่าเรียงด้วยฟังก์ชันมาก
	var keys: Array[Vector2i] = []
	var order := PackedInt64Array()
	for cell in open:
		for step: Vector2i in CORNERS:
			var key := cell * 2 + step
			if posmod(hash(key * 7 + Vector2i(3, 11)), 1000) < (BETWEEN + clump_at(key)) * 1000.0:
				order.append(posmod(hash(key * 13 + Vector2i(5, 77)), 1 << 30) << 24 | keys.size())
				keys.append(key)
	order.sort()
	var found: Dictionary[Vector2i, Planted] = {}
	var standing: Dictionary[Vector2i, Vector2] = {}
	for rank in order:
		var key := keys[rank & 0xffffff]
		var point := Vector2(key) / 2.0
		var near := 0
		var is_blocked := false
		var level := town.world.level_at(key / 2)
		var touched := _touched(key)
		for cell in touched:
			if not open.has(cell) or town.world.level_at(cell) != level:
				is_blocked = true
				break
			near += open[cell]
		if is_blocked:
			continue
		if near < mini(2, touched.size()) and posmod(hash(key * 7 + Vector2i(3, 11)), 1000) >= (OUTSIDE + clump_at(key)) * 1000.0:
			continue
		var is_crowded := false
		for y in range(-2, 3):
			for x in range(-2, 3):
				if standing.has(key + Vector2i(x, y)) and standing[key + Vector2i(x, y)].distance_to(point) < SPACING:
					is_crowded = true
		if is_crowded:
			continue
		var spot := _clearest(point)
		var room := _room(spot)
		if room < TIGHT or _is_on_path(spot, lanes) or _soils.is_by_brook(spot, 0.6) or _is_by_water(spot):
			continue
		if fronts.any(func(front: Array) -> bool: return _is_before(spot, front)):
			continue
		standing[key] = spot
		found[key] = _tree(key, spot, room, near)
	return found


## ต้นไม้ขึ้นเป็นหย่อม
static func clump_at(key: Vector2i) -> float:
	return CLUMP * sin(key.x * 0.45 + 1.3) * cos(key.y * 0.4 + key.x * 0.16)


## ช่องที่จุดนี้แตะอยู่ มุมแตะสี่ช่อง ขอบแตะสอง กลางช่องแตะช่องเดียว
static func _touched(key: Vector2i) -> Array[Vector2i]:
	var low := Vector2i(floori(key.x / 2.0), floori(key.y / 2.0))
	var high := Vector2i(ceili(key.x / 2.0), ceili(key.y / 2.0))
	var found: Array[Vector2i] = [low]
	for cell: Vector2i in [Vector2i(high.x, low.y), Vector2i(low.x, high.y), high]:
		if cell not in found:
			found.append(cell)
	return found


## ห่างจากผนังและของที่ตั้งอยู่กี่ช่อง ไกลสุดเท่าที่ Footings รู้
func _room(spot: Vector2) -> float:
	return 1.0 - maxf(_footings.at(spot), 1.0 - Footings.REACH)


func _clearest(point: Vector2) -> Vector2:
	var best := point
	var most := _room(point)
	for i in 8:
		var spot := point + Vector2.from_angle(i * TAU / 8.0) * NUDGE
		var room := _room(spot)
		if room > most + 0.02:
			most = room
			best = spot
	return best


## front คือกลางอาคาร มุมหน้า ครึ่งความกว้างที่โล่ง และโล่งไปไกลกี่ช่องจากกลางอาคาร
static func _is_before(spot: Vector2, front: Array) -> bool:
	var inside := Plot.inside(spot, front[0], front[1])
	return absf(inside.x) < front[2] and inside.y > 0.0 and inside.y < front[3]


## ทางเดินทอดระหว่างกลางช่องที่เป็นทางติดกัน ลานหินกว้างไม่มีต้นไม้แทรก (ลานมีต้นไม้ของตัวเอง)
func _is_on_path(spot: Vector2, lanes: Dictionary[Vector2i, bool]) -> bool:
	var town := _sim.town
	var middle := Vector2i(spot.round())
	var paved := 0
	for y in range(-1, 2):
		for x in range(-1, 2):
			var cell := middle + Vector2i(x, y)
			if not town.has_road(cell) and not lanes.has(cell):
				continue
			if Vector2(cell).distance_to(spot) < OFF_PATH:
				return true
			paved += int(town.has_road(cell) and Rect2(Vector2(cell) - Vector2.ONE * 0.5, Vector2.ONE).grow(0.12).has_point(spot))
			for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if (town.has_road(cell + step) or lanes.has(cell + step)) and Geometry2D.get_closest_point_to_segment(spot, Vector2(cell), Vector2(cell + step)).distance_to(spot) < OFF_PATH:
					return true
	return paved >= 2


func _is_by_water(spot: Vector2) -> bool:
	for step: Vector2 in [Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0, -0.5), Vector2(0, 0.5)]:
		if _sim.town.is_water(Vector2i((spot + step).round())):
			return true
	return false


func _tree(key: Vector2i, spot: Vector2, room: float, near: int) -> Planted:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var tree := Planted.new()
	# ย่านละสี ส่วนใหญ่เขียว ดอกไม้แซม
	var quarter := key / 9
	var is_bloom := rng.randf() < (0.62 if posmod(hash(quarter), 3) == 0 else 0.14)
	tree.kind = (&"p_oval" if rng.randf() < 0.8 else &"p_round") if is_bloom else LEAFY[rng.randi() % LEAFY.size()]
	tree.color = (BLOOMS[posmod(hash(quarter * 3), BLOOMS.size())] if is_bloom else GREENS[rng.randi() % GREENS.size()]) * rng.randf_range(0.94, 1.07)
	tree.color.a = 1.0
	# ที่แคบต้นเพรียวสูงพ้นชายคา ที่โล่งพุ่มกว้าง
	var open := clampf((room - TIGHT) / 0.45, 0.0, 1.0)
	var wide := lerpf(0.42, 0.84, open) * rng.randf_range(0.88, 1.14)
	var tall := rng.randf_range(0.98, 1.24) if near > 1 or is_bloom else rng.randf_range(0.70, 0.98)
	if tree.kind != &"p_oval":
		tall *= 0.94
	tree.place = Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(wide, tall, wide)), Grid3D.to_world(spot))
	return tree


func _chunk_of(key: Vector2i) -> Vector2i:
	return Vector2i(floori(key.x / 2.0 / CHUNK), floori(key.y / 2.0 / CHUNK))


func _draw_chunk(chunk: Vector2i, again := false) -> void:
	if _chunks.has(chunk):
		if not again:
			return
		_chunks[chunk].queue_free()
	var node := Node3D.new()
	_chunks[chunk] = node
	add_child(node)
	var places: Dictionary[StringName, Array] = {}
	for key in _trees:
		if _chunk_of(key) == chunk:
			places.get_or_add(_trees[key].kind, []).append(key)
	for kind in places:
		var at: Array[Transform3D] = []
		var tints: Array[Color] = []
		var births: Array[float] = []
		for key: Vector2i in places[kind]:
			at.append(_trees[key].place)
			tints.append(_trees[key].color)
			births.append(_births.get(key, 0.0))
		var many := Look.scatter(node, kind, at, tints, Look.leaf(), births)
		many.visibility_range_end = FAR
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far := Look.scatter(node, StringName("far_" + kind), at, tints, Look.leaf(), births)
		far.visibility_range_begin = FAR
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# เงามาจากแบบแต้มน้อยเสมอ
		var shade := MultiMeshInstance3D.new()
		shade.multimesh = far.multimesh
		shade.material_override = Look.leaf()
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.add_child(shade)
		for part: MultiMeshInstance3D in [many, far, shade]:
			part.extra_cull_margin = 1.0
