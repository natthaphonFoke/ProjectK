extends RefCounted
# โหมดถ่ายสดของ town.gd กับ island.gd: เปิดฉากครั้งเดียว แล้วรอคำสั่งจากไฟล์ที่ LIVE บอก (tools/shots/ask.sh)
# ทุกครั้งที่ถูกสั่งจะอ่าน shader กับค่าของแสงและหมอกจากไฟล์ใหม่ แก้แล้วเห็นผลโดยไม่ต้องเปิดเกมซ้ำ
const SCRIPTS := ["res://view3d/daylight.gd", "res://view3d/mist.gd"]
const PAINTED := "res://view3d/painted/"
static var _seen: Dictionary[String, String] = {}


static func serve(tree: SceneTree, take: Callable) -> void:
	var ask := OS.get_environment("LIVE")
	refresh()
	FileAccess.open(ask + ".done", FileAccess.WRITE).store_string("ready")
	while true:
		if not FileAccess.file_exists(ask):
			OS.delay_msec(40)
			await tree.process_frame
			continue
		var lines := FileAccess.get_file_as_string(ask).split("\n")
		DirAccess.remove_absolute(ask)
		if lines[0] == "quit":
			return
		refresh()
		OS.set_environment("OUT", lines[0])
		await take.call(lines[1])
		# ภาพที่น้ำใช้สะท้อนของมุมสุดท้าย เก็บไว้ดูเมื่อเงาในน้ำแปลก
		for mirror: Node in tree.root.find_children("*", "SubViewport", true, false):
			if mirror is WaterMirror:
				(mirror as WaterMirror).get_texture().get_image().save_png(lines[0] + "/mirror.png")
		FileAccess.open(ask + ".done", FileAccess.WRITE).store_string("ok")


static func refresh() -> void:
	var files := Array(DirAccess.get_files_at(PAINTED))
	var is_shared_new := false
	for ending: String in [".gdshaderinc", ".gdshader"]:
		for file: String in files:
			if not file.ends_with(ending):
				continue
			var code := FileAccess.get_file_as_string(PAINTED + file)
			var is_new: bool = _seen.has(file) and _seen[file] != code
			_seen[file] = code
			# ไฟล์กลางเปลี่ยนแล้วทุก shader ที่ใช้ต้องแปลใหม่ด้วย
			if ending == ".gdshaderinc":
				is_shared_new = is_shared_new or is_new
			if is_new or (is_shared_new and "#include" in code):
				(load(PAINTED + file) as Resource).set("code", code)
	for path: String in SCRIPTS:
		var script: GDScript = load(path)
		var code := FileAccess.get_file_as_string(path)
		if script.source_code != code:
			script.source_code = code
			script.reload(true)
