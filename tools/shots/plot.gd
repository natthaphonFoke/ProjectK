extends SceneTree
## ถ่ายภาพแปลงที่กำลังปั้นด้วยวัสดุจริงของเกม และตรวจข้อที่ตาเปล่ามองพลาด ต้องมีจอ ไม่ต้อง --import ก่อน
## godot --path . --script res://tools/shots/plot.gd -- <ไฟล์ .glb> <จำนวนช่อง 3 หรือ 4> <สีหลังคา เช่น 6b4a35> <โฟลเดอร์ออก นอกโปรเจค>
## ได้ front.png (มุมในเกม) sides.png (สี่ด้าน) scale.png (ซ้ายแปลงบ้านในเกม ขวาแปลงใหม่ มีไม้วัดเท่าคนหนึ่งคน)
## เติม "-- ... check" แทนโฟลเดอร์เพื่อตรวจอย่างเดียว ใช้กับ --headless ได้

const PERSON := 1.3
const DIRT := Color("b08c62")
## สามเหลี่ยมรวมไม่เกินนี้
const MOST: Dictionary[int, int] = {2: 9000, 3: 20000, 4: 35000}
## มุมกล้องเดียวกับภาพที่ส่งเจ้าของ
const FRONT := 18.0

var _roof: Color
var _bad := PackedStringArray()
var _look := PackedStringArray()


func _init() -> void:
	_work.call_deferred()


func _work() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() != 4 or not FileAccess.file_exists(_full(words[0])):
		printerr("ใส่ไฟล์ .glb จำนวนช่อง สีหลังคา และโฟลเดอร์ภาพ เช่น -- assets/incoming/plots/smithy.glb 4 7a4a3a ../shots")
		quit(1)
		return
	var cells := words[1].to_int()
	_roof = Color(words[2])
	_check(_open(words[0]), float(cells), cells)
	if words[3] != "check":
		DirAccess.make_dir_recursive_absolute(words[3])
		# วาดเฉพาะตอนจะเก็บภาพ เครื่องที่ไม่มีการ์ดจอจะเสร็จเร็วขึ้นมาก
		RenderingServer.render_loop_enabled = false
		var home := ProjectSettings.globalize_path("res://assets/models/homestead_a.glb")
		await _take(words[3].path_join("front.png"), Vector2i(1920, 1080), cells * 2.15, [[words[0], cells, FRONT, Vector2.ZERO]])
		var far := cells * 1.42
		await _take(words[3].path_join("sides.png"), Vector2i(1920, 1500), cells * 4.7, [
			[words[0], cells, 20.0, Vector2(-far, -far * 1.17)], [words[0], cells, -70.0, Vector2(far, -far * 1.17)],
			[words[0], cells, -160.0, Vector2(-far, far * 1.24)], [words[0], cells, 110.0, Vector2(far, far * 1.24)]])
		await _take(words[3].path_join("scale.png"), Vector2i(1920, 1080), (cells + 3) * 1.75, [
			[home, 3, FRONT, Vector2(-cells * 1.35 - .3, 0)], [words[0], cells, FRONT, Vector2(4.4, 0)]], true)
		print("ได้ภาพ front.png sides.png scale.png ใน " + words[3])
	for line in _look:
		print("ดูด้วยตา: " + line)
	for line in _bad:
		printerr("ต้องแก้: " + line)
	print("ตรวจผ่าน เหลือดูความสวย" if _bad.is_empty() else "ต้องแก้ %d ข้อ" % _bad.size())
	quit(0 if _bad.is_empty() else 1)


func _full(path: String) -> String:
	return path if path.is_absolute_path() and not path.begins_with("res://") else ProjectSettings.globalize_path("res://").path_join(path.trim_prefix("res://"))


func _open(path: String) -> Node3D:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(_full(path), state)
	return document.generate_scene(state)


