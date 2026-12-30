class_name Wildlife
extends Node3D
## สัตว์ป่ารอบเมือง: ฝูงกวางกับจิ้งจอกที่ชายป่า ผีเสื้อกลางวัน หิ่งห้อยกลางคืน และปลากระโดด เป็นภาพล้วน

const KINDS: Array[StringName] = [&"p_deer", &"p_doe", &"p_doe", &"p_deer", &"p_doe", &"p_doe", &"p_fox", &"p_fox"]
## ตัวที่เดินตาม เทียบกับลำดับข้างบน
const LEADERS: Array[int] = [0, 0, 0, 3, 3, 3, 6, 7]
const COATS: Dictionary[StringName, Array] = {
	&"p_deer": [Color("b98654"), Color("a8744a")], &"p_doe": [Color("c79a68"), Color("bb8a5a")], &"p_fox": [Color("d9793f"), Color("cf6a38")]}
## ก้าวขาไปข้างหน้าได้ไกลเท่าใดตอนเดินและตอนวิ่ง หน่วยของโมเดล
const REACH: Dictionary[StringName, Vector2] = {&"p_deer": Vector2(0.13, 0.24), &"p_doe": Vector2(0.13, 0.24), &"p_fox": Vector2(0.07, 0.13)}
const SIZES: Dictionary[StringName, float] = {&"p_deer": 0.84, &"p_doe": 0.76, &"p_fox": 0.78}
const SPEEDS: Dictionary[StringName, float] = {&"p_deer": 0.8, &"p_doe": 0.8, &"p_fox": 1.15}
const HURRY := 4.2
## อยู่ห่างจากอาคารกี่ช่อง ตกใจคนที่ใกล้กว่ากี่ช่อง และห่างจ่าฝูงได้กี่ช่อง
const SHY_OF_TOWN := 3
const SHY_OF_PEOPLE := 3.4
const HERD := 2.6
const RANGE := 27
const BUTTERFLIES := 16
const WINGS: Array[Color] = [Color("f7d25a"), Color("f59ab2"), Color("9cc7f0"), Color("fbf3e4"), Color("f4935a")]
const NEAR := 17.0
const GLOW := Color("e6f58a")
const FIREFLIES := 46
const FISH := 3
const SCALES: Array[Color] = [Color("8fb0b8"), Color("d98a5a"), Color("a9b08f")]
const LEAP := Vector2(1.5, 0.75)
const LEAP_SECONDS := 0.95


class Beast:
	var kind: StringName
	var many: MultiMesh
	var index: int
	var leader: Beast
	var place := Vector3.ZERO
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var part := 1.0
	var wait := 0.0
	var heading := 0.0
	var hurry := 1.0
	var phase := 0.0
	## ก้าวสะสม และก้มหัวอยู่แค่ไหน
	var stride := 0.0
	var bow := 0.0


class Fish:
	var from := Vector3.ZERO
	var way := Vector3.ZERO
	var age := -1.0
	var wait := 0.0


var _sim: Simulation
var _rng := RandomNumberGenerator.new()
var _beasts: Array[Beast] = []
var _looking := 0
var _butterflies: MultiMesh
var _gardens: Array[Vector3] = []
var _fishes: Array[Fish] = []
var _fish: MultiMesh
var _glows := Puffs.create(FIREFLIES, 5.5, GLOW, 0.11, null)
var _focus := Vector3.ZERO


