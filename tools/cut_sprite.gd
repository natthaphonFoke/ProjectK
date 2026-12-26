extends SceneTree
## ตัดพื้นหลังสีชมพู (#FF00FF) แล้วย่อเป็นภาพอาคารสำหรับเกม
## godot --headless --path . --script res://tools/cut_sprite.gd -- <ภาพเข้า> <ภาพออก> <x> <y> <กว้าง> <จำนวนช่องต่อด้าน>
## x, y คือมุมล่างสุดของฐานข้าวหลามตัดในภาพเดิม และ กว้าง คือความกว้างของฐานนั้น หน่วยเป็นพิกเซล
## ถ้าในภาพมีหลายชิ้น จะเก็บเฉพาะชิ้นที่อยู่เหนือจุด x, y ชิ้นส่วนที่ลอยแยกจากตัวจะหายไปด้วย
## ต้นไม้และคนใช้จุดที่แตะพื้นเป็น x, y และใช้ กว้าง กับ จำนวนช่อง กำหนดอัตราย่อ
## ภาพออกมีมุมล่างของฐานอยู่กึ่งกลางขอบล่างเสมอ BuildingView จึงวางได้โดยไม่ต้องตั้งค่าเพิ่ม

## ความเป็นสีชมพูที่เริ่มโปร่งใส และที่โปร่งใสทั้งหมด
const KEY_START := 0.16
const KEY_END := 0.78


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 6:
		printerr("ต้องใส่ 6 ค่า: ภาพเข้า ภาพออก x y กว้าง จำนวนช่อง")
		quit(1)
		return
	var source := Image.load_from_file(args[0])
	if source == null:
		quit(1)
		return
	source.convert(Image.FORMAT_RGBA8)
	_remove_background(source)
	var corner := Vector2i(args[2].to_int(), args[3].to_int())
	_keep_piece_above(source, corner)
	source.fix_alpha_edges()
	var used := source.get_used_rect()
	if used.end.y > corner.y:
		print("เตือน: มีส่วนที่ต่ำกว่ามุมล่างของฐาน %d พิกเซล จะถูกตัดทิ้ง" % (used.end.y - corner.y))
	var half := maxi(corner.x - used.position.x, used.end.x - corner.x)
	var area := Rect2i(corner.x - half, used.position.y, half * 2, corner.y - used.position.y)
	var result := Image.create_empty(area.size.x, area.size.y, false, Image.FORMAT_RGBA8)
	var visible_part := area.intersection(Rect2i(Vector2i.ZERO, source.get_size()))
	result.blit_rect(source, visible_part, visible_part.position - area.position)
	var target_width := args[5].to_int() * Iso.HALF.x * 2.0 * BuildingView.ART_SCALE
	var ratio := target_width / args[4].to_float()
	result.resize(roundi(area.size.x * ratio), roundi(area.size.y * ratio), Image.INTERPOLATE_LANCZOS)
	var error := result.save_png(args[1])
	print("%s %s" % [args[1], result.get_size()])
	quit(error)


func _remove_background(image: Image) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var color := image.get_pixel(x, y)
			var pink := minf(color.r, color.b) - color.g
			if pink <= 0.0:
				continue
			# ลบสีชมพูที่สะท้อนติดขอบออกด้วย
			color.r -= pink
			color.b -= pink
			color.a = 1.0 - clampf((pink - KEY_START) / (KEY_END - KEY_START), 0.0, 1.0)
			image.set_pixel(x, y, color)


## ลบทุกอย่างที่ไม่ต่อเนื่องกับชิ้นแรกที่เจอเมื่อไล่ขึ้นจากจุดนั้น
func _keep_piece_above(image: Image, point: Vector2i) -> void:
	var size := image.get_size()
	var start := Vector2i(point.x, mini(point.y, size.y - 1))
	while start.y >= 0 and image.get_pixelv(start).a < 0.5:
		start.y -= 1
	if start.y < 0:
		printerr("ไม่พบภาพเหนือจุดที่กำหนด")
		return
	var kept := PackedByteArray()
	kept.resize(size.x * size.y)
	kept[start.y * size.x + start.x] = 1
	var pending: Array[Vector2i] = [start]
	while not pending.is_empty():
		var at: Vector2i = pending.pop_back()
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := at + step
			if not Rect2i(Vector2i.ZERO, size).has_point(next):
				continue
			var index := next.y * size.x + next.x
			if kept[index] == 0 and image.get_pixelv(next).a > 0.05:
				kept[index] = 1
				pending.append(next)
	for y in size.y:
		for x in size.x:
			if kept[y * size.x + x] == 0:
				image.set_pixel(x, y, Color.TRANSPARENT)
