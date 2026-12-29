class_name CloudFog3D
extends Node3D
## เมฆและหมอกหนาแนวภาพวาดปกคลุมพื้นที่ที่ยังไม่ถูกคณะสำรวจเปิดแผนที่ (FogOfWar)
## พร้อมป้ายเครื่องหมายคำถาม '?' ลอยเหนือจุดที่ได้ยินเสียงแต่ยังไม่เห็นด้วยตา

const CLOUD_STEP := 2
const PUFF_RADIUS := 3.1
const DRIFT_SPEED := 0.35

var _sim: Simulation
var _clouds: MultiMeshInstance3D
var _low_mist: MultiMeshInstance3D
var _markers := Node3D.new()
var _base_transforms: Array[Transform3D] = []
var _phases: PackedFloat32Array = PackedFloat32Array()
var _time := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	add_child(_markers)
	_sim.fog.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if _clouds:
		_clouds.queue_free()
		_clouds = null
	if _low_mist:
		_low_mist.queue_free()
		_low_mist = null
	for child in _markers.get_children():
		child.queue_free()
	_base_transforms.clear()
	_phases.clear()
	if _sim == null or not _sim.fog.enabled:
		return
	var fog := _sim.fog
	var size := _sim.world.size
	var rng := RandomNumberGenerator.new()
	rng.seed = 4099
	var mist_spots: Array[Transform3D] = []
	var mist_colors: Array[Color] = []
	var cloud_colors: Array[Color] = []
	for y in range(0, size.y, CLOUD_STEP):
		for x in range(0, size.x, CLOUD_STEP):
			var cell := Vector2i(x, y)
			var st := fog.state_at(cell)
			if st == FogOfWar.State.EXPLORED:
				continue
			# ตรวจขอบหมอกเพื่อค่อยๆ ไล่ระดับความหนาของก้อนเมฆอย่างนุ่มนวล
			var near_open := false
			for off: Vector2i in [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]:
				if fog.is_explored(cell + off):
					near_open = true
					break
			var wx := (float(x) + rng.randf_range(-0.35, 0.35)) * Grid3D.CELL
			var wz := (float(y) + rng.randf_range(-0.35, 0.35)) * Grid3D.CELL
			var gy := Grid3D.height_at(Vector2(x, y))
			var scale_xy := rng.randf_range(0.82, 1.24) * (0.72 if near_open else 1.12)
			var scale_y := rng.randf_range(0.42, 0.68) * (0.65 if near_open else 1.0)
			# ชั้นหมอกฐานต่ำปิดบังภูมิประเทศด้านล่างสนิท
			var low_basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(scale_xy * 1.28, scale_y * 0.65, scale_xy * 1.28))
			mist_spots.append(Transform3D(low_basis, Vector3(wx, gy + 1.8 + rng.randf_range(-0.25, 0.35), wz)))
			mist_colors.append(Color(0.88, 0.90, 0.95).lerp(Color(0.95, 0.94, 0.92), rng.randf()))
			# ชั้นก้อนเมฆปุยสว่างด้านบนลอยนุ่มๆ
			var puffs := 1 if near_open else 2
			for p in puffs:
				var px := wx + rng.randf_range(-1.1, 1.1)
				var pz := wz + rng.randf_range(-1.1, 1.1)
				var ps := scale_xy * rng.randf_range(0.75, 1.15)
				var py := gy + rng.randf_range(2.8, 4.4) + (0.6 if p == 1 else 0.0)
				var b := Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(ps, ps * rng.randf_range(0.48, 0.68), ps * rng.randf_range(0.82, 1.16)))
				_base_transforms.append(Transform3D(b, Vector3(px, py, pz)))
				_phases.append(rng.randf_range(0.0, TAU))
				var cream := Color(0.98, 0.97, 0.94)
				var mist_blue := Color(0.88, 0.91, 0.97)
				cloud_colors.append(cream.lerp(mist_blue, rng.randf_range(0.0, 0.45)))
	if not mist_spots.is_empty():
		_low_mist = _build_cloud_layer(mist_spots, mist_colors, Color(0.86, 0.89, 0.95), 0.94)
		add_child(_low_mist)
	if not _base_transforms.is_empty():
		_clouds = _build_cloud_layer(_base_transforms, cloud_colors, Color(0.99, 0.98, 0.96), 0.96)
		add_child(_clouds)
	# ป้ายเครื่องหมายคำถาม '?' เหนือจุดที่ได้ยินเสียงแต่ยังไม่เห็นด้วยตา
	for r: Dictionary in fog.rumors:
		var cell: Vector2i = r.cell
		if fog.is_explored(cell):
			continue
		var lbl := Label3D.new()
		lbl.text = "?\n%s" % str(r.label)
		lbl.font_size = 28
		lbl.pixel_size = 0.022
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.no_depth_test = true
		lbl.modulate = Color(1.0, 0.92, 0.56)
		lbl.outline_modulate = Color(0.18, 0.14, 0.10, 0.92)
		lbl.outline_size = 8
		var gy := Grid3D.height_at(Vector2(cell))
		lbl.position = Vector3(cell.x * Grid3D.CELL, gy + 5.6, cell.y * Grid3D.CELL)
		_markers.add_child(lbl)


func _process(delta: float) -> void:
	if _clouds == null or _clouds.multimesh == null or _base_transforms.is_empty():
		return
	_time += delta * DRIFT_SPEED
	var mm := _clouds.multimesh
	var count := mini(mm.instance_count, _base_transforms.size())
	for i in count:
		var t := _base_transforms[i]
		var bob := sin(_time + _phases[i]) * 0.22
		var sway := cos(_time * 0.7 + _phases[i]) * 0.26
		t.origin += Vector3(sway, bob, sway * 0.4)
		mm.set_instance_transform(i, t)


func _build_cloud_layer(spots: Array[Transform3D], colors: Array[Color], tint: Color, alpha: float) -> MultiMeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = PUFF_RADIUS
	sphere.height = PUFF_RADIUS * 1.45
	sphere.radial_segments = 10
	sphere.rings = 6
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(tint.r, tint.g, tint.b, alpha)
	mat.roughness = 1.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.vertex_color_use_as_albedo = true
	if alpha < 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = sphere
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
		mm.set_instance_color(i, colors[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
