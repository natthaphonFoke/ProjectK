class_name Critters
extends Node3D
## สัตว์และเรือที่ทำให้เมืองมีชีวิต เป็นภาพล้วน ไม่มีผลกับเกมและไม่ถูกบันทึก

enum Way { WALK, SWIM, FLY, SAIL }

const COUNTS: Dictionary[StringName, int] = {&"p_sheep": 8, &"p_cow": 3, &"p_hen": 9, &"p_duck": 10, &"p_gull": 9, &"p_boat": 5}
const WAYS: Dictionary[StringName, Way] = {
	&"p_sheep": Way.WALK, &"p_cow": Way.WALK, &"p_hen": Way.WALK, &"p_duck": Way.SWIM, &"p_gull": Way.FLY, &"p_boat": Way.SAIL}
const SIZES: Dictionary[StringName, float] = {
	&"p_sheep": 0.86, &"p_cow": 0.92, &"p_hen": 0.85, &"p_duck": 0.85, &"p_gull": 0.85, &"p_boat": 0.95}
const SPEEDS: Dictionary[StringName, float] = {&"p_sheep": 0.7, &"p_cow": 0.5, &"p_hen": 0.9, &"p_duck": 0.35}
## กระโดดกี่ครั้งต่อหนึ่งช่องและสูงเท่าใด
const HOPS: Dictionary[StringName, Vector2] = {&"p_hen": Vector2(6, 0.07)}
## สัตว์สี่ขาก้าวขาไปข้างหน้าได้ไกลเท่าใด หน่วยของโมเดล
const REACH: Dictionary[StringName, float] = {&"p_sheep": 0.085, &"p_cow": 0.12}
const HEN_COLORS: Array[Color] = [Color("fbf4e6"), Color("c9793f"), Color("8a5a3c"), Color("f1d9a8")]
const DUCK_COLORS: Array[Color] = [Color("fbf6ea"), Color("b98a5c"), Color("f4dc94")]
## สัตว์บกอยู่ในระยะกี่ช่องจากกลางเมือง
const HOME_RANGE := 13
## ไก่วิ่งหนีคนที่เข้าใกล้กว่านี้
## เรือใบใหญ่จอดห่างสะพานและท่าเรืออย่างน้อยกี่ช่อง
const BOAT_ROOM := 2
const SHY_DISTANCE := 1.1
const HURRY := 3.0
## ทุ่งข้างบ้านหนึ่งทุ่งมีสัตว์ชนิดนี้กี่ตัว
const GRAZERS: Dictionary[StringName, int] = {&"p_sheep": 2, &"p_cow": 1}
## แกะในคอก: คอกละกี่ตัว และแสดงได้มากสุดกี่คอก
const FLOCK := 4
const PENS := 6
## ทุ่งหน้าคอกที่แกะเดินได้ เทียบกับกลางคอกที่หันหน้าไปทาง +Z
const MEADOW := Rect2(-2.2, 0.35, 4.4, 1.9)


class Critter:
	var kind: StringName
	var index: int
	var from: Vector3
	var to: Vector3
	## 0 ถึง 1 ระหว่าง from กับ to
	var part := 1.0
	var wait := 0.0
	var heading := 0.0
	var phase := 0.0
	## ก้าวเดินสะสม หนึ่งรอบขาคือ TAU และก้มหัวอยู่แค่ไหน
	var stride := 0.0
	var bow := 0.0
	var hurry := 1.0
	var place := Vector3.ZERO
	## คอกที่อยู่ คืน null ถ้าเป็นสัตว์ที่เดินอิสระ
	var pen: Building
	## ทุ่งหน้าบ้านที่ตัวนี้อยู่ ไม่มีพื้นที่ถ้าเดินอิสระ
	var field := Rect2i()
	## แกะในคอก แม้ยังไม่มีคอก
	var is_kept := false


var _sim: Simulation
var _rng := RandomNumberGenerator.new()
var _many: Dictionary[StringName, MultiMesh] = {}
var _critters: Array[Critter] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	_rng.seed = 12
	sim.town.changed.connect(_fill_pens)
	sim.town.changed.connect(_fill_fields)
	sim.town.changed.connect(_make_way)
	for kind in COUNTS:
		var spots: Array[Transform3D] = []
		var colors: Array[Color] = []
		var count := COUNTS[kind] + (FLOCK * PENS if kind == &"p_sheep" else 0)
		for i in count:
			var critter := Critter.new()
			critter.kind = kind
			critter.index = i
			critter.phase = _rng.randf() * TAU
			critter.heading = _rng.randf() * TAU
			critter.wait = _rng.randf() * 4.0
			critter.is_kept = i >= COUNTS[kind]
			critter.place = _first_place(kind, i)
			critter.from = critter.place
			critter.to = critter.place
			_critters.append(critter)
			spots.append(Transform3D(Basis.IDENTITY, critter.place))
			colors.append(HEN_COLORS[i % HEN_COLORS.size()] if kind == &"p_hen" else DUCK_COLORS[i % DUCK_COLORS.size()] if kind == &"p_duck" else Color.WHITE)
		var node := Look.scatter(self, kind, spots, colors, Look.beast(kind) if REACH.has(kind) else Look.body())
		_many[kind] = node.multimesh
		node.custom_aabb = AABB(Vector3(-60, -2, -60), Vector3(_sim.world.size.x * Grid3D.CELL + 120, 60, _sim.world.size.y * Grid3D.CELL + 120))
	_fill_pens()
	_fill_fields()


