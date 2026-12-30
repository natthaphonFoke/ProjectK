class_name Emote
extends Sprite3D
## รูปเล็กที่ลอยขึ้นเหนือหัวเมื่อมีเรื่องสุข เศร้า ภูมิใจ หรือโกรธ แล้วหายไปเอง

const HEART := preload("res://assets/icons/heart.svg")
const TEAR := preload("res://assets/icons/tear.svg")
const STAR := preload("res://assets/icons/star.svg")
const ANGER := preload("res://assets/icons/anger.svg")
const ANGRY: Array[Memories.Kind] = [Memories.Kind.FED_IDLER, Memories.Kind.QUARREL, Memories.Kind.UNFAIR]
const PROUD: Array[Memories.Kind] = [Memories.Kind.MASTERED, Memories.Kind.NEW_HOME, Memories.Kind.KEPT_WATCH,
	Memories.Kind.FELLED, Memories.Kind.SAVED_LIFE, Memories.Kind.WON,
	Memories.Kind.BECAME_HERO, Memories.Kind.PROUD_OF, Memories.Kind.STARGAZED, Memories.Kind.CHAMPION, Memories.Kind.DISCOVERED,
	Memories.Kind.RANKED, Memories.Kind.DUEL_WON]
## เรื่องระหว่างสู้มีแถบเลือดบอกอยู่แล้ว
const SILENT: Array[Memories.Kind] = [Memories.Kind.FOUGHT, Memories.Kind.WOUNDED, Memories.Kind.FELL, Memories.Kind.SIPPED]
const SECONDS := 2.6
const HEAD := 0.98
const RISE := 0.45


func _init(kind: Memories.Kind) -> void:
	texture = STAR if kind in PROUD else ANGER if kind in ANGRY else (HEART if Memories.EFFECT[kind] > 0.0 else TEAR)
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size = 0.0036
	position.y = HEAD
	modulate.a = 0.0


func _ready() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(self, "position:y", HEAD + RISE, SECONDS).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "modulate:a", 1.0, 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.7).set_delay(SECONDS - 0.7)
	tween.chain().tween_callback(queue_free)
