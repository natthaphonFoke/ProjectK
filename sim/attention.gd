class_name Attention
extends RefCounted
## เวลาที่เรื่องต่างๆ รอคำตอบ: หยุดเดินตอนผู้เล่นเปิดใบอ่าน เดินครึ่งเดียวตอนย่อหรือลากไปวางไว้
## เปิดใช้ในเกมจริงแล้วทุกเรื่องรอนานขึ้นด้วย เพราะผู้เล่นเห็นเป็นวงเล็กก่อน ไม่เซฟ หน้าจอตั้งใหม่ทุกครั้ง

enum Topic { COUNSEL, URGENT, PROPOSAL, STORY, GUEST, DUEL, TRADE }

## วินาทีเกมที่รอเมื่อเปิดใช้
const WAITS: Dictionary[Topic, float] = {
	Topic.COUNSEL: 240.0, Topic.URGENT: 120.0, Topic.PROPOSAL: 120.0, Topic.STORY: 240.0, Topic.GUEST: 150.0, Topic.DUEL: 240.0, Topic.TRADE: 0.0}
const READING := 0.0
const ASIDE := 0.5

var enabled := false
var _paces: Dictionary[int, float] = {}


func set_pace(topic: Topic, pace: float) -> void:
	_paces[topic] = pace


## เวลาของเรื่องนี้เดินเร็วแค่ไหน usual คือวินาทีที่รอตามปกติ
func pace(topic: Topic, usual := 0.0) -> float:
	var now: float = _paces.get(topic, 1.0)
	return now * usual / WAITS[topic] if enabled and WAITS[topic] > usual and usual > 0.0 else now