## ผู้เล่นปรับที่ดิน ตัวที่ยืนอยู่ไม่ได้แล้วย้ายไปที่อื่น
func reshape() -> void:
	for critter in _critters:
		# ถมน้ำตรงที่เรือจอด เรือย้ายไปลอยที่อื่น
		if WAYS[critter.kind] == Way.SAIL and critter.index < 2 and critter.place != Vector3.ZERO and not _suits(critter.kind, Grid3D.to_cell(critter.place)):
			critter.place = _first_place(critter.kind, critter.index)
		if critter.pen or WAYS[critter.kind] not in [Way.WALK, Way.SWIM]:
			continue
		if not _suits(critter.kind, Grid3D.to_cell(critter.place)) or not _suits(critter.kind, Grid3D.to_cell(critter.to)):
			critter.place = _first_place(critter.kind, critter.index)
			critter.part = 1.0
		critter.place.y = Grid3D.floor_under(critter.place)
		critter.from = critter.place
		if critter.part >= 1.0:
			critter.to = critter.place
		else:
			critter.part = 0.0
			critter.to.y = Grid3D.floor_under(critter.to)


## แจกแกะให้คอกที่สร้างเสร็จ คอกที่ถูกรื้อแกะหายไป
func _fill_pens() -> void:
	var pens: Array = _sim.town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.PASTURE and b.is_done())
	for critter in _critters:
		if not critter.is_kept:
			continue
		var number := (critter.index - COUNTS[critter.kind]) / FLOCK
		var pen: Building = pens[number] if number < pens.size() else null
		if pen != critter.pen:
			critter.pen = pen
			if pen:
				critter.place = _pen_spot(pen)
				critter.from = critter.place
				critter.to = critter.place
				critter.part = 1.0


## สัตว์ที่เดินอิสระเข้าไปอยู่ในทุ่งที่มีกำแพง ทุ่งละวัวหนึ่งแกะสอง
func _fill_fields() -> void:
	var fields := _sim.town.courts().fields
	for critter in _critters:
		if critter.is_kept or not GRAZERS.has(critter.kind):
			continue
		var number := critter.index / GRAZERS[critter.kind]
		critter.field = fields[number] if number < fields.size() else Rect2i()
		var cell := Grid3D.to_cell(critter.place)
		if critter.field.has_area() and not critter.field.has_point(cell):
			critter.place = Grid3D.to_world(Vector2(critter.field.position) + Vector2(critter.field.size - Vector2i.ONE) * Vector2(_rng.randf(), _rng.randf()))
		elif not _suits(critter.kind, cell, critter.field):
			critter.place = _first_place(critter.kind, critter.index)
		else:
			continue
		critter.from = critter.place
		critter.to = critter.place
		critter.part = 1.0


func _pen_spot(pen: Building) -> Vector3:
	var spot := Vector3(_rng.randf_range(MEADOW.position.x, MEADOW.end.x), 0, _rng.randf_range(MEADOW.position.y, MEADOW.end.y))
	return Grid3D.to_world(pen.middle()) + Basis(Vector3.UP, pen.yaw()) * spot


func update(delta: float, footprints: Footprints) -> void:
	for critter in _critters:
		match WAYS[critter.kind]:
			Way.FLY: _fly(critter)
			Way.SAIL: _sail(critter, delta)
			_: _roam(critter, delta)
		if WAYS[critter.kind] == Way.WALK and critter.part < 1.0:
			footprints.step_on(critter.place)


func _first_place(kind: StringName, index: int) -> Vector3:
	var middle := _sim.world.heart
	var way := WAYS[kind]
	if way == Way.WALK or way == Way.SWIM or (way == Way.SAIL and index < 2):
		var reach := HOME_RANGE if way == Way.WALK else 24
		for attempt in 400:
			var cell := middle + Vector2i(_rng.randi_range(-reach, reach), _rng.randi_range(-reach, reach))
			if _suits(kind, cell):
				return Grid3D.to_world(Vector2(cell))
	# ไม่มีที่ให้จอด ไปลอยในทะเลนอกเกาะ
	return Grid3D.to_world(Vector2(-7, 9 * index)) if way == Way.SAIL and index < 2 else Vector3.ZERO


