class_name Portraits
extends Node
## ภาพหน้าของแต่ละคนถ่ายจากโมเดลจริง ถ่ายทีละคนต่อเฟรมแล้วเก็บไว้ใช้ซ้ำ

const SIZE := 160
## ความสูงของภาพ เห็นหัวถึงอก
const VIEW := 0.62

static var _shared: Portraits

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _pictures: Dictionary[int, ImageTexture] = {}
## หน้าตาที่ถ่ายไว้ล่าสุดของแต่ละคน เปลี่ยนเมื่อเป็นฮีโร่หรือเปลี่ยนอาชีพ
var _looks: Dictionary[int, int] = {}
var _waiting: Array[Villager] = []
var _model: Node3D
## จำนวนเฟรมที่วาดไปแล้วตอนตั้งท่า ภาพใช้ได้หลังวาดจริงแล้วเท่านั้น เช่นหน้าต่างที่ย่ออยู่ไม่วาดอะไร
var _posed_at := 0


## ภาพของคนนี้ ครั้งแรกเป็นภาพว่างแล้วเติมเองภายในไม่กี่เฟรม
static func of(villager: Villager) -> Texture2D:
	return _shared._picture(villager) if is_instance_valid(_shared) else null


## โมเดลยืนเฉยๆ แต่งตัวตามคนนั้น
static func stand(villager: Villager) -> Node3D:
	var skill := maxi(villager.best_skill(), 0)
	var model: Node3D = VillagerView3D.LITTLE.instantiate() if Look.painted else VillagerView3D.MODELS[skill].instantiate()
	for tool in VillagerView3D.TOOLS:
		var thing := model.find_child(tool) as Node3D
		if thing:
			thing.visible = false
	if Look.painted:
		VillagerView3D.dress(model, villager, skill)
		(model.find_child("bandage") as Node3D).visible = false
	var player: AnimationPlayer = model.find_child("AnimationPlayer")
	if player.has_animation(&"idle"):
		player.play(&"idle")
		player.seek(0.3, true)
		player.pause()
	return model


func _init() -> void:
	_shared = self


func _ready() -> void:
	_view.size = Vector2i(SIZE, SIZE)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32, -34, 0)
	# แดดใน painted/sunlight.gdshaderinc แรงเต็มที่ด้านที่หันหาไฟ ไม่ใช่ครึ่งเดียวแบบเดิม
	sun.light_energy = 0.5
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("f2ead8")
	air.environment.ambient_light_energy = 0.6
	_view.add_child(air)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)


func _picture(villager: Villager) -> ImageTexture:
	var look := villager.hero * 100 + villager.best_skill()
	if not _pictures.has(villager.id):
		var blank := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
		_pictures[villager.id] = ImageTexture.create_from_image(blank)
		_looks[villager.id] = -999
	if _looks[villager.id] != look:
		_looks[villager.id] = look
		if villager not in _waiting:
			_waiting.append(villager)
	return _pictures[villager.id]


func _process(_delta: float) -> void:
	if _model:
		if Engine.get_frames_drawn() > _posed_at:
			_take()
	elif not _waiting.is_empty():
		_pose(_waiting[0])


func _pose(villager: Villager) -> void:
	_model = stand(villager)
	_model.rotation.y = 0.34
	_view.add_child(_model)
	var head := _head_height()
	var middle := Vector3(0, head - 0.20, 0)
	_camera.size = VIEW
	_camera.look_at_from_position(middle + Vector3(0, 0.35, 4.0), middle)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_posed_at = Engine.get_frames_drawn()


func _head_height() -> float:
	var skeleton: Skeleton3D = _model.find_child("Skeleton3D")
	return skeleton.get_bone_global_rest(skeleton.find_bone("head")).origin.y + 0.28


func _take() -> void:
	var villager: Villager = _waiting.pop_front()
	var image := _view.get_texture().get_image()
	if image and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		_pictures[villager.id].update(image)
	_model.free()
	_model = null
