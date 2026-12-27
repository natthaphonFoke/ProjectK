class_name Pack
extends RefCounted
## ฝูงผู้บุกรุกที่พักอยู่นอกหมู่บ้านก่อนบุก

const FIELDS: Array[String] = ["id", "kind", "count", "spot", "seen", "witness", "came"]

var id := 0
var kind := Foe.Kind.WOLF
var count := 0
var spot := Vector2i.ZERO
## มีคนเห็นแล้ว จึงไปสู้ได้
var seen := false
## หมายเลขคนที่เห็นคนแรก
var witness := 0
## tick ที่มาถึง
var came := 0


func to_data() -> Dictionary:
	var data := {}
	for field in FIELDS:
		data[field] = get(field)
	return data


func load_data(data: Dictionary) -> void:
	for field in FIELDS:
		set(field, data[field])
