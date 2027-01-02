class_name PaintedNature
extends NatureView
## ต้นไม้และทุ่งหญ้าแนวภาพวาด หญ้าหนึ่งกอเต็มหนึ่งช่อง ต้นไม้สั่นตอนถูกฟันและล้มเมื่อหมด

const BIG: Array[StringName] = [&"p_round", &"p_oval", &"p_fruit", &"p_orange", &"p_birch", &"p_column", &"p_spire"]
const GREENS: Array[Color] = [Color("76b06c"), Color("93bd62"), Color("62a67c"), Color("b0bf72")]
const TEALS: Array[Color] = [Color("659c93"), Color("588c8f"), Color("70a996")]
const BLOSSOMS: Array[Color] = [Color("f08fa0"), Color("e9a7c4"), Color("f0b27c"), Color("bf93c4")]
## พุ่มสูงริมน้ำ ชมพูหม่น แทน และเขียวตอง
const SHORE_BUSHES: Array[Color] = [Color("d98f92"), Color("cda98a"), Color("c9b27a"), Color("dba0a6"), Color("a9b85c")]
const WARMS: Array[Color] = [Color("d8b86a"), Color("dc9c66")]
const SPIKES: Array[Color] = [Color("a98be6"), Color("c79af0"), Color("8f8fe8"), Color("e59ad0")]
const EDGE_SPIKES: Array[Color] = [Color("f4cf52"), Color("f8e27c"), Color("f19a8c"), Color("f3b7a0"), Color("ea6f5e"), Color("ef8a6a")]
## กอดอกแน่นริมน้ำและรอบบ้าน แดงส้ม เหลือง ม่วง ชมพู
const DRIFTS: Array[Color] = [Color("e8705f"), Color("f0cf5a"), Color("ab90e4"), Color("ee8f86"), Color("e7a3c0"), Color("f3b95a")]
## ดอกไม้ป่าในทุ่ง และสัดส่วนช่องที่มีดอก
const WILD: Array[Color] = [Color("ea6f5e"), Color("d98be0"), Color("f19a8c"), Color("a98be6"), Color("f0cf5a"), Color("f3b7a0")]
const BLOOMS := 0.34
const CUPS: Array[Color] = [Color("f4716e"), Color("f7d25a"), Color("fbf3e4"), Color("f59ab2")]
const ZONE_TINT := Color(1.25, 1.1, 0.72)
## สีของแต่ละโซน (Biomes): ต้นไม้ริมบึงเขียวหม่น ที่ราบสูงเหลืองทองกับม่วงหม่น เนินป่าเขียวเข้ม
const MARSH_GREENS: Array[Color] = [Color("7f9a6a"), Color("8fa06c"), Color("6f9275")]
const MARSH_CUPS: Array[Color] = [Color("fbf3e4"), Color("f7e07a"), Color("e9b9d0"), Color("fbf3e4")]
const REEDS: Array[Color] = [Color("7f9a5a"), Color("94a863"), Color("6c9166"), Color("b3ad6c")]
const HIGH_GREENS: Array[Color] = [Color("b3ab5f"), Color("a3a862"), Color("c6a95c"), Color("93a065")]
const HEATHS: Array[Color] = [Color("d9b75a"), Color("b48ac0"), Color("cf8f62"), Color("e3cf86"), Color("a87fb4")]
const DEEP_GREENS: Array[Color] = [Color("5d9460"), Color("4f8a66"), Color("729c58")]
const FALL_SECONDS := 1.1
const REST_SECONDS := 1.4
const MEADOW_FLOWERS: Array[StringName] = [&"p_lavender", &"p_poppies"]
## ไกลกว่านี้ใช้แบบที่มีแต้มน้อยลง
## ดอกไม้สูงแค่เข่าถึงเอวคน
const RIM_REDS: Array[Color] = [Color("e2574a"), Color("ea6f5e"), Color("7f9be0")]
const SHRUNK: Dictionary[StringName, float] = {&"p_lavender": 0.62, &"p_poppies": 0.66, &"p_blossom_bush": 0.8}
## ต้นไม้โตเต็มที่สูงกว่าหลังคาบ้าน (T172 เจ้าของสั่ง) บ้านและโรงสูง 2.6-3.5 หน่วย ต้นใบกว้างได้ราว 4-6.5 สนราว 6-9 ตัวคูณนี้คูณจากขนาดเดิมของแต่ละต้น
## ทรงพุ่มกว้างขึ้นน้อยกว่าความสูง ป่าจึงไม่ทึบจนบังเมือง ขนาดต่ำกว่า FULL_SIZE ไม่ยืด
const FULL_SIZE := 0.42
const WIDER := 1.2
const TALLER := Vector2(0.72, 0.91)
## ต้นที่มีผลเตี้ยเท่าเดิม เก็บผลถึง (เจ้าของสั่ง)
const FRUITING: Array[StringName] = [&"p_fruit", &"p_orange"]
## พุ่มไม้ (T173) ขึ้นเป็นดงในทุ่ง ตามชายป่า และใต้ต้นไม้ สีเดียวกันทั้งดง ไม่ขึ้นชิดอาคารและทาง
const BUSHES: Array[Color] = [Color("6fa35f"), Color("8fb45c"), Color("5f9a6c"), Color("7fae74"), Color("98b661")]
## สัญญาณรบกวนเกินค่านี้เป็นดงพุ่ม ยิ่งต่ำยิ่งมีดงมาก
const THICKET := 0.24
const NEAR_GRASS := 58.0
const NEAR_TREES := 72.0
## ป่าทึบของเนินป่าและภูเขาหิมะ ต้นไม้ชิดกันจนมองไม่ออก
const NEAR_WOODS := 46.0
const FAR_GRASS := 130.0
const REED := &"p_reed"
const SMALL_THINGS := 120.0
const TREE_LINE := 9.0