func _suits(kind: StringName, cell: Vector2i, field := Rect2i()) -> bool:
	if WAYS[kind] == Way.WALK:
		if field.has_area():
			return field.has_point(cell)
		if _sim.town.courts().court_at(cell) or _sim.town.courts().is_field(cell):
			return false
		return _sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS and not _sim.town.has_road(cell) and _sim.town.building_at(cell) == null and not _sim.town.is_yard(cell) \
			and not Neighborhoods.around(cell).any(_sim.town.is_yard)
	for around in Neighborhoods.around(cell):
		if not _sim.town.is_water(around) or _sim.town.building_at(around):
			return false
	# เป็ดลอดใต้สะพานได้ เรือไม่ได้
	return _sim.world.terrain_at(cell) == WorldMap.Terrain.WATER and (WAYS[kind] != Way.SAIL or not _near_road(cell))


func _near_road(cell: Vector2i) -> bool:
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(BOAT_ROOM)).any(func(near: Vector2i) -> bool: return _sim.town.is_water(near) and not _sim.town.is_open_water(near))


## มีสะพานหรือท่าเรือมาสร้างตรงที่เรือจอด เรือย้ายไปจอดที่อื่น
func _make_way() -> void:
	for critter in _critters:
		if WAYS[critter.kind] == Way.SAIL and critter.index < 2 and critter.place != Vector3.ZERO and _near_road(Grid3D.to_cell(critter.place)):
			critter.place = _first_place(critter.kind, critter.index)


func _roam(critter: Critter, delta: float) -> void:
	if critter.is_kept and critter.pen == null:
		_many[critter.kind].set_instance_transform(critter.index, Transform3D(Basis.from_scale(Vector3.ZERO), critter.place))
		return
	var swims := WAYS[critter.kind] == Way.SWIM
	if critter.part >= 1.0:
		critter.wait -= delta
		if critter.kind == &"p_hen" and _someone_near(critter.place):
			critter.wait = 0.0
			critter.hurry = HURRY
		if critter.wait <= 0.0:
			_choose(critter)
	else:
		critter.part = minf(1.0, critter.part + delta * SPEEDS[critter.kind] * critter.hurry / maxf(0.1, critter.from.distance_to(critter.to)))
		if critter.part >= 1.0:
			critter.hurry = 1.0
			critter.wait = _rng.randf_range(1.0, 6.0) if _rng.randf() < 0.6 else 0.05
	var moving := critter.part < 1.0
	critter.place = critter.from.lerp(critter.to, critter.part)
	var way := critter.to - critter.from
	if moving:
		critter.heading = lerp_angle(critter.heading, atan2(way.x, way.z), 1.0 - exp(-6.0 * delta))
	var turn := Basis(Vector3.UP, critter.heading)
	var at := critter.place
	var stretch := 1.0
	if swims:
		at.y = maxf(at.y, 0.0) + GroundView.WATER_HEIGHT - 0.01 + sin(Look.now * 1.7 + critter.phase) * 0.025
		turn *= Basis(Vector3.BACK, sin(Look.now * 1.4 + critter.phase) * 0.07)
		# จุ่มหัวหาอาหาร
		var dip := smoothstep(0.92, 0.99, sin(Look.now * 0.5 + critter.phase * 3.0))
		turn *= Basis(Vector3.RIGHT, dip * 1.1)
	elif REACH.has(critter.kind):
		at.y = Grid3D.floor_under(at)
		_step_out(critter, moving, delta)
		if moving:
			# ตัวโยกเบาๆ ตามก้าว ไม่ลอยจากพื้น
			at.y += absf(sin(critter.stride)) * 0.012
			turn *= Basis(Vector3.BACK, sin(critter.stride) * 0.025)
		else:
			stretch = 1.0 + 0.012 * sin(Look.now * 2.2 + critter.phase)
	elif moving:
		var hop := HOPS[critter.kind]
		var beat := critter.part * hop.x * PI
		at.y = Grid3D.floor_under(at) + absf(sin(beat)) * hop.y
		stretch = 1.0 + 0.10 * (absf(sin(beat)) - 0.5)
		turn *= Basis(Vector3.BACK, sin(beat) * 0.07)
	elif critter.kind == &"p_hen":
		turn *= Basis(Vector3.RIGHT, 0.55 * smoothstep(0.2, 0.7, sin(Look.now * 7.0 + critter.phase)) * smoothstep(-0.2, 0.2, sin(Look.now * 0.9 + critter.phase)))
	# แกะในคอกขนฟูขึ้นจนถึงเวลาตัดขน
	var wool := lerpf(0.86, 1.14, critter.pen.ready / Production.MAX_READY) if critter.pen else 1.0
	_show(critter, at, turn, Vector3(2.0 - stretch, stretch, 2.0 - stretch) * wool)


