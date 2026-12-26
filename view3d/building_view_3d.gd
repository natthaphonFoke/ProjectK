class_name BuildingView3D
extends Node3D
## อาคารหนึ่งหลัง: โมเดล ป้ายเตือน แปลงข้าว และตะเกียงตอนกลางคืน

const ROWS := 11
const SOIL := preload("res://assets/ground/soil.jpg")
const COTTAGE_NAMES: Array[String] = ["บ้านหิน", "บ้านป่า", "บ้านริมท่า", "บ้านกรอบไม้", "บ้านใต้ถุน", "บ้านปูนเก่า"]
const BLOCK_NAME := "บ้านใหญ่"
const GREEN := Color(0.42, 0.62, 0.34)
const GOLD := Color(1.0, 0.86, 0.52)
const LAMP_COLOR := Color("ffb35c")

static var _unused_overlay: StandardMaterial3D

var building: Building
var lamp := OmniLight3D.new()
var _model: Node3D
## สิ่งที่โมเดลปัจจุบันแสดงอยู่ เปลี่ยนเมื่อบ้านรวมหรือแยก
var _shown := Rect2i()
var _label := Label3D.new()
var _crops: MultiMeshInstance3D
var _drawn_ready := -1


static func title_of(target: Building) -> String:
	if target.type != BuildingTypes.COTTAGE:
		return BuildingTypes.NAMES[target.type]
	return BLOCK_NAME if target.is_merged() else COTTAGE_NAMES[target.variant]


func _init(target: Building) -> void:
	building = target
	_label.text = "ไม่ติดถนน"
	_label.modulate = Color("ffd24a")
	_label.outline_size = 14
	_label.font_size = 40
	_label.fixed_size = true
	_label.pixel_size = 0.00042
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	add_child(_label)
	lamp.light_color = LAMP_COLOR
	lamp.light_energy = 0.0
	lamp.visible = false
	lamp.omni_range = 5.0
	add_child(lamp)


func refresh() -> void:
	# บ้านใหญ่แสดงครั้งเดียวจากหลังที่เป็นตัวแทน
	visible = not building.is_merged() or building.is_block_anchor()
	var rect := building.block if building.is_merged() else building.footprint()
	position = Grid3D.rect_center(rect)
	if _model == null or _shown != rect:
		if _model:
			_model.queue_free()
		_shown = rect
		_model = BuildingModels.create(building)
		add_child(_model)
		if building.type == BuildingTypes.FARM:
			_plant_field()
	_model.rotation.y = building.facing * PI / 2.0
	for mesh: MeshInstance3D in BuildingModels.meshes(_model):
		mesh.material_overlay = null if building.connected else _overlay()
	_label.visible = not building.connected
	var half := rect.size.x * Grid3D.CELL / 2.0
	_label.position = Vector3(0, half * 1.5 + 0.8, 0)
	lamp.position = Basis(Vector3.UP, _model.rotation.y) * Vector3(0.2, 1.7, half + 0.5)


## ควันจากปล่องไฟ on คือมีคนก่อไฟอยู่
func set_smoking(on: bool) -> void:
	for smoke: CPUParticles3D in BuildingModels.smokes(_model):
		smoke.emitting = on and visible


## โผล่ขึ้นจากพื้นตอนสร้าง
func rise() -> void:
	_model.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(_model, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if _crops and int(building.ready) != _drawn_ready:
		_drawn_ready = int(building.ready)
		_grow()


## ดินแปลงไร่และข้าวเป็นแถว เว้นมุมที่เป็นโรงนา
func _plant_field() -> void:
	var side := building.size * Grid3D.CELL
	var soil := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(side, side) * 0.98
	var earth := StandardMaterial3D.new()
	earth.albedo_texture = SOIL
	# ร่องดินในภาพมี 12 แถว ปรับให้ตรงกับแถวข้าว
	earth.uv1_scale = Vector3.ONE * 0.956
	earth.uv1_offset = Vector3(0.0637, 0, 0)
	earth.roughness = 1.0
	plane.material = earth
	soil.mesh = plane
	soil.position.y = 0.025
	soil.rotation.y = PI / 2.0
	soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_model.add_child(soil)
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = building.id
	var edge := -side / 2.0 + BuildingModels.FARM_BARN_SIZE + 0.35
	for row in ROWS:
		for i in ROWS * 2:
			var at := Vector3((i + 0.5) / (ROWS * 2.0) - 0.5, 0, (row + 0.5) / ROWS - 0.5) * side * 0.94
			if at.x < edge and at.z < edge:
				continue
			at += Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05))
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))
			colors.append(Color.WHITE)
	_crops = NatureView.scatter(_model, &"wheat", spots, colors)
	_drawn_ready = -1


## ข้าวสูงขึ้นและเหลืองขึ้นตามที่พร้อมเก็บ
func _grow() -> void:
	var growth := clampf(building.ready / Production.MAX_READY, 0.0, 1.0)
	var many := _crops.multimesh
	for i in many.instance_count:
		var place := many.get_instance_transform(i)
		var size := lerpf(0.4, 1.15, growth) * (0.88 + 0.24 * fposmod(i * 0.618, 1.0))
		place.basis = Basis(Vector3.UP, i * 2.4).scaled(Vector3(0.8, size, 0.8))
		many.set_instance_transform(i, place)
		many.set_instance_color(i, GREEN.lerp(GOLD, growth))


static func _overlay() -> StandardMaterial3D:
	if _unused_overlay == null:
		_unused_overlay = StandardMaterial3D.new()
		_unused_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_unused_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_unused_overlay.albedo_color = Color(0.25, 0.25, 0.28, 0.5)
	return _unused_overlay