var _flowers := FastNoiseLite.new()
## ตั้งก่อน setup()
var soils: Soils
## ช่องว่างรอบอาคาร สวนรอบบ้านมีดอกไม้ ลานโรงงานโล่ง
var _sides: Dictionary[Vector2i, Surroundings.Ground] = {}
## ทุ่งข้าวรอบไร่
var _wheat: Dictionary[Vector2i, bool] = {}
## แปลงผักในทุ่งรอบไร่ และผักอะไร
var _greens: Dictionary[Vector2i, int] = {}
## ช่องที่มีของตั้งข้างบ้าน ไม่ปลูกดอกไม้แทงทะลุ (PropsView.furnished)
var furnished: Dictionary[Vector2i, bool] = {}
## ช่องที่เพิ่งกลายเป็นสวน และเวลาที่เปลี่ยน
var _bloomed: Dictionary[Vector2i, float] = {}
## ช่องที่ต้นไม้เพิ่งงอก
var _sprouted: Dictionary[Vector2i, float] = {}
## ต้นไม้ของแต่ละช่อง: multimesh ลำดับ ชนิด ตำแหน่ง สี
var _standing: Dictionary[Vector2i, Array] = {}
## ปากถ้ำของผืนแร่ คิดครั้งแรกที่ถาม
var _cave_spots: Dictionary[Vector2i, bool] = {}


func setup(sim: Simulation) -> void:
	chunk_size = 8
	_flowers.seed = 21
	_flowers.frequency = 0.09
	# ต้องรู้ว่าต้นไหนหายไปก่อนที่ผืนจะถูกวาดใหม่
	sim.world.terrain_changed.connect(_fell)
	_sides = Surroundings.sides(sim.town)
	_wheat = WheatLand.cells(sim.town)
	_greens = WheatLand.greens(sim.town, _wheat)
	super(sim)
	# โขดหินอยู่กับช่องซ้ายบนของมุม ช่องหินข้างๆ หมดไปแล้วผืนของช่องนั้นต้องวาดใหม่ด้วย
	sim.world.terrain_changed.connect(func(cell: Vector2i) -> void:
		var chunk := (cell - Vector2i.ONE).max(Vector2i.ZERO) / chunk_size
		if chunk != cell / chunk_size:
			for corner: Vector2i in [chunk, Vector2i(chunk.x, cell.y / chunk_size), Vector2i(cell.x / chunk_size, chunk.y)]:
				if corner != cell / chunk_size:
					_refresh_later(corner))


## หญ้ารอบตัวบ้านขึ้นชิดผนังและชิดริมทาง shader ตัดส่วนที่อยู่ใต้ฐาน บนทาง และบนลานหินออกเอง (Footings)
func _plant_yard(cell: Vector2i, places: Dictionary[StringName, Array], colors: Dictionary[StringName, Array]) -> void:
	var building := _sim.town.building_at(cell)
	# แปลงบ้านกับบ่อน้ำมีพื้นของตัวเอง
	if not _sim.world.is_plain(cell) or building and building.type in BuildingTypes.PLOTS:
		return
	places.get_or_add(&"p_grass", []).append(Transform3D(Basis(Vector3.UP, absi(hash(cell)) % 4 * PI / 2.0), Grid3D.to_world(Vector2(cell))))
	colors.get_or_add(&"p_grass", []).append(Color.WHITE)


## วาดใหม่เฉพาะผืนที่มีช่องเปลี่ยนฝั่งหรือมีของมาตั้ง
func take_sides(now_furnished: Dictionary[Vector2i, bool]) -> void:
	var before := _sides
	_sides = Surroundings.sides(_sim.town)
	var dirty: Dictionary[Vector2i, bool] = {}
	for cell in furnished.merged(now_furnished):
		if furnished.has(cell) != now_furnished.has(cell):
			dirty[cell / chunk_size] = true
	furnished = now_furnished
	for cell in before.merged(_sides):
		if before.get(cell, -1) != _sides.get(cell, -1):
			dirty[cell / chunk_size] = true
			if _sides.get(cell, -1) == Surroundings.Ground.HOME:
				_bloomed[cell] = Look.now + 0.3
			else:
				_bloomed.erase(cell)
	var wheat := WheatLand.cells(_sim.town)
	var greens := WheatLand.greens(_sim.town, wheat)
	for cell in greens.merged(_greens):
		if greens.get(cell, -1) != _greens.get(cell, -1):
			dirty[cell / chunk_size] = true
	_greens = greens
	for cell in _wheat.merged(wheat):
		if _wheat.has(cell) != wheat.has(cell) or (wheat.has(cell) and WheatLand.is_rim(_sim.town, cell, _wheat) != WheatLand.is_rim(_sim.town, cell, wheat)):
			dirty[cell / chunk_size] = true
			if wheat.has(cell):
				_bloomed[cell] = Look.now + 0.3
			else:
				_bloomed.erase(cell)
	_wheat = wheat
	for chunk in dirty:
		if not _is_streamed or _chunks.has(chunk):
			_refresh_chunk(chunk)


## อาคารหรือทางใหม่อยู่ริมผืน พุ่มของผืนข้างๆ ที่ชิดมันต้องหายด้วย
func _refresh_changed(before: Dictionary[Vector2i, bool], after: Dictionary[Vector2i, bool]) -> void:
	super(before, after)
	var done: Dictionary[Vector2i, bool] = {}
	var beside: Dictionary[Vector2i, bool] = {}
	for cell in before.merged(after):
		if before.has(cell) != after.has(cell):
			done[cell / chunk_size] = true
			for near in Neighborhoods.around(cell):
				if _sim.world.in_bounds(near):
					beside[near / chunk_size] = true
	for chunk in beside:
		if not done.has(chunk):
			_ask(chunk)


func drop_chunk(chunk: Vector2i) -> void:
	super(chunk)
	for cell in Town.cells_in(Rect2i(chunk * chunk_size, Vector2i.ONE * chunk_size)):
		_standing.erase(cell)


