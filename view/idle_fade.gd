class_name IdleFade
extends Node
## นั่งชมเมืองเฉยๆ สักพัก ปุ่มทั้งหมดค่อยๆ จางหายจนเหลือแต่ภาพ ขยับเมาส์หรือกดปุ่มแล้วกลับมาทันที

const FADE_SECONDS := 1.2

## ไม่ขยับกี่วินาทีจึงจาง สคริปต์ถ่ายภาพตั้งเป็น INF
static var wait := 12.0
var is_on := true
var _parts: Array[Control] = []
var _is_allowed: Callable
var _idle := 0.0
var _shown := 1.0


func _init(parts: Array[Control], is_allowed: Callable) -> void:
	_parts = parts
	_is_allowed = is_allowed
	is_on = Settings.read("view", "fade_idle", true)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey:
		_idle = 0.0


func _process(delta: float) -> void:
	_idle = _idle + delta if is_on and _is_allowed.call() else 0.0
	var want := 0.0 if _idle > wait else 1.0
	if _shown == want:
		return
	_shown = want if want > 0.0 else move_toward(_shown, 0.0, delta / FADE_SECONDS)
	for part in _parts:
		part.modulate.a = _shown
