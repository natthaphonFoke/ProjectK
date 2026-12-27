class_name HomePictures
extends Node
## ภาพของบ้านหลังนั้นจริงๆ ในขั้นที่อยากดู ใช้เทียบก่อนกับหลังยกระดับ ถ่ายทีละหลังแล้วเก็บไว้

const SIZE := Vector2i(560, 480)
const MOST := 40
const TURF := Color("8fb552")
const EARTH := Color("a9794e")
const WATER := Color("5fb3c4")

static var _shared: HomePictures

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _pictures: Dictionary[String, ImageTexture] = {}
var _waiting: Array[Dictionary] = []
var _model: Node3D
var _posed_at := 0


## ภาพของบ้านหลังนี้ถ้าเป็นขั้น tier ครั้งแรกว่างแล้วเติมเองภายในไม่กี่เฟรม
static func of(home: Building, tier: int, site: HomeSite) -> Texture2D:
	return _shared._picture(home, tier, site) if is_instance_valid(_shared) else null


func _init() -> void:
	_shared = self


func _ready() -> void:
	_view.size = SIZE
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -52, 0)
	sun.light_energy = 0.80
	sun.light_color = Color("fff0d6")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Daylight.PAINTED_AMBIENT
	air.environment.ambient_light_energy = 0.78
	_view.add_child(air)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)


func _picture(home: Building, tier: int, site: HomeSite) -> ImageTexture:
	var key := "%d %s %d %d" % [home.id, site.key() if site else str(home.footprint()), tier, home.variant]
	if not _pictures.has(key):
		if _pictures.size() > MOST:
			_pictures.clear()
			_waiting.clear()
		_pictures[key] = ImageTexture.create_from_image(Image.create_empty(SIZE.x, SIZE.y, true, Image.FORMAT_RGBA8))
		_waiting.append({"key": key, "home": home, "tier": tier, "site": site})
	return _pictures[key]


func _process(_delta: float) -> void:
	if _model:
		if Engine.get_frames_drawn() > _posed_at:
			_take()
	elif not _waiting.is_empty():
		_pose(_waiting[0])


## ทุกขั้นของหลังเดียวกันใช้ระยะเดียวกันได้เพราะดูจากกรอบของแต่ละขั้นแล้วเผื่อเท่ากัน
func _pose(wish: Dictionary) -> void:
	_model = BuildingModels.create(wish.home, wish.tier, wish.site)
	_view.add_child(_model)
	_model.add_child(_ground_of(wish.home, wish.site))
	for smoke: CPUParticles3D in BuildingModels.smokes(_model):
		smoke.hide()
	var bounds := AABB()
	for mesh: MeshInstance3D in BuildingModels.meshes(_model):
		var box := mesh.transform * mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	var middle := bounds.get_center()
	_camera.look_at_from_position(middle + Vector3(0.62, 0.66, 1.0).normalized() * 30.0, middle)
	var seen := Vector2.ZERO
	for i in 8:
		var corner := _camera.global_transform.affine_inverse() * bounds.get_endpoint(i)
		seen = seen.max(Vector2(absf(corner.x), absf(corner.y)))
	_camera.size = maxf(seen.y * 2.0, seen.x * 2.0 * SIZE.y / SIZE.x) * 1.04
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_posed_at = Engine.get_frames_drawn()


## บ้านตั้งอยู่บนแผ่นดินหนึ่งแผ่น ฐานหินที่ลึกลงไปใต้ดินจึงไม่ลอยออกมา
static func _ground_of(home: Building, site: HomeSite) -> Node3D:
	var size := Vector2(site.front if site else home.footprint().size) * Grid3D.CELL
	var ground := Node3D.new()
	var is_afloat := site != null and site.is_afloat()
	ground.add_child(_slab(Vector3(size.x + 0.44, 0.14, size.y + 0.44), 0.0, WATER if is_afloat else TURF))
	ground.add_child(_slab(Vector3(size.x + 0.30, 0.86, size.y + 0.30), -0.13, WATER.darkened(0.25) if is_afloat else EARTH))
	return ground


static func _slab(size: Vector3, top: float, color: Color) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	box.material = paint
	var slab := MeshInstance3D.new()
	slab.mesh = box
	slab.position.y = top - size.y / 2.0
	return slab


func _take() -> void:
	var wish: Dictionary = _waiting.pop_front()
	var image := _view.get_texture().get_image()
	if image and not image.is_empty() and _pictures.has(wish.key):
		image.convert(Image.FORMAT_RGBA8)
		var used := image.get_used_rect()
		if used.has_area():
			image = image.get_region(used)
		image.fix_alpha_edges()
		# ย่อลงมาในการ์ดแล้วไม่แตกเป็นเม็ด
		image.generate_mipmaps()
		_pictures[wish.key].set_image(image)
	_model.free()
	_model = null