func setup(sim: Simulation) -> void:
	_sim = sim
	_rng.seed = 31
	var amounts: Dictionary[StringName, int] = {}
	for kind in KINDS:
		amounts[kind] = amounts.get(kind, 0) + 1
	var packs: Dictionary[StringName, MultiMesh] = {}
	var used: Dictionary[StringName, int] = {}
	for kind in amounts:
		var colors: Array[Color] = []
		for i in amounts[kind]:
			colors.append(COATS[kind][i % COATS[kind].size()])
		packs[kind] = _flock(kind, colors)
	for i in KINDS.size():
		var beast := Beast.new()
		beast.kind = KINDS[i]
		beast.many = packs[beast.kind]
		beast.index = used.get(beast.kind, 0)
		used[beast.kind] = beast.index + 1
		beast.phase = _rng.randf() * TAU
		beast.wait = _rng.randf_range(1.0, 6.0)
		_beasts.append(beast)
		beast.leader = _beasts[LEADERS[i]]
		_settle(beast)
	var wings: Array[Color] = []
	for i in BUTTERFLIES:
		wings.append(WINGS[i % WINGS.size()])
		_gardens.append(Vector3.INF)
	_butterflies = _flock(&"p_butterfly", wings)
	for i in FISH:
		_fishes.append(Fish.new())
		_fishes[i].wait = _rng.randf_range(1.0, 5.0)
	_fish = _flock(&"p_fish", SCALES)
	_glows.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_glows.emission_box_extents = Vector3(16, 0.7, 16)
	_glows.direction = Vector3(0.4, 0.5, 0.2)
	_glows.spread = 180.0
	_glows.initial_velocity_min = 0.10
	_glows.initial_velocity_max = 0.38
	add_child(_glows)


func _flock(kind: StringName, colors: Array[Color]) -> MultiMesh:
	var places: Array[Transform3D] = []
	places.resize(colors.size())
	places.fill(Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := Look.scatter(self, kind, places, colors, Look.beast(kind) if REACH.has(kind) else Look.body())
	node.custom_aabb = AABB(Vector3(-4, -2, -4), Vector3(_sim.world.size.x * Grid3D.CELL + 8, 40, _sim.world.size.y * Grid3D.CELL + 8))
	return node.multimesh


## power คือความมืด 0 กลางวัน ถึง 1 กลางคืน
func update(delta: float, power: float, focus: Vector3, footprints: Footprints) -> void:
	_focus = focus
	_looking = (_looking + 1) % _beasts.size()
	_watch_out(_beasts[_looking])
	for beast in _beasts:
		_roam(beast, delta)
		if beast.part < 1.0:
			footprints.step_on(beast.place)
	var warm := Look.season.x + Look.season.y > 0.5
	_flutter(warm and power < 0.35, delta)
	_glows.position = focus + Vector3.UP * 1.1
	_glows.emitting = warm and power > 0.55
	for i in FISH:
		_leap(i, delta)


## เมืองหรือที่ดินเปลี่ยน ตัวที่อยู่ไม่ได้แล้วย้ายไป
func reshape() -> void:
	for beast in _beasts:
		if not _is_wild(Grid3D.to_cell(beast.place)):
			_settle(beast)
		else:
			beast.place.y = Grid3D.floor_under(beast.place)
			beast.from = beast.place
			beast.to = beast.place
			beast.part = 1.0


## ป่าหรือทุ่งที่ห่างเมือง
func _is_wild(cell: Vector2i) -> bool:
	if not _sim.world.in_bounds(cell) or _sim.world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST]:
		return false
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(SHY_OF_TOWN)).all(func(near: Vector2i) -> bool:
		return _sim.town.building_at(near) == null and (not _sim.town.has_road(near) or (near - cell).length_squared() > 2) and _sim.town.decor_at(near) in [&"", Decor.RUIN])


## ชายป่าที่เห็นได้ ไม่ใช่กลางดงทึบ
func _is_edge(cell: Vector2i) -> bool:
	return _sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return _sim.world.terrain_at(cell + step) == WorldMap.Terrain.FOREST)


func _settle(beast: Beast) -> void:
	var middle := _sim.world.heart
	var spot := Town.NOWHERE
	for attempt in 260:
		var cell := middle + Vector2i(_rng.randi_range(-RANGE, RANGE), _rng.randi_range(-RANGE, RANGE))
		if beast.leader != beast:
			cell = Grid3D.to_cell(beast.leader.place) + Vector2i(_rng.randi_range(-2, 2), _rng.randi_range(-2, 2))
		if _is_wild(cell) and (beast.leader != beast or _is_edge(cell)):
			spot = cell
			break
	beast.part = 1.0
	beast.place = Grid3D.to_world(Vector2(spot)) if spot != Town.NOWHERE else Vector3(0, -50, 0)
	beast.from = beast.place
	beast.to = beast.place
	beast.heading = _rng.randf() * TAU


