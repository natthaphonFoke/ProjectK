extends SceneTree
## ถ่ายโมเดลในเกมเป็นภาพสามชั้น (สี ทิศผิว ความลึก) ให้ tools/ui/ink.py แปลงเป็นลายเส้นหมึกลงสีน้ำ
## รัน: xvfb-run godot --path . --rendering-driver opengl3 --script res://tools/ui/render_pictures.gd -- <โฟลเดอร์ผล> [ชื่อที่จะถ่าย]

const SIZE := 1100
const SHADER := """shader_type spatial; render_mode unshaded, cull_disabled; uniform bool depth = false; varying vec3 n; varying float far;
void vertex() { n = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); far = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() { ALBEDO = depth ? vec3(fract(far * 0.5), clamp(far / 60.0, 0.0, 1.0), 1.0) : normalize(n) * 0.5 + 0.5; }"""
const LOOK := Vector3(1.0, 0.82, 1.0)
## คนที่ยืนคู่กันในไอคอนประชากร
const PEOPLE: Array[int] = [3, 12]

var _folder := ""
var _view := SubViewport.new()
var _stage := Node3D.new()
var _camera := Camera3D.new()


func _init() -> void:
	# ไม่วาดหน้าต่างหลัก วาดเฉพาะตอนถ่าย
	RenderingServer.render_loop_enabled = false
	_run.call_deferred()


func _run() -> void:
	var words := OS.get_cmdline_user_args()
	_folder = words[0]
	var only := words[1].split(",") if words.size() > 1 else PackedStringArray()
	_view.size = Vector2i(SIZE, SIZE)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_view.add_child(_stage)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -72, 0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("dfe4ee")
	air.environment.ambient_light_energy = 0.62
	_view.add_child(air)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)
	BuildingModels.set_glow(0.0)
	RenderingServer.global_shader_parameter_set(&"season", Vector4(1, 0, 0, 0))
	for type: StringName in BuildingTypes.NAMES:
		if type == BuildingTypes.COTTAGE or (only and type not in only):
			continue
		var building := Building.new()
		building.type = type
		building.size = BuildingTypes.SIZES[type]
		await _shoot(type, BuildingModels.create(building))
	for type: StringName in Decor.NAMES:
		if type == Decor.RUIN:
			continue
		if only and type not in only:
			continue
		var thing := MeshInstance3D.new()
		thing.mesh = PropsView.decor_mesh(type)
		if type == Decor.TREE:
			var paint := Look.leaf().duplicate() as ShaderMaterial
			thing.material_override = paint
		else:
			thing.material_override = BuildingModels.thing_material()
		await _shoot(type, thing)
	if only.is_empty() or "people" in only:
		await _shoot(&"people", _pair())
	quit()


## ชาวบ้านสองคนเต็มตัว make_ui.py ตัดเหลือครึ่งตัวเอง
static func _pair() -> Node3D:
	var both := Node3D.new()
	for i in PEOPLE.size():
		var who := Villager.new()
		who.id = PEOPLE[i]
		var model := Portraits.stand(who)
		model.position = Vector3(0.13, 0, -0.13) * (1.0 if i else -1.0) + Vector3(0.16, 0, 0.16) * float(i)
		model.rotation.y = PI / 4.0
		both.add_child(model)
	return both


func _shoot(title: String, model: Node3D) -> void:
	for smoke in model.find_children("*", "CPUParticles3D", true, false):
		smoke.free()
	_stage.add_child(model)
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	if model is MeshInstance3D:
		meshes.append(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in meshes:
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	var middle := bounds.get_center()
	_camera.look_at_from_position(middle + LOOK.normalized() * 30.0, middle)
	var low := Vector2(INF, INF)
	var high := -low
	for i in 8:
		var point := _camera.global_transform.affine_inverse() * bounds.get_endpoint(i)
		low = low.min(Vector2(point.x, point.y))
		high = high.max(Vector2(point.x, point.y))
	_camera.size = maxf(high.x - low.x, high.y - low.y) * 1.06
	await _save(title + "_color")
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = SHADER
	for mesh: MeshInstance3D in meshes:
		mesh.material_override = paint
	await _save(title + "_normal")
	paint.set_shader_parameter(&"depth", true)
	await _save(title + "_depth")
	model.free()
	print("done ", title)


func _save(title: String) -> void:
	for i in 2:
		await process_frame
		RenderingServer.force_draw(false)
	_view.get_texture().get_image().save_png(_folder.path_join(title + ".png"))
