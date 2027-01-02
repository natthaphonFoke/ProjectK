class_name BuildingView3D
extends Node3D
## อาคารหนึ่งหลัง: โมเดล แปลงข้าว และตะเกียงตอนกลางคืน ไอคอนบอกสิ่งที่ขาดอยู่ใน NeedMarks

const ROWS := 11
const SOIL := preload("res://assets/ground/soil.jpg")
const SOIL_SCALE := 0.956
const SOIL_SHIFT := 0.0637
const COTTAGE_NAMES: Array[String] = ["บ้านหิน", "บ้านป่า", "บ้านริมท่า", "บ้านกรอบไม้", "บ้านใต้ถุน", "บ้านปูนเก่า"]
const BLOCK_NAME := "บ้านใหญ่"
const GREEN := Color(0.42, 0.62, 0.34)
const GOLD := Color(1.0, 0.86, 0.52)
## สีที่คูณข้าวของแนวภาพวาดตอนเพิ่งเกี่ยว
const YOUNG := Color(0.88, 1.0, 0.82)
const SAIL_SPEED := 0.55
const LAMP_COLOR := Color("ffb35c")

static var _unused_overlay: StandardMaterial3D

var building: Building
var town: Town
var lamp := OmniLight3D.new()
var _porch: Array[Node3D] = []
## กองไฟกลางแจ้งของอาคารค่าย
var _flames: Array[MeshInstance3D] = []
var _model: Node3D
## สิ่งที่โมเดลปัจจุบันแสดงอยู่ เปลี่ยนเมื่อบ้านรวมหรือแยก
var _shown := Rect2i()
var _tier := 0
var _level := BuildingLevels.LAST
var _site_key := ""
var _front := Vector2i.ZERO
## ใบพัดและกังหันน้ำ
var _turning: Array[Node3D] = []
## นั่งร้านและวัสดุของอาคารที่ยังสร้างไม่เสร็จ
var _scaffold: MultiMeshInstance3D
## หลักไม้ขึงเชือก ตอนยังรอตัดต้นไม้
var _stakes: Node3D
var _site_paint: Array[ShaderMaterial] = []
var _site_height := 0.0
var _roof := 0.0
var _half := Vector2.ONE
var _plot_key: Array = []
var _crops: Array[MultiMeshInstance3D] = []
var _drawn_ready := -1
## ประตูกำแพงตอนนี้ และแถบความแข็งแรงตอนถูกตี
var _gate := Ramparts.Gate.OPEN
var _gate_bar: HealthBar


static func title_of(target: Building) -> String:
	if target.type != BuildingTypes.COTTAGE:
		return BuildingTypes.NAMES[target.type]
	return BLOCK_NAME if target.is_merged() else COTTAGE_NAMES[target.variant]


func _init(target: Building) -> void:
	building = target
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = 0.0
	lamp.visible = false
	lamp.omni_range = 5.0
	add_child(lamp)


