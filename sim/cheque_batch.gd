class_name ChequeBatch
extends RefCounted
## เช็คเมืองหนึ่งชุดของใบสั่งซื้อหนึ่งใบ (T167) ดู ChequeManager
## เป็นจริงเสมอก่อนจ่าย: เช็คที่ชาวบ้านยังถือ + redeemed_at_shops_copper = total_issued_copper

enum Status { UNPAID, PAID, OVERDUE }

const FIELDS: Array[String] = ["batch_id", "order_id", "resource_id", "issued_day", "due_day", "status", "units", "total_issued_copper", "redeemed_at_shops_copper"]

var batch_id := 0
var order_id := 0
var resource_id := &""
var issued_day := 0
var due_day := 0
var status := Status.UNPAID
## ของที่ส่งมาแล้วในชุดนี้
var units := 0
## ยอดเต็มที่ผู้เล่นต้องจ่าย ไม่ลดลงแม้ชาวบ้านเอาเช็คไปใช้ที่ร้านแล้ว
var total_issued_copper := 0
## หมายเลขคน -> ยอดเช็คที่ยังไม่ได้ใช้
var villager_remaining_cheques: Dictionary[int, int] = {}
## ส่วนที่ชาวบ้านใช้ที่ร้านของเมืองไปแล้ว
var redeemed_at_shops_copper := 0


func is_due() -> bool:
	return status != Status.PAID


## เงินสดที่ชาวบ้านจะได้เมื่อจ่ายเช็คชุดนี้
func unspent() -> int:
	return villager_remaining_cheques.values().reduce(func(sum: int, copper: int) -> int: return sum + copper, 0)


func is_balanced() -> bool:
	return status == Status.PAID or unspent() + redeemed_at_shops_copper == total_issued_copper


func to_data() -> Dictionary:
	var data := {"villager_remaining_cheques": villager_remaining_cheques.duplicate()}
	for field in FIELDS:
		data[field] = get(field)
	return data


static func from_data(data: Dictionary) -> ChequeBatch:
	var batch := ChequeBatch.new()
	for field in FIELDS:
		batch.set(field, data[field])
	batch.villager_remaining_cheques.assign(data.villager_remaining_cheques)
	return batch
