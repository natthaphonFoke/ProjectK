class_name LotsView
extends Node3D
## แปลงบ้านที่ยังไม่ได้สร้าง: ตัวอย่างบ้านสีจางตอนถือพู่กันระบายบ้าน และหลักเขตกับเชือกตอนวางพู่กันแล้ว
## ตัวอย่างเด้งขึ้นและเปลี่ยนหลังทันทีที่ผังเปลี่ยน

const PAPER := Color(1.0, 0.985, 0.94, 0.30)
const ROPE := Color(0.93, 0.86, 0.70, 0.8)
const PEG_INSET := 0.42
## บ้านที่จะขยับหลบของที่กำลังวาง ยืนโปร่งแสงอยู่ที่ใหม่
const MOVED := Color(0.38, 0.72, 1.0, 0.5)

## เวลาที่ใช้ประกอบบ้านตัวอย่างได้ต่อเฟรม หลังที่เหลือขึ้นเฟรมถัดไป (ไมโครวินาที)
const RAISE_TIME := 6000

## ยังมีบ้านตัวอย่างที่รอขึ้น เรียก refresh() อีกในเฟรมถัดไป
var is_waiting := false
var _staked: Array[Array] = []
var _sim: Simulation
var _build: BuildController
## ตัวอย่างที่ตั้งอยู่ คีย์คือที่ดิน แบบ และทิศ
var _models: Dictionary[Array, Node3D] = {}
## บ้านที่จะขยับ คีย์คือบ้าน ที่ดินใหม่ และทิศ
var _moved: Dictionary[Array, Node3D] = {}
var _blue := StandardMaterial3D.new()
var _ropes := MarksView.new(0.16)
var _pegs: MultiMeshInstance3D
var _paper := StandardMaterial3D.new()
var _brush := MeshInstance3D.new()
var _chalk := ShaderMaterial.new()


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	_paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paper.albedo_color = PAPER
	_paper.grow = true
	_paper.grow_amount = 0.015
	_blue = _paper.duplicate()
	_blue.albedo_color = MOVED
	add_child(_ropes)
	_chalk.shader = preload("res://view3d/painted/chalk.gdshader")
	_chalk.set_shader_parameter(&"noise", GroundView.create_noise())
	_brush.mesh = PlaneMesh.new()
	_brush.material_override = _chalk
	_brush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_brush.position.y = 0.12
	_brush.hide()
	add_child(_brush)


## คืนบ้านจริงที่ต้องซ่อนเพราะตัวอย่างหลังใหม่ตั้งทับอยู่
func refresh() -> Dictionary[int, bool]:
	var hidden: Dictionary[int, bool] = {}
	var is_painting := _build.tool == BuildController.Tool.HOMES
	var wanted: Dictionary[Array, bool] = {}
	var lots: Dictionary[Rect2i, HomePlan.Lot] = {}
	var empty: Array[HomePlan.Lot] = []
	var raised_over: Dictionary[Rect2i, Dictionary] = {}
	var sites := _sim.town.home_sites()
	for lot in _sim.town.quarter.waiting():
		var homes: Dictionary[int, bool] = {}
		for cell in lot.cells():
			var home := _sim.town.building_at(cell)
			if home:
				homes[home.id] = true
		if homes.is_empty():
			empty.append(lot)
		# แปลงที่ยังไม่มีข้อมูลบ้านรอรอบหน้า ห้ามทำให้เกมหยุด
		if is_painting and sites.has(lot.key()) and (homes.is_empty() or _build.is_brushing()):
			wanted[[lot.key(), sites[lot.key()].key(), lot.yaw()]] = true
			lots[lot.key()] = lot
			raised_over[lot.key()] = homes
	is_waiting = false
	var from := Time.get_ticks_usec()
	for key in _models.keys():
		if not wanted.has(key):
			_drop(_models[key])
			_models.erase(key)
	for key in wanted:
		if not _models.has(key):
			var lot := lots[key[0]]
			if Time.get_ticks_usec() - from > RAISE_TIME and not BuildingModels.is_home_ready(sites[key[0]], lot.core(), 0):
				is_waiting = true
				continue
			_models[key] = _raise(lot, sites[key[0]], _paper)
		hidden.merge(raised_over[key[0]])
	hidden.merge(_show_moved())
	if is_painting:
		empty.clear()
	_stake(empty)
	return hidden