## half คือครึ่งความกว้างของแปลง หนึ่งช่องกว้าง 2 หน่วย
func _check(scene: Node3D, half: float, cells: int) -> void:
	var triangles := 0
	var highest := 0.0
	var boxes: Dictionary[String, AABB] = {}
	for node: Node3D in scene.get_children():
		if not node.basis.is_equal_approx(Basis.IDENTITY):
			_bad.append("%s หมุนหรือย่อที่ตัวชิ้น เกมอ่านแค่ตำแหน่ง ให้ใช้ put() หรือ finish()" % node.name)
		if not node is MeshInstance3D:
			continue
		var mesh := (node as MeshInstance3D).mesh
		var low := INF
		var blocks := false
		var box := AABB()
		var is_first := true
		var flat := node.name.begins_with("fence") or node.name.begins_with("ground")
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			triangles += (order.size() if not order.is_empty() else points.size()) / 3
			for point in points:
				var at := point + node.position
				low = minf(low, at.y)
				box = AABB(at, Vector3.ZERO) if is_first else box.expand(at)
				is_first = false
				blocks = blocks or absf(at.x) < 0.5 and at.z > half - 1.2 and at.y > 0.08 and at.y < PERSON
		highest = maxf(highest, box.end.y)
		if box.position.x < -half or box.end.x > half or box.position.z < -half or box.end.z > half:
			_bad.append("%s ล้นแปลง (x %.2f ถึง %.2f, หน้าไปหลัง %.2f ถึง %.2f ต้องอยู่ใน ±%.0f)" % [node.name, box.position.x, box.end.x, -box.end.z, -box.position.z, half])
		if low > 0.04:
			_bad.append("%s ลอยเหนือพื้น %.2f" % [node.name, low])
		if blocks:
			_bad.append("%s ขวางทางเข้ากลางด้านหน้า" % node.name)
		if not flat:
			if node.position.y > -0.5:
				_look.append("%s จุดกลางไม่ได้จม สีใกล้พื้นจะติดเขียว ใช้ put() หรือ finish()" % node.name)
			if low > -0.04 and box.size.y > 1.2:
				_look.append("%s ไม่มีส่วนจมดิน บนเนินอาจเห็นช่องใต้ของ" % node.name)
			boxes[String(node.name)] = box
	var names := boxes.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var shared: Vector3 = boxes[names[i]].intersection(boxes[names[j]]).size
			var smaller := minf(boxes[names[i]].size.x * boxes[names[i]].size.z, boxes[names[j]].size.x * boxes[names[j]].size.z)
			if shared.x * shared.z > smaller * 0.3:
				_look.append("%s กับ %s อาจทับกัน" % [names[i], names[j]])
	print("สามเหลี่ยม %d จากไม่เกิน %d  สูงสุด %.2f  ชิ้น %d" % [triangles, MOST.get(cells, 35000), highest, scene.get_child_count()])
	if triangles > MOST.get(cells, 35000):
		_bad.append("สามเหลี่ยมมากเกินไป")
	scene.free()


## ทุกแปลงในภาพ: ไฟล์ จำนวนช่อง มุมหมุน ตำแหน่ง
func _take(path: String, size: Vector2i, wide: float, plots: Array, has_person := false) -> void:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var light := Daylight.new()
	view.add_child(light)
	light.set_hour(11.0)
	light.air.fog_enabled = false
	light.air.background_color = HomePictures.TURF
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.rotation_degrees = Vector3(-38, 0, 0)
	camera.size = wide
	view.add_child(camera)
	camera.position = Vector3(0, 0.5, 0) + camera.basis.z * 60.0
	for i in plots.size():
		var plot: Array = plots[i]
		var scene := _open(plot[0])
		var is_home := has_person and i == 0
		for body: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			body.material_override = BuildingModels.painted_material(HomesteadModel.ROOF if is_home else _roof, HomesteadModel.SHUTTER)
		_box(scene, Vector3(plot[1] * 2, 0.2, plot[1] * 2), Vector3(0, -0.1, 0), DIRT)
		if has_person and not is_home:
			_box(scene, Vector3(0.3, PERSON, 0.3), Vector3(0, PERSON / 2, plot[1] - 0.5), Color("c8503c"))
		scene.rotation_degrees.y = plot[2]
		scene.position = Vector3(plot[3].x, 0, plot[3].y)
		view.add_child(scene)
	for i in 3:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await process_frame
	view.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	view.free()


func _box(holder: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	body.mesh = box
	body.position = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	body.material_override = paint
	holder.add_child(body)
