class_name FireView
extends Node3D
## กองไฟและสายควันบนอาคารที่ไหม้อยู่ ระบายแบบภาพวาด (painted/fire.gdshader) โตตามความร้อนใน Fires

## แผ่นไฟ: x กับ z เป็นสัดส่วนของครึ่งหลัง y คือขนาด กองใหญ่กลางสันหลังคา กองเล็กลามอยู่รอบๆ
const SHEETS: Array[Vector3] = [Vector3(0.0, 1.0, 0.0), Vector3(-0.72, 0.52, 0.46), Vector3(0.70, 0.58, 0.30), Vector3(0.12, 0.44, 0.80), Vector3(-0.40, 0.60, -0.60)]
const TALL := 4.0
const PLUME := 7.5
const GLOW := 10.0

## รับหมายเลขอาคาร คืนจุดบนสุดของหลังคา
var top_of: Callable
var _sim: Simulation
var _shown: Dictionary[int, Dictionary] = {}
var _now := 0.0
var _sheet: QuadMesh
var _fire := ShaderMaterial.new()
var _smoke := ShaderMaterial.new()


func setup(sim: Simulation) -> void:
	_sim = sim


func _process(delta: float) -> void:
	var burning := _sim.fires.burning
	for id: int in _shown.keys():
		if not burning.has(id):
			(_shown[id].holder as Node3D).queue_free()
			_shown.erase(id)
	if burning.is_empty():
		return
	_now += delta
	for id in burning:
		if not _shown.has(id):
			_shown[id] = _create(_sim.town.buildings[id])
		_heat(_shown[id], burning[id])
	_paint()


func _paint() -> void:
	_fire.set_shader_parameter(&"now", _now)
	_smoke.set_shader_parameter(&"now", _now)
	_smoke.set_shader_parameter(&"wind", _sim.pollution.wind())


func _create(building: Building) -> Dictionary:
	if _sheet == null:
		_prepare()
	var holder := Node3D.new()
	add_child(holder)
	var ground := Grid3D.to_world(building.middle())
	holder.position = ground
	var top := maxf((top_of.call(building.id) as Vector3).y - ground.y, 2.0)
	var half := Vector2(building.footprint().size) * Grid3D.CELL * 0.36
	var flames: Array[MeshInstance3D] = []
	for i in SHEETS.size():
		var out := Vector2(SHEETS[i].x, SHEETS[i].z)
		var flame := _piece(holder, _fire)
		# หลังคาลาดลงข้างๆ กองริมจึงอยู่ต่ำกว่ากลาง
		flame.position = Vector3(out.x * half.x, top * (0.64 - 0.22 * out.length()), out.y * half.y)
		flame.set_instance_shader_parameter(&"seed", i * 1.7 + building.id % 7)
		flames.append(flame)
	var plume := _piece(holder, _smoke)
	plume.position.y = top + 0.4
	plume.scale = Vector3.ONE * PLUME
	# ควันอยู่หลังเปลวเสมอ
	plume.sorting_offset = -4.0
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a4a")
	glow.omni_range = GLOW
	glow.position.y = top + 0.8
	holder.add_child(glow)
	return {"holder": holder, "flames": flames, "plume": plume, "glow": glow}


func _piece(holder: Node3D, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = _sheet
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.extra_cull_margin = PLUME
	holder.add_child(piece)
	return piece


func _heat(view: Dictionary, heat: float) -> void:
	var strength := clampf(heat, 0.0, 1.0)
	for i in SHEETS.size():
		var flame: MeshInstance3D = view.flames[i]
		# กองเล็กลามออกไปเมื่อไฟแรงขึ้น
		var grown := 1.0 if i == 0 else clampf(strength * 6.0 - i, 0.0, 1.0)
		flame.visible = grown > 0.02
		flame.scale = Vector3.ONE * maxf(TALL * lerpf(0.55, 1.15, strength) * SHEETS[i].y * grown, 0.01)
	var plume: MeshInstance3D = view.plume
	plume.position.y = (view.glow as OmniLight3D).position.y + TALL * 0.12 * lerpf(0.55, 1.15, strength)
	plume.scale = Vector3.ONE * PLUME * lerpf(0.55, 1.0, strength)
	plume.set_instance_shader_parameter(&"heat", strength)
	(view.glow as OmniLight3D).light_energy = (1.0 + 2.2 * heat) * (0.85 + 0.15 * sin(_now * 13.0) * sin(_now * 7.1))


func _prepare() -> void:
	# กว้างเท่ากับสูง โคนอยู่ที่จุดยืน
	_sheet = QuadMesh.new()
	_sheet.center_offset = Vector3(0.0, 0.5, 0.0)
	var noise := GroundView.create_noise()
	_fire.shader = preload("res://view3d/painted/fire.gdshader")
	_smoke.shader = preload("res://view3d/painted/fire_smoke.gdshader")
	for material: ShaderMaterial in [_fire, _smoke]:
		material.set_shader_parameter(&"noise", noise)
