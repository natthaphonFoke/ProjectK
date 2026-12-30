class_name FireView
extends Node3D
## เปลวไฟที่ปั้นเป็นรูปและก้อนควันบนอาคารที่ไหม้อยู่ ระบายแบบภาพวาด โตตามความร้อนใน Fires

## ลิ้นไฟแต่ละอัน: ตำแหน่งบนหลังคา (สัดส่วนของครึ่งหลัง) และขนาด
const TONGUES: Array[Vector3] = [Vector3(0.0, 0.0, 1.0), Vector3(-0.42, 0.18, 0.76), Vector3(0.44, -0.10, 0.80), Vector3(0.12, 0.46, 0.62),
	Vector3(-0.16, -0.46, 0.66), Vector3(-0.74, -0.24, 0.48), Vector3(0.76, 0.30, 0.50), Vector3(-0.52, 0.62, 0.40), Vector3(0.56, -0.60, 0.42)]
const SHAPES := 3
const HEIGHT := 3.3
const WIDTH := 0.58
const SMOKE := 7
const SMOKE_SECONDS := 5.4
const SMOKE_RISE := 5.0
const RINGS := 20
const SIDES := 20

## รับหมายเลขอาคาร คืนจุดบนสุดของหลังคา
var top_of: Callable
var _sim: Simulation
var _shown: Dictionary[int, Dictionary] = {}
var _now := 0.0
var _tongues: Array[ArrayMesh] = []
var _puff: ArrayMesh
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
	_fire.set_shader_parameter(&"now", _now)
	_smoke.set_shader_parameter(&"now", _now)


func _create(building: Building) -> Dictionary:
	if _tongues.is_empty():
		_prepare()
	var holder := Node3D.new()
	add_child(holder)
	var ground := Grid3D.to_world(building.middle())
	holder.position = ground
	var top := maxf((top_of.call(building.id) as Vector3).y - ground.y, 2.0)
	var rect := building.footprint()
	var half := Vector2(rect.size) * Grid3D.CELL * 0.29
	var flames: Array[MeshInstance3D] = []
	for i in TONGUES.size():
		var flame := _piece(holder, _tongues[i % SHAPES], _fire)
		# หลังคาลาดลงข้างๆ ลิ้นริมจึงอยู่ต่ำกว่ากลาง
		var out := Vector2(TONGUES[i].x, TONGUES[i].y)
		flame.position = Vector3(out.x * half.x, top * (0.70 - 0.30 * out.length()), out.y * half.y)
		flame.rotation.y = i * 2.4
		flames.append(flame)
	var clouds: Array[MeshInstance3D] = []
	for i in SMOKE:
		clouds.append(_piece(holder, _puff, _smoke))
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a4a")
	glow.omni_range = 10.0
	glow.position.y = top + 0.8
	holder.add_child(glow)
	return {"holder": holder, "flames": flames, "clouds": clouds, "glow": glow, "top": top}


func _piece(holder: Node3D, shape: Mesh, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(piece)
	return piece


func _heat(view: Dictionary, heat: float) -> void:
	var size := lerpf(0.45, 1.35, clampf(heat, 0.0, 1.0))
	for i in TONGUES.size():
		var flame: MeshInstance3D = view.flames[i]
		# ลิ้นเล็กโผล่เมื่อไฟแรงขึ้น และทุกลิ้นวูบวาบไม่พร้อมกัน
		var grown := clampf((heat * 1.5 + 0.25) * TONGUES.size() - i, 0.0, 1.0)
		var flicker := 1.0 + 0.10 * sin(_now * 3.7 + i * 2.1)
		flame.visible = grown > 0.02
		if flame.visible:
			flame.scale = Vector3(1.0, flicker, 1.0) * size * TONGUES[i].z * grown
	var wind := _sim.pollution.wind()
	for i in SMOKE:
		var cloud: MeshInstance3D = view.clouds[i]
		var age := fposmod(_now / SMOKE_SECONDS + float(i) / SMOKE, 1.0)
		var side := sin(i * 4.7) * 0.5
		var drift := wind * age * age * 3.4
		cloud.position = Vector3(side + drift.x, float(view.top) + 2.2 * size + age * SMOKE_RISE, cos(i * 3.1) * 0.5 + drift.y)
		cloud.rotation = Vector3(i, age * 1.2 + i, 0.0)
		# โผล่จากไฟ พองขึ้น แล้วหดหายไป
		cloud.scale = Vector3.ONE * maxf(size * (0.28 + 0.50 * age) * smoothstep(0.0, 0.18, age) * (1.0 - smoothstep(0.62, 1.0, age)), 0.001)
	(view.glow as OmniLight3D).light_energy = (1.0 + 2.2 * heat) * (0.85 + 0.15 * sin(_now * 13.0) * sin(_now * 7.1))


func _prepare() -> void:
	for i in SHAPES:
		_tongues.append(_sculpt_tongue(i))
	_puff = _sculpt_puff()
	var noise := GroundView.create_noise()
	for material: ShaderMaterial in [_fire, _smoke]:
		material.shader = preload("res://view3d/painted/fire.gdshader")
		material.set_shader_parameter(&"noise", noise)
	_smoke.set_shader_parameter(&"is_smoke", 1.0)


## ลิ้นไฟหนึ่งลิ้น โคนป่อง ปลายเรียวงอน มีสันบิดรอบตัวให้เงาร่างไม่กลมเกลี้ยง
static func _sculpt_tongue(kind: int) -> ArrayMesh:
	return _lathe(func(up: float, turn: float) -> Vector3:
		var fat := sqrt(maxf(1.0 - pow(1.0 - up / 0.30, 2.0), 0.0)) if up < 0.30 else pow(1.0 - (up - 0.30) / 0.70, 1.05)
		var ridge := 1.0 + 0.16 * sin(turn * 3.0 + up * 5.0 + kind * 2.0) * smoothstep(0.0, 0.4, up)
		var lean := Vector2(sin(up * 4.4 + kind * 1.3) - sin(kind * 1.3), cos(up * 3.6 + kind) - cos(kind)) * 0.34 * up
		return Vector3(cos(turn) * fat * WIDTH * ridge + lean.x, up * HEIGHT * (1.0 - 0.10 * kind), sin(turn) * fat * WIDTH * ridge + lean.y))


## ก้อนควันปุ้มๆ เหมือนเมฆในนิทาน
static func _sculpt_puff() -> ArrayMesh:
	return _lathe(func(up: float, turn: float) -> Vector3:
		var way := Vector3(sin(up * PI) * cos(turn), -cos(up * PI), sin(up * PI) * sin(turn))
		var lump := 0.0
		for bump: Vector3 in [Vector3(1, 0.3, 0.2), Vector3(-0.8, 0.5, 0.4), Vector3(0.1, 0.9, -0.6), Vector3(-0.3, -0.2, -1.0), Vector3(0.3, -0.6, 0.9)]:
			lump = maxf(lump, smoothstep(0.15, 1.0, way.dot(bump.normalized())))
		return way * (0.72 + 0.34 * lump))


## ผิวที่ point(สูง 0-1, มุมรอบตัว) บอกตำแหน่ง
static func _lathe(point: Callable) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring in RINGS + 1:
		for side in SIDES + 1:
			tool.set_uv(Vector2(float(side) / SIDES, float(ring) / RINGS))
			tool.add_vertex(point.call(float(ring) / RINGS, TAU * (side % SIDES) / SIDES))
	for ring in RINGS:
		for side in SIDES:
			var a := ring * (SIDES + 1) + side
			var b := a + SIDES + 1
			for i: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(i)
	tool.generate_normals()
	return tool.commit()
