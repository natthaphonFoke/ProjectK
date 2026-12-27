class_name Wayfarers
extends Node3D
## คนเดินทางที่ผ่านเมืองเรา: นักเดินทางสามคนมาดูรูปปั้น นั่งล้อมกองไฟตอนค่ำ ค้างคืนแล้วไปต่อ และเกวียนที่แค่ผ่านทาง
## เป็นภาพล้วน ไม่มีผลกับเกมและไม่ถูกบันทึก อยู่ที่ไหนคิดจากวันและชั่วโมง เปิดเกมใหม่จึงเจอที่เดิม

enum Stop { AWAY, SIGHT, FIRE, INN, ROAD }

## มาทุกกี่วัน วันแรกวันไหน และแต่ละช่วงเริ่มกี่โมง
const EVERY := 4
const FIRST_DAY := 2
const ARRIVE := 12.5
const DUSK := 17.4
const BEDTIME := 21.3
const LEAVE := 7.4
## เกวียนผ่านทางออกเดินชั่วโมงไหน
const WAGON_HOURS: Array[float] = [8.6, 15.2]
const GAP := 0.75
const PACE := 1.55
const TALK := Vector2(5.0, 11.0)
const SIZE: Array[float] = [1.34, 1.08, 1.26]
## คนวาดแผนที่ผู้สูงโปร่ง หมอยาตัวเล็ก และพ่อครัวพเนจร
const PARTS: Array[Array] = [
	[&"body", &"hair_long", &"hat_straw", &"cape", &"staff"],
	[&"body", &"hair_bun", &"robe", &"scarf"],
	[&"body", &"hair_short", &"beard", &"apron", &"hat_knit"]]
const CLOTHES: Array[Color] = [Color("d9cbb0"), Color("6fa58c"), Color("c98a4a")]
const FELTS: Array[Color] = [Color("3d6f86"), Color("7fb39a"), Color("a8483f")]
const ACCENTS: Array[Color] = [Color("e0a83c"), Color("f0d9a0"), Color("4d6a8c")]
const PANTS := Color("5a4a42")
const HAIRS: Array[Color] = [Color("5b3a2a"), Color("b5633c"), Color("d8d2c4")]


class Guest extends Traveler:
	var node := Node3D.new()
	var model: Node3D
	var player: AnimationPlayer
	var pose: StringName
	var goal := Town.NOWHERE
	## จุดที่ยืนหรือนั่งจริงเทียบกับกลางช่อง
	var lean := Vector2.ZERO
	var face := Vector2.ZERO
	var until_talk := 0.0
	var turn := 0
	var steps := 0.0

	func speed() -> float:
		return PACE


class Wagon extends Traveler:
	func speed() -> float:
		return 1.45


var _sim: Simulation
var _guests: Array[Guest] = []
var _stop := Stop.AWAY
var _gate := Town.NOWHERE
var _wagon := Wagon.new()
var _wagon_view := MerchantView.new()
var _wagon_place := Region.Place.SALT_BAY
var _wagon_hour := -1
var _legs: Array[Vector2i] = []
var _rng := RandomNumberGenerator.new()
var _version := -1
var _is_first := true


func setup(sim: Simulation) -> void:
	_sim = sim
	add_child(_wagon_view)
	for i in PARTS.size():
		_guests.append(_create(i))


func _create(index: int) -> Guest:
	var guest := Guest.new()
	guest.model = VillagerView3D.LITTLE.instantiate()
	guest.model.scale = Vector3.ONE * SIZE[index]
	guest.node.add_child(guest.model)
	add_child(guest.node)
	guest.node.hide()
	var material := ShaderMaterial.new()
	material.shader = preload("res://view3d/painted/person.gdshader")
	material.set_shader_parameter(&"colors", PackedColorArray([VillagerView3D.SKINS[index], CLOTHES[index], PANTS, HAIRS[index], ACCENTS[index]]))
	material.set_shader_parameter(&"felt", FELTS[index])
	for part: MeshInstance3D in guest.model.find_children("*", "MeshInstance3D", true, false):
		if part.name in PARTS[index]:
			part.material_override = material
			part.visible = true
		else:
			part.free()
	guest.player = guest.model.find_child("AnimationPlayer")
	guest.player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for pose in guest.player.get_animation_list():
		guest.player.get_animation(pose).loop_mode = Animation.LOOP_LINEAR
	guest.until_talk = 2.0 + index * 2.5
	return guest


## ตอนนี้ควรอยู่ที่ไหน
static func stop_at(day: int, hour: float) -> Stop:
	var since := posmod(day - FIRST_DAY, EVERY)
	if day < FIRST_DAY:
		return Stop.AWAY
	if since == 0 and hour >= ARRIVE:
		return Stop.SIGHT if hour < DUSK else Stop.FIRE if hour < BEDTIME else Stop.INN
	if since == 1 and day > FIRST_DAY:
		return Stop.INN if hour < LEAVE else Stop.ROAD if hour < LEAVE + 4.0 else Stop.AWAY
	return Stop.AWAY