## คนหรือเครื่องมือกระทบต้นไม้ใกล้จุดนี้
func strike(place: Vector3) -> void:
	for tree: Array in _standing.get(Grid3D.to_cell(place), []):
		var many: MultiMesh = tree[0]
		many.set_instance_custom_data(tree[1], Color(Look.now, 0, many.get_instance_custom_data(tree[1]).b, 0))
	if _standing.has(Grid3D.to_cell(place)):
		_burst(place + Vector3(0, 3.2, 0), 5, _standing[Grid3D.to_cell(place)][0][4])


func _fell(cell: Vector2i) -> void:
	if _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
		_sprouted[cell] = Look.now
		return
	for tree: Array in _standing.get(cell, []):
		var place: Transform3D = tree[3]
		var pivot := Node3D.new()
		pivot.position = place.origin
		add_child(pivot)
		Look.scatter(pivot, tree[2], [Transform3D(place.basis, Vector3.ZERO)] as Array[Transform3D], [tree[4]] as Array[Color], Look.body())
		var away := place.origin - Grid3D.to_world(Vector2(cell))
		var axis := Vector3(away.z, 0, -away.x).normalized()
		var lean := func(angle: float) -> void: pivot.basis = Basis(axis, angle)
		var fall := pivot.create_tween()
		fall.tween_method(lean, 0.0, -0.06, 0.18)
		fall.tween_method(lean, -0.06, 1.45, FALL_SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
		fall.tween_callback(_burst.bind(place.origin + away.normalized() * 2.2 * place.basis.y.length() + Vector3(0, 0.4, 0), 16, tree[4]))
		fall.tween_method(lean, 1.45, 1.36, 0.12).set_ease(Tween.EASE_OUT)
		fall.tween_method(lean, 1.36, 1.47, 0.14).set_ease(Tween.EASE_IN)
		fall.tween_interval(REST_SECONDS)
		fall.tween_property(pivot, "scale", Vector3.ONE * 0.02, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		fall.tween_callback(pivot.queue_free)
	_standing.erase(cell)


## ใบไม้ปลิว
func _burst(place: Vector3, amount: int, color: Color) -> void:
	var leaves := Petals.create(amount, 1.8, [color, color.lightened(0.25)])
	leaves.one_shot = true
	leaves.explosiveness = 0.9
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	leaves.emission_sphere_radius = 0.7
	leaves.position = place
	leaves.finished.connect(leaves.queue_free)
	add_child(leaves)
	leaves.emitting = true


func _draw_kind(node: Node3D, kind: StringName, spots: Array[Transform3D], tints: Array[Color]) -> void:
	if String(kind).begins_with("r_"):
		Rocks.scatter(node, kind, spots, tints)
		return
	if not String(kind).begins_with("p_"):
		super(node, kind, spots, tints)
		return
	var is_wheat := kind == &"p_wheat_land"
	var is_grass := is_wheat or kind in [&"p_grass", &"p_grass_tall"]
	var material := Look.wheat() if is_wheat else Look.grass() if is_grass else Look.flower() if kind in MEADOW_FLOWERS else Look.leaf()
	var births: Array[float] = []
	var newer := _sprouted if kind in BIG else _bloomed
	if not is_grass or is_wheat:
		for i in spots.size():
			var cell := Grid3D.to_cell(spots[i].origin)
			births.append(newer[cell] + (i % 5) * 0.08 if newer.has(cell) else 0.0)
	var is_greens := String(kind).begins_with("p_greens")
	if is_greens:
		material = Look.crop()
	var many := Look.scatter_mesh(node, WaterPlants.sedge(), spots, tints, Look.leaf(), births) if kind == REED else Look.scatter(node, kind, spots, tints, material, births)
	many.extra_cull_margin = 1.0
	if is_grass or is_greens or kind in BIG:
		var near := NEAR_GRASS if is_grass or is_greens else NEAR_WOODS if _is_dense(spots[0]) else NEAR_TREES
		var far := Look.scatter(node, StringName("far_" + kind), spots, tints, material, births)
		far.extra_cull_margin = 1.0
		far.visibility_range_begin = near
		if is_grass:
			# ไกลกว่านี้ใบหญ้าเล็กกว่าจุดบนจอ พื้นข้างใต้สีเดียวกันอยู่แล้ว
			far.visibility_range_end = FAR_GRASS
		far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		many.visibility_range_end = near
	if kind in BIG or kind == &"p_bush":
		_frost(node, spots)
	if kind in BIG:
		for i in spots.size():
			var cell := Grid3D.to_cell(spots[i].origin)
			if not _standing.has(cell):
				_standing[cell] = []
			_standing[cell].append([many.multimesh, i, kind, spots[i], tints[i]])
		# เงามาจากแบบแต้มน้อยเสมอ มองไม่ออกและเบากว่ามาก
		var shade := MultiMeshInstance3D.new()
		shade.multimesh = (node.get_child(node.get_child_count() - 1) as MultiMeshInstance3D).multimesh
		shade.material_override = material
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		node.add_child(shade)
	elif not is_grass and not is_greens:
		many.visibility_range_end = SMALL_THINGS
	many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## ความกว้างและความสูงของต้นไม้จากขนาดที่สุ่มได้ ต้นเล็กยืดมากกว่าต้นใหญ่ นอกจากต้นที่มีผลไม่มีต้นไหนเตี้ยกว่าบ้าน
static func grown(kind: StringName, scale: float) -> Vector2:
	if kind not in BIG or kind in FRUITING or scale < FULL_SIZE:
		return Vector2(scale, scale)
	return Vector2(scale * WIDER, TALLER.x + scale * TALLER.y)


func _is_dense(spot: Transform3D) -> bool:
	return _sim.world.zone_at(Grid3D.to_cell(spot.origin)) in [Biomes.Kind.FOREST, Biomes.Kind.SNOW]


## ต้นไม้ในโซนภูเขาหิมะมีหิมะค้างบนยอดตลอดปี
func _frost(node: Node3D, spots: Array[Transform3D]) -> void:
	if not _sim.world.has_zones():
		return
	for i in spots.size():
		if _sim.world.zone_at(Grid3D.to_cell(spots[i].origin)) != Biomes.Kind.SNOW:
			continue
		for child: MultiMeshInstance3D in node.get_children().slice(-2):
			if child.multimesh.instance_count == spots.size() and child.multimesh.use_custom_data:
				var data := child.multimesh.get_instance_custom_data(i)
				data.b = 1.0
				child.multimesh.set_instance_custom_data(i, data)


## ป่าของแต่ละโซน ที่ราบใช้ป่าแบบเดิม
func _plant_wood(zone: Biomes.Kind, rng: RandomNumberGenerator, add: Callable) -> void:
	var angle := rng.randf() * TAU
	match zone:
		Biomes.Kind.SNOW:
			for i in rng.randi_range(1, 3):
				add.call(&"p_column" if rng.randf() < 0.45 else &"p_spire", Vector2.from_angle(angle + TAU / 3.0 * i) * rng.randf_range(0.20, 0.40), rng.randf_range(0.60, 1.05), TEALS[rng.randi() % TEALS.size()])
		Biomes.Kind.PLATEAU:
			# ต้นเดี่ยวพุ่มกลมสีทอง กับพุ่มเตี้ย
			add.call(&"p_round" if rng.randf() < 0.7 else &"p_birch", Vector2.from_angle(angle) * rng.randf_range(0.0, 0.25), rng.randf_range(0.62, 0.95), HIGH_GREENS[rng.randi() % HIGH_GREENS.size()])
			if rng.randf() < 0.55:
				add.call(&"p_bush", Vector2.from_angle(angle + PI) * 0.34, rng.randf_range(0.6, 1.0), HIGH_GREENS[rng.randi() % HIGH_GREENS.size()])
		Biomes.Kind.WETLAND:
			for i in rng.randi_range(1, 2):
				add.call(&"p_oval" if rng.randf() < 0.65 else &"p_birch", Vector2.from_angle(angle + PI * i) * rng.randf_range(0.15, 0.34), rng.randf_range(0.66, 0.98), MARSH_GREENS[rng.randi() % MARSH_GREENS.size()])
			_add_reeds(rng, add, 2)
		Biomes.Kind.FOREST:
			for i in 3:
				var spot := Vector2.from_angle(angle + TAU / 3.0 * i) * rng.randf_range(0.28, 0.42)
				if rng.randf() < 0.55:
					add.call(&"p_column" if rng.randf() < 0.5 else &"p_spire", spot, rng.randf_range(0.85, 1.30), TEALS[rng.randi() % TEALS.size()])
				else:
					add.call(&"p_round" if rng.randf() < 0.5 else &"p_oval", spot, rng.randf_range(0.80, 1.15), DEEP_GREENS[rng.randi() % DEEP_GREENS.size()])
			if rng.randf() < 0.4:
				add.call(&"p_bush", _spot(rng), rng.randf_range(0.7, 1.1), DEEP_GREENS[rng.randi() % DEEP_GREENS.size()])


## ทุ่งของโซนที่ไม่ใช่ที่ราบ
func _plant_field(zone: Biomes.Kind, cell: Vector2i, rng: RandomNumberGenerator, add: Callable) -> void:
	var luck := rng.randf()
	match zone:
		Biomes.Kind.SNOW:
			if luck < 0.05:
				add.call(&"p_spire", _spot(rng) * 0.6, rng.randf_range(0.45, 0.85), TEALS[rng.randi() % TEALS.size()])
			elif luck < 0.10:
				add.call(StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS)), _spot(rng) * 0.6, rng.randf_range(0.5, 1.0), Color.WHITE)
		Biomes.Kind.PLATEAU:
			if _flowers.get_noise_2dv(cell) > 0.02 and luck < 0.72:
				var color := _pick(HEATHS, cell, 5)
				for i in rng.randi_range(1, 3):
					add.call(&"p_lavender", _spot(rng) * 0.9, rng.randf_range(0.75, 1.15), color)
			elif luck < 0.07:
				add.call(StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS)), _spot(rng) * 0.6, rng.randf_range(0.45, 1.0), Color.WHITE)
			elif luck < 0.15:
				add.call(StringName("r_pebbles_%d" % (rng.randi() % Rocks.PEBBLES)), _spot(rng), rng.randf_range(0.8, 1.3), Color.WHITE)
			elif luck < 0.18:
				add.call(&"p_bush", _spot(rng) * 0.6, rng.randf_range(0.5, 0.9), HIGH_GREENS[rng.randi() % HIGH_GREENS.size()])
		Biomes.Kind.FOREST:
			if luck < 0.16:
				add.call(&"p_bush", _spot(rng) * 0.7, rng.randf_range(0.5, 1.0), DEEP_GREENS[rng.randi() % DEEP_GREENS.size()])
			elif luck < 0.24:
				add.call(&"p_spire" if rng.randf() < 0.5 else &"p_oval", _spot(rng) * 0.6, rng.randf_range(0.5, 0.9), TEALS[rng.randi() % TEALS.size()])
			elif luck < 0.40:
				add.call(&"p_poppies", _spot(rng) * 0.6, rng.randf_range(0.7, 1.0), _pick([Color("fbf3e4"), Color("a98be6"), Color("c9a6ee")] as Array[Color], cell, 4))
		Biomes.Kind.WETLAND:
			if _flowers.get_noise_2d(cell.x * 1.4 + 50.0, cell.y * 1.4) > -0.08:
				_add_reeds(rng, add, rng.randi_range(2, 4))
			if luck < 0.16:
				add.call(&"p_poppies", _spot(rng) * 0.7, rng.randf_range(0.8, 1.1), _pick(MARSH_CUPS, cell, 4))
			elif luck < 0.20:
				add.call(&"p_bush", _spot(rng) * 0.6, rng.randf_range(0.5, 0.9), MARSH_GREENS[rng.randi() % MARSH_GREENS.size()])


