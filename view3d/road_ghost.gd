class_name RoadGhost
extends Node3D
## ทางไม้และสะพานที่ยังไม่ได้วาง เห็นเป็นไม้จริงแบบโปร่ง ทางดินกับทางหินวาดบนพื้น (GroundView.show_plan)

const FAINT := 0.62

static var _material: ShaderMaterial

var _town: Town


func _init(town: Town) -> void:
	_town = town


## ไม้แบบเดียวกับของจริง (BuildingModels.thing_material) แต่มองทะลุได้
static func material() -> ShaderMaterial:
	if _material == null:
		_material = BuildingModels.thing_material().duplicate()
		var shader := Shader.new()
		# โค้ดที่ไม่ได้มาจากไฟล์หา #include ใกล้ตัวไม่เจอ ต้องบอกที่อยู่เต็ม
		var folder := _material.shader.resource_path.get_base_dir()
		shader.code = _material.shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define FAINT %.2f" % FAINT).replace("#include \"", "#include \"" + folder + "/")
		_material.shader = shader
	return _material


## ทั้งหมดของแผนใหม่ shape คือแนวทางของเมืองรวมกับแผน
func show_plan(plan: Dictionary[Vector2i, int], shape: RoadShape) -> void:
	for child in get_children():
		child.queue_free()
	var boards: Dictionary[Vector2i, bool] = {}
	for cell in plan:
		if _town.is_water(cell):
			_deck(cell, shape)
		elif Streets.look_of(plan[cell] as Streets.Way) == Streets.Way.BOARDS:
			boards[cell] = true
	if not boards.is_empty():
		for piece in Boardwalk.pieces_of(boards, shape, shape.has):
			var mesh := Boardwalk.build(piece)
			if mesh:
				_add(mesh, Transform3D.IDENTITY)


func _deck(cell: Vector2i, shape: RoadShape) -> void:
	var is_across := shape.has(cell + Vector2i.LEFT) or shape.has(cell + Vector2i.RIGHT)
	var turn := PI / 2.0 if is_across and not (shape.has(cell + Vector2i.UP) and shape.has(cell + Vector2i.DOWN)) else 0.0
	_add(StreetsView.mesh_of(&"s_deck_0"), Transform3D(Basis(Vector3.UP, turn), Grid3D.to_water(cell) + Vector3.UP * (StreetsView.SINK - GroundView.WATER_HEIGHT)))


func _add(mesh: Mesh, place: Transform3D) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.transform = place
	part.material_override = material()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	WaterMirror.hide_from(part)
	add_child(part)