## delta คือเวลาในเกม
func show_at(delta: float) -> void:
	var stop := stop_at(_sim.day(), _sim.hour())
	# มีภัยก็ไม่มา คนที่มาแล้วเข้าไปหลบในโรงเตี๊ยม
	if not _sim.raids.is_calm() and stop != Stop.AWAY:
		stop = Stop.INN
	if stop != _stop:
		_set_out(stop)
	if _version != _sim.town.version:
		_version = _sim.town.version
		for guest in _guests:
			if guest.node.visible:
				guest.map_changed(_sim.pathfinder)
		if _wagon.is_walking():
			_wagon.map_changed(_sim.pathfinder)
	for i in _guests.size():
		if _guests[i].node.visible:
			_move(i, delta)
	_pass_by(delta)
	_is_first = false


func _set_out(stop: Stop) -> void:
	var before := _stop
	_stop = stop
	var spots := _spots(stop)
	if spots.is_empty():
		_stop = Stop.AWAY if stop == Stop.AWAY else stop
		for guest in _guests:
			guest.node.hide()
		return
	for i in _guests.size():
		var guest := _guests[i]
		var spot: Array = spots[i % spots.size()]
		guest.goal = spot[0]
		guest.lean = spot[1]
		guest.face = spot[2]
		# เพิ่งเปิดเกมกลางเรื่อง ไปอยู่ตรงนั้นเลย
		if _is_first and stop != Stop.ROAD:
			guest.position = Vector2(guest.goal)
			guest.node.visible = stop != Stop.INN
		elif before == Stop.AWAY:
			guest.position = Vector2(_gate)
			guest.node.visible = stop != Stop.INN
		elif before == Stop.INN:
			guest.position = Vector2(_inn_door())
			guest.node.visible = true
		guest.previous_position = guest.position
		guest.path.clear()
		if guest.node.visible and guest.cell() != guest.goal and not guest.walk_to(guest.goal, _sim.pathfinder):
			guest.node.hide()
		# เดินเรียงกันมา ไม่ซ้อนกัน
		if guest.is_walking() and before in [Stop.AWAY, Stop.INN]:
			guest.steps = -i * GAP / PACE
		guest.node.position = Grid3D.to_world(guest.position)


## แต่ละที่คือ [ช่องที่เดินไป, ขยับจากกลางช่อง, จุดที่หันไปมอง]
func _spots(stop: Stop) -> Array[Array]:
	var found: Array[Array] = []
	match stop:
		Stop.SIGHT:
			_gate = _far_gate(_sim.day())
			var sight := _sight()
			if _gate == Town.NOWHERE or sight == Town.NOWHERE:
				return found
			for step: Vector2i in Neighborhoods.around(sight):
				if _reaches(step):
					found.append([step, Vector2(sight - step) * 0.12, Vector2(sight)])
		Stop.FIRE:
			for yard in _sim.town.yards:
				for seat in yard.seats():
					if _reaches(seat):
						found.append([seat, YardView3D.seat_offset(yard, seat, YardView3D.SEAT_DISTANCE) + Vector2(yard.cell - seat), Vector2(yard.cell)])
				if found.size() >= _guests.size():
					break
			if found.is_empty():
				return _spots(Stop.SIGHT)
		Stop.INN:
			var door := _inn_door()
			if door != Town.NOWHERE:
				found.append([door, Vector2.ZERO, Vector2(door)])
		Stop.ROAD:
			_gate = _far_gate(_sim.day() + 7)
			if _gate != Town.NOWHERE:
				found.append([_gate, Vector2.ZERO, Vector2(_gate)])
	return found


func _reaches(cell: Vector2i) -> bool:
	return _sim.pathfinder.is_walkable(cell) and not _sim.pathfinder.is_cut_off(cell)


## รูปปั้นก่อน ไม่มีก็น้ำพุ ไม่มีอีกก็หน้าศาลากลาง
func _sight() -> Vector2i:
	for cell in _sim.town.decor_cells():
		if _sim.town.decor_at(cell) == Decor.STATUE:
			return cell
	var things := _sim.town.street_things()
	for wanted: Streets.Thing in [Streets.Thing.STATUE, Streets.Thing.FOUNTAIN]:
		for cell in things:
			if things[cell][0] == wanted:
				return cell
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.FOUNTAIN and building.is_done():
			return building.origin
	return _hall_door()


func _hall_door() -> Vector2i:
	for cell: Vector2i in _sim.town.hall_cells():
		if _reaches(cell):
			return cell
	return Town.NOWHERE


