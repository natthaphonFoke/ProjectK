extends SceneTree
## ถ่ายหน้าจอเมนูของ SimpleTown ในเมืองตัวอย่างเล็กๆ ที่สร้างเสร็จแล้ว ใช้ตรวจงาน UI (วิธีใช้อยู่ใน docs/UI_GUIDE.md)
## OUT=โฟลเดอร์ PAGES=book2,book1,place,plot,home,site,move,moved,homes2,rising,plots,plots_site,slope,buy,folk,hall,market,strike,yards,yards2,stalls,zone,help,town,settings,none,view45,view130 (ระยะกล้อง) POOR=1 (ของไม่พอ ดูเลขแดง)
## ขนาดจอสั่งด้วย --resolution 1280x720 ครั้งละไม่เกินสามหน้า รวมราว 35 วินาที

const WINDOWS: Dictionary[String, String] = {"help": "UI/HelpPanel", "town": "UI/TownMenu", "settings": "UI/SettingsPanel"}
const LOT := Rect2i(20, 22, 26, 20)
## ที่ของแปลงใหญ่ (หน้า plots)
const NEW_LOT := Rect2i(18, 36, 26, 10)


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
		if _env("PAGES", "") == "slope":
			break
		sim.world.set_level(cell, 0)
		if sim.world.terrain_at(cell) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.SLOPE, WorldMap.Terrain.PEAK]:
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	for cell in Town.cells_in(LOT) + Town.cells_in(NEW_LOT):
		if sim.world.terrain_at(cell) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.SLOPE, WorldMap.Terrain.PEAK]:
			continue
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
	GroundView.is_detailed = _env("PAGES", "").begins_with("soil") and not _env("PAGES", "").ends_with("_old")
	made._next_data = {"sim": _town().to_data(), "info": {}}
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
		await _wait(10 if main._plot_panel.visible or page in ["buy", "folk", "strike"] else 2)
		root.get_texture().get_image().save_png("%s/%s.png" % [_env("OUT", "user://"), page])
		RenderingServer.render_loop_enabled = false
		print("shot ", page)
	quit()


## เศรษฐกิจ (T164): buy หน้ารับซื้อ folk รายชื่อชาวบ้าน hall การ์ดศาลากลาง zone กำลังลากพื้นที่ book3 หมวดเก็บของ
func _show_trade(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	var works := sim.simple.works
	if sim.town.meeting_hall() == null:
		sim.simple.start_town()
		for cell in Town.cells_in(Rect2i(36, 38, 7, 5)):
			sim.world.set_terrain(cell, WorldMap.Terrain.FOREST if cell.x < 40 else WorldMap.Terrain.ROCK)
		sim.mark_zone(Rect2i(36, 38, 3, 5), Goods.Kind.WOOD)
		sim.mark_zone(Rect2i(40, 38, 3, 5), Goods.Kind.STONE)
		sim.town.stock.set_amounts({Goods.Kind.WOOD: 162, Goods.Kind.STONE: 40})
		works.orders.issue(ResourceRegistry.WOOD, 90)
		works.orders.issue(ResourceRegistry.STONE, 20)
		for i in 7:
			var who := sim.villagers[i]
			who.wallet_copper = [0, 45, 120, 12345, 8, 60, 0][i]
			works.orders.deliver(who, Goods.Kind.WOOD, 5 + i)
			if i % 2 == 0:
				works.orders.deliver(who, Goods.Kind.STONE, 5)
			for trip in i % 4:
				Knacks.add_trip(who, Knacks.Work.LOGGING)
		await _wait(30)
	if page == "buy":
		main._buy_panel.show()
	elif page == "folk":
		main._folk_panel.show()
	elif page == "hall":
		main._plot_panel.open(sim.town.meeting_hall())
	elif page == "market":
		var market := sim.town.building_at(Vector2i(25, 37))
		if market == null:
			sim.trade.coins = 2000
			sim.town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 100})
			market = sim.build(BuildingTypes.MARKET_SQUARE, Vector2i(25, 37), 2)
			sim.town.finish(market)
			sim.trade.coins = 400
		for i in 4:
			works.shops.pay_shop_or_trade(sim.villagers[i].id, 25, true, str(market.id))
		main._plot_panel.open(market)
	elif page == "strike":
		works.shops.pay_shop_or_trade(sim.villagers[3].id, 15, true, "1")
		for i in 4:
			works.days.tick(EconomyConfig.DAY_SECONDS)
		main._buy_panel.show()
	elif page == "desk":
		# หน้าต่างหลายบาน ปรับขนาดแล้ว และที่ย่อไว้ (T165)
		var desk: WindowDesk = main._desk
		main._buy_panel.show()
		desk.shrink(desk.pane_of(main._buy_panel))
		main._build_bar.show_group(1)
		await _wait(3)
		var book := desk.pane_of(main._build_bar.book())
		desk.pull(book, Vector2i.ONE, book.window.get_global_rect(), Vector2(-200, -120))
		main._plot_panel.open(sim.town.meeting_hall())
		main._folk_panel.show()
	elif page == "book3":
		main._build_bar.show_group(2)
	else:
		main._world.camera.focus = Vector3(79, 0, 80)
		main._world.camera.snap()
		main._build.pick = func() -> Vector2i: return Vector2i(39, 42)
		main._build.select_tool(BuildController.Tool.ZONE_WOOD)
		main._build._drag_start = Vector2i(36, 40)


