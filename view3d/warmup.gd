class_name Warmup
extends Node3D
## เตรียมโมเดลและวัสดุของสิ่งที่ผู้เล่นจะวางหรือรื้อไว้ตั้งแต่ตอนเปิดเมือง กดครั้งแรกจึงไม่ค้างรอการ์ดจอ
## วาดทุกชิ้นย่อเล็กจิ๋วกลางจอไม่กี่เฟรมแล้วซ่อน ยังถือวัสดุไว้ ไม่งั้นการ์ดจอลืมแล้วต้องเตรียมใหม่

const FRAMES := 4
const TINY := 0.002

var _left := FRAMES
var _camera: Camera3D


## overlays คือวัสดุที่ทาทับตัวอย่าง (วางไม่ได้ กำลังจะรื้อ)
func setup(town: Town, camera: Camera3D, overlays: Array[Material]) -> void:
	_camera = camera
	scale = Vector3.ONE * TINY
	for type: StringName in BuildingTypes.PLOTS:
		for variant in HomesteadModel.FILES[type].size():
			var plot := town.plan_building(type, town.world.heart, 0)
			plot.variant = variant
			for is_faint: bool in [false, true]:
				var model := HomesteadModel.create(plot, is_faint)
				add_child(model)
				if variant > 0:
					continue
				for mesh: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
					for overlay in overlays:
						var copy: GeometryInstance3D = mesh.duplicate()
						copy.material_overlay = overlay
						model.add_child(copy)
			if HomesteadModel.BETTER.has(type):
				# ตัวที่ได้หลังอัปเกรด
				plot.tier = 1
				add_child(HomesteadModel.create(plot))
			for tree in HomesteadModel.trees_of(plot):
				Look.scatter(self, tree[0], [Transform3D(tree[2], Vector3.ZERO)] as Array[Transform3D], [tree[3]] as Array[Color], Look.leaf())
	var paints: Array[Material] = [BuildingModels.thing_material(), RoadGhost.material(), Look.turf(), Look.street_steps()]
	paints.append_array(overlays)
	for paint in paints:
		_add_plain(paint)
		_add_many(paint)
	for piece: StringName in [&"s_deck_0", &"s_rail", &"s_sill"]:
		var deck := MeshInstance3D.new()
		deck.mesh = StreetsView.mesh_of(piece)
		deck.material_override = BuildingModels.thing_material()
		add_child(deck)
	var parting := Parting.new()
	add_child(parting)
	parting.show_sample()


func _add_plain(paint: Material) -> void:
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = paint
	add_child(box)


func _add_many(paint: Material) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = DirtTurf.clump()
	many.instance_count = 1
	many.set_instance_transform(0, Transform3D.IDENTITY)
	many.set_instance_color(0, Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	add_child(node)


func _process(_delta: float) -> void:
	# กลางจอ เล็กจนมองไม่เห็น
	global_position = _camera.global_position - _camera.global_basis.z * 12.0
	_left -= 1
	if _left < 0:
		hide()
		set_process(false)
