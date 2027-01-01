class_name WorkClock
extends RefCounted
## นาฬิกาของงานวาดยาวๆ ที่แบ่งทำหลายเฟรม ในวงวนของงานเขียนว่า
## if clock and clock.is_over(): await clock.went_on
## งานที่ไม่มีนาฬิกาทำจนจบในครั้งเดียวเหมือนฟังก์ชันธรรมดา

signal went_on

var _until := 0


func is_over() -> bool:
	return Time.get_ticks_usec() > _until


## ให้เวลาเพิ่มในเฟรมนี้ (ไมโครวินาที) ยังไม่ปลุกงานที่หยุดรออยู่ ใช้ went_on.emit() ปลุก
func give(most: int) -> void:
	_until = Time.get_ticks_usec() + most