func _open(main: Node, page: String) -> void:
	if main._buy_panel:
		main._buy_panel.hide()
		main._folk_panel.hide()
	for path: String in WINDOWS.values():
		(main.get_node(path) as Control).hide()
	main._plot_panel.close()
	main._build.select_tool(BuildController.Tool.NONE)
	main._build_bar.show_group(-1)
	main._modes.choose(ModeBar.Mode.VIEW)
	if WINDOWS.has(page):
		(main.get_node(WINDOWS[page]) as Control).show()
	elif page.begins_with("book") and page != "book3":
		main._build_bar.show_group(int(page.trim_prefix("book")) - 1)
	elif page in ["buy", "folk", "hall", "market", "strike", "zone", "book3", "desk"]:
		await _show_trade(main, page)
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
	elif page in ["yards", "yards2", "stalls"]:
		await _show_yards(main, page)
	elif page in ["soil", "soil_old", "soil_near", "soil_near_old"]:
		# พื้นถนนและลานแบบละเอียด (T174) _old คือแบบเดิม สั่งเดี่ยว
		main._world.camera.focus = Vector3(54, 0, 62) if "near" not in page else Vector3(58.5, 0, 63.5)
		main._world.camera.distance = 30.0 if "near" not in page else 15.0
		main._world.camera.snap()
		await _wait(60)
	elif page == "wild":
		# พุ่มไม้ในทุ่งและชายป่า (T173)
		main._world.camera.focus = Vector3(40, 0, 52)
		main._world.camera.distance = 42.0
		main._world.camera.snap()
		await _wait(60)
	elif page in ["tall", "tall2"]:
		await _show_tall(main, page)
	elif page in ["trees", "trees2"]:
		await _show_trees(main, page)
	elif page in ["plots", "plots_site", "slope"]:
		await _show_plots(main, page)
	elif page in ["home", "site", "move", "moved", "homes2", "rising"]:
		await _show_home(main, page)


## ความสูงของต้นไม้เทียบบ้าน (T172): ป่าล้อมบ้านเลเวล 2 tall มองต่ำ tall2 มุมเล่นปกติ สั่งครั้งละหน้าเดียว
func _show_tall(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	for cell in Town.cells_in(Rect2i(18, 34, 24, 12)):
		if (cell.x < 22 or cell.x > 35 or cell.y < 37) and sim.town.building_at(cell) == null and not sim.town.has_road(cell):
			sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
		elif sim.town.building_at(cell) == null:
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.place_road(Town.cells_in(Rect2i(22, 41, 14, 1)))
	for i in 3:
		sim.trade.coins = 2000
		sim.town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
		var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(23 + i * 4, 38), 0)
		sim.town.finish(home)
		home.tier = 1
	sim.town._after_change()
	var camera: GameCamera3D = main._world.camera
	camera.focus = Vector3(58, 0, 78)
	camera.distance = 22.0 if page == "tall" else 34.0
	if page == "tall":
		camera.pitch = 16.0
	camera.snap()
	await _wait(60)


## อาคารทับต้นไม้ (T171): trees เพิ่งวาง trees2 จ้างด่วนแล้วตัดไปส่วนหนึ่ง สั่งครั้งละหน้าเดียว
func _show_trees(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	sim.simple.start_town()
	for cell in Town.cells_in(Rect2i(20, 36, 14, 8)):
		sim.world.set_terrain(cell, WorldMap.Terrain.ROCK if cell.x == 29 and cell.y > 39 else WorldMap.Terrain.FOREST)
	sim.trade.coins = 2000
	sim.town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(22, 37), 0)
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(27, 37), 0)
	if page == "trees2":
		var cells: Array[Vector2i] = []
		cells.assign(camp.cells().filter(sim.town.can_clear))
		sim.simple.works.urgent.hire(cells)
		for i in 900:
			sim.tick()
			if sim.simple.works.crew.in_the_way_of(camp) <= 7:
				break
		main._open_plot(camp)
	var middle := (home.middle() + camp.middle()) / 2.0
	main._world.camera.focus = Vector3(middle.x * 2.0, 0, middle.y * 2.0)
	main._world.camera.distance = 24.0
	main._world.camera.snap()
	await _wait(60)


