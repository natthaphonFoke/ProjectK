class_name PlanView
extends Node3D
## ตัวแบบของที่ชาวบ้านหรือหัวหน้าหมู่บ้านเสนอ ตั้งอยู่ในที่จริงตั้งแต่ก่อนตอบ เห็นทรง ขนาด และที่ที่ใช้
## เขียวคือวางได้ แดงคือวางไม่ได้แล้ว ชี้ไซต์ที่กำลังสร้างก็เห็นตัวเสร็จแบบเดียวกัน

const OK := Color(0.45, 1.0, 0.45, 0.34)
const BAD := Color(1.0, 0.25, 0.2, 0.42)
const DONE := Color(1.0, 0.92, 0.55, 0.42)
const GROUND := Color(0.55, 0.95, 0.5, 0.42)
const GROUND_BAD := Color(1.0, 0.35, 0.3, 0.42)
const REFRESH_SECONDS := 0.5

## ไซต์ที่เมาส์ชี้ null ถ้าไม่ได้ชี้
var pointed: Building
## ซ่อนตัวแบบระหว่างที่ผู้เล่นกำลังลากไปที่ใหม่
var is_away := false
## ชื่อและจุดเหนือหลังคาของตัวแบบ PlanMarks ใช้วางป้าย ชื่อว่างคือไม่มีตัวแบบ
var title := ""
var top := Vector3.ZERO
var _sim: Simulation
var _model: Node3D
var _key := []
var _done: Node3D
var _done_id := 0
var _tint := _overlay(OK)
var _done_tint := _overlay(DONE)
var _marks := MarksView.new(0.05)
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	add_child(_marks)
	sim.initiatives.changed.connect(refresh)
	sim.counsel.changed.connect(refresh)
	sim.town.changed.connect(refresh)


static func _overlay(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = color
	return paint


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()
	_show_done()


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var item := {} if is_away else PlanMarks.proposal(_sim)
	var plan := _sim.initiatives.plan_of(item)
	var decor := _decor_of(item)
	var is_ok := item.is_empty() or _sim.initiatives.problem_of(item) in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]
	var key := [item.get("target", &""), item.get("cell"), item.get("at"), item.get("yaw"), item.get("path", []), is_ok, _sim.town.version]
	if key == _key:
		return
	_key = key
	if _model:
		_model.queue_free()
		_model = null
	title = ""
	_tint.albedo_color = OK if is_ok else BAD
	var ground := GROUND if is_ok else GROUND_BAD
	var marks: Array[Dictionary] = []
	if plan:
		_model = _ghost_of(plan, _tint)
		marks.append(_plot_of(plan, ground))
		_put_label(PlanMarks.name_of(item), _model.position)
	elif decor:
		var mesh := MeshInstance3D.new()
		mesh.mesh = PropsView.decor_mesh(decor, _sim.town.level())
		mesh.material_override = _tint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.transform = PropsView.decor_place(decor, item.get("at", Vector2(item.cell)), item.get("yaw", _sim.town.planned_facing(item.cell) * PI / 2.0))
		add_child(mesh)
		_model = mesh
		marks.append({"rect": Rect2i(item.cell, Vector2i.ONE), "color": ground, "filled": true})
		_put_label(PlanMarks.name_of(item), mesh.position)
	else:
		for cell: Vector2i in item.get("path", []):
			if item.has("topic") and not _sim.petitions.is_new(cell, item.way):
				continue
			marks.append({"rect": Rect2i(cell, Vector2i.ONE), "color": ground, "filled": true})
	_marks.show_marks(marks)


static func _decor_of(item: Dictionary) -> StringName:
	if item.is_empty() or item.get("cell", Town.NOWHERE) == Town.NOWHERE or item.has("topic"):
		return &""
	return Decor.WELL if int(item.kind) == Initiatives.Kind.WELL else StringName(item.target) if int(item.kind) == Initiatives.Kind.DECOR else &""


func _plot_of(plan: Building, color: Color) -> Dictionary:
	var mark := {"rect": plan.footprint(), "color": color, "filled": true}
	if plan.is_free:
		mark["plot"] = {"corners": Plot.corners(plan.middle(), Vector2(plan.front()), plan.yaw())}
	return mark


## ป้ายชื่ออยู่เหนือหลังคาของตัวแบบ
func _put_label(text: String, at: Vector3) -> void:
	var high := 1.2
	for mesh: MeshInstance3D in [_model] if _model is MeshInstance3D else BuildingModels.meshes(_model):
		high = maxf(high, (mesh.transform * mesh.get_aabb()).size.y)
	title = text
	top = at + Vector3.UP * high


func _ghost_of(plan: Building, tint: Material) -> Node3D:
	var model := BuildingModels.create(plan)
	for mesh: MeshInstance3D in BuildingModels.meshes(model):
		mesh.material_overlay = tint
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.position = Grid3D.to_world(plan.middle())
	model.rotation.y = plan.yaw()
	add_child(model)
	return model


## ชี้ไซต์ เห็นตัวที่จะได้เมื่อเสร็จ
func _show_done() -> void:
	var id := pointed.id if pointed and not pointed.is_done() and not pointed.in_quarter else 0
	if id == _done_id:
		return
	_done_id = id
	if _done:
		_done.queue_free()
		_done = null
	if id:
		_done = _ghost_of(_sim.town.plan_free(pointed.type, pointed.middle(), pointed.yaw()), _done_tint)
