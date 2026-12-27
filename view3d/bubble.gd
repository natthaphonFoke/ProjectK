class_name Bubble
extends Sprite3D
## ลูกโป่งคำพูดเป็นรูปเหนือหัวคนที่กำลังคุยกัน บอกว่าคุยเรื่องอะไรโดยไม่ต้องอ่าน

const FLOWER := preload("res://assets/icons/talk/flower.svg")
const BOOK := preload("res://assets/icons/talk/book.svg")
const SOUP := preload("res://assets/icons/talk/soup.svg")
const STATUE := preload("res://assets/icons/talk/statue.svg")
const TRAVEL := preload("res://assets/icons/talk/travel.svg")
const TEA := preload("res://assets/icons/talk/tea.svg")
const STAR := preload("res://assets/icons/talk/star.svg")
const HOME := preload("res://assets/icons/talk/home.svg")
## เรื่องที่คุยกันรอบกองไฟ ที่โรงเตี๊ยม และตอนไปดูรูปปั้น
const FIRESIDE: Array[Texture2D] = [SOUP, HOME, FLOWER, TEA, BOOK]
const TAVERN: Array[Texture2D] = [TRAVEL, SOUP, STAR, HOME]
const SIGHTS: Array[Texture2D] = [STATUE, FLOWER, BOOK]
const ROAD: Array[Texture2D] = [TRAVEL, FLOWER, TEA]
const SECONDS := 3.4
const HEAD := 1.72
## ไกลกว่านี้เล็กจนดูไม่ออก
const SEEN := 60.0


func _init(picture: Texture2D, height := HEAD) -> void:
	texture = picture
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size = 0.0050
	position.y = height
	scale = Vector3.ONE * 0.01
	visibility_range_end = SEEN
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(SECONDS - 0.6)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## คนเดิมเปลี่ยนเรื่องไปเรื่อยๆ แต่ไม่พูดเรื่องเดิมซ้ำทันที
static func pick(from: Array[Texture2D], who: int, turn: int) -> Texture2D:
	return from[(who + turn) % from.size()]
