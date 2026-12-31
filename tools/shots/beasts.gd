extends SceneTree
## ถ่ายสัตว์และมอนสเตอร์จาก assets/models/beasts เรียงกัน ใช้สีของเกม แต่ไม่ต้องเปิดเมือง
## OUT=โฟลเดอร์ KINDS=cow,pig CLIP=walk FRAMES=24 AT=0.3 BONES=1 DIST=6 YAW=-38 PITCH=20 GAP=1.5 (FRAMES มากกว่า 1 คือถ่ายท่าหนึ่งรอบ พื้นเลื่อนตามความเร็วเดินจริง)

const COATS: Dictionary[String, Array] = {
	"cow": ["a8714a", "f6ecdc", "5a4034", "8a5a3c", "c65a48", "6f9a5a"], "pig": ["eab0a0", "f4cdbd", "8a6a5e", "c98f80", "c65a48", "6f9a5a"],
	"wolf": ["8d8d8f", "ebe4d6", "474b57", "b3946f", "c65a48", "6f9a5a"], "wolf_tan": ["a08a6c", "efe3cb", "5f4d40", "c79a62", "c65a48", "6f9a5a"], "wolf_black": ["4b4a50", "8a8580", "2f2f36", "5c5148", "c65a48", "6f9a5a"], "boar": ["8c6248", "c4a07c", "4c3a34", "b98a5c", "c9543f", "7fa35a"],
	"bear": ["7a563c", "d3b083", "4b372d", "a9794c", "cf6048", "86a45c"], "bones": ["efe6d2", "d8cbb0", "8b7f70", "6d6358", "b4523f", "7fa35a"],
	"shroom": ["f3e4cb", "e3cba6", "c9ab86", "8a5a3c", "cc5c4a", "7fa35a"], "imp": ["5b5266", "7a6f86", "443c4e", "3a3340", "d98f3c", "6c9152"]}


func _initialize() -> void:
	_shoot()


func _env(key: String, usual: String) -> String:
	var said := OS.get_environment(key)
	return said if said else usual


func _shoot() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	await process_frame
	root.size = Vector2i(int(_env("W", "1500")), int(_env("H", "620")))
	var world := Node3D.new()
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("fff0d6")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-5, 8, 6.5), Vector3.ZERO)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("a9c98a")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("a9bcd8")
	sky.environment.ambient_light_energy = 0.55
	world.add_child(sky)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(80, 80)
	ground.mesh = plane
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("86a866")
	grass.roughness = 1.0
	grass.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	ground.material_override = grass
	world.add_child(ground)
	var kinds := _env("KINDS", "cow,pig,wolf,boar,bear").split(",")
	var gap := float(_env("GAP", "1.5"))
	var clip := StringName(_env("CLIP", "walk"))
	var yaw := deg_to_rad(float(_env("YAW", "-38")))
	var players: Array[AnimationPlayer] = []
	var stones: Array[Node3D] = []
	var paces: Array[float] = []
	var speeds := {"cow": 0.215, "pig": 0.213, "wolf": 0.247, "boar": 0.242, "bear": 0.218}
	for i in kinds.size():
		var stand := Node3D.new()
		stand.position.x = (i - (kinds.size() - 1) / 2.0) * gap
		stand.rotation.y = yaw
		world.add_child(stand)
		var model: Node3D = load("res://assets/models/beasts/%s.glb" % kinds[i].get_slice("_", 0)).instantiate()
		stand.add_child(model)
		var coat: Array = COATS[kinds[i]]
		var paint := ShaderMaterial.new()
		paint.shader = load("res://view3d/painted/person.gdshader" if kinds[i] in ["bones", "shroom", "imp"] else "res://view3d/painted/beast.gdshader")
		paint.set_shader_parameter(&"colors", PackedColorArray(coat.slice(0, 5).map(func(c: String) -> Color: return Color(c))))
		paint.set_shader_parameter(&"felt", Color(coat[5]))
		for skin: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			skin.material_override = paint
		var player: AnimationPlayer = model.find_child("AnimationPlayer")
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play(clip)
		players.append(player)
		paces.append(speeds.get(kinds[i], 0.0))
		if OS.get_environment("BONES"):
			for skin: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				skin.visible = false
		if OS.get_environment("STONES"):
			for k in 14:
				var stone := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.035
				ball.height = 0.03
				stone.mesh = ball
				stone.position = Vector3(0.42 if k % 2 else -0.42, 0.0, (k - 7) * 0.16)
				stand.add_child(stone)
				stones.append(stone)
	var camera := Camera3D.new()
	camera.fov = 24
	world.add_child(camera)
	var pitch := deg_to_rad(float(_env("PITCH", "20")))
	var middle := Vector3(0, float(_env("UP", "0.45")), 0)
	camera.look_at_from_position(middle + Vector3(0, sin(pitch), cos(pitch)) * float(_env("DIST", "9")), middle)
	var frames := int(_env("FRAMES", "1"))
	var bones: Array[Node3D] = []
	for f in frames:
		for i in players.size():
			var length := players[i].current_animation_length
			players[i].seek(fposmod(float(_env("AT", "0.2")) + float(f) / frames, 1.0) * length if frames > 1 else float(_env("AT", "0.2")) * length, true)
			for k in (14 if stones else 0):
				stones[i * 14 + k].position.z = fposmod((k - 7) * 0.16 - paces[i] * length * f / frames + 1.12, 2.24) - 1.12
		for bone in bones:
			bone.queue_free()
		bones.clear()
		if OS.get_environment("BONES"):
			await process_frame
			for player in players:
				_draw_bones(player.get_parent().find_children("*", "Skeleton3D", true, false)[0], bones)
		for k in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/%03d.png" % [_env("OUT", "."), f])
	quit()


## โครงกระดูก: ลูกกลมคือข้อต่อ แท่งคือกระดูก ขาหน้าสีส้ม ขาหลังสีฟ้า
func _draw_bones(rig: Skeleton3D, made: Array[Node3D]) -> void:
	for b in rig.get_bone_count():
		var title := rig.get_bone_name(b)
		if title == "root":
			continue
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_color = Color("e08a3c") if "F" in title or "arm" in title.left(3) and not "B" in title else Color("4f8fc0") if "B" in title or title.begins_with("thigh") or title.begins_with("shin") else Color("fff6e2")
		var here := rig.global_transform * rig.get_bone_global_pose(b).origin
		var knob := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.032
		ball.height = 0.064
		knob.mesh = ball
		knob.material_override = paint
		knob.position = here
		root.add_child(knob)
		made.append(knob)
		var parent := rig.get_bone_parent(b)
		if parent < 0 or rig.get_bone_name(parent) == "root":
			continue
		var there := rig.global_transform * rig.get_bone_global_pose(parent).origin
		var stick := MeshInstance3D.new()
		var rod := CylinderMesh.new()
		rod.top_radius = 0.012
		rod.bottom_radius = 0.018
		rod.height = here.distance_to(there)
		stick.mesh = rod
		stick.material_override = paint
		root.add_child(stick)
		stick.position = (here + there) / 2.0
		if here.distance_to(there) > 0.001:
			stick.quaternion = Quaternion(Vector3.UP, (here - there).normalized())
		made.append(stick)