## tier คือขั้นของบ้านที่ยกระดับแล้ว site คือที่ตั้งของบ้านในย่าน
func refresh(tier := 0, site: HomeSite = null) -> void:
	# แปลงบ้านและบ่อน้ำดูใหม่เมื่อหันหน้าใหม่ สร้างเสร็จ อัปเกรด หรือพื้นแถวนั้นเปลี่ยนเท่านั้น
	if building.type in BuildingTypes.PLOTS:
		var key := [building.yaw(), tier, building.size, building.is_done(), building.is_open(), BuildingModels.spot_of(building, tier, site), 0 if Grid3D.relief == null else maxi(Grid3D.relief.age_at(building.origin), Grid3D.relief.age_at(building.footprint().end))]
		if _model and key == _plot_key:
			return
		_plot_key = key
	# บ้านใหญ่แสดงครั้งเดียวจากหลังที่เป็นตัวแทน
	visible = not building.is_merged() or building.is_block_anchor()
	var rect := building.block if building.is_merged() else building.footprint()
	position = BuildingModels.spot_of(building, tier, site)
	var just_done := _scaffold != null and building.is_done()
	var polished := tier > _tier and _model != null
	var front := building.front()
	var site_key := site.key() if site else ""
	var reshaped := _model != null and (_shown != rect or site_key != _site_key or front != _front)
	if _model == null or reshaped or just_done or tier != _tier or building.level != _level or building.is_done() == (_scaffold != null):
		if _model:
			_model.queue_free()
		_shown = rect
		_tier = tier
		_level = building.level
		_site_key = site_key
		_front = front
		_model = RampartModel.create(building, _gate) if building.type == BuildingTypes.RAMPART else BuildingModels.create(building, tier, site)
		_turning.assign(["Sails", "Wheel"].map(_model.get_node_or_null).filter(func(part: Node) -> bool: return part != null))
		add_child(_model)
		_roof = 0.0
		for mesh: MeshInstance3D in BuildingModels.meshes(_model):
			_roof = maxf(_roof, (mesh.transform * mesh.get_aabb()).end.y)
		_set_up_site(rect)
		if building.type == BuildingTypes.FARM:
			if Look.painted:
				_sow()
			else:
				_plant_field()
		if building.type == BuildingTypes.FOUNTAIN and building.is_done():
			_spray()
	_model.rotation.y = building.yaw()
	if building.type == BuildingTypes.RAMPART:
		RampartModel.settle(_model, building)
	elif building.type in BuildingTypes.PLOTS:
		HomesteadModel.settle(_model, position)
	for mesh: MeshInstance3D in BuildingModels.meshes(_model):
		mesh.material_overlay = null if building.on_road or building.is_tent or not building.is_done() else _overlay()
	var half := (Vector2(rect.size) if building.is_merged() else Vector2(front)) * Grid3D.CELL / 2.0
	_half = half
	_dress_front(half)
	var fires := BuildingModels.fires_of(building) if building.is_open() else []
	lamp.position = Basis(Vector3.UP, _model.rotation.y) * (fires[0] + Vector3.UP if fires else Vector3(0.2, 1.7, half.y + 0.5))
	lamp.light_color = YardView3D.FIRE_COLOR if fires else LAMP_COLOR
	lamp.omni_range = 7.0 if fires else 5.0
	for flame in _flames:
		flame.queue_free()
	_flames.clear()
	for spot: Vector3 in fires:
		var flame := MeshInstance3D.new()
		flame.mesh = YardView3D.flame_mesh()
		flame.position = Basis(Vector3.UP, _model.rotation.y) * spot
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(flame)
		_flames.append(flame)
	if just_done or polished or (reshaped and building.is_done()):
		rise()
	if polished:
		var shine := UpgradeShine.new(half, _roof)
		shine.rotation.y = _model.rotation.y
		add_child(shine)


## ย้อมแปลงบ้านหรือบ่อน้ำทั้งแปลง null คือกลับเป็นสีเดิม รั้วกับพื้นยกตามดินใน shader จึงย้อมไม่ได้
func tint(overlay: Material) -> void:
	for mesh: MeshInstance3D in BuildingModels.meshes(_model):
		if mesh.mesh is not QuadMesh:
			mesh.material_overlay = overlay


## บานประตูกำแพงและแถบความแข็งแรง แถบเห็นเฉพาะตอนถูกตี
func show_gate(gate: Ramparts.Gate, part: float, is_attacked: bool) -> void:
	if gate != _gate:
		_gate = gate
		RampartModel.show_gate(_model, building, gate)
	if _gate_bar == null:
		_gate_bar = HealthBar.new(RampartModel.BAR_TOP)
		_gate_bar.scale = Vector3.ONE * 2.4
		add_child(_gate_bar)
	if is_attacked and part < 1.0:
		_gate_bar.show_part(part, HealthBar.PEOPLE if part > 0.4 else HealthBar.HELP)
	else:
		_gate_bar.hide()


## จุดนี้อยู่ในตัวอาคารไหม หลังคาลาดลงหาชายคา จึงนับเต็มที่แค่ช่วงผนัง
func holds(point: Vector3) -> bool:
	var at := (point - position) * Basis(Vector3.UP, _model.rotation.y)
	var part := maxf(absf(at.x) / maxf(_half.x, 0.1), absf(at.z) / maxf(_half.y, 0.1))
	return part <= 1.0 and at.y <= _roof * lerpf(1.0, 0.55, part)