func _inn_door() -> Vector2i:
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.TAVERN and building.is_done():
			for cell: Vector2i in Town.adjacent_cells(building):
				if _reaches(cell):
					return cell
	return _hall_door()


## ทางเข้าเมืองจากขอบแผนที่ ไม่ซ้ำกันทุกครั้ง
func _far_gate(number: int) -> Vector2i:
	var door := _hall_door()
	if door == Town.NOWHERE:
		return door
	var gates := _sim.world.edge_cells().filter(func(cell: Vector2i) -> bool: return _sim.pathfinder.is_reachable(door, cell))
	if gates.is_empty():
		return Town.NOWHERE
	# ทางเข้าที่มีถนนก่อน
	var paved := gates.filter(_sim.town.has_road)
	var from: Array = paved if not paved.is_empty() else gates
	return from[absi(hash(number * 31 + 5)) % from.size()]


func _move(index: int, delta: float) -> void:
	var guest := _guests[index]
	guest.steps += delta
	if guest.steps < 0.0:
		return
	var before := guest.position
	guest.walk(delta, _sim.pathfinder)
	var is_walking := guest.is_walking()
	var at := guest.position
	var pose: StringName = &"walk"
	if not is_walking:
		if _stop in [Stop.INN, Stop.ROAD]:
			guest.node.hide()
			return
		at += guest.lean
		pose = &"idle"
		if _stop == Stop.FIRE and _sim.town.yards.any(func(yard: Yard) -> bool: return yard.cell == Vector2i(guest.face)):
			pose = &"sit" if fmod(guest.steps + index * 5.0, 21.0) > 6.0 else &"supper"
		elif fmod(guest.steps + index * 4.0, 13.0) > 9.0:
			pose = &"sing"
		_talk(index, delta)
	if pose != guest.pose:
		guest.pose = pose
		guest.player.play(pose, 0.2)
		guest.player.seek(index * 0.31, true)
	guest.player.advance(delta * (1.0 if pose != &"walk" else 1.15))
	var spot := Grid3D.to_world(at)
	guest.node.position = guest.node.position.lerp(spot, 1.0 - exp(-9.0 * delta)) if guest.node.position.distance_to(spot) < 3.0 else spot
	var way := guest.position - before if is_walking else guest.face - at
	if way.length_squared() > 0.00001:
		guest.node.rotation.y = lerp_angle(guest.node.rotation.y, atan2(way.x, way.y), 1.0 - exp(-7.0 * delta))
	guest.model.position.y = absf(sin(guest.steps * 7.0)) * 0.05 if is_walking else 0.0


## ผลัดกันพูดเป็นรูป
func _talk(index: int, delta: float) -> void:
	var guest := _guests[index]
	guest.until_talk -= delta
	if guest.until_talk > 0.0:
		return
	guest.until_talk = _rng.randf_range(TALK.x, TALK.y)
	guest.turn += 1
	var topics := Bubble.FIRESIDE if _stop == Stop.FIRE else Bubble.SIGHTS
	guest.node.add_child(Bubble.new(Bubble.pick(topics, index, guest.turn), Bubble.HEAD * SIZE[index] / 1.22))


## เกวียนที่แค่ผ่านเมืองจากขอบหนึ่งไปอีกขอบหนึ่ง
func _pass_by(delta: float) -> void:
	_wagon.previous_position = _wagon.position
	if _wagon.is_walking():
		_wagon.walk(delta, _sim.pathfinder)
	elif not _legs.is_empty():
		_wagon.walk_to(_legs.pop_front(), _sim.pathfinder)
	else:
		var hour := _sim.hour()
		for i in WAGON_HOURS.size():
			var number := _sim.day() * WAGON_HOURS.size() + i
			if number > _wagon_hour and hour >= WAGON_HOURS[i] and hour < WAGON_HOURS[i] + 1.0:
				_wagon_hour = number
				_send_wagon(number)
	var is_there := _wagon.is_walking() or not _legs.is_empty()
	_wagon_view.show_at(_wagon if is_there else null, _wagon_place, false, 1.0, delta)


func _send_wagon(number: int) -> void:
	# วันที่มีพ่อค้ามาหรือมีภัย ถนนไม่ว่าง
	if _sim.trade.state != Trade.State.AWAY or not _sim.raids.is_calm():
		return
	var from := _far_gate(number * 3)
	var to := _far_gate(number * 3 + 1)
	var middle := _hall_door()
	if from == Town.NOWHERE or from == to or middle == Town.NOWHERE:
		return
	_wagon.position = Vector2(from)
	_wagon.previous_position = _wagon.position
	_wagon_place = number % MerchantView.COLORS.size() as Region.Place
	if _wagon.walk_to(middle, _sim.pathfinder):
		_legs = [to]