## คนในลาน (T169): yards โรงตัดไม้กับโรงหินเลเวล 1 yards2 เลเวล 2 stalls ตลาด สั่งครั้งละหน้าเดียว ทุกจุดมีคนยืน
func _show_yards(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	var types: Array[StringName] = [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD]
	if page == "stalls":
		types = [BuildingTypes.MARKET_SQUARE]
	sim.town.place_road(Town.cells_in(Rect2i(18, 43 if page == "stalls" else 41, 20, 1)))
	var made: Array[Building] = []
	for i in types.size():
		sim.trade.coins = 2000
		sim.town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
		var plot := sim.build(types[i], Vector2i(22 + i * 4, 37), 0)
		sim.town.finish(plot)
		plot.tier = int(page == "yards2")
		made.append(plot)
	sim.town.version += 1
	while sim.villagers.size() < 10:
		sim.tick()
	await _wait(40)
	var who := 0
	for plot in made:
		for spot in Yards.spots_of(plot):
			if who >= sim.villagers.size():
				break
			var villager := sim.villagers[who]
			who += 1
			villager.employer = plot.id
			villager.path.clear()
			villager.carried = 0
			villager.position = spot.at
			villager.previous_position = spot.at
			villager.work_building = plot.id
			villager.work_left = 900.0
			villager.rest_time = 900.0
			villager.task = Villager.Task.NONE if spot.work == Yards.Work.BUY else Villager.Task.SELL if page == "stalls" else Villager.Task.TEND
	var middle := made[0].middle() if page == "stalls" else (made[0].middle() + made[1].middle()) / 2.0
	main._world.camera.focus = Vector3(middle.x * 2.0, 0, middle.y * 2.0 + 1.0)
	main._world.camera.distance = 17.0
	main._world.camera.snap()
	await _wait(40)


## plots ตลาด ศาลากลาง เหมืองแร่ ที่สร้างเสร็จแล้ว plots_site ยังอยู่ในนั่งร้าน slope วางบนเนินของแผนที่จริง (สั่งหน้าเดียวเท่านั้น)
func _show_plots(main: Node, page: String) -> void:
	var sim: Simulation = main.sim
	sim.trade.coins = 2000
	var spots: Array[Vector2i] = [Vector2i(19, 37), Vector2i(25, 37), Vector2i(33, 37)]
	var types: Array[StringName] = [BuildingTypes.ORE_MINE, BuildingTypes.MARKET_SQUARE, BuildingTypes.MEETING_HALL]
	if page == "slope":
		types.reverse()
		spots = _steep_spots(sim, types)
	else:
		for road: Rect2i in [Rect2i(18, 36, 24, 1), Rect2i(25, 43, 15, 1), Rect2i(32, 37, 1, 6), Rect2i(24, 37, 1, 7), Rect2i(39, 37, 1, 6)]:
			sim.town.place_road(Town.cells_in(road))
	for i in types.size():
		sim.town.stock.add(Goods.Kind.WOOD, 200)
		sim.town.stock.add(Goods.Kind.STONE, 200)
		var plot := sim.build(types[i], spots[i], 2 if page != "slope" else 0)
		if plot == null:
			print("ERROR cannot build ", types[i], spots[i])
			continue
		plot.labor_left *= 0.5 if page == "plots_site" else 0.0001
	for i in 900 if page == "plots" else 20:
		sim.tick()
	var middle := Vector2(spots[0 if page == "slope" else 1]) + Vector2(3, 3)
	main._world.camera.focus = Vector3(middle.x * 2.0, Grid3D.stand(middle).y, middle.y * 2.0)
	main._world.camera.distance = 44.0 if page != "slope" else 24.0
	main._world.camera.snap()
	await _wait(60)
	if page == "plots":
		main._plot_panel.open(sim.town.building_at(spots[1]))


## ที่ใกล้กลางเมืองที่พื้นต่างระดับมากที่สุดแต่ยังวางได้ ของสามแปลงไม่ทับกัน
func _steep_spots(sim: Simulation, types: Array[StringName]) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var taken: Array[Rect2i] = []
	for type in types:
		var best := Vector2i.ZERO
		var most := -1.0
		for cell in Town.cells_in(Rect2i(20, 20, 26, 26)):
			var plan := sim.town.plan_building(type, cell, 0)
			if sim.town.room_for(plan) != Town.BuildError.OK or taken.any(func(area: Rect2i) -> bool: return area.grow(1).intersects(plan.footprint())):
				continue
			var heights: Array = plan.cells().map(func(at: Vector2i) -> float: return Grid3D.stand(Vector2(at)).y)
			if heights.max() - heights.min() > most:
				most = heights.max() - heights.min()
				best = cell
		print("steep ", type, best, " ", most)
		found.append(best)
		taken.append(Rect2i(best, Vector2i.ONE * BuildingTypes.SIZES[type]))
	return found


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