## จุดเหนือยอดหลังคา ใช้วางไอคอน
func crown() -> Vector3:
	return global_position + Vector3.UP * (_roof + 0.35)


## อาคารที่ยังไม่เสร็จสูงขึ้นทีละนิดในนั่งร้าน
func _set_up_site(rect: Rect2i) -> void:
	_site_paint.clear()
	if _scaffold:
		_scaffold.queue_free()
		_scaffold = null
	if building.is_done():
		return
	_site_height = 0.0
	for mesh: MeshInstance3D in BuildingModels.meshes(_model):
		_site_height = maxf(_site_height, mesh.mesh.get_aabb().end.y)
		if mesh.mesh is QuadMesh:
			# ยังไม่มีใครก่อไฟ
			mesh.visible = building.is_open()
		# กำลังเปลี่ยนเลเวล หลังเดิมยังอยู่ครบในนั่งร้าน
		if mesh.material_override is ShaderMaterial and Look.painted and not building.is_open():
			mesh.material_override = mesh.material_override.duplicate()
			_site_paint.append(mesh.material_override)
	var shape := BuildingModels.thing(&"scaffold")
	var wide := Vector2(building.front() if building.is_free else rect.size) / 2.0
	var turned := Basis(Vector3.UP, building.yaw() if building.is_free else 0.0)
	var frames: Array[Transform3D] = [Transform3D(turned * Basis.from_scale(Vector3(wide.x, maxf(_site_height / 3.0, 0.8), wide.y)), Vector3.ZERO)]
	if building.type == BuildingTypes.RAMPART:
		frames.clear()
		for frame in RampartModel.scaffolds(building):
			frames.append(Transform3D(turned * Basis.from_scale(Vector3(frame[1], frame[2] / 3.0, 1.3)), turned * Vector3(frame[0], 0, 0)))
	elif building.type in BuildingTypes.PLOTS:
		# นั่งร้านล้อมเฉพาะตัวอาคาร ลานกับรั้วเห็นได้
		var body := HomesteadModel.body_of(building)
		var middle := body.get_center()
		turned = Basis(Vector3.UP, building.yaw())
		shape = PlotScaffold.mesh_of(body)
		frames.assign([Transform3D(turned, turned * Vector3(middle.x, 0, middle.z))])
	var tints: Array[Color] = []
	tints.resize(frames.size())
	tints.fill(Color.WHITE)
	_scaffold = Look.scatter_mesh(self, shape, frames, tints, BuildingModels.thing_material())
	_show_progress()


## ยังมีต้นไม้หรือหินขวางอยู่ เห็นแค่หลักเตี้ยๆ กั้นที่ไว้ ตั้งนั่งร้านเมื่อโล่งแล้ว
func show_clearing(is_waiting: bool) -> void:
	if _scaffold:
		_scaffold.scale.y = 0.2 if is_waiting else 1.0
	if _model:
		_model.visible = not is_waiting or building.is_open()
	if building.type not in BuildingTypes.PLOTS:
		return
	# แปลงของ SimpleTown (T171): หลักไม้ขึงเชือกรอบแปลง ยังไม่มีนั่งร้าน
	if _scaffold:
		_scaffold.visible = not is_waiting
	if _stakes:
		_stakes.queue_free()
		_stakes = null
		if not is_waiting and building.is_done():
			rise()
	if is_waiting:
		_stakes = Look.scatter_mesh(self, PlotScaffold.stakes_of(building, position), [Transform3D.IDENTITY] as Array[Transform3D], [Color.WHITE] as Array[Color], BuildingModels.thing_material())


func _show_progress() -> void:
	for paint in _site_paint:
		paint.set_shader_parameter(&"stands_on", position.y)
		paint.set_shader_parameter(&"built_to", lerpf(0.25, _site_height + 0.4, building.progress()))
	if _site_paint.is_empty() and not building.is_open():
		_model.scale.y = lerpf(0.08, 1.0, building.progress())


## ของหน้าบ้านที่ยกระดับแล้ว บ้านในย่านมีของหน้าบ้านในโมเดลแล้ว
func _dress_front(half: Vector2) -> void:
	for thing in _porch:
		thing.queue_free()
	_porch.clear()
	if Look.painted and building.is_done() and building.level != BuildingLevels.CAMP and _tier > 0 and not building.in_quarter and building.type not in BuildingTypes.PLOTS:
		_decorate(Basis(Vector3.UP, _model.rotation.y), half.x)


