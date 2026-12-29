class_name PacksView
extends Node3D
## ฝูงที่มีคนเห็นแล้วพักอยู่นอกหมู่บ้าน เดินวนรอบที่พัก มีป้ายหน้าของพวกมันลอยอยู่ให้กด
## ตอนกำลังสู้ ทั้งสองฝ่ายหายเข้าไปในเมฆต่อสู้

const ROAM := 1.9
const PACE := 0.9
const MARK := 52.0
## กดใกล้ป้ายหรือใกล้ฝูงเท่านี้ถือว่ากดฝูง (จุดบนจอ)
const NEAR := 46.0

var _sim: Simulation
## ของแต่ละฝูง: views ภาพทีละตัว goals ที่ที่กำลังเดินไป และ mark ป้าย
var _camps: Dictionary[int, Dictionary] = {}
var _clouds: Dictionary[int, FightCloud3D] = {}
var _layer := CanvasLayer.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	_layer.layer = 0
	add_child(_layer)


## delta เป็นเวลาในเกม
func show_at(delta: float) -> void:
	for pack in _sim.packs.seen():
		if not _camps.has(pack.id):
			_camps[pack.id] = _settle(pack)
		_roam(pack, _camps[pack.id], delta)
	for id: int in _camps.keys():
		if _sim.packs.find(id) == null:
			for view: FoeView3D in _camps[id].views:
				view.queue_free()
			_camps[id].mark.queue_free()
			if _camps[id].fire:
				_camps[id].fire.queue_free()
			_camps.erase(id)
	_show_clouds(delta)


func _show_clouds(delta: float) -> void:
	for trip in _sim.expeditions.trips:
		if trip.kind == Trip.Kind.HUNT and trip.state == Trip.State.FIGHTING:
			if not _clouds.has(trip.id):
				_clouds[trip.id] = FightCloud3D.new()
				add_child(_clouds[trip.id])
				var pack := _sim.packs.find(trip.target)
				_clouds[trip.id].position = Grid3D.stand((Vector2(trip.exit) + Vector2(pack.spot if pack else trip.exit)) / 2.0)
			_clouds[trip.id].show_at(delta)
	for id: int in _clouds.keys():
		var trip := _sim.expeditions.find(id)
		if trip == null or trip.state != Trip.State.FIGHTING:
			_clouds[id].queue_free()
			_clouds.erase(id)


func _settle(pack: Pack) -> Dictionary:
	var views: Array[FoeView3D] = []
	var goals: Array[Vector2] = []
	for i in pack.count:
		var enemy := Foe.new()
		enemy.id = pack.id * 31 + i
		enemy.kind = pack.kind
		enemy.health = Foe.HEALTH[pack.kind]
		enemy.position = Vector2(pack.spot) + Vector2.from_angle(i * 2.4) * ROAM * sqrt(lerpf(0.2, 1.0, (i + 0.5) / pack.count))
		enemy.previous_position = enemy.position
		var view := FoeView3D.new(enemy)
		add_child(view)
		views.append(view)
		goals.append(enemy.position)
	var mark := Mark.new(pack)
	_layer.add_child(mark)
	return {"views": views, "goals": goals, "mark": mark, "fire": _light_fire(pack) if pack.kind != Foe.Kind.WOLF else null}


## กองไฟกลางที่พัก ควันลอยขึ้นให้เห็นจากไกล หมาป่าไม่ก่อไฟ
func _light_fire(pack: Pack) -> Node3D:
	var fire := Node3D.new()
	add_child(fire)
	fire.position = Grid3D.stand(Vector2(pack.spot))
	var logs := MeshInstance3D.new()
	logs.mesh = BuildingModels.thing(&"campfire")
	logs.material_override = BuildingModels.thing_material()
	fire.add_child(logs)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 1.0)
	quad.center_offset = Vector3(0, 0.5, 0)
	quad.material = ShaderMaterial.new()
	(quad.material as ShaderMaterial).shader = preload("res://view3d/flame.gdshader")
	var flame := MeshInstance3D.new()
	flame.mesh = quad
	flame.position.y = 0.06
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = YardView3D.FIRE_COLOR
	light.omni_range = 6.0
	light.light_energy = 0.9
	light.position.y = 1.0
	fire.add_child(light)
	var smoke := Puffs.create(12, 3.6, Color(0.66, 0.65, 0.68, 0.34), 0.62, null)
	smoke.position.y = 0.9
	smoke.ready.connect(smoke.set_emitting.bind(true))
	fire.add_child(smoke)
	return fire


