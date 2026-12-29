class_name TownPictures
extends Node
## ภาพเมืองเพื่อนบ้าน จัดฉากจากบ้านตามวัฒนธรรมของเมืองนั้น ถ่ายครั้งเดียวต่อฤดูแล้วเก็บไว้

const SIZE := Vector2i(840, 500)
const TURF := Color("6f9a4a")
const EARTH := Color("a9794e")
const SNOWY := Color("d6d6d8")
## ชื่อโมเดลของแต่ละวัฒนธรรม
const STYLES: Array[String] = ["stone", "timber", "snow"]
## บ้านรอบคฤหาสน์: ตำแหน่ง x z และมุมหันเป็นองศา
const HOMES: Array[Vector3] = [Vector3(-8.4, 0.2, 24), Vector3(-5.0, 5.9, 6), Vector3(6.0, 5.0, -14), Vector3(9.2, -0.6, -30), Vector3(-11.6, 4.8, 38), Vector3(11.4, 4.2, -40)]
const TREES: Array[Vector3] = [Vector3(-12.2, -3.0, 1.1), Vector3(-7.2, -5.6, 1.3), Vector3(6.8, -6.2, 1.25), Vector3(12.8, -3.4, 0.9),
	Vector3(-0.9, 8.8, 0.6), Vector3(2.7, 8.0, 0.45), Vector3(-14.4, 1.6, 0.9), Vector3(14.6, 1.8, 0.95), Vector3(0.6, -6.6, 1.35)]
## ต้นไม้ประจำวัฒนธรรมและสีใบ
const LEAVES: Array[Array] = [[&"p_round", Color("93bd62")], [&"p_spire", Color("588c8f")], [&"p_spire", Color("70a996")]]
const LAND := Vector2(35.0, 23.0)

static var _shared: TownPictures

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _pictures: Dictionary[int, ImageTexture] = {}
var _waiting: Array[int] = []
var _scene: Node3D
var _posed_at := 0


## ครั้งแรกว่างแล้วเติมเองภายในไม่กี่เฟรม
static func of(place: Region.Place) -> Texture2D:
	return _shared._picture(place) if is_instance_valid(_shared) else null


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
	sun.rotation_degrees = Vector3(-40, 40, 0)
	sun.light_energy = 0.46
	sun.light_color = Color("fff0d6")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Daylight.PAINTED_AMBIENT
	air.environment.ambient_light_energy = 0.62
	_view.add_child(air)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 22.5
	_view.add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 28.6, 40), Vector3(0, 4.2, 0.6))


func _picture(place: Region.Place) -> ImageTexture:
	var key := place * 2 + int(_is_snowy(place))
	if not _pictures.has(key):
		_pictures[key] = ImageTexture.create_from_image(Image.create_empty(SIZE.x, SIZE.y, true, Image.FORMAT_RGBA8))
		_waiting.append(key)
	return _pictures[key]


static func _is_snowy(place: Region.Place) -> bool:
	return Region.CULTURES[place] == Region.Culture.SNOW or Look.season.w > 0.5


func _process(_delta: float) -> void:
	if _scene:
		if Engine.get_frames_drawn() > _posed_at:
			_take()
	elif not _waiting.is_empty():
		_pose(_waiting[0] / 2 as Region.Place)


func _pose(place: Region.Place) -> void:
	_scene = Node3D.new()
	_view.add_child(_scene)
	var culture := Region.CULTURES[place]
	var turf := SNOWY if _is_snowy(place) else TURF
	_scene.add_child(_island(LAND, 0.3, 0.0, turf))
	_scene.add_child(_island(LAND - Vector2.ONE * 0.3, 1.3, -0.28, EARTH))
	# เมืองใหญ่ที่สุดมีปราสาท เมืองอื่นมีคฤหาสน์
	var middle := BuildingModels.stand(&"h_castle" if place == Region.CAPITAL else StringName("rival_%s_manor" % STYLES[culture]))
	middle.position.z = -1.4
	_scene.add_child(middle)
	for at in HOMES:
		var home := BuildingModels.stand(StringName("rival_%s_house" % STYLES[culture]))
		home.position = Vector3(at.x, 0, at.y)
		home.rotation_degrees.y = at.z
		_scene.add_child(home)
	var spots: Array[Transform3D] = []
	var colors: Array[Color] = []
	for tree in TREES:
		spots.append(Transform3D(Basis(Vector3.UP, tree.x).scaled(Vector3.ONE * tree.z), Vector3(tree.x, 0, tree.y)))
		colors.append((LEAVES[culture][1] as Color).lerp(SNOWY, 0.55) if _is_snowy(place) else LEAVES[culture][1])
	Look.scatter(_scene, LEAVES[culture][0], spots, colors, Look.leaf())
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_posed_at = Engine.get_frames_drawn()


func _take() -> void:
	var key: int = _waiting.pop_front()
	var image := _view.get_texture().get_image()
	if image and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_pictures[key].set_image(image)
	_scene.free()
	_scene = null


## แผ่นดินรูปวงรี
static func _island(size: Vector2, depth: float, top: float, color: Color) -> MeshInstance3D:
	var disc := CylinderMesh.new()
	disc.top_radius = 0.5
	disc.bottom_radius = 0.5
	disc.height = depth
	disc.radial_segments = 64
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	disc.material = paint
	var land := MeshInstance3D.new()
	land.mesh = disc
	land.scale = Vector3(size.x, 1.0, size.y)
	land.position.y = top - depth / 2.0
	return land