func _watch_out(beast: Beast) -> void:
	if beast.hurry > 1.0 or beast.place.y < -20.0:
		return
	var spot := Vector2(beast.place.x, beast.place.z) / Grid3D.CELL
	for villager in _sim.villagers:
		if not villager.indoors and villager.position.distance_squared_to(spot) < SHY_OF_PEOPLE * SHY_OF_PEOPLE:
			_step(beast, spot - villager.position)
			beast.hurry = HURRY
			return


func _roam(beast: Beast, delta: float) -> void:
	if beast.place.y < -20.0:
		return
	if beast.part >= 1.0:
		beast.wait -= delta
		if beast.wait <= 0.0:
			beast.hurry = 1.0
			_step(beast, Vector2.ZERO)
			beast.wait = _rng.randf_range(2.0, 9.0) if _rng.randf() < 0.6 else 0.1
	else:
		beast.part = minf(1.0, beast.part + delta * SPEEDS[beast.kind] * beast.hurry / maxf(0.1, beast.from.distance_to(beast.to)))
		if beast.part >= 1.0 and beast.hurry > 1.0:
			beast.hurry = 1.0
			beast.wait = 1.6
	var way := beast.to - beast.from
	beast.place = beast.from.lerp(beast.to, beast.part)
	var at := beast.place
	at.y = Grid3D.floor_under(at)
	var is_moving := beast.part < 1.0
	if is_moving:
		beast.heading = lerp_angle(beast.heading, atan2(way.x, way.z), 1.0 - exp(-7.0 * delta))
	var turn := Basis(Vector3.UP, beast.heading)
	if is_moving:
		var runs := beast.hurry > 1.0
		var reach := REACH[beast.kind].y if runs else REACH[beast.kind].x
		beast.stride += SPEEDS[beast.kind] * beast.hurry * delta / ((9.0 if runs else 4.0) * reach * SIZES[beast.kind]) * TAU
		if runs:
			# วิ่งเผ่น ทั้งตัวลอยหนึ่งครั้งต่อหนึ่งรอบขา
			at.y += maxf(0.0, sin(beast.stride)) * 0.22 * SIZES[beast.kind]
			turn *= Basis(Vector3.RIGHT, -cos(beast.stride) * 0.13)
		else:
			at.y += absf(sin(beast.stride)) * 0.012
		beast.bow = 0.0
		beast.many.set_instance_custom_data(beast.index, Look.gait(beast.stride, reach, runs))
	else:
		beast.bow = move_toward(beast.bow, smoothstep(0.1, 0.5, sin(Look.now * 0.5 + beast.phase)), delta * 1.2)
		beast.many.set_instance_custom_data(beast.index, Look.gait(0.0, 0.0, false, beast.bow))
	beast.many.set_instance_transform(beast.index, Transform3D(turn.scaled_local(Vector3.ONE * SIZES[beast.kind]), at))


## เดินไปช่องข้างๆ away คือทิศที่อยากหนี ไม่มีก็เดินเล่น ตัวตามไม่ห่างจ่าฝูง
func _step(beast: Beast, away: Vector2) -> void:
	var cell := Grid3D.to_cell(beast.place)
	var best := Town.NOWHERE
	var most := -INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var step := Vector2i(x, y)
			if step == Vector2i.ZERO or not _is_wild(cell + step) or not _is_wild(cell + step / 2):
				continue
			var score := _rng.randf() + (0.5 if _is_edge(cell + step) else 0.0)
			if away != Vector2.ZERO:
				score += Vector2(step).dot(away.normalized()) * 2.0
			elif beast.leader != beast:
				score -= maxf(0.0, Vector2(cell + step).distance_to(Vector2(beast.leader.place.x, beast.leader.place.z) / Grid3D.CELL) - HERD) * 2.0
			if score > most:
				most = score
				best = cell + step
	if best == Town.NOWHERE:
		return
	beast.from = beast.place
	beast.to = Grid3D.to_world(Vector2(best) + Vector2(_rng.randf_range(-0.12, 0.12), _rng.randf_range(-0.12, 0.12)))
	beast.part = 0.0


