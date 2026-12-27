class_name FrameBox
extends StyleBox
## กรอบจากภาพวาด มุมคงรูป ยืดเฉพาะช่วงกลาง ภาพละเอียดกว่าที่วาดบนจอ จึงคมเมื่อขยายหน้าต่าง

var texture: Texture2D
## ระยะมุมในภาพ (จุดของภาพ): ซ้าย บน ขวา ล่าง
var corner := Vector4(16, 16, 16, 16)
## หนึ่งจุดของภาพเป็นกี่หน่วยบนหน้าจอ
var zoom := 0.5
## วาดเลยขอบออกไปอีกเท่านี้
var spread := Vector4.ZERO
## ลายกลางขอบบน วางตรงกลางเสมอ
var crest: Texture2D
var color := Color.WHITE


static func create(picture: Texture2D, corners: Vector4, scale: float, margins: Vector4) -> FrameBox:
	var box := FrameBox.new()
	box.texture = picture
	box.corner = corners
	box.zoom = scale
	box.content_margin_left = margins.x
	box.content_margin_top = margins.y
	box.content_margin_right = margins.z
	box.content_margin_bottom = margins.w
	return box


func _draw(item: RID, rect: Rect2) -> void:
	var place := rect.grow_individual(spread.x, spread.y, spread.z, spread.w)
	if not place.has_area():
		return
	# กรอบเล็กกว่ามุมทั้งสองรวมกัน ย่อมุมลงให้พอดี
	var fit := minf(zoom, minf(place.size.x / maxf(corner.x + corner.z, 1.0), place.size.y / maxf(corner.y + corner.w, 1.0)))
	var full := texture.get_size()
	var from_x: Array[float] = [0.0, corner.x, full.x - corner.z, full.x]
	var from_y: Array[float] = [0.0, corner.y, full.y - corner.w, full.y]
	var to_x: Array[float] = [place.position.x, place.position.x + corner.x * fit, place.end.x - corner.z * fit, place.end.x]
	var to_y: Array[float] = [place.position.y, place.position.y + corner.y * fit, place.end.y - corner.w * fit, place.end.y]
	for row in 3:
		for column in 3:
			var source := Rect2(from_x[column], from_y[row], from_x[column + 1] - from_x[column], from_y[row + 1] - from_y[row])
			var target := Rect2(to_x[column], to_y[row], to_x[column + 1] - to_x[column], to_y[row + 1] - to_y[row])
			if source.has_area() and target.has_area():
				texture.draw_rect_region(item, target, source, color)
	if crest:
		var size := crest.get_size() * zoom
		crest.draw_rect(item, Rect2(Vector2(place.get_center().x - size.x / 2.0, place.position.y), size), false, color)