func _add_reeds(rng: RandomNumberGenerator, add: Callable, count: int) -> void:
	for i in count:
		add.call(REED, _spot(rng) * 1.1, rng.randf_range(1.0, 1.75), REEDS[rng.randi() % REEDS.size()])


func _plant(cell: Vector2i, places: Dictionary[StringName, Array], colors: Dictionary[StringName, Array]) -> void:
	_standing.erase(cell)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var marked := _marked.has(cell)
	var add := func(kind: StringName, spot: Vector2, scale: float, color: Color, young := 1.0) -> void:
		if soils.is_by_brook(Vector2(cell) + spot, 0.62 if kind in BIG else 0.42):
			return
		if not places.has(kind):
			places[kind] = []
			colors[kind] = []
		scale *= SHRUNK.get(kind, 1.0)
		var full := grown(kind, scale)
		var turned := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(full.x, full.y * rng.randf_range(0.9, 1.12), full.x) * young)
		places[kind].append(Transform3D(turned, Grid3D.to_world(Vector2(cell) + spot)))
		var tint := color * rng.randf_range(0.92, 1.08)
		if marked:
			tint *= MARKED_ROCK if String(kind).begins_with("r_") else ZONE_TINT
		tint.a = 1.0
		colors[kind].append(tint)
	var tuft := func(kind: StringName) -> void:
		if not places.has(kind):
			places[kind] = []
			colors[kind] = []
		places[kind].append(Transform3D(Basis(Vector3.UP, rng.randi() % 4 * PI / 2.0), Grid3D.to_world(Vector2(cell))))
		colors[kind].append(Color.WHITE)
	var zone := _sim.world.zone_at(cell)
	# พุ่มสุ่มด้วยเลขของมันเอง ต้นไม้และดอกไม้ที่เหลือจึงขึ้นที่เดิม
	rng.seed = hash(cell * 13)
	_add_thicket(cell, rng, add)
	rng.seed = hash(cell)
	match _sim.world.terrain_at(cell):
		WorldMap.Terrain.WATER when Neighborhoods.around(cell).any(_sim.world.is_plain):
			# ฝั่งคดเคี้ยวล้ำเข้ามาในช่องน้ำ หญ้าตามไปถึงขอบ ใบที่ตกน้ำ shader ซ่อนเอง
			tuft.call(&"p_grass")
		WorldMap.Terrain.FOREST when _sim.saplings.has(cell):
			# ต้นที่ขึ้นเองในเมืองมีต้นเดียว โตขึ้นทีละวัน
			tuft.call(&"p_grass")
			var size := _sim.saplings.size_at(cell)
			var shrunk := func(kind: StringName, spot: Vector2, scale: float, color: Color) -> void: add.call(kind, spot, scale, color, size)
			_add_leafy(cell, _spot(rng) * 0.5, rng, shrunk)
		WorldMap.Terrain.FOREST when _sim.virtues.kind_at(cell) == Virtues.Kind.ORE:
			# ดินบางบนสายแร่ สนขึ้นได้ต้นเดียวข้างก้อนหิน
			tuft.call(&"p_grass")
			var side := _spot(rng) * 0.6
			add.call(&"p_spire", side, rng.randf_range(0.62, 0.90), TEALS[rng.randi() % TEALS.size()])
			add.call(StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS)), -side, rng.randf_range(0.6, 0.95), Color.WHITE)
		WorldMap.Terrain.FOREST when zone != Biomes.Kind.PLAIN:
			tuft.call(&"p_grass")
			_plant_wood(zone, rng, add)
		WorldMap.Terrain.FOREST:
			tuft.call(&"p_grass")
			var angle := rng.randf() * TAU
			# ป่าสนเป็นกลุ่มใหญ่ ป่าใบกว้างมีหย่อมที่ออกดอก
			# ริมน้ำเป็นสนสูงขึ้นชิดกันเสมอ
			var by_shore := soils.water_near(cell) < 2.6
			var is_dark := by_shore or _spruces.get_noise_2dv(cell) > 0.05
			for i in 3 if by_shore else 2:
				var spot := Vector2.from_angle(angle + (TAU / 3.0 if by_shore else PI) * i) * rng.randf_range(0.26, 0.40)
				if is_dark == (rng.randf() < 0.9):
					add.call(&"p_column" if rng.randf() < 0.6 else &"p_spire", spot, rng.randf_range(0.78, 1.15), TEALS[rng.randi() % TEALS.size()])
				else:
					_add_leafy(cell, spot, rng, add)
			if rng.randf() < 0.35:
				add.call(&"p_bush", _spot(rng), rng.randf_range(0.8, 1.2), GREENS[rng.randi() % GREENS.size()])
		WorldMap.Terrain.ROCK:
			tuft.call(&"p_grass")
			# โขดหินใหญ่ตั้งตรงมุมที่สี่ช่องหินชนกัน กลางช่องว่างไว้ให้คนยืนขุด
			var is_ore := _sim.virtues.kind_at(cell) == Virtues.Kind.ORE
			if is_ore and _caves().has(cell) and _is_rocky(cell, Vector2i.ONE):
				# ปากถ้ำหันมาทางกล้องเสมอ
				places.get_or_add(&"r_cave", []).append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.35, 0.35)), Grid3D.to_world(Vector2(cell) + Vector2(0.5, 0.5))))
				colors.get_or_add(&"r_cave", []).append(Color.WHITE)
			elif is_ore and _is_rocky(cell, Vector2i.ONE) and rng.randf() < 0.62:
				add.call(StringName("r_ore_%d" % (rng.randi() % Rocks.ORES)), Vector2(0.5, 0.5), rng.randf_range(0.82, 1.12), Color.WHITE)
			elif _is_rocky(cell, Vector2i.ONE) and rng.randf() < 0.86:
				add.call(StringName("r_crag_%d" % (rng.randi() % Rocks.CRAGS)), Vector2(0.5, 0.5), rng.randf_range(0.82, 1.12), Color.WHITE)
			var corners: Array[Vector2i] = []
			for corner: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]:
				if not _is_rocky(cell, corner):
					corners.append(corner)
			for corner in corners:
				if rng.randf() < 0.62:
					add.call(StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS)), Vector2(corner) * rng.randf_range(0.27, 0.38), rng.randf_range(0.55, 1.0), Color.WHITE)
			if rng.randf() < 0.5:
				add.call(StringName("r_pebbles_%d" % (rng.randi() % Rocks.PEBBLES)), _spot(rng) * 0.6, rng.randf_range(0.8, 1.3), Color.WHITE)
		WorldMap.Terrain.CLIFF:
			# ตลิ่งชันมีผิวมากกว่าที่ราบ จึงปลูกสองกอ
			var is_bank := Grid3D.relief.rockiness(cell) < 0.8
			tuft.call(&"p_grass_tall" if is_bank else &"p_grass")
			if is_bank:
				tuft.call(&"p_grass_tall")
			if rng.randf() < (0.34 if is_bank else 0.22):
				add.call(&"p_bush", _spot(rng) * 0.8, rng.randf_range(0.6, 1.0), GREENS[rng.randi() % GREENS.size()])
			if is_bank and zone < Biomes.Kind.PLATEAU and rng.randf() < 0.40:
				add.call(&"p_lavender", _spot(rng) * 0.8, rng.randf_range(0.8, 1.2), _pick(EDGE_SPIKES, cell, 4))
		WorldMap.Terrain.SLOPE:
			tuft.call(&"p_grass")
			if zone != Biomes.Kind.SNOW and rng.randf() < 0.4:
				add.call(&"p_poppies", _spot(rng) * 0.7, rng.randf_range(0.7, 1.0), _pick(CUPS, cell, 5))
		WorldMap.Terrain.PEAK:
			# สนเกาะตีนเขาจนถึงแนวหิมะ
			if Grid3D.height_at(cell) < TREE_LINE and rng.randf() < 0.62:
				for i in rng.randi_range(1, 2):
					add.call(&"p_column" if rng.randf() < 0.5 else &"p_spire", _spot(rng) * 0.9, rng.randf_range(0.55, 0.95), TEALS[rng.randi() % TEALS.size()])
		WorldMap.Terrain.GRASS when _greens.has(cell):
			# ร่องผักเรียงแนวเดียวกันทั้งแปลง ขอบแปลงมีหญ้าแซม
			if _greens[cell] != WheatLand.BARE:
				var bed := StringName("p_greens_%d" % _greens[cell])
				places.get_or_add(bed, []).append(Transform3D(Basis.IDENTITY, Grid3D.to_world(Vector2(cell))))
				colors.get_or_add(bed, []).append(Color.WHITE)
			if WheatLand.is_rim(_sim.town, cell, _wheat) and rng.randf() < 0.30:
				add.call(&"p_poppies", _spot(rng) * 0.9, rng.randf_range(0.7, 0.9), _pick(CUPS, cell, 4))
		WorldMap.Terrain.GRASS when _wheat.has(cell):
			tuft.call(&"p_wheat_land")
			# ริมทุ่งมีดอกแดงแซมเหมือนดอกป๊อปปี้ขึ้นเอง
			if WheatLand.is_rim(_sim.town, cell, _wheat):
				tuft.call(&"p_grass")
				if rng.randf() < 0.22:
					add.call(&"p_poppies", _spot(rng) * 0.9, rng.randf_range(0.9, 1.2), RIM_REDS[rng.randi() % RIM_REDS.size()])
		WorldMap.Terrain.GRASS when _sides.get(cell, -1) == Surroundings.Ground.DECOR:
			# หญ้าไม่แทงทะลุแปลงดอกไม้และฐานหิน
			if _sim.town.decor_at(cell) not in [Decor.FLOWERS, Decor.PLANTER, Decor.VEGETABLES, Decor.WATTLE_GARDEN, Decor.NOTICE_BOARD, Decor.MARKET_STALL, Decor.CAMPFIRE, Decor.HERO_STATUE, Decor.BEEHIVE, Decor.FIREWOOD, Decor.CRATES, Decor.WAGON, Decor.WELL, Decor.STATUE, Decor.LIGHTHOUSE, Decor.CRYSTAL, Decor.WINDMILL]:
				tuft.call(&"p_grass")
		WorldMap.Terrain.GRASS when _sim.town.courts().is_field(cell):
			# ทุ่งที่สัตว์เล็มแล้ว หญ้าสั้นกับดอกประปราย
			tuft.call(&"p_grass")
			if rng.randf() < 0.18:
				add.call(&"p_poppies", _spot(rng) * 0.7, rng.randf_range(0.6, 0.8), _pick(CUPS, cell, 4))
		WorldMap.Terrain.GRASS when _sides.has(cell) and _sides[cell] != Surroundings.Ground.FARM:
			if _sides[cell] == Surroundings.Ground.WORK or (_sim.town.has_plain_homes and _sides[cell] == Surroundings.Ground.HOME):
				# รอบโรงงานและรอบบ้านเป็นทุ่งเดียวกับที่อื่น ไม่มีสวนแต่ง
				tuft.call(&"p_grass")
				if not furnished.has(cell):
					_bloom(cell, rng, add)
				return
			tuft.call(&"p_grass")
			tuft.call(&"p_grass")
			if furnished.has(cell):
				return
			_add_drift(cell, rng, add, 0.02 if soils.water_near(cell) > 2.6 else -0.10)
			# ริมน้ำดอกแดง เหลือง ม่วงขึ้นเป็นแถบ
			if soils.water_near(cell) < 2.6:
				var many := _pick([Color("ea6f5e"), Color("f4cf52"), Color("a98be6"), Color("ef8a6a")] as Array[Color], cell, 2)
				for i in 4:
					if rng.randf() < 0.70:
						add.call(&"p_lavender", _spot(rng) * 0.95, rng.randf_range(0.8, 1.15), many)
			# สวนหน้าบ้าน แต่ละบ้านปลูกดอกคนละสีเพราะสีเลือกเป็นหย่อม
			for i in 2:
				if rng.randf() < 0.55:
					add.call(&"p_lavender", _spot(rng) * 0.7, rng.randf_range(0.75, 1.05), _pick(SPIKES, cell, 3))
			if rng.randf() < 0.45:
				add.call(&"p_poppies", _spot(rng) * 0.6, rng.randf_range(0.8, 1.1), _pick(CUPS, cell, 3))
			if rng.randf() < 0.10:
				add.call(&"p_blossom_bush", _spot(rng) * 0.7, rng.randf_range(0.65, 0.95), GREENS[rng.randi() % GREENS.size()])
		WorldMap.Terrain.GRASS:
			tuft.call(&"p_grass_tall" if soils.tall_at(cell) > 0.62 else &"p_grass")
			_hint_land(cell, add)
			var bloom := _flowers.get_noise_2dv(cell)
			if soils.sand_at(cell) > 0.45:
				# บนทรายมีแต่กอหญ้าแห้งห่างๆ กับกรวด
				if rng.randf() < 0.16:
					add.call(&"p_lavender", _spot(rng), rng.randf_range(0.6, 0.95), Color("d9cf86"))
				elif rng.randf() < 0.10:
					add.call(StringName("r_pebbles_%d" % (rng.randi() % Rocks.PEBBLES)), _spot(rng), rng.randf_range(0.6, 1.1), Color.WHITE)
				elif rng.randf() < 0.03:
					add.call(StringName("r_boulder_%d" % (rng.randi() % Rocks.BOULDERS)), _spot(rng) * 0.6, rng.randf_range(0.4, 0.8), Color.WHITE)
				return
			if zone != Biomes.Kind.PLAIN:
				_plant_field(zone, cell, rng, add)
				return
			# พุ่มสีทองกับชมพูขึ้นเป็นแนวริมน้ำ ริมดิน และในหญ้าสูง
			if soils.water_near(cell) < 4.5 and rng.randf() < 0.16:
				for i in rng.randi_range(1, 2):
					add.call(&"p_bush" if rng.randf() < 0.7 else &"p_blossom_bush", _spot(rng) * 0.8, rng.randf_range(0.9, 1.35), _pick(SHORE_BUSHES, cell, 3))
			if soils.water_near(cell) < 3.2:
				_add_drift(cell, rng, add, 0.02)
			if _is_edge(cell) and rng.randf() < 0.62:
				for i in rng.randi_range(1, 2):
					add.call(&"p_lavender", _spot(rng) * 0.8, rng.randf_range(0.85, 1.3), EDGE_SPIKES[absi(hash(cell / 3)) % EDGE_SPIKES.size()] if rng.randf() < 0.8 else EDGE_SPIKES[rng.randi() % EDGE_SPIKES.size()])
				return
			if bloom > 0.20 and rng.randf() < 0.75:
				for i in 2:
					add.call(&"p_lavender", _spot(rng) * 0.6, rng.randf_range(0.85, 1.15), _pick(SPIKES, cell, 7))
			elif bloom < -0.24 and rng.randf() < 0.6:
				add.call(&"p_poppies", _spot(rng) * 0.6, rng.randf_range(0.9, 1.2), _pick(CUPS, cell, 5))
			else:
				_bloom(cell, rng, add)
			if rng.randf() < 0.035:
				add.call(&"p_blossom_bush", _spot(rng) * 0.6, rng.randf_range(0.8, 1.25), GREENS[rng.randi() % GREENS.size()])
			elif rng.randf() < 0.014:
				_add_leafy(cell, _spot(rng) * 0.5, rng, add)


