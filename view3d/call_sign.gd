class_name CallSign
extends Sprite3D
## สัญลักษณ์เหนือหัวแทนคำว่าช่วยด้วย: ดาบไขว้พื้นแดงกะพริบตอนถูกทำร้าย กากบาทแดงตอนล้มรอคนมาช่วย ขนาดเท่าเดิมทุกระยะ

const ATTACKED := preload("res://assets/icons/attacked.svg")
const WOUNDED := preload("res://assets/icons/wounded.svg")
const HEIGHT := 1.3
## ถูกตีครั้งหนึ่งขึ้นนานเท่านี้
const SECONDS := 2.2

var _left := 0.0


func _init() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	fixed_size = true
	pixel_size = 0.00036
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# ปลายหางของลูกโป่งชี้ที่หัว และอยู่หน้าแถบเลือดเสมอ
	offset = Vector2(0.0, 58.0)
	render_priority = 12
	hide()


func be_hit() -> void:
	_left = SECONDS


## คนที่กำลังสู้อยู่มีแถบเลือดบอกแล้ว ขึ้นดาบเฉพาะคนที่ไม่ได้สู้หรือเจ็บหนัก
func show_for(who: Villager) -> void:
	_left = maxf(_left - get_process_delta_time(), 0.0)
	var is_down := who.task == Villager.Task.DOWN and who.partner == 0
	visible = is_down or _left > 0.0 and who.task != Villager.Task.DOWN and (who.task != Villager.Task.FIGHT or who.health < Battle.FIT)
	if not visible:
		return
	texture = WOUNDED if is_down else ATTACKED
	var beat := sin(Time.get_ticks_msec() * (0.006 if is_down else 0.016))
	position.y = HEIGHT + 0.05 * beat
	scale = Vector3.ONE * (1.0 if is_down else 1.0 + 0.12 * beat)
