extends SceneTree
## ถ่ายหน้าจอเมนูของ SimpleTown ในเมืองตัวอย่างเล็กๆ ที่สร้างเสร็จแล้ว ใช้ตรวจงาน UI (วิธีใช้อยู่ใน docs/UI_GUIDE.md)
## OUT=โฟลเดอร์ PAGES=book2,book1,place,plot,home,site,move,moved,homes2,rising,help,save,settings,none,view45,view130 (ระยะกล้อง) POOR=1 (ของไม่พอ ดูเลขแดง)
## ขนาดจอสั่งด้วย --resolution 1280x720 ครั้งละไม่เกินสามหน้า รวมราว 35 วินาที

const WINDOWS: Dictionary[String, String] = {"help": "UI/HelpPanel", "save": "UI/SaveMenu", "settings": "UI/SettingsPanel"}
const LOT := Rect2i(20, 22, 26, 20)


func _initialize() -> void:
	_shoot()


func _env(key: String, usual: String) -> String:
	var said := OS.get_environment(key)
	return said if said else usual


func _wait(frames: int) -> void:
	for i in frames:
		await process_frame


func _town() -> Simulation:
	# ตอนวางปิดระบบเงินไว้ อาคารจึงเสร็จทันที
	SimpleTown.has_works = false
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	# ปรับทั้งแผนที่ให้ระดับเดียวกัน ถมหน้าผาโดยไม่ปรับระดับแล้วพื้นเป็นหนามแหลม
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_level(cell, 0)
		if sim.world.terrain_at(cell) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.SLOPE, WorldMap.Terrain.PEAK]:
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	for cell in Town.cells_in(LOT):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.place_road(Town.cells_in(Rect2i(22, 30, 20, 1)))
	for i in 4:
		sim.build(BuildingTypes.HOMESTEAD, Vector2i(22 + i * 4, 27), 0)
	sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(22, 31), 2)
	sim.build(BuildingTypes.STONE_YARD, Vector2i(27, 31), 2)
	sim.build(BuildingTypes.WAREHOUSE, Vector2i(33, 31), 2)
	SimpleTown.has_works = true
	return sim


func _shoot() -> void:
	# ไม่วาดระหว่างรอ เร็วขึ้นหลายเท่า ใช้ได้เพราะรันด้วย --fixed-fps
	RenderingServer.render_loop_enabled = false
	var made: GDScript = load("res://view/main.gd")
	made.shows_title = false
	made._next_data = {"sim": _town().to_data(), "info": {"town_id": "1"}}
	var main: Node = (load("res://view3d/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	while not (main.sim and main._world and main._world.camera):
		await process_frame
	await _wait(60)
	var sim: Simulation = main.sim
	var stock := sim.town.stock
	var is_poor := _env("POOR", "") != ""
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		stock.take_out({kind: stock.amount(kind)} as Dictionary[int, int])
		stock.add(kind, 18 if is_poor else 120)
	sim.trade.coins = 40 if is_poor else 400
	main._world.camera.focus = Vector3(54, 0, 60)
	main._world.camera.distance = 26.0
	main._world.camera.snap()
	for page in _env("PAGES", "book2").split(","):
		await _open(main, page)
		await _wait(20)
		RenderingServer.render_loop_enabled = true
		# รูปหน้าคนวาดทีละรูปต่อเฟรม
		await _wait(10 if main._plot_panel.visible else 2)
		root.get_texture().get_image().save_png("%s/%s.png" % [_env("OUT", "user://"), page])
		RenderingServer.render_loop_enabled = false
		print("shot ", page)
	quit()


func _open(main: Node, page: String) -> void:
	for path: String in WINDOWS.values():
		(main.get_node(path) as Control).hide()
	main._plot_panel.close()
	main._build.select_tool(BuildController.Tool.NONE)
	main._build_bar.show_group(-1)
	main._modes.choose(ModeBar.Mode.VIEW)
	if WINDOWS.has(page):
		(main.get_node(WINDOWS[page]) as Control).show()
	elif page.begins_with("book"):
		main._build_bar.show_group(int(page.trim_prefix("book")) - 1)
	elif page == "place":
		main._build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.HOMESTEAD)
	elif page == "plot":
		main._plot_panel.open(main.sim.town.building_at(Vector2i(23, 32)))
	elif page.begins_with("view") or page.begins_with("low"):
		# ภาพเมืองล้วนๆ ตัวเลขคือระยะกล้อง เช่น view45 view130 low คือก้มกล้องต่ำสุดจนเห็นขอบฟ้า
		main._world.camera.distance = page.trim_prefix("view").trim_prefix("low").to_float()
		main._world.camera.pitch = main._world.camera.PITCH_MIN if page.begins_with("low") else main._world.camera.HOME_PITCH
		main._world.camera.snap()
		await _wait(20)
	elif page in ["home", "site", "move", "moved", "homes2", "rising"]:
		await _show_home(main, page)


## homes2 บ้านเลเวล 2 ครบทุกแบบ rising กำลังอัปเกรด home การ์ดบ้านที่มีคนอยู่ครบ site บ้านที่กำลังสร้าง move กำลังเลือกที่ใหม่ moved ย้ายไซต์กับบ้านไปแล้วทั้งคู่
func _show_home(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	while sim.villagers.size() < 16:
		sim.tick()
	var home := sim.town.building_at(Vector2i(31, 28))
	var site := sim.town.building_at(Vector2i(39, 28))
	main._world.camera.focus = Vector3(74, 0, 58)
	main._world.camera.snap()
	if site == null:
		site = sim.build(BuildingTypes.HOMESTEAD, Vector2i(38, 27), 0)
		for i in 60:
			sim.tick()
	if page == "move":
		main._build.start_move_plot(home, func(_is_moved: bool) -> void: pass)
		return
	if page in ["homes2", "rising"]:
		# เลเวล 2 ทุกหลัง หรือกำลังอัปเกรดทุกหลัง มองเห็นบ้านทั้งแถว
		for i in 4:
			var each := sim.town.building_at(Vector2i(23 + i * 4, 28))
			each.variant = i
			if page == "homes2":
				each.tier = 1
			else:
				each.is_rising = true
				each.labor_left = each.labor_total() * 0.6
		sim.town._after_change()
		main._world.camera.focus = Vector3(63, 0, 57)
		main._world.camera.distance = 28.0
		main._world.camera.snap()
		await _wait(30)
	if page == "moved":
		sim.move_plot(site, Vector2i(38, 31))
		sim.move_plot(home, Vector2i(33, 23))
	main._plot_panel.open(site if page == "site" else home)