## บ้านที่ต้องขยับถ้าวางของตรงที่ชี้อยู่ คืนบ้านจริงที่ต้องซ่อน
func _show_moved() -> Dictionary[int, bool]:
	var hidden: Dictionary[int, bool] = {}
	var wanted: Dictionary[Array, HomeShift.Move] = {}
	var shift := _build.planned_shift()
	if shift:
		for move in shift.moves:
			wanted[[move.home.id, move.lot.key(), move.lot.yaw()]] = move
			hidden[move.home.id] = true
		for home in shift.dropped:
			hidden[home.id] = true
	for key in _moved.keys():
		if not wanted.has(key):
			_drop(_moved[key])
			_moved.erase(key)
	for key in wanted:
		if not _moved.has(key):
			var move := wanted[key]
			var old := _sim.town.site_of(move.home)
			var site := HomeSite.of(_sim.town, move.lot)
			# บ้านขนาดเดิมหน้าตาเดิม หลังที่เปลี่ยนรูปเห็นเป็นบ้านธรรมดาไปก่อน
			site.look = old.look if old and old.front == site.front else HomeRules.HOME
			site.style = _sim.town.theme if _sim.town.theme else move.home.style if move.home.style else HomeRules.style_of(_sim.town, move.lot)
			site.is_wooden = move.home.level < BuildingLevels.LAST
			site.joined = 0
			site.tent = move.home.is_tent
			_moved[key] = _raise(move.lot, site, _blue)
	return hidden


func _raise(lot: HomePlan.Lot, site: HomeSite, paper: Material) -> Node3D:
	var model := BuildingModels.create_home(site, lot.core(), 0)
	for mesh: MeshInstance3D in BuildingModels.meshes(model):
		mesh.material_overlay = paper
	model.position = Grid3D.to_world(lot.middle())
	model.rotation.y = lot.yaw()
	add_child(model)
	model.scale = Vector3(0.75, 0.05, 0.75)
	var bounce := model.create_tween()
	bounce.tween_property(model, "scale", Vector3(0.94, 1.12, 0.94), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_property(model, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return model


func _drop(model: Node3D) -> void:
	var shrink := model.create_tween()
	shrink.tween_property(model, "scale", Vector3(0.8, 0.02, 0.8), 0.10)
	shrink.tween_callback(model.queue_free)


## หลักสี่มุมและเชือกรอบแปลงที่รอของอยู่
func _stake(lots: Array[HomePlan.Lot]) -> void:
	var staked: Array[Array] = []
	staked.assign(lots.map(func(lot: HomePlan.Lot) -> Array: return [lot.rect, lot.outline(), Grid3D.relief.age if Grid3D.relief else 0]))
	if staked == _staked:
		return
	_staked = staked
	var marks: Array[Dictionary] = []
	if _pegs:
		_pegs.queue_free()
		_pegs = null
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for lot in lots:
		var middle := Grid3D.to_world(lot.middle())
		var turned := Basis(Vector3.UP, lot.yaw())
		var half := Vector2(lot.front()) * Grid3D.CELL / 2.0 - Vector2.ONE * PEG_INSET
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			spots.append(Transform3D(Basis(Vector3.UP, spots.size() * 1.3), middle + turned * Vector3(corner.x * half.x, 0, corner.y * half.y)))
			colors.append(Color.WHITE)
		marks.append({"rect": lot.rect, "plot": lot.outline(), "color": ROPE, "filled": false, "inset": PEG_INSET})
	_ropes.show_marks(marks)
	if not spots.is_empty():
		_pegs = Look.scatter_mesh(self, HomeBuilder.mesh_of(&"q_peg"), spots, colors, BuildingModels.thing_material())


## รอยพู่กันนุ่มๆ ใต้เมาส์
func show_brush() -> void:
	_brush.visible = _build.tool in BuildController.BRUSHES and not _build.frames_homes() and _sim.world.in_bounds(_build.hovered())
	if not _brush.visible:
		return
	var rect := _build.brush_rect()
	(_brush.mesh as PlaneMesh).size = Vector2.ONE * (rect.size.x * Grid3D.CELL + 1.6)
	var middle := Grid3D.rect_center(rect)
	_brush.position = Vector3(middle.x, middle.y + 0.12, middle.z)
	_chalk.set_shader_parameter(&"tint", Color("e8604a") if _build.is_erasing() else Color("fff6de"))
