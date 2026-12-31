class_name Portraits
extends Node
## ภาพหน้าของแต่ละคนวาดแบบ 2D ซ้อนจากชิ้นใน assets/ui/portraits ตามผม หมวก ชุด และสีจริงของคนนั้น (VillagerView3D.Outfit)
## วาดทีละคนต่อเฟรมแล้วเก็บไว้ หน้าต่างจึงไม่ต้องซ้อนชิ้นเองทุกเฟรม ชิ้นวาดด้วย tools/ui/portraits.py

const SIZE := 256
const FOE_ART: Dictionary[int, StringName] = {Foe.Kind.WOLF: &"foe_wolf", Foe.Kind.GOBLIN: &"foe_goblin", Foe.Kind.OGRE: &"foe_ogre"}
## สีหน้าของคนผมสั้นและผมทรงอื่น เลือกตามหมายเลขคน
const LOOKS_SHORT: Array[StringName] = [&"look_calm", &"look_stern", &"look_wry"]
const LOOKS_LONG: Array[StringName] = [&"look_soft", &"look_calm", &"look_soft", &"look_wry"]
const COWL_DARK := 0.78

static var _shared: Portraits
## ชิ้นที่เคยใช้ ต้องถือไว้ ถ้าปล่อยหลังสั่งวาด ภาพจะหายก่อนการ์ดจอได้วาดแล้วเหลือแต่สีทึบ
static var _art: Dictionary[StringName, Texture2D] = {}

var _view := SubViewport.new()
var _easel := Node2D.new()
var _pictures: Dictionary[int, ImageTexture] = {}
## หน้าตาที่วาดไว้ล่าสุดของแต่ละคน เปลี่ยนเมื่อเป็นฮีโร่ เปลี่ยนอาชีพ หรือได้เสื้อขนสัตว์
var _looks: Dictionary[int, int] = {}
## Villager หรือ Foe ที่รอวาด
var _waiting: Array[RefCounted] = []
var _is_posed := false
## ชิ้นของภาพที่กำลังวาด แต่ละชิ้นคือชื่อกับสีที่ย้อม
var _parts: Array[Array] = []
var _is_turned := false
## จำนวนเฟรมที่วาดไปแล้วตอนวางชิ้น ภาพใช้ได้หลังวาดจริงแล้วเท่านั้น
var _posed_at := 0


## ภาพของคนนี้ ครั้งแรกเป็นภาพว่างแล้วเติมเองภายในไม่กี่เฟรม
static func of(villager: Villager) -> Texture2D:
	return _shared._picture(villager) if is_instance_valid(_shared) else null


## ภาพของผู้บุกรุกชนิดนี้
static func of_foe(kind: Foe.Kind) -> Texture2D:
	return _shared._foe_picture(kind) if is_instance_valid(_shared) else null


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
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_view.add_child(_easel)
	_easel.draw.connect(_paint)


func _picture(villager: Villager) -> ImageTexture:
	var look := (villager.hero * 100 + villager.best_skill()) * 2 + int(villager.has_coat)
	if not _pictures.has(villager.id):
		_pictures[villager.id] = _blank()
		_looks[villager.id] = -9999
	if _looks[villager.id] != look:
		_looks[villager.id] = look
		if villager not in _waiting:
			_waiting.append(villager)
	return _pictures[villager.id]


## เก็บด้วยเลขติดลบ จึงไม่ชนกับหมายเลขคน
func _foe_picture(kind: Foe.Kind) -> ImageTexture:
	var key := -1 - kind
	if not _pictures.has(key):
		_pictures[key] = _blank()
		var enemy := Foe.new()
		enemy.id = key
		enemy.kind = kind
		_waiting.append(enemy)
	return _pictures[key]


static func _blank() -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_empty(SIZE, SIZE, true, Image.FORMAT_RGBA8))


func _process(_delta: float) -> void:
	if _is_posed:
		if Engine.get_frames_drawn() > _posed_at:
			_take()
	elif not _waiting.is_empty():
		_pose(_waiting[0])


func _pose(subject: RefCounted) -> void:
	_parts = foe_parts(subject.kind) if subject is Foe else parts_of(subject)
	# หันคนละทาง รายชื่อยาวๆ จึงไม่เหมือนรูปติดบัตร
	_is_turned = subject is Villager and (subject as Villager).id % 2 == 1
	_easel.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_posed_at = Engine.get_frames_drawn()
	_is_posed = true


