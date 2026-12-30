class_name NeedMark
extends Control
## ไอคอนในวงกลมขาวลอยเหนือหลังคา บอกว่าหลังนี้ขาดอะไร ประโยคเต็มอยู่ที่ text ใช้ตอนชี้เมาส์

const ACROSS := 38.0
const TAIL := 8.0
const ALERT := Color("e4483a")

## ภาพของแต่ละเรื่อง เรื่องที่ขาดของใช้ภาพของนั้นแทน
const PICTURES: Dictionary[int, StringName] = {
	Lacks.Kind.NO_ROAD: &"tile_road", Lacks.Kind.HUNGRY: &"bread", Lacks.Kind.FEW_TREES: &"tile_wood", Lacks.Kind.FEW_ROCKS: &"tile_stone", Lacks.Kind.NO_WATER: &"water",
	Lacks.Kind.SMOKY: &"card_smithy", Lacks.Kind.FOUL_WATER: &"water"}
const TEXT: Dictionary[int, String] = {
	Lacks.Kind.UNFINISHED: "กำลังสร้าง %d%%", Lacks.Kind.NO_ROAD: "ยังไม่ติดถนน ลากทางมาถึงหน้าบ้านก่อนจึงใช้ได้",
	Lacks.Kind.HUNGRY: "คนในบ้านนี้หิวจัด ต้องหาอาหารเข้าคลัง", Lacks.Kind.COLD: "ไม้ในคลังไม่พอก่อไฟ คืนนี้บ้านนี้จะหนาว",
	Lacks.Kind.NO_TREAT: "ในคลังขาด%s บ้านนี้จึงยังไม่จ่ายภาษี", Lacks.Kind.FEW_TREES: "ป่ารอบๆ เหลือน้อย ได้ของน้อยลง",
	Lacks.Kind.FEW_ROCKS: "หินรอบๆ เหลือน้อย ได้ของน้อยลง", Lacks.Kind.NOISY: "เสียงดังรบกวน ย้ายโรงงานออกไปหรือปลูกต้นไม้กั้น",
	Lacks.Kind.NO_WATER: "แถวนี้ไม่มีน้ำใช้ ขุดบ่อน้ำใกล้ๆ บ้านให้คนไปตัก",
	Lacks.Kind.SMOKY: "ควันจากโรงงานลอยมาถึงบ้าน ปลูกต้นไม้กั้น หรือย้ายไปใต้ลม", Lacks.Kind.FOUL_WATER: "น้ำที่ตักมีน้ำเสียจากโรงงาน ขุดบ่อใกล้บ้านให้ใช้แทน"}

var text := ""
var _kind := -1
var _goods := -1
var _progress := -1.0
var _picture: Texture2D


func _init() -> void:
	size = Vector2(ACROSS, ACROSS + TAIL)
	pivot_offset = Vector2(ACROSS / 2.0, ACROSS + TAIL)
	# คลิกทะลุไปถึงบ้านข้างใต้
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## progress คือความคืบหน้าของที่กำลังสร้าง
func tell(kind: Lacks.Kind, goods: int, progress: float) -> void:
	if kind == _kind and goods == _goods and absf(progress - _progress) < 0.01:
		return
	_kind = kind
	_goods = goods
	_progress = progress
	_picture = _picture_of(kind, goods)
	text = sentence(kind, goods, progress)
	queue_redraw()


static func sentence(kind: Lacks.Kind, goods: int, progress: float) -> String:
	match kind:
		Lacks.Kind.UNFINISHED:
			return TEXT[kind] % roundi(progress * 100.0)
		Lacks.Kind.NO_TREAT:
			return TEXT[kind] % Goods.NAMES[goods]
	return TEXT[kind]


static func _picture_of(kind: Lacks.Kind, goods: int) -> Texture2D:
	if goods >= 0:
		return Kit.picture(Kit.GOODS[goods])
	if PICTURES.has(kind):
		return Kit.picture(PICTURES[kind])
	return Kit.glyph(&"hammer" if kind == Lacks.Kind.UNFINISHED else &"sound")


## จุดนี้บนจออยู่ในวงกลมไหม
func is_under(point: Vector2) -> bool:
	var middle := position + pivot_offset + (Vector2.ONE * ACROSS / 2.0 - pivot_offset) * scale
	return visible and point.distance_to(middle) < ACROSS / 2.0 * scale.x


func _draw() -> void:
	if _picture == null:
		return
	var middle := Vector2.ONE * ACROSS / 2.0
	var radius := ACROSS / 2.0 - 2.0
	for ring in 3:
		draw_circle(middle + Vector2(0, 1.4), radius + 0.6 + ring * 1.2, Color(0.04, 0.08, 0.12, 0.07), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([middle + Vector2(-6, radius - 2.5), middle + Vector2(6, radius - 2.5), Vector2(middle.x, ACROSS + TAIL - 1.0)]), Kit.PAPER)
	draw_circle(middle, radius, Kit.PAPER, true, -1.0, true)
	var full := _picture.get_size()
	var fit := full * minf(radius * 1.42 / full.x, radius * 1.42 / full.y)
	draw_texture_rect(_picture, Rect2(middle - fit / 2.0, fit), false)
	if _kind == Lacks.Kind.UNFINISHED:
		draw_arc(middle, radius - 1.6, 0.0, TAU, 40, Kit.EDGE, 3.4, true)
		draw_arc(middle, radius - 1.6, -PI / 2.0, -PI / 2.0 + TAU * maxf(_progress, 0.02), 40, Kit.RING, 3.4, true)
		return
	# จุดแดงมุมขวาบนคือเรื่องที่ต้องแก้
	var spot := middle + Vector2(radius * 0.74, -radius * 0.74)
	draw_circle(spot, 7.0, Kit.PAPER, true, -1.0, true)
	draw_circle(spot, 5.6, ALERT, true, -1.0, true)
	draw_line(spot + Vector2(0, -3.0), spot + Vector2(0, 0.6), Color.WHITE, 1.9, true)
	draw_circle(spot + Vector2(0, 3.0), 1.1, Color.WHITE, true, -1.0, true)
