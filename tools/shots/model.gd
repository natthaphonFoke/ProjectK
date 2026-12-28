extends SceneTree
## ภาพเทียบอาคารหลังเดิม (แถวบน) กับโมเดลที่กำลังลอง (แถวล่าง) สี่มุม ด้วยวัสดุจริงของเกม ต้องมีจอ
## godot --path . --script res://tools/shots/model.gd -- h_woodcutter <ไฟล์ภาพที่ออก .png>
## เปิดหน้าต่างครู่เดียวแล้วปิดเอง

const SIZE := Vector2i(1920, 1080)
const TURNS: Array[float] = [-35.0, 35.0, 145.0, 215.0]
const APART := 40.0


func _init() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() != 2 or not BuildingModels.PAINTED_MODELS.values().has(StringName(words[0])):
		printerr("ใส่ชื่อโมเดลและชื่อไฟล์ภาพ เช่น -- h_woodcutter out.png")
		quit(1)
		return
	_take.call_deferred(StringName(words[0]), words[1])


func _take(kind: StringName, path: String) -> void:
	var type: StringName = BuildingModels.PAINTED_MODELS.find_key(kind)
	var wide := BuildingTypes.SIZES[type] * Grid3D.CELL
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var light := Daylight.new()
	view.add_child(light)
	light.set_hour(15.0)
	light.air.fog_enabled = false
	light.air.background_color = HomePictures.TURF
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = wide * 4.2
	camera.rotation_degrees = Vector3(-34, 0, 0)
	view.add_child(camera)
	var across := camera.size * SIZE.x / SIZE.y / TURNS.size()
	var building := Building.new()
	building.type = type
	building.size = BuildingTypes.SIZES[type]
	var old: PackedScene = BuildingModels.PAINTED
	for row in 2:
		for i in TURNS.size():
			var model := BuildingModels.create(building)
			if row == 0:
				var scene := old.instantiate()
				var body: MeshInstance3D = BuildingModels.meshes(model)[0]
				body.mesh = (scene.find_child(kind, true, false) as MeshInstance3D).mesh
				body.material_override = BuildingModels.paint_of(type)
				scene.free()
			var spot := Node3D.new()
			spot.add_child(model)
			spot.rotation_degrees.y = TURNS[i]
			# เลื่อนตามระนาบของภาพ แถวบนกับแถวล่างจึงห่างกันพอดี
			spot.position = camera.basis * Vector3((i - 1.5) * across, camera.size * (0.09 if row == 0 else -0.38), 0)
			view.add_child(spot)
			var ground := MeshInstance3D.new()
			ground.mesh = BoxMesh.new()
			(ground.mesh as BoxMesh).size = Vector3(wide, 0.1, wide)
			ground.position.y = -0.06
			var paint := StandardMaterial3D.new()
			paint.albedo_color = HomePictures.TURF.lightened(0.18)
			ground.material_override = paint
			spot.add_child(ground)
	camera.position = camera.basis.z * 60.0
	for i in 8:
		await process_frame
	view.get_texture().get_image().save_png(path)
	print("ได้ภาพ %s แถวบนหลังเดิม แถวล่างโมเดลใหม่" % path)
	quit()