## ขาก้าวพอดีกับระยะที่ตัวเดินไป เท้าจึงไม่ไถลบนพื้น ยืนแล้วก้มเล็มหญ้าเป็นช่วงๆ
func _step_out(critter: Critter, moving: bool, delta: float) -> void:
	var reach := REACH[critter.kind]
	if moving:
		critter.stride += SPEEDS[critter.kind] * critter.hurry * delta / (4.0 * reach * SIZES[critter.kind]) * TAU
	var goal := 0.0 if moving else smoothstep(-0.35, 0.1, sin(Look.now * 0.45 + critter.phase)) * (0.92 + 0.08 * sin(Look.now * 5.0 + critter.phase))
	critter.bow = move_toward(critter.bow, goal, delta * 1.4)
	_many[critter.kind].set_instance_custom_data(critter.index, Look.gait(critter.stride, reach if moving and critter.bow < 0.15 else 0.0, false, critter.bow))


func _choose(critter: Critter) -> void:
	if critter.pen:
		critter.from = critter.place
		critter.to = _pen_spot(critter.pen)
		critter.part = 0.0
		return
	var cell := Grid3D.to_cell(critter.place)
	var options: Array[Vector2i] = []
	for next in Neighborhoods.around(cell):
		if _suits(critter.kind, next, critter.field):
			options.append(next)
	critter.wait = 1.0
	if options.is_empty():
		return
	var spot := Vector2(options[_rng.randi() % options.size()]) + Vector2(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3))
	critter.from = critter.place
	critter.to = Grid3D.to_world(spot)
	critter.part = 0.0


func _someone_near(place: Vector3) -> bool:
	var spot := Vector2(place.x, place.z) / Grid3D.CELL
	for villager in _sim.villagers:
		if not villager.indoors and villager.position.distance_squared_to(spot) < SHY_DISTANCE * SHY_DISTANCE:
			return true
	return false


func _fly(critter: Critter) -> void:
	var middle := Vector3(_sim.world.size.x, 0.0, _sim.world.size.y) * Grid3D.CELL / 2.0
	var angle := critter.index * 2.4
	var center := middle + Vector3(cos(angle), 0, sin(angle)) * (9.0 + critter.index * 3.0)
	var radius := 6.0 + critter.index % 4 * 2.2
	var way := 1.0 if critter.index % 2 else -1.0
	var turn := Look.now * way * 2.6 / radius + critter.phase
	var at := center + Vector3(cos(turn) * radius, 6.0 + critter.index % 5 * 0.9 + sin(Look.now * 0.6 + critter.phase) * 0.7, sin(turn) * radius * 0.8)
	var ahead := Vector3(-sin(turn), 0, cos(turn) * 0.8) * way
	# บินข้ามเนินโดยไม่ชน
	at.y += Grid3D.floor_under(at)
	critter.place = at
	_show(critter, at, Basis(Vector3.UP, atan2(ahead.x, ahead.z)) * Basis(Vector3.BACK, 0.35 * way), Vector3.ONE)


## สองลำแรกจอดในทะเลสาบ ที่เหลือแล่นรอบเกาะ
func _sail(critter: Critter, delta: float) -> void:
	var at := critter.place
	if critter.index < 2:
		critter.heading += sin(Look.now * 0.21 + critter.phase) * 0.05 * delta
	else:
		critter.phase += delta * 0.011
		var half := Vector3(_sim.world.size.x, 0, _sim.world.size.y) * Grid3D.CELL / 2.0
		var point := func(turn: float) -> Vector3:
			var around := Vector3(signf(cos(turn)) * sqrt(absf(cos(turn))), 0, signf(sin(turn)) * sqrt(absf(sin(turn))))
			return half + around * (half + Vector3(9, 0, 9) + Vector3(3, 0, 3) * (critter.index - 2))
		at = point.call(critter.phase)
		var ahead: Vector3 = point.call(critter.phase + 0.01) - at
		critter.heading = atan2(ahead.x, ahead.z)
	at.y = (maxf(Grid3D.floor_under(at), 0.0) if critter.index < 2 else 0.0) + GroundView.WATER_HEIGHT + 0.06 + sin(Look.now * 1.1 + critter.index * 2.0) * 0.05
	var rock := Basis(Vector3.BACK, sin(Look.now * 0.9 + critter.index) * 0.06) * Basis(Vector3.RIGHT, sin(Look.now * 1.3 + critter.index) * 0.04)
	_show(critter, at, Basis(Vector3.UP, critter.heading) * rock, Vector3.ONE)


func _show(critter: Critter, at: Vector3, turn: Basis, stretch: Vector3) -> void:
	_many[critter.kind].set_instance_transform(critter.index, Transform3D(turn * Basis.from_scale(stretch * SIZES[critter.kind]), at))