## กระถางดอกไม้และเสาตะเกียงหน้าบ้านที่ยกระดับแล้ว
func _decorate(turned: Basis, half: float) -> void:
	for piece: Array in [[&"planter", Vector3(-half * 0.80, 0, half * 0.98), 0.0], [&"urn", Vector3(half * 0.42, 0, half * 0.98), 0.0], [&"planter", Vector3(half * 0.98, 0, half * 0.35), 0.0]]:
		_porch.append(Look.scatter_mesh(self, BuildingModels.thing(piece[0]), [Transform3D(turned, turned * piece[1])] as Array[Transform3D],
			[Color.WHITE] as Array[Color], BuildingModels.thing_material()))


## ควันจากปล่องไฟ on คือมีคนก่อไฟอยู่
func set_smoking(on: bool, wind := Vector2.ZERO) -> void:
	for smoke: CPUParticles3D in BuildingModels.smokes(_model):
		if wind != Vector2.ZERO and smoke.is_inside_tree():
			smoke.direction = smoke.global_basis.inverse() * Vector3(wind.x * 0.55, 1.0, wind.y * 0.55)
		smoke.emitting = on and visible


## โผล่ขึ้นจากพื้นตอนสร้าง
func rise() -> void:
	if Look.painted:
		# เด้งยืดหดก่อนนิ่ง
		_model.scale = Vector3(1.25, 0.05, 1.25)
		var bounce := create_tween()
		bounce.tween_property(_model, "scale", Vector3(0.88, 1.16, 0.88), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		bounce.tween_property(_model, "scale", Vector3.ONE, 0.75).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		return
	_model.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_model, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## รื้อแล้ว: พองนิดหนึ่งแล้วยุบลงกับพื้น จบแล้วหายไปเอง beside คือของข้างบ้านที่หดตาม
func leave(beside: Node3D) -> void:
	tint(null)
	set_smoking(false)
	for flame in _flames:
		flame.hide()
	lamp.hide()
	var things: Array[Node3D] = [_model]
	for thing: Node3D in beside.get_children():
		things.append(thing)
	var fall := create_tween().set_parallel()
	for thing in things:
		fall.tween_property(thing, "scale", Vector3(0.94, 1.07, 0.94), Parting.SECONDS * 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		fall.tween_property(thing, "scale", Vector3(1.08, 0.02, 1.08) if thing == _model else Vector3.ONE * 0.02, Parting.SECONDS * 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN).set_delay(Parting.SECONDS * 0.22)
	fall.chain().tween_callback(queue_free)


func _process(delta: float) -> void:
	# ฤดูเปลี่ยนพืชเปลี่ยน หรือที่ดินเปลี่ยนเป็นดินผักหลังวางแล้ว
	if Look.painted and building.type == BuildingTypes.FARM and _greens != WheatLand.greens_of(town, building):
		for crop in _crops:
			crop.queue_free()
		_sow()
	if building.connected:
		for part in _turning:
			part.rotate_object_local(Vector3.BACK, delta * SAIL_SPEED)
	if _scaffold:
		_show_progress()
		for crop in _crops:
			crop.visible = false
	if not _crops.is_empty() and int(building.ready) != _drawn_ready:
		_drawn_ready = int(building.ready)
		_grow()


## ผักที่ปลูกอยู่ (WheatLand.greens_of) -1 คือข้าว
var _greens := WheatLand.BARE


## แนวภาพวาด: ข้าวในแปลงเป็นผืนเดียวกับทุ่งรอบๆ (WheatLand) ขึ้นชิดหอกังหัน ไม่มีร่องดินหรือรั้วคั่น
func _sow() -> void:
	_greens = WheatLand.greens_of(town, building)
	_crops = []
	if _greens == WheatLand.BARE:
		return
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in building.size * building.size:
		var at := (Vector2(i % building.size, i / building.size) - Vector2.ONE * (building.size - 1) / 2.0) * Grid3D.CELL
		spots.append(Transform3D(Basis(Vector3.UP, (i * 7 + building.id) % 4 * PI / 2.0), Vector3(at.x, 0, at.y)))
		colors.append(Color.WHITE)
	if _greens != -1:
		# บนดินผักเป็นร่องผักแนวเดียวกับแปลงรอบๆ
		for i in spots.size():
			spots[i].basis = Basis.IDENTITY
	var kind := "p_wheat_land" if _greens == -1 else "p_greens_%d" % _greens
	var material := Look.wheat() if _greens == -1 else Look.crop()
	var near := Look.scatter(_model, StringName(kind), spots, colors, material)
	var far := Look.scatter(_model, StringName("far_" + kind), spots, colors, material)
	near.visibility_range_end = PaintedNature.NEAR_GRASS
	far.visibility_range_begin = PaintedNature.NEAR_GRASS
	_crops = [near, far]
	for many in _crops:
		many.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drawn_ready = -1


## แนวภาพเดิม: ดินแปลงไร่และข้าวเป็นแถว เว้นมุมที่เป็นโรงนา
func _plant_field() -> void:
	var side := building.size * Grid3D.CELL
	var soil := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(side, side) * 0.98
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = SOIL
	# ร่องดินในภาพมี 12 แถว ปรับให้ตรงกับแถวข้าว
	earth.uv1_scale = Vector3.ONE * SOIL_SCALE
	earth.uv1_offset = Vector3(SOIL_SHIFT, 0, 0)
	earth.roughness = 1.0
	plane.material = earth
	soil.mesh = plane
	soil.position.y = 0.025
	soil.rotation.y = PI / 2.0
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(soil)
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = building.id
	var edge := -side / 2.0 + BuildingModels.FARM_BARN_SIZE + 0.35
	for row in ROWS:
		for i in ROWS * 2:
			var at := Vector3((i + 0.5) / (ROWS * 2.0) - 0.5, 0, (row + 0.5) / ROWS - 0.5) * side * 0.94
			if at.x < edge and at.z < edge:
				continue
			at += Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
			colors.append(Color.WHITE)
	_crops = [NatureView.scatter(_model, &"wheat", spots, colors)]
	_drawn_ready = -1


## ข้าวสูงขึ้นและเหลืองขึ้นตามที่พร้อมเก็บ
func _grow() -> void:
	var growth := clampf(building.ready / Production.MAX_READY, 0.0, 1.0)
	for crop in _crops:
		var many := crop.multimesh
		for i in many.instance_count:
			var place := many.get_instance_transform(i)
			if Look.painted:
				# เพิ่งเกี่ยวเตี้ยและอมเขียว พร้อมเก็บสูงเท่าทุ่งรอบๆ
				place.basis.y = Vector3.UP * lerpf(0.55, 1.0, growth)
				many.set_instance_color(i, YOUNG.lerp(Color.WHITE, growth))
			else:
				var size := lerpf(0.4, 1.15, growth) * (0.88 + 0.24 * fposmod(i * 0.618, 1.0))
				place.basis = Basis(Vector3.UP, i * 2.4).scaled(Vector3(0.8, size, 0.8))
				many.set_instance_color(i, GREEN.lerp(GOLD, growth))
			many.set_instance_transform(i, place)


## ละอองน้ำจากยอดน้ำพุ
func _spray() -> void:
	var drops := Puffs.create(26, 1.0, Color(0.88, 0.97, 1.0, 0.75), 0.13, null)
	drops.position.y = 2.25
	drops.direction = Vector3.UP
	drops.spread = 28.0
	drops.initial_velocity_min = 1.5
	drops.initial_velocity_max = 2.3
	drops.gravity = Vector3(0, -5.0, 0)
	_model.add_child(drops)
	drops.ready.connect(drops.set_emitting.bind(true))


static func _overlay() -> StandardMaterial3D:
	if _unused_overlay == null:
		_unused_overlay = StandardMaterial3D.new()
		_unused_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_unused_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_unused_overlay.albedo_color = Color(0.25, 0.25, 0.28, 0.26)
		# ลอยเหนือผิวนิดเดียว ถ้าทับพอดีจะเห็นเป็นลายเส้น
		_unused_overlay.grow = true
		_unused_overlay.grow_amount = 0.015
	return _unused_overlay