## ดอกไม้ป่าแซมทุ่งทั่วแผนที่ เป็นกอเล็กสีเดียวกันในละแวก บางช่องมีแต่หญ้า
func _bloom(cell: Vector2i, rng: RandomNumberGenerator, add: Callable) -> void:
	if rng.randf() > BLOOMS:
		return
	var color := _pick(WILD, cell, 3)
	var heart := _spot(rng) * 0.5
	for i in rng.randi_range(1, 3):
		add.call(&"p_lavender", heart + _spot(rng) * 0.4, rng.randf_range(0.80, 1.15), color)


## พุ่มไม้เตี้ยในช่องนี้ รอบบ้าน โรง แปลงผัก ทุ่งข้าว ทราย และหิมะไม่มี
func _add_thicket(cell: Vector2i, rng: RandomNumberGenerator, add: Callable) -> void:
	if _sim.world.zone_at(cell) == Biomes.Kind.SNOW or _sides.has(cell) or _greens.has(cell) or _wheat.has(cell) or furnished.has(cell):
		return
	var count := 0
	# เว้นหนึ่งช่องรอบอาคารและทาง พุ่มไม่ล้ำเข้าแปลงและไม่บังคนเดิน
	if Neighborhoods.around(cell).any(func(near: Vector2i) -> bool: return _occupied.has(near)):
		return
	match _sim.world.terrain_at(cell):
		WorldMap.Terrain.FOREST when not _sim.saplings.has(cell):
			count = rng.randi_range(1, 2) if rng.randf() < 0.40 else 0
		WorldMap.Terrain.GRASS when soils.sand_at(cell) <= 0.45 and not _sim.town.courts().is_field(cell):
			var by_woods := Town.NEIGHBORS.any(func(step: Vector2i) -> bool:
				return _sim.world.in_bounds(cell + step) and _sim.world.terrain_at(cell + step) == WorldMap.Terrain.FOREST)
			if _flowers.get_noise_2d(cell.x * 1.7 - 130.0, cell.y * 1.7 + 70.0) > THICKET:
				count = rng.randi_range(2, 3)
			elif rng.randf() < (0.45 if by_woods else 0.03):
				count = rng.randi_range(1, 2)
	if count == 0:
		return
	var kind: StringName = &"p_blossom_bush" if absi(hash(cell / 5)) % 4 == 0 else &"p_bush"
	var turn := rng.randf() * TAU
	for i in count:
		# ต้นแรกใหญ่ ที่เหลือเล็กลงเกาะอยู่ข้างๆ จึงดูเป็นกอเดียว
		var spot := Vector2.from_angle(turn + TAU / count * i) * rng.randf_range(0.16, 0.30)
		# พุ่มกว้างกว่าหนึ่งช่อง ต้องห่างลำธารมากกว่าดอกไม้
		if soils.is_by_brook(Vector2(cell) + spot, 1.0):
			continue
		add.call(kind, spot, rng.randf_range(1.15, 1.6) if i == 0 else rng.randf_range(0.7, 1.1), _pick(BUSHES, cell, 4))


