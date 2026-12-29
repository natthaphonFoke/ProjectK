class_name CloudFog3D
extends Node3D
## ทะเลหมอกตอนเช้าบนดอยปกคลุมพื้นที่ที่ยังไม่ถูกคณะสำรวจเปิดแผนที่ (FogOfWar)
## ใช้ shader ม่านหมอกและควันบรรยากาศแบบไม่มีก้อนโมเดล 3D แข็งๆ พอมองเห็นเค้าโครงทางและภูเขาลึกเข้าไปจางๆ
## พร้อมป้ายเครื่องหมายคำถาม '?' ลอยเหนือจุดที่ได้ยินเสียงแต่ยังไม่เห็นด้วยตา

const FOG_SHADER := preload("res://view3d/painted/fog_of_war.gdshader")
## ช่วงเวลาของวัน -> สีหมอกสว่าง, สีหมอกลึก, สีเงาหม่นในหมอก (เข้ากับ Daylight และ Mist)
const HOURS: Array[float] = [0.0, 5.2, 7.2, 11.5, 16.5, 18.8, 21.0, 24.0]
const BRIGHTS: Array[Color] = [
	Color(0.26, 0.34, 0.48), Color(0.64, 0.66, 0.78), Color(0.97, 0.94, 0.90), Color(0.95, 0.97, 0.99),
	Color(0.94, 0.96, 0.98), Color(0.94, 0.84, 0.76), Color(0.36, 0.42, 0.56), Color(0.26, 0.34, 0.48)]
const DEEPS: Array[Color] = [
	Color(0.12, 0.17, 0.28), Color(0.34, 0.40, 0.54), Color(0.70, 0.76, 0.84), Color(0.68, 0.78, 0.88),
	Color(0.66, 0.76, 0.86), Color(0.60, 0.56, 0.66), Color(0.20, 0.26, 0.40), Color(0.12, 0.17, 0.28)]
const SHADOWS: Array[Color] = [
	Color(0.34, 0.42, 0.56), Color(0.50, 0.56, 0.68), Color(0.72, 0.78, 0.86), Color(0.68, 0.77, 0.88),
	Color(0.66, 0.75, 0.86), Color(0.62, 0.58, 0.68), Color(0.38, 0.46, 0.60), Color(0.34, 0.42, 0.56)]
const BLUR_PASSES := 3

var _sim: Simulation
var _veil: MeshInstance3D
var _material: ShaderMaterial
var _fog_tex: ImageTexture
var _markers := Node3D.new()
var _last_hour := 11.0


func setup(sim: Simulation) -> void:
	_sim = sim
	add_child(_markers)
	_build_veil()
	_sim.fog.changed.connect(refresh)
	refresh()
	show_at(sim.hour())


func _build_veil() -> void:
	_material = ShaderMaterial.new()
	_material.shader = FOG_SHADER
	# วาดหลัง Mist (priority 1) เพื่อให้ทะเลหมอกซ้อนนุ่มนวลเหนือฉากโลกและก่อนป้ายข้อความ
	_material.render_priority = 2
	_material.set_shader_parameter(&"noise", GroundView.create_noise())
	_material.set_shader_parameter(&"map_size", Vector2(_sim.world.size))
	_material.set_shader_parameter(&"cell_size", Grid3D.CELL)
	_material.set_shader_parameter(&"now", Look.now)
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2.0, 2.0)
	_veil = MeshInstance3D.new()
	_veil.mesh = sheet
	_veil.material_override = _material
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.extra_cull_margin = 16384.0
	WaterMirror.hide_from(_veil)
	add_child(_veil)


func show_at(hour: float) -> void:
	_last_hour = hour
	if _material == null:
		return
	var next := 1
	while next < HOURS.size() - 1 and HOURS[next] < hour:
		next += 1
	var part := clampf(inverse_lerp(HOURS[next - 1], HOURS[next], hour), 0.0, 1.0)
	var b := BRIGHTS[next - 1].lerp(BRIGHTS[next], part)
	var d := DEEPS[next - 1].lerp(DEEPS[next], part)
	var s := SHADOWS[next - 1].lerp(SHADOWS[next], part)
	_material.set_shader_parameter(&"mist_bright", Vector3(b.r, b.g, b.b))
	_material.set_shader_parameter(&"mist_deep", Vector3(d.r, d.g, d.b))
	_material.set_shader_parameter(&"shadow_tint", Vector3(s.r, s.g, s.b))


