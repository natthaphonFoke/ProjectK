class_name BuyOrder
extends RefCounted
## ใบสั่งซื้อหนึ่งใบ (T167) ชาวบ้านออกไปเก็บของเฉพาะเมื่อมีใบที่ยังไม่ครบ ดู BuyOrders

enum Status { ACTIVE, COMPLETED, CANCELLED }

const FIELDS: Array[String] = ["order_id", "resource_id", "target_amount", "delivered_amount", "created_day", "due_day", "status"]

var order_id := 0
var resource_id := &""
var target_amount := 0
var delivered_amount := 0
var created_day := 0
var due_day := 0
var status := Status.ACTIVE


func remaining() -> int:
	return maxi(target_amount - delivered_amount, 0) if status == Status.ACTIVE else 0


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	return data


static func from_data(data: Dictionary) -> BuyOrder:
	var order := BuyOrder.new()
	for field in FIELDS:
		order.set(field, data[field])
	return order