## ที่ดินที่มีจุดเด่นดูออกได้จากของที่ขึ้นเอง: รวงทอง พุ่มเขียวเข้ม ดอกชมพู ปุยขาว หรือกรวด
func _hint_land(cell: Vector2i, add: Callable) -> void:
	var kind := _sim.virtues.kind_at(cell)
	var luck := absi(hash(cell * 7)) % 100
	if kind == -1 or luck >= 34:
		return
	var spot := Vector2(luck % 6 - 2.5, luck / 6 - 2.5) * 0.12
	match kind:
		Virtues.Kind.WHEAT: add.call(&"p_lavender", spot, 1.0, Color("e6c65c"))
		Virtues.Kind.GREENS: add.call(&"p_bush", spot, 0.42, Color("5f9a5c"))
		Virtues.Kind.FRUIT: add.call(&"p_poppies", spot, 1.0, Color("f0a0b4"))
		Virtues.Kind.WIND: add.call(&"p_poppies", spot, 0.95, Color("f7f3e4"))
		Virtues.Kind.ORE:
			if luck < 5:
				add.call(StringName("r_ore_%d" % (luck % Rocks.ORES)), spot, 0.62, Color.WHITE)
			elif luck < 17:
				add.call(StringName("r_boulder_%d" % (luck % Rocks.BOULDERS)), spot, 0.95, Color.WHITE)
			else:
				add.call(StringName("r_pebbles_%d" % (luck % Rocks.PEBBLES)), spot, 1.4, Color.WHITE)