func _paint() -> void:
	if _is_turned:
		_easel.draw_set_transform(Vector2(SIZE, 0), 0.0, Vector2(-1, 1))
	for piece in _parts:
		_easel.draw_texture(part(piece[0]), Vector2.ZERO, piece[1])


static func part(name: StringName) -> Texture2D:
	if not _art.has(name):
		_art[name] = load("res://assets/ui/portraits/%s.svg" % name)
	return _art[name]


## ชิ้นของคนนี้จากหลังไปหน้า
static func parts_of(villager: Villager) -> Array[Array]:
	var outfit := VillagerView3D.Outfit.new(villager, maxi(villager.best_skill(), 0))
	var worn := outfit.worn
	var hair := outfit.hair_color
	var is_covered := &"cowl" in worn or &"helm" in worn
	var parts: Array[Array] = []
	if &"cape" in worn:
		parts.append([&"cape", outfit.felt])
	if &"quiver" in worn:
		parts.append([&"quiver", Color.WHITE])
	if &"cowl" in worn:
		parts.append([&"cowl_back", outfit.felt])
	elif not is_covered and outfit.hair in [&"hair_long", &"hair_bun"]:
		parts.append([&"back_long" if outfit.hair == &"hair_long" else &"back_bun", hair])
	parts.append([&"face_broad" if &"beard" in worn or villager.id % 3 == 1 and outfit.hair == &"hair_short" else &"face_slim", outfit.skin])
	parts.append([&"breastplate", Color.WHITE] if &"breastplate" in worn else [&"robe" if &"robe" in worn else &"tunic", outfit.cloth])
	if &"apron" in worn:
		parts.append([&"apron", Color.WHITE])
	if &"pauldrons" in worn:
		parts.append([&"pauldrons", Color.WHITE])
	if &"scarf" in worn:
		parts.append([&"fur" if villager.has_coat else &"scarf", outfit.scarf])
	if &"cape" in worn and &"cowl" not in worn:
		parts.append([&"clasp", Color.WHITE])
	if &"beard" in worn:
		parts.append([&"beard", hair])
	var looks := LOOKS_SHORT if outfit.hair == &"hair_short" else LOOKS_LONG
	parts.append([looks[villager.id / 2 % looks.size()], Color.WHITE])
	if not is_covered:
		# เปียใช้ผมหน้าของผมสั้น แล้วเพิ่มเปียสองข้าง
		parts.append([&"hair_short" if outfit.hair == &"hair_braids" else outfit.hair, hair])
		if outfit.hair == &"hair_braids":
			parts.append([&"front_braids", hair])
	for hat: StringName in [&"hat_straw", &"hat_knit", &"hat_hunter", &"hat_miner", &"hat_wizard", &"cowl", &"helm", &"circlet"]:
		if hat in worn:
			parts.append([hat, outfit.felt if hat in [&"hat_knit", &"hat_wizard", &"cowl"] else Color.WHITE])
	return parts


static func foe_parts(kind: Foe.Kind) -> Array[Array]:
	if kind in FOE_ART:
		return [[FOE_ART[kind], Color.WHITE]]
	var hood := FoeView3D.HOODS[kind % FoeView3D.HOODS.size()]
	return [[&"cowl_back", hood.darkened(1.0 - COWL_DARK)], [&"face_broad", VillagerView3D.SKINS[kind]], [&"tunic", FoeView3D.HOODS[(kind + 1) % FoeView3D.HOODS.size()]],
		[&"look_stern", Color.WHITE], [&"mask", Color.WHITE], [&"scar" if kind == Foe.Kind.BANDIT else &"eyepatch", Color.WHITE], [&"hood", hood]]


func _take() -> void:
	var subject: RefCounted = _waiting.pop_front()
	_is_posed = false
	var image := _view.get_texture().get_image()
	if image and not image.is_empty():
		image.convert(Image.FORMAT_RGBA8)
		image.fix_alpha_edges()
		# ภาพย่อหลายขนาด หน้าคนในรายชื่อเล็กๆ จึงเรียบไม่เป็นเม็ด
		image.generate_mipmaps()
		_pictures[subject.id].update(image)