func _process(_delta: float) -> void:
	if _material != null and _veil != null and _veil.visible:
		_material.set_shader_parameter(&"now", Look.now)


func refresh() -> void:
	for child in _markers.get_children():
		child.queue_free()
	if _sim == null or not _sim.fog.enabled:
		if _veil:
			_veil.visible = false
		return
	if _veil:
		_veil.visible = true
	_update_fog_texture()
	# ป้ายเครื่องหมายคำถาม '?' ลอยเหนือทะเลหมอกในจุดที่ได้ยินเสียงแต่ยังไม่เห็นด้วยตา
	var fog := _sim.fog
	for s: Dictionary in fog.sightings:
		if s.kind == &"camp":
			# ค่ายที่คณะหลงทางพักรอคนมาช่วย
			var camp := MeshInstance3D.new()
			camp.mesh = BuildingModels.single(&"p_scout_camp")
			camp.material_override = BuildingModels.thing_material()
			camp.position = Grid3D.stand(Vector2(s.cell))
			_markers.add_child(camp)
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
		lbl.modulate = Color(1.0, 0.93, 0.62)
		lbl.outline_modulate = Color(0.14, 0.13, 0.12, 0.92)
		lbl.outline_size = 8
		var gy := Grid3D.height_at(Vector2(cell))
		lbl.position = Vector3(cell.x * Grid3D.CELL, gy + 4.4, cell.y * Grid3D.CELL)
		_markers.add_child(lbl)


## สร้างแผนที่หมอกแบบเบลอ 3 รอบ (separable box blur) เพื่อให้ชายขอบทะเลหมอกนุ่มละมุนไร้ขอบเหลี่ยม
func _update_fog_texture() -> void:
	var fog := _sim.fog
	var w := _sim.world.size.x
	var h := _sim.world.size.y
	var unseen := PackedFloat32Array()
	var heard := PackedFloat32Array()
	unseen.resize(w * h)
	heard.resize(w * h)
	for y in h:
		for x in w:
			var st := fog.state_at(Vector2i(x, y))
			var idx := y * w + x
			unseen[idx] = 0.0 if st == FogOfWar.State.EXPLORED else (0.82 if st == FogOfWar.State.HEARD else 1.0)
			heard[idx] = 1.0 if st == FogOfWar.State.HEARD else 0.0
	for _pass in BLUR_PASSES:
		unseen = _blur_field(unseen, w, h)
		heard = _blur_field(heard, w, h)
	var bytes := PackedByteArray()
	bytes.resize(w * h * 4)
	for i in w * h:
		bytes[i * 4] = clampi(roundi(unseen[i] * 255.0), 0, 255)
		bytes[i * 4 + 1] = clampi(roundi(heard[i] * 255.0), 0, 255)
		bytes[i * 4 + 2] = 0
		bytes[i * 4 + 3] = 255
	var img := Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes)
	if _fog_tex == null:
		_fog_tex = ImageTexture.create_from_image(img)
		_material.set_shader_parameter(&"fog_map", _fog_tex)
	else:
		_fog_tex.update(img)
	_material.set_shader_parameter(&"strength", 1.0)


static func _blur_field(src: PackedFloat32Array, w: int, h: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(w * h)
	for y in h:
		var row := y * w
		for x in w:
			var xm := maxi(x - 1, 0)
			var xp := mini(x + 1, w - 1)
			tmp[row + x] = (src[row + xm] + src[row + x] * 2.0 + src[row + xp]) * 0.25
	var dst := PackedFloat32Array()
	dst.resize(w * h)
	for y in h:
		var ym := maxi(y - 1, 0) * w
		var y0 := y * w
		var yp := mini(y + 1, h - 1) * w
		for x in w:
			dst[y0 + x] = (tmp[ym + x] + tmp[y0 + x] * 2.0 + tmp[yp + x]) * 0.25
	return dst