## ผีเสื้อบินวนอยู่เหนือทุ่งใกล้ที่กล้องมอง
func _flutter(on: bool, delta: float) -> void:
	for i in BUTTERFLIES:
		var home := _gardens[i]
		if home == Vector3.INF or Vector2(home.x - _focus.x, home.z - _focus.z).length() > NEAR * 1.5:
			var cell := Grid3D.to_cell(_focus + Vector3(_rng.randf_range(-NEAR, NEAR), 0, _rng.randf_range(-NEAR, NEAR)))
			if _sim.world.in_bounds(cell) and _sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS and _sim.town.building_at(cell) == null and not _sim.town.has_road(cell):
				_gardens[i] = Grid3D.to_world(Vector2(cell))
			else:
				_butterflies.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
				continue
			home = _gardens[i]
		var time := Look.now * 0.42 + i * 7.3
		var offset := func(t: float) -> Vector3:
			return Vector3(sin(t * 1.9) * 1.1 + sin(t * 5.1) * 0.25, 0.75 + sin(t * 3.3) * 0.32 + sin(t * 11.0) * 0.06, cos(t * 1.4) * 1.1 + cos(t * 4.3) * 0.25)
		var at: Vector3 = home + offset.call(time)
		var ahead: Vector3 = offset.call(time + 0.05) - offset.call(time)
		var size := 1.5 if on else 0.0
		_butterflies.set_instance_transform(i, Transform3D(Basis(Vector3.UP, atan2(-ahead.x, -ahead.z) + PI).scaled_local(Vector3.ONE * size), at))


func _leap(index: int, delta: float) -> void:
	var fish := _fishes[index]
	if fish.age < 0.0:
		fish.wait -= delta
		if fish.wait > 0.0:
			return
		fish.wait = _rng.randf_range(2.5, 8.0)
		var cell := Grid3D.to_cell(_focus + Vector3(_rng.randf_range(-NEAR, NEAR), 0, _rng.randf_range(-NEAR, NEAR)) * 1.2)
		if Look.season.w > 0.5 or not Neighborhoods.around(cell).all(func(near: Vector2i) -> bool: return _sim.town.is_open_water(near)) or not _sim.town.is_open_water(cell):
			return
		fish.from = Grid3D.to_water(Vector2(cell))
		fish.way = Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
		fish.age = 0.0
		_splash(fish.from)
	fish.age += delta
	var part := fish.age / LEAP_SECONDS
	if part >= 1.0:
		fish.age = -1.0
		_splash(fish.from + fish.way * LEAP.x)
		_fish.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		return
	var at := fish.from + fish.way * LEAP.x * part + Vector3.UP * (sin(part * PI) * LEAP.y - 0.05)
	var climb := atan2(cos(part * PI) * PI * LEAP.y, LEAP.x)
	_fish.set_instance_transform(index, Transform3D((Basis(Vector3.UP, atan2(fish.way.x, fish.way.z)) * Basis(Vector3.RIGHT, -climb)).scaled_local(Vector3.ONE * 1.7), at))


func _splash(at: Vector3) -> void:
	var drops := Puffs.create(9, 0.7, Color(0.92, 0.98, 1.0, 0.9), 0.16, null)
	drops.one_shot = true
	drops.explosiveness = 0.95
	drops.spread = 55.0
	drops.direction = Vector3.UP
	drops.gravity = Vector3(0, -4.5, 0)
	drops.initial_velocity_min = 0.9
	drops.initial_velocity_max = 1.9
	drops.position = at
	drops.finished.connect(drops.queue_free)
	add_child(drops)
	drops.emitting = true