## ที่ตั้งของปากถ้ำ ผืนแร่ละหนึ่งแห่ง
func _caves() -> Dictionary[Vector2i, bool]:
	if _cave_spots.is_empty():
		for patch in _sim.virtues.patches:
			if patch.kind == Virtues.Kind.ORE:
				_cave_spots[_sim.virtues.cave_of(patch)] = true
	return _cave_spots


## ดอกสีเดียวขึ้นแน่นเป็นกอยาวตามบ้านและริมน้ำ often ยิ่งมากยิ่งหายาก
func _add_drift(cell: Vector2i, rng: RandomNumberGenerator, add: Callable, often: float) -> void:
	var thick := _flowers.get_noise_2d(cell.x * 2.3 + 90.0, cell.y * 2.3) - often
	if thick < 0.0:
		return
	var color := _pick(DRIFTS, cell, 2)
	var heart := _spot(rng) * 0.4
	for i in 5 + mini(int(thick * 16.0), 5):
		add.call(&"p_lavender", heart + Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.42, rng.randf_range(0.70, 1.15), color)


func _is_edge(cell: Vector2i) -> bool:
	return soils.tall_at(cell) > 0.42 and (soils.water_near(cell) < 1.6 or Town.NEIGHBORS.any(func(step: Vector2i) -> bool:
		return _sim.world.in_bounds(cell + step) and soils.sand_at(cell + step) > 0.45) or soils.tall_at(cell) > 0.86)


