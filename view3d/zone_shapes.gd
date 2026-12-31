class_name ZoneShapes
extends MeshInstance3D
## ผืนสีขอบโค้งบนพื้น: เกลี่ยหน้ากากของช่องให้นุ่ม แล้วให้ shader ตัดขอบที่ครึ่งหนึ่ง

## ช่องหนึ่งแบ่งกี่ส่วน และเกลี่ยกว้างกี่ช่อง
const PARTS := 3
const SOFT := 0.85

var _height: float


func _init(height: float) -> void:
	_height = height
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = preload("res://view3d/painted/zone.gdshader")
	material_override = material


func _enter_tree() -> void:
	WaterMirror.hide_from(self)


## แต่ละผืนคือ {cells: Array[Vector2i], color: Color} ใส่ level ถ้าให้ลอยที่ความสูงนี้เมื่อพื้นต่ำกว่า
func show_zones(zones: Array[Dictionary]) -> void:
	mesh = null
	if zones.is_empty():
		return
	var spots := PackedVector3Array()
	var values := PackedVector2Array()
	var colors := PackedColorArray()
	var order := PackedInt32Array()
	for zone in zones:
		_add(zone, spots, values, colors, order)
	if order.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_TEX_UV] = values
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = order
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = shape


## ความอยู่ในผืนของทุกจุดบนตารางละเอียด เกลี่ยทีละแนว
static func field(cells: Array, box: Rect2i) -> PackedFloat32Array:
	var wide := box.size.x * PARTS
	var high := box.size.y * PARTS
	var mask := PackedFloat32Array()
	mask.resize(wide * high)
	for cell: Vector2i in cells:
		var at := (cell - box.position) * PARTS
		for y in PARTS:
			for x in PARTS:
				mask[(at.y + y) * wide + at.x + x] = 1.0
	var reach := roundi(SOFT * PARTS)
	# เกลี่ยแบบเฉลี่ยสามรอบใกล้เคียงกับการเบลอนุ่ม
	for turn in 3:
		for step: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
			var next := PackedFloat32Array()
			next.resize(mask.size())
			var along := wide if step.x else high
			var lines := high if step.x else wide
			var stride := 1 if step.x else wide
			var row := wide if step.x else 1
			for line in lines:
				var sum := 0.0
				for i in range(0, reach):
					sum += mask[line * row + i * stride]
				for i in along:
					if i + reach < along:
						sum += mask[line * row + (i + reach) * stride]
					next[line * row + i * stride] = sum / (reach * 2 + 1)
					if i - reach >= 0:
						sum -= mask[line * row + (i - reach) * stride]
			mask = next
	return mask


func _add(zone: Dictionary, spots: PackedVector3Array, values: PackedVector2Array, colors: PackedColorArray, order: PackedInt32Array) -> void:
	var cells: Array = zone.cells
	var box := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		box = box.merge(Rect2i(cell, Vector2i.ONE))
	box = box.grow(2)
	var mask := field(cells, box)
	var wide := box.size.x * PARTS
	var high := box.size.y * PARTS
	var color := (zone.color as Color).srgb_to_linear()
	var known: Dictionary[int, int] = {}
	var level: float = zone.get("level", -INF)
	for y in high - 1:
		for x in wide - 1:
			var corners: Array[int] = [y * wide + x, y * wide + x + 1, (y + 1) * wide + x + 1, (y + 1) * wide + x]
			if maxf(maxf(mask[corners[0]], mask[corners[1]]), maxf(mask[corners[2]], mask[corners[3]])) < 0.46:
				continue
			for corner in corners:
				if not known.has(corner):
					known[corner] = spots.size()
					var at := Vector2(box.position) - Vector2(0.5, 0.5) + (Vector2(corner % wide, corner / wide) + Vector2(0.5, 0.5)) / PARTS
					var place := Grid3D.to_world(at)
					spots.append(Vector3(place.x, maxf(place.y, level) + _height, place.z))
					values.append(Vector2(mask[corner], 0.0))
					colors.append(color)
			for i: int in [0, 1, 2, 0, 2, 3]:
				order.append(known[corners[i]])