func _roam(pack: Pack, camp: Dictionary, delta: float) -> void:
	var is_fighting := _sim.expeditions.is_fighting(pack)
	var hidden_in_fog := _sim.fog.enabled and not _sim.fog.is_explored(pack.spot)
	var views: Array[FoeView3D] = camp.views
	while views.size() > pack.count:
		views.pop_back().queue_free()
	if camp.fire:
		camp.fire.visible = not hidden_in_fog
	for i in views.size():
		var enemy := views[i].foe
		views[i].visible = not is_fighting and not hidden_in_fog
		if delta > 0.0 and randf() < delta * 0.12:
			# เว้นกองไฟตรงกลางไว้
			var goal := Vector2(pack.spot) + Vector2.from_angle(randf() * TAU) * ROAM * sqrt(randf_range(0.2, 1.0))
			if _sim.pathfinder.is_walkable(Vector2i(goal.round())):
				camp.goals[i] = goal
		var way: Vector2 = camp.goals[i] - enemy.position
		var step := way.limit_length(PACE * delta)
		enemy.position += step
		# FoeView3D คิดความเร็วจากระยะต่อหนึ่ง tick
		enemy.previous_position = enemy.position - (way.normalized() * PACE * Simulation.STEP if way.length() > 0.02 else Vector2.ZERO)
		views[i].show_at(1.0, delta)
	var mark: Mark = camp.mark
	var camera := get_viewport().get_camera_3d()
	var top := Grid3D.stand(Vector2(pack.spot)) + Vector3.UP * (4.4 if pack.kind == Foe.Kind.OGRE else 2.8)
	mark.visible = camera != null and not is_fighting and not hidden_in_fog and not camera.is_position_behind(top)
	if mark.visible:
		mark.scale = Vector2.ONE * clampf(52.0 / camera.global_position.distance_to(top), 0.7, 1.0)
		mark.position = camera.unproject_position(top) - mark.pivot_offset + Vector2(0, sin(Time.get_ticks_msec() / 420.0) * 2.0)
		mark.tell(pack.count, _sim.expeditions.hunters_of(pack) != null)


## ฝูงที่จุดนี้บนจอ null ถ้าไม่มี
func pack_at(point: Vector2) -> Pack:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	for id in _camps:
		var mark: Mark = _camps[id].mark
		var pack := _sim.packs.find(id)
		if pack == null or not mark.visible:
			continue
		var ground := camera.unproject_position(Grid3D.stand(Vector2(pack.spot)) + Vector3.UP * 0.6)
		if point.distance_to(mark.position + mark.pivot_offset - Vector2(0, MARK * 0.6) * mark.scale) < MARK * 0.62 or point.distance_to(ground) < NEAR:
			return pack
	return null


## กลุ่มที่กำลังสู้ในเมฆที่จุดนี้บนจอ null ถ้าไม่มี
func fight_at(point: Vector2) -> Trip:
	var camera := get_viewport().get_camera_3d()
	for id in _clouds:
		var middle := _clouds[id].position + Vector3.UP * 1.2
		if camera == null or camera.is_position_behind(middle):
			continue
		var edge := camera.unproject_position(middle + camera.global_basis.x * FightCloud3D.RADIUS * 1.2)
		var spot := camera.unproject_position(middle)
		if spot.distance_to(point) < maxf(spot.distance_to(edge), 24.0):
			return _sim.expeditions.find(id)
	return null


## ป้ายวงกลมขาวขอบแดง มีหน้าของผู้บุกรุกและจำนวน
class Mark extends Control:
	const TAIL := 10.0
	const RED := Color("e4483a")
	var _face := Kit.portrait(null, MARK - 8.0)
	var _count := 0
	var _hunted := false

	func _init(pack: Pack) -> void:
		size = Vector2(MARK, MARK + TAIL)
		pivot_offset = Vector2(MARK / 2.0, MARK + TAIL)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.texture = Portraits.of_foe(pack.kind)
		_face.position = Vector2(4, 4)
		_face.size = Vector2.ONE * (MARK - 8.0)
		_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_face.show_behind_parent = true
		add_child(_face)

	func tell(count: int, hunted: bool) -> void:
		if count != _count or hunted != _hunted:
			_count = count
			_hunted = hunted
			queue_redraw()

	func _draw() -> void:
		var middle := Vector2.ONE * MARK / 2.0
		var ring := Kit.RING if _hunted else RED
		draw_colored_polygon(PackedVector2Array([middle + Vector2(-7, MARK / 2.0 - 3), middle + Vector2(7, MARK / 2.0 - 3), Vector2(middle.x, MARK + TAIL - 1)]), ring)
		draw_arc(middle, MARK / 2.0 - 2.4, 0, TAU, 48, ring, 4.0, true)
		draw_arc(middle, MARK / 2.0 + 0.2, 0, TAU, 48, Color.WHITE, 1.6, true)
		var spot := middle + Vector2(MARK * 0.36, -MARK * 0.36)
		draw_circle(spot, 11.0, Color.WHITE, true, -1.0, true)
		draw_circle(spot, 9.4, ring, true, -1.0, true)
		var font: Font = preload("res://assets/fonts/title.tres")
		draw_string(font, spot + Vector2(-10, 5), str(_count), HORIZONTAL_ALIGNMENT_CENTER, 20, 14, Color.WHITE)