## ช่องนี้กับอีกสามช่องทางมุมนั้นเป็นหินทั้งหมดหรือไม่
func _is_rocky(cell: Vector2i, corner: Vector2i) -> bool:
	return [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner].all(func(step: Vector2i) -> bool:
		return _sim.world.in_bounds(cell + step) and _sim.world.terrain_at(cell + step) == WorldMap.Terrain.ROCK and not _occupied.has(cell + step))


func _add_leafy(cell: Vector2i, spot: Vector2, rng: RandomNumberGenerator, add: Callable) -> void:
	var pick := rng.randf()
	var blooming := _flowers.get_noise_2d(cell.x + 40.0, cell.y) > 0.22
	if blooming and pick < 0.8:
		add.call(&"p_round" if pick < 0.4 else &"p_oval", spot, rng.randf_range(0.62, 0.92), _pick(BLOSSOMS, cell, 6))
	elif pick < 0.40:
		add.call(&"p_round", spot, rng.randf_range(0.70, 1.05), GREENS[rng.randi() % GREENS.size()])
	elif pick < 0.66:
		add.call(&"p_oval", spot, rng.randf_range(0.70, 1.05), GREENS[rng.randi() % GREENS.size()])
	elif pick < 0.80:
		add.call(&"p_fruit" if pick < 0.74 else &"p_orange", spot, rng.randf_range(0.75, 1.0), GREENS[rng.randi() % GREENS.size()])
	else:
		add.call(&"p_birch", spot, rng.randf_range(0.80, 1.1), WARMS[rng.randi() % WARMS.size()] if pick > 0.94 else GREENS[3])


## ช่องใกล้กันได้สีเดียวกัน ดอกไม้จึงขึ้นเป็นกลุ่มสี
func _pick(from: Array[Color], cell: Vector2i, block: int) -> Color:
	return from[absi(hash(cell / block)) % from.size()]
