extends SceneTree
## godot --headless --path . --script res://tests/run_tests.gd
## รันทุกเมธอด test_* แล้วออกด้วยรหัส 1 ถ้ามีข้อใดไม่ผ่าน
## รันเฉพาะบางเมธอดได้โดยเติม "-- คำในชื่อ" เช่น -- courts
## แบ่งรันพร้อมกันได้โดยเติม "-- ส่วนที่/จำนวนส่วน" เช่น -- 0/4 ถึง -- 3/4

var _failures := 0
var _checks := 0


func _init() -> void:
	var part := 0
	var parts := 1
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if "/" in argument:
			part = argument.get_slice("/", 0).to_int()
			parts = maxi(argument.get_slice("/", 1).to_int(), 1)
		else:
			only = argument
	var index := 0
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_") and (only == "" or only in method.name):
			if index % parts == part:
				count += 1
				call(method.name)
			index += 1
	print("%d tests, %d checks, %d failures" % [count, _checks, _failures])
	quit(1 if _failures > 0 or _checks == 0 else 0)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func test_iso_round_trip() -> void:
	for y in range(-3, 20):
		for x in range(-3, 20):
			var cell := Vector2i(x, y)
			var center := Iso.cell_to_world(cell)
			check(Iso.world_to_cell(center) == cell, "center of %s" % cell)
			# จุดใกล้มุมทั้งสี่ต้องยังอยู่ในช่องเดิม
			for corner: Vector2 in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 14), Vector2(0, -14)]:
				check(Iso.world_to_cell(center + corner) == cell, "corner %s of %s" % [corner, cell])


func test_grid3d_round_trip() -> void:
	for cell: Vector2i in [Vector2i.ZERO, Vector2i(3, 7), Vector2i(63, 0)]:
		var center := Grid3D.to_world(Vector2(cell))
		check(Grid3D.to_cell(center) == cell, "center of %s" % cell)
		for corner: Vector3 in [Vector3(0.95, 0, 0.95), Vector3(-0.95, 0, 0.95), Vector3(-0.95, 0, -0.95)]:
			check(Grid3D.to_cell(center + corner) == cell, "corner %s of %s" % [corner, cell])
	var from := Vector3(10, 20, 10)
	var goal := Vector3(4, 0, 30)
	check(Grid3D.ground_point(from, (goal - from).normalized()).distance_to(goal) < 0.001, "ray hits the ground")
	check(Grid3D.to_cell(Grid3D.ground_point(from, Vector3.UP)).x < 0, "looking up is off the map")


## สี่เหลี่ยมที่ระบายไว้บนทุ่งโล่ง มีถนนยาวด้านบน
func _painted(size: Vector2i) -> HomePlan:
	var open: Dictionary[Vector2i, bool] = {}
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, size)):
		open[cell] = true
	return _plan_of(open)


func _plan_of(open: Dictionary[Vector2i, bool]) -> HomePlan:
	var ways: Dictionary[Vector2i, int] = {}
	for cell in open:
		for side in HomePlan.SIDES:
			if not open.has(cell + side):
				ways[cell + side] = 4 if (cell + side).y < 0 else 1
	return HomePlan.new(open, ways)


func test_home_plan_covers_what_was_painted() -> void:
	var largest := 0
	for size: Vector2i in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(5, 4), Vector2i(9, 7), Vector2i(16, 13)]:
		var plan := _painted(size)
		var taken: Dictionary[Vector2i, bool] = {}
		for lot in plan.lots:
			check(BuildingTypes.HOME_PLACES.has(lot.rect.get_area()), "a lot has a known size %s" % lot.rect)
			for cell in Town.cells_in(lot.rect):
				check(not taken.has(cell) and Rect2i(Vector2i.ZERO, size).has_point(cell), "lots do not overlap %s" % cell)
				taken[cell] = true
			var is_reached := false
			for cell in Town.cells_in(lot.rect.grow(1)):
				if not lot.rect.has_point(cell) and (plan.lanes.has(cell) or not Rect2i(Vector2i.ZERO, size).has_point(cell)):
					is_reached = true
			check(is_reached, "people can walk to the home at %s of %s" % [lot.rect, size])
		# ช่องที่ล้อมด้วยบ้านจนไม่มีทางเข้าเป็นสวนหลังบ้าน
		var gardens := Town.cells_in(Rect2i(Vector2i.ZERO, size)).filter(func(cell: Vector2i) -> bool:
			return not taken.has(cell) and not plan.lanes.has(cell) and not plan.greens.has(cell))
		check(gardens.size() * 8 <= size.x * size.y, "little is left over: %d of %s" % [gardens.size(), size])
		var area: int = plan.lots.map(func(lot: HomePlan.Lot) -> int: return lot.rect.get_area()).max()
		check(area >= largest or area >= 9, "a wider area gives larger homes")
		largest = maxi(largest, area)
	check(largest >= 9, "wide areas have large homes")
	check(_painted(Vector2i(5, 5)).lanes.is_empty(), "a small quarter has no lane")
	check(not _painted(Vector2i(16, 13)).lanes.is_empty(), "a wide quarter has lanes")


func _quarter_town() -> Town:
	var map := WorldMap.new(Vector2i(64, 64), 1)
	var data := map.to_data()
	data.cells.fill(WorldMap.Terrain.GRASS)
	map.load_data(data)
	var town := Town.new(map)
	town.stock.capacity = 5000
	town.stock.add(Goods.Kind.WOOD, 3000 - town.stock.amount(Goods.Kind.WOOD))
	town.stock.add(Goods.Kind.STONE, 3000 - town.stock.amount(Goods.Kind.STONE))
	var road: Array[Vector2i] = []
	for x in range(20, 45):
		road.append(Vector2i(x, 34))
	check(town.place_road(road), "the road of the quarter")
	return town


func _raise_homes(town: Town) -> void:
	for i in 60:
		town.grow_homes()
		for site: Building in town.sites().duplicate():
			town.finish(site)


func _home_cells(town: Town) -> int:
	return town.buildings.values().reduce(func(sum: int, b: Building) -> int: return sum + (b.footprint().get_area() if b.type == BuildingTypes.COTTAGE else 0), 0)


func test_painted_homes_grow_and_make_room() -> void:
	var town := _quarter_town()
	check(town.paint_homes([Vector2i(22, 35)] as Array[Vector2i]).size() == 1, "one cell is painted")
	check(not town.quarter.can_paint(Vector2i(22, 34)), "homes are not painted on the road")
	_raise_homes(town)
	var home := town.building_at(Vector2i(22, 35))
	check(home != null and home.footprint().get_area() == 1 and home.is_done(), "one cell is one small home")
	check(home.facing == 2, "it faces the road")
	var first := home.id
	var spent := 3000 - town.stock.amount(Goods.Kind.WOOD)
	check(spent == BuildingTypes.HOME_COSTS[1][Goods.Kind.WOOD], "it costs what one cell costs")
	town.paint_homes(Town.cells_in(Rect2i(22, 35, 2, 2)))
	_raise_homes(town)
	home = town.building_at(Vector2i(23, 36))
	check(home != null and home.footprint().get_area() == 4 and home.id == first, "the same home grew to two by two")
	check(3000 - town.stock.amount(Goods.Kind.WOOD) == BuildingTypes.HOME_COSTS[4][Goods.Kind.WOOD], "only the difference was paid")
	town.paint_homes(Town.cells_in(Rect2i(22, 35, 8, 5)))
	_raise_homes(town)
	check(town.quarter.waiting().is_empty() and _home_cells(town) == 40 - town.quarter.plan.lanes.size() - town.quarter.plan.greens.size(), "every lot has its home")
	# วางถนนผ่ากลางย่าน บ้านที่โดนทับเปลี่ยนรูปทันที
	var way: Array[Vector2i] = []
	for y in range(35, 40):
		way.append(Vector2i(26, y))
	check(town.place_road(way), "a road may cross the quarter")
	for cell in way:
		check(town.has_road(cell) and town.building_at(cell) == null, "the road is there")
	for building: Building in town.buildings.values():
		check(not building.in_quarter or not way.any(building.footprint().has_point), "homes made room")
	_raise_homes(town)
	check(town.quarter.waiting().is_empty(), "the quarter is complete again")
	check(_home_cells(town) <= 35, "nobody lives on the road")
	# ลบครึ่งหนึ่ง
	town.erase_homes(Town.cells_in(Rect2i(27, 35, 3, 5)))
	check(town.building_at(Vector2i(28, 36)) == null and not town.quarter.has(Vector2i(28, 36)), "erased homes are gone")
	check(town.building_at(Vector2i(23, 36)) != null, "the others stay")
	town.demolish(Vector2i(23, 36))
	check(town.building_at(Vector2i(23, 36)) == null and not town.quarter.has(Vector2i(23, 36)), "a home taken down stays down")


## ย่านที่ล้อมที่ว่าง hole ไว้
func _paint_around(town: Town, hole: Rect2i) -> void:
	var ring := Town.cells_in(hole.grow(2)).filter(func(cell: Vector2i) -> bool: return not hole.has_point(cell))
	var cells: Array[Vector2i] = []
	cells.assign(ring)
	town.paint_homes(cells)
	_raise_homes(town)


func test_homes_around_an_open_place_make_a_court() -> void:
	for era in 2:
		var town := _quarter_town()
		town.set_era(era)
		var hole := Rect2i(24, 38, 3, 3)
		_paint_around(town, hole)
		var court := town.courts().court_at(Vector2i(25, 39))
		check(court != null and court.cells.size() == 9 and court.heart == Vector2i(25, 39), "nine open cells are one court with its heart in the middle")
		check(court.feature != Courts.Feature.FIRE or town.is_yard(court.heart), "a fire court is a real campfire")
		for seat: Vector2i in court.seats:
			check(seat in court.cells and town.is_bench(seat) and town.bench_spot(seat).distance_to(Vector2(seat)) < 1.0, "the seats are in the court")
		for lot in town.quarter.plan.lots:
			var ahead := lot.edges()[0] if lot.is_free else HomePlan.beside(lot.rect, lot.facing)
			var beside := lot.edges().any(func(edge: Array) -> bool: return edge.all(hole.has_point))
			check(not beside or ahead.any(hole.has_point), "a home beside the court looks into it")
		# สร้างทับได้ ลานเล็กลงหรือหายไป
		check(town.place_building(BuildingTypes.COTTAGE, Vector2i(24, 38)) != null, "a court does not keep the land")
		check(town.courts().court_at(Vector2i(24, 38)) == null, "the taken cells left the court")
	var town := _quarter_town()
	_paint_around(town, Rect2i(24, 38, 1, 1))
	var small := town.courts().court_at(Vector2i(24, 38))
	check(small != null and small.feature in Courts.SMALL_CHOICES, "one open cell gets a small thing")
	_paint_around(town, Rect2i(34, 36, 5, 4))
	check(town.courts().court_at(Vector2i(36, 38)) == null, "twenty open cells are a meadow, not a court")
	town.erase_homes(Town.cells_in(Rect2i(22, 38, 2, 3)))
	check(town.courts().court_at(Vector2i(24, 38)) == null, "a court without walls is gone")


func test_courts_bring_people_together() -> void:
	var sim := _farm_sim()
	var town := sim.town
	town.stock.capacity = 5000
	town.stock.add(Goods.Kind.WOOD, 2000)
	town.stock.add(Goods.Kind.STONE, 2000)
	town.set_era(1)
	var spot := Vector2i(24, 38)
	for cell in Town.cells_in(Rect2i(20, 34, 12, 12)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	_paint_around(town, Rect2i(spot, Vector2i(3, 3)))
	var court := town.courts().court_at(spot + Vector2i.ONE)
	check(court != null and court.feature != Courts.Feature.FIRE, "a court with seats between the homes")
	check(sim.pathfinder.cost_at(court.heart) == Pathfinder.YARD_COST, "people walk around its heart")
	var seats := court.seats.keys()
	for i in 2:
		var who := sim.villagers[i]
		who.drop_task()
		who.position = seats[i]
		who.task = Villager.Task.SIT
		who.work_cell = seats[i]
		who.work_building = 0
		who.work_left = 100.0
	var before := sim.bonds.between(sim.villagers[0], sim.villagers[1])
	sim.bonds.update()
	check(sim.bonds.between(sim.villagers[0], sim.villagers[1]) != before, "two who sit in one court get to know each other")
	# ป่าในลานที่ถูกโค่นเปิดลานใหม่ทันที เกมที่โหลดกลับมาจึงเหมือนกัน
	town.erase_homes(town.quarter.cells())
	for cell in Town.cells_in(Rect2i(spot, Vector2i(3, 3))):
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	_paint_around(town, Rect2i(spot, Vector2i(3, 3)))
	check(town.courts().courts.is_empty(), "trees fill the open place")
	for cell in Town.cells_in(Rect2i(spot, Vector2i(3, 3))):
		sim.world.take(cell, 999)
	check(town.courts().court_at(spot) != null and sim.pathfinder.cost_at(town.courts().court_at(spot).heart) == Pathfinder.YARD_COST, "the court opens when the trees are gone")
	var copy := Simulation.from_data(sim.to_data())
	check(copy.town.courts().in_the_way() == sim.town.courts().in_the_way(), "a loaded town has the same courts")


func test_painted_homes_wait_for_goods_and_spare_a_plan() -> void:
	var town := _quarter_town()
	town.stock.spend({Goods.Kind.WOOD: 2980} as Dictionary[int, int])
	town.quarter.reserve = {Goods.Kind.WOOD: 20}
	town.paint_homes(Town.cells_in(Rect2i(22, 35, 2, 2)))
	town.grow_homes()
	check(town.sites().is_empty(), "wood kept for another building is not used")
	town.quarter.reserve = {}
	town.grow_homes()
	check(town.sites().size() == 1 and town.quarter.waiting().is_empty(), "it starts once the wood is free")
	town.paint_homes(Town.cells_in(Rect2i(24, 35, 6, 4)))
	_raise_homes(town)
	check(not town.quarter.waiting().is_empty() and not town.quarter.still_needs().is_empty(), "the rest waits for wood")
	check(town.stock.amount(Goods.Kind.WOOD) >= 0, "never spends what is not there")


func test_old_cottages_join_a_painted_quarter() -> void:
	var town := _quarter_town()
	var cottage := town.place_building(BuildingTypes.COTTAGE, Vector2i(24, 35))
	town.paint_homes(Town.cells_in(Rect2i(25, 35, 3, 3)))
	_raise_homes(town)
	check(cottage.in_quarter and town.buildings.has(cottage.id), "the cottage became part of the quarter")
	check(town.quarter.waiting().is_empty(), "the quarter around it is complete")


func test_painted_homes_save_and_continue() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 5)
	sim.town.stock.add(Goods.Kind.WOOD, 90)
	sim.town.stock.add(Goods.Kind.STONE, 60)
	var hall := sim.world.size / 2
	var road: Array[Vector2i] = []
	for x in range(-3, 4):
		if sim.town.check_road(hall + Vector2i(x, 2)) == Town.BuildError.OK:
			road.append(hall + Vector2i(x, 2))
	sim.town.place_road(road)
	sim.paint_homes(Town.cells_in(Rect2i(hall + Vector2i(-3, 3), Vector2i(7, 5))))
	sim.settle_homes()
	for i in 900:
		sim.tick()
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(_site_keys(copy.town) == _site_keys(sim.town), "homes look the same after loading")
	for i in 900:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "a loaded quarter goes on the same way")
	check(sim.town.buildings.values().any(func(b: Building) -> bool: return b.in_quarter and b.is_done()), "someone built a painted home")


func test_home_rules() -> void:
	var town := _quarter_town()
	town.paint_homes([Vector2i(22, 35)] as Array[Vector2i])
	check(town.home_sites()[Rect2i(22, 35, 1, 1)].look == HomeRules.HUT, "alone in the grass is a hut")
	town.paint_homes(Town.cells_in(Rect2i(30, 35, 2, 2)))
	town.paint_homes(Town.cells_in(Rect2i(33, 35, 2, 2)))
	town.paint_homes(Town.cells_in(Rect2i(30, 32, 5, 2)))
	check(town.home_sites()[Rect2i(30, 35, 2, 2)].look == HomeRules.HOME, "a home near others is half-timbered")
	town.paint_homes(Town.cells_in(Rect2i(24, 36, 14, 12)))
	var kinds := _looks_in(town)
	check(kinds.count(HomeRules.TOWN) >= 4, "the middle of a wide quarter is a town")
	# ถนนล้อมบ้านสี่ด้าน
	var ring: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(40, 35, 4, 4)):
		if not Rect2i(41, 36, 2, 2).has_point(cell):
			ring.append(cell)
	town.erase_homes(Town.cells_in(Rect2i(38, 35, 8, 6)))
	town.place_road(ring)
	town.paint_homes(Town.cells_in(Rect2i(41, 36, 2, 2)))
	check(town.home_sites()[Rect2i(41, 36, 2, 2)].look == HomeRules.BELFRY, "roads all around make a bell house")
	var farm := town.place_building(BuildingTypes.FARM, Vector2i(21, 25))
	check(farm != null, "a farm")
	town.paint_homes(Town.cells_in(Rect2i(24, 26, 2, 2)))
	check(town.home_sites()[Rect2i(24, 26, 2, 2)].look == HomeRules.MILL, "alone beside a field is a mill")
	town.paint_homes(Town.cells_in(Rect2i(24, 23, 2, 2)))
	check(_looks_in(town).count(HomeRules.MILL) == 1, "mills keep apart")


func test_inn_and_mage() -> void:
	var town := _quarter_town()
	town.place_road(_line(Vector2i(20, 40), Vector2i(34, 40)))
	check(not HomeRules.is_crossing(town, Vector2i(27, 40)), "a straight road is no crossing")
	town.place_road(_line(Vector2i(27, 41), Vector2i(27, 47)))
	check(HomeRules.is_crossing(town, Vector2i(27, 40)), "three ways meet")
	town.paint_homes(Town.cells_in(Rect2i(28, 41, 2, 2)))
	town.paint_homes(Town.cells_in(Rect2i(25, 41, 2, 2)))
	check(_looks_in(town).count(HomeRules.INN) == 1, "one inn at a crossing")
	town.place_road(Town.cells_in(Rect2i(44, 44, 4, 4)))
	check(not HomeRules.is_crossing(town, Vector2i(45, 45)), "a plaza is no crossing")
	var data := town.world.to_data()
	for cell in Town.cells_in(Rect2i(40, 22, 6, 4)):
		data.cells[cell.y * 64 + cell.x] = WorldMap.Terrain.FOREST
	town.world.load_data(data)
	town.paint_homes(Town.cells_in(Rect2i(42, 26, 2, 2)))
	check(town.home_sites()[Rect2i(42, 26, 2, 2)].look == HomeRules.MAGE, "alone at the edge of the forest is a mage")
	town.paint_homes(Town.cells_in(Rect2i(45, 26, 2, 2)))
	check(_looks_in(town).count(HomeRules.MAGE) == 0, "a mage does not live near others")


## ทุ่งโล่งมีแม่น้ำตั้งตรงกว้าง width ช่องที่ x = 38
func _river_town(width: int) -> Town:
	var map := WorldMap.new(Vector2i(64, 64), 1)
	var data := map.to_data()
	data.cells.fill(WorldMap.Terrain.GRASS)
	for cell in Town.cells_in(Rect2i(38, 0, width, 64)):
		data.cells[cell.y * 64 + cell.x] = WorldMap.Terrain.WATER
	map.load_data(data)
	var town := Town.new(map)
	town.stock.capacity = 1000
	return town


func _line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	return Town.road_path(from, to)


func test_roads_curve() -> void:
	var straight := RoadShape.new(_line(Vector2i(2, 2), Vector2i(9, 2)))
	check(range(2, 10).all(func(x: int) -> bool: return straight.spot(Vector2i(x, 2)) == Vector2(x, 2)), "a straight road stays in the middle of its cells")
	var stairs: Array[Vector2i] = [Vector2i(0, 0)]
	Town.freehand(stairs, Vector2i(10, 10))
	check(stairs.size() == 21, "drawn without gaps, got %d" % stairs.size())
	check(range(1, stairs.size()).all(func(i: int) -> bool: return (stairs[i] - stairs[i - 1]).length_squared() == 1), "each step touches the last")
	var slope := RoadShape.new(stairs)
	var off := 0.0
	for i in range(6, 15):
		var at := slope.spot(stairs[i])
		off = maxf(off, absf(at.x - at.y - 0.5) / sqrt(2.0))
	check(off < 0.08, "a staircase becomes a diagonal line, off by %.2f" % off)
	check(stairs.all(func(cell: Vector2i) -> bool: return slope.spot(cell).distance_to(cell) <= RoadShape.MOST + 0.001), "people in the middle of a cell are still on it")
	check(slope.along(stairs[10]).dot(Vector2.ONE.normalized()) > 0.99 or slope.along(stairs[10]).dot(Vector2.ONE.normalized()) < -0.99, "it runs diagonally")
	check(slope.bend(Vector2(stairs[8])) == slope.spot(stairs[8]) and slope.bend(Vector2(30, 3)) == Vector2(30, 3), "people follow the bend")
	var town := _river_town(4)
	town.place_road(_line(Vector2i(30, 30), Vector2i(36, 36)))
	check(town.road_shape().spot(Vector2i(36, 30)) != Vector2(36, 30), "corners are rounded")
	town.place_road(_line(Vector2i(37, 36), Vector2i(41, 36)))
	check(town.road_shape().spot(Vector2i(38, 36)) == Vector2(38, 36), "bridges stay put")


## ผู้เล่นลากทางตามช่องเสมอ ส่วนเส้นอิสระแบบเดิมยังอ่านและวางได้จากโค้ด
func test_player_draws_a_road() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 3)
	for cell in Town.cells_in(Rect2i(2, 2, 34, 12)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var build := BuildController.new()
	var mouse := [Vector2(4.2, 5.1)]
	build.sim = sim
	build.pick = func() -> Vector2i: return Vector2i(mouse[0].round())
	build.pick_point = func() -> Vector2: return mouse[0]
	check(not build.is_free(), "everything goes on the grid")
	build.on_grid = false
	build.select_tool(BuildController.Tool.ROAD)
	build._process(0.1)
	check(build.draws_lines() and build.planned_line().points.size() == 1, "before drawing only one spot shows")
	check(build.marks().size() == 1 and build.marks()[0].has("line"), "it is shown as a round mark")
	build._press()
	for i in range(1, 31):
		mouse[0] = Vector2(4.2 + i * 0.3, 5.1 + sin(i * 0.2) * 2.0)
		build._process(0.1)
	var far := build.planned_line().points[-1]
	check(far.distance_to(mouse[0]) < 0.2, "the line follows the hand")
	for i in range(30, 19, -1):
		mouse[0] = Vector2(4.2 + i * 0.3, 5.1 + sin(i * 0.2) * 2.0)
		build._process(0.1)
	check(build.planned_line().points[-1].distance_to(mouse[0]) < 0.45, "drawing back shortens it")
	check(build.problem_text() == "", "it can be built")
	build._release()
	check(sim.town.lines.size() == 1 and sim.town.road_cells().size() >= 6, "the road is laid as one line")
	check(RoadLine.length_of(sim.town.lines[0].points) < 8.5, "without the part taken back")
	# ลานกว้างและโหมดตามช่องยังวางเป็นช่อง
	build.on_grid = true
	check(build.planned_line() == null, "on the grid there is no free line")
	mouse[0] = Vector2(6, 10)
	build._process(0.1)
	build._press()
	mouse[0] = Vector2(12, 10)
	build._process(0.1)
	build._release()
	check(sim.town.lines.size() == 1 and sim.town.has_road(Vector2i(9, 10)), "a road on the grid is cells only")
	build.free()


## คนเดินซ้ำจนหญ้าเป็นดิน เดินง่ายขึ้น บันทึกได้ และหายเองเมื่อเลิกเดิน
func test_footpaths_appear_and_heal() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 3)
	for cell in Town.cells_in(Rect2i(2, 2, 34, 12)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.place_road([Vector2i(9, 6)] as Array[Vector2i])
	var trails := sim.town.trails
	var walk := func(who: int) -> void:
		for i in 60:
			sim.pathfinder.refresh_trails(sim.town, trails.step(who, Vector2(4.0 + i * 0.2, 6.0), sim.town.is_soft))
	walk.call(1)
	check(not trails.worn.is_empty() and not trails.is_trodden(Vector2i(6, 6)), "one walk only bends the grass")
	for i in 30:
		walk.call(2 + i)
	check(trails.is_trodden(Vector2i(6, 6)) and is_equal_approx(sim.pathfinder.cost_at(Vector2i(6, 6)), Pathfinder.TRAIL_COST), "many walks make a path that is easier")
	check(not trails.is_trodden(Vector2i(9, 6)) and sim.pathfinder.cost_at(Vector2i(9, 6)) == Pathfinder.ROAD_COST, "a road stays a road")
	check(not trails.is_trodden(Vector2i(6, 8)), "grass beside it is untouched")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(again.town.trails.worn == trails.worn and again.town.trails.is_trodden(Vector2i(6, 6)), "footpaths are saved")
	check(is_equal_approx(again.pathfinder.cost_at(Vector2i(6, 6)), Pathfinder.TRAIL_COST), "and still easier after loading")
	for i in Trails.MOST / Trails.FADE + 1:
		sim.pathfinder.refresh_trails(sim.town, trails.fade())
	check(trails.worn.is_empty() and not trails.is_trodden(Vector2i(6, 6)), "unused footpaths grow over")
	check(is_equal_approx(sim.pathfinder.cost_at(Vector2i(6, 6)), Pathfinder.TERRAIN_COSTS[WorldMap.Terrain.GRASS]), "and cost what grass costs")


## ทางที่ลากเองเป็นเส้นโค้งอิสระ ช่องที่เส้นผ่านใช้คิดการเชื่อมต่อ
func test_drawn_roads() -> void:
	var world := WorldMap.new(Vector2i(32, 32), 1, true)
	for cell in Town.cells_in(Rect2i(0, 0, 32, 32)):
		world.set_terrain(cell, WorldMap.Terrain.GRASS)
		world.set_level(cell, 0)
	for y in 32:
		for x: int in [15, 16, 17, 18]:
			world.set_terrain(Vector2i(x, y), WorldMap.Terrain.WATER)
	var town := Town.new(world)
	town.stock.capacity = 9000
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		town.stock.add(kind, 4000)
	var raw := PackedVector2Array([Vector2(4.2, 5.1), Vector2(7.7, 6.4), Vector2(9.3, 10.2), Vector2(12.6, 12.3)])
	var line := town.plan_line(raw, Streets.Way.LOGS, 1.0)
	check(line.points[0].is_equal_approx(raw[0]) and line.points[-1].is_equal_approx(raw[-1]), "the ends stay where they were drawn")
	var path := line.cells()
	for i in range(1, line.points.size()):
		check(line.points[i].distance_to(line.points[i - 1]) < RoadLine.GAP * 1.6, "no gaps in the line")
	for cell in path:
		check(path.size() == 1 or Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return cell + step in path), "cells of a line touch at %s" % cell)
	var before := town.stock.amount(Goods.Kind.WOOD)
	var price: int = town.path_cost(path).get(Goods.Kind.WOOD, 0)
	check(town.lay_line(line), "a line on grass can be built")
	check(town.stock.amount(Goods.Kind.WOOD) == before - price, "a line costs what its cells cost")
	check(path.all(town.has_road) and town.way_of(path[0]) == Streets.Way.LOGS, "the cells are road")
	# คนเดินบนเส้น ไม่ใช่กลางช่อง
	for cell in path:
		check(line.nearest(town.road_shape().spot(cell)).distance_to(town.road_shape().spot(cell)) < 0.2, "people walk on the line at %s" % cell)
	# ปลายที่ลากมาใกล้ทางเดิมต่อกันพอดี
	var branch := town.plan_line(PackedVector2Array([line.nearest(Vector2(8, 8)) + Vector2(0.4, 0.1), Vector2(11, 6)]), Streets.Way.GRAVEL, 1.0)
	check(line.nearest(branch.points[0]).distance_to(branch.points[0]) < 0.1, "an end near a road joins it")
	check(town.lay_line(branch), "a branch can be built")
	# สะพานเอียงข้ามน้ำ
	check(town.draw_road(PackedVector2Array([Vector2(12.6, 12.3), Vector2(16, 14), Vector2(21, 14.6)]), Streets.Way.GRAVEL), "a slanted bridge crosses the water")
	check(town.street_kinds()[Vector2i(16, 14)] == Streets.Kind.BRIDGE, "it is a bridge")
	# บันทึกแล้วโหลด
	var copy := Town.new(world)
	copy.load_data(town.to_data())
	check(copy.lines.size() == town.lines.size() and copy.lines[0].points == town.lines[0].points, "lines are saved")
	check(copy.road_cells().size() == town.road_cells().size(), "their cells too")
	# ลบตรงกลาง เส้นขาดเป็นสองท่อน
	var count := town.lines.size()
	var gone := Vector2i(line.nearest(Vector2(5.8, 5.6)).round())
	check(town.demolish(gone), "a drawn road can be removed")
	check(not town.has_road(gone) and town.lines.size() == count + 1, "it is cut in two")
	for cell in town.road_cells():
		check(town.lines.any(func(one: RoadLine) -> bool: return cell in one.cells()), "no loose cell is left at %s" % cell)


func test_free_buildings() -> void:
	var town := _river_town(1)
	town.stock.add(Goods.Kind.WOOD, 500)
	town.stock.add(Goods.Kind.STONE, 500)
	town.place_road(_line(Vector2i(20, 32), Vector2i(34, 32)))
	check(town.place_building(BuildingTypes.TOWN_HALL, Vector2i(31, 29)) != null, "a town hall")
	var tilt := deg_to_rad(30.0)
	var stock := town.stock.amount(Goods.Kind.WOOD)
	var first := town.place_free(BuildingTypes.STOREHOUSE, Vector2(25.3, 29.7), tilt)
	check(first != null and first.is_free and first.yaw() == tilt and first.middle() == Vector2(25.3, 29.7), "placed where asked, turned as asked")
	check(town.stock.amount(Goods.Kind.WOOD) == stock - BuildingTypes.cost_of(BuildingTypes.STOREHOUSE).get(Goods.Kind.WOOD, 0), "paid once")
	check(first.cells().all(func(cell: Vector2i) -> bool: return town.building_at(cell) == first), "it owns its cells")
	check(first.on_road, "a free building finds the road beside it")
	check(town.place_free(BuildingTypes.STOREHOUSE, Vector2(26.2, 29.2), 0.2) == null, "walls do not cross")
	var beside := first.middle() + Plot.side_of(tilt) * (first.size - 0.02)
	var second := town.place_free(BuildingTypes.STOREHOUSE, beside, tilt)
	check(second != null and not Plot.overlap(first, second), "wall to wall is fine")
	check(town.place_free(BuildingTypes.STOREHOUSE, Vector2(25.3, 32.4), tilt) == null, "not on the road")
	check(not town.check_road(first.cells()[0]) == Town.BuildError.OK, "no road through it")
	var shared := first.cells().filter(func(cell: Vector2i) -> bool: return cell in second.cells())
	town.demolish(first.origin)
	check(not town.buildings.has(first.id) and second.cells().all(func(cell: Vector2i) -> bool: return town.building_at(cell) == second), "the other one keeps its cells (%d shared)" % shared.size())
	check(Town.cells_in(first.footprint()).all(func(cell: Vector2i) -> bool: return cell in second.cells() or town.building_at(cell) == null), "nothing is left behind")
	var plain := town.place_free(BuildingTypes.STOREHOUSE, Vector2(21, 28) + Vector2.ONE * (BuildingTypes.SIZES[BuildingTypes.STOREHOUSE] - 1) / 2.0, PI / 2.0)
	check(plain != null and not plain.is_free and plain.facing == 1, "on the grid it is an ordinary building")
	town.place_decor_free(Decor.FLOWERS, Vector2(28.3, 34.2), 0.7)
	check(town.decor_spot(Vector2i(28, 34)) == Vector2(28.3, 34.2) and town.decor_yaw(Vector2i(28, 34)) == 0.7, "decor stands anywhere in its cell")
	var copy := Town.new(town.world)
	copy.load_data(bytes_to_var(var_to_bytes(town.to_data())))
	var again: Building = copy.buildings[second.id]
	check(again.is_free and again.spot == second.spot and again.heading == second.heading and again.cells() == second.cells(), "saved")
	check(copy.decor_spot(Vector2i(28, 34)) == Vector2(28.3, 34.2) and copy.to_data() == town.to_data(), "decor saved")
	# บ้านในย่านหลีกทางให้อาคารที่เอียง
	town.paint_homes(Town.cells_in(Rect2i(22, 34, 10, 6)))
	town.quarter.settle()
	var over := town.place_free(BuildingTypes.TAVERN, Vector2(26.4, 37.3), 0.4)
	check(over != null, "homes make way")
	for lot in town.quarter.plan.lots:
		check(not Plot.hits(over.middle(), Vector2(over.front()), over.yaw(), lot.middle(), Vector2(lot.front()), lot.yaw(), 0.35), "no home inside the tavern %s" % lot.rect)


func test_siting_follows_the_road() -> void:
	var town := _river_town(1)
	town.stock.add(Goods.Kind.WOOD, 500)
	town.stock.add(Goods.Kind.STONE, 500)
	town.place_road(_line(Vector2i(20, 32), Vector2i(34, 32)))
	var type: StringName = BuildingTypes.STOREHOUSE
	var size: int = BuildingTypes.SIZES[type]
	var south := Siting.snug(town, type, Vector2(26.1, 34.2))
	check(south.facing == 2 and not south.is_free and south.footprint().position.y == 33, "faces the road from below, right beside it")
	var north := Siting.snug(town, type, Vector2(26.4, 30.1))
	check(north.facing == 0 and north.footprint().end.y == 32, "and from above")
	check(Siting.snug(town, type, Vector2(26.4, 24.2)).middle() == Vector2(26.4, 24.2), "far from roads it stays under the mouse")
	town.place_free(type, north.middle(), 0.0)
	var next := Siting.snug(town, type, Vector2(28.1, 30.1))
	check(town.room_for(next) == Town.BuildError.OK and next.middle().distance_to(north.middle()) >= size - 0.11, "slides along to free ground")
	var stairs: Array[Vector2i] = [Vector2i(22, 36)]
	Town.freehand(stairs, Vector2i(30, 44))
	town.place_road(stairs)
	var tilted := Siting.snug(town, type, Vector2(27.5, 38.5))
	check(absf(wrapf(tilted.yaw() + PI * 0.25, -PI, PI)) < 0.1, "turned with the slanted road, %.0f degrees" % rad_to_deg(tilted.yaw()))
	check(town.room_for(tilted) == Town.BuildError.OK and town.is_by_road(tilted), "and it touches the road")


func test_homes_follow_curves() -> void:
	var town := _river_town(1)
	town.stock.add(Goods.Kind.WOOD, 500)
	var road: Array[Vector2i] = [Vector2i(18, 20)]
	Town.freehand(road, Vector2i(34, 36))
	town.place_road(road)
	var beside: Array[Vector2i] = []
	for cell in road:
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(3)):
			if near not in beside and town.quarter.can_paint(near):
				beside.append(near)
	town.paint_homes(beside)
	var plan := town.quarter.plan
	var tilted := plan.lots.filter(func(lot: HomePlan.Lot) -> bool: return lot.is_free)
	check(tilted.size() >= 8, "homes line the slanted road, %d of %d" % [tilted.size(), plan.lots.size()])
	var cores: Dictionary[Vector2i, bool] = {}
	for lot in plan.lots:
		check(lot.cells().all(func(cell: Vector2i) -> bool: return town.quarter.has(cell)), "%s keeps to the paint" % lot.key())
		check(not cores.has(lot.core()), "each lot has a cell of its own %s" % lot.key())
		cores[lot.core()] = true
		for other in plan.lots:
			if other != lot and other.rect.grow(1).intersects(lot.rect):
				check(not Plot.hits(lot.middle(), Vector2(lot.front()), lot.yaw(), other.middle(), Vector2(other.front()), other.yaw(), 0.45), "%s and %s do not cross" % [lot.key(), other.key()])
	town.quarter.settle()
	for home: Building in town.buildings.values():
		home.labor_left = 0.0
	var copy := Town.new(town.world)
	copy.load_data(bytes_to_var(var_to_bytes(town.to_data())))
	check(_site_keys(copy) == _site_keys(town) and copy.to_data() == town.to_data(), "loading keeps every tilted home")
	var before := town.buildings.size()
	town.quarter.replan()
	town.quarter.settle()
	check(town.buildings.size() == before or not town.sites().is_empty(), "planning again changes nothing")


func test_roads_cross_water() -> void:
	var town := _river_town(4)
	check(town.place_building(BuildingTypes.TOWN_HALL, Vector2i(31, 27)) != null, "a town hall")
	var ways := Pathfinder.new(town)
	town.changed.connect(func() -> void: ways.rebuild(town))
	check(not ways.is_reachable(Vector2i(36, 30), Vector2i(43, 30)), "the river parts the land")
	check(town.check_path(_line(Vector2i(39, 20), Vector2i(40, 20))) == Town.BuildError.NO_SHORE, "a bridge starts at the shore")
	var wood := town.stock.amount(Goods.Kind.WOOD)
	check(town.place_road(_line(Vector2i(35, 30), Vector2i(40, 30))), "a pier")
	check(town.stock.amount(Goods.Kind.WOOD) == wood - 3 * BuildingTypes.BRIDGE_COST[Goods.Kind.WOOD], "wood for each cell over water")
	check(town.street_kinds()[Vector2i(40, 30)] == Streets.Kind.PIER, "it does not reach the other side")
	check(town.street_kinds()[Vector2i(37, 30)] == Streets.Kind.STREET, "the way onto the pier is a street")
	check(not ways.is_reachable(Vector2i(36, 30), Vector2i(43, 30)), "a pier is no bridge")
	check(town.place_road(_line(Vector2i(41, 30), Vector2i(44, 30))), "the rest of the bridge")
	check(town.street_kinds()[Vector2i(40, 30)] == Streets.Kind.BRIDGE, "now it is a bridge")
	check(ways.is_reachable(Vector2i(36, 30), Vector2i(43, 30)), "people cross the bridge")
	check(ways.find_path(Vector2i(36, 30), Vector2i(43, 30)).size() == 8, "straight over it")
	check(town.demolish(Vector2i(40, 30)) and not ways.is_reachable(Vector2i(36, 30), Vector2i(43, 30)), "a gap in the bridge")
	check(not ways.way_out(Vector2i(39, 31), town).is_empty(), "someone in the water swims out")
	check(town.demolish(Vector2i(38, 30)) and not town.has_road(Vector2i(39, 30)), "nothing floats in the middle")
	check(town.has_road(Vector2i(41, 30)), "the part at the other shore stays")
	town.stock.spend({Goods.Kind.WOOD: town.stock.amount(Goods.Kind.WOOD)} as Dictionary[int, int])
	check(not town.place_road(_line(Vector2i(37, 40), Vector2i(43, 40))), "no wood, no bridge")
	check(town.place_road(_line(Vector2i(37, 40), Vector2i(37, 44))), "a road on land is free")
	check(town.street_kinds()[Vector2i(37, 42)] == Streets.Kind.QUAY, "a road along the water is a quay")


func test_stone_bridge_and_plaza() -> void:
	var town := _river_town(2)
	town.stock.add(Goods.Kind.WOOD, 800)
	town.stock.add(Goods.Kind.STONE, 800)
	town.place_road(_line(Vector2i(30, 30), Vector2i(44, 30)))
	check(town.street_kinds()[Vector2i(38, 30)] == Streets.Kind.BRIDGE, "far from homes it is made of wood")
	for origin: Vector2i in [Vector2i(36, 31), Vector2i(36, 28), Vector2i(40, 31)]:
		check(town.place_building(BuildingTypes.COTTAGE, origin) != null, "a cottage by the river")
	check(town.street_kinds()[Vector2i(38, 30)] == Streets.Kind.STONE_BRIDGE, "between homes it is made of stone")
	town.place_road(Town.cells_in(Rect2i(20, 20, 6, 6)))
	check(town.street_kinds()[Vector2i(22, 22)] == Streets.Kind.PLAZA, "a wide road is a plaza")
	check(town.street_things().is_empty() or town.street_things().values().all(func(thing: Array) -> bool: return thing[0] != Streets.Thing.FOUNTAIN), "no fountain without neighbours")
	for origin: Vector2i in [Vector2i(20, 18), Vector2i(22, 18), Vector2i(24, 18), Vector2i(26, 20), Vector2i(26, 22), Vector2i(18, 22)]:
		check(town.place_building(BuildingTypes.COTTAGE, origin) != null, "a cottage by the plaza")
	var things := town.street_things()
	check(things.values().filter(func(thing: Array) -> bool: return thing[0] == Streets.Thing.FOUNTAIN).size() == 1, "one fountain")
	for cell in things:
		check(town.street_kinds()[cell] == Streets.Kind.PLAZA, "things stand on the plaza")
	check(town.seats().all(town.is_bench), "seats are benches")


func _looks_in(town: Town) -> Array:
	return town.home_sites().values().map(func(site: HomeSite) -> StringName: return site.look)


func _site_keys(town: Town) -> Dictionary:
	var keys := {}
	for lot in town.home_sites():
		keys[lot] = town.home_sites()[lot].key()
	return keys


## ทุกแบบที่กฎให้ได้ต่อขึ้นได้ในทุกแนวและทุกขนาด ไม่ว่าจะติดบ้านอื่นหรือน้ำด้านไหน
func test_every_home_can_be_built() -> void:
	for rule in HomeRules.RULES:
		check(HomeRules.NAMES.has(rule.look), "a name for %s" % rule.look)
		for size in HomePlan.SHAPES:
			if rule.has("areas") and size.x * size.y not in rule.areas:
				continue
			for style in HomeRules.STYLE_NAMES:
				var site := HomeSite.new()
				site.look = rule.look
				site.style = style
				site.front = size
				site.joined = [0, 0xF0F0, 0x0F00][absi(hash(style)) % 3]
				site.water = 0xF if rule.look in [HomeRules.SHORE, HomeRules.WHEEL] else 0
				var home := HomeBuilder.build(site, 0, 3)
				var box := home.mesh.get_aabb()
				check(box.end.y > 1.8 and box.end.y < 9.0, "%s %s has a roof" % [rule.look, size])
				# พุ่มของต้นไม้ใหญ่แผ่เลยที่ดินได้
				var reach := 1.4 if rule.look == HomeRules.TREE else 0.85
				check(maxf(-box.position.x, box.end.x) < size.x + reach and -box.position.z < size.y + reach, "%s %s %s stays on its lot %s" % [rule.look, size, style, box])


func test_buildings_face_the_road() -> void:
	var town := _grass_town()
	town.stock.capacity = 1000
	town.stock.add(Goods.Kind.WOOD, 500)
	var origin := Vector2i(29, 29)
	var sides: Array[Vector2i] = [Vector2i(29, 31), Vector2i(31, 29), Vector2i(29, 28), Vector2i(28, 29)]
	var house := town.place_building(BuildingTypes.COTTAGE, origin)
	check(house.facing == 0, "faces south without a road")
	for side in 4:
		town.place_road([sides[side]])
		check(house.facing == side, "faces road on side %d, got %d" % [side, house.facing])
		town.demolish(sides[side])
	# ผู้เล่นหมุนเองแล้วถนนไม่เปลี่ยนทิศ
	var turned := town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 32), 2)
	town.place_road([Vector2i(32, 34)])
	check(turned.facing == 2, "keeps the direction the player chose")
	var data := town.to_data()
	var loaded := Town.new(town.world)
	loaded.load_data(data)
	check(loaded.buildings[turned.id].facing == 2, "direction is saved")
	for saved: Dictionary in data.buildings:
		saved.erase("turned")
	loaded.load_data(data)
	check(loaded.buildings[turned.id].facing == 0, "older saves face the road")


func test_map_is_deterministic() -> void:
	var a := WorldMap.new(Vector2i(64, 64), 5)
	var b := WorldMap.new(Vector2i(64, 64), 5)
	var c := WorldMap.new(Vector2i(64, 64), 6)
	var differs := false
	var same := true
	for y in 64:
		for x in 64:
			var cell := Vector2i(x, y)
			same = same and a.terrain_at(cell) == b.terrain_at(cell)
			differs = differs or a.terrain_at(cell) != c.terrain_at(cell)
	check(same, "same seed gives same map")
	check(differs, "different seed gives different map")


func test_default_map_has_resources_and_clearing() -> void:
	var map := WorldMap.new(Vector2i(64, 64), 1)
	var counts := {}
	for y in 64:
		for x in 64:
			var terrain := map.terrain_at(Vector2i(x, y))
			counts[terrain] = counts.get(terrain, 0) + 1
	for terrain: int in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK, WorldMap.Terrain.WATER]:
		check(counts.get(terrain, 0) >= 50, "terrain %d has enough cells: %d" % [terrain, counts.get(terrain, 0)])
	for y in range(28, 36):
		for x in range(28, 36):
			check(map.terrain_at(Vector2i(x, y)) == WorldMap.Terrain.GRASS, "clearing at %d,%d" % [x, y])


## แผนที่มีเนินที่ใช้ทดสอบหลายข้อ
func _hilly(map_seed := 3) -> WorldMap:
	return WorldMap.new(Vector2i(64, 64), map_seed, true)


func test_hilly_maps_are_well_formed() -> void:
	for map_seed: int in [1, 3, 4, 8]:
		var map := _hilly(map_seed)
		check(map.is_hilly(), "map %d has high ground" % map_seed)
		check(map.to_data() == _hilly(map_seed).to_data(), "map %d is the same every time" % map_seed)
		var kinds := {}
		for cell in Town.cells_in(Rect2i(Vector2i.ZERO, map.size)):
			var kind := map.terrain_at(cell)
			kinds[kind] = kinds.get(kind, 0) + 1
			if Vector2(cell - map.size / 2).length() < 9.0:
				check(map.level_at(cell) == 0 and map.is_plain(cell) or kind == WorldMap.Terrain.WATER, "map %d: the middle is flat at %s" % [map_seed, cell])
			# พื้นที่ราบกับน้ำต้องราบทั้งช่อง ของที่ต่ำกว่าเพื่อนบ้านจึงเป็นหน้าผาหรือทางลาดเสมอ
			if not map.is_plain(cell):
				continue
			for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
				if map.in_bounds(near) and map.terrain_at(near) != WorldMap.Terrain.PEAK and map.terrain_at(near) != WorldMap.Terrain.WATER:
					check(map.level_at(near) <= map.level_at(cell), "map %d: nothing rises straight out of flat ground at %s" % [map_seed, cell])
		check(kinds.get(WorldMap.Terrain.PEAK, 0) > 40, "map %d has a mountain" % map_seed)
		check(kinds.get(WorldMap.Terrain.SLOPE, 0) >= 4, "map %d has ramps" % map_seed)
		for slope in Town.cells_in(Rect2i(Vector2i.ZERO, map.size)):
			if map.terrain_at(slope) == WorldMap.Terrain.SLOPE:
				check(map.uphill(slope) != Vector2i.ZERO, "map %d: ramp %s leads up" % [map_seed, slope])


func test_high_ground_is_reachable() -> void:
	for map_seed: int in [3, 8]:
		var town := Town.new(_hilly(map_seed))
		var paths := Pathfinder.new(town)
		var walked := 0
		var high := 0
		for cell in Town.cells_in(Rect2i(Vector2i.ZERO, town.world.size)):
			if town.world.is_plain(cell) and town.world.level_at(cell) > 0:
				high += 1
				walked += int(paths.is_reachable(town.world.size / 2, cell))
		check(high > 200, "map %d has room to build on the hills: %d" % [map_seed, high])
		check(walked > high * 0.7, "map %d: ramps lead to the hills: %d of %d" % [map_seed, walked, high])


## ช่องที่ผิดกติกาของที่สูง: พื้นต่างระดับชนกันโดยไม่มีหน้าผา หน้าผาที่ไม่ติดที่สูง หรือทางลาดที่ขึ้นไม่ได้
func _land_faults(world: WorldMap) -> Array[Vector2i]:
	var faults: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		var kind := world.terrain_at(cell)
		if kind in [WorldMap.Terrain.PEAK, WorldMap.Terrain.WATER]:
			continue
		var highest := 0
		var is_steep := false
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
			if world.in_bounds(near) and world.terrain_at(near) != WorldMap.Terrain.PEAK:
				highest = maxi(highest, world.level_at(near))
				is_steep = is_steep or absi(world.level_at(near) - world.level_at(cell)) > 1 and not world.is_water(near)
		var is_under := highest > world.level_at(cell)
		if is_steep or (kind == WorldMap.Terrain.SLOPE and world.uphill(cell) == Vector2i.ZERO) \
				or (kind != WorldMap.Terrain.SLOPE and is_under != (kind == WorldMap.Terrain.CLIFF)):
			faults.append(cell)
	return faults


## หญ้านุ่มแทนหญ้าเดิมทุกชนิด ไม่หนักกว่าเดิมเกินควร และอยู่ในช่องของตัวเอง (T141)
func test_soft_grass() -> void:
	for kind in SoftGrass.KINDS:
		var blades := Look.mesh(kind)
		var box := blades.get_aabb()
		check(blades.get_faces().size() / 3 <= (192 if String(kind).begins_with("far_") else 624), "%s stays light" % kind)
		check(box.position.x > -1.6 and box.end.x < 1.6 and box.position.z > -1.6 and box.end.z < 1.6, "%s stays by its cell" % kind)
		check(box.end.y > 0.4 and box.end.y < 0.95, "%s is knee high" % kind)
	check(Look.mesh(&"p_grass_tall").get_aabb().end.y > Look.mesh(&"p_grass").get_aabb().end.y, "tall grass is taller")


## แผนที่ใหญ่แบ่งโซน: ที่ราบลุ่มอยู่กลาง มีภูเขาหิมะ ที่ราบสูง เนินป่า และที่ชุ่มน้ำครบ แม่น้ำไหลจากที่สูงถึงที่ต่ำ (T140)
func test_big_maps_have_zones() -> void:
	var size := Vector2i(128, 128)
	check(not _hilly().has_zones() and _hilly().zone_at(Vector2i(5, 5)) == Biomes.Kind.PLAIN, "small maps are one plain")
	var layouts: Dictionary[int, bool] = {}
	for map_seed: int in [1, 4, 7]:
		var map := WorldMap.new(size, map_seed, true, true)
		check(MapFinder.is_good(map), "map %d is a good place" % map_seed)
		check(_land_faults(map).is_empty(), "map %d is well formed: %s" % [map_seed, _land_faults(map)])
		var counts: Dictionary[int, int] = {}
		for cell in Town.cells_in(Rect2i(Vector2i.ZERO, size)):
			var zone := map.zone_at(cell)
			counts[zone] = counts.get(zone, 0) + 1
			if zone == Biomes.Kind.LAKE and not map.is_water(cell):
				check(false, "the lake is all water at %s" % cell)
		for zone: int in [Biomes.Kind.WETLAND, Biomes.Kind.PLAIN, Biomes.Kind.FOREST, Biomes.Kind.PLATEAU, Biomes.Kind.SNOW]:
			check(counts.get(zone, 0) > 300, "map %d has room for zone %s" % [map_seed, Biomes.NAMES[zone]])
		check(map.zone_at(map.heart) == Biomes.Kind.PLAIN and map.level_at(map.heart) == 0 and map.is_plain(map.heart), "the village starts on the plain")
		layouts[hash(map.to_data().zones)] = true
	check(layouts.size() == 3, "every map is laid out differently")
	var sim := Simulation.new(size, 4, true, true)
	check(sim.world.to_data() == WorldMap.new(size, 4, true, true).to_data(), "the same number gives the same map")
	sim.go_simple()
	sim.simple.clear_old_things()
	var loaded := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(loaded.world.has_zones() and loaded.world.to_data() == sim.world.to_data(), "zones are saved")
	var old := sim.to_data()
	old.world.erase("zones")
	check(not Simulation.from_data(old).world.has_zones(), "saves from before zones are one plain")
	# โซนเป็นแค่หน้าตา วางทางได้ทุกโซน
	for zone: int in [Biomes.Kind.WETLAND, Biomes.Kind.FOREST, Biomes.Kind.PLATEAU, Biomes.Kind.SNOW]:
		var open := Town.cells_in(Rect2i(Vector2i.ZERO, size)).filter(func(cell: Vector2i) -> bool:
			return sim.world.zone_at(cell) == zone and sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS and sim.town.check_road(cell) == Town.BuildError.OK)
		check(not open.is_empty(), "a path can be laid in zone %s" % Biomes.NAMES[zone])
	var soils := Soils.new(sim.town)
	var snow := Town.cells_in(Rect2i(Vector2i.ZERO, size)).filter(func(cell: Vector2i) -> bool:
		return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(4)).all(func(near: Vector2i) -> bool: return sim.world.in_bounds(near) and sim.world.zone_at(near) == Biomes.Kind.SNOW))
	check(not snow.is_empty() and is_equal_approx(soils.texture.get_image().get_pixelv(snow[0] + Vector2i.ONE * Soils.PAD).g, 1.0) if DisplayServer.get_name() != "headless" else true, "the picture knows the zones")


func test_raising_and_lowering_land() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var town := sim.town
	town.stock.capacity = 2000
	town.stock.add(Goods.Kind.STONE, 1500)
	town.stock.add(Goods.Kind.WOOD, 1500)
	var spot := Vector2i(25, 27)
	var patch := Town.cells_in(Rect2i(spot, Vector2i(4, 4)))
	for cell in Town.cells_in(Rect2i(spot, Vector2i(4, 4)).grow(3)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var stone := town.stock.amount(Goods.Kind.STONE)
	check(not sim.world.is_hilly(), "an old flat map")
	check(sim.work_land(patch, Earthworks.Work.RAISE, 0) == Earthworks.Problem.OK, "a small hill")
	check(town.stock.amount(Goods.Kind.STONE) == stone - 16 * 2, "it costs stone for each cell")
	check(sim.world.level_at(spot) == 1 and sim.world.is_plain(spot), "the top is flat ground")
	check(sim.world.terrain_at(spot - Vector2i.ONE) == WorldMap.Terrain.CLIFF, "cliffs all around")
	check(_land_faults(sim.world).is_empty(), "the land is well formed")
	check(not sim.pathfinder.is_reachable(sim.world.size / 2 + Vector2i(3, 3), spot), "nobody climbs a cliff")
	check(town.place_road([spot + Vector2i(1, 5), spot + Vector2i(1, 4), spot + Vector2i(1, 3)] as Array[Vector2i]), "stairs up the new hill")
	check(sim.pathfinder.is_reachable(sim.world.size / 2 + Vector2i(3, 3), spot), "people climb the stairs")
	check(town.check_building(BuildingTypes.COTTAGE, spot) == Town.BuildError.OK, "a house fits on the hill")
	check(Earthworks.check(town, spot + Vector2i(1, 2), Earthworks.Work.RAISE, 1) != Earthworks.Problem.OK, "the hill cannot grow over its own edge")
	check(sim.work_land(patch, Earthworks.Work.LOWER, 1) == Earthworks.Problem.OK, "lowering what is free")
	check(sim.world.level_at(spot + Vector2i(1, 3)) == 1, "the top of the stairs stays")
	check(town.is_stairs(spot + Vector2i(1, 4)) and sim.world.uphill(spot + Vector2i(1, 4)) != Vector2i.ZERO, "and the stairs still lead up")
	check(_land_faults(sim.world).is_empty(), "still well formed")
	town.demolish(spot + Vector2i(1, 4))
	town.demolish(spot + Vector2i(1, 3))
	sim.work_land(patch, Earthworks.Work.LOWER, 1)
	check(not sim.world.is_hilly() and _land_faults(sim.world).is_empty(), "all flat again")


func test_digging_ponds_and_waterfalls() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var town := sim.town
	town.stock.capacity = 2000
	town.stock.add(Goods.Kind.STONE, 1500)
	town.stock.add(Goods.Kind.WOOD, 1500)
	var spot := Vector2i(24, 26)
	for cell in Town.cells_in(Rect2i(spot, Vector2i(5, 5)).grow(3)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.work_land(Town.cells_in(Rect2i(spot, Vector2i(5, 5))), Earthworks.Work.RAISE, 0)
	check(sim.work_land([spot + Vector2i(2, 2), spot + Vector2i(2, 3)] as Array[Vector2i], Earthworks.Work.DIG, 1) == Earthworks.Problem.OK, "a pond on the hill")
	check(Earthworks.check(town, spot, Earthworks.Work.DIG) == Earthworks.Problem.WOULD_SPILL, "no water on a corner")
	check(sim.work_land([spot + Vector2i(2, 4)] as Array[Vector2i], Earthworks.Work.DIG, 1) == Earthworks.Problem.OK, "to the edge")
	check(sim.world.is_fall(spot + Vector2i(2, 4)) and sim.world.is_fall(spot + Vector2i(2, 5)), "it falls down the cliff")
	check(sim.world.level_at(spot + Vector2i(2, 5)) == 0, "into a pool below")
	check(_land_faults(sim.world).is_empty(), "the land is well formed")
	check(Earthworks.check(town, spot + Vector2i(3, 3), Earthworks.Work.LOWER, 1) == Earthworks.Problem.NEAR_WATER, "the bank stays")
	check(sim.work_land([spot + Vector2i(2, 5)] as Array[Vector2i], Earthworks.Work.FILL, 0) == Earthworks.Problem.OK, "filling the pool")
	check(sim.world.terrain_at(spot + Vector2i(2, 5)) == WorldMap.Terrain.CLIFF and sim.world.is_plain(spot + Vector2i(2, 4)), "the whole fall is gone")
	check(_land_faults(sim.world).is_empty(), "still well formed")
	# เนินที่ไม่มีบันไดหน้าศาลากลางไม่นับว่าปิดเมือง คนใหม่ยังเข้ามาถึง
	var door := sim.world.size / 2 + Vector2i(3, 3)
	check(sim.work_land(Town.cells_in(Rect2i(door, Vector2i(3, 3))), Earthworks.Work.RAISE, 0) == Earthworks.Problem.OK, "a hill by the town hall")
	check(sim.pathfinder.is_cut_off(door) and not sim.pathfinder.is_cut_off(sim.pathfinder.in_town(door)), "the way in goes around it")
	check(sim.pathfinder.is_reachable(sim.take_in().cell(), sim.pathfinder.in_town(door)), "a newcomer can walk to town")
	# คูรอบเมืองทั้งหมดไม่ได้
	var moat: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if cell.x < 2 or cell.y < 2 or cell.x > 61 or cell.y > 61:
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
			moat.append(cell)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(town)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 7000)
	var before := sim.world.to_data()
	check(sim.work_land(moat, Earthworks.Work.DIG, 0) == Earthworks.Problem.WOULD_SHUT_IN, "the town keeps a way in")
	check(sim.world.to_data() == before, "and nothing changes")


## ปรับที่ดินมั่วๆ บนแผนที่มีเนิน กติกาต้องไม่พัง และคนต้องไม่ติดอยู่ในหน้าผา
func test_random_earthworks_keep_the_land_sound() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	sim.raids.peaceful = true
	var town := sim.town
	town.stock.capacity = 90000
	town.stock.add(Goods.Kind.STONE, 80000)
	town.stock.add(Goods.Kind.WOOD, 80000)
	check(_land_faults(sim.world).is_empty(), "a new map is well formed: %s" % [_land_faults(sim.world).slice(0, 4)])
	check(Earthworks._mend(sim.world, {Vector2i(32, 32): true} as Dictionary[Vector2i, bool]).is_empty(), "nothing to mend")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var done := {}
	for i in 160:
		var at := Vector2i(rng.randi_range(2, 60), rng.randi_range(2, 60))
		if i % 2 == 0:
			at = sim.world.size / 2 + Vector2i(rng.randi_range(-12, 12), rng.randi_range(-12, 12))
		var cells := Town.cells_in(Rect2i(at, Vector2i(rng.randi_range(1, 4), rng.randi_range(1, 4))))
		var work := rng.randi_range(0, 3) as Earthworks.Work
		var base := Earthworks.base_of(town, at, cells, work)
		if sim.work_land(cells, work, base) == Earthworks.Problem.OK:
			done[work] = done.get(work, 0) + 1
			var faults := _land_faults(sim.world)
			check(faults.is_empty(), "work %d at %s breaks the land at %s" % [work, at, faults.slice(0, 4)])
			if not faults.is_empty():
				break
		sim.tick()
	check(done.size() == 4, "every kind of work was tried: %s" % done)
	for villager in sim.villagers:
		check(sim.pathfinder.is_walkable(villager.cell()), "%s stands on open ground" % villager.name)
	var loaded := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	for i in 100:
		sim.tick()
		loaded.tick()
	check(loaded.to_data() == sim.to_data(), "a reshaped town goes on the same after loading")


## หน้าผาตรงที่ทำบันไดได้ใกล้กลางแผนที่
func _straight_cliff(town: Town) -> Vector2i:
	var best := Vector2i(-1, -1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, town.world.size)):
		var up := town.world.uphill(cell)
		if town.world.terrain_at(cell) == WorldMap.Terrain.CLIFF and town.check_road(cell) == Town.BuildError.OK \
				and town.check_road(cell - up) == Town.BuildError.OK and town.check_road(cell + up) == Town.BuildError.OK \
				and (best.x < 0 or (cell - town.world.size / 2).length() < (best - town.world.size / 2).length()):
			best = cell
	return best


func test_stairs_climb_cliffs() -> void:
	var town := Town.new(_hilly())
	town.stock.add(Goods.Kind.STONE, 100)
	var cliff := _straight_cliff(town)
	var up := town.world.uphill(cliff)
	var path: Array[Vector2i] = [cliff - up, cliff, cliff + up]
	var before := Pathfinder.new(town)
	check(not before.is_walkable(cliff), "nobody walks through a cliff")
	check(town.path_cost(path) == BuildingTypes.STAIRS_COST, "only the cliff cell costs stone")
	var stone := town.stock.amount(Goods.Kind.STONE)
	check(town.place_road(path), "stairs are built with the road")
	check(town.is_stairs(cliff) and not town.is_stairs(cliff + up), "the cliff cell is stairs")
	check(town.stock.amount(Goods.Kind.STONE) == stone - BuildingTypes.STAIRS_COST[Goods.Kind.STONE], "stairs use stone")
	var after := Pathfinder.new(town)
	check(after.find_path(cliff - up, cliff + up).size() <= 3, "people take the stairs")
	check(town.check_building(BuildingTypes.COTTAGE, cliff) != Town.BuildError.OK, "no house on a cliff")
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, town.world.size)):
		if town.world.terrain_at(cell) == WorldMap.Terrain.CLIFF and town.world.uphill(cell) == Vector2i.ZERO:
			check(town.check_road(cell) == Town.BuildError.TOO_STEEP, "a corner is too steep for stairs")
			break


func test_hilly_town_saves_and_old_bridges() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	check(not sim.world.old_bridges.is_empty(), "the river has an old bridge")
	for bridge in sim.world.old_bridges:
		for cell: Vector2i in bridge:
			check(sim.town.has_road(cell), "the old bridge stands at %s" % cell)
	for i in 200:
		sim.tick()
	var loaded := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(loaded.world.is_hilly() and loaded.to_data() == sim.to_data(), "high ground is saved")
	var old := sim.to_data()
	old.world.erase("levels")
	check(not Simulation.from_data(old).world.is_hilly(), "saves from before the hills are flat")


func test_relief_follows_the_levels() -> void:
	var town := Town.new(_hilly())
	town.stock.add(Goods.Kind.STONE, 100)
	var relief := Relief.new(town)
	var wrong := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, town.world.size)):
		if town.world.is_plain(cell):
			for corner: Vector2 in [Vector2.ZERO, Vector2(0.45, 0.45), Vector2(-0.45, 0.45)]:
				wrong += int(absf(relief.height_at(Vector2(cell) + corner) - town.world.level_at(cell) * Relief.RISE) > 0.01)
	check(wrong == 0, "flat cells are flat in the picture: %d wrong" % wrong)
	var cliff := _straight_cliff(town)
	var up := town.world.uphill(cliff)
	town.place_road([cliff - up, cliff, cliff + up] as Array[Vector2i])
	check(relief.refresh() == [cliff], "new stairs change the ground there")
	check(absf(relief.height_at(cliff) - (town.world.level_at(cliff) + 0.5) * Relief.RISE) < 0.05, "the middle of the stairs is half way up")
	check(relief.refresh().is_empty(), "nothing changes twice")
	# เมาส์ชี้บนเนินได้ช่องที่เห็น
	Grid3D.relief = relief
	var goal := Grid3D.to_world(cliff + up * 2)
	var from := goal + Vector3(14, 30, 14)
	check(Grid3D.ground_point(from, (goal - from).normalized()).distance_to(goal) < 0.05, "the mouse finds high ground")
	Grid3D.relief = null


func test_land_brush_redoes_only_around() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	sim.town.stock.capacity = 9000
	sim.town.stock.add(Goods.Kind.WOOD, 8000)
	sim.town.stock.add(Goods.Kind.STONE, 8000)
	var soils := Soils.new(sim.town)
	var relief := Relief.new(sim.town, soils)
	var tried := 0
	for work: Earthworks.Work in [Earthworks.Work.RAISE, Earthworks.Work.DIG]:
		var spots := Town.cells_in(Rect2i(10, 10, 44, 44)).filter(func(cell: Vector2i) -> bool: return (cell.x + cell.y * 3) % 7 == 0)
		for spot: Vector2i in spots:
			var cells: Array[Vector2i] = []
			cells.assign(Town.cells_in(Rect2i(spot, Vector2i(3, 3))))
			if sim.work_land(cells, work, sim.world.level_at(spot)) == Earthworks.Problem.OK:
				relief.reshape(cells, soils.reshape(cells))
				tried += 1
				break
	check(tried == 2, "raised and dug: %d" % tried)
	_check_same_ground(sim, soils, relief, "the brush")
	# คนขุดทีละช่อง: ไม่มีน้ำเปลี่ยน คิดใหม่แคบกว่าเดิม
	var dry := 0
	for spot in Town.cells_in(Rect2i(8, 8, 48, 48)):
		if dry >= 25 or (spot.x * 5 + spot.y * 3) % 11 != 0:
			continue
		var cells: Array[Vector2i] = [spot]
		var is_by_water := Town.cells_in(Rect2i(spot, Vector2i.ONE).grow(1)).any(sim.world.is_water)
		if not is_by_water and sim.work_land(cells, Earthworks.Work.RAISE if dry % 3 else Earthworks.Work.LOWER, sim.world.level_at(spot)) == Earthworks.Problem.OK:
			relief.reshape(cells, soils.reshape(cells, false), false)
			dry += 1
	check(dry > 10, "single dry cells were shaped: %d" % dry)
	_check_same_ground(sim, soils, relief, "one dry cell at a time")
	# ทางเดินที่ดูใหม่เฉพาะช่องที่เปลี่ยน ต้องเท่ากับที่คิดใหม่ทั้งแผนที่
	var walked := _walk_costs(sim)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(sim.town)
	check(walked == _walk_costs(sim), "looking again only at the shaped cells gives the same ways to walk")


func _walk_costs(sim: Simulation) -> PackedFloat32Array:
	var costs := PackedFloat32Array()
	var home := sim.pathfinder.in_town(sim.world.heart + Vector2i(3, 3))
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		costs.append(-1.0 if sim.pathfinder._grid.is_point_solid(cell) else sim.pathfinder._grid.get_point_weight_scale(cell))
		costs.append(float(sim.pathfinder.is_reachable(home, cell)))
	return costs


func _check_same_ground(sim: Simulation, soils: Soils, relief: Relief, how: String) -> void:
	var fresh := Soils.new(sim.town)
	var whole := Relief.new(sim.town, soils)
	var wrong := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		wrong += int(absf(fresh.sand_at(cell) - soils.sand_at(cell)) > 0.01)
		wrong += int(absf(whole.height_at(cell) - relief.height_at(cell)) > 0.01)
	check(wrong == 0, "redoing the land around %s gives the same land as redoing all of it: %d wrong" % [how, wrong])


func test_soils_make_the_land_varied() -> void:
	var town := Town.new(_hilly())
	var soils := Soils.new(town)
	var again := Soils.new(town)
	check(soils.knolls.size() > 5, "low hills: %d" % soils.knolls.size())
	check(soils.knolls.size() == again.knolls.size() and soils.brooks.size() == again.brooks.size(), "the same land every time")
	var center := Vector2(town.world.size - Vector2i.ONE) / 2.0
	var wrong := 0
	for knoll in soils.knolls:
		wrong += int(knoll.middle.distance_to(center) - knoll.reach < Soils.CLEARING - 0.1)
		for cell in Town.cells_in(Rect2i(Vector2i(knoll.middle.round()), Vector2i.ONE).grow(ceili(knoll.reach))):
			wrong += int(knoll.rise_at(cell) > 0.05 and not town.world.is_plain(cell))
	check(wrong == 0, "low hills stand on dry flat land away from the middle: %d wrong" % wrong)
	for brook in soils.brooks:
		check(town.is_water(Vector2i(brook.points[-1].round())), "a brook ends in water")
		for i in brook.points.size() - 1:
			wrong += int(brook.points[i].distance_to(brook.points[i + 1]) > Brooks.BEAT * 1.6)
	check(wrong == 0, "brooks do not jump")
	# ปลูกบ้านบนเนินแล้วเนินราบลง รื้อแล้วกลับมา
	var relief := Relief.new(town, soils)
	var knoll: Soils.Knoll = soils.knolls.filter(func(one: Soils.Knoll) -> bool: return one.radius > 3.0)[0]
	var cell := Vector2i(knoll.middle.round())
	var flat := town.world.level_at(cell) * Relief.RISE
	check(relief.height_at(cell) > flat + 0.5, "a low hill is higher than the plain")
	var before := relief.height_at(cell)
	town.stock.add(Goods.Kind.WOOD, 100)
	town.stock.add(Goods.Kind.STONE, 100)
	town.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.place_decor(Decor.FLOWERS, cell)
	check(town.decor_at(cell) == Decor.FLOWERS, "something stands on the hill")
	var changed := soils.settle()
	check(cell in changed, "the hill is levelled")
	relief.settle(changed)
	check(before - relief.height_at(cell) > 0.4 or soils.knolls.any(func(one: Soils.Knoll) -> bool: return not one.is_levelled and one.rise_at(cell) > 0.0), "the hill is gone under it")
	check(soils.settle().is_empty(), "nothing changes twice")


func test_the_land_rolls() -> void:
	var town := Town.new(_hilly())
	var soils := Soils.new(town)
	var relief := Relief.new(town, soils)
	var low := INF
	var high := -INF
	var hills: Dictionary[Vector2i, bool] = {}
	for knoll in soils.knolls:
		for cell in Town.cells_in(Rect2i(Vector2i(knoll.middle.round()), Vector2i.ONE).grow(ceili(knoll.reach) + 1)):
			hills[cell] = true
	var raised := 0
	var steep := 0
	var tilted := 0
	var inland := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, town.world.size)):
		if Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).all(func(near: Vector2i) -> bool: return town.is_water(near) and town.world.level_at(near) == 0):
			raised += int(relief.height_at(cell) > 0.2)
		if not town.world.is_plain(cell) or town.world.level_at(cell) != 0 or soils.water_near(cell) < 4.0 or soils.cliff_near(cell) < 5.0:
			continue
		if hills.has(cell):
			continue
		inland += 1
		low = minf(low, relief.height_at(cell))
		high = maxf(high, relief.height_at(cell))
		var at := Vector2(cell)
		var slope := Vector2(relief.height_at(at + Vector2(0.5, 0)) - relief.height_at(at - Vector2(0.5, 0)), relief.height_at(at + Vector2(0, 0.5)) - relief.height_at(at - Vector2(0, 0.5))).length() / Grid3D.CELL
		steep += int(slope > 0.62)
		tilted += int(slope > 0.05)
	check(high - low > 0.9 and inland > 100, "open land goes up and down: %.2f to %.2f over %d" % [low, high, inland])
	check(tilted > inland * 0.6, "most of it leans a little: %d of %d" % [tilted, inland])
	check(raised == 0, "the sea stays level: %d" % raised)
	check(steep == 0, "nowhere too steep to build on: %d" % steep)
	# ใต้อาคารใหญ่เป็นลานราบที่ระดับของตัวเอง ไม่ใช่ที่ระดับน้ำ
	town.stock.add(Goods.Kind.WOOD, 100)
	town.stock.add(Goods.Kind.STONE, 100)
	var middle := town.world.size / 2
	var yard: Building = null
	for spot in Town.cells_in(Rect2i(middle - Vector2i(6, 6), Vector2i(12, 12))):
		yard = town.place_building(BuildingTypes.STOREHOUSE, spot)
		if yard:
			break
	check(yard != null, "a storehouse stands")
	var changed := relief.level_lots()
	check(yard.origin in changed, "its ground changes")
	relief.settle(changed)
	var levels: Array[float] = []
	for cell in yard.cells():
		levels.append(relief.height_at(cell))
	check(levels.max() - levels.min() < 0.05, "its ground is level: %s" % [levels])
	check(levels.max() > 0.3, "and not down at the water: %s at %s" % [levels, yard.origin])
	check(relief.level_lots().is_empty(), "levelled once")
	var whole := Relief.new(town, soils)
	check(absf(whole.height_at(yard.origin) - relief.height_at(yard.origin)) < 0.01, "the same land after loading")


func test_out_of_bounds() -> void:
	var map := WorldMap.new(Vector2i(8, 6), 1)
	check(map.in_bounds(Vector2i(7, 5)), "last cell is inside")
	check(not map.in_bounds(Vector2i(8, 5)), "x limit")
	check(not map.in_bounds(Vector2i(-1, 0)), "negative")
	check(map.terrain_at(Vector2i(-1, 0)) == WorldMap.Terrain.WATER, "outside is water")


func _grass_town() -> Town:
	# แผนที่เล็กที่ลานโล่งครอบคลุมช่อง 28-35 แน่นอน
	return Town.new(WorldMap.new(Vector2i(64, 64), 1))


func test_buildings_cannot_overlap() -> void:
	var town := _grass_town()
	var house := town.place_building(BuildingTypes.COTTAGE, Vector2i(30, 30))
	check(house != null, "first house placed")
	check(town.building_at(Vector2i(31, 31)) == house, "footprint covers far corner")
	check(town.building_at(Vector2i(32, 31)) == null, "footprint ends")
	check(town.place_building(BuildingTypes.COTTAGE, Vector2i(31, 31)) == null, "overlap refused")
	check(town.buildings.size() == 1, "refused building not stored")
	check(town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 30)) != null, "side by side allowed")
	check(not town.place_road([Vector2i(30, 30)]), "road on building refused")


func test_terrain_and_bounds_block_building() -> void:
	var town := _grass_town()
	check(town.check_cell(Vector2i(64, 0)) == Town.BuildError.OUT_OF_BOUNDS, "outside refused")
	check(town.check_building(BuildingTypes.FARM, Vector2i(62, 62)) != Town.BuildError.OK, "partly outside refused")
	for y in 64:
		for x in 64:
			var cell := Vector2i(x, y)
			var grass := town.world.terrain_at(cell) == WorldMap.Terrain.GRASS
			check((town.check_cell(cell) == Town.BuildError.OK) == grass, "terrain rule at %s" % cell)


func test_road_is_all_or_nothing() -> void:
	var town := _grass_town()
	town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 30))
	check(not town.place_road(Town.road_path(Vector2i(29, 30), Vector2i(34, 30))), "blocked road refused")
	check(town.road_cells().is_empty(), "nothing placed")
	check(town.place_road(Town.road_path(Vector2i(29, 30), Vector2i(31, 30))), "clear road placed")
	check(town.place_road(Town.road_path(Vector2i(31, 30), Vector2i(31, 33))), "may overlap old road")
	check(town.road_cells().size() == 6, "no duplicate cells")


func test_road_path_shape() -> void:
	for to: Vector2i in [Vector2i(5, 2), Vector2i(-2, 6), Vector2i(-4, -4), Vector2i(0, 3), Vector2i.ZERO]:
		var path := Town.road_path(Vector2i.ZERO, to)
		check(path[0] == Vector2i.ZERO and path[-1] == to, "ends of path to %s" % to)
		check(path.size() == absi(to.x) + absi(to.y) + 1, "length of path to %s" % to)
		for i in range(1, path.size()):
			var step := path[i] - path[i - 1]
			check(absi(step.x) + absi(step.y) == 1, "path to %s has no diagonal or gap" % to)


func test_connection_follows_roads() -> void:
	var town := _grass_town()
	var hall := town.place_building(BuildingTypes.TOWN_HALL, Vector2i(28, 28))
	var house := town.place_building(BuildingTypes.COTTAGE, Vector2i(34, 28))
	check(hall.connected, "town hall always works")
	check(not house.connected, "no road")
	town.place_road([Vector2i(33, 28)])
	check(not house.connected, "road that does not reach town hall")
	town.place_road([Vector2i(31, 28), Vector2i(32, 28)])
	check(house.connected, "road reaches town hall")
	town.demolish(Vector2i(32, 28))
	check(not house.connected, "cut road disconnects")
	town.place_road([Vector2i(32, 28)])
	check(house.connected, "repaired road reconnects")
	var diagonal := town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 29))
	check(diagonal.connected, "touching a side counts")
	var corner := town.place_building(BuildingTypes.COTTAGE, Vector2i(34, 30))
	check(not corner.connected, "touching only another house does not count")


func test_demolish() -> void:
	var town := _grass_town()
	town.place_building(BuildingTypes.TOWN_HALL, Vector2i(28, 28))
	town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 32))
	check(not town.demolish(Vector2i(29, 29)), "town hall protected")
	check(not town.demolish(Vector2i(35, 35)), "empty cell")
	check(town.demolish(Vector2i(33, 33)), "house removed from any of its cells")
	for cell in Town.cells_in(Rect2i(32, 32, 2, 2)):
		check(town.check_cell(cell) == Town.BuildError.OK, "cell freed %s" % cell)
	check(town.buildings.size() == 1, "only town hall remains")


func test_stock_limits() -> void:
	var stock := Stockpile.new(50, {Goods.Kind.WOOD: 40})
	check(stock.add(Goods.Kind.WOOD, 30) == 10, "only what fits is accepted")
	check(stock.amount(Goods.Kind.WOOD) == 50, "full")
	check(not stock.spend({Goods.Kind.WOOD: 20, Goods.Kind.STONE: 1}), "missing stone")
	check(stock.amount(Goods.Kind.WOOD) == 50, "failed spend takes nothing")
	check(stock.missing({Goods.Kind.WOOD: 60, Goods.Kind.STONE: 1}) == {Goods.Kind.WOOD: 10, Goods.Kind.STONE: 1}, "missing amounts")
	check(stock.spend({Goods.Kind.WOOD: 50}) and stock.amount(Goods.Kind.WOOD) == 0, "spend to zero")
	stock.add(Goods.Kind.WOOD, 50)
	stock.capacity = 20
	check(stock.amount(Goods.Kind.WOOD) == 50, "goods survive losing capacity")
	check(stock.add(Goods.Kind.WOOD, 5) == 0, "over capacity accepts nothing")


func test_stock_targets_do_not_flicker() -> void:
	var wood := Goods.Kind.WOOD
	var stock := Stockpile.new(100, {})
	stock.set_targets(wood, 20, 60)
	stock.add(wood, 59)
	check(stock.wants(wood), "keeps going until high target")
	stock.add(wood, 1)
	check(not stock.wants(wood), "stops at high target")
	stock.spend({wood: 40})
	check(not stock.wants(wood), "still stopped at low target")
	stock.spend({wood: 1})
	check(stock.wants(wood), "restarts below low target")
	stock.add(wood, 20)
	check(stock.wants(wood), "keeps going between targets")
	stock.set_targets(wood, 200, 500)
	stock.add(wood, 100)
	check(not stock.wants(wood), "target above capacity stops when full")
	stock.set_targets(wood, 10, 5)
	check(stock.high_target(wood) == 11, "high target stays above low")


func test_building_costs_and_refund() -> void:
	var town := _grass_town()
	var price: int = BuildingTypes.COSTS[BuildingTypes.COTTAGE][Goods.Kind.WOOD]
	town.stock.spend({Goods.Kind.WOOD: town.stock.amount(Goods.Kind.WOOD) - price - 5})
	check(town.place_building(BuildingTypes.COTTAGE, Vector2i(28, 28)) != null, "affordable")
	check(town.stock.amount(Goods.Kind.WOOD) == 5, "cost taken once")
	check(town.check_building(BuildingTypes.COTTAGE, Vector2i(31, 28)) == Town.BuildError.CANT_AFFORD, "too poor")
	check(town.check_building(BuildingTypes.COTTAGE, Vector2i(28, 28)) == Town.BuildError.OCCUPIED, "place problem reported first")
	check(town.place_building(BuildingTypes.COTTAGE, Vector2i(31, 28)) == null, "refused")
	check(town.stock.amount(Goods.Kind.WOOD) == 5, "refused building is free")
	town.demolish(Vector2i(28, 28))
	check(town.stock.amount(Goods.Kind.WOOD) == 5 + price / 2, "half refunded")


func test_storehouse_capacity_needs_road() -> void:
	var town := _grass_town()
	town.place_building(BuildingTypes.TOWN_HALL, Vector2i(28, 28))
	check(town.stock.capacity == 100, "base capacity")
	town.place_building(BuildingTypes.STOREHOUSE, Vector2i(32, 28))
	check(town.stock.capacity == 100, "not connected yet")
	town.place_road([Vector2i(31, 28)])
	check(town.stock.capacity == 200, "connected storehouse adds room")
	town.stock.add(Goods.Kind.WOOD, 200)
	town.demolish(Vector2i(31, 28))
	check(town.stock.capacity == 100 and town.stock.amount(Goods.Kind.WOOD) == 200, "cut road loses room, not goods")


func _walk_time(villager: Villager, pathfinder: Pathfinder) -> float:
	var ticks := 0
	while villager.is_walking() and ticks < 10000:
		villager.walk(Simulation.STEP, pathfinder)
		ticks += 1
	return ticks * Simulation.STEP


func test_path_avoids_obstacles() -> void:
	var town := _grass_town()
	town.place_building(BuildingTypes.TOWN_HALL, Vector2i(30, 30))
	var finder := Pathfinder.new(town)
	var path := finder.find_path(Vector2i(29, 31), Vector2i(33, 31))
	check(not path.is_empty(), "way around exists")
	check(path[0] == Vector2i(29, 31) and path[-1] == Vector2i(33, 31), "path ends")
	for i in path.size():
		check(finder.is_walkable(path[i]), "path cell walkable %s" % path[i])
		if i > 0:
			var step := path[i] - path[i - 1]
			check(maxi(absi(step.x), absi(step.y)) == 1, "steps to neighbour")
			check(finder.is_walkable(path[i - 1] + Vector2i(step.x, 0)) \
				and finder.is_walkable(path[i - 1] + Vector2i(0, step.y)), "no corner cutting")
	check(finder.find_path(Vector2i(29, 31), Vector2i(31, 31)).is_empty(), "inside building unreachable")
	check(finder.find_path(Vector2i(29, 31), Vector2i(-1, 0)).is_empty(), "outside map unreachable")


func test_roads_are_faster_and_preferred() -> void:
	var town := _grass_town()
	var villager := Villager.new()
	villager.position = Vector2(28, 30)
	var finder := Pathfinder.new(town)
	villager.walk_to(Vector2i(35, 30), finder)
	var ground_time := _walk_time(villager, finder)
	check(villager.position == Vector2(35, 30), "arrives on ground")
	town.place_road(Town.road_path(Vector2i(28, 31), Vector2i(35, 31)))
	finder.rebuild(town)
	villager.position = Vector2(28, 30)
	villager.walk_to(Vector2i(35, 30), finder)
	check(villager.path.any(town.has_road), "takes a small detour to use the road")
	var road_time := _walk_time(villager, finder)
	check(road_time < ground_time, "road %s faster than ground %s" % [road_time, ground_time])


func test_simulation_is_deterministic_and_stays_walkable() -> void:
	var a := Simulation.new(Vector2i(64, 64), 1)
	var b := Simulation.new(Vector2i(64, 64), 1)
	check(a.villagers.size() == 10, "ten villagers")
	var moved := {}
	for i in 1200:
		a.tick()
		b.tick()
		for v in a.villagers:
			if v.position != v.previous_position:
				moved[v.id] = true
			if not a.pathfinder.is_walkable(v.cell()):
				check(false, "%s stands on blocked cell %s" % [v.name, v.cell()])
	check(moved.size() == 10, "everyone walks")
	for i in 10:
		check(a.villagers[i].position == b.villagers[i].position, "same seed, same result")


func test_villagers_react_to_new_buildings() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var villager := sim.villagers[0]
	villager.position = Vector2(29, 29)
	sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(29, 29))
	check(sim.pathfinder.is_walkable(villager.cell()), "moved out of new building")
	villager.position = Vector2(28, 36)
	villager.walk_to(Vector2i(34, 36), sim.pathfinder)
	sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(31, 36))
	check(villager.path[-1] == Vector2i(34, 36), "keeps the same goal")
	check(villager.path.all(sim.pathfinder.is_walkable), "new path avoids the building")
	sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(34, 36))
	check(not villager.is_walking(), "stops when the goal is blocked")
	for i in 100:
		sim.tick()
	check(villager.position != Vector2(28, 36), "then finds something else to do")


func _world_total(sim: Simulation, kind: Goods.Kind) -> int:
	var total := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if sim.world.remaining_at(cell) > 0 and sim.world.goods_at(cell) == kind:
			total += sim.world.remaining_at(cell)
	return total


func _carried_total(sim: Simulation, kind: Goods.Kind) -> int:
	var total := 0
	for v in sim.villagers:
		if v.carried > 0 and v.carried_kind == kind:
			total += v.carried
	return total


func test_gathering_conserves_goods() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var everything := Rect2i(Vector2i.ZERO, sim.world.size)
	sim.town.stock.capacity = 100000
	var kinds: Array[Goods.Kind] = [Goods.Kind.WOOD, Goods.Kind.STONE]
	var before := {}
	var start := {}
	for kind in kinds:
		before[kind] = _world_total(sim, kind) + sim.town.stock.amount(kind)
		start[kind] = sim.town.stock.amount(kind)
		sim.town.stock.set_targets(kind, 50000, 100000)
		sim.mark_zone(everything, kind)
	# จบก่อนเย็น เพราะตอนเย็นใช้ไม้ก่อไฟ
	for i in 2450:
		sim.tick()
		if i % 400 == 0:
			for kind in kinds:
				var now := _world_total(sim, kind) + sim.town.stock.amount(kind) + _carried_total(sim, kind)
				check(now == before[kind], "%s conserved at tick %d: %d of %d" % [Goods.NAMES[kind], i, now, before[kind]])
	check(sim.town.stock.amount(Goods.Kind.WOOD) > start[Goods.Kind.WOOD] + 50, "wood really delivered")
	check(sim.town.stock.amount(Goods.Kind.STONE) > start[Goods.Kind.STONE], "stone really delivered")


func test_gathering_stops_when_full_and_resumes() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var wood := Goods.Kind.WOOD
	sim.mark_zone(Rect2i(Vector2i.ZERO, sim.world.size), wood)
	for i in 1500:
		sim.tick()
	check(sim.town.stock.amount(wood) in range(100, 100 + WorkSystem.LOAD), "fills to capacity")
	check(sim.villagers.all(func(v: Villager) -> bool: return v.task != Villager.Task.HAUL and v.carried == 0), "nobody stuck with a load")
	var waste := sim.town.stock.amount(wood) - 40
	sim.town.stock.spend({wood: waste})
	for i in 900:
		sim.tick()
	check(sim.town.stock.amount(wood) >= 95, "refills after spending: %d" % sim.town.stock.amount(wood))


func test_one_worker_per_cell_and_depletion() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var cell := sim.zones.harvestable_in(Rect2i(24, 24, 16, 20), Goods.Kind.WOOD)[0]
	sim.town.stock.spend({Goods.Kind.WOOD: sim.town.stock.amount(Goods.Kind.WOOD)})
	sim.mark_zone(Rect2i(cell, Vector2i.ONE), Goods.Kind.WOOD)
	for i in 2450:
		sim.tick()
		var workers := sim.villagers.filter(func(v: Villager) -> bool:
			return v.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER])
		if workers.size() > 1:
			check(false, "two workers on one cell")
	check(sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS, "empty forest becomes grass")
	check(not sim.zones.has(cell), "empty cell leaves the zone")
	check(sim.town.stock.amount(Goods.Kind.WOOD) == 20, "whole yield delivered")
	check(sim.town.check_cell(cell) == Town.BuildError.OK, "cleared land can be built on")


func test_cancelled_zone_and_lost_drop_off() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var everything := Rect2i(Vector2i.ZERO, sim.world.size)
	sim.mark_zone(everything, Goods.Kind.WOOD)
	for i in 5:
		sim.tick()
	check(sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.GO_TO_WORK), "work begins at once")
	sim.zones.clear(everything)
	check(sim.villagers.all(func(v: Villager) -> bool: return v.task in [Villager.Task.NONE] + Leisure.TASKS), "cancelling frees workers")
	# รื้อจุดส่งของระหว่างขน ต้องหาที่ใหม่
	sim.town.place_road([Vector2i(34, 31)])
	var hut := sim.town.place_building(BuildingTypes.WOODCUTTER, Vector2i(35, 31))
	check(hut.connected, "hut works")
	var hauler := sim.villagers[0]
	hauler.position = Vector2(38, 31)
	hauler.task = Villager.Task.HAUL
	hauler.carried_kind = Goods.Kind.WOOD
	hauler.carried = 5
	sim.tick()
	check(hauler.path[-1] in Town.adjacent_cells(hut), "uses the nearby hut")
	var wood := sim.town.stock.amount(Goods.Kind.WOOD)
	sim.town.demolish(hut.origin)
	for i in 100:
		sim.tick()
	check(hauler.carried == 0, "delivers elsewhere")
	check(sim.town.stock.amount(Goods.Kind.WOOD) == wood + 5 + BuildingTypes.refund_of(BuildingTypes.WOODCUTTER)[Goods.Kind.WOOD], "load plus refund arrive")


func test_skill_levels() -> void:
	check(Skills.level_for(0) == 0 and Skills.level_for(1) == 0, "beginner")
	for level in range(1, Skills.MAX_LEVEL + 1):
		check(Skills.level_for(Skills.rounds_for(level)) == level, "reaches level %d" % level)
		check(Skills.level_for(Skills.rounds_for(level) - 1) == level - 1, "not early for level %d" % level)
	check(Skills.level_for(99999) == Skills.MAX_LEVEL, "capped")


## ป่าและหินอย่างละช่อง โดยหินใกล้กว่า มีชาวบ้านคนเดียว
func _choice_sim(axe_level: int) -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var villager := sim.villagers[0]
	sim.villagers.assign([villager])
	villager.traits.clear()
	villager.practice = {Skills.Kind.AXE: Skills.rounds_for(axe_level)}
	sim.town.stock.spend({Goods.Kind.WOOD: 30, Goods.Kind.STONE: 20})
	sim.town.stock.add(Goods.Kind.STONE, 50)
	var whole := Rect2i(Vector2i.ZERO, sim.world.size)
	sim.mark_zone(whole, Goods.Kind.WOOD)
	sim.mark_zone(whole, Goods.Kind.STONE)
	var stone := sim.zones.harvestable_in(Rect2i(40, 20, 10, 10), Goods.Kind.STONE)[0]
	villager.position = Vector2(stone)
	return sim


func _chosen(sim: Simulation) -> Goods.Kind:
	sim.tick()
	check(sim.villagers[0].task != Villager.Task.NONE, "has a job")
	return sim.world.goods_at(sim.villagers[0].work_cell)


func test_skilled_villager_prefers_own_craft() -> void:
	check(_chosen(_choice_sim(0)) == Goods.Kind.STONE, "beginner takes the nearer job")
	check(_chosen(_choice_sim(4)) == Goods.Kind.WOOD, "axe expert walks further for wood")
	var full := _choice_sim(10)
	full.town.stock.add(Goods.Kind.WOOD, 100)
	check(_chosen(full) == Goods.Kind.STONE, "master does other work when wood is full")
	var no_zone := _choice_sim(10)
	no_zone.zones.clear(Rect2i(Vector2i.ZERO, no_zone.world.size))
	no_zone.mark_zone(Rect2i(Vector2i.ZERO, no_zone.world.size), Goods.Kind.STONE)
	check(_chosen(no_zone) == Goods.Kind.STONE, "master does other work without a forest zone")


func test_practice_improves_only_the_used_skill() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.town.stock.capacity = 100000
	sim.town.stock.set_targets(Goods.Kind.WOOD, 50000, 100000)
	var before := sim.villagers.map(func(v: Villager) -> Dictionary: return v.practice.duplicate())
	sim.mark_zone(Rect2i(Vector2i.ZERO, sim.world.size), Goods.Kind.WOOD)
	for i in 2000:
		sim.tick()
	for i in sim.villagers.size():
		var now := sim.villagers[i].practice
		check(now.get(Skills.Kind.AXE, 0) > before[i].get(Skills.Kind.AXE, 0), "axe practice grows")
		check(now.get(Skills.Kind.PICK, 0) == before[i].get(Skills.Kind.PICK, 0), "pick unchanged")


func test_workers_split_and_specialise() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.town.stock.capacity = 100000
	var whole := Rect2i(Vector2i.ZERO, sim.world.size)
	var start := {}
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		sim.town.stock.set_targets(kind, 500, 1000)
		sim.mark_zone(whole, kind)
		start[kind] = sim.town.stock.amount(kind)
	var own := 0
	var other := 0
	var before := sim.villagers.map(func(v: Villager) -> Dictionary: return v.practice.duplicate())
	var talents := sim.villagers.map(func(v: Villager) -> int: return v.best_skill())
	for i in 3000:
		sim.tick()
	for i in sim.villagers.size():
		if talents[i] not in [Skills.Kind.AXE, Skills.Kind.PICK]:
			continue
		for skill: int in Skills.Kind.values():
			var rounds: int = sim.villagers[i].practice.get(skill, 0) - before[i].get(skill, 0)
			if skill == talents[i]:
				own += rounds
			else:
				other += rounds
	check(own > other * 2, "mostly own craft: %d own, %d other" % [own, other])
	for kind: Goods.Kind in start:
		check(sim.town.stock.amount(kind) > start[kind] + 50, "%s also gathered" % Goods.NAMES[kind])
	print("  own craft %d rounds, other %d" % [own, other])


func test_targets_control_work() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var wood := Goods.Kind.WOOD
	sim.town.stock.spend({wood: sim.town.stock.amount(wood)})
	sim.mark_zone(Rect2i(Vector2i.ZERO, sim.world.size), wood)
	sim.town.stock.set_targets(wood, 20, 40)
	for i in 900:
		sim.tick()
	check(sim.town.stock.amount(wood) == 40, "stops at target without overshoot: %d" % sim.town.stock.amount(wood))
	sim.town.stock.spend({wood: 15})
	for i in 300:
		sim.tick()
	check(sim.town.stock.amount(wood) == 25, "waits until below low target")
	sim.town.stock.spend({wood: 10})
	for i in 600:
		sim.tick()
	check(sim.town.stock.amount(wood) in range(40, 40 + WorkSystem.LOAD), "refills: %d" % sim.town.stock.amount(wood))
	sim.town.stock.set_targets(wood, 20, 60)
	for i in 600:
		sim.tick()
	check(sim.town.stock.amount(wood) in range(60, 60 + WorkSystem.LOAD), "raising the target starts work at once")


## เมืองที่มีไร่ติดถนนหนึ่งแห่ง
func _farm_sim() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.raids.peaceful = true
	sim.town.place_road(Town.road_path(Vector2i(34, 31), Vector2i(34, 36)))
	check(sim.town.place_building(BuildingTypes.FARM, Vector2i(35, 33)).connected, "farm connected")
	return sim


func test_farm_feeds_the_village() -> void:
	var sim := _farm_sim()
	var starved := false
	var eaten := {}
	for i in 12000:
		var before := sim.villagers.map(func(v: Villager) -> float: return v.hunger)
		sim.tick()
		for j in sim.villagers.size():
			if sim.villagers[j].hunger < before[j]:
				eaten[j] = eaten.get(j, 0) + 1
			starved = starved or sim.villagers[j].hunger >= 1.0
	check(not starved, "nobody starves in 20 minutes with one farm")
	check(eaten.size() == 10, "everyone eats")
	check(sim.town.stock.amount(Goods.Kind.CROPS) >= 40, "one farm outproduces ten people: %d" % sim.town.stock.amount(Goods.Kind.CROPS))


func test_hunger_without_food() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.town.stock.spend({Goods.Kind.CROPS: sim.town.stock.amount(Goods.Kind.CROPS) - 1})
	for i in 3000:
		sim.tick()
	check(sim.villagers.all(func(v: Villager) -> bool: return v.hunger == 1.0), "all starving")
	check(sim.town.stock.amount(Goods.Kind.CROPS) == 1, "stock never goes negative")
	check(sim.villagers[0].pace() == 0.5, "starving is slow")
	var before_work := sim.town.stock.amount(Goods.Kind.WOOD)
	sim.mark_zone(Rect2i(Vector2i.ZERO, sim.world.size), Goods.Kind.WOOD)
	for i in 1000:
		sim.tick()
	check(sim.town.stock.amount(Goods.Kind.WOOD) > before_work, "starving people still work")
	sim.town.stock.add(Goods.Kind.MEAT, 60)
	for i in 1000:
		sim.tick()
	check(sim.villagers.all(func(v: Villager) -> bool: return v.hunger < 1.0), "recover once food arrives")


func test_farm_needs_road_and_survives_demolition() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var farm := sim.town.place_building(BuildingTypes.FARM, Vector2i(35, 33))
	for i in 300:
		sim.tick()
	check(farm.ready == 0.0, "no road, no crops")
	sim.town.place_road(Town.road_path(Vector2i(34, 31), Vector2i(34, 36)))
	var at_farm := func(v: Villager) -> bool:
		return v.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and v.work_building == farm.id
	var ticks := 0
	while not sim.villagers.any(at_farm) and ticks < 2000:
		sim.tick()
		ticks += 1
	check(sim.villagers.any(at_farm), "someone goes to harvest")
	sim.town.demolish(farm.origin)
	check(not sim.villagers.any(at_farm), "demolishing frees them")
	for i in 200:
		sim.tick()


func test_hunting_depends_on_forest() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var all_ok := true
	for cell in Town.cells_in(Rect2i(0, 0, 62, 62)):
		var value := Production.hunting_efficiency(sim.world, Rect2i(cell, Vector2i(2, 2)))
		all_ok = all_ok and value >= 0.0 and value <= 1.0
	check(all_ok, "efficiency in range")
	# หาที่ตั้งที่ดีที่สุดแล้วต่อถนนให้
	var best := Vector2i.ZERO
	var best_value := 0.0
	for cell in Town.cells_in(Rect2i(24, 24, 16, 16)):
		var value := Production.hunting_efficiency(sim.world, Rect2i(cell, Vector2i(2, 2)))
		if value > best_value and sim.town.check_building(BuildingTypes.HUNTER, cell) == Town.BuildError.OK:
			best = cell
			best_value = value
	var hut := sim.town.place_building(BuildingTypes.HUNTER, best)
	check(is_equal_approx(hut.efficiency, best_value) and best_value > 0.0, "placed hut uses the forest around it")
	hut.connected = true
	var bow_rounds := func() -> int:
		return sim.villagers.reduce(func(sum: int, v: Villager) -> int: return sum + v.practice.get(Skills.Kind.BOW, 0), 0)
	var before: int = bow_rounds.call()
	for i in 3000:
		sim.tick()
	check(sim.town.stock.amount(Goods.Kind.MEAT) > 0, "meat delivered")
	check(bow_rounds.call() > before, "bow practised")
	for cell in Production.forest_cells(sim.world, hut.footprint()):
		sim.world.take(cell, 1000)
	check(hut.efficiency == 0.0, "no forest, no game")


## เมืองที่มีบ้านว่างหนึ่งหลังและไร่หนึ่งแห่ง
func _growing_sim() -> Simulation:
	var sim := _farm_sim()
	check(sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 34)).connected, "cottage connected")
	return sim


func test_migration_needs_housing_and_food() -> void:
	var sim := _farm_sim()
	check(sim.migration.blocker(10) == Migration.Blocker.NO_HOUSING, "no spare home")
	for i in 1500:
		sim.tick()
		if sim.migration.applicant:
			check(false, "nobody comes without a home")
	var house := sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(38, 28))
	check(not house.connected and sim.migration.housing() == 10, "house without road does not count")
	check(sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 34)).connected, "second house has a road")
	check(sim.migration.housing() == 14, "house adds room")
	check(sim.migration.blocker(10) == Migration.Blocker.NONE, "ready")
	sim.town.stock.spend({Goods.Kind.CROPS: sim.town.stock.amount(Goods.Kind.CROPS)})
	check(sim.migration.blocker(10) == Migration.Blocker.NO_FOOD, "no food")
	check(sim.migration.blocker(4) == Migration.Blocker.NONE, "small village still attracts pioneers")
	check(sim.migration.blocker(Eras.CROWD[0]) == Migration.Blocker.CROWDED, "a village stays small until it becomes a town")


func test_applicant_choice() -> void:
	var sim := _growing_sim()
	var ticks := 0
	while sim.migration.applicant == null and ticks < 1000:
		sim.tick()
		ticks += 1
	var person := sim.migration.applicant
	check(person != null, "someone asks to join")
	check(sim.villagers.size() == 10, "waits for an answer")
	check(sim.villagers.all(func(v: Villager) -> bool: return v.name != person.name), "new name")
	sim.accept_applicant()
	check(sim.villagers.size() == 11 and sim.migration.applicant == null, "joined")
	var newcomer := sim.villagers[-1]
	check(newcomer.name == person.name and newcomer.practice == person.practice, "same person")
	check(newcomer.cell() in sim.world.edge_cells() and newcomer.is_walking(), "walks in from the edge")
	sim.accept_applicant()
	check(sim.villagers.size() == 11, "nothing to accept")
	for i in 1200:
		sim.tick()
	check(sim.villagers.size() == 11, "ignored applicants leave")
	var ids := {}
	for v in sim.villagers:
		ids[v.id] = true
	check(ids.size() == 11, "unique ids")


func test_auto_accept_fills_homes_only() -> void:
	var sim := _growing_sim()
	sim.migration.auto_accept = true
	for i in 6000:
		sim.tick()
	check(sim.villagers.size() == 14, "fills every home and no more: %d" % sim.villagers.size())


func test_names_never_repeat() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var names := {}
	var people: Array[Villager] = []
	for i in 95:
		var v := Villager.new()
		v.name = sim.migration._unused_name(people)
		people.append(v)
		names[v.name] = true
	check(names.size() == 95, "95 different names")


func test_starvation_kills_after_warning_time() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.town.stock.spend({Goods.Kind.CROPS: sim.town.stock.amount(Goods.Kind.CROPS)})
	var dead: Array[Villager] = []
	sim.villager_died.connect(func(v: Villager) -> void: dead.append(v))
	# คนกินน้อยที่สุดหิวช้ากว่าคนอื่น
	var latest := int((Needs.SECONDS_TO_STARVE / Traits.APPETITE[Traits.Kind.KIND] + Needs.SECONDS_TO_DEATH) / Simulation.STEP)
	for i in int(latest * 0.7):
		sim.tick()
	check(dead.is_empty(), "nobody dies early")
	for i in int(latest * 0.3) + 10:
		sim.tick()
	check(dead.size() == 10 and sim.villagers.is_empty(), "everyone without food dies: %d" % dead.size())
	# หมู่บ้านร้างต้องฟื้นได้
	sim.migration.auto_accept = true
	for i in 900:
		sim.tick()
	check(not sim.villagers.is_empty(), "pioneers repopulate an empty village")


func test_eating_resets_starvation() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var villager := sim.villagers[0]
	villager.hunger = 1.0
	villager.starving_time = Needs.SECONDS_TO_DEATH - 60.0
	for i in 550:
		sim.tick()
	check(villager in sim.villagers and villager.starving_time == 0.0, "saved by a meal")


func test_waiting_hauler_eats_without_losing_load() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var hauler := sim.villagers[0]
	sim.town.stock.add(Goods.Kind.WOOD, 100)
	hauler.task = Villager.Task.HAUL
	hauler.carried_kind = Goods.Kind.WOOD
	hauler.carried = 5
	hauler.hunger = 0.9
	for i in 400:
		sim.tick()
	check(hauler.hunger < 0.5, "eats while storage is full")
	check(hauler.carried == 5 and hauler.task == Villager.Task.HAUL, "still holds the load")
	sim.town.stock.spend({Goods.Kind.WOOD: 20})
	for i in 200:
		sim.tick()
	check(hauler.carried == 0, "delivers once there is room")


func test_famine_moves_workers_to_food() -> void:
	var sim := _farm_sim()
	var whole := Rect2i(Vector2i.ZERO, sim.world.size)
	sim.mark_zone(whole, Goods.Kind.WOOD)
	sim.mark_zone(whole, Goods.Kind.STONE)
	sim.town.stock.spend({Goods.Kind.CROPS: 40, Goods.Kind.WOOD: 60})
	for i in 9000:
		sim.tick()
	check(sim.villagers.size() == 10, "village survives by working the farm: %d left" % sim.villagers.size())


## เมืองที่ไม้เหลือเฟือ มีศาลากลางและถนนที่ x = 31
func _rich_town() -> Town:
	var town := _grass_town()
	town.stock = Stockpile.new(1000, {Goods.Kind.WOOD: 1000, Goods.Kind.STONE: 1000})
	town.place_building(BuildingTypes.TOWN_HALL, Vector2i(28, 28))
	town.place_road(Town.road_path(Vector2i(31, 28), Vector2i(31, 35)))
	return town


func test_four_cottages_merge() -> void:
	var town := _rich_town()
	var houses: Array[Building] = []
	for origin: Vector2i in [Vector2i(32, 28), Vector2i(34, 28), Vector2i(32, 30)]:
		houses.append(town.place_building(BuildingTypes.COTTAGE, origin))
	check(not houses.any(func(b: Building) -> bool: return b.is_merged()), "three do not merge")
	check(not houses[1].connected, "back house has no road of its own")
	var migration := Migration.new(town, RandomNumberGenerator.new())
	check(migration.housing() == 10 + 4 * 2, "homes before merging")
	houses.append(town.place_building(BuildingTypes.COTTAGE, Vector2i(34, 30)))
	for house in houses:
		check(house.block == Rect2i(32, 28, 4, 4), "part of the big house")
		check(house.connected, "whole house shares the road")
	check(houses.filter(func(b: Building) -> bool: return b.is_block_anchor()).size() == 1, "drawn once")
	check(migration.housing() == 10 + 20, "big house holds 20")
	town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 32))
	town.place_building(BuildingTypes.COTTAGE, Vector2i(34, 32))
	check(houses[0].block == Rect2i(32, 28, 4, 4), "more houses do not change the old block")
	town.demolish(Vector2i(32, 28))
	check(houses[3].block == Rect2i(32, 30, 4, 4), "remaining four form a new block")
	check(not houses[1].is_merged() and not houses[1].connected, "left-over house is single again")


func test_unaligned_cottages_do_not_merge() -> void:
	var town := _rich_town()
	for origin: Vector2i in [Vector2i(32, 28), Vector2i(34, 28), Vector2i(32, 30), Vector2i(34, 31)]:
		check(not town.place_building(BuildingTypes.COTTAGE, origin).is_merged(), "no square, no merge")


func test_neighbouring_cottages_differ() -> void:
	var town := _rich_town()
	var row: Array[Building] = []
	for y in [28, 30, 32, 34]:
		row.append(town.place_building(BuildingTypes.COTTAGE, Vector2i(32, y)))
	for i in range(1, row.size()):
		check(row[i].variant != row[i - 1].variant, "neighbours look different")
	var seen := {}
	for house in row:
		seen[house.variant] = true
	check(seen.size() >= 3, "several styles in one street")


func _reason_after_choice(sim: Simulation) -> Villager.Reason:
	sim.tick()
	return sim.villagers[0].reason


func test_villager_reports_why() -> void:
	var whole := Rect2i(Vector2i.ZERO, Vector2i(64, 64))
	check(_reason_after_choice(_choice_sim(0)) == Villager.Reason.NEAR, "beginner: near")
	check(_reason_after_choice(_choice_sim(4)) == Villager.Reason.SKILLED, "expert: skill")
	var full := _choice_sim(10)
	full.town.stock.add(Goods.Kind.WOOD, 100)
	check(_reason_after_choice(full) == Villager.Reason.ONLY_JOB, "only stone is wanted")
	var needed := _choice_sim(0)
	needed.town.stock.spend({Goods.Kind.WOOD: needed.town.stock.amount(Goods.Kind.WOOD)})
	needed.town.stock.add(Goods.Kind.STONE, 25)
	check(_reason_after_choice(needed) == Villager.Reason.NEEDED, "wood is short")
	var idle := _choice_sim(0)
	idle.zones.clear(whole)
	check(_reason_after_choice(idle) == Villager.Reason.NO_JOBS, "nothing to do")
	var done := _choice_sim(0)
	done.town.stock.add(Goods.Kind.WOOD, 100)
	done.town.stock.add(Goods.Kind.STONE, 100)
	check(_reason_after_choice(done) == Villager.Reason.STOCK_FULL, "targets reached")


## เมืองที่มีทุกระบบทำงานอยู่ รวมถึงบ้านใหญ่ คนรอเข้าเมือง และของที่กำลังขน
func _busy_sim() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.town.stock.capacity = 1000
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 300)
		sim.town.stock.set_targets(kind, 400, 600)
	sim.town.place_road(Town.road_path(Vector2i(34, 26), Vector2i(34, 40)))
	for origin: Vector2i in [Vector2i(35, 26), Vector2i(37, 26), Vector2i(35, 28), Vector2i(37, 28), Vector2i(32, 27)]:
		sim.town.place_building(BuildingTypes.COTTAGE, origin)
	sim.town.place_building(BuildingTypes.FARM, Vector2i(35, 31))
	sim.town.place_building(BuildingTypes.STOREHOUSE, Vector2i(35, 34))
	# ให้คลังพร่อง จะได้มีงานขนของ
	sim.town.stock.spend({Goods.Kind.WOOD: 150, Goods.Kind.STONE: 250, Goods.Kind.CROPS: 200})
	sim.mark_zone(Rect2i(20, 20, 30, 30), Goods.Kind.WOOD)
	sim.mark_zone(Rect2i(20, 20, 30, 30), Goods.Kind.STONE)
	return sim


func test_loaded_game_continues_identically() -> void:
	var sim := _busy_sim()
	var saw_applicant := false
	var saw_load := false
	for round_number in 4:
		for i in 233:
			sim.tick()
		saw_applicant = saw_applicant or sim.migration.applicant != null
		saw_load = saw_load or sim.villagers.any(func(v: Villager) -> bool: return v.carried > 0)
		var bytes := var_to_bytes(sim.to_data())
		var copy := Simulation.from_data(bytes_to_var(bytes))
		check(var_to_bytes(copy.to_data()) == bytes, "round %d: loads what was saved" % round_number)
		for i in 300:
			sim.tick()
			copy.tick()
		check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "round %d: same future" % round_number)
		for id in sim.town.buildings:
			var a := sim.town.buildings[id]
			var b := copy.town.buildings[id]
			check(a.connected == b.connected and a.block == b.block and a.efficiency == b.efficiency, "derived state")
		check(copy.town.stock.capacity == sim.town.stock.capacity, "capacity")
	check(saw_applicant and saw_load, "covers an applicant and carried goods")


func _wait_for(sim: Simulation, limit: int, is_done: Callable) -> int:
	for i in limit:
		if is_done.call():
			return i
		sim.tick()
	return limit


func test_raids_come_on_time_and_go() -> void:
	var sim := _village()
	sim.raids.peaceful = false
	var began := []
	sim.raids.started.connect(func(kind: Foe.Kind, count: int, _from: Vector2i) -> void: began.append([kind, count, sim.day(), sim.hour()]))
	_wait_for(sim, 9400, func() -> bool: return not began.is_empty())
	check(began.size() == 1 and began[0][0] == Foe.Kind.WOLF and began[0][1] == 2, "two wolves first: %s" % [began])
	check(began[0][2] == 2 and began[0][3] >= 21.0 and began[0][3] < 21.2, "on the second evening")
	check(not sim.is_quiet() and not sim.is_winding_down(), "no fast night while they are here")
	var ticks := _wait_for(sim, 2200, func() -> bool: return sim.raids.is_calm())
	check(ticks < 2200, "they leave in the end")
	sim.tick()
	for i in Battle.THINK_TICKS:
		sim.tick()
	check(not sim.villagers.any(func(v: Villager) -> bool: return v.task in Battle.LOOSE), "people go back to their lives")
	check(sim.raids.next_tick > sim.ticks, "another time is planned")
	var calm := _village()
	calm.raids.next_tick = 10
	for i in 50:
		calm.tick()
	check(calm.raids.is_calm(), "a peaceful town is left alone")


func test_a_fight_is_saved_and_continues() -> void:
	for kind: Foe.Kind in [Foe.Kind.WOLF, Foe.Kind.BANDIT]:
		var sim := _village_of([Traits.Kind.BRAVE])
		check(sim.raids.send(kind, 4), "they find a way in")
		_wait_for(sim, 900, func() -> bool: return sim.villagers.any(func(v: Villager) -> bool: return v.health < 0.8))
		check(sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.FIGHT), "brave people fight")
		var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
		check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "loads what was saved")
		for i in 400:
			sim.tick()
			copy.tick()
		check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future")
	for property in Foe.new().get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			check(property.name in Foe.SAVED_FIELDS, "%s is saved" % property.name)


func test_the_fallen_can_be_saved() -> void:
	var sim := _village_of([Traits.Kind.KIND])
	var wolf := Foe.new()
	var hurt := sim.villagers[0]
	sim.battle.wound(hurt, 0.4, wolf)
	check(hurt.health > 0.5 and hurt.task != Villager.Task.DOWN and hurt.pace() < 1.0, "hurt people are slower")
	sim.battle.wound(hurt, 5.0, wolf)
	check(hurt.task == Villager.Task.DOWN and not Battle.is_target(hurt), "falls but is not dead")
	var ticks := _wait_for(sim, 1200, func() -> bool: return hurt.task == Villager.Task.RECOVER)
	check(hurt.task == Villager.Task.RECOVER and hurt.indoors, "carried home: %d ticks" % ticks)
	var helper: Villager = sim.villagers.filter(func(v: Villager) -> bool: return v.deeds.has(Battle.Deed.SAVED))[0]
	check(sim.bonds.between(hurt, helper) >= Battle.RESCUE_BOND, "a new friendship")
	check(hurt.history.any(func(e: Dictionary) -> bool: return e.kind == Memories.Kind.RESCUED and e.who == helper.name), "never forgotten")
	_wait_for(sim, 6000, func() -> bool: return hurt.task != Villager.Task.RECOVER)
	check(hurt.health >= Battle.HEALED and sim.villagers.has(hurt) and hurt.hunger < 1.0, "well again")
	# ไม่มีใครช่วยได้
	var alone := _village_of([])
	for villager in alone.villagers:
		alone.battle.wound(villager, 5.0, wolf)
	check(alone.villagers.size() == 10, "all down")
	for i in int(Battle.RESCUE_TIME * 0.8 / Simulation.STEP):
		alone.tick()
	check(alone.villagers.size() == 10, "there is time to help")
	for i in int(Battle.RESCUE_TIME * 0.3 / Simulation.STEP):
		alone.tick()
	check(alone.villagers.is_empty(), "nobody came")
	check(alone.chronicle.entries.any(func(e: Dictionary) -> bool: return e.kind == Chronicle.Kind.KILLED), "written down")


func test_flags_give_orders() -> void:
	var sim := _village_of([])
	sim.villagers[0].traits.assign([Traits.Kind.TIMID])
	var post := Vector2i(26, 34)
	check(sim.battle.place_flag(Battle.Order.DEFEND, post), "placed")
	for i in 250:
		sim.tick()
	var here := sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.MUSTER)
	check(here.size() == 4, "four of ten gather: %d" % here.size())
	check(here.all(func(v: Villager) -> bool: return v.position.distance_to(sim.battle.flag) < 4.0), "around the flag")
	check(not here.has(sim.villagers[0]), "not the timid one")
	for i in 400:
		sim.tick()
	check(sim.battle.order == Battle.Order.NONE and not sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.MUSTER), "the flag comes down by itself")
	sim.raids.send(Foe.Kind.BANDIT, 3)
	for enemy in sim.raids.foes:
		enemy.spotted = true
	sim.battle.place_flag(Battle.Order.RETREAT, post)
	var fought := false
	for i in 500:
		sim.tick()
		fought = fought or sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.FIGHT)
	check(not fought and sim.villagers.all(func(v: Villager) -> bool: return v.indoors), "everyone hides at home")


func test_guards_stop_thieves() -> void:
	var lost := {}
	for guarded: bool in [true, false]:
		var traits: Array[int] = []
		if not guarded:
			traits.append(Traits.Kind.TIMID)
		var sim := _village_of(traits)
		_wait_for(sim, 4000, func() -> bool: return sim.hour() >= 23.5)
		check((sim.watch.guards() > 0) == guarded, "guard: %s" % guarded)
		var before := Goods.Kind.values().map(func(kind: int) -> int: return sim.town.stock.amount(kind)) as Array
		sim.raids.send(Foe.Kind.THIEF, 1)
		_wait_for(sim, 1500, func() -> bool: return sim.raids.is_calm())
		var after := Goods.Kind.values().map(func(kind: int) -> int: return sim.town.stock.amount(kind)) as Array
		lost[guarded] = before.reduce(func(a: int, b: int) -> int: return a + b) - after.reduce(func(a: int, b: int) -> int: return a + b)
	check(lost[true] < lost[false] and lost[false] >= Foe.LOOT[Foe.Kind.THIEF], "stolen: %s" % lost)


func _foe_beside(sim: Simulation, who: Villager, health := 1.0) -> Foe:
	sim.raids.send(Foe.Kind.BANDIT, 1)
	var enemy: Foe = sim.raids.foes[-1]
	enemy.position = who.position
	enemy.previous_position = enemy.position
	enemy.path.clear()
	enemy.health = health
	enemy.spotted = true
	return enemy


func test_a_brave_deed_makes_a_hero() -> void:
	var sim := _village_of([])
	var who := sim.villagers[0]
	who.practice.assign({Skills.Kind.AXE: Skills.rounds_for(Heroes.SPARK_LEVEL)})
	check(Heroes.readiness(who) == 0.0 and not sim.heroes.spark(who), "skill alone is not enough")
	who.deeds.assign({Battle.Deed.FELLED: 2, Battle.Deed.FOUGHT: 2})
	who.traits.assign([Traits.Kind.TIMID])
	check(not sim.heroes.spark(who), "a timid person never becomes one")
	who.traits.assign([Traits.Kind.BRAVE])
	var names := []
	sim.heroes.risen.connect(func(hero: Villager) -> void: names.append(hero.name))
	sim.villagers[1].practice.assign({Skills.Kind.BOW: Skills.rounds_for(6)})
	sim.villagers[1].deeds.assign({Battle.Deed.SAVED: 3})
	check(sim.heroes.spark(who) and who.hero == Heroes.Kind.AXEMAN and names == [who.name], "an axe hero")
	check(sim.heroes.limit() == 1 and not sim.heroes.spark(sim.villagers[1]), "a small village has one hero")
	check(who.history.any(func(e: Dictionary) -> bool: return e.kind == Memories.Kind.BECAME_HERO), "in the life story")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e.kind == Chronicle.Kind.HERO), "in the chronicle")
	check(Heroes.level_of(who) == 1, "starts at the first level")
	sim.heroes.gain(who, Heroes.LEVEL_COST)
	check(Heroes.level_of(who) == 2 and Heroes.power_of(who) > 1.0, "grows with valor")
	sim.heroes.gain(sim.villagers[1], 100.0)
	check(sim.villagers[1].valor == 0.0, "only heroes do")
	who.valor = 1.0e6
	check(Heroes.level_of(who) == Heroes.MAX_LEVEL, "up to a limit")


func test_heroes_use_their_skills() -> void:
	for kind: Heroes.Kind in Heroes.Kind.values():
		var sim := _village_of([Traits.Kind.TIMID])
		var hero := sim.villagers[0]
		sim.heroes.raise(hero, kind)
		sim.villagers[1].position = hero.position + Vector2(4, 0)
		sim.villagers[1].health = 0.4
		var foes: Array[Foe] = []
		for i in 3:
			foes.append(_foe_beside(sim, hero))
		var used := []
		sim.heroes.used_skill.connect(func(who: Villager, _at: Vector2) -> void: used.append(who.id))
		_wait_for(sim, 60, func() -> bool: return not used.is_empty())
		check(used == [hero.id], "%s uses a skill" % Heroes.NAMES[kind])
		var hurt := foes.filter(func(enemy: Foe) -> bool: return enemy.health < 1.0).size()
		match kind:
			Heroes.Kind.AXEMAN, Heroes.Kind.MAGE, Heroes.Kind.HAMMER:
				check(hurt == 3, "%s hits all: %d" % [Heroes.NAMES[kind], hurt])
			Heroes.Kind.GUARDIAN:
				check(foes.all(func(enemy: Foe) -> bool: return enemy.taunted_by == hero.id), "all look at the guardian")
			Heroes.Kind.HEALER:
				check(sim.villagers[1].health > 0.5, "the wounded feel better: %f" % sim.villagers[1].health)
			Heroes.Kind.REAPER:
				check(hurt >= 1, "%s hits those ahead: %d" % [Heroes.NAMES[kind], hurt])
			_:
				check(hurt == 1, "%s hits one: %d" % [Heroes.NAMES[kind], hurt])
		check(Heroes.soften(hero, 1.0) < 1.0 and Heroes.soften(sim.villagers[1], 1.0) == 1.0, "heroes are tougher")
		var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
		for i in 200:
			sim.tick()
			copy.tick()
		check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future with a %s" % Heroes.NAMES[kind])


func test_heroes_have_a_life_in_peace() -> void:
	var sim := _village_of([Traits.Kind.SOCIABLE])
	check(sim.town.place_building(BuildingTypes.TRAINING_YARD, Vector2i(31, 28)) != null, "there is room for a yard")
	var hero := sim.villagers[0]
	sim.heroes.raise(hero, Heroes.Kind.SWORDSMAN)
	check(sim.heroes.toggle_post(Vector2i(34, 40)) and sim.heroes.posts.size() == 1, "a post to watch")
	var seen: Dictionary[int, bool] = {}
	var near_post := false
	# บทเรียนขึ้นกับว่าใครว่างตอนไหน บางเมืองต้องรอวันที่สอง
	for i in 18000:
		if i > 9000 and seen.has(Villager.Task.LEARN):
			break
		sim.tick()
		for villager in sim.villagers:
			seen[villager.task] = true
			check(villager == hero or villager.task not in [Villager.Task.PATROL, Villager.Task.TEACH], "only heroes patrol and teach")
			check(villager == hero or villager.task != Villager.Task.TRAIN or villager.dream == Minds.Dream.HERO, "only dreamers train alone")
		if hero.task == Villager.Task.PATROL and hero.position.distance_to(Vector2(34, 40)) < Heroes.POST_RANGE:
			near_post = true
	for task: Villager.Task in [Villager.Task.PATROL, Villager.Task.TRAIN, Villager.Task.TEACH, Villager.Task.LEARN, Villager.Task.SLEEP]:
		check(seen.has(task), "seen: %s" % Villager.Task.find_key(task))
	check(near_post, "watches the post")
	check(hero.valor > 0.0 and Heroes.level_of(hero) <= Heroes.TRAIN_LEVEL, "training helps: %f" % hero.valor)
	check(sim.villagers.any(func(v: Villager) -> bool: return v.spirit > 0.0), "someone was taught")
	check(sim.heroes.toggle_post(Vector2i(34, 41)) and sim.heroes.posts.is_empty(), "taken down again")


func test_wandering_heroes_hear_of_the_town() -> void:
	var sim := _village()
	for i in 40:
		check(sim.heroes.wanderer() == -1, "nobody knows this town yet")
	sim.heroes.fame = Heroes.FAME_NEEDED
	var kinds: Array = range(60).map(func(_i: int) -> int: return sim.heroes.wanderer())
	check(kinds.any(func(kind: int) -> bool: return kind != -1) and kinds.has(-1), "now and then")
	var person: Migration.Applicant = null
	while person == null or person.hero == -1:
		person = sim.migration._create_applicant(sim.villagers)
	check(Traits.Kind.TIMID not in person.traits, "not timid")
	sim.migration.applicant = person
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.migration.applicant.hero == person.hero and copy.heroes.fame == sim.heroes.fame, "saved")
	sim.accept_applicant()
	check(sim.villagers[-1].hero == person.hero and sim.heroes.count() == 1, "moves in")
	for i in 40:
		check(sim.heroes.wanderer() == -1, "no room for another")


func _craft_town() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.raids.peaceful = true
	sim.stories.enabled = false
	sim.town.stock.capacity = 1000
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT]:
		sim.town.stock.add(kind, 400)
	sim.town.place_road(Town.road_path(Vector2i(26, 34), Vector2i(46, 34)))
	_houses(sim.town, [Vector2i(35, 35), Vector2i(37, 35), Vector2i(39, 35)])
	for place: Array in [[BuildingTypes.BAKERY, Vector2i(29, 35)], [BuildingTypes.PASTURE, Vector2i(31, 35)], [BuildingTypes.WEAVER, Vector2i(26, 35)], [BuildingTypes.TAVERN, Vector2i(37, 31)]]:
		check(sim.town.place_building(place[0], place[1]) != null, "%s fits" % place[0])
	return sim


func test_workshops_turn_goods_into_better_ones() -> void:
	var sim := _craft_town()
	var stock := sim.town.stock
	var crops := stock.amount(Goods.Kind.CROPS)
	var seen: Dictionary[int, bool] = {}
	var copy: Simulation = null
	for i in 7000:
		sim.tick()
		for villager in sim.villagers:
			seen[villager.task] = true
		if i == 1500:
			copy = Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
		if copy and i > 1500 and i <= 2100:
			copy.tick()
		if i == 2100:
			check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future with workshops")
	for task: Villager.Task in [Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT, Villager.Task.CRAFT, Villager.Task.DRINK]:
		check(seen.has(task), "seen: %s" % Villager.Task.find_key(task))
	for kind: Goods.Kind in [Goods.Kind.BREAD, Goods.Kind.CLOTH, Goods.Kind.ALE]:
		check(stock.amount(kind) > 0, "%s in the store: %d" % [Goods.NAMES[kind], stock.amount(kind)])
	check(stock.amount(Goods.Kind.CROPS) < crops, "made from crops")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.skill_level(Skills.Kind.CRAFT) > 0), "somebody learned the craft")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.TAVERN_NIGHT)), "an evening at the tavern")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.FRESH_BREAD)), "bread is eaten first")


func test_input_goes_back_when_the_workshop_goes() -> void:
	var sim := _craft_town()
	var worker := func() -> Array[Villager]: return sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.CRAFT)
	_wait_for(sim, 3000, func() -> bool: return not worker.call().is_empty())
	var who: Villager = worker.call()[0]
	check(sim.town.demolish(sim.town.buildings[who.work_building].origin), "workshop demolished")
	check(who.task == Villager.Task.HAUL and who.carried > 0, "brings the goods back")


func test_homes_can_be_made_finer() -> void:
	var sim := _craft_town()
	var town := sim.town
	var home := town.building_at(Vector2i(35, 35))
	var places := sim.migration.housing()
	check(town.check_upgrade(Vector2i(35, 35)) == Town.UpgradeError.CANT_AFFORD, "needs cloth")
	check(town.check_upgrade(Vector2i(29, 35)) == Town.UpgradeError.NOT_HOME and town.check_upgrade(Vector2i(0, 0)) == Town.UpgradeError.NOT_HOME, "only homes")
	town.stock.add(Goods.Kind.CLOTH, 20)
	check(town.upgrade(Vector2i(35, 35)) == home and home.tier == 1, "finer")
	check(town.stock.amount(Goods.Kind.CLOTH) == 20 - BuildingTypes.upgrade_cost(1)[Goods.Kind.CLOTH], "paid for")
	check(sim.migration.housing() == places + BuildingTypes.FINE_HOUSING_BONUS, "more room")
	check(town.check_upgrade(Vector2i(35, 35)) == Town.UpgradeError.TOO_EARLY, "grander homes come with the next age")
	check(Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data()))).town.buildings[home.id].tier == 1, "saved")
	town.demolish(Vector2i(37, 31))
	check(town.check_upgrade(Vector2i(37, 35)) == Town.UpgradeError.NO_TAVERN, "needs a tavern")


## เมืองที่มีของและที่ว่างพอทดสอบทุกยุค
func _open_town(era: int) -> Simulation:
	var sim := _craft_town()
	sim.stories.enabled = false
	sim.town.stock.capacity = 2000
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 600)
	sim.town.set_era(era)
	return sim


## ที่ว่างติดถนนที่ใกล้กลางเมืองที่สุด ต่อถนนให้ถ้าจำเป็น
func _place(sim: Simulation, type: StringName, near := Vector2i(32, 32)) -> Building:
	var best := Town.NOWHERE
	for cell in Town.cells_in(Rect2i(near, Vector2i.ONE).grow(18)):
		if (best == Town.NOWHERE or cell.distance_squared_to(near) < best.distance_squared_to(near)) and sim.town.check_building(type, cell) == Town.BuildError.OK \
				and Town.adjacent_cells(sim.town.plan_building(type, cell)).any(sim.town.has_road):
			best = cell
	return sim.town.place_building(type, best) if best != Town.NOWHERE else null


func test_a_village_becomes_a_town_and_a_city() -> void:
	var sim := _open_town(0)
	var town := sim.town
	check(town.check_building(BuildingTypes.MINE, Vector2i(20, 20)) == Town.BuildError.TOO_EARLY, "locked at first")
	check(not sim.eras.advance() and town.era == 0, "not ready")
	while sim.residents().size() < Eras.PEOPLE[1]:
		sim.take_in()
	for home: Building in town.buildings.values():
		if home.type == BuildingTypes.COTTAGE and town.homes_of_tier(1) < Eras.HOMES[1]:
			town.upgrade(home.origin)
	check(not sim.eras.can_advance(), "coins are missing: %s" % [sim.eras.goals()])
	sim.trade.coins = 1000
	var told: Array[int] = []
	sim.eras.advanced.connect(func(era: int) -> void: told.append(era))
	check(sim.eras.advance() and town.era == 1 and sim.trade.coins == 1000 - Eras.COINS[1] and told == [1], "a town: %s" % [sim.eras.goals()])
	check(sim.villagers.all(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.NEW_ERA)), "everyone remembers")
	check(town.check_building(BuildingTypes.CASTLE, Vector2i(20, 20)) == Town.BuildError.TOO_EARLY, "the castle comes later")
	check(_place(sim, BuildingTypes.FOUNTAIN) != null, "a fountain can be built")
	var home: Building = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE and b.tier == 1)[0]
	check(town.upgrade(home.origin) == home and home.tier == 2 and Housing.capacity_of(home) >= 8, "a grand home")
	check(town.check_upgrade(home.origin) == Town.UpgradeError.ALREADY_FINE, "nothing finer")
	town.set_era(2)
	check(Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data()))).town.era == 2, "saved")
	var data := sim.to_data()
	data.town.erase("era")
	data.erase("eras")
	check(Simulation.from_data(bytes_to_var(var_to_bytes(data))).town.era == 0, "old saves are villages")


func test_the_castle_is_the_great_goal() -> void:
	var sim := _open_town(2)
	var limit := sim.heroes.limit()
	var spot := Town.NOWHERE
	for cell in Town.cells_in(Rect2i(12, 12, 36, 36)):
		if spot == Town.NOWHERE and sim.town.check_building(BuildingTypes.CASTLE, cell) == Town.BuildError.OK:
			for door in Town.adjacent_cells(sim.town.plan_building(BuildingTypes.CASTLE, cell)):
				if spot == Town.NOWHERE and sim.town.place_road(Town.road_path(Vector2i(34, 30), door)) \
						and sim.town.check_building(BuildingTypes.CASTLE, cell) == Town.BuildError.OK:
					spot = cell
	var castle := sim.build(BuildingTypes.CASTLE, spot)
	check(castle != null and sim.town.check_building(BuildingTypes.CASTLE, Vector2i(10, 10)) == Town.BuildError.ONLY_ONE, "one castle")
	var wins := [0]
	sim.eras.won.connect(func() -> void: wins[0] += 1)
	_run(sim, 400)
	check(castle.progress() > 0.0 and castle.progress() < 0.6 and wins[0] == 0, "takes a while: %s" % castle.progress())
	castle.labor_left = 1.0
	check(_comes(sim, 4000, func() -> bool: return wins[0] > 0), "won")
	check(sim.eras.won_day > 0 and sim.festival.on_day > 0 and sim.heroes.limit() == limit + Heroes.CASTLE_HEROES, "a feast and more heroes")
	check(sim.eras.goals().is_empty(), "nothing left to do")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.eras.won.connect(func() -> void: wins[0] += 1)
	_run(copy, 200)
	check(copy.eras.won_day == sim.eras.won_day and wins[0] == 1, "won only once")


func test_a_great_battle_before_the_castle_is_safe() -> void:
	var sim := _open_town(2)
	sim.raids.peaceful = false
	while sim.residents().size() < 40:
		sim.take_in()
	var castle: Building = null
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if castle == null and sim.town.check_building(BuildingTypes.CASTLE, cell) == Town.BuildError.OK:
			for door in Town.adjacent_cells(sim.town.plan_building(BuildingTypes.CASTLE, cell)):
				if castle == null and sim.town.place_road(Town.road_path(Vector2i(34, 30), door)):
					castle = sim.town.place_building(BuildingTypes.CASTLE, cell)
	check(castle != null and castle.connected, "a finished castle")
	_run(sim, 20)
	check(sim.siege.state == Siege.State.COMING and sim.siege.day() == sim.day() + 1 and sim.eras.won_day == 0, "warned a day ahead")
	check(sim.eras.goals().any(func(goal: Dictionary) -> bool: return goal.have < goal.need), "still something to do")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.siege.state == Siege.State.COMING and copy.siege.due == sim.siege.due, "saved")
	sim.raids.next_tick = sim.siege.due * 2
	sim.siege.due = sim.ticks + 20
	var kinds := {}
	sim.siege.began.connect(func(count: int) -> void:
		kinds["count"] = count
		for enemy in sim.raids.foes:
			kinds[enemy.kind] = true)
	check(_comes(sim, 5000, func() -> bool: return sim.siege.state == Siege.State.OVER), "it ends")
	check(kinds.get("count", 0) >= Siege.GOBLINS.x + Siege.OGRES.x and kinds.has(Foe.Kind.OGRE) and kinds.has(Foe.Kind.GOBLIN), "an army: %s" % [kinds])
	check(_comes(sim, 100, func() -> bool: return sim.eras.won_day > 0), "then the castle is safe")
	copy.raids.peaceful = true
	check(_comes(copy, 100, func() -> bool: return copy.eras.won_day > 0), "no battle in a peaceful town")


func test_decorations() -> void:
	var sim := _village()
	var town := sim.town
	var home: Building = town.building_at(Vector2i(35, 28))
	var spot := Vector2i(33, 29)
	check(town.check_decor(Decor.FLOWERS, spot) == Town.BuildError.OK, "open grass by the houses")
	var wood := town.stock.amount(Goods.Kind.WOOD)
	check(town.place_decor(Decor.FLOWERS, spot) and town.stock.amount(Goods.Kind.WOOD) == wood - 2, "costs a little wood")
	check(town.decor_at(spot) == Decor.FLOWERS and town.check_cell(spot) == Town.BuildError.OCCUPIED, "takes its cell")
	check(sim.pathfinder.is_walkable(spot), "people can still walk there")
	var one := sim.surroundings.beauty_of(home.id)
	check(is_equal_approx(one, Decor.BEAUTY[Decor.FLOWERS]), "the home beside it is prettier")
	town.place_decor(Decor.FLOWERS, spot + Vector2i(0, 1))
	var same := sim.surroundings.beauty_of(home.id) - one
	town.place_decor(Decor.WELL, spot + Vector2i(-1, 0))
	check(sim.surroundings.beauty_of(home.id) - one - same > same, "something new pleases more than another of the same")
	check(town.check_decor(Decor.STATUE, spot + Vector2i(-2, 0)) == Town.BuildError.TOO_EARLY, "statues belong to towns")
	town.set_era(1)
	for i in 6:
		town.place_decor([Decor.STATUE, Decor.LAMP, Decor.TREE, Decor.TOPIARY, Decor.BANNER, Decor.FLOWERS][i], spot + Vector2i(-2, i - 1), i % 4)
	check(sim.surroundings.beauty_of(home.id) <= Decor.MOST, "there is a limit")
	for yard in town.yards:
		check(town.check_decor(Decor.SEAT, yard.cell) == Town.BuildError.OCCUPIED, "the fire place stays free")
	var bench := Town.NOWHERE
	for cell in Town.cells_in(home.footprint().grow(4)):
		if town.check_decor(Decor.SEAT, cell) == Town.BuildError.OK:
			bench = cell
	check(town.place_decor(Decor.SEAT, bench, 2) and town.decor_facing(bench) == 2, "turned by the player")
	var sat := false
	for i in 6000:
		sim.tick()
		sat = sat or sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.SIT and v.cell() == bench)
	check(sat, "somebody sits on the bench")
	var other := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(other.town.decor_cells() == town.decor_cells() and other.town.decor_facing(bench) == 2, "saved")
	check(is_equal_approx(other.surroundings.beauty_of(home.id), sim.surroundings.beauty_of(home.id)), "and still pretty")
	for i in 200:
		sim.tick()
		other.tick()
	check(var_to_bytes(sim.to_data()) == var_to_bytes(other.to_data()), "goes on the same way")
	town.stock.spend({Goods.Kind.STONE: town.stock.amount(Goods.Kind.STONE) - 20})
	var stone := 20
	check(town.demolish(spot + Vector2i(-1, 0)) and town.decor_at(spot + Vector2i(-1, 0)) == &"" and town.stock.amount(Goods.Kind.STONE) == stone + 6, "half comes back")


func test_gifts_from_neighbours() -> void:
	var sim := _village()
	var spot := Vector2i(33, 29)
	var close: Array[Region.Place] = []
	sim.region.became_close.connect(func(place: Region.Place) -> void: close.append(place))
	sim.trade.coins = 1000
	check(sim.check_decor(Decor.LIGHTHOUSE, spot) == Town.BuildError.NOT_CLOSE and not sim.place_decor(Decor.LIGHTHOUSE, spot), "strangers send no gifts")
	sim.region.befriend(Region.Place.SALT_BAY, Region.LEVELS[-1] - 0.01)
	check(close.is_empty(), "almost")
	sim.region.befriend(Region.Place.SALT_BAY, 0.02)
	sim.region.befriend(Region.Place.SALT_BAY, 0.02)
	check(close == [Region.Place.SALT_BAY], "told once")
	check(sim.place_decor(Decor.LIGHTHOUSE, spot) and sim.trade.coins == 1000 - Decor.COINS[Decor.LIGHTHOUSE] and sim.town.decor_at(spot) == Decor.LIGHTHOUSE, "paid in coins")
	check(sim.check_decor(Decor.WINDMILL, spot + Vector2i(0, 1)) == Town.BuildError.NOT_CLOSE, "each town has its own")
	sim.trade.coins = 100
	check(sim.check_decor(Decor.LIGHTHOUSE, spot + Vector2i(0, 1)) == Town.BuildError.NO_COINS, "no coins")
	check(sim.town.demolish(spot) and sim.trade.coins == 100 + Decor.COINS[Decor.LIGHTHOUSE] / 2, "half the coins come back")
	for type in Decor.NAMES:
		check(Decor.HINTS.has(type) and Decor.BEAUTY.has(type) and Decor.COSTS.has(type) and (Decor.COINS.has(type) == Decor.GIFTS.has(type)), "complete: %s" % type)


## ถ้าเปิดไว้ Godot จะแก้ไฟล์ .import เองตอนเปิดเกม แล้ว git pull ในเครื่องเจ้าของจะไม่ผ่าน
func test_godot_leaves_import_files_alone() -> void:
	var folders: Array[String] = ["res://assets"]
	var seen := 0
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for inner in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(inner))
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".import"):
				seen += 1
				check(not "detect_3d/compress_to=1" in FileAccess.get_file_as_string(folder.path_join(file)), "%s: set detect_3d/compress_to=0" % file)
	check(seen > 50, "found the import files")


func test_danger_levels() -> void:
	var sim := _village()
	check(Simulation.new(Vector2i(32, 32), 1).raids.level == Raids.Level.NORMAL, "normal at first")
	var counts: Array[int] = []
	for level: Raids.Level in [Raids.Level.NORMAL, Raids.Level.HARD]:
		var town := _village()
		while town.residents().size() < 60:
			town.take_in()
		town.raids.level = level
		town.raids.next_kind = Foe.Kind.GOBLIN
		town.ticks = Raids.tick_of(6, 18.0)
		town.raids.next_tick = town.ticks
		town.tick()
		counts.append(town.raids.foes.size())
	check(counts[1] > counts[0] and counts[0] > 1 and counts[1] <= Raids.MAX_FOES[Raids.Level.HARD], "more of them: %s" % [counts])
	sim.raids.level = Raids.Level.HARD
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.raids.level == Raids.Level.HARD, "saved")
	check(copy.battle.rescue_time() < Battle.RESCUE_TIME, "less time to help the fallen")
	var old := sim.to_data()
	old.raids.erase("level")
	old.raids.peaceful = true
	check(Simulation.from_data(old).raids.peaceful, "towns saved before this keep their peace")


func test_music_fits_the_moment() -> void:
	check(Music.pick(22.0, Seasons.Kind.SUMMER) == Music.DUSK and Music.pick(3.0, Seasons.Kind.WINTER) == Music.DUSK, "evening")
	check(Music.pick(9.0, Seasons.Kind.SPRING) in Music.DAY, "day")
	check(Music.pick(9.0, Seasons.Kind.SPRING, Music.DAY[0]) != Music.DAY[0], "not the same twice")
	check(Music.pick(9.0, Seasons.Kind.WINTER) == Music.SNOW and Music.pick(9.0, Seasons.Kind.WINTER, Music.SNOW) in Music.DAY, "winter")
	for tune: StringName in Music.DAY + [Music.SNOW, Music.DUSK, Music.DANGER] as Array[StringName]:
		check(ResourceLoader.exists(Music.FOLDER % tune), "there is a file: %s" % tune)


func test_seasons() -> void:
	check(Seasons.of(1) == Seasons.Kind.SPRING and Seasons.of(3) == Seasons.Kind.SPRING and Seasons.of(4) == Seasons.Kind.SUMMER, "three days each")
	check(Seasons.of(10) == Seasons.Kind.WINTER and Seasons.of(13) == Seasons.Kind.SPRING, "winter on day 10, then spring again")
	check(Seasons.next_start(Seasons.Kind.WINTER, 7) == 10 and Seasons.next_start(Seasons.Kind.WINTER, 10) == 10 and Seasons.next_start(Seasons.Kind.WINTER, 11) == 22, "next winter")
	check(is_equal_approx(Seasons.time_of_year((3.0 - 8.0 / 24.0) * Simulation.DAY_SECONDS), 1.0), "the year runs on without steps")
	var sim := _village()
	var farm := sim.town.place_building(BuildingTypes.FARM, Vector2i(31, 34))
	var grown: Array[float] = []
	for day in [2, 8, 11]:
		sim.ticks = Raids.tick_of(day, 3.0)
		farm.ready = 0.0
		sim.tick()
		grown.append(farm.ready)
	check(grown[1] > grown[0] and grown[2] < grown[0] * 0.5, "a good autumn and a poor winter %s" % [grown])
	sim.hearth.season = Seasons.Kind.SPRING
	var logs := sim.hearth.wood_needed()
	sim.hearth.season = Seasons.Kind.WINTER
	check(sim.hearth.wood_needed() == logs * 2, "twice the firewood")
	var seen: Array[int] = []
	sim.season_began.connect(func(season: Seasons.Kind) -> void: seen.append(season))
	sim.ticks = Raids.tick_of(10, 6.9)
	for i in 200:
		sim.tick()
	check(seen == [Seasons.Kind.WINTER], "winter is announced once")
	check(sim.villagers.all(func(v: Villager) -> bool:
		return v.memories.any(func(memory: Dictionary) -> bool: return memory.kind == Memories.Kind.FIRST_SNOW)), "everyone remembers the first snow")


func test_new_maps_are_good_places() -> void:
	var size := Vector2i(64, 64)
	var found: Array[int] = []
	for first in [1, 5000, 123456]:
		var map_seed := MapFinder.find(size, first)
		found.append(map_seed)
		check(MapFinder.is_good(WorldMap.new(size, map_seed)), "a good place near %d" % first)
		var sim := Simulation.new(size, map_seed)
		check(sim.raids.send(Foe.Kind.WOLF, 1), "and roads from outside")
	check(MapFinder.find(size, found[1]) == found[1], "the same map again")
	check(not MapFinder.is_good(WorldMap.new(size, 7)) and MapFinder.find(size, 7) == 8, "a poor place is passed over")


func test_goods_are_gathered_for_a_plan() -> void:
	var sim := _village()
	var stock := sim.town.stock
	stock.capacity = 300
	stock.spend({Goods.Kind.STONE: stock.amount(Goods.Kind.STONE) - 250} as Dictionary[int, int])
	stock.set_targets(Goods.Kind.STONE, 100, 300)
	stock.spend({Goods.Kind.STONE: 1} as Dictionary[int, int])
	stock.add(Goods.Kind.STONE, 51)
	stock.spend({Goods.Kind.STONE: 60} as Dictionary[int, int])
	check(not stock.wants(Goods.Kind.STONE), "enough for every day")
	check(sim.gather_for(BuildingTypes.cost_of(BuildingTypes.CASTLE)).has(Goods.Kind.STONE) and stock.wants(Goods.Kind.STONE), "but not for a castle")
	check(sim.gather_for({Goods.Kind.STONE: 10} as Dictionary[int, int]).is_empty(), "nothing missing")


func test_ore_becomes_tools() -> void:
	var sim := _open_town(1)
	var mine := _place(sim, BuildingTypes.MINE)
	var smithy := _place(sim, BuildingTypes.SMITHY)
	check(mine != null and smithy != null and sim.town.can_get(Goods.Kind.TOOLS), "both stand")
	check(mine.efficiency >= Production.DEEP_MINE and mine.efficiency <= 1.0, "digs anywhere")
	var stock := sim.town.stock
	stock.spend({Goods.Kind.ORE: stock.amount(Goods.Kind.ORE), Goods.Kind.TOOLS: stock.amount(Goods.Kind.TOOLS)} as Dictionary[int, int])
	mine.ready = 20.0
	check(_comes(sim, 6000, func() -> bool: return stock.amount(Goods.Kind.ORE) > 0), "ore comes in")
	check(_comes(sim, 9000, func() -> bool: return stock.amount(Goods.Kind.TOOLS) > 0), "tools are made")


func test_neighbours_ask_for_goods() -> void:
	var sim := _open_town(0)
	sim.raids.peaceful = true
	var asks := sim.requests
	_run(sim, 7000)
	check(asks.open.is_empty(), "nobody asks a village")
	sim.town.set_era(1)
	check(_comes(sim, 14000, func() -> bool: return asks.open.size() == 1), "a town is asked")
	var request := asks.open[0]
	check(request.amount >= Requests.LOT and request.amount % Requests.LOT == 0 and request.coins > 0 and request.until > sim.ticks, "makes sense: %s" % [request])
	check(request.kind in Region.WANTS[request.place] and asks._can_make(request.kind), "something we can make")
	var stock := sim.town.stock
	stock.spend({request.kind: stock.amount(request.kind)} as Dictionary[int, int])
	check(asks.check_send(0) == Requests.SendError.NO_GOODS and not asks.send(0) and asks.open.size() == 1, "not enough yet")
	stock.add(request.kind, request.amount + 5)
	var coins := sim.trade.coins
	check(asks.send(0) and stock.amount(request.kind) == 5 and sim.trade.coins == coins + request.coins and stock.wants(request.kind), "sent and paid")
	check(sim.region.friendship[request.place] == Requests.FRIENDSHIP and asks.done == 1 and asks.open.is_empty(), "friends")
	check(asks.couriers.size() == 1 and asks.couriers[0].is_walking(), "a cart leaves")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	for i in 3000:
		sim.tick()
		copy.tick()
	check(var_to_str(sim.requests.to_data()) == var_to_str(copy.requests.to_data()), "saved and loaded")
	check(sim.requests.couriers.is_empty(), "the cart is gone")
	var missed: Array[Dictionary] = []
	asks.missed.connect(func(late: Dictionary) -> void: missed.append(late))
	check(_comes(sim, 14000, func() -> bool: return not asks.open.is_empty()), "asked again")
	check(_comes(sim, 24000, func() -> bool: return not missed.is_empty()) and sim.ticks >= missed[0].until, "too late")


func test_fine_homes_pay_taxes() -> void:
	var sim := _open_town(1)
	var town := sim.town
	var homes := town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE)
	town.upgrade(homes[0].origin)
	town.upgrade(homes[1].origin)
	town.upgrade(homes[1].origin)
	check(homes[0].tier == 1 and homes[1].tier == 2, "one fine, one grand")
	var got: Array[Array] = []
	sim.taxes.collected.connect(func(coins: int, paid: int, short: int) -> void: got.append([coins, paid, short]))
	var lived_in: Dictionary[int, bool] = {homes[0].id: true, homes[1].id: true}
	var coins := sim.trade.coins
	var cloth := town.stock.amount(Goods.Kind.CLOTH)
	sim.taxes.collect(lived_in)
	check(got == [[Taxes.COINS[1] + Taxes.COINS[2], 2, 0]] and sim.trade.coins == coins + got[0][0] and town.stock.amount(Goods.Kind.CLOTH) == cloth - 1, "both pay: %s" % [got])
	town.stock.spend({Goods.Kind.ALE: town.stock.amount(Goods.Kind.ALE)} as Dictionary[int, int])
	sim.taxes.collect(lived_in)
	check(got[1] == [0, 0, 2] and sim.trade.coins == coins + got[0][0], "no ale, no taxes")
	got.clear()
	town.stock.add(Goods.Kind.ALE, 100)
	_run(sim, 6000)
	check(got.size() == 1, "once a day: %s" % [got])


func test_schools_chapels_and_fountains_help() -> void:
	var sim := _open_town(1)
	var who := sim.villagers[0]
	who.practice = {}
	who.talent = 1
	who.gift = Skills.Kind.BOW
	sim.memories.practice(who, Skills.Kind.AXE)
	check(who.practice[Skills.Kind.AXE] == 1, "learns by doing")
	check(_place(sim, BuildingTypes.SCHOOL) != null, "a school")
	sim.memories.practice(who, Skills.Kind.AXE)
	check(who.practice[Skills.Kind.AXE] == 3, "learns faster")
	_wait_for(sim, 10, func() -> bool: return false)
	var home: Building = sim.town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE)[0]
	check(sim.surroundings.cheers_of(home.id).is_empty(), "nothing yet")
	var fountain := _place(sim, BuildingTypes.FOUNTAIN, home.origin)
	check(fountain != null and _place(sim, BuildingTypes.CHAPEL, home.origin) != null, "a chapel and a fountain")
	check(sim.surroundings.cheers_of(home.id).size() == 2, "both cheer: %s" % [sim.surroundings.cheers_of(home.id)])
	who.home = home.id
	check(sim.memories.causes(who).filter(func(cause: Dictionary) -> bool: return cause.text in Surroundings.CHEER_NAMES.values()).size() == 2, "felt")
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.set_targets(kind, 0, 1)
	sim.zones.clear(Rect2i(0, 0, 64, 64))
	check(_comes(sim, 6000, func() -> bool: return sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.SIT)), "sits by the water")
	sim.town.demolish(fountain.origin)
	check(not sim.villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.SIT), "gets up when it goes")


func test_watchtowers_see_and_shoot() -> void:
	var sim := _open_town(1)
	var tower := _place(sim, BuildingTypes.WATCHTOWER)
	sim.villagers.clear()
	var shots := [0, 0]
	sim.battle.tower_shot.connect(func(from: Building, _enemy: Foe, is_hit: bool) -> void: shots[int(is_hit)] += int(from == tower))
	check(sim.raids.send(Foe.Kind.WOLF, 3), "wolves come")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	_run(sim, 260)
	check(sim.raids.foes.all(func(enemy: Foe) -> bool: return enemy.spotted) and shots[0] + shots[1] >= 2, "sees and shoots: %s" % [shots])
	check(sim.raids.foes.size() < 3 or sim.raids.foes.any(func(enemy: Foe) -> bool: return enemy.health < Foe.HEALTH[Foe.Kind.WOLF]), "arrows hurt")
	_run(copy, 260)
	check(copy.raids.foes.map(func(enemy: Foe) -> float: return enemy.health) == sim.raids.foes.map(func(enemy: Foe) -> float: return enemy.health), "a loaded town shoots the same")


func test_old_saves_get_the_new_goods() -> void:
	var sim := _village()
	var data := sim.to_data()
	for table: String in ["amounts", "low", "high", "wanted"]:
		for kind: int in [Goods.Kind.BREAD, Goods.Kind.WOOL, Goods.Kind.CLOTH, Goods.Kind.ALE]:
			data.town.stock[table].erase(kind)
	var old := Simulation.from_data(bytes_to_var(var_to_bytes(data)))
	check(old.town.stock.amount(Goods.Kind.BREAD) == 0 and old.town.stock.wants(Goods.Kind.BREAD), "new goods start empty")
	for i in 100:
		old.tick()


func test_merchants_come_and_trade() -> void:
	var sim := _village()
	var trade := sim.trade
	trade.coins = 0
	sim.town.stock.capacity = 300
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 100)
	check(trade.come(Region.Place.GREY_MINE) and trade.state == Trade.State.COMING, "on the way")
	check(not trade.deal_with(0), "no deals from far away")
	for i in 100:
		sim.tick()
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	for i in 1500:
		if trade.state == Trade.State.STAYING:
			break
		sim.tick()
		copy.tick()
	check(trade.state == Trade.State.STAYING, "arrived")
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future with a merchant")
	check(sim.town.hall_cells().has(trade.merchant.cell()), "stands at the town hall")
	var sale := trade.deals.find_custom(func(deal: Dictionary) -> bool: return deal.is_sale)
	var purchase := trade.deals.find_custom(func(deal: Dictionary) -> bool: return not deal.is_sale)
	var sold: Goods.Kind = trade.deals[sale].kind
	var bought: Goods.Kind = trade.deals[purchase].kind
	check(trade.check_deal(purchase) == Trade.DealError.NO_COINS and not trade.deal_with(purchase), "no money yet")
	var before := sim.town.stock.amount(sold)
	check(trade.deal_with(sale) and trade.coins == trade.deals[sale].price and sim.town.stock.amount(sold) == before - Trade.LOT, "sold")
	check(sim.region.friendship[Region.Place.GREY_MINE] > 0.0, "a deal makes friends")
	trade.coins = 500
	sim.town.stock.capacity = 999
	before = sim.town.stock.amount(bought)
	check(trade.deal_with(purchase) and sim.town.stock.amount(bought) == before + Trade.LOT and trade.coins == 500 - trade.deals[purchase].price, "bought")
	trade.deals[sale].lots = 0
	check(trade.check_deal(sale) == Trade.DealError.SOLD_OUT, "sold out")
	sim.town.stock.spend({sold: sim.town.stock.amount(sold)})
	trade.deals[sale].lots = 3
	check(trade.check_deal(sale) == Trade.DealError.NO_GOODS, "nothing to sell")
	sim.town.stock.add(sold, sim.town.stock.capacity)
	sim.town.stock.set_targets(sold, 10, 280)
	trade.auto_sell = true
	for deal in trade.deals:
		deal.lots = 0
	trade.deals[sale].lots = 3
	for i in Trade.AUTO_TICKS:
		sim.tick()
	check(trade.deals[sale].lots == 2, "sells what is spare by itself")
	for i in 6000:
		if trade.state == Trade.State.AWAY:
			break
		sim.tick()
	check(trade.state == Trade.State.AWAY and trade.next_tick > sim.ticks, "gone, and another will come")
	var old := sim.to_data()
	old.erase("trade")
	old.erase("region")
	check(Simulation.from_data(bytes_to_var(var_to_bytes(old))).trade.next_tick > sim.ticks, "old saves get merchants")


## เมืองพร้อมออกเดินทาง มีของและคนครบ
func _travel_town(people := 20) -> Simulation:
	var sim := _village()
	sim.raids.peaceful = true
	sim.migration.auto_accept = false
	sim.town.stock.capacity = 900
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 400 - sim.town.stock.amount(kind))
	while sim.villagers.size() < people:
		sim._add_villager("นักเดินทาง %d" % sim.villagers.size(), {Skills.Kind.AXE: Skills.rounds_for(4)} as Dictionary[int, int], [Traits.Kind.BRAVE] as Array[int], sim.villagers[0].cell())
	sim._settle()
	return sim


func _wait_trip(sim: Simulation, trip: Trip, state: Trip.State, limit := 8000) -> bool:
	return _comes(sim, limit, func() -> bool: return trip.state == state)


func _run(sim: Simulation, count: int) -> void:
	for i in count:
		sim.tick()


func _comes(sim: Simulation, limit: int, is_done: Callable) -> bool:
	return _wait_for(sim, limit, is_done) < limit


func test_caravan_sells_far_away() -> void:
	var sim := _travel_town()
	sim.trade.coins = 0
	var trips := sim.expeditions
	var left := [0, 0]
	sim.villager_set_out.connect(func(_who: Villager) -> void: left[0] += 1)
	sim.villager_returned.connect(func(_who: Villager) -> void: left[1] += 1)
	sim.region.quiet_until[Region.Place.RED_CAMP] = 999999
	var people := trips.candidates(Trip.Kind.TRADE).slice(0, 2)
	var cargo: Dictionary[int, int] = {Goods.Kind.BREAD: 30}
	check(trips.check_send(Trip.Kind.TRADE, Region.Place.GREY_MINE, people) == Expeditions.SendError.NO_GOODS, "nothing to sell")
	check(trips.check_send(Trip.Kind.TRADE, Region.Place.GREY_MINE, people.slice(0, 1), cargo) == Expeditions.SendError.TOO_HEAVY, "too much for one")
	check(trips.check_send(Trip.Kind.TRADE, Region.Place.GREY_MINE, [] as Array[Villager], cargo) == Expeditions.SendError.NOBODY, "nobody goes")
	check(trips.check_send(Trip.Kind.TRADE, Region.Place.GREY_MINE, sim.villagers.slice(0, 11), cargo) == Expeditions.SendError.TOO_MANY, "too many")
	var worth := trips.worth(Region.Place.GREY_MINE, cargo)
	var stone := sim.town.stock.amount(Goods.Kind.STONE)
	var trip := trips.send(Trip.Kind.TRADE, Region.Place.GREY_MINE, people, sim.ticks, cargo, Goods.Kind.STONE)
	check(trip != null and sim.town.stock.amount(Goods.Kind.BREAD) == 370, "packed: %d" % sim.town.stock.amount(Goods.Kind.BREAD))
	check(_wait_trip(sim, trip, Trip.State.GOING, 3000), "on the road")
	check(sim.villagers.size() == 18 and trip.members.size() == 2 and sim.residents().size() == 20 and left[0] == 2, "gone from the map")
	for i in 300:
		sim.tick()
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.stock.capacity = sim.town.stock.capacity
	copy.town.stock.load_data(sim.town.stock.to_data())
	for i in 200:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future with people away")
	check(_wait_trip(sim, trip, Trip.State.RETURNING), "sold, on the way back")
	check(trip.coins < worth and trip.cargo.get(Goods.Kind.STONE, 0) > 0, "bought stone with the money")
	check(sim.region.friendship[Region.Place.GREY_MINE] > 0.05, "friends")
	check(_comes(sim, 8000, func() -> bool: return trips.trips.is_empty()), "home")
	check(sim.villagers.size() == 20 and left[1] == 2 and sim.trade.coins == trip.coins, "everyone is back with the coins")
	check(sim.town.stock.amount(Goods.Kind.STONE) >= mini(stone + trip.cargo[Goods.Kind.STONE], 400), "and the stone")


func test_the_fight_window_shows_the_real_fight() -> void:
	var sim := _travel_town()
	sim.raids.level = Raids.Level.NORMAL
	var raid := Fray.of_town(sim, Fray.Kind.RAID)
	check(sim.raids.send(Foe.Kind.BANDIT, 3), "bandits come")
	var dealt: Array[float] = [0.0, 0.0]
	sim.battle.hurt.connect(func(_who: Villager, enemy: Foe, power: float) -> void:
		dealt[0] += power
		check(raid.foes().get(enemy.id, -9) == Foe.Kind.BANDIT, "the one being hit is on the stage"))
	sim.battle.wounded.connect(func(_who: Villager, _enemy: Foe, power: float) -> void: dealt[1] += power)
	var most := 0
	for i in 12000:
		sim.tick()
		most = maxi(most, raid.people().size())
		check(raid.people().size() <= Fray.MOST_PEOPLE and raid.foes_left() >= 0.0 and raid.foes_left() <= 1.01, "sane bars")
		if sim.raids.foes.is_empty():
			break
	check(most > 0 and dealt[0] > 0.0, "people fought: %d for %.1f" % [most, dealt[0]])
	var before := var_to_bytes(sim.to_data())
	raid.title()
	raid.people()
	raid.crowd()
	check(var_to_bytes(sim.to_data()) == before, "looking changes nothing")


func test_beating_a_lair_keeps_the_town_safe() -> void:
	var sim := _travel_town()
	sim.trade.coins = 0
	var trips := sim.expeditions
	var place := Region.Place.WOLF_GORGE
	var people := trips.candidates(Trip.Kind.FIGHT).slice(0, 8)
	check(Expeditions.odds_level(trips.odds(place, people)) == 3, "clear advantage: %.2f" % trips.odds(place, people))
	check(Expeditions.odds_level(trips.odds(Region.Place.OGRE_CAVE, people.slice(0, 2))) == 0, "two against ogres is mad")
	var trip := trips.send(Trip.Kind.FIGHT, place, people, sim.ticks)
	check(trips.check_send(Trip.Kind.FIGHT, place, trips.candidates(Trip.Kind.FIGHT).slice(0, 3)) == Expeditions.SendError.ALREADY_THERE, "one party at a time")
	check(_wait_trip(sim, trip, Trip.State.FIGHTING), "fighting")
	for i in 40:
		sim.tick()
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.stock.capacity = sim.town.stock.capacity
	copy.town.stock.load_data(sim.town.stock.to_data())
	for i in 200:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future in the middle of a fight")
	check(_wait_trip(sim, trip, Trip.State.RETURNING) and trip.has_won, "won")
	check(not sim.region.sends(Foe.Kind.WOLF, sim.ticks) and sim.region.sends(Foe.Kind.GOBLIN, sim.ticks), "no wolves for some days")
	check(trips.check_send(Trip.Kind.FIGHT, place, trips.candidates(Trip.Kind.FIGHT).slice(0, 3), {} as Dictionary[int, int], sim.ticks) == Expeditions.SendError.QUIET, "nobody left to fight")
	check(sim.region.foes_at(place) > Region.LAIR_COUNT[place], "they come back stronger")
	check(_comes(sim, 8000, func() -> bool: return trips.trips.is_empty()), "home")
	check(sim.trade.coins == Region.LAIR_COINS[place] and sim.villagers.size() == 20, "treasure")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.deeds.get(Battle.Deed.FELLED, 0) > 0), "deeds remembered")


func test_stranded_party_can_be_saved_or_lost() -> void:
	for is_saved: bool in [true, false]:
		var sim := _travel_town()
		sim.trade.coins = 0
		var trips := sim.expeditions
		var place := Region.Place.OGRE_CAVE
		var stuck := [0]
		var died: Array[Villager] = []
		trips.got_stranded.connect(func(_trip: Trip) -> void: stuck[0] += 1)
		sim.villager_died.connect(func(who: Villager) -> void: died.append(who))
		var trip := trips.send(Trip.Kind.FIGHT, place, trips.candidates(Trip.Kind.FIGHT).slice(0, 3), sim.ticks)
		check(_wait_trip(sim, trip, Trip.State.FIGHTING), "ogres")
		for who in trip.members:
			who.health = 0.05
		check(_wait_trip(sim, trip, Trip.State.RETURNING, 100) and not trip.has_won, "all hurt but standing: they come back")
		trip.state = Trip.State.FIGHTING
		trip.foes.assign([5.0, 5.0, 5.0])
		for who in trip.members:
			who.health = 0.0
		check(_wait_trip(sim, trip, Trip.State.STRANDED, 100) and stuck[0] == 1, "all down: stranded")
		var names := trip.members.map(func(v: Villager) -> String: return v.name)
		if is_saved:
			check(trips.check_send(Trip.Kind.RESCUE, place, trips.candidates(Trip.Kind.FIGHT).slice(0, 2)) == Expeditions.SendError.NOT_ENOUGH_HANDS, "needs three to carry three")
			var helpers := trips.send(Trip.Kind.RESCUE, place, trips.candidates(Trip.Kind.FIGHT).slice(0, 3), sim.ticks)
			check(helpers != null and _wait_trip(sim, helpers, Trip.State.RETURNING) and helpers.members.size() == 6 and trips.trips.size() == 1, "found them")
			check(_comes(sim, 9000, func() -> bool: return trips.trips.is_empty()), "home")
			check(sim.villagers.size() == 20 and died.is_empty(), "nobody died")
			check(_comes(sim, 6000, func() -> bool: return sim.villagers.filter(func(v: Villager) -> bool: return v.name in names).all(
				func(v: Villager) -> bool: return v.task != Villager.Task.DOWN)), "carried to bed")
		else:
			check(_comes(sim, 6200, func() -> bool: return trips.trips.is_empty()), "too late")
			check(died.size() == 3 and sim.residents().size() == 17, "three lost for good")
			check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e.kind == Chronicle.Kind.LOST_FAR), "written down")


## ทุกเรื่อง ทุกทางเลือก จ่ายตามที่บอก ได้ผลตามที่บอก และข้อความครบไม่มีช่องว่าง
func test_every_story_and_choice() -> void:
	for kind: Stories.Kind in Stories.Kind.values():
		for choice in 2:
			var sim := _travel_town(32)
			var stories := sim.stories
			var stock := sim.town.stock
			sim.trade.coins = 100
			sim.raids.peaceful = false
			sim.raids.next_tick = 999999
			sim.ticks = Raids.tick_of(7, 12.0)
			for cell in 9:
				sim.regrowth.note_cut(Vector2i(20 + cell, 50), sim.ticks)
			sim._production.refresh()
			var origin := Vector2i(35, 34)
			while sim.town.place_building(BuildingTypes.FARM, origin) == null and origin.y < 60:
				origin.y += 1
			for building: Building in sim.town.buildings.values():
				building.connected = true
			stock.capacity = 900
			check(stories.can_happen(kind), "%s can happen" % Stories.TITLES[kind])
			stories.start(kind)
			var before := {}
			for goods: Goods.Kind in Goods.Kind.values():
				before[goods] = stock.amount(goods)
			var people := sim.villagers.size()
			var cost: Dictionary = stories.cost() if choice == 0 else {}
			var coins := stories.coin_cost() if choice == 0 else 0
			var place: int = stories.pending.place
			for text: String in [Stories.TEXTS[kind], Stories.CHOICES[kind][choice][0], Stories.CHOICES[kind][choice][1]]:
				check("{" not in stories.fill(text) and "  " not in stories.fill(text), "text of %s: %s" % [Stories.TITLES[kind], stories.fill(text)])
			var told := [""]
			stories.ended.connect(func(_kind: Stories.Kind, _choice: int, result: String) -> void: told[0] = result)
			check(stories.choose(choice) and stories.pending.is_empty(), "chosen")
			check(told[0].length() > 5 and "{" not in told[0], "result of %s: %s" % [Stories.TITLES[kind], told[0]])
			for goods: int in cost:
				check(stock.amount(goods) == before[goods] - cost[goods], "%s: goods paid" % Stories.TITLES[kind])
			var name: String = Stories.TITLES[kind]
			match kind:
				Stories.Kind.HUNGRY_TOWN, Stories.Kind.GUARD_TOWN:
					check((sim.region.friendship[place] > 0.1) == (choice == 0) and sim.trade.coins == 100 - coins, name)
				Stories.Kind.REFUGEES:
					check(sim.villagers.size() == people + (Stories.REFUGEES if choice == 0 else 0), name)
				Stories.Kind.FEVER:
					check(sim.villagers.any(func(v: Villager) -> bool: return v.health < 0.9) == (choice == 1), name)
				Stories.Kind.FOREST_SPIRIT:
					check((sim.regrowth.count() < 9) == (choice == 0), name)
				Stories.Kind.BARD, Stories.Kind.GOOD_HARVEST:
					check((sim.festival.on_day == 7) == (choice == 0), name)
					check(kind != Stories.Kind.GOOD_HARVEST or choice == 0 or stock.amount(Goods.Kind.CROPS) == before[Goods.Kind.CROPS] + Stories.HARVEST, name)
				Stories.Kind.TEACHER:
					check(sim.trade.coins == 100 - coins and sim.villagers.any(func(v: Villager) -> bool:
						return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.LEARNED)) == (choice == 0), name)
				Stories.Kind.QUARREL:
					check(sim.villagers.any(func(v: Villager) -> bool:
						return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.UNFAIR)) == (choice == 1), name)
				Stories.Kind.TOLL:
					check(sim.raids.is_calm() == (choice == 0) and sim.region.sends(Foe.Kind.BANDIT, sim.ticks) == (choice == 1), name)
				Stories.Kind.OGRE:
					check(sim.raids.is_calm() == (choice == 0), name)
				Stories.Kind.OLD_MAP:
					check(sim.trade.coins == 135 if choice == 1 else sim.trade.coins == 100 + Stories.TREASURE or sim.villagers.any(func(v: Villager) -> bool: return v.health < 0.9), name)
				Stories.Kind.BROKEN_CART:
					check(sim.trade.coins == (125 if choice == 0 else 100), name)
				Stories.Kind.FALLEN_STAR:
					check(sim.trade.coins == (100 if choice == 0 else 160), name)
			check(sim.chronicle.entries[-1].kind == Chronicle.Kind.STORY, "written down")
			_run(sim, 20)


func test_stories_wait_and_are_saved() -> void:
	var sim := _travel_town()
	sim.trade.coins = 0
	sim.stories.enabled = true
	sim.trade.coins = 0
	sim.stories.next_tick = sim.ticks + 5
	var seen: Array[int] = [0]
	sim.stories.came.connect(func() -> void: seen[0] += 1)
	check(_comes(sim, 100, func() -> bool: return not sim.stories.pending.is_empty()) and seen[0] == 1, "a story comes")
	check(not sim.is_quiet() and not sim.is_winding_down(), "time does not race while it waits")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.stories.pending == sim.stories.pending, "still waiting after loading")
	check(_comes(sim, 1010, func() -> bool: return sim.stories.pending.is_empty()), "answers itself")
	check(sim.stories.next_tick > sim.ticks, "another one later")
	sim.stories.start(Stories.Kind.GUARD_TOWN)
	check(not sim.stories.can_choose(0) and not sim.stories.choose(0) and sim.stories.can_choose(1), "cannot pay what we do not have")
	var old := sim.to_data()
	old.erase("stories")
	old.erase("festival")
	var older := Simulation.from_data(bytes_to_var(var_to_bytes(old)))
	check(older.stories.pending.is_empty() and older.stories.next_tick > older.ticks and older.festival.on_day == 0, "old save")
	var kinds: Dictionary[int, bool] = {}
	sim.stories.choose(1)
	for i in 40:
		sim.stories.next_tick = sim.ticks
		sim.trade.coins = 60
		sim.tick()
		kinds[sim.stories.pending.get("kind", -1)] = true
		if not sim.stories.pending.is_empty():
			sim.stories.choose(1)
	check(kinds.size() >= 8, "different stories: %d" % kinds.size())


func test_festival_brings_everyone_together() -> void:
	var sim := _travel_town(24)
	var festival := sim.festival
	sim.ticks = Raids.tick_of(3, 15.0)
	var cost := festival.cost()
	var ale := sim.town.stock.amount(Goods.Kind.ALE)
	check(cost[Goods.Kind.ALE] == 12 and festival.hold(sim.day(), sim.hour(), true) and sim.town.stock.amount(Goods.Kind.ALE) == ale - 12, "paid for")
	check(festival.check_hold(sim.day(), true) == Festival.HoldError.ALREADY, "one at a time")
	check(_comes(sim, 1000, func() -> bool: return festival.is_on), "begins in the evening")
	check(_comes(sim, 700, func() -> bool:
		return sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.CELEBRATE).size() >= 18), "almost everybody comes")
	var played := {}
	for villager in sim.villagers.filter(festival.is_musician):
		played[festival.instrument(villager)] = true
	check(played.size() == Festival.MUSICIANS and Festival.MUSICIANS == Band.Part.size(), "a full band, each with an instrument of their own")
	check(sim.villagers.all(func(v: Villager) -> bool: return festival.is_musician(v) or festival.instrument(v) == -1), "the others dance")
	var places := {}
	for villager in sim.villagers:
		if villager.task == Villager.Task.CELEBRATE:
			places[villager.work_cell] = true
	check(not places.has(festival.pole) and places.size() == sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.CELEBRATE).size(), "own place each")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.stock.capacity = sim.town.stock.capacity
	copy.town.stock.load_data(sim.town.stock.to_data())
	_run(sim, 300)
	_run(copy, 300)
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future")
	check(_comes(sim, 1400, func() -> bool: return not festival.is_on), "ends")
	check(sim.villagers.filter(func(v: Villager) -> bool:
		return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.FESTIVAL)).size() >= 20, "remembered")
	check(festival.check_hold(sim.day(), true) == Festival.HoldError.TOO_SOON, "not every night")
	check(sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e.kind == Chronicle.Kind.FESTIVAL), "written down")
	festival.last_day = -99
	festival.plan(sim.day() + 1, 12.0)
	check(_comes(sim, 7000, func() -> bool: return festival.is_on), "again")
	sim.raids.send(Foe.Kind.WOLF, 2)
	sim.tick()
	check(not festival.is_on and not sim.villagers.any(func(v: Villager) -> bool: return v.task in Festival.TASKS), "danger ends it")
	festival.plan(sim.day(), sim.hour())
	check(festival.on_day == sim.day() + 1, "too late today")


## คำบอกโอกาสชนะต้องตรงกับผลจริง
func test_odds_are_honest() -> void:
	var wins: Array[int] = [0, 0, 0, 0]
	var fights: Array[int] = [0, 0, 0, 0]
	var sim := _travel_town(24)
	var trips := sim.expeditions
	for size in range(1, 11):
		for place: Region.Place in Region.LAIRS:
			var people := trips.candidates(Trip.Kind.FIGHT).slice(0, size)
			var level := Expeditions.odds_level(trips.odds(place, people))
			for attempt in 12:
				var trip := Trip.new()
				trip.kind = Trip.Kind.TRADE
				trip.place = place
				for who in people:
					var fighter := Villager.new()
					fighter.load_data(who.to_data())
					trip.members.append(fighter)
				trips._start_fight(trip, Region.LAIR_FOES[place], sim.region.foes_at(place))
				while trip.state == Trip.State.FIGHTING:
					trips._fight(trip, 0)
				fights[level] += 1
				wins[level] += int(trip.has_won)
	print("  wins by odds: %s of %s" % [wins, fights])
	check(wins[0] < fights[0] * 0.35, "very risky")
	check(wins[2] > fights[2] * 0.7, "advantage")
	check(wins[3] >= fights[3] * 0.97, "clear advantage")


## ฮีโร่ทุกอาชีพใช้ความสามารถในการสู้แบบยกๆ และคำบอกโอกาสชนะยังตรงเมื่อมีฮีโร่
func test_hero_teams_fight_in_two_lines() -> void:
	var sim := _travel_town(24)
	var trips := sim.expeditions
	var used: Dictionary[int, int] = {}
	var hurt := [0.0, 0.0]
	var long: Array[float] = []
	trips.skirmish.used_skill.connect(func(_trip: Trip, who: Villager) -> void: used[who.hero] = used.get(who.hero, 0) + 1)
	trips.skirmish.bitten.connect(func(_trip: Trip, _foe: int, who: Villager, power: float) -> void: hurt[int(Skirmish.is_back(who))] += power)
	var wins: Array[int] = [0, 0, 0, 0]
	var fights: Array[int] = [0, 0, 0, 0]
	for size in range(1, 7):
		for many in [2, 4, 7, 12, 18, 26]:
			for kind: Foe.Kind in [Foe.Kind.WOLF, Foe.Kind.GOBLIN, Foe.Kind.OGRE]:
				if kind == Foe.Kind.OGRE and many > 7:
					continue
				for attempt in 8:
					var trip := Trip.new()
					trip.kind = Trip.Kind.TRADE
					for i in size:
						var fighter := Villager.new()
						fighter.load_data(sim.villagers[i].to_data())
						fighter.health = 1.0
						fighter.hero = (attempt + i * 3) % Heroes.NAMES.size()
						fighter.valor = 25.0
						trip.members.append(fighter)
					var level := Expeditions.odds_level(Skirmish.odds(trip.members, kind, many))
					trips._start_fight(trip, kind, many)
					while trip.state == Trip.State.FIGHTING:
						trips._fight(trip, 0)
					check(trip.foe_ids.size() == trip.foes.size(), "every foe has a number")
					fights[level] += 1
					wins[level] += int(trip.has_won)
					long.append(trip.seconds)
	long.sort()
	print("  hero wins by odds: %s of %s, hurt front %.0f back %.0f, seconds %.0f/%.0f/%.0f" % [wins, fights, hurt[0], hurt[1], long[long.size() / 10], long[long.size() / 2], long[-1]])
	check(long[long.size() / 2] > 12.0 and long[-1] < 180.0, "long enough to watch, short enough to wait")
	check(used.size() == Heroes.NAMES.size(), "every kind used its skill: %s" % used)
	check(wins[0] < fights[0] * 0.35 and wins[2] > fights[2] * 0.7 and wins[3] >= fights[3] * 0.95, "honest odds")
	check(hurt[0] > hurt[1] * 1.5, "the front line takes the blows")


## ฝูงมาพักก่อนบุก มีคนเห็น ยกพวกไปสู้แล้วไม่ถูกบุก ทีมกลับมาอยู่ในเมืองเอง
func test_pack_seen_and_hunted() -> void:
	var sim := _travel_town(20)
	sim.raids.peaceful = false
	sim.raids.next_kind = Foe.Kind.WOLF
	sim.raids.next_tick = sim.ticks + roundi(Packs.LEAD * Simulation.DAY_SECONDS / Simulation.STEP) + 40
	var raid := sim.raids.next_tick
	var seen: Array[Pack] = []
	var raided := [0]
	var reports: Array[Dictionary] = []
	sim.packs.spotted.connect(func(pack: Pack, _who: Villager) -> void: seen.append(pack))
	sim.raids.started.connect(func(_kind: Foe.Kind, _count: int, _from: Vector2i) -> void: raided[0] += 1)
	sim.expeditions.reported.connect(func(report: Dictionary) -> void: reports.append(report))
	var back: Array[Vector2] = []
	sim.villager_returned.connect(func(who: Villager) -> void: back.append(who.position))
	check(_comes(sim, 100, func() -> bool: return sim.packs.packs.size() == 1), "a pack camps before the raid")
	var pack := sim.packs.packs[0]
	check(sim.town.buildings.values().all(func(b: Building) -> bool: return b.middle().distance_to(pack.spot) >= Packs.FROM_HOMES), "outside the town")
	pack.seen = false
	check(sim.expeditions.check_hunt(pack, sim.villagers.slice(0, 2)) == Expeditions.SendError.GONE, "nobody knows about it yet")
	check(_comes(sim, 2000, func() -> bool: return pack.seen) and not seen.is_empty(), "somebody sees it or its tracks")
	var team := sim.expeditions.best_team(pack.kind, pack.count)
	check(Expeditions.odds_level(Skirmish.odds(team, pack.kind, pack.count)) == 3 and team.size() < 8, "a team that wins: %d" % team.size())
	var fame := sim.heroes.fame
	var trip := sim.expeditions.hunt(pack, team)
	check(trip != null and sim.expeditions.check_hunt(pack, sim.villagers.slice(8, 10)) == Expeditions.SendError.ALREADY_THERE, "one team at a time")
	check(_wait_trip(sim, trip, Trip.State.FIGHTING), "met and fighting")
	check(trip.members.size() == team.size() and sim.villagers.size() == 20 - team.size() and sim.residents().size() == 20, "inside the cloud")
	sim.tick()
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.stock.capacity = sim.town.stock.capacity
	copy.town.stock.load_data(sim.town.stock.to_data())
	for i in 200:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future in the middle of a hunt")
	check(_comes(sim, 1500, func() -> bool: return sim.expeditions.trips.is_empty()), "over")
	check(reports.size() == 1 and reports[0].won and reports[0].people.size() == team.size() and reports[0].coins > 0, "a report")
	check(sim.villagers.size() == 20 and back.size() == team.size() and back.all(func(at: Vector2) -> bool: return at.distance_to(pack.spot) < 9.0), "standing where they fought, on the way home")
	check(sim.packs.packs.is_empty() and sim.raids.next_tick != raid and sim.heroes.fame == fame + 1, "that raid never comes")
	while sim.ticks < raid + 100:
		sim.tick()
	check(raided[0] == 0, "no raid")


## หน้าต่างจัดทีม: เลือกให้เอง เอาคนเข้าออกได้ ไปไม่ได้ก็บอกเหตุผล และส่งได้ทั้งถิ่นศัตรู ฝูงใกล้เมือง และภัยในเมือง
func test_team_panel_sends_teams() -> void:
	var sim := _travel_town(20)
	var panel := TeamPanel.new()
	panel.setup(sim)
	var sent: Array[Trip] = []
	panel.sent.connect(func(trip: Trip) -> void: sent.append(trip))
	var goblins := sim.region.foes_at(Region.Place.GOBLIN_DEN)
	panel.open_lair(Region.Place.GOBLIN_DEN)
	check(panel.visible and panel.people() == sim.villagers.filter(func(who: Villager) -> bool: return who in sim.expeditions.best_team(Foe.Kind.GOBLIN, goblins)), "a team is picked for us")
	var first := panel.people()[0]
	panel._toggle(first.id)
	check(first not in panel.people(), "taken out")
	panel._toggle(first.id)
	check(first in panel.people() and not panel._go.disabled and panel._note.text == "", "and back in")
	for who in sim.villagers:
		if not panel._team.has(who.id):
			panel._toggle(who.id)
	check(panel.people().size() == Expeditions.MAX_PARTY, "no more than fit in a party")
	panel._team.clear()
	panel._refresh()
	check(panel._go.disabled and panel._note.text != "", "nobody chosen, and it says so")
	panel.pick_best()
	panel._send()
	check(sent.size() == 1 and sent[0].kind == Trip.Kind.FIGHT and sent[0].place == Region.Place.GOBLIN_DEN, "off to the den")
	var pack := Pack.new()
	pack.id = 9
	pack.kind = Foe.Kind.WOLF
	pack.count = 3
	pack.seen = true
	pack.spot = sim.pathfinder.nearest_walkable(sim.villagers[0].cell(), 60)[-1]
	sim.packs.packs.append(pack)
	panel.open_pack(pack)
	check(panel.people().all(func(who: Villager) -> bool: return who.id not in sent[0].waiting), "those on their way out are not asked again")
	panel._send()
	check(sent.size() == 2 and sent[1].kind == Trip.Kind.HUNT and sim.expeditions.hunters_of(pack) == sent[1], "after the pack")
	var closed := [0]
	panel.closed.connect(func() -> void: closed[0] += 1)
	panel.show()
	sim.packs.packs.clear()
	sim.packs.changed.emit()
	check(closed[0] == 1, "closes when the pack is gone")
	var enemy := Foe.new()
	enemy.id = 70
	enemy.kind = Foe.Kind.BANDIT
	enemy.health = Foe.HEALTH[Foe.Kind.BANDIT]
	enemy.spotted = true
	enemy.position = sim.villagers[0].position
	sim.raids.foes.append(enemy)
	panel.open_raid()
	var called := panel.people()
	panel._send()
	check(sent.size() == 3 and sent[2] == null and not called.is_empty() and called.all(func(who: Villager) -> bool: return who.id in sim.battle.called), "called to the raid")
	panel.free()


## ตั๋วของกลุ่มที่ออกไปเปลี่ยนตามสิ่งที่เกิด แล้วกลายเป็นใบรายงานเมื่อสู้จบ
func test_trip_cards_follow_the_fight() -> void:
	var sim := _travel_town(20)
	var cards := TripCards.new()
	cards.setup(sim)
	var pack := Pack.new()
	pack.id = 9
	pack.kind = Foe.Kind.WOLF
	pack.count = 2
	pack.seen = true
	pack.spot = sim.pathfinder.nearest_walkable(sim.villagers[0].cell(), 60)[-1]
	sim.packs.packs.append(pack)
	cards.refresh()
	check(not cards.visible, "nothing to show")
	var trip := sim.expeditions.hunt(pack, sim.expeditions.best_team(pack.kind, pack.count))
	cards.refresh()
	check(cards.visible and cards._states[trip.id] == Trip.State.GATHERING, "walking there")
	check(_wait_trip(sim, trip, Trip.State.FIGHTING), "fighting")
	cards.refresh()
	check(cards._states[trip.id] == Trip.State.FIGHTING and not cards.find_children("*", "FightCloud", true, false).is_empty(), "a fight cloud")
	check(_comes(sim, 1500, func() -> bool: return sim.expeditions.trips.is_empty()), "over")
	cards.refresh()
	check(cards._cards.is_empty() and cards._reports.size() == 1 and cards.visible, "a report instead")
	cards._drop_report(cards._reports[0])
	cards.refresh()
	check(not cards.visible, "closed")
	cards.free()


## ไม่ไปสู้ ฝูงก็บุกตามเวลา และแพ้แล้วฝูงยังอยู่แต่น้อยลง คนล้มมีคนออกไปหาม
func test_pack_marches_or_beats_us() -> void:
	var sim := _travel_town(20)
	sim.raids.peaceful = false
	sim.ticks = Raids.tick_of(5, 10.0)
	sim.raids.next_kind = Foe.Kind.GOBLIN
	sim.raids.next_tick = sim.ticks + 3000
	check(_comes(sim, 100, func() -> bool: return sim.packs.packs.size() == 1), "camping")
	var pack := sim.packs.packs[0]
	var count := pack.count
	pack.seen = true
	pack.count = 14
	var trip := sim.expeditions.hunt(pack, sim.villagers.slice(0, 3))
	check(_wait_trip(sim, trip, Trip.State.FIGHTING), "three against fourteen")
	for who in trip.members:
		who.health = 0.36
	check(_comes(sim, 1500, func() -> bool: return sim.expeditions.trips.is_empty()) and not trip.has_won, "beaten")
	check(sim.villagers.size() == 20 and sim.packs.packs.size() == 1 and pack.count <= 14, "all on the map, the pack stays")
	check(_comes(sim, 3000, func() -> bool: return sim.villagers.all(func(v: Villager) -> bool: return v.task != Villager.Task.DOWN)), "carried home")
	check(sim.villagers.size() == 20, "nobody died")
	pack.count = count
	sim.raids.next_tick = sim.ticks + 20
	check(_comes(sim, 100, func() -> bool: return not sim.raids.foes.is_empty()), "they come at their time")
	check(sim.packs.packs.is_empty() and sim.raids.foes.size() == count and sim.raids.foes[0].position.distance_to(pack.spot) < 8.0, "from the camp")
	# คนที่ผู้เล่นเรียกไปสู้เอง
	var timid := sim.villagers[15]
	timid.traits.assign([Traits.Kind.TIMID])
	timid.health = 1.0
	for enemy in sim.raids.foes:
		enemy.spotted = true
	sim.battle.call_up([timid] as Array[Villager])
	check(_comes(sim, 30, func() -> bool: return timid.task == Villager.Task.FIGHT), "goes because we asked")
	check(_comes(sim, 4000, func() -> bool: return sim.raids.is_calm()), "over")
	sim.tick()
	check(sim.battle.called.is_empty(), "free again")


func test_people_called_back_and_old_saves() -> void:
	var sim := _travel_town()
	sim.trade.coins = 0
	var trips := sim.expeditions
	var trip := trips.send(Trip.Kind.FIGHT, Region.Place.GOBLIN_DEN, trips.candidates(Trip.Kind.FIGHT).slice(0, 4), sim.ticks)
	for i in 20:
		sim.tick()
	trips.call_back(trip)
	check(sim.villagers.all(func(v: Villager) -> bool: return v.task != Villager.Task.SET_OUT), "nobody walks out")
	check(_comes(sim, 100, func() -> bool: return trips.trips.is_empty()) and sim.villagers.size() == 20, "called off")
	sim.raids.peaceful = false
	sim.raids.send(Foe.Kind.GOBLIN, 3)
	sim.raids.send(Foe.Kind.OGRE, 1)
	for i in 3000:
		sim.tick()
	check(sim.raids.foes.all(func(f: Foe) -> bool: return f.kind != Foe.Kind.GOBLIN), "goblins gone or beaten")
	var old := sim.to_data()
	old.erase("expeditions")
	old.region = {"friendship": [0.1, 0.0, 0.0, 0.0]}
	var loaded := Simulation.from_data(bytes_to_var(var_to_bytes(old)))
	check(loaded.expeditions.trips.is_empty() and loaded.region.sends(Foe.Kind.WOLF, 0), "old saves open")


## เตือนเมื่อเพิ่มตัวแปรใหม่ในชาวบ้านแล้วลืมบันทึก
func test_every_villager_field_is_saved() -> void:
	for property in Villager.new().get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			check(property.name in Villager.SAVED_FIELDS, "%s is saved" % property.name)


func _houses(town: Town, origins: Array[Vector2i]) -> Array[Building]:
	var houses: Array[Building] = []
	for origin in origins:
		houses.append(town.place_building(BuildingTypes.COTTAGE, origin))
	return houses


func test_clock_follows_played_time() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 1)
	check(is_equal_approx(sim.hour(), Simulation.START_HOUR) and sim.day() == 1, "starts in the morning")
	sim.ticks = roundi(Simulation.DAY_SECONDS / 2.0 / Simulation.STEP)
	check(is_equal_approx(sim.hour(), Simulation.START_HOUR + 12.0) and sim.day() == 1, "evening after half a day")
	sim.ticks *= 2
	check(is_equal_approx(sim.hour(), Simulation.START_HOUR) and sim.day() == 2, "next morning")
	check(Simulation.from_data(sim.to_data()).day() == 2, "loading keeps the date")


func test_everyone_sleeps_at_night() -> void:
	var sim := _village()
	sim.mark_zone(Rect2i(20, 20, 30, 30), Goods.Kind.WOOD)
	var asleep_at := {}
	var watched := 0
	var at_two := 0
	var most_hungry := 0.0
	for i in roundi(Simulation.DAY_SECONDS * 2.0 / Simulation.STEP):
		sim.tick()
		var hour := int(sim.hour())
		if sim.day() > 1:
			asleep_at[hour] = maxi(asleep_at.get(hour, 0), sim.rest.sleeping())
			if hour == 2:
				at_two += 1
				watched += int(sim.rest.sleeping() == sim.villagers.size() - 1)
		for villager in sim.villagers:
			most_hungry = maxf(most_hungry, villager.hunger)
			check(villager.indoors == (villager.task == Villager.Task.SLEEP), "sleeps indoors")
			if villager.indoors:
				check(villager.cell() in Town.adjacent_cells(sim.town.buildings[villager.home]), "at the own house")
	# เว้นช่วงสั้นๆ ที่ยามเปลี่ยนเวรกัน
	check(watched > at_two * 0.8, "all but the watch asleep at two: %d of %d" % [watched, at_two])
	check(asleep_at[11] <= 1 and asleep_at[16] == 0, "awake by day")
	check(most_hungry < 1.0, "nobody starves in bed: %f" % most_hungry)


func test_nobody_arrives_on_a_quiet_night() -> void:
	var sim := _village()
	sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(35, 34))
	var quiet := 0
	for i in 6000:
		var waiting := sim.migration.applicant != null
		sim.tick()
		if sim.is_quiet():
			quiet += 1
			check(sim.rest.sleeping() + sim.watch.guards() == sim.villagers.size(), "everyone else sleeps")
		if sim.migration.applicant and not waiting:
			check(not Rest.is_late(sim.hour()), "arrives by day, not at %.1f" % sim.hour())
	check(quiet > 600, "most of the night is quiet: %d" % quiet)


func test_traits_come_in_twos() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 300:
		var traits := Traits.pick(rng)
		check(traits.size() == 2 and traits[0] / 2 != traits[1] / 2, "two traits, never opposites")
		for kind in traits:
			seen[kind] = true
	check(seen.size() == Traits.Kind.size(), "every trait appears")
	check(Traits.NAMES.size() == Traits.Kind.size() and Traits.HINTS.size() == Traits.Kind.size(), "all are described")
	var sim := _village()
	var old := sim.to_data()
	for saved: Dictionary in old.villagers:
		saved.erase("traits")
	var loaded := Simulation.from_data(old)
	check(loaded.villagers.all(func(v: Villager) -> bool: return v.traits == Traits.for_id(v.id)), "old saves get traits")


## ชาวบ้านทุกคนมีนิสัยเดียวกัน
func _village_of(traits: Array[int]) -> Simulation:
	var sim := _village()
	for villager in sim.villagers:
		villager.traits = traits.duplicate()
	return sim


func test_traits_change_the_day() -> void:
	var owl := _village_of([Traits.Kind.NIGHT_OWL]).villagers[0]
	var lark := _village_of([Traits.Kind.EARLY_BIRD]).villagers[0]
	check(not Rest.is_night_for(owl, 22.5) and Rest.is_night_for(lark, 21.5), "owls stay up")
	check(Rest.is_night_for(owl, 6.5) and not Rest.is_night_for(lark, 5.0), "larks rise first")
	var wood := {}
	for kind: int in [Traits.Kind.DILIGENT, Traits.Kind.LAZY]:
		var sim := _village_of([kind])
		sim.town.stock.capacity = 100000
		sim.town.stock.set_targets(Goods.Kind.WOOD, 50000, 100000)
		sim.mark_zone(Rect2i(10, 10, 44, 44), Goods.Kind.WOOD)
		for i in 2500:
			sim.tick()
		wood[kind] = sim.town.stock.amount(Goods.Kind.WOOD)
	check(wood[Traits.Kind.DILIGENT] > wood[Traits.Kind.LAZY], "diligent people do more: %s" % wood)
	var greedy := _village_of([Traits.Kind.GREEDY])
	for i in 4000:
		greedy.tick()
		check(not greedy.villagers.any(func(v: Villager) -> bool: return v.task in Neighbors.COOKING), "greedy people never cook")
	check(greedy.villagers.size() >= 10, "but they do eat")


func test_memories_shape_mood() -> void:
	check(Memories.TEXTS.size() == Memories.Kind.size() and Memories.EFFECT.size() == Memories.Kind.size() \
		and Memories.DAYS.size() == Memories.Kind.size(), "every memory is described")
	var sim := _village_of([])
	for i in 5000:
		sim.tick()
	var kinds := {}
	for villager in sim.villagers:
		for memory in villager.memories:
			kinds[memory.kind] = true
	for kind: int in [Memories.Kind.FOUNDED, Memories.Kind.NEW_HOME, Memories.Kind.SHARED_MEAL, Memories.Kind.COOKED, Memories.Kind.SANG]:
		check(kinds.has(kind), "someone remembers: %s" % Memories.TEXTS[kind])
	check(sim.villagers.all(func(v: Villager) -> bool: return v.mood > Memories.CALM), "a good life makes people happy")
	var hungry := Simulation.new(Vector2i(64, 64), 1)
	hungry.town.stock.spend({Goods.Kind.CROPS: hungry.town.stock.amount(Goods.Kind.CROPS)})
	for i in 3500:
		hungry.tick()
	check(hungry.villagers.all(func(v: Villager) -> bool: return v.mood < Memories.SAD), "hunger makes people sad")
	check(Memories.work_factor(hungry.villagers[0]) < 1.0 and Memories.work_factor(sim.villagers[0]) > 1.0, "mood changes work speed")


func test_neighbours_mourn_and_recover() -> void:
	var sim := _village_of([])
	for villager in sim.villagers:
		villager.traits.assign([Traits.Kind.DILIGENT])
	for i in 100:
		sim.tick()
	var dead := sim.villagers[0]
	var neighbour: Villager = sim.villagers.filter(func(v: Villager) -> bool: return v != dead and v.home == dead.home)[0]
	dead.hunger = 1.0
	dead.starving_time = Needs.SECONDS_TO_DEATH
	sim.tick()
	check(dead not in sim.villagers, "died")
	var loss := func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool:
		return m.kind == Memories.Kind.LOST_NEIGHBOR and m.who == dead.name)
	check(loss.call(neighbour), "the housemate grieves")
	check(dead.name in Memories.text(neighbour.memories[-1]), "remembers the name")
	var before := neighbour.mood
	var lowest := 1.0
	for i in 600:
		sim.tick()
		lowest = minf(lowest, neighbour.mood)
	check(lowest < before - 0.1, "grief lowers the mood: %.2f" % lowest)
	var bytes := var_to_bytes(sim.to_data())
	var copy := Simulation.from_data(bytes_to_var(bytes))
	check(var_to_bytes(copy.to_data()) == bytes, "memories are saved")
	for i in 3000:
		sim.tick()
	check(loss.call(neighbour), "never forgotten")
	check(copy.villagers.filter(func(v: Villager) -> bool: return v.id == neighbour.id)[0].mood < neighbour.mood, "but the pain fades")


func test_life_stories_are_kept() -> void:
	var sim := _village_of([])
	var teller := sim.villagers[0]
	check(teller.history.size() >= 1 and teller.history[0].kind == Memories.Kind.FOUNDED, "the story starts at the beginning")
	sim.memories.record(teller, Memories.Kind.SHARED_MEAL)
	check(teller.history.all(func(e: Dictionary) -> bool: return e.kind != Memories.Kind.SHARED_MEAL), "only what matters is written")
	for i in 200:
		sim.memories.now += 500
		sim.memories.record(teller, Memories.Kind.MADE_FRIEND, "คน %d" % i)
		if i == 5:
			sim.memories.record(teller, Memories.Kind.LOST_FRIEND, "สหาย")
	check(teller.history.size() == Memories.MAX_HISTORY, "the story has a limit")
	check(teller.history[0].kind == Memories.Kind.FOUNDED, "the first line stays")
	check(teller.history.any(func(e: Dictionary) -> bool: return e.kind == Memories.Kind.LOST_FRIEND), "big losses outlast small news")
	sim.villagers[1].hunger = 1.0
	sim.villagers[1].starving_time = Needs.SECONDS_TO_DEATH
	var dead_name := sim.villagers[1].name
	sim.tick()
	var last: Dictionary = sim.chronicle.entries[-1]
	check(last.kind == Chronicle.Kind.STARVED and dead_name in Chronicle.text(last), "the town remembers its dead")
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	check(copy.chronicle.entries == sim.chronicle.entries and copy.villagers[0].history == teller.history, "stories are saved")
	for person: Dictionary in data.villagers:
		person.erase("history")
	data.erase("chronicle")
	copy = Simulation.from_data(data)
	check(copy.villagers[0].history.size() > 0 and copy.chronicle.entries.size() == 1, "old saves still load")
	for i in 300:
		sim.chronicle.add(Chronicle.Kind.ARRIVED, "คน")
	check(sim.chronicle.entries.size() == Chronicle.MAX_ENTRIES and last in sim.chronicle.entries, "the town log has a limit but keeps the dead")


func test_memory_is_limited_and_small_things_fade() -> void:
	var sim := _village()
	var villager := sim.villagers[0]
	villager.memories.clear()
	sim.memories.record(villager, Memories.Kind.FOUNDED)
	sim.memories.record(villager, Memories.Kind.SANG)
	sim.memories.record(villager, Memories.Kind.SANG)
	check(villager.memories.size() == 2 and villager.memories[1].times == 1, "one evening is one memory")
	for i in 30:
		sim.memories.now += 1
		sim.memories.record(villager, Memories.Kind.SAD_NEWS, "คนที่ %d" % i)
	check(villager.memories.size() == Memories.MAX_MEMORIES, "limited")
	check(villager.memories[0].kind == Memories.Kind.FOUNDED, "keeps what matters")
	sim.memories.now += int(3 * Simulation.DAY_SECONDS / Simulation.STEP)
	sim.memories.update(villager)
	check(villager.memories.size() == 1, "small things are forgotten")
	villager.practice = {Skills.Kind.AXE: Skills.rounds_for(5) - 1}
	sim.town.stock.capacity = 100000
	sim.town.stock.set_targets(Goods.Kind.WOOD, 50000, 100000)
	sim.mark_zone(Rect2i(20, 20, 30, 30), Goods.Kind.WOOD)
	for i in 1200:
		sim.tick()
	check(villager.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.MASTERED), "proud of a new skill")


func test_company_makes_friends() -> void:
	var sim := _village()
	for villager in sim.villagers:
		villager.traits.assign([Traits.Kind.DILIGENT])
	sim.villagers[0].traits.assign([Traits.Kind.LAZY, Traits.Kind.GREEDY])
	sim.villagers[1].traits.assign([Traits.Kind.DILIGENT, Traits.Kind.KIND])
	check(Bonds.harmony(sim.villagers[0], sim.villagers[1]) < 0.0, "opposites clash")
	check(Bonds.harmony(sim.villagers[2], sim.villagers[3]) > 1.0, "alike get along")
	for i in 18000:
		sim.tick()
	var friends := 0
	for villager in sim.villagers:
		for friend in sim.bonds.friends_of(villager):
			friends += 1
			check(sim.bonds.friends_of(friend).has(villager), "friendship goes both ways")
	check(friends > 0, "friends after three days")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool:
		return m.kind == Memories.Kind.MADE_FRIEND)), "remembers making a friend")
	print("  friendships after three days: %d" % (friends / 2))
	var pair := [sim.villagers[2], sim.villagers[3]]
	sim.bonds._bonds[Bonds._key(pair[0], pair[1])] = 0.5
	var bytes := var_to_bytes(sim.to_data())
	check(var_to_bytes(Simulation.from_data(bytes_to_var(bytes)).to_data()) == bytes, "bonds are saved")
	pair[0].hunger = 1.0
	pair[0].starving_time = Needs.SECONDS_TO_DEATH
	sim.tick()
	check(pair[1].memories.any(func(m: Dictionary) -> bool:
		return m.kind == Memories.Kind.LOST_FRIEND and m.who == pair[0].name), "a friend grieves most")
	check(sim.bonds.between(pair[0], pair[1]) == 0.0, "the dead leave no bond")


func test_miserable_people_leave_after_a_warning() -> void:
	var sim := _village()
	var sad := sim.villagers[0]
	sad.traits.clear()
	var warned: Array[Villager] = []
	var left: Array[Villager] = []
	sim.departures.warned.connect(func(v: Villager) -> void: warned.append(v))
	sim.villager_left.connect(func(v: Villager) -> void: left.append(v))
	# ข่าวร้ายซ้ำๆ ทำให้ทุกข์ใจต่อเนื่อง
	var grieve := func() -> void:
		for i in 6:
			sim.memories.record(sad, Memories.Kind.LOST_FRIEND, "เพื่อน %d" % i)
	var warned_at := 0
	for i in 24000:
		if i % 500 == 0:
			grieve.call()
		sim.tick()
		if warned_at == 0 and warned:
			warned_at = sim.ticks
			check(left.is_empty() and Departures.is_considering(sad), "warned first")
		if left:
			break
	check(warned == [sad] and left == [sad], "leaves alone: %d warned, %d left" % [warned.size(), left.size()])
	check(sim.ticks - warned_at > Simulation.DAY_SECONDS / Simulation.STEP, "a day to react: %d ticks" % (sim.ticks - warned_at))
	check(sad not in sim.villagers and sim.villagers.size() == 9, "gone")
	# อารมณ์ดีขึ้นก่อนแล้วไม่ย้าย
	var calm := _village()
	calm.villagers[0].misery_time = Simulation.DAY_SECONDS * 2.0
	for i in 12000:
		calm.tick()
	check(calm.villagers.size() == 10 and calm.villagers[0].misery_time == 0.0, "stays when things get better")
	# หมู่บ้านที่เหลือคนน้อยไม่มีใครทิ้ง
	var few := _village()
	few.villagers.resize(5)
	few.villagers[0].misery_time = Simulation.DAY_SECONDS * 3.0
	check(not few.departures.seek_exit(few.villagers[0], 12.0), "the last few stay")


func test_owls_play_by_the_fire() -> void:
	var sim := _village_of([Traits.Kind.NIGHT_OWL])
	sim.villagers[1].traits.clear()
	var most := 0
	while sim.hour() < 21.5:
		sim.tick()
	while sim.hour() > 21.0 and sim.hour() < 22.5:
		sim.tick()
		most = maxi(most, sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.GATHERED).size())
	check(most >= 5, "owls sit up together: %d" % most)


func test_someone_keeps_watch() -> void:
	var sim := _village()
	for villager in sim.villagers:
		villager.traits.assign([Traits.Kind.TIMID])
	sim.villagers[3].traits.assign([Traits.Kind.BRAVE])
	sim.villagers[5].traits.clear()
	var guards := {}
	var watched := 0
	var night := 0
	var places := {}
	for i in 9000:
		sim.tick()
		if sim.hour() >= 23.0 or sim.hour() < 5.0:
			night += 1
			watched += int(sim.watch.guards() == 1)
		for j in sim.villagers.size():
			if sim.villagers[j].task == Villager.Task.WATCH:
				guards[j] = true
				places[sim.villagers[j].cell()] = true
				check(Rest.is_late(sim.hour()) or sim.villagers[j].is_walking() or sim.hour() < 5.8, "only at night")
	check(guards.keys().all(func(j: int) -> bool: return j in [3, 5]), "timid people never watch: %s" % [guards.keys()])
	check(guards.has(3), "the brave one volunteers")
	check(watched > night * 0.6, "most of the night is watched: %d of %d" % [watched, night])
	check(places.size() > 8, "walks around: %d cells" % places.size())


func test_sleep_needs_a_home_and_a_full_stomach() -> void:
	var sim := _village()
	var villager := sim.villagers[0]
	villager.tiredness = 0.6
	check(not sim.rest.seek_sleep(villager, 14.0), "not by day")
	check(not sim.rest.seek_sleep(sim.villagers[1], 23.0), "not when fresh")
	villager.hunger = 1.0
	check(not sim.rest.seek_sleep(villager, 23.0), "starving people look for food")
	villager.tiredness = 1.0
	check(villager.pace() == 0.375, "tired and starving is slowest")
	check(sim.rest.seek_sleep(villager, 14.0), "until exhausted")
	villager.drop_task()
	villager.hunger = 0.0
	# นอนที่บ้านหายเหนื่อยเร็วกว่าที่ศาลากลาง
	var left := {}
	for at_hall: bool in [false, true]:
		var town := Simulation.new(Vector2i(64, 64), 1) if at_hall else _village()
		var sleeper := town.villagers[0]
		sleeper.tiredness = 1.0
		sleeper.hunger = 0.0
		sleeper.rest_time = 0.0
		for i in 1000:
			town.tick()
		check(sleeper.indoors, "sleeps by day when exhausted")
		left[at_hall] = sleeper.tiredness
	check(left[true] > left[false] + 0.05, "a house is a better bed")


func test_sleepers_wake_when_the_house_goes() -> void:
	var sim := _village()
	for villager in sim.villagers:
		villager.tiredness = 0.9
	sim.ticks = 3700
	for i in 600:
		sim.tick()
	check(sim.rest.sleeping() + sim.watch.guards() == sim.villagers.size(), "asleep: %d" % sim.rest.sleeping())
	var bytes := var_to_bytes(sim.to_data())
	var copy := Simulation.from_data(bytes_to_var(bytes))
	check(var_to_bytes(copy.to_data()) == bytes, "sleep is saved")
	for i in 1500:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same morning after loading")
	copy = Simulation.from_data(bytes_to_var(bytes))
	var sleeper := copy.villagers[0]
	var lost := sleeper.home
	copy.town.demolish(copy.town.buildings[lost].origin)
	check(not sleeper.indoors and sleeper.task == Villager.Task.NONE, "wakes up outside")
	for i in 300:
		copy.tick()
	check(sleeper.indoors and sleeper.home != lost, "sleeps somewhere else")


func test_workshops_disturb_near_homes() -> void:
	var sim := _village_of([])
	var town := sim.town
	town.stock = Stockpile.new(1000, {Goods.Kind.WOOD: 1000, Goods.Kind.CROPS: 500})
	var house: Building = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE)[0]
	check(sim.surroundings.level_of(house.id) == 0.0, "a quiet home at first")
	var rect := house.footprint()
	var levels: Array[float] = []
	for gap in 6:
		levels.append(Surroundings.level_between(town, BuildingTypes.QUARRY, Rect2i(rect.end.x + gap, rect.position.y, 2, 2), rect))
	check(levels[0] == 1.0 and levels[5] == 0.0, "touching is loudest and far away is quiet: %s" % [levels])
	for i in 5:
		check(levels[i] > levels[i + 1], "quieter with distance")
	for type: StringName in [BuildingTypes.FARM, BuildingTypes.STOREHOUSE, BuildingTypes.COTTAGE]:
		check(Surroundings.level_between(town, type, Rect2i(rect.end.x, rect.position.y, 2, 2), rect) == 0.0, "%s is quiet" % type)
	# หาที่วางโรงหินใกล้บ้านที่ติดถนน
	var before := town.buildings.size()
	var quarry: Building = null
	for cell in Town.cells_in(rect.grow(4)):
		if quarry == null and town.check_building(BuildingTypes.QUARRY, cell) == Town.BuildError.OK:
			var plan := town.plan_building(BuildingTypes.QUARRY, cell)
			if Town.adjacent_cells(plan).any(town.has_road):
				quarry = town.place_building(BuildingTypes.QUARRY, cell)
	check(quarry != null and town.buildings.size() == before + 1, "only the player adds a workshop")
	if quarry == null:
		return
	var level := sim.surroundings.level_of(house.id)
	check(level > 0.0 and house in Surroundings.homes_near(town, quarry.type, quarry.footprint()), "the home is disturbed: %.2f" % level)
	check(quarry in Surroundings.noise_near(town, rect), "seen from the home too")
	var resident := sim.villagers[0]
	resident.home = house.id
	var effect := 0.0
	for cause in sim.memories.causes(resident):
		if cause.text == Surroundings.NOISE_NAMES[BuildingTypes.QUARRY]:
			effect = cause.effect
	check(is_equal_approx(effect, Surroundings.MOOD_EFFECT * level), "the resident minds: %.2f" % effect)
	check(Memories.CALM + Surroundings.MOOD_EFFECT * Surroundings.MAX_LEVEL > Departures.MISERY, "noise alone drives nobody away")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.surroundings.level_of(house.id) == level, "the same after loading")
	# ป่าคั่นกลางเบาลง
	var open := Surroundings.level_between(town, BuildingTypes.QUARRY, Rect2i(rect.end.x + 2, rect.position.y, 2, 2), rect)
	for cell in Town.cells_in(Rect2i(rect.end.x, rect.position.y, 2, 2)):
		sim.world._cells[cell.y * sim.world.size.x + cell.x] = WorldMap.Terrain.FOREST
	var hidden := Surroundings.level_between(town, BuildingTypes.QUARRY, Rect2i(rect.end.x + 2, rect.position.y, 2, 2), rect)
	check(hidden < open, "trees soften the noise: %.2f %.2f" % [open, hidden])
	town.demolish(quarry.origin)
	check(sim.surroundings.level_of(house.id) == 0.0, "quiet again")


func test_open_ground_takes_sides() -> void:
	var town := _rich_town()
	var house := town.place_building(BuildingTypes.COTTAGE, Vector2i(32, 28))
	var shop := town.place_building(BuildingTypes.WOODCUTTER, Vector2i(32, 32))
	var sides := Surroundings.sides(town)
	check(sides[house.origin + Vector2i(2, 0)] == Surroundings.Ground.HOME, "gardens by the house")
	check(sides[shop.origin + Vector2i(2, 0)] == Surroundings.Ground.WORK, "a yard by the workshop")
	check(sides[shop.origin + Vector2i(0, -1)] == Surroundings.Ground.WORK, "the workshop wins next to its wall")
	for cell in sides:
		check(town.check_cell(cell) == Town.BuildError.OK, "only open grass")


func test_builders_stop_to_eat_and_sleep() -> void:
	var sim := _open_town(2)
	var spot := Town.NOWHERE
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if sim.town.check_building(BuildingTypes.CASTLE, cell) == Town.BuildError.OK:
			spot = cell
			break
	var site := sim.build(BuildingTypes.CASTLE, spot)
	check(Construction.crew_of(site) > Construction.MAX_BUILDERS, "many hands for a castle")
	site.labor_left = 1000000.0
	var died := [0]
	sim.villager_died.connect(func(_who: Villager) -> void: died[0] += 1)
	var most := 0
	var worst := 0.0
	for i in roundi(Simulation.DAY_SECONDS * 1.5 / Simulation.STEP):
		sim.tick()
		if i % 20 == 0:
			most = maxi(most, sim.villagers.filter(func(v: Villager) -> bool: return v.task in Construction.TASKS).size())
			for who in sim.villagers:
				if who.task == Villager.Task.BUILD:
					worst = maxf(worst, who.starving_time)
	check(most > 0 and died[0] == 0, "work without end kills nobody: %d builders %d died" % [most, died[0]])
	check(worst < 30.0, "nobody works while starving: %.0f" % worst)


func test_people_squeeze_out_of_a_ring_of_houses() -> void:
	var sim := _village()
	var town := sim.town
	var rings: Array[Vector2i] = [Vector2i(-1, -2), Vector2i(1, -1), Vector2i(0, 1), Vector2i(-2, 0)]
	var middle := Town.NOWHERE
	for cell in Town.cells_in(Rect2i(sim.world.size / 2, Vector2i.ONE).grow(20)):
		if rings.all(func(side: Vector2i) -> bool: return town.check_building(BuildingTypes.COTTAGE, cell + side) == Town.BuildError.OK) \
				and town.building_at(cell) == null and sim.world.terrain_at(cell) != WorldMap.Terrain.WATER:
			middle = cell
			break
	check(middle != Town.NOWHERE, "room for a ring")
	var who := sim.villagers[0]
	who.drop_task()
	who.position = Vector2(middle)
	for side in rings:
		town.place_building(BuildingTypes.COTTAGE, middle + side)
	check(sim.pathfinder.is_cut_off(middle) and who.cell() == middle, "walled in")
	for i in 200:
		sim.tick()
	check(not sim.pathfinder.is_cut_off(who.cell()), "got out between the houses")


func test_sites_need_builders() -> void:
	var sim := _village_of([Traits.Kind.DILIGENT])
	var town := sim.town
	var homes := sim.migration.housing()
	var site := sim.build(BuildingTypes.COTTAGE, Vector2i(32, 34))
	check(site != null and not site.is_done() and site.on_road, "a site at first")
	check(sim.migration.housing() == homes, "nobody can live in a site")
	var seen := false
	var most := 0
	var ticks := 0
	while not site.is_done() and ticks < 1500:
		sim.tick()
		ticks += 1
		var builders := sim.villagers.filter(func(v: Villager) -> bool: return v.task in Construction.TASKS)
		most = maxi(most, builders.size())
		seen = seen or builders.any(func(v: Villager) -> bool: return v.task == Villager.Task.BUILD)
		if ticks == 100:
			var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
			var copy := Simulation.from_data(data)
			check(copy.town.buildings[site.id].labor_left == site.labor_left and copy.town.has_sites(), "sites are saved")
	check(seen and site.is_done() and site.connected, "people come and finish it: %d ticks" % ticks)
	check(most <= Construction.MAX_BUILDERS, "not everyone at once: %d" % most)
	check(sim.migration.housing() == homes + 4, "ready to live in")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.BUILT)), "proud of it")
	check(not sim.villagers.any(func(v: Villager) -> bool: return v.task in Construction.TASKS), "back to normal")
	var gone := sim.build(BuildingTypes.WOODCUTTER, Vector2i(35, 34))
	for i in 80:
		sim.tick()
	town.demolish(gone.origin)
	check(not sim.villagers.any(func(v: Villager) -> bool: return v.task in Construction.TASKS), "a torn down site frees people")


func test_evening_fires_need_wood() -> void:
	var sim := _village_of([])
	var wood := Goods.Kind.WOOD
	var needed := sim.hearth.wood_needed()
	check(needed >= 5 and needed <= 10, "ten people burn a few logs: %d" % needed)
	var before := sim.town.stock.amount(wood)
	sim.hearth.light_all()
	check(sim.town.stock.amount(wood) == before - needed, "wood is burned")
	sim.town.stock.spend({wood: sim.town.stock.amount(wood)})
	var told := [0]
	sim.hearth.went_cold.connect(func(people: int) -> void: told[0] = people)
	sim.hearth.light_all()
	check(told[0] == 10 and sim.villagers.all(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool:
		return m.kind == Memories.Kind.COLD_NIGHT)), "everyone is cold without wood")


func test_forests_grow_back_from_the_edge() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var is_forest := func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST
	var inside: Array = Town.cells_in(Rect2i(2, 2, 60, 60)).filter(func(cell: Vector2i) -> bool:
		return is_forest.call(cell) and Neighborhoods.around(cell).all(is_forest))
	var cell: Vector2i = inside[0]
	sim.world.take(cell, 999)
	check(not is_forest.call(cell), "cut down")
	var day := roundi(Simulation.DAY_SECONDS / Simulation.STEP)
	sim.regrowth.update(day)
	check(not is_forest.call(cell), "not at once")
	var copy := Regrowth.new(sim.world, sim.town)
	copy.load_data(sim.regrowth.to_data())
	copy.update(day * 5)
	check(is_forest.call(cell) and sim.world.remaining_at(cell) == WorldMap.YIELDS[WorldMap.Terrain.FOREST], "grown again")
	for near in Neighborhoods.around(cell):
		sim.world.take(near, 999)
	sim.world.take(cell, 999)
	sim.regrowth.update(day * 9)
	check(not is_forest.call(cell), "an open field stays open")


func test_free_time_is_spent_well() -> void:
	var sim := _village_of([])
	var seen := {}
	for i in 2400:
		sim.tick()
		for villager in sim.villagers:
			if villager.task in Leisure.TASKS and not villager.is_walking():
				seen[villager.task] = true
				if villager.task == Villager.Task.FISH:
					check(Leisure.water_beside(sim.town, villager.cell()) != Vector2i.ZERO, "fishing by the water")
	check(seen.has(Villager.Task.GARDEN) and seen.has(Villager.Task.FISH), "gardens and fishes: %s" % [seen.keys()])


## ม้านั่งที่หายไประหว่างเดินไปนั่ง เคยทำให้คนตกปลาอยู่กลางทุ่ง
func test_nobody_fishes_on_dry_land() -> void:
	var sim := _village_of([])
	var fisher := sim.villagers[0]
	var dry := fisher.cell()
	check(Leisure.water_beside(sim.town, dry) == Vector2i.ZERO and not sim.town.is_bench(dry), "a dry spot without a bench")
	fisher.drop_task()
	fisher.task = Villager.Task.GO_TO_REST_SPOT
	fisher.work_cell = dry
	fisher.work_left = 20.0
	sim.leisure.advance(fisher, 0.1)
	check(fisher.task != Villager.Task.FISH, "the bench is gone, so there is nothing to do here")
	fisher.task = Villager.Task.FISH
	fisher.work_cell = dry
	sim.leisure.drop_cancelled()
	check(fisher.task != Villager.Task.FISH, "stops when the water is gone")


func test_near_houses_share_a_yard() -> void:
	var town := _rich_town()
	var houses := _houses(town, [Vector2i(32, 28)])
	check(town.yards.is_empty(), "one house alone has no yard")
	houses.append_array(_houses(town, [Vector2i(32, 30)]))
	check(town.yards.size() == 1 and town.yards[0].homes.size() == 2, "touching houses share one")
	var cell := town.yards[0].cell
	check(town.check_cell(cell) == Town.BuildError.OK, "fire stands on open ground")
	houses.append_array(_houses(town, [Vector2i(32, 32)]))
	check(town.yards.size() == 1 and town.yards[0].homes.size() == 3, "a third joins")
	check(town.yards[0].cell == cell, "the fire stays where it was")
	town.demolish(Vector2i(32, 30))
	check(town.yard_of(houses[0].id) == null or town.yard_of(houses[0].id) == town.yard_of(houses[2].id), "two cells apart still neighbours")
	town.place_road(Town.road_path(Vector2i(32, 30), Vector2i(33, 30)))
	check(town.yards.is_empty(), "a road between them ends it")


func test_yard_is_on_the_same_side_of_the_road() -> void:
	var sim := _village()
	check(sim.town.yards[0].cell.x > 34, "no road between the houses and the fire")


func test_yard_moves_when_built_over() -> void:
	var town := _rich_town()
	_houses(town, [Vector2i(32, 28), Vector2i(32, 30)])
	var cell := town.yards[0].cell
	town.place_road([cell])
	check(town.yards.size() == 1 and town.yards[0].cell != cell, "fire moves off the road")


func test_everyone_gets_a_home() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var hall: int = sim.town.buildings.keys()[0]
	check(sim.villagers.all(func(v: Villager) -> bool: return v.home == hall), "starts at the hall")
	var village := _village()
	var used: Dictionary[int, int] = {}
	for villager in village.villagers:
		used[villager.home] = used.get(villager.home, 0) + 1
	for id in used:
		check(used[id] <= Housing.capacity_of(village.town.buildings[id]), "house %d is not overfull" % id)
	check(not used.has(village.town.buildings.keys()[0]), "nobody left at the hall")
	var home := village.villagers[0].home
	village.town.demolish(village.town.buildings[home].origin)
	check(village.villagers.all(func(v: Villager) -> bool: return village.town.buildings.has(v.home)), "moves out of a torn down house")


## บ้านสามหลังติดกัน มีอาหารเต็มคลังและไม่มีงาน
## หมู่บ้านสงบ ชุดทดสอบเรื่องอื่นจึงไม่ถูกภัยรบกวน
func _village() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.raids.peaceful = true
	sim.town.stock.capacity = 1000
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 300)
	sim.town.place_road(Town.road_path(Vector2i(34, 28), Vector2i(34, 36)))
	_houses(sim.town, [Vector2i(35, 28), Vector2i(35, 30), Vector2i(35, 32)])
	return sim


func test_neighbours_cook_eat_and_sing() -> void:
	var sim := _village()
	var seen := {}
	var moods := {}
	var most := 0
	var food := sim.town.stock.food()
	for i in 6000:
		sim.tick()
		var seated: Dictionary[Vector2i, bool] = {}
		var here := 0
		for villager in sim.villagers:
			seen[villager.task] = true
			if villager.task in [Villager.Task.GATHERED, Villager.Task.SUPPER, Villager.Task.COOK]:
				check(not seated.has(villager.work_cell), "one person per seat")
				seated[villager.work_cell] = true
				here += 1
				check(villager.cell() == villager.work_cell, "sits on the seat")
			if villager.task == Villager.Task.GATHERED:
				moods[sim.neighbors.mood_of(villager, sim.ticks)] = true
		most = maxi(most, here)
	for task in Neighbors.TASKS:
		check(seen.has(task), "someone does task %d" % task)
	check(moods.size() == Neighbors.Mood.size(), "sits, talks, sings and plays")
	check(most >= 4, "gathers together, most %d" % most)
	check(sim.villagers.size() >= 10, "nobody starves")
	var portions := 0
	for yard in sim.town.yards:
		portions += yard.portions
	print("  food used in 10 minutes: %d, most at the fire: %d, left in pots %d" % [food - sim.town.stock.food(), most, portions])


func test_yard_life_survives_saving_and_building() -> void:
	var sim := _village()
	for round_number in 5:
		for i in 311:
			sim.tick()
		var bytes := var_to_bytes(sim.to_data())
		var copy := Simulation.from_data(bytes_to_var(bytes))
		check(var_to_bytes(copy.to_data()) == bytes, "round %d loads what was saved" % round_number)
		for i in 400:
			sim.tick()
			copy.tick()
		check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "round %d same future" % round_number)
	var cook: Villager = null
	for i in 5000:
		sim.tick()
		var cooks := sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.BRING_FOOD)
		if not cooks.is_empty():
			cook = cooks[0]
			break
	check(cook != null, "found a cook")
	for id: int in sim.town.yard_of(cook.home).homes.duplicate():
		sim.town.demolish(sim.town.buildings[id].origin)
	check(cook.task == Villager.Task.HAUL and cook.carried == Neighbors.POT, "takes the food back")
	check(sim.villagers.all(func(v: Villager) -> bool: return v.task not in Neighbors.TASKS or v.task == Villager.Task.FETCH_FOOD), "nobody sits at a missing yard")


func test_saves_from_before_yards_still_load() -> void:
	var sim := _village()
	var data := sim.to_data()
	data.town.erase("yards")
	for saved: Dictionary in data.villagers:
		saved.erase("home")
		saved.erase("loneliness")
		saved.erase("tiredness")
		saved.erase("indoors")
		saved.erase("traits")
		saved.erase("memories")
		saved.erase("mood")
		saved.erase("misery_time")
	data.erase("bonds")
	var loaded := Simulation.from_data(data)
	check(loaded.town.yards.size() == 1, "finds the yard")
	check(loaded.villagers.all(func(v: Villager) -> bool: return v.home > 0), "finds homes")


func test_ways() -> void:
	var town := _river_town(1)
	var path := _line(Vector2i(10, 10), Vector2i(18, 10))
	check(town.place_road(path), "an old kind of road")
	check(town.way_of(path[0]) == Streets.Way.GRAVEL, "gravel in a village")
	town.set_era(1)
	check(town.way_of(path[0]) == Streets.Way.COBBLE, "paved once it is a town")
	check(town.place_road(path, Streets.Way.PATH) and town.way_of(path[0]) == Streets.Way.PATH, "a new surface over the old road")
	var square := Town.cells_in(Rect2i(30, 10, 3, 3))
	town.place_road(square, Streets.Way.PATH)
	check(town.street_kinds()[Vector2i(31, 11)] == Streets.Kind.STREET, "trodden ground is no plaza")
	town.place_road(square, Streets.Way.COBBLE)
	check(town.street_kinds()[Vector2i(31, 11)] == Streets.Kind.PLAZA, "a paved square is")
	town.demolish(path[0])
	town.place_road([path[0]] as Array[Vector2i])
	check(town.way_of(path[0]) == Streets.Way.COBBLE, "removed roads are forgotten")
	var copy := Town.new(town.world)
	copy.load_data(bytes_to_var(var_to_bytes(town.to_data())))
	check(copy.way_of(path[1]) == Streets.Way.PATH and copy.to_data() == town.to_data(), "surfaces are saved")


func test_homes_stand_in_the_water() -> void:
	var town := _river_town(8)
	town.stock.capacity = 5000
	town.stock.add(Goods.Kind.WOOD, 3000)
	town.stock.add(Goods.Kind.STONE, 3000)
	var road: Array[Vector2i] = []
	for y in range(20, 45):
		road.append(Vector2i(36, y))
	check(town.place_road(road), "the road along the river")
	check(town.quarter.can_paint(Vector2i(40, 30)) and not town.quarter.can_paint(Vector2i(41, 30)), "only near the shore")
	town.paint_homes(Town.cells_in(Rect2i(37, 24, 4, 16)))
	var paths := Pathfinder.new(town)
	_raise_homes(town)
	var afloat := 0
	for home: Building in town.buildings.values():
		if home.type != BuildingTypes.COTTAGE:
			continue
		var site := town.site_of(home)
		afloat += int(site.is_afloat())
		check(town.is_water(home.cells()[0]) == (site.stands != 0) or home.cells().size() > 1, "stilts where there is water")
	check(afloat >= 3, "homes on stilts: %d" % afloat)
	check(not town.quarter.decks().is_empty(), "the lanes over water are decks")
	for deck in town.quarter.decks():
		check(paths.is_walkable(deck), "people walk on the deck at %s" % deck)
	check(Quarter.cost_of(4, 0, 4)[Goods.Kind.WOOD] == Quarter.cost_of(4)[Goods.Kind.WOOD] + 4 * Quarter.STILT_WOOD, "stilts take wood")
	var decks := town.quarter.decks()
	town.erase_homes(decks)
	paths.rebuild(town)
	check(decks.all(func(cell: Vector2i) -> bool: return not paths.is_walkable(cell)), "no deck, no way")


func test_ruins_hide_in_the_woods() -> void:
	for map_seed in [3, 5, 8]:
		var sim := Simulation.new(Vector2i(64, 64), map_seed, true)
		var ruins := sim.town.ruins()
		check(ruins.size() <= 3, "at most three ruins on map %d" % map_seed)
		for cell in ruins:
			check(sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS, "ruin %s stands on grass" % cell)
			check(sim.ruins.has_chest(cell), "nobody has been at %s" % cell)
			for other in ruins:
				check(other == cell or (other - cell).length() >= 12.9, "ruins %s and %s are apart" % [cell, other])
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	check(not sim.town.ruins().is_empty(), "map 3 has a ruin")
	check(sim.town.check_decor(Decor.RUIN, sim.world.size / 2) != Town.BuildError.OK, "ruins cannot be bought")
	# คนแรกที่ยืนใกล้ๆ นานพอเจอหีบครั้งเดียว
	var cell := sim.town.ruins()[0]
	var finds: Array[int] = []
	sim.ruins.found.connect(func(_who: Villager, coins: int) -> void: finds.append(coins))
	var before := sim.trade.coins
	var guest := sim.villagers[0]
	guest.position = Vector2(cell) + Vector2(1, 0)
	for i in 4000:
		sim.ruins.tick(i * roundi(Ruins.LOOK_SECONDS / Simulation.STEP))
	check(finds.size() == 1, "the chest is found once, not %d times" % finds.size())
	check(finds.size() == 1 and sim.trade.coins == before + finds[0], "the coins go to the town")
	check(not sim.ruins.has_chest(cell), "the chest is gone")
	var again := Simulation.from_data(sim.to_data())
	check(again.town.ruins() == sim.town.ruins() and not again.ruins.has_chest(cell), "ruins survive saving")


func test_star_night_comes_once_a_year() -> void:
	var nights := range(1, 25).filter(Skies.is_star_day)
	check(nights.size() == 2 and nights[1] - nights[0] == 12, "one night a year: %s" % [nights])
	var sim := Simulation.new(Vector2i(32, 32), 1)
	var day: int = nights[0]
	for sample: Array in [[day, 19.0, false], [day, 21.0, true], [day + 1, 2.0, true], [day + 1, 5.0, false], [day + 1, 21.0, false], [day, 2.0, false]]:
		sim.ticks = Raids.tick_of(sample[0], sample[1])
		check(sim.skies.is_falling() == sample[2], "stars on day %d at %.1f" % [sample[0], sample[1]])
	for villager in sim.villagers:
		villager.indoors = false
		villager.task = Villager.Task.NONE
	sim.villagers[0].indoors = true
	sim.skies.tick(Raids.tick_of(day, Skies.REMEMBER_HOUR))
	var saw := func(villager: Villager) -> bool: return villager.memories.any(func(memory: Dictionary) -> bool: return memory.kind == Memories.Kind.STARGAZED)
	check(not saw.call(sim.villagers[0]), "nobody sees stars through a roof")
	check(saw.call(sim.villagers[1]), "people outside remember the night")


func test_travellers_come_and_go() -> void:
	var stop := Wayfarers.stop_at
	check(stop.call(1, 14.0) == Wayfarers.Stop.AWAY, "nobody on the first day")
	var plan := [[8.0, Wayfarers.Stop.AWAY], [14.0, Wayfarers.Stop.SIGHT], [19.0, Wayfarers.Stop.FIRE], [23.0, Wayfarers.Stop.INN]]
	for visit in [Wayfarers.FIRST_DAY, Wayfarers.FIRST_DAY + Wayfarers.EVERY]:
		for part: Array in plan:
			check(stop.call(visit, part[0]) == part[1], "day %d at %.0f" % [visit, part[0]])
		check(stop.call(visit + 1, 3.0) == Wayfarers.Stop.INN and stop.call(visit + 1, 8.0) == Wayfarers.Stop.ROAD, "they leave the next morning")
		check(stop.call(visit + 1, 20.0) == Wayfarers.Stop.AWAY and stop.call(visit + 2, 14.0) == Wayfarers.Stop.AWAY, "gone after that")


func test_footings_follow_the_walls() -> void:
	var feet := Footings.new(Vector2i(20, 20), 2)
	var home := Footings.patch(Rect2(-2, -1, 4, 2), Transform3D(Basis(Vector3.UP, 0.6), Grid3D.to_world(Vector2(8, 8))))
	var pot := Footings.patch(Rect2(-0.2, -0.2, 0.4, 0.4), Transform3D(Basis.IDENTITY, Grid3D.to_world(Vector2(15, 4))))
	check(feet.refresh([home, pot]), "two things stand")
	check(feet.at(Vector2(8, 8)) > 0.99 and feet.at(Vector2(15, 4)) > 0.9, "full under the middle")
	# ปลายด้านยาวของบ้านที่เอียงอยู่ในรอย ส่วนมุมของกรอบตรงอยู่นอกรอย
	var tip := Vector3(1.8, 0, 0).rotated(Vector3.UP, 0.6) / Grid3D.CELL
	check(feet.at(Vector2(8 + tip.x, 8 + tip.z)) > 0.95, "the print turns with the house")
	check(feet.at(Vector2(8 + tip.x, 8 - tip.z)) < 0.75, "and leaves the other corner free")
	check(feet.at(Vector2(8, 12)) == 0.0, "nothing far away")
	check(not feet.refresh([pot, home]), "the same things need no new paint")
	check(feet.refresh([home]) and feet.at(Vector2(15, 4)) == 0.0 and feet.at(Vector2(8, 8)) > 0.99, "a thing taken away leaves no print")


func test_paving_slabs_are_whole() -> void:
	# กลางแผ่นที่แต่ละจุดชี้ไปต้องเป็นจุดของแผ่นเดียวกัน ไม่อย่างนั้นริมลานจะมีหินขาดครึ่ง
	var image: Image = (load("res://assets/ground/paving_slabs.png") as Texture2D).get_image()
	var size := image.get_size()
	check(size == Vector2i(512, 512) and not image.has_mipmaps(), "one tile of slabs, kept exact")
	var lost := 0
	for y in range(0, size.y, 16):
		for x in range(0, size.x, 16):
			var dot := image.get_pixel(x, y)
			var middle := Vector2i((Vector2(x, y) + (Vector2(dot.r, dot.g) - Vector2.ONE * 0.5) * 192.0).round())
			if absf(image.get_pixel(posmod(middle.x, size.x), posmod(middle.y, size.y)).a - dot.a) > 0.002:
				lost += 1
	check(lost == 0, "%d dots point at another slab" % lost)


func test_a_statue_stands_on_a_town_plaza() -> void:
	for era in [Eras.Era.VILLAGE, Eras.Era.TOWN]:
		var town := _grass_town()
		town.era = era
		town.stock.capacity = 5000
		town.stock.add(Goods.Kind.WOOD, 2000)
		town.stock.add(Goods.Kind.STONE, 2000)
		var from := Vector2i(16, 16)
		for cell in Town.cells_in(Rect2i(from, Vector2i(8, 8)).grow(3)):
			town.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		check(town.place_road(Town.cells_in(Rect2i(from, Vector2i(8, 8)))), "a plaza")
		for i in 4:
			for origin: Vector2i in [from + Vector2i(i * 2, -2), from + Vector2i(8, i * 2)]:
				check(town.place_building(BuildingTypes.COTTAGE, origin) != null, "a cottage at %s" % origin)
		var things := town.street_things().values().map(func(part: Array) -> Streets.Thing: return part[0])
		check(things.count(Streets.Thing.STATUE) == int(era == Eras.Era.TOWN), "statues in era %d" % era)
		check(things.has(Streets.Thing.FOUNTAIN) or era == Eras.Era.TOWN, "a village has a fountain")


## ทุกอาคารมีผนังให้ดินไล่เข้าหา และรอยไม่ล้นที่ดินของตัวเอง
func test_every_building_leaves_a_print() -> void:
	var town := _grass_town()
	for type in BuildingTypes.NAMES:
		# กำแพงมีรอยละชิ้น (test_the_wall_is_one_line_with_a_gate)
		if type in BuildingModels.OPEN_YARDS or type == BuildingTypes.RAMPART:
			continue
		var building := town.plan_building(type, Vector2i(30, 30))
		var feet := BuildingModels.feet(building, 0, null)
		check(feet.size() == 1, "%s leaves one print" % type)
		var half := feet[0].x.length() * feet[0].y.length()
		check(half > 0.08 and feet[0].x.length() <= building.size / 2.0 + 0.15 and feet[0].y.length() <= building.size / 2.0 + 0.15, "%s has a sound print %s" % [type, feet[0]])


## โมเดลที่กำลังลอง (assets/models/trial) ต้องชื่อถูก อยู่ในที่ดิน ไม่หนักเกิน และใช้สีของเกม
func test_trial_models_are_sound() -> void:
	var most: Dictionary[int, int] = {2: 9000, 3: 20000, 4: 35000, 5: 50000}
	var highest: Dictionary[int, float] = {2: 9.0, 3: 10.0, 4: 12.5, 5: 13.0}
	for file in BuildingModels.trials():
		var kind := StringName(file.get_basename())
		var type: Variant = BuildingModels.PAINTED_MODELS.find_key(kind)
		check(type != null, "%s is a building of the game" % file)
		if type == null:
			continue
		var mesh := BuildingModels.house(kind)
		check(BuildingModels._trial_smokes.has(kind), "%s holds one mesh named %s" % [file, kind])
		var size: int = BuildingTypes.SIZES[type]
		var box := mesh.get_aabb()
		var half := size + 0.15
		check(box.position.x > -half and box.end.x < half and box.position.z > -half and box.end.z < half, "%s stays on its lot of %.1f: %s" % [file, half, box])
		check(box.position.y > -0.7 and box.position.y < 0.05 and box.end.y < highest[size], "%s stands on the ground and is not too high: %s" % [file, box])
		check(mesh.get_surface_count() == 1, "%s is one surface" % file)
		var arrays := mesh.surface_get_arrays(0)
		var count: int = arrays[Mesh.ARRAY_INDEX].size() / 3
		check(count <= most[size], "%s has %d triangles, at most %d" % [file, count, most[size]])
		check(arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_TEX_UV2] != null, "%s has the two maps of the painted look" % file)
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			var slots: Dictionary[int, bool] = {}
			for at: Vector2 in arrays[Mesh.ARRAY_TEX_UV]:
				# สีอยู่กลางช่อง ค่าที่อยู่ระหว่างช่องคือภาพสีจากที่อื่น
				slots[floori(at.x * 16.0) if absf(fposmod(at.x * 16.0, 1.0) - 0.5) < 0.1 else -1] = true
			check(slots.keys().min() >= 0 and slots.keys().max() <= 18, "%s only uses the colours of house_kit: %s" % [file, slots.keys()])


## ปุ่มส่งคนออกเดินทางต้องอยู่นอกส่วนที่เลื่อนได้ จอเล็กจึงยังกดได้
func test_send_button_is_always_in_sight() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	var panel := WorldMapPanel.new()
	panel.setup(sim)
	panel.show()
	for site: Region.Place in Region.Place.values():
		panel.choose(site)
		panel._process(1.0)
		var texts := WorldMapPanel.ERROR_TEXT.values() + ["ส่งคาราวาน", "จัดทีมไปสู้", "ส่งไปช่วย"]
		var found := panel.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text != "" and button.text in texts)
		check(found.size() == 1, "one send button for %s" % Region.NAMES[site])
		for button: Node in found:
			var holder := button.get_parent()
			while holder and not holder is ScrollContainer:
				holder = holder.get_parent()
			check(holder == null, "the send button of %s does not scroll away" % Region.NAMES[site])
	panel.choose(-1)
	check(not panel._foot.visible, "nothing to send from our own town")
	panel.free()


## ทุกช่องเดินเร็วเท่าเดิมหลังโหลด รวมช่องใต้อาคารที่คนถูกล้อมต้องเบียดออกมา
func test_walking_costs_survive_a_save() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 5, true)
	sim.town.stock.capacity = 5000
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		sim.town.stock.add(kind, 3000)
	var wild := Town.cells_in(Rect2i(4, 4, 30, 30)).filter(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST)
	sim.paint_homes(Town.cells_in(Rect2i(24, 20, 7, 6)))
	sim.settle_homes()
	for i in 3:
		var cell: Vector2i = wild[i * 7]
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		sim.town.place_road([cell] as Array[Vector2i])
		sim.town.demolish(cell)
	for i in 30:
		sim.tick()
	sim.town.erase_homes(Town.cells_in(Rect2i(24, 20, 3, 2)))
	sim.tick()
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	var apart := Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)).filter(func(cell: Vector2i) -> bool:
		return sim.pathfinder.is_walkable(cell) != again.pathfinder.is_walkable(cell) or not is_equal_approx(sim.pathfinder.cost_at(cell), again.pathfinder.cost_at(cell)))
	check(apart.is_empty(), "cells that cost something else after loading: %s" % [apart.slice(0, 8)])


## เจ้าของสั่งเอาหมอกออก เมืองเก่าที่เปิดหมอกสำรวจค้างไว้ก็ต้องเห็นทั้งแผนที่
func test_no_fog_in_the_simple_town() -> void:
	check(not Mist.is_on, "the mist is off")
	var daylight := Daylight.new()
	check(not daylight.air.fog_enabled, "and so is the haze far away")
	daylight.free()
	var sim := Simulation.new(Vector2i(48, 48), 1, false)
	sim.fog.set_enabled(true)
	var far := Vector2i(2, 2)
	check(sim.fog.is_hidden(far), "an old town had fog")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(again.fog.is_hidden(far), "and saved it")
	again.go_simple()
	check(not again.fog.is_hidden(far), "now the whole map shows")


func test_mist_follows_the_hour_and_the_season() -> void:
	var kept := Look.season
	Look.season = Vector4(1, 0, 0, 0)
	var mist := Mist.new()
	var material := mist.material_override as ShaderMaterial
	check(Mist.HOURS.size() == Mist.COLORS.size() and Mist.HOURS.size() == Mist.POWER.size(), "ทุกชั่วโมงมีสีและความหนา")
	var powers := {}
	for hour: float in [0.0, 6.2, 11.0, 18.2, 23.99]:
		mist.show_at(hour, 45.0)
		powers[hour] = float(material.get_shader_parameter(&"power"))
	check(powers[6.2] > powers[11.0] and powers[18.2] > powers[11.0], "เช้าและเย็นหมอกหนากว่ากลางวัน")
	check(absf(powers[0.0] - powers[23.99]) < 0.01, "ข้ามเที่ยงคืนไม่กระตุก")
	mist.show_at(12.0, 45.0)
	var field: Vector3 = material.get_shader_parameter(&"sunny")
	Look.season = Vector4(0, 0, 0, 1)
	mist.show_at(12.0, 45.0)
	var snow: Vector3 = material.get_shader_parameter(&"sunny")
	check(field.y > field.z + 0.1 and snow.z > snow.y, "หมอกบนทุ่งเขียวอมเขียว บนหิมะอมฟ้า")
	Look.season = kept
	mist.free()


## หน้าผาเป็นไหล่ลาด ไม่ใช่กำแพงตั้งฉาก และต่อกับที่ราบสองฝั่งสนิท
func test_cliffs_slope_down() -> void:
	var town := Town.new(_hilly())
	var soils := Soils.new(town)
	var relief := Relief.new(town, soils)
	var world := town.world
	var gap := Grid3D.CELL / Relief.STEPS
	var walls := 0
	var steps := 0
	var slopes: Array[float] = []
	for cell in Town.cells_in(Rect2i(Vector2i(3, 3), world.size - Vector2i(6, 6))):
		if world.terrain_at(cell) != WorldMap.Terrain.CLIFF:
			continue
		# น้ำตกกับร่องใต้น้ำตกตั้งตรงได้
		var around := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2))
		if around.any(func(near: Vector2i) -> bool: return town.is_water(near)) or soils.brooks.any(func(brook: Brooks.Brook) -> bool: return Array(brook.points).any(func(point: Vector2) -> bool: return point.distance_to(cell) < 2.0)):
			continue
		var steepest := 0.0
		for y in range(cell.y * Relief.STEPS, (cell.y + 1) * Relief.STEPS + 1):
			for x in range(cell.x * Relief.STEPS, (cell.x + 1) * Relief.STEPS):
				steepest = maxf(steepest, absf(relief.vertex(x + 1, y) - relief.vertex(x, y)) / gap)
				steepest = maxf(steepest, absf(relief.vertex(y - cell.y * Relief.STEPS + cell.x * Relief.STEPS, x - cell.x * Relief.STEPS + cell.y * Relief.STEPS + 1) - relief.vertex(y - cell.y * Relief.STEPS + cell.x * Relief.STEPS, x - cell.x * Relief.STEPS + cell.y * Relief.STEPS)) / gap)
		slopes.append(steepest)
		steps += 1
		walls += int(steepest > 3.2)
	slopes.sort()
	check(steps > 40, "cliffs to look at: %d" % steps)
	check(walls <= steps / 20, "hardly a wall among them: %d of %d" % [walls, steps])
	check(rad_to_deg(atan(slopes[steps / 2])) < 66.0, "most lean back: %.0f degrees at the steepest" % rad_to_deg(atan(slopes[steps / 2])))
	check(relief.crags.get_size() == relief.texture.get_size(), "the rock paint covers the same land")


## ต้นไม้ในเมืองขึ้นเองเมื่อบ้านเสร็จ ไม่ขวางทาง ไม่ชิดผนัง และต้นเดิมไม่ย้ายเมื่อเมืองโต
func test_town_trees_come_with_the_homes() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	var town := sim.town
	town.stock.capacity = 9000
	for kind: int in [0, 1]:
		town.stock.add(kind, 8000)
	var soils := Soils.new(town)
	var footings := Footings.new(town.world.size, 2)
	var tread := func() -> void:
		var feet: Array[Transform2D] = []
		for building: Building in town.buildings.values():
			feet.append_array(BuildingModels.feet(building, town.tier_of(building), town.site_of(building)))
		footings.refresh(feet)
	tread.call()
	var was_painted := Look.painted
	Look.painted = true
	var trees := TownTrees.new()
	trees.setup(sim, soils, footings)
	var before := trees.spots()
	var paint := func(area: Rect2i) -> void:
		sim.paint_homes(Town.cells_in(area).filter(func(cell: Vector2i) -> bool: return town.world.terrain_at(cell) == WorldMap.Terrain.GRASS and not town.has_road(cell)))
		for i in 40:
			town.grow_homes()
			for site: Building in town.sites().duplicate():
				town.finish(site)
		tread.call()
		trees.refresh()
	var middle := town.world.size / 2
	paint.call(Rect2i(middle + Vector2i(-8, 2), Vector2i(8, 8)))
	var small := trees.spots()
	check(small.size() > before.size() + 8, "homes bring trees: %d to %d" % [before.size(), small.size()])
	var bad := 0
	for spot in small:
		var cell := Vector2i(spot.round())
		bad += int(town.is_water(cell) or footings.at(spot) > 1.0 - TownTrees.TIGHT + 0.01 or (town.has_road(cell) and spot.distance_to(cell) < TownTrees.OFF_PATH - 0.01))
	check(bad == 0, "none in a wall, on a path or in the water: %d" % bad)
	var apart := INF
	for i in small.size():
		for j in i:
			apart = minf(apart, small[i].distance_to(small[j]))
	check(apart > 0.4, "room between trunks: %.2f" % apart)
	paint.call(Rect2i(middle + Vector2i(4, 2), Vector2i(7, 8)))
	var large := trees.spots()
	var kept := small.filter(func(spot: Vector2) -> bool: return large.any(func(other: Vector2) -> bool: return other.distance_to(spot) < 0.02)).size()
	check(large.size() > small.size(), "a bigger town has more: %d" % large.size())
	check(kept >= small.size() * 0.85, "the old trees stay: %d of %d" % [kept, small.size()])
	Look.painted = was_painted
	trees.free()


## กล้องสะท้อนเห็นของเหนือน้ำที่จุดเดียวกับที่ผู้เล่นเห็นเงา แค่ภาพกลับหัว
func test_water_mirror_lines_up() -> void:
	var at := GroundView.WATER_HEIGHT
	var eye := Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, -0.7), Vector3(12, 21, 30))
	var below := WaterMirror.mirrored(eye, at)
	check(below.basis.determinant() > 0.99 and below.basis.is_conformal(), "still a plain turn, nothing inside out")
	check(is_equal_approx(below.origin.y - at, at - eye.origin.y), "as far under the water as the eye is above")
	for thing: Vector3 in [Vector3(4, 3, 9), Vector3(10, 0.5, 2), Vector3(-6, 7, -4)]:
		var ghost := Vector3(thing.x, 2.0 * at - thing.y, thing.z)
		var seen := eye.affine_inverse() * ghost
		var caught := below.affine_inverse() * thing
		check(Vector2(seen.x / seen.z, seen.y / seen.z).distance_to(Vector2(caught.x / caught.z, -caught.y / caught.z)) < 0.001, "%s shows where its reflection is" % thing)


## สะพานกับคนมีแต่เงาแดด เงาสะท้อนของสะพานที่โก่งสูงจะหลุดไปไกลจนดูเหมือนมีเงาสองอัน
func test_bridges_cast_one_shadow() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 3)
	for y in 32:
		for x in 32:
			sim.world.set_level(Vector2i(x, y), 0)
			sim.world.set_terrain(Vector2i(x, y), WorldMap.Terrain.WATER if x in [14, 15, 16, 17] else WorldMap.Terrain.GRASS)
	sim.town.stock.capacity = 9000
	for kind: int in [0, 1]:
		sim.town.stock.add(kind, 8000)
	var line := sim.town.plan_line(PackedVector2Array([Vector2(11, 5), Vector2(20, 5)]), Streets.Way.LOGS, 0.8)
	check(sim.town.lay_line(line), "a bridge over the water")
	var bridges := BridgesView.new()
	root.add_child(bridges)
	bridges.setup(sim)
	var spans := bridges.get_children()
	check(spans.size() == 1 and spans.all(func(span: MeshInstance3D) -> bool: return span.layers == WaterMirror.HIDDEN_LAYER and span.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON), "only the shadow of the sun: %d" % spans.size())
	bridges.free()
	var view := VillagerView3D.new(sim.villagers[0], sim)
	root.add_child(view)
	view.show_at(0.0, 0.1)
	var parts := view._model.find_children("*", "VisualInstance3D", true, false)
	check(parts.size() > 5 and parts.all(func(part: VisualInstance3D) -> bool: return part.layers == WaterMirror.HIDDEN_LAYER), "and so do people, with all they wear: %d" % parts.size())
	check(view.child_entered_tree.is_connected(WaterMirror.hide_all_from), "and with all they pick up later")
	view.free()


func test_sun_crosses_the_sky() -> void:
	check(Daylight.PAINT_HOURS.size() == Daylight.SHADE.size() and Daylight.PAINT_HOURS.size() == Daylight.SUNNY.size(), "ทุกชั่วโมงมีสีแดดและสีเงา")
	check(Daylight.WAY_HOURS.size() == Daylight.WAYS.size(), "ทุกช่วงของวันมีทิศแดด")
	var was_painted := Look.painted
	Look.painted = true
	var light := Daylight.new()
	var sun := light._sun
	light.set_hour(7.0)
	var morning := sun.basis.z
	light.set_hour(17.0)
	var evening := sun.basis.z
	check(morning.x > 0.2 and evening.x < -0.6, "เช้าแดดมาจากตะวันออก เย็นมาจากตะวันตก: %s %s" % [morning, evening])
	var last := Vector3.ZERO
	for step in 24 * 12:
		light.set_hour(step / 12.0)
		var way := sun.basis.z
		check(way.y > 0.1, "ดวงอาทิตย์หรือดวงจันทร์อยู่เหนือพื้นเสมอ")
		var power := sun.light_color.get_luminance() * sun.light_energy
		check(last == Vector3.ZERO or power < 0.12 or way.angle_to(last) < 0.12, "เงาไม่กระโดดตอนมีแดด: %.2f" % (step / 12.0))
		last = way
	for hour: float in [8.0, 12.0, 16.0]:
		light.set_hour(hour)
		var shade := light.air.ambient_light_color
		check(shade.b > shade.r and shade.get_luminance() < 0.75, "ในเงาเย็นและเข้มกว่ากลางแดด")
		check((shade.r + sun.light_color.r) / shade.r > 2.0 and sun.light_color.r > sun.light_color.b, "กลางแดดสว่างกว่าในเงาชัดและอุ่นกว่า")
	var overcast := 0
	for day in range(1, 101):
		overcast += int(Daylight.cover_on(day) > 0.6)
	check(Daylight.cover_on(1) < 0.4 and Daylight.cover_on(2) < 0.6 and Daylight.cover_on(3) < 0.6, "สามวันแรกฟ้าโปร่ง")
	check(overcast >= 5 and overcast <= 16, "วันครึ้มมีบ้างแต่ไม่บ่อย: %d" % overcast)
	sun.free()
	light.free()
	Look.painted = was_painted


## ทุ่งข้าวรอบไร่เป็นภาพอย่างเดียว: ขึ้นบนที่ว่างเท่านั้น หลีกทางให้ถนน บ้าน และสิ่งที่สร้างทีหลัง
func test_wheat_spreads_around_a_farm() -> void:
	var town := _grass_town()
	for cell in Town.cells_in(Rect2i(24, 24, 16, 16)):
		town.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.stock.add(Goods.Kind.STONE, 5000)
	check(WheatLand.cells(town).is_empty(), "no farm, no wheat")
	var farm := town.place_building(BuildingTypes.FARM, Vector2i(31, 31))
	check(farm != null, "the farm stands in the open")
	if not farm.is_done():
		check(WheatLand.cells(town).is_empty(), "no wheat around a farm that is still being built")
		town.finish(farm)
	var land := WheatLand.cells(town)
	check(land.size() >= 25, "the field is much wider than the plot, %d cells" % land.size())
	for cell in land:
		check(town.check_cell(cell) == Town.BuildError.OK, "wheat %s stands on free grass" % cell)
	# ถนนและบ้านที่สร้างทับ ข้าวหลีกทาง และสร้างได้เหมือนที่ว่าง
	var row: Array[Vector2i] = []
	for cell: Vector2i in land:
		if cell.y == farm.footprint().end.y:
			row.append(cell)
	check(not row.is_empty() and town.place_road(row), "a road can cross the wheat")
	var after := WheatLand.cells(town)
	for cell in row:
		check(not after.has(cell), "no wheat on the road at %s" % cell)
	check(WheatLand.cells(town).hash() == after.hash(), "the same town gives the same field")


## ร้านมีธงกับป้ายครบทุกตรา ต้นไม้ที่มีผลมีแบบมองไกล
func test_shop_signs_and_fruit_have_models() -> void:
	HomeBuilder.mesh_of(&"foot")
	for trade in HomeBuilder.TRADES:
		for part: String in ["shopflag_%d", "shopboard_%d"]:
			check(HomeBuilder.mesh_of(StringName(part % trade)) != null, "%s is modelled" % (part % trade))
	for plant: String in ["p_fruit", "p_orange", "p_wheat_land"]:
		check(Look.mesh(StringName(plant)) != null and Look.mesh(StringName("far_" + plant)) != null, "%s has a near and a far shape" % plant)


## แม่น้ำไหลจากน้ำตกลงมาทางเดียวกันทั้งสายจนออกขอบแผนที่ บ่อที่ไม่มีทางเข้าออกนิ่ง
func test_rivers_run_one_way() -> void:
	for map_seed: int in [1, 3, 5, 8]:
		var world := Simulation.new(Vector2i(64, 64), map_seed, true).world
		var currents := Currents.new(world)
		var drops := 0
		for cell in currents.ways:
			for step in Town.NEIGHBORS:
				if not world.is_water(cell + step) or world.level_at(cell + step) == world.level_at(cell):
					continue
				drops += 1
				var is_down := world.level_at(cell + step) < world.level_at(cell)
				check(currents.ways[cell].dot(Vector2(step)) * (1.0 if is_down else -1.0) > 0.0, "map %d: water at the fall %s runs down" % [map_seed, cell])
		check(drops >= 4, "map %d: the falls are on the river" % map_seed)
		# ลอยตามน้ำจากช่องบนสุดไปเรื่อยๆ ต้องออกทะเล ไม่วนกลับ
		var place := Vector2.ZERO
		var highest := -1
		for cell in currents.ways:
			if world.level_at(cell) > highest:
				highest = world.level_at(cell)
				place = Vector2(cell)
		var cell := Vector2i(place)
		var last := -INF
		var is_out := false
		var seen: Dictionary[Vector2i, bool] = {}
		while not seen.has(cell) and currents._runs.has(cell):
			seen[cell] = true
			var level := world.level_at(cell)
			var best := cell
			var least := INF
			for step in Town.NEIGHBORS:
				var next := cell + step
				if not world.in_bounds(next):
					is_out = is_out or currents.strength_at(cell) > 0.15
				elif currents._press.has(next) and world.level_at(next) <= level and currents._press[next] - (level - world.level_at(next)) * 2.0 < least:
					least = currents._press[next] - (level - world.level_at(next)) * 2.0
					best = next
			var along: float = currents._spots[cell].y
			check(along > last - 0.3, "map %d: the strokes run on downstream at %s" % [map_seed, cell])
			last = along
			if is_out:
				break
			cell = best
		check(is_out, "map %d: a leaf from the mountain reaches the sea" % map_seed)
		check(not currents.mouths().is_empty() and currents.mouths().keys().all(func(open: Vector2i) -> bool: return not world.in_bounds(open)), "map %d: the beach opens for the river" % map_seed)
		var ponds := Shores.ponds_of(world)
		check(ponds.keys().all(func(pond: Vector2i) -> bool: return currents.strength_at(pond) == 0.0), "map %d: ponds are still" % map_seed)
	var flat := WorldMap.new(Vector2i(30, 20), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, flat.size)):
		flat.set_terrain(cell, WorldMap.Terrain.WATER if Rect2i(3, 5, 9, 9).has_point(cell) or (cell.y in [9, 10] and cell.x > 10) else WorldMap.Terrain.GRASS)
	var out := Currents.new(flat)
	check(out.ways.get(Vector2i(20, 9), Vector2.ZERO).x > 0.9 and out.ways.get(Vector2i(27, 10), Vector2.ZERO).x > 0.9, "a big lake runs out through a small stream")
	check(out.strength_at(Vector2i(4, 6)) < 0.05, "and stays still itself")


func test_pond_rims_are_full_of_leaves() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	var ponds := Shores.ponds_of(sim.world)
	var plants := WaterPlants.new()
	plants.setup(sim)
	var rims := 0
	var leafy := 0
	for cell in ponds:
		if not Neighborhoods.around(cell).any(func(near: Vector2i) -> bool: return not sim.town.is_water(near)):
			continue
		rims += 1
		leafy += int(plants._plants.get(cell, []).any(func(plant: Array) -> bool: return plant[0] in WaterPlants.DRIFTS))
	# หญ้าน้ำขึ้นริมแม่น้ำที่ไหลเท่านั้น
	var shores := Shores.new(sim.town)
	var river := WaterPlants.new()
	river.setup(sim, shores)
	var sedges := river._plants.keys().filter(func(cell: Vector2i) -> bool: return river._plants[cell].any(func(plant: Array) -> bool: return plant[0] == WaterPlants.SEDGE))
	check(sedges.size() > 8, "water grass grows along the river: %d" % sedges.size())
	check(sedges.all(func(cell: Vector2i) -> bool: return shores.currents.strength_at(cell) > 0.0 and Neighborhoods.around(cell).any(func(near: Vector2i) -> bool: return not sim.town.is_water(near))), "only beside the banks of running water")
	river.free()
	check(rims > 20 and leafy > rims * 0.7, "leaves along the banks: %d of %d" % [leafy, rims])
	check(plants._plants.keys().all(func(cell: Vector2i) -> bool: return ponds.has(cell) or plants._plants[cell].all(func(plant: Array) -> bool: return plant[0] not in WaterPlants.FLOATING)), "none on the open sea")
	plants.free()


func _hours(sim: Simulation, hour: float) -> void:
	sim.ticks = roundi(fposmod(hour - Simulation.START_HOUR, 24.0) / 24.0 * Simulation.DAY_SECONDS / Simulation.STEP)


func test_each_building_tells_what_it_lacks() -> void:
	var sim := _open_town(0)
	var town := sim.town
	_hours(sim, 10.0)
	var kind_of := func(building: Building) -> int: return Lacks.survey(sim).get(building.id, {"kind": -1}).kind
	var homes: Array = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE and sim.villagers.any(func(v: Villager) -> bool: return v.home == b.id))
	var home: Building = homes[0]
	check(kind_of.call(home) in [-1, Lacks.Kind.NOISY], "a good home says nothing: %d" % kind_of.call(home))
	var site := _place(sim, BuildingTypes.WOODCUTTER)
	site.labor_left = site.labor_total()
	check(kind_of.call(site) == Lacks.Kind.UNFINISHED, "still being built")
	town.finish(site)
	check(kind_of.call(site) != Lacks.Kind.UNFINISHED, "done")
	home.on_road = false
	check(kind_of.call(home) == Lacks.Kind.NO_ROAD, "no road")
	home.on_road = true
	var dweller: Villager = sim.villagers.filter(func(v: Villager) -> bool: return v.home == home.id)[0]
	dweller.hunger = 1.0
	check(kind_of.call(home) == Lacks.Kind.HUNGRY, "starving people inside")
	dweller.hunger = 0.0
	home.tier = 1
	town.stock.spend({Goods.Kind.ALE: town.stock.amount(Goods.Kind.ALE)})
	var lack: Dictionary = Lacks.survey(sim).get(home.id, {})
	check(lack.get("kind", -1) == Lacks.Kind.NO_TREAT and lack.goods == Goods.Kind.ALE, "the fine home misses its ale: %s" % [lack])
	home.tier = 0
	# ไม้พอแค่บ้านแรกๆ ตามลำดับที่แจก
	var needs := sim.hearth.logs_by_home()
	town.stock.spend({Goods.Kind.WOOD: town.stock.amount(Goods.Kind.WOOD)})
	check(kind_of.call(home) != Lacks.Kind.COLD, "the morning is too early to worry")
	_hours(sim, 15.0)
	var cold := Lacks.survey(sim).values().filter(func(found: Dictionary) -> bool: return found.kind == Lacks.Kind.COLD).size()
	var lived := needs.keys().filter(func(id: int) -> bool: return town.buildings.has(id) and town.buildings[id].type == BuildingTypes.COTTAGE).size()
	check(cold == lived and cold > 0, "every home will be cold: %d of %d" % [cold, lived])
	town.stock.add(Goods.Kind.WOOD, sim.hearth.wood_needed())
	check(not Lacks.survey(sim).values().any(func(found: Dictionary) -> bool: return found.kind == Lacks.Kind.COLD), "enough wood again")


## บ้านไกลน้ำบอกหลังเดียวต่อละแวก ขุดบ่อแล้วคนหาบน้ำมาเติมโอ่งเอง ถมบ่อแล้วกลับไปขาด
func test_homes_fetch_their_water() -> void:
	var sim := _travel_town(12)
	var town := sim.town
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if sim.world.is_water(cell):
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.brooks.all.clear()
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(town)
	sim.water.map_loaded()
	var far: Array[Building] = []
	for origin: Vector2i in [Vector2i(48, 32), Vector2i(51, 32), Vector2i(48, 35)]:
		for cell in Town.cells_in(Rect2i(origin, Vector2i(3, 3)).grow(1)):
			if sim.world.terrain_at(cell) != WorldMap.Terrain.GRASS:
				sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		far.append(town.place_building(BuildingTypes.COTTAGE, origin))
		town.finish(far[-1])
	check(town.place_road(Town.road_path(Vector2i(34, 34), Vector2i(53, 34))) and far.all(func(home: Building) -> bool: return home.on_road), "a road out there")
	for i in 3:
		sim.villagers[i].home = far[0].id
	var hall: Building = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.TOWN_HALL)[0]
	check(town.buildings.values().all(func(b: Building) -> bool: return b.type != BuildingTypes.COTTAGE or Water.gap(b, hall.origin) > 7.0 or not sim.water.is_short(b.id)), "the hall has water for its neighbours")
	check(far.all(func(home: Building) -> bool: return sim.water.is_short(home.id)), "too far from any water")
	var told := Lacks.survey(sim).values().filter(func(found: Dictionary) -> bool: return found.kind == Lacks.Kind.NO_WATER).size()
	check(told == 1, "one home speaks for its neighbours: %d" % told)
	check(sim.memories.causes(sim.villagers[0]).any(func(cause: Dictionary) -> bool: return cause.effect == Water.LACK_EFFECT), "people inside mind")
	far[0].water = 0.1
	check(not sim.water.seek(sim.villagers[0], 9.0), "nowhere to go")
	var well := Vector2i(52, 36)
	check(sim.water.homes_helped(well).size() == 3, "one well would help all three")
	check(sim.place_decor(Decor.WELL, well) and not far.any(func(home: Building) -> bool: return sim.water.is_short(home.id)), "a well for them all")
	check(not sim.water.seek(sim.villagers[0], 23.0), "not at night")
	check(sim.water.seek(sim.villagers[0], 9.0) and not sim.water.seek(sim.villagers[1], 9.0), "one from each home")
	var who := sim.villagers[0]
	check(_comes(sim, 900, func() -> bool: return who.task == Villager.Task.DRAW_WATER) and Vector2(who.cell()).distance_to(well) < 1.1, "beside the well")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.stock.capacity = town.stock.capacity
	copy.town.stock.load_data(town.stock.to_data())
	check(_comes(sim, 60, func() -> bool: return who.task == Villager.Task.BRING_WATER), "carries it home")
	check(_comes(sim, 600, func() -> bool: return who.task != Villager.Task.BRING_WATER) and far[0].water > 0.35, "the jar is fuller: %.2f" % far[0].water)
	while copy.ticks < sim.ticks:
		copy.tick()
	check(copy.town.buildings[far[0].id].water == far[0].water, "a saved town carries on the same way")
	far[0].water = 0.1
	check(sim.water.seek(sim.villagers[1], 9.0), "again")
	town.demolish(well)
	check(sim.villagers[1].task not in Water.TASKS and sim.water.is_short(far[0].id), "the well is gone")


## ลำธารเป็นของจริง อยู่ในเซฟ ปรับที่ดินทับแล้วหายไปทั้งสาย และคนตักน้ำได้
func test_brooks_belong_to_the_land() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	var brooks := sim.town.brooks
	check(brooks.all.size() > 3 and brooks.all.all(func(brook: Brooks.Brook) -> bool: return brook.covered.size() == brook.points.size()), "brooks: %d" % brooks.all.size())
	var banks := 0
	for brook in brooks.all:
		banks += int(Array(brook.points).any(func(point: Vector2) -> bool: return sim.water._spots.has(Vector2i(point.round()))))
	check(banks == brooks.all.size(), "people can reach every brook: %d" % banks)
	var many := brooks.all.size()
	brooks.lose_near([Vector2i(brooks.all[0].points[brooks.all[0].points.size() / 2].round())] as Array[Vector2i])
	check(brooks.all.size() < many, "digging there ends it")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.brooks.to_data() == brooks.to_data(), "and it stays gone")
	var old: Dictionary = sim.to_data()
	old.town.erase("brooks")
	check(Simulation.from_data(old).town.brooks.all.size() == many, "old towns find theirs again")
	var sea := Water._sea_of(sim.world)
	check(not sea.is_empty() and sea.keys().all(func(cell: Vector2i) -> bool: return sim.world.level_at(cell) == 0), "salt water is at sea level")
	check(sim.water._banks.values().all(func(at: Vector2) -> bool: return not sea.has(Vector2i(at))), "nobody drinks the sea")


func test_a_new_quarter_complains_once() -> void:
	var town := _quarter_town()
	town.paint_homes(Town.cells_in(Rect2i(22, 35, 16, 3)))
	_raise_homes(town)
	var sim := Simulation.new(Vector2i(64, 64), 3)
	sim.town = town
	for building: Building in town.buildings.values():
		if building.in_quarter:
			building.labor_left = 0.0
			building.on_road = false
	var told := Lacks.survey(sim).values().filter(func(found: Dictionary) -> bool: return found.kind == Lacks.Kind.NO_ROAD).size()
	check(told == 1, "one home speaks for the quarter: %d" % told)


## ทุกภาพที่หน้าจอเรียกใช้ต้องมีไฟล์จริง ภาพชุดเก่าถูกลบไปแล้ว
func test_every_picture_on_the_screen_exists() -> void:
	var pictures: Array = Kit.GOODS.values() + Kit.PLACES.values() + Kit.SKILLS.values() + NeedMark.PICTURES.values() + GoalPanel.PICTURES.values() + GoalPanel.ERA_PICTURES
	for group: Array in BuildBar.GROUPS:
		pictures.append("tile_" + group[1])
		for thing: Variant in group[2]:
			pictures.append("card_%s" % (BuildBar.TOOL_PICTURES[thing] if thing is int else thing))
	for i in BuildController.ROADS.size():
		pictures.append("card_road_%d" % i)
	for i in 5:
		pictures.append("mood_%d" % i)
	for i in 4:
		pictures.append("season_%d" % i)
	for name: String in pictures:
		check(ResourceLoader.exists("res://assets/ui/pictures/%s.png" % name), "picture %s" % name)
	for name: String in Announcer.EMBLEMS.values() + MessageLog.GLYPHS.values() + [&"hammer", &"sound", &"close"]:
		check(ResourceLoader.exists("res://assets/ui/glyphs/%s.png" % name), "glyph %s" % name)
	# ในโค้ดเรียกชื่อตรงๆ ด้วย
	var spoken := RegEx.create_from_string("(picture|tile|glyph)\\(&\"([a-z_0-9]+)\"")
	for folder: String in ["res://view", "res://view3d"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".gd"):
				for found in spoken.search_all(FileAccess.get_file_as_string(folder + "/" + file)):
					var name := found.get_string(2)
					check(ResourceLoader.exists("res://assets/ui/%s/%s.png" % ["glyphs" if found.get_string(1) == "glyph" else "pictures", name]), "%s asks for %s" % [file, name])


func test_the_top_bar_sorts_goods_into_groups() -> void:
	Kit.install()
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var build := BuildController.new()
	build.sim = sim
	var bar := StockBar.new()
	root.add_child(bar)
	bar.setup(sim, build)
	sim.town.stock.add(Goods.Kind.FISH, 20)
	sim.town.stock.add(Goods.Kind.PELT, 4)
	var foods := bar.kinds_of(StockBar.Group.FOOD)
	check(Goods.Kind.FISH in foods and Goods.Kind.PELT not in foods, "fish is food and pelts are not")
	check(bar.kinds_of(StockBar.Group.MATERIALS) == StockBar.MATERIALS, "wood and stone stay in sight")
	check(bar.kinds_of(StockBar.Group.OTHERS) == ([Goods.Kind.PELT] as Array[int]), "the rest only when the town has some")
	bar._refresh()
	check(bar._food.number.text == str(sim.town.stock.food()) and bar._others.number.text == "4", "each group shows one sum")
	check(bar.needed().is_empty(), "nothing is needed before a building is picked")
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.SCHOOL)
	bar._refresh()
	check(bar._materials[Goods.Kind.TOOLS].visible and bar._materials[Goods.Kind.TOOLS].rest.text == " / 6" and bar._materials[Goods.Kind.TOOLS].dot.color.a > 0.0, "a missing extra shows up beside wood and stone")
	bar.free()
	build.free()


func test_the_store_knows_what_came_and_went_each_day() -> void:
	var stock := Stockpile.new(200)
	var wood := Goods.Kind.WOOD
	stock.add(wood, 30)
	stock.spend({wood: 12})
	check(stock.made_a_day(wood) == 30 and stock.used_a_day(wood) == 12, "the first day counts so far")
	stock.start_day()
	stock.add(wood, 5)
	check(stock.made_a_day(wood) == 30 and stock.used_a_day(wood) == 12, "later days show the whole day before")
	var copy := Stockpile.new(200)
	copy.load_data(bytes_to_var(var_to_bytes(stock.to_data())))
	copy.start_day()
	check(copy.made_a_day(wood) == 5 and copy.used_a_day(wood) == 0, "and the count survives a save")


func test_the_store_window_shows_goods_and_what_to_do_with_them() -> void:
	Kit.install()
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var panel := TargetPanel.new()
	root.add_child(panel)
	panel.setup(sim)
	check(panel._rows.size() == Goods.Kind.size(), "every kind has a row")
	check(panel._rows[Goods.Kind.WOOD].visible and not panel._rows[Goods.Kind.PELT].visible, "but only what the town can get or has is shown")
	check((panel._rows[Goods.Kind.WOOD].get_child(1).get_child(0) as Label).text.begins_with("%d / %d" % [sim.town.stock.amount(Goods.Kind.WOOD), sim.town.stock.capacity]), "have and room")
	panel._sell.button_pressed = true
	check(sim.trade.auto_sell, "the switch sells what is spare")
	panel.free()


func test_the_goal_badge_says_what_is_left() -> void:
	Kit.install()
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var panel := GoalPanel.new()
	root.add_child(panel)
	panel.setup(sim)
	check(panel._name.text == "%s → %s" % [Eras.NAMES[0], Eras.NAMES[1]] and not panel._sheet.visible, "it starts as a small badge")
	panel._badge.pressed.emit()
	check(panel._sheet.visible and panel._rows.get_child_count() == sim.eras.goals().size(), "a press opens one line for each goal")
	var asked: Array[StringName] = []
	panel.help_wanted.connect(func(id: StringName) -> void: asked.append(id))
	for row in panel._rows.get_children():
		var help: Button = row.get_child(0).get_child(2)
		if help.visible:
			help.pressed.emit()
	check(&"tavern" in asked and &"homes" in asked and &"coins" not in asked, "goals with a tool offer to pick it")
	panel.free()


func test_news_keeps_three_days_and_joins_alike() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var day := roundi(Simulation.DAY_SECONDS / Simulation.STEP)
	sim.news.add(10, "ก ออกสำรวจ", 0, Vector2i(3, 4), "scouts", "ออกสำรวจ %d ชุด")
	sim.news.add(20, "ข ออกสำรวจ", 0, Vector2i(3, 4), "scouts", "ออกสำรวจ %d ชุด")
	check(sim.news.entries.size() == 1 and sim.news.entries[0].text == "ออกสำรวจ 2 ชุด" and sim.news.unread == 1, "alike news share a line")
	sim.news.add(day, "ค ออกสำรวจ", 0, Town.NOWHERE, "scouts", "ออกสำรวจ %d ชุด")
	check(sim.news.entries.size() == 2, "but not a day later")
	sim.ticks = day
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(again.news.entries == sim.news.entries and again.news.unread == 2, "kept in the save")
	sim.news.add(day * 5, "ใหม่")
	check(sim.news.entries.size() == 1, "old news is dropped")
	var old := sim.to_data()
	old.erase("news")
	check(Simulation.from_data(old).news.entries.is_empty(), "old saves load")


func test_time_waits_while_the_player_reads() -> void:
	var sim := _travel_town(4)
	var story := {"kind": Stories.Kind.OLD_MAP, "place": 0, "people": [] as Array[int], "goods": 0, "amount": 0, "coins": 35, "skill": 0, "time_left": 50.0}
	sim.stories.pending = story
	sim.stories.tick(0, 1.0)
	check(is_equal_approx(story.time_left, 49.0), "as before when off")
	sim.attention.enabled = true
	sim.stories.tick(0, 1.0)
	check(story.time_left > 48.0 and story.time_left < 49.0, "a longer wait in the game")
	var left: float = story.time_left
	sim.attention.set_pace(Attention.Topic.STORY, Attention.READING)
	sim.stories.tick(0, 100.0)
	check(story.time_left == left, "stands still while read")
	for on: bool in [true, false]:
		var town := _travel_town(4)
		town.attention.enabled = true
		town.counsel.enabled = true
		town.initiatives.auto_act = on
		var card := {"kind": Counsel.Kind.URGENT, "topic": "herbs", "target": BuildingTypes.HERBALIST, "cell": Town.NOWHERE, "time_left": 0.0}
		town.counsel.cards.append(card)
		var answers: Array[int] = []
		town.counsel.settled.connect(func(_card: Dictionary, choice: Counsel.Choice, _by_self: bool) -> void: answers.append(choice))
		town.counsel.tick(1, 1.0)
		check(answers.size() == 1 and (answers[0] != Counsel.Choice.NO or card.has("has_no_room")) == on, "the elder acts alone only when allowed: %s" % on)


func test_the_dock_opens_one_sheet_at_a_time() -> void:
	Kit.install()
	var sim := _travel_town(4)
	var room := Control.new()
	room.size = Vector2(1280, 720)
	root.add_child(room)
	var dock := NoticeDock.new()
	room.add_child(dock)
	dock.setup(sim)
	var panels: Array[Control] = []
	for id: StringName in [&"story", &"guest"]:
		var panel := PanelContainer.new()
		panels.append(panel)
		var sheet := NoticeSheet.new()
		room.add_child(sheet)
		sheet.setup(id, [panel] as Array[Control], String(id))
		dock.add(sheet, func() -> Dictionary: return {"picture": Kit.glyph(&"star"), "color": Kit.LINE_RED, "line": id, "left": 0.5, "key": id}, [Attention.Topic.STORY if id == &"story" else Attention.Topic.GUEST] as Array[Attention.Topic])
	panels[1].hide()
	dock.refresh()
	check(dock._topics[&"story"].circle.visible and not dock._topics[&"guest"].circle.visible, "no circle without news")
	panels[1].show()
	dock.refresh()
	check(dock._lines.size() == 1 and dock._lines[0].id == &"guest", "only what is new gets a line")
	dock.open(&"story")
	check(sim.attention.pace(Attention.Topic.STORY) == Attention.READING, "time stops while reading")
	dock.open(&"guest")
	check(dock._topics[&"story"].sheet.state == NoticeSheet.State.CLOSED and dock._topics[&"guest"].sheet.visible, "one sheet at a time")
	dock._topics[&"guest"].sheet.shrink()
	dock.open(&"story")
	check(dock._topics[&"guest"].sheet.strip.visible and dock._topics[&"story"].sheet.visible, "a small strip stays")
	check(sim.attention.pace(Attention.Topic.GUEST) == Attention.ASIDE, "at half the pace")
	panels[0].hide()
	dock.refresh()
	check(not dock._topics[&"story"].sheet.visible, "an answered sheet closes")
	check(dock.close_open() == false and dock._topics[&"guest"].sheet.strip.visible, "pinned ones stay on a click outside")
	room.free()


func test_every_building_can_be_picked_from_the_bar() -> void:
	var offered: Array = []
	for group: Array in BuildBar.GROUPS:
		offered.append_array(group[2])
	for type in BuildingTypes.NAMES:
		check(type in offered or type in [BuildingTypes.TOWN_HALL, BuildingTypes.COTTAGE], "%s is on the bar" % type)
	for kind in Decor.NAMES:
		check(kind in offered or kind == Decor.RUIN, "%s is on the bar" % kind)
	check(BuildBar.ROAD_NAMES.size() == BuildController.ROADS.size(), "every road has a name")


func _newcomer(sim: Simulation, cell: Vector2i) -> Villager:
	var who := sim._add_villager("ทดสอบ", {} as Dictionary[int, int], [] as Array[int], cell)
	who.traits.clear()
	return who


## คนที่คนอื่นสนิทด้วยมากที่สุดเป็นหัวหน้า เปลี่ยนตัวได้ จากไปแล้วเลือกใหม่
func test_the_village_picks_its_elder() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	for i in 100:
		sim.elder.tick(i)
	check(sim.elder.head() == null, "off until the game turns it on")
	sim.elder.enabled = true
	var loved := sim.villagers[2]
	for who in sim.villagers:
		if who != loved:
			sim.bonds.bring_closer(who, loved, 0.8)
	sim.elder.tick(0)
	check(sim.elder.head() == null, "strangers wait a night")
	sim.ticks = Raids.tick_of(2, 9.0)
	sim.elder.tick(0)
	check(sim.elder.head() == loved, "the best loved leads")
	check(sim.elder.name_head(sim.villagers[0]) and sim.elder.is_head(sim.villagers[0]) and not sim.elder.name_head(sim.villagers[0]), "the player may name another")
	var again := Simulation.from_data(sim.to_data())
	check(again.elder.head_id == sim.villagers[0].id and again.elder.is_named, "saved with the town")
	sim.villagers.remove_at(0)
	sim.elder.tick(0)
	check(sim.elder.head() == loved, "a new one when the old is gone")


## ฝูงในหมอก: มีคนเห็น วิ่งกลับมาบอก แล้วเมืองจึงรู้และแผนที่ตรงนั้นเปิด
func test_news_of_a_pack_comes_on_foot() -> void:
	var sim := Simulation.new(Vector2i(96, 96), 5)
	sim.fog.set_enabled(true)
	sim.lookouts.enabled = true
	sim.elder.enabled = true
	sim.packs.tick(0)
	var pack := Pack.new()
	pack.id = 77
	pack.count = 3
	pack.spot = sim.pathfinder.nearest_walkable(sim.world.heart + Vector2i(22, 0))[0]
	pack.came = sim.ticks
	sim.raids.next_tick = Raids.tick_of(3, 12.0)
	sim.packs.packs.append(pack)
	check(sim.fog.is_hidden(pack.spot), "the pack hides in the fog")
	var heard: Array[Villager] = []
	sim.lookouts.reported.connect(func(_pack: Pack, who: Villager) -> void: heard.append(who))
	var witness: Villager = null
	var tracker: Array[Villager] = []
	sim.lookouts.followed.connect(func(who: Villager) -> void: tracker.append(who))
	for i in 4800:
		sim.tick()
		if witness == null:
			for who in sim.villagers:
				if who.task == Villager.Task.REPORT:
					witness = who
					check(not pack.seen and sim.fog.is_hidden(pack.spot), "nobody at home knows yet")
		if pack.seen:
			break
	check(witness != null and heard == [witness], "the one who saw it tells it")
	check(tracker.is_empty() or tracker[0] == witness, "whoever followed the tracks came back")
	check(pack.seen and pack.witness == witness.id and not sim.fog.is_hidden(pack.spot), "the map opens where the pack is")
	check(sim.expeditions.check_hunt(pack, [witness] as Array[Villager]) != Expeditions.SendError.GONE, "now it can be hunted")


## ผู้บุกรุกในหมอกยังไม่มีใครรู้ โผล่พ้นหมอกแล้วจึงเตือน
func test_no_alarm_for_foes_in_the_fog() -> void:
	var sim := Simulation.new(Vector2i(96, 96), 5)
	sim.fog.set_enabled(true)
	var seen: Array[Vector2i] = []
	sim.raids.sighted.connect(func(_kind: Foe.Kind, _count: int, from: Vector2i) -> void: seen.append(from))
	check(sim.raids.send(Foe.Kind.WOLF, 3), "wolves come")
	sim.raids.tick(1, Simulation.STEP)
	check(seen.is_empty(), "too far to see")
	for i in 600:
		sim.tick()
		if not seen.is_empty():
			break
	check(seen.size() == 1 and not sim.fog.is_hidden(seen[0]), "the alarm rings where one steps out")
	check(Simulation.from_data(sim.to_data()).raids.is_sighted, "and only once, even after loading")
	var open := Simulation.new(Vector2i(64, 64), 3)
	var at_once: Array[int] = []
	open.raids.sighted.connect(func(_kind: Foe.Kind, count: int, _from: Vector2i) -> void: at_once.append(count))
	open.raids.send(Foe.Kind.WOLF, 2)
	open.raids.tick(1, Simulation.STEP)
	check(at_once == [2], "without fog the town knows at once")


## เดินผ่านหมอกแล้วกลับมา ทางนั้นเปิด ไม่กลับก็ไม่เปิด
func test_walking_opens_the_fog() -> void:
	var sim := Simulation.new(Vector2i(96, 96), 5)
	sim.fog.set_enabled(true)
	sim.fog.opens_by_walking = true
	var who := sim.villagers[0]
	sim.villagers.assign([who])
	var out := sim.world.heart + Vector2i(17, 0)
	check(sim.fog.is_hidden(out), "out there is fog")
	who.position = out
	sim.fog.tick(FogOfWar.CHECK_TICKS, Simulation.STEP)
	sim.fog.tick(FogOfWar.WALK_TICKS, Simulation.STEP)
	check(sim.fog.is_hidden(out), "nothing is known until they come back")
	var again := Simulation.from_data(sim.to_data())
	again.fog.opens_by_walking = true
	for town: Simulation in [sim, again]:
		town.villagers[0].position = town.world.heart + Vector2i(2, 2)
		town.fog.tick(FogOfWar.WALK_TICKS, Simulation.STEP)
		check(not town.fog.is_hidden(out) and not town.fog.is_hidden(out + Vector2i(2, 0)), "back home the way opens")
	var told: Array[int] = []
	sim.fog.paths_told.connect(func(cells: int) -> void: told.append(cells))
	sim.fog._opened_today = FogOfWar.WORTH_TELLING
	sim.fog.start_day()
	sim.fog.start_day()
	check(told.size() == 1, "told once a day")
	who.position = sim.world.heart + Vector2i(30, 0)
	sim.fog.tick(FogOfWar.CHECK_TICKS, Simulation.STEP)
	who.position = sim.world.heart + Vector2i(2, 2)
	sim.fog.tick(FogOfWar.WALK_TICKS, Simulation.STEP)
	check(sim.fog.is_hidden(sim.world.heart + Vector2i(30, 0)), "far lands still need scouts")


func _empty_store(sim: Simulation) -> void:
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.spend({kind: sim.town.stock.amount(kind)})


## เมืองที่มีหัวหน้าหมู่บ้านและพ่อค้าจอดรออยู่ ไม้ล้นคลังและไม่มีผ้า
func _town_with_trader() -> Simulation:
	var sim := _village()
	sim.elder.enabled = true
	sim.counsel.enabled = true
	sim.elder.name_head(sim.villagers[0])
	_empty_store(sim)
	sim.town.stock.capacity = 300
	sim.town.stock.add(Goods.Kind.WOOD, 300)
	sim.trade.coins = 200
	sim.trade.come(Region.Place.SALT_BAY)
	sim.trade.deals.assign([{"kind": Goods.Kind.WOOD, "is_sale": true, "lots": 3, "price": 8}, {"kind": Goods.Kind.CLOTH, "is_sale": false, "lots": 2, "price": 40}])
	return sim


## พ่อค้ามาถึงแล้วคุยกับหัวหน้าก่อน หัวหน้าเอาเสียงของบ้านส่วนใหญ่มาเสนอ
func test_the_elder_speaks_with_the_merchant() -> void:
	var sim := _town_with_trader()
	var met: Array[Villager] = []
	sim.counsel.met.connect(func(who: Villager) -> void: met.append(who))
	var stay := 0.0
	for i in 3000:
		sim.tick()
		if sim.counsel.is_talking():
			stay = sim.trade.time_left
			check(sim.counsel.top().is_empty(), "no card before the talk ends")
		if not sim.counsel.top().is_empty():
			break
	var card := sim.counsel.top()
	check(met == [sim.villagers[0]], "the elder walked up to the merchant")
	check(stay == Trade.STAY_SECONDS and card.get("kind", -1) == Counsel.Kind.TRADE, "the merchant's clock waits for the talk")
	check(card.lines.size() == 2 and card.lines.any(func(line: Dictionary) -> bool: return line.kind == Goods.Kind.WOOD and line.is_sale), "sell the wood we have too much of, buy the cloth we lack")
	for line: Dictionary in card.lines:
		check(line.votes * 2 > card.homes and line.reason != "", "each line has most homes behind it and a reason")
	var again := Simulation.from_data(sim.to_data())
	check(again.counsel.top().hash() == card.hash(), "the card is saved")
	var wood := sim.town.stock.amount(Goods.Kind.WOOD)
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(sim.town.stock.amount(Goods.Kind.WOOD) == wood - 30 and sim.town.stock.amount(Goods.Kind.CLOTH) == 20 and sim.trade.coins == 200 + 24 - 80, "done as proposed")
	check(sim.counsel.top().is_empty() and not sim.counsel.is_market_open, "and the card is gone")
	again.counsel.answer(again.counsel.top(), Counsel.Choice.NO)
	check(again.trade.state == Trade.State.LEAVING, "no deal sends the merchant home")


func test_the_elder_does_not_sell_what_we_need() -> void:
	var sim := _town_with_trader()
	sim.town.stock.spend({Goods.Kind.WOOD: sim.town.stock.amount(Goods.Kind.WOOD) - 20})
	check(sim.counsel.spare(Goods.Kind.WOOD) == 0, "keep wood for the fires")
	sim.town.stock.add(Goods.Kind.CROPS, 40)
	check(sim.counsel.food_days() < Counsel.FOOD_DAYS and sim.counsel.spare(Goods.Kind.CROPS) == 0, "keep food for three days")
	sim.trade.deals.assign([{"kind": Goods.Kind.WOOD, "is_sale": true, "lots": 3, "price": 8}, {"kind": Goods.Kind.ORE, "is_sale": false, "lots": 2, "price": 5}])
	check(sim.counsel._pick_lines(200).is_empty(), "nothing to sell and no use for ore")
	sim.counsel.is_trusted = true
	sim.trade.coins = 500
	sim.trade.deals.assign([{"kind": Goods.Kind.CLOTH, "is_sale": false, "lots": 5, "price": 40}])
	sim.trade.state = Trade.State.STAYING
	sim.counsel.limit = 100
	sim.counsel._advise()
	check(sim.counsel.top().is_empty() and sim.trade.coins == 420, "trusted, but never above the limit")
	sim.trade.ordered = Goods.Kind.TOOLS
	sim.trade._fill_cart()
	check(sim.trade.ordered == -1 and sim.trade.deals.any(func(deal: Dictionary) -> bool: return deal.kind == Goods.Kind.TOOLS and not deal.is_sale), "the next cart brings what was asked for")


## คนเจ็บแต่ไม่มีหมอ หัวหน้าขอสร้างทันที ของไม่พอไปหามาก่อน
func test_urgent_care_is_built_at_once() -> void:
	var sim := _village()
	sim.elder.enabled = true
	sim.counsel.enabled = true
	sim.elder.name_head(sim.villagers[0])
	sim.villagers[1].health = 0.4
	sim.town.stock.spend({Goods.Kind.STONE: sim.town.stock.amount(Goods.Kind.STONE)})
	sim.counsel.tick(0, Simulation.STEP)
	var card := sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.URGENT and card.target == BuildingTypes.HERBALIST and sim.villagers[1].name in card.what, "someone is hurt and nobody can help")
	check(not sim.counsel.can_do(card), "no stone yet")
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(sim.counsel.top().is_empty() and sim.town.sites().is_empty() and sim.town.stock.wants(Goods.Kind.STONE), "the town gathers first")
	sim.town.stock.add(Goods.Kind.STONE, 60)
	sim.town.stock.add(Goods.Kind.WOOD, 100)
	sim.counsel.tick(0, Simulation.STEP)
	check(sim.town.sites().size() == 1 and sim.town.sites()[0].type == BuildingTypes.HERBALIST and sim.town.sites()[0].is_urgent, "then builds without asking again")
	check(Simulation.from_data(sim.to_data()).town.sites()[0].is_urgent, "still urgent after loading")
	sim.counsel.tick(0, Simulation.STEP)
	check(sim.counsel.top().is_empty(), "asked once")
	var late := _village()
	late.counsel.enabled = true
	late.elder.enabled = true
	late.villagers[1].health = 0.4
	late.counsel.tick(0, Simulation.STEP)
	late.counsel.answer(late.counsel.top(), Counsel.Choice.NO)
	late.counsel.tick(0, Simulation.STEP)
	check(late.counsel.top().is_empty(), "a no is a no for a while")


func test_the_elder_brings_what_homes_wish_for() -> void:
	var sim := _village()
	sim.elder.enabled = true
	sim.counsel.enabled = true
	sim.elder.name_head(sim.villagers[0])
	sim.ticks = Raids.tick_of(3, 11.0)
	sim.town.stock.spend({Goods.Kind.CLOTH: sim.town.stock.amount(Goods.Kind.CLOTH)})
	sim.counsel.tick(0, Simulation.STEP)
	var card := sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.WISH and card.goods == Goods.Kind.CLOTH and card.votes * 2 > card.homes, "most homes want cloth")
	sim.initiatives.enabled = true
	sim.initiatives.pending = {"kind": Initiatives.Kind.DECOR, "time_left": 10.0}
	sim.initiatives.tick(0, 5.0)
	check(sim.initiatives.pending.time_left == 10.0, "other asks wait their turn")
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(sim.trade.ordered == Goods.Kind.CLOTH, "nobody weaves here, so the next merchant brings it")
	sim.counsel.tick(0, Simulation.STEP)
	check(sim.counsel.top().is_empty(), "one wish a day")


## ล้มสัตว์ร้ายได้หนังขนกับเงิน ช่างตัดเสื้อเอาไปทำเสื้อขน เกราะ +1
func test_beasts_leave_pelts_for_coats() -> void:
	var sim := _village()
	_empty_store(sim)
	sim.fitness.enabled = true
	var coins := sim.trade.coins
	check(sim.raids.send(Foe.Kind.WOLF, 4), "wolves come")
	for enemy: Foe in sim.raids.foes.duplicate():
		sim.raids.hurt(enemy, 99.0)
	check(sim.town.stock.amount(Goods.Kind.PELT) == 0 and sim.trade.coins == coins, "off by default")
	sim.spoils.enabled = true
	sim.raids.send(Foe.Kind.WOLF, 4)
	var got: Array = []
	sim.spoils.gathered.connect(func(money: int, loot: Dictionary) -> void: got.append([money, loot]))
	for enemy: Foe in sim.raids.foes.duplicate():
		sim.raids.hurt(enemy, 99.0)
	check(got.size() == 1 and sim.town.stock.amount(Goods.Kind.PELT) == 8 and sim.trade.coins == coins + 12, "two pelts and three coins each: %s" % [got])
	check(not sim.town.can_get(Goods.Kind.PELT) and sim.counsel.spare(Goods.Kind.PELT) == 8, "nobody gathers pelts, and without a tailor they are for sale")
	for kind: Foe.Kind in Foe.Kind.values():
		check(not Packs.loot_of(kind, 1).has(Goods.Kind.WOOD) and not Packs.loot_of(kind, 1).has(Goods.Kind.STONE), "never plain wood or stone")
	var who := sim.villagers[0]
	who.traits.assign([Traits.Kind.BRAVE])
	var before := Fitness.resist_of(who)
	who.purse = 60
	var shop := Building.new()
	shop.type = BuildingTypes.TAILOR
	shop.ready = 3.0
	check(sim.fitness.wants_coat(who) and sim.shops.cost_for(who, BuildingTypes.TAILOR) > sim.shops.price_of(BuildingTypes.TAILOR), "a coat costs more than a shirt")
	sim.shops._buy(who, shop)
	check(who.has_coat and sim.town.stock.amount(Goods.Kind.PELT) == 8 - Fitness.COAT_PELTS and Fitness.armor_of(who) == who.gear + 1 and Fitness.resist_of(who) < before, "warm and one armor better")
	check(not sim.fitness.wants_coat(who), "one is enough")
	check(Simulation.from_data(sim.to_data()).villagers[0].has_coat, "saved")


## สู้เสียงดังนานๆ พวกที่อยู่ใกล้ตามมาอีกกลุ่ม เตือนก่อน มาครั้งเดียว และไม่ซ้ำเติมตอนแพ้
func test_a_loud_fight_draws_more_foes() -> void:
	var sim := _village()
	sim.clamor.enabled = true
	sim.ticks = Raids.tick_of(6, 12.0)
	var stirred: Array = []
	var drawn: Array = []
	sim.clamor.stirred.connect(func(kind: Foe.Kind, _trip: Trip) -> void: stirred.append(kind))
	sim.clamor.drawn.connect(func(kind: Foe.Kind, count: int, _trip: Trip) -> void: drawn.append([kind, count]))
	var people := sim.villagers.duplicate()
	while sim.villagers.size() < 40:
		_newcomer(sim, people[0].cell())
	sim.raids.send(Foe.Kind.WOLF, 6)
	sim.clamor._hear(0, Clamor.WARN - 1.0)
	check(stirred.is_empty(), "a short fight wakes nobody")
	sim.clamor._hear(0, 50.0)
	check(stirred.size() == 1 and stirred[0] != Foe.Kind.WOLF and drawn.is_empty(), "a warning first: %s" % [stirred])
	sim.clamor.tick(Clamor.LEAD - 1.0)
	check(drawn.is_empty() and Simulation.from_data(sim.to_data()).clamor.is_stirred(0), "time to finish")
	sim.clamor.tick(2.0)
	check(drawn == [[stirred[0], 2]] and sim.raids.foes.size() == 8, "a smaller second party: %s" % [drawn])
	sim.clamor._hear(0, 100.0)
	sim.clamor.tick(20.0)
	check(drawn.size() == 1 and sim.clamor.next_day == sim.day() + Clamor.REST_DAYS, "once")
	sim.raids.foes.clear()
	sim.clamor._fights.clear()
	sim.clamor.next_day = 0
	sim.raids.send(Foe.Kind.WOLF, 6)
	sim.clamor._hear(0, 100.0)
	for who in sim.villagers:
		who.health = 0.4
	sim.clamor.tick(20.0)
	check(drawn.size() == 1, "never when we are already losing")


func test_a_loud_hunt_is_joined_by_the_pack() -> void:
	var sim := _village()
	sim.clamor.enabled = true
	sim.ticks = Raids.tick_of(6, 12.0)
	var trip := Trip.new()
	trip.id = 7
	trip.kind = Trip.Kind.HUNT
	trip.members.assign(sim.villagers.slice(0, 5))
	for who in trip.members:
		who.gear = 3
		who.strength = 10.0
	trip.state = Trip.State.FIGHTING
	sim.expeditions.trips.append(trip)
	sim.expeditions.skirmish.begin(trip, Foe.Kind.WOLF, 5)
	sim.clamor._hear(7, 100.0)
	sim.clamor.tick(10.0)
	check(trip.foe_count == 7 and trip.foes.size() == 7 and trip.foe_ids == [0, 1, 2, 3, 4, 5, 6], "two more of the same kind: %s" % [trip.foe_ids])
	for who in trip.members:
		who.health = 0.35
	sim.clamor.next_day = 0
	sim.clamor._fights.clear()
	sim.clamor._hear(7, 100.0)
	sim.clamor.tick(10.0)
	check(trip.foe_count == 7, "not against the weak")


## ติดประกาศแล้วคนเดินมาลงชื่อที่กระดานเอง ครบแล้วออกเดินทาง จ่ายมัดจำก่อน ที่เหลือจ่ายตอนกลับ
func test_people_sign_up_at_the_board() -> void:
	var sim := _travel_town(20)
	sim.postings.enabled = true
	sim.trade.coins = 500
	sim.ticks = Raids.tick_of(5, 8.0)
	sim.raids.peaceful = false
	sim.raids.next_tick = Raids.tick_of(7, 12.0)
	var pack := Pack.new()
	pack.id = 77
	pack.kind = Foe.Kind.WOLF
	pack.count = 2
	pack.came = sim.ticks
	pack.spot = sim.pathfinder.nearest_walkable(sim.villagers[0].cell(), 60)[-1]
	pack.seen = true
	sim.packs.packs.append(pack)
	var plan := sim.postings.plan(Postings.Kind.HUNT, pack.id)
	check(plan.want >= 1 and plan.pay >= 2 and plan.odds > 0.0 and plan.team.size() > 0, "the elder suggests: %s" % [[plan.want, plan.pay, plan.odds]])
	var asked: Array[Villager] = []
	sim.postings.signed.connect(func(_p: Dictionary, who: Villager, why: String) -> void:
		asked.append(who)
		check(why != "", "everyone has a reason"))
	var gone: Array[Array] = [[]]
	sim.postings.left.connect(func(_p: Dictionary, people: Array[Villager]) -> void: gone[0] = people)
	var posting := sim.postings.post(Postings.Kind.HUNT, pack.id, 5, 12)
	check(sim.postings.post(Postings.Kind.HUNT, pack.id, 5, 12).is_empty(), "one sheet per matter")
	var walked := false
	var was := sim.trade.coins
	for i in 2400:
		sim.tick()
		walked = walked or sim.villagers.any(func(who: Villager) -> bool: return who.task == Villager.Task.SIGN_UP)
		if gone[0]:
			break
	check(walked, "they walk to the board")
	check(asked.size() >= 1, "somebody signs")
	check(not gone[0].is_empty() and sim.expeditions.hunters_of(pack) != null, "and they set out: %s %s" % [posting.signed.size(), posting.held])
	check(sim.trade.coins < was, "a deposit is paid")
	check(sim.postings.open.is_empty(), "the sheet comes down")


## ค่าจ้างต่ำไปไม่มีใครมา ระบบบอกค่าจ้างที่จะมีคนมา เพิ่มแล้วมีคนมาจริง
func test_a_poor_offer_is_answered_with_silence() -> void:
	var sim := _village()
	sim.postings.enabled = true
	sim.trade.coins = 500
	sim.ticks = Raids.tick_of(5, 8.0)
	for i in 8:
		var who := _newcomer(sim, Vector2i(30, 30))
		who.traits.assign([Traits.Kind.GREEDY])
	for who in sim.villagers:
		who.traits.assign([Traits.Kind.GREEDY])
		who.dream = Minds.Dream.RICH
		who.mood = 0.7
	var said: Array[int] = []
	sim.postings.quiet.connect(func(_p: Dictionary, pay: int) -> void: said.append(pay))
	var posting := sim.postings.post(Postings.Kind.LAIR, Region.Place.WOLF_GORGE, 3, 1)
	for i in 900:
		sim.ticks += 1
		sim.postings.tick(sim.ticks)
	check(posting.signed.is_empty() and said.size() == 1 and said[0] > 1, "nobody comes, once told what would do: %s" % [said])
	sim.postings.raise_pay(posting)
	check(posting.pay >= said[0] and not sim.postings.interested(posting).is_empty(), "the raise brings somebody")


## สู้ต้องรอจนได้เปรียบ เจ้าเมืองสั่งไปเลยได้ และเหลือคนเฝ้าบ้านเสมอ
func test_a_weak_party_waits_for_more() -> void:
	var sim := _village()
	sim.postings.enabled = true
	sim.trade.coins = 500
	for i in 6:
		_newcomer(sim, Vector2i(30, 30))
	sim.ticks = Raids.tick_of(5, 10.0)
	var posting := sim.postings.post(Postings.Kind.LAIR, Region.Place.WOLF_GORGE, 1, 20)
	posting.signed = [sim.villagers[0].id]
	sim.villagers[0].strength = 1.0
	sim.postings._check_leaving(posting, sim.ticks, 10.0)
	check(posting in sim.postings.open and posting.held != "", "one weak man does not go: %.2f" % sim.postings.odds_of(posting))
	sim.postings.go_now(posting)
	check(posting not in sim.postings.open and sim.expeditions.trips.size() == 1, "unless told to: %s" % posting.held)
	check(sim.postings.room_left() <= sim.villagers.size() - Expeditions.KEEP_HOME, "some stay home")
	# เก็บและเปิดใหม่ได้
	sim.postings.post(Postings.Kind.SCOUT, 2, 2, 8)
	var again := Simulation.from_data(sim.to_data())
	check(again.postings.open.size() == 1 and again.postings.open[0].target == 2 and again.postings._owed.size() == 1, "kept in the save")


## ตามหาคนหาย: เพื่อนและคนบ้านเดียวกันมาก่อน ไม่คิดเงิน
func test_friends_go_for_the_lost_for_free() -> void:
	var sim := _village()
	sim.postings.enabled = true
	for i in 6:
		_newcomer(sim, Vector2i(30, 30))
	var gone := sim.villagers[0]
	var friend := sim.villagers[3]
	sim.villagers.erase(gone)
	sim.bonds.bring_closer(gone, friend, 0.6)
	sim.fog.missions.append({"id": 9, "lost": true, "told": true, "dir_idx": 0, "people": [gone] as Array[Villager], "member_ids": [gone.id], "member_names": [gone.name],
		"elapsed": 1.0, "duration": 10.0, "lost_tick": sim.ticks, "route": [] as Array[Vector2i]})
	var posting := sim.postings.post(Postings.Kind.SEARCH, 9, 2, 0)
	var first := sim.postings.interested(posting)
	check(first.any(func(item: Dictionary) -> bool: return item.who == friend and item.least == 0), "the friend asks nothing")
	check(first.all(func(item: Dictionary) -> bool: return item.least == 0), "without pay only those who care come")


## หัวหน้ามาบอกเรื่องฝูงหลังมีคนรายงาน ตอบรับแล้วเป็นประกาศล่า และเสนอคาราวานจากของเหลือใช้
func test_the_elder_advises_on_fights_and_caravans() -> void:
	var sim := _travel_town(24)
	sim.elder.enabled = true
	sim.counsel.enabled = true
	sim.postings.enabled = true
	sim.trade.coins = 300
	sim.ticks = Raids.tick_of(6, 10.0)
	sim.raids.peaceful = false
	sim.raids.next_tick = Raids.tick_of(8, 12.0)
	var pack := Pack.new()
	pack.id = 77
	pack.kind = Foe.Kind.WOLF
	pack.count = 2
	pack.came = sim.ticks
	pack.spot = sim.pathfinder.nearest_walkable(sim.villagers[0].cell(), 60)[-1]
	sim.packs.packs.append(pack)
	sim.counsel._look_for_packs()
	check(sim.counsel.cards.is_empty(), "nobody has reported it yet")
	pack.seen = true
	sim.counsel._look_for_packs()
	var card := sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.FIGHT and card.want >= 1 and card.pay >= 2, "the elder brings it: %s" % [card])
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(not sim.postings.about(Postings.Kind.HUNT, 77).is_empty(), "a sheet for hunters")
	sim.counsel._look_for_packs()
	check(sim.counsel.cards.is_empty(), "asked once")
	sim.counsel._suggest_caravan(5)
	card = sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.CARAVAN and card.worth >= Counsel.CARAVAN_WORTH and Postings.weight_of(card.cargo) <= Counsel.CARAVAN_LOAD, "a caravan from the surplus: %s" % [card])
	if card:
		sim.counsel.answer(card, Counsel.Choice.YES)
		check(sim.postings.about(Postings.Kind.CARAVAN, card.target).cargo == card.cargo, "with the goods it named")


## ดวล: คนที่ก้าวออกมาเองคือคนเก่งที่ไม่กลัว ตีระฆัง: คนขี้กลัวไม่ถูกเรียก
func test_the_brave_step_forward() -> void:
	var sim := _travel_town(20)
	sim.villagers[0].traits.assign([Traits.Kind.TIMID])
	check(sim.duels.volunteer() == null or Heroes.is_hero(sim.duels.volunteer()) or Traits.Kind.TIMID not in sim.duels.volunteer().traits, "the volunteer is not afraid")
	check(sim.postings.ring_bell().is_empty(), "no foe no bell")
	var foe := Foe.new()
	foe.kind = Foe.Kind.WOLF
	foe.spotted = true
	sim.raids.foes.append(foe)
	var called := sim.postings.ring_bell()
	check(not called.is_empty() and sim.villagers[0] not in called and sim.battle.called.has(called[0].id), "the brave run: %d" % called.size())


## รับคนเองแล้วต้องบอกว่าใครเข้ามา นิสัยกับความถนัดอ่านได้ และจำไว้จนกว่าจะเปิดดู
func test_newcomers_wait_to_be_met() -> void:
	var sim := _village()
	var panel := ApplicantPanel.new()
	panel.setup(sim)
	panel._process(0.1)
	check(not panel.visible, "nothing to show")
	sim.migration.applicant = sim.migration._create_applicant(sim.villagers)
	panel._process(0.1)
	check(panel._ask.visible and panel._ask.tooltip_text.contains(Traits.hint(sim.migration.applicant.traits)), "who asks to come")
	sim.accept_applicant()
	panel._process(0.1)
	check(not panel._ask.visible and panel._news.visible and sim.migration.newcomers == [sim.villagers[-1].id], "one to meet")
	var again := Simulation.from_data(sim.to_data())
	check(again.migration.newcomers == sim.migration.newcomers, "kept in the save")
	panel._open.button_pressed = true
	panel._process(0.1)
	check(panel._list.get_child_count() == 2, "a row for each and the switch")
	panel._open.button_pressed = false
	panel._process(0.1)
	check(sim.migration.newcomers.is_empty() and not panel.visible, "all met")
	panel.free()


## ข้อเสนอของชาวบ้านเห็นตัวแบบในที่จริง ย้ายและหมุนก่อนตอบได้ เวลาหยุดรอ
func test_proposal_moves_before_the_answer() -> void:
	var sim := _travel_town(4)
	var plans := sim.initiatives
	plans.enabled = true
	plans.auto_act = true
	for kind: int in BuildingTypes.cost_of(BuildingTypes.STOREHOUSE):
		sim.town.stock.add(kind, 60)
	var spot := plans.spot_for(BuildingTypes.STOREHOUSE)
	check(spot != Town.NOWHERE, "somewhere to build")
	var item := {"kind": Initiatives.Kind.BUILDING, "who": sim.villagers[0].id, "who_name": "ก", "title": "คลัง", "reason": "", "cell": spot, "path": [], "way": 0,
		"target": BuildingTypes.STOREHOUSE, "cost": {}, "is_near_existing": false, "time_left": Initiatives.PATIENCE}
	plans.pending = item
	check(plans.plan_of(item).origin == spot and plans.problem_of(item) == Town.BuildError.OK, "the shown one is the real one")
	check(InitiativePanel.size_of(sim, item).contains("ช่อง"), "says its size")
	plans.is_held = true
	plans.tick(0, 100.0)
	check(plans.pending == item and item.time_left == Initiatives.PATIENCE, "waits while looking")
	var at := Vector2.INF
	for cell in Town.cells_in(Rect2i(spot, Vector2i.ONE).grow(12)):
		if at == Vector2.INF and cell != spot and plans.problem_of(item.merged({"at": Vector2(cell) + Vector2(0.3, 0.2), "yaw": 0.4, "cell": cell}, true)) == Town.BuildError.OK:
			at = Vector2(cell) + Vector2(0.3, 0.2)
	plans.move_to(item, at, 0.4)
	check(plans.plan_of(item).spot == at, "stands at the new place")
	plans.put_back(item)
	check(item.cell == spot and not item.has("at"), "back where they chose")
	plans.move_to(item, at, 0.4)
	check(plans.approve(), "agreed")
	var site: Building = sim.town.sites()[-1]
	check(site.is_free and site.spot == at and not plans.is_held, "built where the lord put it")


## ไซต์ที่ยังไม่มีใครลงแรงย้ายได้ไม่เสียของ เริ่มสร้างแล้วย้ายไม่ได้
func test_untouched_site_can_move() -> void:
	var sim := _travel_town(4)
	for kind: int in BuildingTypes.cost_of(BuildingTypes.STOREHOUSE):
		sim.town.stock.add(kind, 60)
	var spot := sim.initiatives.spot_for(BuildingTypes.STOREHOUSE)
	var site := sim.build(BuildingTypes.STOREHOUSE, spot)
	var before := str(sim.town.stock.to_data())
	var middle := site.middle()
	check(sim.town.check_move(site, middle, site.yaw()) == Town.BuildError.OK, "its own ground is not in its way")
	check(sim.town.building_at(spot) == site and sim.town.buildings.has(site.id), "asking changes nothing")
	check(sim.town.check_move(site, sim.town.buildings.values()[0].middle(), 0.0) != Town.BuildError.OK, "not onto another")
	var old := site.cells().duplicate()
	var moved := false
	for cell in Town.cells_in(Rect2i(spot, Vector2i.ONE).grow(12)):
		if not moved and Vector2(cell).distance_to(middle) > 4.0:
			moved = sim.move_site(site, Vector2(cell) + Vector2.ONE * (site.size - 1) / 2.0, 0.0)
	check(moved and old.all(func(cell: Vector2i) -> bool: return sim.town.building_at(cell) != site), "left the old ground")
	check(site.cells().all(func(cell: Vector2i) -> bool: return sim.town.building_at(cell) == site) and str(sim.town.stock.to_data()) == before, "took the new for free")
	site.labor_left -= 1.0
	check(not sim.town.can_move_site(site) and not sim.move_site(site, middle, 0.0), "too late once work began")


func _meadow() -> Town:
	var land := WorldMap.new(Vector2i(32, 32), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, land.size)):
		land.set_terrain(cell, WorldMap.Terrain.GRASS)
	return Town.new(land)


## ระบายทางซ้ำที่เดิมไม่เพิ่มเส้น ทางที่ตัดกันยังเป็นเส้นเดียว
func test_painting_a_road_again_adds_no_lines() -> void:
	var town := _meadow()
	var along := PackedVector2Array([Vector2(8, 12), Vector2(14, 12.4), Vector2(20, 12)])
	for i in 4:
		town.lay_line(town.plan_line(along, Streets.Way.PLANKS, 0.9))
	check(town.lines.size() == 1, "still one line, not %d" % town.lines.size())
	town.lay_line(town.plan_line(PackedVector2Array([Vector2(14, 8), Vector2(14.2, 17)]), Streets.Way.PLANKS, 0.9))
	check(town.lines.size() == 2, "a crossing cuts nothing")
	# ทางคนละแบบทับสนิท ของใหม่แทนของเดิม
	town.lay_line(town.plan_line(along, Streets.Way.STEPS, 0.9))
	check(town.lines.filter(func(line: RoadLine) -> bool: return line.way == Streets.Way.PLANKS).size() == 1, "the new kind replaces the old one under it")


## ทางไม้สองเส้นชิดกันปูเป็นทางเดียวกว้างเต็ม แถวไม้ไม่ซ้อนกัน และขอบมีแต่รอบนอก
func test_side_by_side_roads_become_one() -> void:
	var town := _meadow()
	for y: float in [12.0, 12.9]:
		town.lay_line(RoadLine.of(PackedVector2Array([Vector2(8, y), Vector2(20, y)]), Streets.Way.PLANKS, 0.9))
	var groups := PathArea.groups_of(town.lines)
	check(groups.size() == 1, "one patch")
	var area := PathArea.new(groups[0], [] as Array[RoadLine])
	var rows := area.rows(0.15, 0.08)
	check(rows.size() == 80 and rows.all(func(row: PathArea.Row) -> bool: return row.spans.size() == 1 and row.spans[0].y - row.spans[0].x > 1.5), "every row spans both, %d rows" % rows.size())
	var rims := area.rims(0.0, func(_at: Vector2) -> bool: return false)
	check(rims.size() == 2 and rims.all(func(rim: PackedVector2Array) -> bool: return Array(rim).all(func(at: Vector2) -> bool: return at.y < 11.7 or at.y > 13.2)), "an edge on each side and none in the middle")
	# ทางแยก: เส้นที่มาชนเริ่มปูจากขอบของเส้นหลัก และขอบตรงปากทางเปิด
	town = _meadow()
	town.lay_line(RoadLine.of(PackedVector2Array([Vector2(8, 12), Vector2(20, 12)]), Streets.Way.PLANKS, 1.0))
	town.lay_line(RoadLine.of(PackedVector2Array([Vector2(14, 12), Vector2(14, 18)]), Streets.Way.PLANKS, 1.0))
	area = PathArea.new(PathArea.groups_of(town.lines)[0], [] as Array[RoadLine])
	for row in area.rows(0.15, 0.08):
		if absf(row.fwd.y) > 0.9:
			check(row.at.y > 12.4, "the branch starts where the main road ends")
	check(area.rims(0.0, func(_at: Vector2) -> bool: return false).all(func(rim: PackedVector2Array) -> bool:
		return Array(rim).all(func(at: Vector2) -> bool: return absf(at.x - 14.0) > 0.3 or at.y < 12.0)), "the mouth is open")


## ลากผ่านของขวาง เว้นช่วงนั้นแต่ที่เหลือยังวางได้ และลากโค้งแคบไม่ลบเส้นตัวเอง
func test_a_road_drawn_by_hand_goes_where_the_hand_goes() -> void:
	var town := _meadow()
	for y in range(10, 15):
		town.world.set_terrain(Vector2i(14, y), WorldMap.Terrain.ROCK)
	var line := town.plan_line(PackedVector2Array([Vector2(8, 12), Vector2(20, 12)]), Streets.Way.GRAVEL, 1.0)
	check(not town.lay_line(line) and town.lay_open(line), "laid around the rock")
	check(town.has_road(Vector2i(9, 12)) and town.has_road(Vector2i(19, 12)) and not town.has_road(Vector2i(14, 12)), "both sides but not on it")
	var hand := BuildController.new()
	hand._trail = PackedVector2Array([Vector2(5, 5)])
	var tight := PackedVector2Array()
	for i in 40:
		tight.append(Vector2(5, 5) + Vector2(sin(i * 0.16), 1.0 - cos(i * 0.16)) * 0.6)
	for at in tight:
		hand._trail_on(at)
	check(RoadLine.length_of(hand._trail) > 3.0, "a tight loop stays, %.1f long" % RoadLine.length_of(hand._trail))
	var long := RoadLine.length_of(hand._trail)
	for i in 10:
		hand._trail_on(tight[38 - i])
	check(RoadLine.length_of(hand._trail) < long - 0.5, "going back over it takes it away")
	hand.free()


## ของบนลานเมืองจัดเป็นคู่สมมาตรรอบน้ำพุ ไม่มีแผงขายของ ไม่ขวางปากทาง
func test_plaza_is_set_out_in_pairs() -> void:
	for size: Vector2i in [Vector2i(9, 7), Vector2i(7, 9), Vector2i(5, 5), Vector2i(4, 4), Vector2i(3, 3)]:
		var town := _meadow()
		town.stock.capacity = 5000
		town.stock.add(Goods.Kind.WOOD, 2000)
		town.stock.add(Goods.Kind.STONE, 2000)
		var plaza := Rect2i(Vector2i(10, 10), size)
		check(town.place_road(Town.cells_in(plaza), Streets.Way.COBBLE), "a plaza")
		for i in maxi(size.x / 2, 2):
			town.place_building(BuildingTypes.COTTAGE, plaza.position + Vector2i(i * 2, -2))
		var things := town.street_things()
		var kinds: Array = things.values().map(func(thing: Array) -> int: return thing[0])
		check(kinds.count(Streets.Thing.FOUNTAIN) == 1 and kinds.count(Streets.Thing.STALL) == 0, "a fountain and no stalls at %s" % size)
		check(kinds.count(Streets.Thing.BENCH) == 2, "two benches at %s" % size)
		if size.x >= 5 and size.y >= 5:
			check(kinds.count(Streets.Thing.TREE) % 2 == 0 and kinds.count(Streets.Thing.BED) % 2 == 0 and kinds.count(Streets.Thing.TREE) >= 2, "trees and beds in pairs at %s" % size)
		var middle: Vector2i = things.keys().filter(func(cell: Vector2i) -> bool: return things[cell][0] == Streets.Thing.FOUNTAIN)[0]
		check(things.keys().all(func(cell: Vector2i) -> bool: return cell == middle or things.has(Vector2i(2 * middle.x - cell.x, cell.y)) or things.has(Vector2i(cell.x, 2 * middle.y - cell.y))), "every one has its mirror at %s" % size)


## บ่อน้ำของศาลากลางเว้นจากผนัง ม้านั่ง และของตกแต่ง เมื่อมีที่โล่ง
func test_the_hall_well_has_room() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 3)
	for cell in Town.cells_in(Rect2i(0, 0, 32, 32)):
		sim.world.set_level(cell, 0)
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.stock.capacity = 9000
	for kind: int in [0, 1]:
		sim.town.stock.add(kind, 8000)
	var hall: Building = sim.town.buildings.values().filter(func(building: Building) -> bool: return building.type == BuildingTypes.TOWN_HALL)[0]
	for corner: Vector2i in [hall.footprint().position - Vector2i(2, 0), hall.footprint().end + Vector2i(1, 0)]:
		check(sim.town.place_decor(Decor.SEAT, corner), "a bench by the hall")
	sim.water.refresh()
	var well := sim.water.hall_well
	check(well != Town.NOWHERE and Water.crowding(sim.town, well) == 0.0, "nothing touches the well: %s" % Water.crowding(sim.town, well))
	check(Vector2(well).distance_to(hall.middle()) <= Water.WELL_REACH, "still by the hall")


## ลมแรงขึ้นต้องไม่เปลี่ยนความถี่ของผ้า ไม่อย่างนั้นยิ่งเปิดเกมนานธงยิ่งสะบัดถี่
func test_cloth_keeps_its_pace() -> void:
	var pattern := RegEx.create_from_string("now \\* \\([^)]*power")
	for file: String in ["leaf", "house", "realm", "grass"]:
		var code := FileAccess.get_file_as_string("res://view3d/painted/%s.gdshader" % file)
		check(not code.is_empty() and pattern.search(code) == null, "%s sways at one pace" % file)


## จุดเด่นของพื้นที่เป็นผืนใหญ่ไม่กี่ผืน ไม่ซ้อนกัน ได้ผลมากขึ้นและไม่มีโทษ เซฟแล้วเหมือนเดิม
func test_good_land_lies_in_a_few_large_patches() -> void:
	for map_seed: int in [1, 3, 7]:
		var sim := Simulation.new(Vector2i(64, 64), map_seed, true, true)
		sim.virtues.enabled = true
		var patches := sim.virtues.patches
		check(patches.size() >= 6 and patches.size() <= Virtues.MOST, "a few patches: %d" % patches.size())
		var seen: Dictionary[Vector2i, bool] = {}
		for patch in patches:
			check(patch.cells.size() >= Virtues.SMALLEST and patch.cells.size() <= 160, "a patch of %d" % patch.cells.size())
			check(patches.all(func(other: Dictionary) -> bool: return other == patch or Vector2(other.middle - patch.middle).length() >= Virtues.APART), "patches keep apart")
			for cell: Vector2i in patch.cells:
				check(not seen.has(cell), "one virtue to a cell")
				seen[cell] = true
		var again := Simulation.from_data(sim.to_data())
		check(again.virtues.enabled and again.virtues.patches.map(func(patch: Dictionary) -> int: return patch.cells.size()) == patches.map(func(patch: Dictionary) -> int: return patch.cells.size()), "saved")
		var wheat: Dictionary = patches.filter(func(patch: Dictionary) -> bool: return patch.kind == Virtues.Kind.WHEAT)[0]
		var cells: Array[Vector2i] = []
		cells.assign(wheat.cells)
		check(is_equal_approx(sim.virtues.factor(BuildingTypes.FARM, cells), 1.0 + Virtues.BONUS) and sim.virtues.factor(BuildingTypes.PASTURE, cells) == 1.0, "good for a farm, plain for a pasture")
		check(sim.virtues.factor(BuildingTypes.FARM, [Town.NOWHERE] as Array[Vector2i]) == 1.0, "plain land is no worse")


## ชาวบ้านไม่ขอไร่เมื่อมีอาหารพอ ไม่ขอเกินจำนวนคน และเลือกที่ที่เหมาะ
func test_villagers_ask_for_farms_on_good_land() -> void:
	var town := _village()
	town.virtues.enabled = true
	var people := town.residents().size()
	_empty_store(town)
	town.town.stock.capacity = 5000
	town.town.stock.add(Goods.Kind.WOOD, 900)
	town.town.stock.add(Goods.Kind.STONE, 900)
	var spot := town.initiatives.spot_for(BuildingTypes.FARM)
	check(spot != Town.NOWHERE or town.town.has_any(BuildingTypes.FARM), "a hungry village finds a place")
	# ผืนดินข้าวเทียมข้างถนนสายหลัก
	var by_road: Vector2i = town.town.main_roads().keys()[0]
	town.virtues.patches.clear()
	town.virtues._at.clear()
	town.virtues._add(Virtues.Kind.WHEAT, Town.cells_in(Rect2i(by_road, Vector2i.ONE).grow(9)), by_road)
	spot = town.initiatives.spot_for(BuildingTypes.FARM)
	check(spot != Town.NOWHERE and town.initiatives._suits(BuildingTypes.FARM, spot), "on the good land")
	town.town.stock.add(Goods.Kind.CROPS, people * Needs.MEAL * 6)
	while town.town.count_of(BuildingTypes.FARM) == 0:
		check(town.town.place_building(BuildingTypes.FARM, spot) != null, "the first farm")
	for building: Building in town.town.sites():
		town.town.finish(building)
	town.initiatives._cooldowns.clear()
	var item := town.initiatives._propose_building()
	check(item.is_empty() or item.target not in Initiatives.FOOD_MAKERS or town.town.count_of(item.target) == 0, "no second farm while the store is full")


## เขตล่าสัตว์: ระบายได้บนป่าที่เห็นและไม่ไกลเกิน กระท่อมที่ใช้เขตเดียวกันแบ่งสัตว์กัน ไม่มีเขตได้เท่าเดิม
func test_hunting_grounds_are_painted_and_shared() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var town := sim.town
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.stock.add(Goods.Kind.STONE, 5000)
	for cell in Town.cells_in(Rect2i(4, 4, 56, 24)):
		if town.building_at(cell) == null and not town.has_road(cell):
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var woods := Town.cells_in(Rect2i(20, 8, 10, 4))
	for cell in woods:
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	town.changed.emit()
	var hut := town.place_building(BuildingTypes.HUNTER, Vector2i(24, 22))
	check(hut != null, "the hut stands")
	town.finish(hut)
	check(is_equal_approx(hut.efficiency, Production.hunting_efficiency(sim.world, hut.footprint())), "unpainted is as before")
	check(sim.hunting.woods_of(hut.footprint()) == Production.forest_cells(sim.world, hut.footprint()), "and hunts around itself")
	sim.hunting.paint(Town.cells_in(Rect2i(16, 4, 20, 10)))
	check(sim.hunting.cells().size() == 40, "only the forest is painted: %d" % sim.hunting.cells().size())
	check(is_equal_approx(hut.efficiency, 1.0), "forty cells feed one hut: %.2f" % hut.efficiency)
	check(sim.hunting.woods_of(hut.footprint()).all(sim.hunting.has), "the hunters go to the painted wood")
	var second := town.place_building(BuildingTypes.HUNTER, Vector2i(20, 22))
	check(second != null, "a second hut")
	town.finish(second)
	check(is_equal_approx(hut.efficiency, 0.5) and is_equal_approx(second.efficiency, 0.5), "two huts share the game: %.2f" % hut.efficiency)
	town.demolish(second.origin)
	check(is_equal_approx(hut.efficiency, 1.0), "and one alone has it all again")
	var again := Simulation.from_data(sim.to_data())
	check(again.hunting.cells() == sim.hunting.cells(), "saved")
	for cell in woods.slice(20, 40):
		sim.world.take(cell, 1000)
	check(is_equal_approx(hut.efficiency, 0.5), "felling the wood drives the game away: %.2f" % hut.efficiency)
	sim.world.set_terrain(Vector2i(58, 58), WorldMap.Terrain.FOREST)
	check(not sim.hunting.can_paint(Vector2i(58, 58)), "too far to walk")
	town.hidden_at = func(cell: Vector2i) -> bool: return cell.y < 9
	check(not sim.hunting.can_paint(Vector2i(22, 8)), "nor in the fog")
	sim.hunting.erase(sim.hunting.cells())
	check(sim.hunting.is_empty() and is_equal_approx(hut.efficiency, Production.hunting_efficiency(sim.world, hut.footprint())), "back to the wood around the hut")


## รอยเดินเป็นทางดินเองและไม่มีใครขอปู บ้านที่ไม่ติดถนนได้ทางดินเองโดยไม่เสียของ และไม่กลายเป็นหินตอนเมืองขึ้นยุค
func test_paths_come_by_themselves() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	var town := sim.town
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.add(Goods.Kind.WOOD, 200)
	town.stock.add(Goods.Kind.STONE, 200)
	sim.initiatives.enabled = true
	var c := sim.world.size / 2
	var home := town.place_building(BuildingTypes.COTTAGE, c + Vector2i(7, 1))
	town.finish(home)
	var before := town.stock.amount(Goods.Kind.WOOD) + town.stock.amount(Goods.Kind.STONE)
	check(sim.initiatives._propose_road().is_empty(), "nobody asks for a dirt path")
	sim.initiatives.tick(Initiatives.CLEAR_TICKS, Simulation.STEP)
	check(home.on_road and sim.initiatives.pending.is_empty(), "the path is there unasked")
	check(town.stock.amount(Goods.Kind.WOOD) + town.stock.amount(Goods.Kind.STONE) == before, "and it is free")
	town.era = 1
	check(town.road_cells().all(func(cell: Vector2i) -> bool: return town.way_of(cell) == Streets.Way.PATH), "still dirt in a town")
	check(sim.initiatives.clear_paths() == 0, "once is enough")
	var data := sim.initiatives.to_data()
	data["pending"] = {"kind": Initiatives.Kind.ROAD, "who": 1, "target": &"trail", "path": [c], "way": 5, "cost": {}, "time_left": 5.0}
	sim.initiatives.load_data(data, 0)
	check(sim.initiatives.pending.is_empty(), "an old request to pave a trail is dropped")


## ผลจากลองเล่นยาว: ค่ายไม่มีทางก็หาที่ตั้งร้านหมอได้ หัวหน้าไม่ปลุกกลางดึก ใบล่าไม่แพงเกินเงินเมือง และคนลงชื่อให้เหตุผลที่ไปจริง
func test_a_poor_camp_is_advised_sensibly() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 7, true, true)
	sim.go_live()
	sim.fog.set_enabled(false)
	check(sim.town.main_roads().is_empty(), "a camp with no road")
	var spot := sim.initiatives.spot_for(BuildingTypes.HERBALIST)
	check(spot != Town.NOWHERE and Vector2(spot - sim.world.heart).length() <= Initiatives.HALL_REACH * 1.5, "a place near the hall: %s" % spot)
	sim.villagers[0].health = Battle.HEALED * 0.5
	sim.ticks = Raids.tick_of(3, 1.0)
	sim.counsel._look_for_trouble()
	check(sim.counsel.cards.is_empty(), "nobody is woken at night")
	sim.ticks = Raids.tick_of(3, 7.0)
	sim.counsel._look_for_trouble()
	check(sim.counsel.cards.size() == 1, "the morning brings the news")
	sim.trade.coins = 57
	for who in sim.villagers:
		who.traits.assign([Traits.Kind.TIMID])
		who.dream = Minds.Dream.EASY
	var pack := Pack.new()
	pack.id = 900
	pack.kind = Foe.Kind.WOLF
	pack.count = 6
	pack.spot = sim.world.heart + Vector2i(12, 0)
	sim.packs.packs.append(pack)
	var plan := sim.postings.plan(Postings.Kind.HUNT, 900)
	check(plan.want >= 1 and plan.pay >= Postings.FAIR[Postings.Kind.HUNT] and (plan.want == 1 or plan.pay * plan.want <= sim.trade.coins), "within the purse: %d x %d" % [plan.want, plan.pay])
	plan.pay = Postings.MOST_PAY
	for item in sim.postings.interested(plan):
		check(not item.why.contains("ไม่อยาก"), "a volunteer says why they do go")


## บริเวณหนึ่งมีกองไฟกองเดียว กองเดิมที่ใกล้กันรวมกัน ที่นั่งเต็มก็ยืนล้อม
func test_one_fire_for_the_whole_corner() -> void:
	var sim := _village()
	var town := sim.town
	for cell in Town.cells_in(Rect2i(34, 34, 20, 20)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.stock.add(Goods.Kind.STONE, 5000)
	var homes: Array[Building] = []
	for y in 3:
		for x in 3:
			# เว้นตรงกลางไว้เป็นลาน
			if x == 1 and y == 1:
				continue
			var home := town.place_building(BuildingTypes.COTTAGE, Vector2i(38 + x * 4, 38 + y * 4))
			if home:
				town.finish(home)
				homes.append(home)
	check(homes.size() == 8, "eight homes")
	var corner := func() -> Array: return town.yards.filter(func(y: Yard) -> bool: return homes.any(func(home: Building) -> bool: return home.id in y.homes))
	var before: Array = corner.call()
	check(before.size() > 1, "several fires close together, %d" % before.size())
	before[0].portions = 2
	town.big_yards = true
	var after: Array = corner.call()
	check(after.size() == 1 and homes.all(func(home: Building) -> bool: return home.id in after[0].homes), "one fire for all eight homes, got %d" % after.size())
	var yard: Yard = after[0]
	check(yard.portions == 2 or yard not in before, "a kept fire keeps the pot")
	sim.villagers.clear()
	sim.pathfinder.rebuild(town)
	var chairs := yard.seats().filter(func(cell: Vector2i) -> bool: return Neighborhoods.is_seat(town, cell)).size()
	check(chairs >= 6, "a fire with room to sit, %d" % chairs)
	for i in 14:
		var who := _newcomer(sim, yard.cell + Vector2i(0, 4))
		who.home = homes[i % 8].id
		who.loneliness = 1.0
		check(sim.neighbors.seek_company(who, false), "there is room for person %d" % i)
	var places: Dictionary[Vector2i, bool] = {}
	for who in sim.villagers:
		places[who.work_cell] = true
		who.position = who.work_cell
		who.path.clear()
		who.task = Villager.Task.GATHERED
	check(places.size() == 14, "nobody shares a spot")
	var outside := sim.villagers.filter(sim.neighbors.is_standing)
	check(outside.size() == 14 - chairs, "%d sit and the rest stand around, %d stand" % [chairs, outside.size()])
	# คนนั่งลุกไป คนยืนเข้าไปนั่งแทน
	var seated: Villager = sim.villagers.filter(func(v: Villager) -> bool: return not sim.neighbors.is_standing(v))[0]
	sim.villagers.erase(seated)
	for i in Neighbors.SWAP_TICKS + 1:
		sim.memories.now += 1
		for who: Villager in outside:
			if who.task == Villager.Task.GATHERED:
				sim.neighbors.advance(who, 0.0, 19.0)
	check(sim.villagers.filter(sim.neighbors.is_standing).size() == outside.size() - 1, "one of those standing takes the free seat")


## ทำอย่างเดียวกันข้างๆ กันแล้วสนิทขึ้น ตกปลาก็ชอบไปข้างเพื่อน
func test_sharing_a_pastime_makes_friends() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	sim.villagers.clear()
	var a := _newcomer(sim, sim.world.heart + Vector2i(3, 3))
	var b := _newcomer(sim, sim.world.heart + Vector2i(4, 3))
	var far := _newcomer(sim, sim.world.heart + Vector2i(14, 3))
	for who in sim.villagers:
		who.traits.clear()
		who.path.clear()
		who.task = Villager.Task.FISH
	sim.bonds.update()
	check(sim.bonds.between(a, b) == 0.0, "the old way: fishing together means nothing")
	sim.bonds.is_social = true
	for i in 40:
		sim.bonds.update()
	var hobby := sim.bonds.between(a, b)
	check(hobby >= Bonds.FRIEND and sim.bonds.between(a, far) == 0.0, "fishing side by side makes friends, %.2f" % hobby)
	check(sim.bonds.partner_of(a) == b and sim.bonds.partner_of(far) == null, "they know who is beside them")
	sim.bonds.load_data({})
	for who in sim.villagers:
		who.task = Villager.Task.BUILD
	for i in 40:
		sim.bonds.update()
	check(sim.bonds.between(a, b) > 0.0 and sim.bonds.between(a, b) < hobby, "working together is slower")
	b.task = Villager.Task.GARDEN
	check(sim.bonds.partner_of(a) == null, "different things do not count")


## ต้นไม้ในเมืองขึ้นเองช้าๆ เฉพาะที่ว่างที่ไม่มีคนใช้ และหายไปถ้าคนเริ่มเดินผ่าน
func test_saplings_keep_out_of_the_way() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var town := sim.town
	sim.saplings.pass_day()
	check(sim.saplings.count() <= Saplings.PER_DAY, "a few a day at most")
	for i in 12:
		sim.saplings.pass_day()
	check(sim.saplings.count() > 4, "trees come by themselves, got %d" % sim.saplings.count())
	var grown := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if not sim.saplings.has(cell):
			continue
		grown += int(sim.saplings.size_at(cell) == 1.0)
		check(sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST and not Saplings.is_busy(town, cell), "stands clear of roads, homes and paths")
	check(grown > 0, "old saplings are full grown")
	# เขตตัดไม้ใช้กับต้นที่ขึ้นเองได้ (ข้อ 16)
	var tree: Vector2i = sim.saplings.to_data().sizes.keys()[0]
	sim.mark_zone(Rect2i(tree, Vector2i.ONE), Goods.Kind.WOOD)
	check(sim.zones.has(tree), "a wood zone takes a tree that grew by itself")
	var again := Simulation.from_data(sim.to_data())
	check(again.saplings.size_at(tree) == sim.saplings.size_at(tree) and again.saplings.count() == sim.saplings.count(), "saved with the town")
	# คนเดินผ่านทุกวัน ต้นค่อยๆ เฉา
	for i in 40:
		for who in [1, 2]:
			town.trails.step(who, Vector2(tree) + Vector2(0.3 * (i % 2), 0.0), town.is_soft)
	check(Saplings.is_busy(town, tree) and not sim.saplings.can_sprout(tree), "a worn spot is no place for a tree")
	sim.saplings.pass_day()
	check(sim.saplings.has(tree), "it does not vanish at once")
	for i in 4:
		sim.saplings.pass_day()
	check(sim.world.terrain_at(tree) == WorldMap.Terrain.GRASS and not sim.saplings.has(tree), "people wore it away")


## ระบายหรือวางอาคารทับป่า ชาวบ้านมาโค่นเองแม้ไม้เต็มเป้า โล่งแล้วจึงสร้าง
func test_trees_are_cleared_before_building() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var town := sim.town
	var area := Rect2i(sim.world.heart + Vector2i(6, 0), Vector2i(4, 4))
	var under := Rect2i(sim.world.heart + Vector2i(-9, 0), Vector2i(3, 3))
	for cell in Town.cells_in(area) + Town.cells_in(under):
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(town)
	check(town.check_building(BuildingTypes.STOREHOUSE, under.position) == Town.BuildError.BAD_TERRAIN, "trees are in the way until the switch is on")
	town.builds_on_trees = true
	sim.clearing.enabled = true
	for kind: int in Goods.Kind.values():
		town.stock.add(kind, town.stock.capacity)
	check(not town.stock.wants(Goods.Kind.WOOD), "the store has all the wood it wants")
	var cells := Town.cells_in(area)
	sim.paint_homes(cells)
	check(sim.zones.cells().is_empty() and sim.clearing.cells().size() == 16, "painted trees wait to be felled")
	var site := sim.build(BuildingTypes.STOREHOUSE, under.position)
	check(site != null and town.is_wooded(site), "a building may stand on trees")
	var wood := town.stock.amount(Goods.Kind.WOOD)
	var began := site.labor_left
	var early := false
	for i in roundi(Simulation.DAY_SECONDS * 3.0 / Simulation.STEP):
		sim.tick()
		early = early or (site.labor_left < began and town.is_wooded(site))
		if sim.clearing.cells().is_empty() and site.is_done():
			break
	check(sim.clearing.cells().is_empty(), "all trees are gone, left %d" % sim.clearing.cells().size())
	check(not early and site.is_done(), "the building waited for its trees and was then built")
	check(town.stock.amount(Goods.Kind.WOOD) <= maxi(wood, town.stock.capacity), "a full store takes no more wood")
	check(not sim.pathfinder.is_walkable(under.get_center()), "the cleared site is solid")
	# ลบย่านแล้วไม่โค่นต่อ
	for cell in cells:
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	sim.clearing.forget()
	town.erase_homes(cells)
	sim.clearing.forget()
	check(sim.clearing.cells().is_empty(), "erasing the quarter spares the trees")


## ตัดต้นไม้ในย่านที่ระบายไว้แล้ว ทุกแปลงใหม่ต้องรู้ว่าจะเป็นบ้านแบบไหน ไม่งั้นหน้าจอหยุดตอนถือเครื่องมือที่ดิน
func test_cut_trees_leave_no_lot_without_a_look() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var area := Rect2i(Vector2i(20, 20), Vector2i(8, 8))
	for cell in Town.cells_in(area):
		if sim.town.building_at(cell) == null:
			sim.world.set_terrain(cell, WorldMap.Terrain.FOREST if (cell.x + cell.y) % 3 == 0 else WorldMap.Terrain.GRASS)
	sim.town.paint_homes(Town.cells_in(area))
	var changed := 0
	for cell in Town.cells_in(area):
		if sim.world.terrain_at(cell) != WorldMap.Terrain.FOREST:
			continue
		var before := sim.town.home_sites().size()
		sim.world.take(cell, 999)
		var sites := sim.town.home_sites()
		changed += int(sites.size() != before)
		check(sim.town.quarter.waiting().all(func(lot: HomePlan.Lot) -> bool: return sites.has(lot.key())), "every lot has a look after the tree at %s is cut" % cell)
	check(changed > 0, "the plan really changed")


## เมาส์นิ่งแล้วไม่หาที่วางใหม่ทุกครั้งที่ถาม
func test_a_held_building_is_planned_once() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var build := BuildController.new()
	var mouse := [Vector2(24.0, 24.0)]
	build.sim = sim
	build.pick = func() -> Vector2i: return Vector2i(mouse[0].round())
	build.pick_point = func() -> Vector2: return mouse[0]
	build.on_grid = false
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.HUNTER)
	build._process(0.1)
	var plan := build.planned_building()
	check(build.is_free() and plan != null and build.planned_building() == plan, "asking again gives the same plan")
	mouse[0] = Vector2(27.0, 24.0)
	build._process(0.1)
	var moved := build.planned_building()
	check(moved != plan, "a new spot makes a new plan")
	build.aim = 0.0
	check(build.planned_building() != moved, "turning it by hand makes a new plan")
	build.free()


## แถบเตือนภัยรอให้ป้ายอันตรายหายก่อน แต่ถ้าขึ้นอยู่แล้วไม่หายไประหว่างสู้
func test_the_alert_strip_waits_for_the_banner() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	var news := Announcer.new()
	var strip := AlertPanel.new()
	strip.setup(sim)
	strip.is_held = news.is_warning
	var foe := Foe.new()
	foe.kind = Foe.Kind.BANDIT
	sim.raids.foes.append(foe)
	news.announce(Announcer.Kind.DANGER, "a", "b")
	strip._process(1.0)
	check(news.is_warning() and not strip.visible, "the banner speaks first")
	for i in 60:
		news._process(0.1)
	strip._process(1.0)
	check(not news.is_warning() and strip.visible, "then the strip stays")
	news.announce(Announcer.Kind.DANGER, "c", "d")
	strip._process(1.0)
	check(strip.visible, "later news does not take the buttons away")
	news.free()
	strip.free()


func test_danger_is_announced_first() -> void:
	var news := Announcer.new()
	news.announce(Announcer.Kind.FESTIVAL, "a", "b")
	news.announce(Announcer.Kind.SUCCESS, "c", "d")
	news._process(0.1)
	check(news.is_showing() and news._shown.kind == Announcer.Kind.FESTIVAL, "in order")
	news.announce(Announcer.Kind.DANGER, "e", "f")
	for i in 8:
		news._process(0.1)
	check(news._shown.kind == Announcer.Kind.DANGER, "danger cuts in")
	var strip := Control.new()
	strip.position.y = 58.0
	strip.size = Vector2(300, 48)
	news.below = strip
	for i in 10:
		news._process(0.1)
	check(news.middle().y - Announcer.REACH_UP >= 106.0, "hangs below the alert strip")
	strip.hide()
	for i in 10:
		news._process(0.1)
	check(news.middle().y == Announcer.TOP, "and rises again")
	strip.free()
	news.below = null
	for i in 200:
		news._process(0.1)
	check(not news.is_showing() and news._waiting.is_empty(), "and all are gone in the end")
	for kind: Announcer.Kind in Announcer.Kind.values():
		check(Announcer.CLOTHS.has(kind) and Announcer.EMBLEMS.has(kind) and Announcer.SECONDS.has(kind) and Announcer.SMALL.has(kind) and Announcer.EDGES.has(kind), "kind %d is complete" % kind)
	news.free()
	for kind: Lacks.Kind in Lacks.Kind.values():
		check(not NeedMark.sentence(kind, Goods.Kind.ALE, 0.5).contains("%d") and not NeedMark.sentence(kind, Goods.Kind.ALE, 0.5).contains("%s"), "sentence %d is whole" % kind)


## ยกระดับแล้วยังเป็นบ้านหลังเดิม: เรือนเดิมอยู่ครบที่เดิม มีแค่ของเพิ่มเข้ามา
func test_a_finer_home_is_still_the_same_home() -> void:
	for look: StringName in [HomeRules.HUT, HomeRules.HOME, HomeRules.TOWN, HomeRules.SHORE, HomeRules.WHEEL, HomeRules.MILL, HomeRules.INN, HomeRules.TREE, HomeRules.BELFRY, HomeRules.MAGE]:
		for size: Vector2i in [Vector2i(2, 2), Vector2i(3, 3)]:
			var site := HomeSite.new()
			site.look = look
			site.style = HomeRules.STREET
			site.front = size
			var plain := HomeBuilder.build(site, 0, 5)
			for tier in [1, 2]:
				var finer := HomeBuilder.build(site, tier, 5)
				var grown := 0
				for wall in plain.walls:
					grown += int(finer.walls.any(func(other: Rect2) -> bool: return other.position.distance_to(wall.position) < 0.2 and other.end.distance_to(wall.end) < 0.2))
				check(grown == plain.walls.size(), "%s %s keeps its houses at tier %d: %d of %d" % [look, size, tier, grown, plain.walls.size()])
				check(finer.mesh.get_aabb().end.y < 11.0, "%s %s is not a skyscraper" % [look, size])
			if look in [HomeRules.HUT, HomeRules.HOME, HomeRules.TOWN]:
				var counts: Array = [0, 1, 2].map(func(tier: int) -> int: return HomeBuilder.build(site, tier, 5).mesh.surface_get_array_len(0))
				check(counts[0] < counts[1] and HomeBuilder.build(site, 2, 5).walls.size() == plain.walls.size() + 1, "%s %s gets flowers, then a tower: %s" % [look, size, counts])


## การ์ดของบ้านบอกค่าจริงของขั้นนี้กับขั้นถัดไป และกดยกระดับได้จากการ์ด
func test_the_home_card_tells_what_an_upgrade_gives() -> void:
	var sim := _craft_town()
	var home := sim.town.building_at(Vector2i(35, 35))
	var panel := HomePanel.new()
	panel.setup(sim)
	var chosen: Array = []
	panel.chosen.connect(func(target: Building) -> void: chosen.append(target))
	panel.open(home)
	check(panel._go.disabled and panel._reason.visible, "no cloth yet")
	sim.town.stock.add(Goods.Kind.CLOTH, 20)
	var places := Housing.places_of(home, 1)
	var coins := Taxes.coins_of(home, 1)
	panel._refresh()
	check(not panel._go.disabled and not panel._reason.visible, "can be made finer")
	panel._upgrade()
	check(home.tier == 1 and Housing.places_of(home) == places and Taxes.coins_of(home) == coins, "gives what the card promised")
	check(panel._reason.text == BuildController.UPGRADE_TEXT[Town.UpgradeError.TOO_EARLY], "and says what the next step needs")
	panel.close()
	check(chosen == [home, null], "the ring comes and goes")
	panel.free()


func test_everyone_has_a_talent_and_a_dream() -> void:
	var dreams: Dictionary[int, int] = {}
	var talents: Dictionary[int, int] = {}
	for id in 300:
		var who := Villager.new()
		who.id = id
		who.traits.assign([Traits.Kind.TIMID] if id % 3 == 0 else [Traits.Kind.LAZY] if id % 3 == 1 else [Traits.Kind.DILIGENT, Traits.Kind.BRAVE])
		Minds.give(who)
		var again := [who.talent, who.gift, who.ambition, who.dream]
		Minds.give(who)
		check(again == [who.talent, who.gift, who.ambition, who.dream], "the same person every time")
		check(id % 3 != 0 or who.dream != Minds.Dream.HERO, "the timid do not dream of fighting")
		dreams[who.dream] = dreams.get(who.dream, 0) + 1
		talents[who.talent] = talents.get(who.talent, 0) + 1
	check(dreams.size() == Minds.Dream.size() and talents.size() == 3 and talents[1] > talents[0] and talents[1] > talents[2], "all kinds of people: %s %s" % [dreams, talents])
	var quick := Villager.new()
	quick.talent = 2
	quick.gift = Skills.Kind.AXE
	check(Minds.learning_of(quick, Skills.Kind.AXE) > Minds.learning_of(quick, Skills.Kind.BOW) and Minds.learning_of(quick, Skills.Kind.BOW) > 1.0, "gifted people learn fast")


func test_people_take_jobs_themselves() -> void:
	var sim := _village()
	var hired := []
	sim.jobs.hired.connect(func(who: Villager, trade: int) -> void: hired.append([who.id, trade]))
	check(sim.jobs.posts().is_empty(), "no work yet")
	var farm := _place(sim, BuildingTypes.FARM)
	check(farm != null and sim.jobs.posts() == {Goods.Kind.CROPS: Jobs.POSTS[BuildingTypes.FARM]}, "a farm needs people: %s" % [sim.jobs.posts()])
	for i in 200:
		sim.jobs.update()
		sim.tick()
	check(sim.jobs.workers_of(Goods.Kind.CROPS).size() == Jobs.POSTS[BuildingTypes.FARM] and hired.size() >= 3, "all posts are filled")
	var who := sim.jobs.workers_of(Goods.Kind.CROPS)[0]
	who.labor = 2.0
	sim.jobs.end_day()
	check(who.trade_days == 1, "a day at the same work")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.villagers.map(func(v: Villager) -> int: return v.trade) == sim.villagers.map(func(v: Villager) -> int: return v.trade), "jobs are saved")
	sim.town.demolish(farm.origin)
	sim.jobs.update()
	check(sim.jobs.workers_of(Goods.Kind.CROPS).is_empty() and who.trade == -1, "no farm, no farmers")


func test_wages_and_taxes_go_round() -> void:
	var sim := _village()
	var wages := sim.wages
	var worker := sim.villagers[0]
	var idler := sim.villagers[1]
	for villager in sim.villagers:
		villager.purse = 0
		villager.labor = 0.0
		villager.meals = 0
	worker.trade = Goods.Kind.WOOD
	worker.labor = 8.0
	worker.meals = 3
	idler.meals = 3
	sim.trade.coins = 100
	wages.pay_day(1, 0)
	check(worker.purse > 0 and idler.purse == 0 and sim.trade.coins + worker.purse == 100, "only workers are paid and no coin is lost: %d" % worker.purse)
	check(wages.book.workers == 1 and wages.book.unpaid == 0 and wages.book.tax > 0, "the book: %s" % [wages.book])
	var fair := wages.due_of(worker)
	wages.set_wage(Wages.Level.HIGH)
	check(wages.due_of(worker) > fair, "high wages")
	check(wages.feelings(worker).any(func(cause: Dictionary) -> bool: return cause.effect > 0.0), "and people like it")
	wages.set_tax(Wages.Level.HIGH)
	check(wages.feelings(idler).any(func(cause: Dictionary) -> bool: return cause.effect < 0.0), "nobody likes high taxes")
	sim.trade.coins = 0
	worker.purse = 0
	wages.pay_day(2, 0)
	check(worker.purse == 0 and worker.unpaid == 1 and wages.book.unpaid == 1 and sim.trade.coins == 0, "no money, no wages and no debt")
	check(worker.memories.any(func(event: Dictionary) -> bool: return event.kind == Memories.Kind.UNPAID), "the worker remembers")
	worker.purse = 10
	sim.wages.buy_drink(worker)
	check(worker.purse == 10 - Wages.DRINK_PRICE and sim.trade.coins == Wages.DRINK_PRICE, "a drink is paid for")
	wages.start_day()
	check(worker.labor == 0.0 and worker.meals == 0, "a new day")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.wages.wage == Wages.Level.HIGH and copy.wages.tax == Wages.Level.HIGH and copy.wages.book == wages.book and copy.villagers[0].purse == worker.purse, "saved")


func test_families_improve_their_own_home() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	_place(sim, BuildingTypes.TAVERN)
	var home := sim.town.building_at(Vector2i(-1, -1))
	for building: Building in sim.town.buildings.values():
		if building.type == BuildingTypes.COTTAGE and sim.town.check_upgrade(building.origin) == Town.UpgradeError.OK:
			home = building
	check(home != null, "a home that can be better")
	var family := sim.villagers.slice(0, 2)
	for villager in family:
		villager.home = home.id
	for villager in sim.villagers:
		villager.purse = 0
	sim.wages.improve_a_home()
	check(home.tier == 0, "no savings yet")
	var price := Wages.price_of_better_home(home)
	family[0].purse = price
	family[1].purse = 4
	var before := sim.trade.coins
	sim.wages.improve_a_home()
	check(home.tier == 1 and sim.trade.coins == before + price and family[0].purse + family[1].purse == 4, "paid with their own money: %d %d" % [family[0].purse, family[1].purse])


func test_idle_people_are_scolded_and_forgiven() -> void:
	var sim := _village_of([Traits.Kind.SOCIABLE])
	var idler := sim.villagers[0]
	idler.traits.assign([Traits.Kind.LAZY])
	idler.dream = Minds.Dream.EASY
	var lazy := sim.minds.drive_of(idler)
	check(lazy < 0.5 and sim.minds.drive_of(sim.villagers[1]) > 0.5, "little will to work")
	var said := []
	var better := []
	sim.minds.scolded.connect(func(who: Villager, by: Villager) -> void: said.append([who.id, by.id]))
	sim.minds.reformed.connect(func(who: Villager) -> void: better.append(who.id))
	for villager in sim.villagers:
		villager.home = idler.home
		villager.health = 1.0
	for day in 2:
		for villager in sim.villagers:
			villager.labor = 6.0
			villager.idle = 0.0
		idler.labor = 1.0
		idler.idle = Minds.TOO_IDLE + 1.0
		sim.minds.judge()
	check(said.size() == 1 and said[0][0] == idler.id and idler.shame >= Minds.SHAMED, "told off on the second day: %s" % [said])
	check(sim.villagers[1].memories.any(func(event: Dictionary) -> bool: return event.kind == Memories.Kind.FED_IDLER), "the others are annoyed")
	check(sim.minds.drive_of(idler) > lazy + 0.3, "now the idler gets up")
	idler.labor = 6.0
	idler.idle = 0.0
	sim.minds.judge()
	check(better == [idler.id] and idler.shame == 0.0, "and is forgiven")
	# นั่งเล่นจริงในเกม
	var seen := false
	idler.shame = 0.0
	for villager in sim.villagers:
		villager.traits.assign([Traits.Kind.LAZY])
		villager.dream = Minds.Dream.EASY
	for i in 9000:
		sim.tick()
		seen = seen or sim.villagers.any(func(who: Villager) -> bool: return who.task == Villager.Task.LOAF and not who.is_walking())
	check(seen, "somebody sits down instead of working")


func test_heroes_rise_from_work_and_from_courage() -> void:
	var sim := _village_of([Traits.Kind.SOCIABLE])
	var farmer := sim.villagers[0]
	farmer.trade = Goods.Kind.CROPS
	farmer.dream = Minds.Dream.MASTER
	farmer.practice[Skills.Kind.SICKLE] = 5000
	farmer.trade_days = Heroes.WORK_DAYS - 1
	check(farmer.skill_level(Skills.Kind.SICKLE) >= Heroes.WORK_LEVEL and not sim.heroes.spark(farmer), "not yet")
	farmer.trade_days += 1
	check(sim.heroes.spark(farmer) and farmer.hero == Heroes.Kind.REAPER and farmer.trade == -1, "a farmer becomes a reaper")
	var smith := sim.villagers[1]
	smith.practice = {}
	smith.trade = Goods.Kind.TOOLS
	smith.deeds = {Battle.Deed.FELLED: int(Heroes.COURAGE_DEEDS)}
	check(Heroes.by_work(smith) < 1.0 and Heroes.readiness(smith) == 1.0, "courage alone is enough")
	check(Heroes.kind_for(smith) == Heroes.FROM_TRADE[Goods.Kind.TOOLS], "the weapon comes from the work")
	smith.traits.assign([Traits.Kind.TIMID])
	check(Heroes.readiness(smith) == 0.0, "the timid stay home")
	check(Heroes.NAMES.size() == Heroes.Kind.size() and Heroes.SKILL_NAMES.size() == Heroes.Kind.size() and VillagerView3D.HERO_TOOLS.size() == Heroes.Kind.size()
		and VillagerView3D.HERO_GEAR.size() == Heroes.Kind.size() and VillagerView3D.HERO_FELT.size() == Heroes.Kind.size() and SkillEffect.RADIUS.size() == Heroes.Kind.size(), "every hero has looks")


func test_people_open_shops_in_the_work_quarter() -> void:
	var sim := _open_town(0)
	var works := sim.works
	check(works.grow(10.0) == null, "nothing without a quarter")
	var cells := Town.cells_in(Rect2i(20, 20, 26, 26))
	var painted := works.paint(cells)
	check(not painted.is_empty() and painted.all(works.has) and works.paint(cells).is_empty(), "painted once: %d" % painted.size())
	check(not painted.any(func(cell: Vector2i) -> bool: return sim.town.has_road(cell) or sim.town.is_water(cell) or sim.town.quarter.has(cell)), "not on roads, water or homes")
	check(works.grow(3.0) == null, "nobody at night")
	var asked := []
	var opened := []
	works.planned.connect(func(who: Villager, building: Building) -> void: asked.append([who.id, building.type]))
	works.opened.connect(func(who: Villager, building: Building) -> void: opened.append([who.id, building.type]))
	var shop := works.grow(10.0)
	check(shop != null and asked.size() == 1 and shop.keeper == asked[0][0], "somebody wants a shop: %s" % [asked])
	if shop == null:
		return
	check(shop.cells().all(works.has) and works.grow(10.0) == null, "inside the quarter, one a day")
	check(_wait_for(sim, 6000, func() -> bool: return shop.is_done()) < 6000, "built together")
	var keeper := works.keeper_of(shop)
	check(opened.size() == 1 and keeper.trade == WorkQuarter.makes(shop.type) and works.shop_of(keeper) == shop, "the keeper works there")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.works.cells().size() == works.cells().size() and copy.town.buildings[shop.id].keeper == keeper.id, "saved")
	for i in 1500:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future with shops, jobs and idlers")
	var home_cells: Array[Vector2i] = works.cells().filter(func(cell: Vector2i) -> bool: return sim.town.building_at(cell) == null).slice(0, 4)
	sim.paint_homes(home_cells)
	check(not home_cells.any(func(cell: Vector2i) -> bool: return works.has(cell) and sim.town.quarter.has(cell)), "homes take over the ground")
	check(works.erase(works.cells()) and works.cells().is_empty() and sim.town.buildings.has(shop.id), "erased, the shop stays")


func test_one_button_builds_and_flags_come_out_in_danger() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 5)
	var build := BuildController.new()
	build.sim = sim
	var bar := BuildBar.new()
	bar.setup(build)
	var modes := ModeBar.new()
	modes.has_window = func() -> bool: return false
	modes.size = Vector2(1600, 900)
	modes.setup(build, bar)
	var out := func(name: StringName) -> bool: return (modes.cards[name].get_parent() as Control).visible
	check(modes.mode == ModeBar.Mode.VIEW and not bar.visible and out.call(&"help") and not out.call(&"attack"), "only small buttons when looking at the town")
	modes._button.pressed.emit()
	check(modes.mode == ModeBar.Mode.BUILD and bar.visible and bar._book.visible and bar.group == BuildBar.FIRST_PAGE, "one button opens the building book")
	build.select_tool(BuildController.Tool.DECOR, Decor.WELL)
	check(not bar._book.visible and bar._strip.visible and bar._strip_name.text == Decor.NAMES[Decor.WELL], "the book folds while something is being placed")
	build.select_tool(BuildController.Tool.NONE)
	check(bar._book.visible and not bar._strip.visible, "and comes back on the same page")
	build.select_tool(BuildController.Tool.ROAD)
	modes._button.pressed.emit()
	check(modes.mode == ModeBar.Mode.VIEW and build.tool == BuildController.Tool.NONE and not bar.visible, "and puts them away")
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.STOREHOUSE)
	check(modes.mode == ModeBar.Mode.BUILD and not bar._book.visible, "a tool handed over from elsewhere")
	build.select_tool(BuildController.Tool.NONE)
	check(modes.mode == ModeBar.Mode.VIEW, "leaves no book behind")
	build.select_tool(BuildController.Tool.FLAG_ATTACK)
	check(modes.mode == ModeBar.Mode.ADVENTURE and build.tool == BuildController.Tool.FLAG_ATTACK, "a flag opens its own row")
	bar.show_group(2)
	check(modes.mode == ModeBar.Mode.BUILD and bar.group == 2 and build.tool == BuildController.Tool.NONE, "a key of the building bar opens it")
	modes.call_to_arms(true)
	modes.call_to_arms(false)
	check(modes.mode == ModeBar.Mode.BUILD, "someone who builds is left alone")
	modes.choose(ModeBar.Mode.VIEW)
	check(bar.group == -1, "and it closes behind")
	modes.call_to_arms(true)
	check(modes.mode == ModeBar.Mode.ADVENTURE and out.call(&"attack"), "flags come out in a raid")
	modes.call_to_arms(false)
	check(modes.mode == ModeBar.Mode.VIEW, "and go away after it")
	modes.free()
	bar.free()
	build.free()


func test_the_hall_holds_the_orders_of_the_town() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 5)
	var build := BuildController.new()
	build.sim = sim
	var ring := HallRing.new()
	ring.setup(build)
	ring.size = Vector2(1280, 720)
	var shown := func() -> Array: return ring.cards.keys().filter(func(name: StringName) -> bool: return ring.cards[name].visible)
	check(shown.call().is_empty(), "nothing before the hall is clicked")
	for at: Vector2 in [Vector2(640, 360), Vector2(-300, 40), Vector2(1500, 900)]:
		ring.anchor = func() -> Vector2: return at
		ring.open()
		ring._process(1.0)
		check(shown.call().size() == 5, "five orders")
		var rects: Array[Rect2] = []
		for name: StringName in shown.call():
			var card := ring.cards[name]
			var rect := Rect2(card.position, Vector2(card.size.x, card.size.y))
			check(Rect2(Vector2.ZERO, ring.size).encloses(rect), "%s is on the screen from %s: %s" % [name, at, rect])
			check(not rects.any(func(other: Rect2) -> bool: return other.intersects(rect)), "%s has its own place" % name)
			rects.append(rect)
		ring.close()
	ring.open()
	ring.cards[&"care"].pressed.emit()
	check(ring.level == &"care" and &"work" in shown.call() and &"scout" not in shown.call(), "work and money open their own ring")
	ring.cards[&"accept"].pressed.emit()
	check(ring.is_open, "a switch leaves the ring open")
	ring.back()
	check(ring.is_open and ring.level == HallRing.MAIN, "one step back")
	ring.cards[&"scout"].pressed.emit()
	check(not ring.is_open and shown.call().is_empty(), "an order closes the ring")
	ring.open()
	build.select_tool(BuildController.Tool.ROAD)
	check(not ring.is_open, "and so does a tool")
	ring.free()
	build.free()


func test_buttons_leave_room_on_big_screens() -> void:
	var normal := SettingsPanel.SHARES[SettingsPanel.DEFAULT_SIZE]
	for screen: Array in [[Vector2(1280, 720), 1.0], [Vector2(1920, 1080), 1.2], [Vector2(2560, 1440), 1.6], [Vector2(960, 540), 0.75]]:
		var full := minf(screen[0].x / 1280.0, screen[0].y / 720.0)
		var real := full * SettingsPanel.scale_for(screen[0], normal)
		check(absf(real - screen[1]) < 0.01, "%s is drawn at %.2f" % [screen[0], real])


func test_talking_with_people() -> void:
	var sim := _village_of([])
	for i in 3000:
		sim.tick()
	var talks := sim.talks
	for villager in sim.villagers:
		check(talks.greeting(villager) != "", "everyone says something")
		for topic in Talks.ASKS.size():
			check(talks.answer(villager, topic as Talks.Topic) != "", "and answers: %s" % Talks.ASKS[topic])
	var who := sim.villagers[0]
	sim.bonds.bring_closer(who, sim.villagers[1], 1.0)
	check(talks.answer(who, Talks.Topic.PEOPLE).contains(sim.villagers[1].name) or sim.bonds.friends_of(who).size() > 2, "friends are named: %s" % talks.answer(who, Talks.Topic.PEOPLE))
	who.unpaid = 3
	check(talks.answer(who, Talks.Topic.WORK).contains("ค่าจ้าง"), "missing pay comes up")
	who.unpaid = 0
	who.mood = 0.0
	check(talks.callers(3)[0] == who, "the saddest is first in line")
	var before: int = who.memories.size()
	check(talks.can_cheer(who) and talks.cheer(who) != "" and who.memories.size() == before + 1, "cheered up")
	check(sim.memories.causes(who).any(func(cause: Dictionary) -> bool: return cause.text.contains("แวะมาคุย") and cause.effect > 0.0), "and remembers it")
	check(talks.cheer(who) == "" and who.memories.size() == before + 1, "once a day")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(not copy.talks.can_cheer(copy.villagers[0]), "saved")
	sim.memories.now += ceili(Simulation.DAY_SECONDS / Simulation.STEP)
	check(talks.can_cheer(who), "again tomorrow")


func test_names_over_heads_stay_small_and_quiet() -> void:
	var home := GameCamera3D.HOME_DISTANCE
	check(NameTags.strength(true, home) == 1.0 and NameTags.strength(false, home) == 0.0, "only heroes from the usual distance")
	check(NameTags.strength(false, 14.0) == 1.0 and NameTags.strength(true, 90.0) == 0.0, "everyone close by, nobody far away")
	NameTags.is_talking = true
	check(NameTags.strength(false, home) == 1.0, "everyone when talking")
	NameTags.is_talking = false
	NameTags.is_quiet = true
	check(NameTags.strength(true, 10.0) == 0.0, "none while building")
	NameTags.is_quiet = false
	NameTags.show_who = NameTags.Show.HEROES
	check(NameTags.strength(false, 10.0) == 0.0 and NameTags.strength(true, 10.0) == 1.0, "heroes only when asked")
	NameTags.show_who = NameTags.Show.NONE
	check(NameTags.strength(true, 10.0) == 0.0, "none when switched off")
	NameTags.show_who = NameTags.Show.EVERYONE
	check(SettingsPanel.TAGS.size() == NameTags.Show.size() and Foe.NAMES.size() == Foe.Kind.size(), "every choice has a name")


func test_shores_skip_zero_length_segments() -> void:
	# วงปิดที่มีท่อนสุดท้ายสั้นกว่า 2 * BEND ต้องไม่เติมจุดซ้ำท้ายแนว
	var small_loop := PackedVector2Array([Vector2(0, 0), Vector2(2, 0), Vector2(2, 2), Vector2(0, 2), Vector2(0, 0)])
	var rounded := Shores._rounded(small_loop)
	check(rounded.size() >= 4 and rounded[0].is_equal_approx(rounded[-1]), "a small rounded shore loop stays closed")
	for i in range(1, rounded.size()):
		check(rounded[i].distance_to(rounded[i - 1]) > 0.001, "rounded shore segment %d has positive length" % i)
	# ปูถนนหิน 9x5 หน้าศาลากลางแล้วคำนวณแนวริมน้ำต้องไม่มีท่อนยาว 0 และไม่มีคำเตือน
	for map_seed: int in [3, 5]:
		var sim := Simulation.new(Vector2i(64, 64), map_seed, false)
		var town := sim.town
		town.stock.capacity = 9000
		town.stock.add(Goods.Kind.STONE, 5000)
		var shores := Shores.new(town)
		var hall: Building = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.TOWN_HALL)[0]
		var fp := hall.footprint()
		var plaza: Array[Vector2i] = []
		for cell in Town.cells_in(Rect2i(fp.position.x - 3, fp.position.y + fp.size.y, 9, 5)):
			if town.check_cell(cell) == 0:
				plaza.append(cell)
		check(town.place_road(plaza, Streets.Way.COBBLE), "seed %d: 9x5 stone plaza in front of town hall is paved" % map_seed)
		shores.refresh()
		for wall in shores.walls:
			for i in range(1, wall.size()):
				check(wall[i].distance_to(wall[i - 1]) > 0.001, "seed %d: shore wall segment %d is non-zero" % [map_seed, i])
	# ท่อนยาว 0 ที่ป้อนตรงเข้า _paint ต้องถูกข้ามโดยไม่พัง
	var sim_direct := Simulation.new(Vector2i(32, 32), 1, false)
	var direct := Shores.new(sim_direct.town)
	direct.walls = [PackedVector2Array([Vector2(10, 10), Vector2(10, 10), Vector2(14, 10)])]
	direct._paint()
	var painted := false
	for i in range(0, direct._dots.size(), 2):
		if direct._dots[i] > 128:
			painted = true
			break
	check(painted, "_paint skips zero-length segment and still paints valid segments")


func test_plank_boardwalk_road() -> void:
	check(Streets.WAY_NAMES.has(Streets.Way.PLANKS), "plank boardwalk has a Thai name")
	check(GroundView.WAYS.has(Streets.Way.PLANKS), "plank boardwalk has ground paint settings")
	check(BuildBar.MAIN_ROADS.all(func(i: int) -> bool: return BuildController.ROADS[i][1] != Streets.Way.PLANKS), "the old wooden walk is gone from the menu")
	check(BuildBar.ROAD_NAMES.size() == BuildController.ROADS.size(), "build bar names match ROADS")
	check(ResourceLoader.exists("res://assets/ui/pictures/card_road_%d.png" % (BuildController.ROADS.size() - 1)), "plank boardwalk icon exists")
	# ทางเดินไม้โค้งขึ้นเนินต้องวางได้ บันทึกแล้วโหลดกลับมาเหมือนเดิม และไม่กลายเป็นลานหิน
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	var town := sim.town
	var world := sim.world
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.stock.add(Goods.Kind.STONE, 5000)
	var ramp_cells := Town.cells_in(Rect2i(Vector2i(6, 6), world.size - Vector2i(12, 12))).filter(func(q: Vector2i) -> bool:
		return world.terrain_at(q) == WorldMap.Terrain.SLOPE)
	check(not ramp_cells.is_empty(), "hilly seed 3 has a ramp to climb")
	var ramp: Vector2i = ramp_cells[0]
	var raw := PackedVector2Array([Vector2(ramp) - Vector2(2.2, 0.3), Vector2(ramp) + Vector2(0.1, 0.4), Vector2(ramp) + Vector2(2.2, -0.2)])
	var line := town.plan_line(raw, Streets.Way.PLANKS, 0.9)
	if town.check_path(line.cells()) != Town.BuildError.OK:
		# ถ้าแนวข้ามสิ่งกีดขวาง ลองแนวตรงตามทิศเนิน
		var up := world.uphill(ramp)
		var dir := Vector2(up if up != Vector2i.ZERO else Vector2i.RIGHT)
		line = town.plan_line(PackedVector2Array([Vector2(ramp) - dir * 1.5, Vector2(ramp), Vector2(ramp) + dir * 1.5]), Streets.Way.PLANKS, 0.9)
	check(town.lay_line(line), "curved plank boardwalk can be drawn on a slope")
	check(line.cells().all(func(cell: Vector2i) -> bool: return town.has_road(cell) and (town.is_water(cell) or town.way_of(cell) == Streets.Way.PLANKS)), "cells keep Way.PLANKS")
	# ตรวจว่า mesh 3D ของทางเดินไม้เกิดจริงและเกาะตามความสูงเนิน ไม่จมไม่ลอย
	var relief := Relief.new(town)
	var old_relief := Grid3D.relief
	Grid3D.relief = relief
	var bridges := BridgesView.new()
	bridges.setup(sim)
	var span: MeshInstance3D = bridges._spans.get(line)
	check(span != null and span.mesh != null, "an old wooden walk has grass along its sides")
	if span and span.mesh:
		var arrays := span.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		check(verts.size() > 100, "grass on both sides: %d verts" % verts.size())
		var worst_below := 0.0
		var worst_above := 0.0
		for v in verts:
			var ground := Grid3D.height_at(Vector2(v.x, v.z) / Grid3D.CELL)
			var dy := v.y - ground
			worst_below = minf(worst_below, dy)
			worst_above = maxf(worst_above, dy)
		# ปลายใบที่เอนออกไปทางลาดลงอยู่เหนือพื้นได้มากกว่าความสูงของกอ
		check(worst_below >= -0.35 and worst_above <= 0.70, "the grass follows the slope (%.2f .. %.2f)" % [worst_below, worst_above])
	bridges.free()
	Grid3D.relief = old_relief
	# บันทึกและโหลดกลับมาเหมือนเดิม
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.lines.size() == town.lines.size() and copy.town.lines[-1].way == Streets.Way.PLANKS, "Way.PLANKS road line survives save/load")
	# วางทางเดินไม้กว้าง 3x3 ต้องไม่กลายเป็นลานหิน
	var flat_world := WorldMap.new(Vector2i(24, 24), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, flat_world.size)):
		flat_world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var flat_town := Town.new(flat_world)
	flat_town.era = 1
	var block := Town.cells_in(Rect2i(8, 8, 3, 3))
	check(flat_town.place_road(block, Streets.Way.PLANKS), "3x3 plank road can be placed on grid")
	check(flat_town.street_kinds()[Vector2i(9, 9)] != Streets.Kind.PLAZA, "3x3 plank boardwalk does not become stone plaza")


func test_stepping_stones_and_brick_road() -> void:
	for way: Streets.Way in [Streets.Way.STEPS, Streets.Way.BRICK]:
		check(Streets.WAY_NAMES.has(way), "way %d has a name" % way)
		check(GroundView.WAYS.has(way), "way %d has ground settings" % way)
		check(not BuildController.ROADS.any(func(road: Array) -> bool: return road[1] == way), "way %d is only in old saves" % way)
	var world := WorldMap.new(Vector2i(24, 24), 2)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var town := Town.new(world)
	town.era = 1
	var steps_line := town.plan_line(PackedVector2Array([Vector2(4, 6), Vector2(8, 7), Vector2(12, 6)]), Streets.Way.STEPS, 0.9)
	check(town.lay_line(steps_line), "stepping stone path can be drawn")
	var brick_line := town.plan_line(PackedVector2Array([Vector2(4, 12), Vector2(10, 12)]), Streets.Way.BRICK, 1.05)
	check(town.lay_line(brick_line), "brick road can be drawn")
	# ตรวจ RoadPaint แยกช่อง b (แผ่นหิน) กับ a (อิฐ) ออกจากกัน
	var paint := RoadPaint.new(world.size, GroundView.PAD)
	paint.refresh({}, town.road_shape(), town.lines, town.is_water)
	var img := paint._image()
	var step_dot := Vector2i(paint._dot(Vector2(8, 7)).round())
	var brick_dot := Vector2i(paint._dot(Vector2(7, 12)).round())
	var sc := img.get_pixelv(step_dot)
	var bc := img.get_pixelv(brick_dot)
	check(sc.r > 0.4 and sc.b < 0.1 and sc.g < 0.1, "old stones in grass are painted as a dirt path")
	check(bc.r > 0.5 and bc.g > 0.9 and bc.b < 0.1, "an old flagstone road is painted as the town street")
	# บันทึกและโหลดกลับมาเหมือนเดิม
	var copy := Town.new(world)
	copy.load_data(town.to_data())
	check(copy.way_of(steps_line.cells()[0]) == Streets.Way.STEPS and copy.way_of(brick_line.cells()[0]) == Streets.Way.BRICK, "STEPS and BRICK survive save/load")


func test_world_props_pack_one() -> void:
	var pack: Array[StringName] = [Decor.FENCE_WOOD, Decor.FENCE_STONE, Decor.PLANTER, Decor.ROSE_ARCH, Decor.SIGNPOST, Decor.BARRELS]
	for kind in pack:
		check(Decor.NAMES.has(kind) and Decor.COSTS.has(kind) and Decor.HINTS.has(kind), "prop %s metadata complete" % kind)
		check(Decor.BEAUTY[kind] >= 0.010 and Decor.BEAUTY[kind] <= 0.015, "prop %s beauty in 0.010..0.015" % kind)
		check(PropsView.decor_mesh(kind) != null, "prop %s loads 3D mesh" % kind)
		check(ResourceLoader.exists("res://assets/ui/pictures/card_%s.png" % kind), "prop %s icon exists" % kind)
	# ลากวางรั้วไม้ต่อกันเป็นแนว ต้องหันตามแนวที่ลากและคนเดินผ่านได้ไม่ติดรั้ว
	var sim := Simulation.new(Vector2i(32, 32), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.stock.capacity = 5000
	sim.town.stock.add(Goods.Kind.WOOD, 500)
	sim.town.stock.add(Goods.Kind.STONE, 500)
	var build := BuildController.new()
	var mouse := [Vector2(10.0, 10.0)]
	build.sim = sim
	build.pick = func() -> Vector2i: return Vector2i(mouse[0].round())
	build.pick_point = func() -> Vector2: return mouse[0]
	build.select_tool(BuildController.Tool.DECOR, Decor.FENCE_WOOD)
	build._process(0.1)
	build._press()
	for step in range(1, 5):
		mouse[0] = Vector2(10.0 + step, 10.0)
		build._process(0.1)
	build._release()
	check(sim.town.decor_at(Vector2i(10, 10)) == Decor.FENCE_WOOD and sim.town.decor_at(Vector2i(13, 10)) == Decor.FENCE_WOOD, "fences drag continuously along line")
	check(absf(sim.town.decor_yaw(Vector2i(12, 10))) < 0.1, "horizontal dragged fence faces along east-west line")
	# คนต้องเดินข้ามแนวรั้วได้ไม่ติด
	var route := sim.pathfinder.find_path(Vector2i(12, 8), Vector2i(12, 12))
	check(not route.is_empty(), "villagers are never blocked by fences")
	build.free()


func test_villager_initiatives() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var town := sim.town
	town.stock.capacity = 5000
	for k: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.ALE]:
		town.stock.add(k, 400)
	sim.initiatives.enabled = true
	# ปูถนนหลักหน้าศาลากลาง แล้วตั้งบ้านที่ยังไม่ติดถนนห่างออกไป 3 ช่อง
	var c := sim.world.size / 2
	town.place_road([Vector2i(c.x, c.y + 2), Vector2i(c.x + 1, c.y + 2), Vector2i(c.x + 2, c.y + 2)] as Array[Vector2i])
	var lone := town.place_building(BuildingTypes.COTTAGE, Vector2i(c.x + 6, c.y + 2))
	check(lone != null and not lone.on_road, "isolated cottage starts off-road")
	# ชาวบ้านถางทางดินไปหาบ้านที่ไม่ติดถนนเอง ไม่ต้องขอ
	sim.initiatives.tick(Initiatives.CLEAR_TICKS, 0.1)
	check(lone.on_road, "villagers clear a path to an off-road cottage")
	# ทดสอบการห้าม (veto) และการบันทึก/โหลด
	var farm := town.place_building(BuildingTypes.FARM, Vector2i(c.x - 5, c.y + 2))
	town.place_road([Vector2i(c.x - 1, c.y + 2), Vector2i(c.x - 2, c.y + 2)] as Array[Vector2i])
	check(farm != null, "existing farm placed for near-duplicate test")
	# เพิ่มคนและลดอาหารให้ชาวบ้านเสนอสร้างไร่เพิ่มพร้อมอธิบายเหตุผลที่สร้างใกล้ของเดิม
	for i in 12:
		sim.take_in()
	town.stock.spend({Goods.Kind.CROPS: town.stock.amount(Goods.Kind.CROPS) - 5})
	check(sim.initiatives.propose_now(), "villager proposes next town need")
	var pending_kind := int(sim.initiatives.pending.kind)
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.initiatives.enabled and int(copy.initiatives.pending.kind) == pending_kind, "pending villager initiative survives save/load")
	sim.initiatives.veto()
	check(sim.initiatives.pending.is_empty(), "player can veto villager proposal")
	# ตรวจ UI panel เปิดและปิดตามข้อเสนอได้โดยไม่พัง
	var panel := InitiativePanel.new()
	panel.setup(sim)
	check(not panel.visible, "panel hides when no proposal pending")
	panel.free()


func test_fishery_and_fish() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	# สร้างสระน้ำใกล้ศูนย์กลางเมือง
	var c := sim.world.size / 2
	for x in range(c.x + 4, c.x + 12):
		for y in range(c.y - 3, c.y + 5):
			sim.world.set_terrain(Vector2i(x, y), WorldMap.Terrain.WATER)
	sim.leisure.map_loaded()
	var town := sim.town
	town.stock.add(Goods.Kind.WOOD, 100)
	# วางไกลน้ำต้องไม่ผ่านและได้ NO_SHORE
	check(town.check_building(BuildingTypes.FISHERY, Vector2i(4, 4)) == Town.BuildError.NO_SHORE, "fishery rejected far from water")
	# วางติดน้ำพร้อมถนนต้องผ่าน
	var road: Array[Vector2i] = []
	for x in range(c.x, c.x + 3):
		road.append(Vector2i(x, c.y + 2))
	town.place_road(road)
	var hut := town.place_building(BuildingTypes.FISHERY, Vector2i(c.x + 2, c.y))
	check(hut != null and hut.connected, "fishery stands beside water")
	check(hut.efficiency >= 0.35 and hut.efficiency <= 1.0, "fishery efficiency reflects nearby water")
	var spots := Production.fishing_spots(town, hut.footprint())
	check(not spots.is_empty() and spots.all(func(cell: Vector2i) -> bool: return Leisure.water_beside(town, cell) != Vector2i.ZERO), "fishing spots all face open water")
	check(Seasons.growth(BuildingTypes.FISHERY, Seasons.Kind.WINTER) < Seasons.growth(BuildingTypes.FISHERY, Seasons.Kind.SUMMER), "winter catch is lower than summer")
	# ชาวบ้านไปจับปลาและส่งเข้าคลัง
	hut.ready = 20.0
	check(_comes(sim, 6000, func() -> bool: return town.stock.amount(Goods.Kind.FISH) > 0), "fish enters stockpile")
	# กินปลาได้จริง และเมื่อมีอาหารครบ 3 ชนิดขึ้นไปจะได้ความทรงจำ VARIED_MEAL
	town.stock.add(Goods.Kind.FISH, 20)
	town.stock.add(Goods.Kind.CROPS, 20)
	town.stock.add(Goods.Kind.MEAT, 20)
	town.stock.spend({Goods.Kind.BREAD: town.stock.amount(Goods.Kind.BREAD)} as Dictionary[int, int])
	var eater := sim.villagers[0]
	eater.hunger = 0.85
	var fish_before := town.stock.amount(Goods.Kind.FISH)
	var varied_seen := _comes(sim, 3000, func() -> bool:
		return eater.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.VARIED_MEAL))
	check(varied_seen, "eating with varied foods grants VARIED_MEAL memory")
	# ล้างอาหารอื่นเหลือแต่ปลาเพื่อพิสูจน์ว่ากินปลาประทังหิวได้จริง
	town.stock.spend({Goods.Kind.CROPS: town.stock.amount(Goods.Kind.CROPS), Goods.Kind.MEAT: town.stock.amount(Goods.Kind.MEAT)} as Dictionary[int, int])
	fish_before = town.stock.amount(Goods.Kind.FISH)
	eater.hunger = 0.85
	check(_comes(sim, 3000, func() -> bool: return town.stock.amount(Goods.Kind.FISH) < fish_before), "villager eats fish directly")
	# บันทึกและโหลดกลับมาเหมือนเดิม
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.count_of(BuildingTypes.FISHERY) == 1 and copy.town.stock.amount(Goods.Kind.FISH) == town.stock.amount(Goods.Kind.FISH), "fishery and fish stock survive save/load")


func test_orchard_and_fruit() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var town := sim.town
	town.stock.add(Goods.Kind.WOOD, 100)
	var c := sim.world.size / 2
	town.place_road([Vector2i(c.x, c.y + 2), Vector2i(c.x + 1, c.y + 2), Vector2i(c.x + 2, c.y + 2)] as Array[Vector2i])
	var orchard := town.place_building(BuildingTypes.ORCHARD, Vector2i(c.x + 2, c.y - 1))
	check(orchard != null and orchard.connected and orchard.size == 3, "orchard 3x3 placed and connected")
	# ออกผลดกช่วงฤดูร้อน/ใบไม้ร่วง และพักต้นฤดูหนาว
	check(Seasons.growth(BuildingTypes.ORCHARD, Seasons.Kind.AUTUMN) > Seasons.growth(BuildingTypes.ORCHARD, Seasons.Kind.SPRING), "orchard peaks in autumn")
	check(is_zero_approx(Seasons.growth(BuildingTypes.ORCHARD, Seasons.Kind.WINTER)), "orchard dormant in winter")
	sim._production.season = Seasons.Kind.WINTER
	orchard.ready = 0.0
	sim._production.tick(10.0)
	check(is_zero_approx(orchard.ready), "no fruit grows in winter")
	sim._production.season = Seasons.Kind.AUTUMN
	sim._production.tick(10.0)
	check(orchard.ready > 2.0, "fruit grows rapidly in autumn")
	# เก็บผลไม้เข้าคลังและกินได้จริง
	orchard.ready = 20.0
	check(_comes(sim, 6000, func() -> bool: return town.stock.amount(Goods.Kind.FRUIT) > 0), "fruit enters stockpile")
	orchard.ready = 0.0
	sim._production.season = Seasons.Kind.WINTER
	town.stock.add(Goods.Kind.FRUIT, 20)
	town.stock.spend({Goods.Kind.CROPS: town.stock.amount(Goods.Kind.CROPS), Goods.Kind.MEAT: town.stock.amount(Goods.Kind.MEAT),
		Goods.Kind.BREAD: town.stock.amount(Goods.Kind.BREAD), Goods.Kind.FISH: town.stock.amount(Goods.Kind.FISH)} as Dictionary[int, int])
	var before := town.stock.amount(Goods.Kind.FRUIT)
	var meals_before := sim.villagers[0].meals
	sim.villagers[0].hunger = 0.85
	check(_comes(sim, 3000, func() -> bool: return sim.villagers[0].meals > meals_before and town.stock.amount(Goods.Kind.FRUIT) < before), "villager eats fruit")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.count_of(BuildingTypes.ORCHARD) == 1 and copy.town.stock.amount(Goods.Kind.FRUIT) == town.stock.amount(Goods.Kind.FRUIT), "orchard and fruit survive save/load")


func test_world_props_pack_two_and_story_props() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var town := sim.town
	town.set_era(1)
	town.stock.capacity = 500
	town.stock.add(Goods.Kind.WOOD, 200)
	town.stock.add(Goods.Kind.STONE, 200)
	var pack2: Array[StringName] = [Decor.VEGETABLES, Decor.BEEHIVE, Decor.LAUNDRY, Decor.FIREWOOD, Decor.CRATES, Decor.WAGON]
	for i in pack2.size():
		var kind := pack2[i]
		check(Decor.NAMES.has(kind) and Decor.BEAUTY[kind] >= 0.010 and Decor.BEAUTY[kind] <= 0.015, "pack2 metadata valid: %s" % kind)
		check(PropsView.decor_mesh(kind) != null, "pack2 mesh loads: %s" % kind)
		check(Kit.picture("card_" + String(kind)) != null, "pack2 card icon exists: %s" % kind)
		var cell := Vector2i(8 + i * 2, 10)
		check(town.place_decor(kind, cell), "pack2 decor placed: %s" % kind)
		check(sim.pathfinder.is_walkable(cell), "villagers can walk past pack2 decor: %s" % kind)
	# ตรวจของเล่าเรื่องที่ขึ้นเองตามอาคาร (ง4): ทั่งข้างโรงตีเหล็ก กองฟืนข้างโรงตัดไม้ ถังข้างโรงเตี๊ยม ลังข้างคลังตามปริมาณของ
	var empty_stock := Stockpile.new(100)
	for k: Goods.Kind in Goods.Kind.values():
		if empty_stock.amount(k) > 0:
			empty_stock.spend({k: empty_stock.amount(k)} as Dictionary[int, int])
	check(PropsView.stock_crate_count(empty_stock) == 0, "empty storehouse spawns 0 crate clusters")
	empty_stock.add(Goods.Kind.WOOD, 40)
	var low_crates := PropsView.stock_crate_count(empty_stock)
	for k: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS, Goods.Kind.MEAT, Goods.Kind.BREAD]:
		empty_stock.add(k, 100)
	var high_crates := PropsView.stock_crate_count(empty_stock)
	check(low_crates >= 1 and high_crates > low_crates and high_crates == 5, "storehouse crates scale with stockpile fullness: %d -> %d" % [low_crates, high_crates])
	for story_kind: StringName in [&"story_anvil", &"story_firewood", &"story_barrels", &"story_crates"]:
		check(PropsView._yard_mesh(story_kind) != null, "story prop mesh loads: %s" % story_kind)
	var c := sim.world.size / 2
	town.place_building(BuildingTypes.STOREHOUSE, Vector2i(c.x + 5, c.y))
	town.place_building(BuildingTypes.SMITHY, Vector2i(c.x - 6, c.y))
	town.place_building(BuildingTypes.WOODCUTTER, Vector2i(c.x - 6, c.y + 4))
	town.place_building(BuildingTypes.TAVERN, Vector2i(c.x + 5, c.y + 5))
	var props_view := PropsView.new()
	props_view.setup(sim)
	check(props_view.furnished.size() > 0, "auto storytelling props populate yards around buildings")
	props_view.free()


func test_theater_evening_venue() -> void:
	var sim := _open_town(1)
	sim.raids.peaceful = true
	var town := sim.town
	town.stock.add(Goods.Kind.WOOD, 100)
	town.stock.add(Goods.Kind.STONE, 100)
	town.stock.add(Goods.Kind.CLOTH, 20)
	# ไม่มีเอลในคลัง โรงละครยังต้องเปิดให้ชาวบ้านมาดูละครตอนเย็นได้
	town.stock.spend({Goods.Kind.ALE: town.stock.amount(Goods.Kind.ALE)} as Dictionary[int, int])
	var home: Building = town.buildings.values().filter(func(b: Building) -> bool: return b.type == BuildingTypes.COTTAGE)[0]
	var theater := _place(sim, BuildingTypes.THEATER, home.origin)
	check(theater != null and theater.connected and theater.size == 3, "theater 3x3 placed and connected")
	check(Kit.picture(&"card_theater") != null, "theater card icon exists")
	check(sim.surroundings.cheers_of(home.id).has(BuildingTypes.THEATER), "theater cheers nearby homes")
	# เดินเวลาเข้าช่วงเย็นและให้ชาวบ้านมาชมการแสดงโดยไม่ต้องใช้เอล
	var seen_guest := _comes(sim, 8000, func() -> bool:
		return sim.villagers.any(func(v: Villager) -> bool:
			return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.THEATER_NIGHT)))
	check(seen_guest, "villagers attend evening shows at the theater without ale")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.count_of(BuildingTypes.THEATER) == 1, "theater survives save/load")


func test_redesigned_stone_roads_and_cottage_gardens() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 7, false)
	var town := sim.town
	for cell in Town.cells_in(Rect2i(8, 25, 20, 12)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 500)
	town.stock.add(Goods.Kind.STONE, 500)
	var steps_line := town.plan_line(PackedVector2Array([Vector2(10, 27), Vector2(14, 28), Vector2(18, 27)]), Streets.Way.STEPS, 0.72)
	check(town.lay_line(steps_line), "curved 3D stepping stones line lays cleanly")
	var flag_line := town.plan_line(PackedVector2Array([Vector2(10, 31), Vector2(19, 31)]), Streets.Way.BRICK, 0.85)
	check(town.lay_line(flag_line), "European flagstone road line lays cleanly")
	check(town.place_road([Vector2i(22, 27), Vector2i(23, 27), Vector2i(24, 27)] as Array[Vector2i], Streets.Way.STEPS), "grid stepping stones lay cleanly")
	var relief := Relief.new(town)
	var old_relief := Grid3D.relief
	Grid3D.relief = relief
	var bridges := BridgesView.new()
	bridges.setup(sim)
	var steps_span: MeshInstance3D = bridges._spans.get(steps_line)
	var flag_span: MeshInstance3D = bridges._spans.get(flag_line)
	check(steps_span != null and steps_span.mesh != null, "grass beside an old stepping stone path")
	check(flag_span != null and flag_span.mesh != null, "grass beside an old flagstone road")
	check(bridges._grid_planks != null and bridges._grid_planks.mesh != null, "and beside old stones on the grid")
	if steps_span and steps_span.mesh:
		var s_verts: PackedVector3Array = steps_span.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(s_verts.size() > 120, "tufts along the stones: %d verts" % s_verts.size())
	if flag_span and flag_span.mesh:
		var f_verts: PackedVector3Array = flag_span.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(f_verts.size() > 80, "tufts along the street: %d verts" % f_verts.size())
	bridges.free()
	Grid3D.relief = old_relief
	# ตรวจสวนข้างบ้านทั้ง 3 แบบ (A ขอบหินมอสส์, B แปลงผักท่อนไม้, C สวนรั้วกิ่งไม้สาน)
	for i in 3:
		var kind: StringName = [Decor.PLANTER, Decor.VEGETABLES, Decor.WATTLE_GARDEN][i]
		var cell := Vector2i(12 + i * 2, 34)
		check(town.place_decor(kind, cell), "cottage garden placed: %s" % kind)
		check(sim.pathfinder.is_walkable(cell), "villagers walk cleanly around cottage garden: %s" % kind)
		var mesh := PropsView.decor_mesh(kind)
		check(mesh != null, "cottage garden 3D mesh loads: %s" % kind)
		if mesh:
			check(mesh.get_aabb().position.y < -0.15, "cottage garden has buried slope skirt: %s (min_y=%.2f)" % [kind, mesh.get_aabb().position.y])
		check(PropsView.decor_material(kind) != null, "cottage garden custom shader material loads: %s" % kind)
		check(Kit.picture("card_" + String(kind)) != null, "cottage garden card icon loads: %s" % kind)
	check(Kit.picture(&"card_road_1") != null and Kit.picture(&"card_road_2") != null, "redesigned road icons load")


func test_fog_of_war_scouts_and_community_plaza() -> void:
	var sim := Simulation.new(Vector2i(48, 48), 7, false)
	var town := sim.town
	for cell in Town.cells_in(Rect2i(8, 28, 20, 10)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 500)
	town.stock.add(Goods.Kind.STONE, 500)
	town.stock.add(Goods.Kind.CLOTH, 50)
	sim.trade.earn(200)
	# 1) ตรวจ Fog of War: นอกเขตเริ่มต้นถูกเมฆบัง และแผนที่ต้องยังไม่เปิดระหว่างคณะเดินทางจนกว่าจะกลับมา!
	sim.fog.set_enabled(true)
	check(sim.fog.is_explored(Vector2i(24, 24)), "starting village clearing is explored")
	check(sim.fog.is_unseen(Vector2i(24, 4)), "distant wilderness starts shrouded in thick clouds")
	var ratio_before := sim.fog.total_explored_ratio()
	# ปรับนิสัยเพื่อยืนยันว่าคนกล้าหาญยอมไปง่ายกว่าคนขี้กลัว
	sim.villagers[0].traits.assign([Traits.Kind.BRAVE, Traits.Kind.DILIGENT])
	sim.villagers[1].traits.assign([Traits.Kind.TIMID, Traits.Kind.LAZY])
	var cands_low := sim.fog.candidates(6)
	var brave_entry: Dictionary = cands_low.filter(func(d: Dictionary) -> bool: return int(d.id) == sim.villagers[0].id)[0]
	var timid_entry: Dictionary = cands_low.filter(func(d: Dictionary) -> bool: return int(d.id) == sim.villagers[1].id)[0]
	check(bool(brave_entry.willing), "brave villager volunteers at low bounty")
	check(not bool(timid_entry.willing), "timid villager refuses dangerous scouting at low bounty")
	var purse_before := sim.villagers[0].purse
	var coins_before := sim.trade.coins
	var res := sim.fog.dispatch(0, [sim.villagers[0].id] as Array[int], 12)
	check(bool(res.ok), "scout expedition dispatches north cleanly")
	check(sim.trade.coins < coins_before, "30% upfront deposit deducted on dispatch")
	# เดินไปกลางทาง: แผนที่ต้องยังไม่เปิดจนกว่าคณะจะกลับถึงหมู่บ้าน!
	for i in 10:
		sim.fog.tick(i * 5, 0.5)
	check(not sim.fog.missions.is_empty(), "mission still in transit midway")
	check(is_equal_approx(sim.fog.total_explored_ratio(), ratio_before), "map does NOT open before scouts return home")
	# รอจนคณะสำรวจกลับมาถึงบ้าน
	for i in 600:
		sim.fog.tick(50 + i * 5, 0.25)
		if sim.fog.missions.is_empty():
			break
	check(sim.fog.missions.is_empty(), "scout mission returned safely")
	check(sim.fog.total_explored_ratio() > ratio_before, "map opens AFTER scouts return with field journal")
	check(sim.villagers[0].purse > purse_before, "scout receives bounty into personal purse on return")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.fog.enabled and is_equal_approx(copy.fog.total_explored_ratio(), sim.fog.total_explored_ratio()), "fog of war survives save/load")
	# 2) ตรวจพร็อพตกแต่งลานชุมชน 5 ชิ้นใหม่ (กระดานประกาศอาชีพ แผงตลาด ซุ้มธง กองไฟ อนุสาวรีย์ผู้กล้า)
	var plaza_props: Array[StringName] = [Decor.NOTICE_BOARD, Decor.MARKET_STALL, Decor.FESTIVAL_ARCH, Decor.CAMPFIRE, Decor.HERO_STATUE]
	for i in plaza_props.size():
		var kind := plaza_props[i]
		var cell := Vector2i(10 + i * 2, 33)
		check(town.place_decor(kind, cell), "plaza prop placed: %s" % kind)
		check(sim.pathfinder.is_walkable(cell), "villagers walk past plaza prop: %s" % kind)
		var mesh := PropsView.decor_mesh(kind)
		check(mesh != null, "plaza prop 3D mesh loads: %s" % kind)
		if mesh:
			check(mesh.get_aabb().position.y < -0.10, "plaza prop grounded for slopes: %s (min_y=%.2f)" % [kind, mesh.get_aabb().position.y])
		check(Kit.picture("card_" + String(kind)) != null, "plaza prop card icon loads: %s" % kind)


func test_supply_demand_market_and_warehouse_overflow() -> void:
	# 1) กฎ 4 จตุภาคของ Supply × Demand (อิงเศรษฐศาสตร์จริง)
	var m_scarce_hot := Market.multiplier_from(2.0, 0.12, 1.1)
	var m_boom_high := Market.multiplier_from(2.0, 1.45, 1.1)
	var m_scarce_cold := Market.multiplier_from(0.22, 0.12, 1.0)
	var m_glut := Market.multiplier_from(0.22, 1.80, 1.0)
	check(m_scarce_hot > m_boom_high, "scarce+high-demand beats high-supply+high-demand (%.2f > %.2f)" % [m_scarce_hot, m_boom_high])
	check(m_boom_high > 1.15, "high-supply + high-demand still stays expensive (%.2f)" % m_boom_high)
	check(m_scarce_cold < 0.85, "scarce + low-demand stays cheap (%.2f)" % m_scarce_cold)
	check(m_glut < m_scarce_cold, "glut is cheaper than scarce+low-demand (%.2f < %.2f)" % [m_glut, m_scarce_cold])
	# 2) ระบบรับของล้นคลังแบบมีเพดาน (ไม่รับไม่จำกัด) และแรงกดดันราคาเมื่อคนแห่ขาย
	var sim := Simulation.new(Vector2i(40, 40), 17)
	sim.market.spot_pay_enabled = true
	var stock := sim.town.stock
	stock.allow_overflow = true
	var cap := stock.capacity
	var ovf_cap := stock.overflow_cap()
	check(ovf_cap > cap and ovf_cap < cap * 2, "overflow cap is strictly above capacity yet bounded (%d -> %d)" % [cap, ovf_cap])
	var price_before := sim.market.buy_unit_price(Goods.Kind.WOOD)
	# เติมไม้จนเต็มความจุปกติ แล้วให้ชาวบ้านส่งของเพิ่มจนล้นคลัง
	stock.add(Goods.Kind.WOOD, cap)
	check(stock.amount(Goods.Kind.WOOD) == cap and not stock.is_overflowing(Goods.Kind.WOOD), "normal add stops at capacity")
	var v := sim.villagers[0]
	var purse0 := v.purse
	var accepted1 := stock.deliver(Goods.Kind.WOOD, 12)
	check(accepted1 == 12 and stock.is_overflowing(Goods.Kind.WOOD) and stock.overflow_amount(Goods.Kind.WOOD) == 12, "deliver accepts overflow above capacity")
	var paid1 := sim.market.record_delivery(v, Goods.Kind.WOOD, accepted1)
	check(paid1 > 0 and v.purse == purse0 + paid1, "spot pay credits villager purse on delivery")
	var price_after_flood := sim.market.buy_unit_price(Goods.Kind.WOOD)
	check(price_after_flood < price_before, "repeated selling + overflow lowers spot buy price (%.2f -> %.2f)" % [price_before, price_after_flood])
	# รับจนเต็มเพดานล้นแล้วต้องไม่รับต่อ (ไม่ล้นไม่จำกัด!)
	stock.deliver(Goods.Kind.WOOD, 999)
	check(stock.amount(Goods.Kind.WOOD) == ovf_cap, "overflow stops cleanly at bounded overflow_cap")
	check(stock.deliver(Goods.Kind.WOOD, 5) == 0, "no more accepted once overflow_cap is reached")
	# 3) ทดสอบล้นหลายชนิดพร้อมกันครบทั้ง 12 ชนิด และตรวจโหลดโมเดล 3D กองล้นครบทั้ง 12 ชนิด!
	for k: int in Goods.Kind.values():
		var kind := k as Goods.Kind
		stock.deliver(kind, ovf_cap)
		var prop_id: StringName = PropsView.OVERFLOW_PROPS[kind]
		var mesh := PropsView.decor_mesh(prop_id)
		check(mesh != null, "overflow 3D mesh loads for %s" % Goods.NAMES[kind])
		if mesh:
			check(mesh.get_aabb().position.y < -0.10, "overflow mesh grounded for slopes: %s" % Goods.NAMES[kind])
	check(stock.overflowing_kinds().size() == Goods.Kind.size(), "all 12 goods kinds tracked as overflowing simultaneously")
	check(PropsView.overflow_signature(stock) != 0, "PropsView detects active multi-goods overflow signature")
	# 4) ดีมานด์-ซัพพลายของอาชีพและภารกิจสำรวจ
	sim.zones.mark(Rect2i(14, 14, 4, 4), Goods.Kind.WOOD)
	var job_mult := sim.market.job_wage_multiplier(Goods.Kind.WOOD)
	check(job_mult >= Market.MIN_JOB_MULT and job_mult <= Market.MAX_JOB_MULT, "job wage multiplier stays in economic bounds (%.2f)" % job_mult)
	sim.fog.set_enabled(true)
	var q := sim.market.scout_bounty_quote(0)
	check(int(q.recommended) >= 4 and float(q.multiplier) >= Market.MIN_QUEST_MULT, "scout quest bounty quote computes cleanly")
	# 5) บันทึก/โหลดสถานะตลาดได้ครบโดยไม่มี error
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.market.spot_pay_enabled and copy.market.daily_purchases == sim.market.daily_purchases, "market state survives save/load")


func _new_foggy_town() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	sim.fog.set_enabled(true)
	sim.trade.earn(200)
	return sim


func _camp_in_fog(sim: Simulation) -> Pack:
	# วางไว้บนเส้นทางเหนือ เลยเขตที่เปิดแล้ว
	var pack := Pack.new()
	pack.id = 900
	pack.count = 4
	pack.came = -100000
	for cell in sim.fog._plan_route(0):
		if sim.fog.is_hidden(cell):
			pack.spot = cell
			break
	sim.packs.packs.append(pack)
	return pack


func test_scouts_really_leave_and_report_packs() -> void:
	var sim := _new_foggy_town()
	var pack := _camp_in_fog(sim)
	sim.packs._look(pack, true)
	check(not pack.seen, "a pack in the fog stays unknown even with tracks")
	var ids: Array[int] = [sim.villagers[0].id, sim.villagers[1].id]
	var many := sim.villagers.size()
	check(bool(sim.fog.dispatch(0, ids, 12).ok), "scouts set out")
	for i in 400:
		sim.tick()
		if sim.villagers.size() == many - 2:
			break
	check(sim.villagers.size() == many - 2 and sim.residents().size() == many, "scouts leave the town but still belong to it")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.fog.missions.size() == 1 and copy.residents().size() == many, "a mission under way survives save/load")
	for town: Simulation in [sim, copy]:
		for i in 2000:
			town.tick()
			if town.fog.missions.is_empty():
				break
		check(town.fog.missions.is_empty() and town.residents().size() == town.villagers.size(), "scouts come home")
		check(town.packs.find(900) == null or town.packs.find(900).seen, "the report makes the pack known")
		check(town.fog.last_report.sightings.any(func(s: Dictionary) -> bool: return s.kind == &"pack"), "the report names the pack")


func test_fog_follows_the_town() -> void:
	var sim := _new_foggy_town()
	var hidden := Town.NOWHERE
	for cell in Town.cells_in(Rect2i(4, 4, 56, 56)):
		if sim.fog.is_hidden(cell) and sim.town.check_cell(cell) == Town.BuildError.OK:
			hidden = cell
			break
	check(sim.town.check_building(BuildingTypes.FARM, hidden) == Town.BuildError.IN_FOG, "nothing is built in the fog")
	check(sim.check_decor(Decor.SEAT, hidden) == Town.BuildError.IN_FOG, "no decor in the fog")
	check(sim.town.check_path([hidden] as Array[Vector2i]) == Town.BuildError.IN_FOG, "no road in the fog")
	# เมืองจากไฟล์เก่าที่ไม่มีข้อมูลหมอก
	sim.fog.enabled = false
	sim.town.place_road([hidden] as Array[Vector2i])
	var data := sim.to_data()
	data.erase("fog")
	var old := Simulation.from_data(data)
	old.fog.set_enabled(true)
	check(old.fog.is_explored(hidden), "an older town is not swallowed by the fog")


func test_goods_sold_are_not_paid_twice() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 17)
	sim.market.spot_pay_enabled = true
	var who := sim.villagers[0]
	who.labor = 1.0
	sim.market.record_delivery(who, Goods.Kind.WOOD, WorkSystem.LOAD)
	check(is_zero_approx(sim.wages.due_of(who)), "goods already sold earn no evening wage")
	who.labor = 3.0
	check(sim.wages.due_of(who) > 0.0, "other work still earns a wage")
	sim.trade.coins = 0
	who.sold = 0.0
	for i in 10:
		sim.market.record_delivery(who, Goods.Kind.WOOD, WorkSystem.LOAD)
	check(sim.trade.coins == 0 and who.sold < 10.0, "a town without coins owes the wage instead")


func test_initiative_switch_is_remembered() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 17)
	sim.initiatives.set_auto_act(false)
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(not copy.initiatives.auto_act, "the switch stays off after loading")
	check("auto_act = true" not in FileAccess.get_file_as_string("res://view/main.gd"), "the game does not turn it back on")


func test_every_trade_has_a_hero_path() -> void:
	for trade: int in Goods.Kind.values():
		check(Heroes.FROM_TRADE.has(trade), "a master of trade %d can become a hero" % trade)


## ระบายต้นไม้ด้วยพู่กัน ถอนได้เฉพาะที่ปลูกเอง และไม่ทับสิ่งที่ผู้เล่นวางไว้
func test_player_paints_trees() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 3)
	var world := sim.world
	for cell in Town.cells_in(Rect2i(2, 2, 34, 12)):
		world.set_terrain(cell, WorldMap.Terrain.GRASS)
	world.set_terrain(Vector2i(10, 5), WorldMap.Terrain.FOREST)
	check(sim.town.place_road([Vector2i(7, 5)] as Array[Vector2i]), "a road to paint around")
	var build := BuildController.new()
	var mouse := [Vector2i(5, 5)]
	build.sim = sim
	build.pick = func() -> Vector2i: return mouse[0]
	build.select_tool(BuildController.Tool.TREES)
	build.brush = 1
	build._process(0.1)
	check(build.problem_text() == "" and build.marks().size() == 1, "open meadow can be planted")
	var stock := sim.town.stock.amount(Goods.Kind.WOOD)
	build._press()
	mouse[0] = Vector2i(12, 5)
	build._process(0.1)
	build._release()
	check(range(5, 13).all(func(x: int) -> bool: return x == 7 or world.terrain_at(Vector2i(x, 5)) == WorldMap.Terrain.FOREST), "trees follow a fast brush")
	check(sim.town.has_road(Vector2i(7, 5)) and world.terrain_at(Vector2i(7, 5)) == WorldMap.Terrain.GRASS, "the road stays clear")
	check(sim.town.stock.amount(Goods.Kind.WOOD) == stock, "planting is free")
	check(world.remaining_at(Vector2i(5, 5)) == Groves.YIELD and world.remaining_at(Vector2i(10, 5)) == WorldMap.YIELDS[WorldMap.Terrain.FOREST], "planted trees give little wood, the old forest is untouched")
	sim.groves.lift(Town.cells_in(Rect2i(5, 5, 8, 1)))
	check(world.terrain_at(Vector2i(5, 5)) == WorldMap.Terrain.GRASS and world.terrain_at(Vector2i(10, 5)) == WorldMap.Terrain.FOREST, "only planted trees are lifted")
	check(sim.regrowth.count() == 0, "lifted trees do not come back")
	build.free()


## หมวดทางเดินมีสามแบบ ทางขอนไม้ ทางหินฝังหญ้า และทางขอบไม้ของเซฟเก่ากลายเป็นทางดิน ขนาดเปลี่ยนด้วย R
func test_the_road_menu_is_short() -> void:
	check(BuildBar.MAIN_ROADS.map(func(i: int) -> int: return BuildController.ROADS[i][1]) == [Streets.Way.PATH, Streets.Way.BOARDS, Streets.Way.COBBLE], "dirt, wood and stone")
	check(Streets.look_of(Streets.Way.LOGS) == Streets.Way.PATH and Streets.look_of(Streets.Way.PLANKS) == Streets.Way.PATH, "log edges and half logs became plain dirt")
	for way: Streets.Way in Streets.LOOKS:
		check(GroundView.WAYS[way] == GroundView.WAYS[Streets.look_of(way)], "an old road looks like the new one")
	var build := BuildController.new()
	build.sim = Simulation.new(Vector2i(40, 40), 3)
	build.pick = func() -> Vector2i: return Vector2i(5, 5)
	var key := InputEventKey.new()
	key.pressed = true
	key.physical_keycode = KEY_R
	for wanted: Array in [[0, 1.0, 1], [1, 1.0, 1], [2, 1.0, 1]]:
		build.road_size = 1
		build.select_road(wanted[0])
		check(is_equal_approx(build.line_width, wanted[1]) and build.road_width == wanted[2], "road %d starts narrow" % wanted[0])
		build._unhandled_input(key)
		check(build.road_choice == wanted[0] and build.road_width == 2 and build.line_width > 1.5, "R makes road %d wider" % wanted[0])
		build._unhandled_input(key)
		check(build.road_width == 3, "and wider")
	check(build.line_width == 0.0, "the widest stone is a plaza laid on the grid")
	build._unhandled_input(key)
	check(build.road_width == 1, "then back to narrow")
	build.free()


## บ้านริมถนนต่อเติมสูงขึ้นเอง ถนนกว้างได้สูงกว่า บ้านที่ไม่ติดถนน ไม่มีคน หรือของไม่เหลือไม่โต
func test_homes_beside_a_road_grow() -> void:
	var town := _quarter_town()
	var road: Array[Vector2i] = []
	for x in range(20, 32):
		road.append(Vector2i(x, 41))
	for cell in road:
		if not town.has_road(cell):
			town.place_road([cell] as Array[Vector2i])
	town.paint_homes(Town.cells_in(Rect2i(21, 39, 8, 2)))
	for i in 10:
		town.grow_homes()
		for site in town.sites().duplicate():
			town.finish(site)
	var homes: Array[Building] = []
	homes.assign(town.buildings.values().filter(func(b: Building) -> bool: return b.in_quarter))
	var able := homes.filter(func(b: Building) -> bool: return HomeGrowth.limit_of(town, b) > 0)
	check(able.size() >= 2, "homes along the road can grow: %d of %d" % [able.size(), homes.size()])
	for home in homes:
		home.connected = true
	var lived: Dictionary[int, bool] = {}
	var growth := HomeGrowth.new(town)
	growth.end_day(lived)
	check(homes.all(func(b: Building) -> bool: return b.grown == 0), "empty homes stay as they are")
	for home in homes:
		lived[home.id] = true
	var wood := town.stock.amount(Goods.Kind.WOOD)
	town.stock.spend({Goods.Kind.WOOD: wood} as Dictionary[int, int])
	growth.end_day(lived)
	check(homes.all(func(b: Building) -> bool: return b.grown == 0), "nothing grows without spare goods")
	town.stock.add(Goods.Kind.WOOD, wood)
	var shapes: Dictionary[int, String] = {}
	var places: Dictionary[int, int] = {}
	for home in homes:
		shapes[home.id] = town.site_of(home).ground_key()
		places[home.id] = Housing.places_of(home)
	growth.end_day(lived)
	var taller := homes.filter(func(b: Building) -> bool: return b.grown == 1)
	check(taller.size() == 1 and town.stock.amount(Goods.Kind.WOOD) < wood, "one home a day, and it costs wood: %d" % taller.size())
	if taller.is_empty():
		return
	var home: Building = taller[0]
	check(Housing.places_of(home) == places[home.id] + HomeGrowth.places(home.area()), "room for more people")
	check(town.site_of(home).grown == 1 and town.site_of(home).ground_key() == shapes[home.id], "the same home, only taller")
	for i in 30:
		town.stock.add(Goods.Kind.WOOD, 200)
		town.stock.add(Goods.Kind.STONE, 200)
		for b in homes:
			b.connected = true
		growth.end_day(lived)
	check(homes.all(func(b: Building) -> bool: return b.grown == HomeGrowth.limit_of(town, b)), "each grows as far as its road allows")
	var again := Town.new(town.world)
	again.load_data(town.to_data())
	check(again.building_at(home.origin).grown == home.grown, "growth is saved")


## บ้านที่โตแล้วยังเป็นหลังเดิม สูงขึ้นจริง ไม่ล้นที่ดิน และไม่สูงเป็นตึก
func test_a_grown_home_is_taller_and_fuller() -> void:
	var slim := 0
	var taller := 0
	for look: StringName in [HomeRules.HOME, HomeRules.TOWN, HomeRules.SHORE]:
		for size: Vector2i in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 4)]:
			for number in 4:
				var site := HomeSite.new()
				site.look = look
				site.style = HomeRules.STREET
				site.front = size
				var plain := HomeBuilder.build(site, 0, number)
				site.grown = 2
				var grown := HomeBuilder.build(site, 0, number)
				var box := grown.mesh.get_aabb()
				check(grown.walls.size() - plain.walls.size() in [0, 1], "%s %s keeps its houses" % [look, size])
				slim += grown.walls.size() - plain.walls.size()
				taller += int(grown.height > plain.height + 0.3)
				check(box.end.y < 11.0 and maxf(-box.position.x, box.end.x) < size.x + 0.85 and maxf(-box.position.z, box.end.z) < size.y + 1.0, "%s %s stays on its lot %s" % [look, size, box])
	check(slim >= 12, "slim houses fill the gaps: %d" % slim)
	check(taller >= 60, "nearly every grown home is taller: %d of 72" % taller)


## ระบายแล้วได้แค่ที่ให้เช่า คนมากางเต็นท์ เก็บเงิน แล้วสร้างบ้านเอง
func test_painted_land_is_leased() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.raids.peaceful = true
	sim.stories.enabled = false
	sim.leases.enabled = true
	var town := sim.town
	town.stock.capacity = 1000
	town.stock.add(Goods.Kind.WOOD, 400)
	town.stock.add(Goods.Kind.STONE, 400)
	town.place_road(Town.road_path(Vector2i(26, 34), Vector2i(46, 34)))
	town.paint_homes(Town.cells_in(Rect2i(34, 35, 12, 3)))
	var wood := town.stock.amount(Goods.Kind.WOOD)
	for i in 5:
		town.grow_homes()
	var homes := func() -> Array: return town.buildings.values().filter(func(b: Building) -> bool: return b.in_quarter)
	check(homes.call().is_empty() and town.quarter.vacant().size() == town.quarter.plan.lots.size(), "painting only opens land, no empty houses")
	check(sim.migration.housing() > Housing.total(town), "newcomers see land to rent")
	while sim.leases.settle_in():
		sim._settle()
	var tents: Array = homes.call()
	check(not tents.is_empty() and tents.all(func(b: Building) -> bool: return b.is_tent and b.is_done()), "the homeless pitch tents")
	check(sim.villagers.all(func(v: Villager) -> bool: return town.buildings[v.home].is_tent) and town.stock.amount(Goods.Kind.WOOD) == wood, "everyone lives in a tent and the town paid nothing")
	check(tents.all(func(b: Building) -> bool: return not sim.leases.family_of(b).is_empty()), "no tent without people")
	var first: Building = tents[0]
	check(town.name_of(first) == "เต็นท์บนที่เช่า" and town.check_upgrade(first.origin) == Town.UpgradeError.NOT_HOME, "a tent cannot be upgraded by hand")
	var coins := sim.trade.coins
	sim.leases.end_day()
	check(sim.trade.coins == coins and first.is_tent, "people without money pay nothing and keep their tent")
	var family := sim.leases.family_of(first)
	var price := Leases.price_of(town.quarter.worth_as_house(first))
	for who in family:
		who.purse = price * 2
	sim.leases.end_day()
	check(not first.is_tent and not first.is_done() and first.kept > 0, "a family with savings starts its house")
	check(sim.trade.coins == coins + price + Leases.rent_of_tent(first.area()), "rent and materials go to the town: %d" % (sim.trade.coins - coins))
	check(town.stock.amount(Goods.Kind.WOOD) < wood and int(sim.wages.book.rent) > 0 and int(sim.wages.book.materials) == price, "goods leave the stock and the book tells it")
	check(family.all(func(v: Villager) -> bool: return v.home == first.id), "they stay while it is built")
	var copy := Simulation.from_data(sim.to_data())
	check(copy.leases.enabled and copy.town.quarter.is_leased and copy.town.buildings.values().filter(func(b: Building) -> bool: return b.is_tent).size() == tents.size() - 1, "leases survive a save")
	for who in sim.villagers.duplicate():
		if who.home != first.id:
			sim.villagers.erase(who)
	sim.leases.end_day()
	check(homes.call() == [first], "tents without people are taken down")


## บ้านเดิมที่ผังเปลี่ยนใช้เงินของคนในบ้าน เต็นท์เปลี่ยนตามผังได้ฟรี
func test_leased_homes_change_with_their_own_money() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.leases.enabled = true
	var town := sim.town
	town.stock.capacity = 1000
	town.stock.add(Goods.Kind.WOOD, 400)
	town.stock.add(Goods.Kind.STONE, 400)
	town.place_road(Town.road_path(Vector2i(26, 34), Vector2i(46, 34)))
	town.paint_homes(Town.cells_in(Rect2i(36, 35, 2, 2)))
	var home := sim.leases.settle_in()
	sim._settle()
	check(home != null and home.area() == 4, "one lot, one tent")
	if home == null:
		return
	town.paint_homes(Town.cells_in(Rect2i(36, 35, 3, 3)))
	town.grow_homes()
	check(home.is_tent and home.area() == 9, "a tent takes the wider lot for nothing: %d" % home.area())
	town.erase_homes([Vector2i(38, 35), Vector2i(38, 36), Vector2i(38, 37), Vector2i(36, 37), Vector2i(37, 37)] as Array[Vector2i])
	check(home.is_tent and home.area() == 4, "and gives it back")
	town.build_over_tent(home)
	town.finish(home)
	town.paint_homes(Town.cells_in(Rect2i(36, 35, 3, 3)))
	town.grow_homes()
	check(home.area() == 4, "a poor family cannot pay for a bigger house")
	for who in sim.leases.family_of(home):
		who.purse = 100
	town.grow_homes()
	check(home.area() == 9 and not home.is_tent, "a family with money can")
	check(home.grown == 0 and HomeGrowth.new(town).leases == null and sim.growth.leases == sim.leases, "growth is paid by the family too")


## เต็นท์มีภาพ ไม่ล้นที่ดิน และเตี้ยกว่าบ้าน
func test_tents_look_like_tents() -> void:
	for look: StringName in [HomeRules.HOME, HomeRules.SHORE, HomeRules.TREE]:
		for size: Vector2i in [Vector2i(1, 1), Vector2i(2, 1), Vector2i(2, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 4)]:
			var site := HomeSite.new()
			site.look = look
			site.style = HomeRules.STREET
			site.front = size
			var house := HomeBuilder.build(site, 0, 3)
			site.tent = true
			var tent := HomeBuilder.build(site, 0, 3)
			var box := tent.mesh.get_aabb()
			check(tent.height < house.height and tent.height > 0.5 and tent.smokes.is_empty(), "%s %s is a tent" % [look, size])
			check(maxf(-box.position.x, box.end.x) < size.x + 0.4 and maxf(-box.position.z, box.end.z) < size.y + 0.6, "%s %s stays on its lot %s" % [look, size, box])


## เกมจริงสุ่มจุดตั้งหมู่บ้านจากหมายเลขแผนที่ และเริ่มด้วยค่ายเต็นท์
func test_the_village_starts_where_it_happens_to_stop() -> void:
	var size := Vector2i(64, 64)
	var hearts: Dictionary[Vector2i, bool] = {}
	for map_seed in 30:
		var heart := WorldMap.heart_of(size, map_seed)
		hearts[heart] = true
		check(heart == WorldMap.heart_of(size, map_seed) and heart != size / 2, "the same map has the same place, never the middle")
		check(heart.x > 16 and heart.y > 16 and heart.x < 48 and heart.y < 48, "room around the village %s" % heart)
	check(hearts.size() > 20, "places differ: %d" % hearts.size())
	check(WorldMap.new(size, 3, true).heart == size / 2, "plain maps keep the middle")
	for first in [1, 5000]:
		var map_seed := MapFinder.find(size, first, true, true)
		var sim := Simulation.new(size, map_seed, true, true)
		var hall: Building = sim.town.buildings.values()[0]
		check(hall.type == BuildingTypes.TOWN_HALL and hall.footprint().grow(1).has_point(sim.world.heart), "the hall stands at the heart")
		check(sim.villagers.all(func(v: Villager) -> bool: return Vector2(v.cell() - sim.world.heart).length() < 14.0), "people start beside it")
		sim.leases.enabled = true
		sim.leases.start_camp()
		check(sim.villagers.all(func(v: Villager) -> bool: return sim.town.buildings[v.home].is_tent), "everyone sleeps in a tent on day one")
		check(sim.town.buildings.values().filter(func(b: Building) -> bool: return b.in_quarter and not b.is_tent).is_empty(), "and nobody owns a house")
		sim.fog.set_enabled(true)
		check(not sim.town.is_hidden(sim.world.heart) and sim.town.is_hidden(Vector2i.ZERO), "fog opens around the village")
		var copy := Simulation.from_data(sim.to_data())
		check(copy.world.heart == sim.world.heart and copy.world.place_name() == sim.world.place_name(), "the heart is saved")


func _lose_scouts(sim: Simulation) -> Dictionary:
	sim.fog.is_risky = true
	var ids: Array[int] = [sim.villagers[0].id, sim.villagers[1].id]
	check(bool(sim.fog.dispatch(0, ids, 10).ok), "scouts set out")
	var mission: Dictionary = sim.fog.missions[0]
	check(float(mission.risk) > 0.0 and float(mission.risk) < 1.0, "the trip has a real risk")
	mission.risk = 0.0
	for i in 2000:
		sim.tick()
		if bool(mission.returning):
			break
	mission.lost = true
	mission.lost_tick = sim.ticks
	return mission


func test_lost_scouts_can_be_rescued() -> void:
	var sim := _new_foggy_town()
	var many := sim.villagers.size()
	var told: Array[int] = []
	sim.fog.contact_lost.connect(func(m: Dictionary) -> void: told.append(int(m.id)))
	var seen := sim.fog.total_explored_ratio()
	var gone := _lose_scouts(sim)
	for i in 2000:
		sim.tick()
		if not told.is_empty():
			break
	check(told == [int(gone.id)] and sim.fog.lost_missions().size() == 1, "the town hears nothing and worries once")
	check(sim.fog.total_explored_ratio() == seen and sim.villagers.size() == many - 2, "their map is lost with them")
	sim = Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(sim.fog.is_risky and sim.fog.lost_missions().size() == 1, "lost scouts survive save/load")
	var saved: Array[String] = []
	sim.fog.rescued.connect(func(names: Array, _m: Dictionary) -> void: saved.assign(names))
	var ids: Array[int] = [sim.villagers[0].id, sim.villagers[1].id]
	var alone: Array[int] = [sim.villagers[0].id]
	check(sim.fog.risk_towards(0, ids) < sim.fog.risk_towards(0, alone), "more people, less risk")
	check(bool(sim.fog.send_rescue(int(gone.id), ids, 10).ok), "help sets out")
	check(not bool(sim.fog.send_rescue(int(gone.id), [sim.villagers[3].id] as Array[int], 10).ok), "only one rescue at a time")
	for i in 3000:
		sim.tick()
		if sim.fog.missions.is_empty():
			break
	check(sim.fog.missions.is_empty() and sim.villagers.size() == many, "everyone is home")
	check(saved.size() == 2 and sim.fog.total_explored_ratio() > seen, "with the map they made")
	check(sim.fog.sightings.any(func(s: Dictionary) -> bool: return s.kind == &"camp"), "their camp is on the map")


func test_forgotten_scouts_do_not_all_return() -> void:
	var sim := _new_foggy_town()
	var many := sim.villagers.size()
	var gone := _lose_scouts(sim)
	gone.lost_tick = sim.ticks - ceili(FogOfWar.SUPPLIES_DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	var counts: Array[int] = []
	sim.fog.given_up.connect(func(home: Array, dead: Array, _m: Dictionary) -> void: counts.assign([home.size(), dead.size()]))
	sim.tick()
	check(counts.size() == 2 and counts[0] + counts[1] == 2, "nobody is forgotten in between")
	check(sim.fog.missions.is_empty() and sim.villagers.size() == many - counts[1], "only the living are counted")
	sim.fog.sightings.append({"cell": Vector2i(5, 5), "kind": &"pack", "label": "x", "day": sim.day() - FogOfWar.STALE_DAYS})
	check("อาจย้าย" in sim.fog.age_text(sim.fog.sightings[-1]), "old news says so")
	sim.fog.sightings[-1].day = sim.day() - FogOfWar.FORGET_DAYS
	sim.fog.start_day()
	check(sim.fog.sightings.all(func(s: Dictionary) -> bool: return s.kind != &"pack"), "and very old news is dropped")


func test_town_can_stop_buying_a_good() -> void:
	var sim := Simulation.new(Vector2i(40, 40), 3)
	var stock := sim.town.stock
	stock.set_targets(Goods.Kind.WOOD, 95, 100)
	sim.zones.mark(Rect2i(0, 0, 40, 40), Goods.Kind.WOOD)
	check(stock.wants(Goods.Kind.WOOD) and sim.jobs.posts().has(Goods.Kind.WOOD), "the town wants wood")
	stock.set_buying(Goods.Kind.WOOD, false)
	check(not stock.wants(Goods.Kind.WOOD) and not sim.jobs.posts().has(Goods.Kind.WOOD), "nobody is asked for wood")
	stock.request(Goods.Kind.WOOD)
	check(not stock.wants(Goods.Kind.WOOD), "closed means closed")
	var before := stock.amount(Goods.Kind.WOOD)
	for i in 1500:
		sim.tick()
	check(stock.amount(Goods.Kind.WOOD) <= before, "no wood comes in")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(not copy.town.stock.is_buying(Goods.Kind.WOOD), "the choice is saved")
	stock.set_buying(Goods.Kind.WOOD, true)
	check(stock.wants(Goods.Kind.WOOD), "and opened again")


func test_people_hunt_and_fish_without_a_building() -> void:
	var size := Vector2i(64, 64)
	var sim := Simulation.new(size, MapFinder.find(size, 7000, true, true), true, true)
	check(not sim.town.can_get(Goods.Kind.FISH), "plain towns need a hut")
	sim.town.forages = true
	sim.town.stock.set_buying(Goods.Kind.CROPS, false)
	var got: Dictionary[int, bool] = {}
	for i in 4000:
		sim.tick()
		for kind in WorkSystem.WILD:
			if sim.town.stock.amount(kind) > 0:
				got[kind] = true
		if got.size() == WorkSystem.WILD.size():
			break
	for kind in WorkSystem.WILD:
		check(got.has(kind) or sim._work.wild_cells(kind).is_empty(), "people bring %s from the wild" % Goods.NAMES[kind])
	check(sim.town.can_get(Goods.Kind.FISH), "fish shows in the lists")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	copy.town.forages = true
	for i in 200:
		copy.tick()
	check(copy.villagers.size() == sim.villagers.size(), "wild work survives save/load")



func test_town_shops_hire_sell_and_pay() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.shops.enabled = true
	sim.raids.peaceful = true
	sim.stories.enabled = false
	sim.trade.earn(500)
	sim.town.stock.capacity = 900
	for kind: int in Goods.Kind.values():
		sim.town.stock.add(kind as Goods.Kind, 300)
	var kitchen := _place(sim, BuildingTypes.KITCHEN)
	check(sim.shops.staff_of(BuildingTypes.KITCHEN).is_empty() and sim.shops.most(BuildingTypes.KITCHEN) == Shops.MOST_PER_SHOP, "an empty kitchen")
	sim.shops.set_wanted(BuildingTypes.KITCHEN, 9)
	check(sim.shops.wanted(BuildingTypes.KITCHEN) == Shops.MOST_PER_SHOP, "no more posts than places")
	sim.shops.set_offer(BuildingTypes.KITCHEN, 1)
	sim.shops._check_staff()
	check(sim.shops.staff_of(BuildingTypes.KITCHEN).is_empty(), "nobody works for a coin")
	sim.shops.set_offer(BuildingTypes.KITCHEN, 9)
	for villager in sim.villagers:
		villager.purse = 40
	var sold: Array[int] = []
	sim.shops.sold.connect(func(_type: StringName, _buyer: Villager, coins: int) -> void: sold.append(coins))
	var paid := false
	var cooks: Array[Villager] = []
	for i in 6500:
		sim.tick()
		if cooks.is_empty():
			cooks = sim.shops.staff_of(BuildingTypes.KITCHEN)
		if sim.wages.book.get("shops", 0) > 0:
			paid = true
			break
	check(not cooks.is_empty() and Shops.title_of(cooks[0]) == "เชฟ" and cooks[0].trade == -1, "a cook applied")
	check(sold.size() > 2 and paid, "people bought %d things and the book shows it" % sold.size())
	check(cooks.any(func(who: Villager) -> bool: return who.post_days > 0), "days at the shop are counted")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.shops.wanted(BuildingTypes.KITCHEN) == 2 and copy.shops.offer(BuildingTypes.KITCHEN) == 9 and copy.shops.staff_of(BuildingTypes.KITCHEN).size() == sim.shops.staff_of(BuildingTypes.KITCHEN).size(), "posts survive save/load")
	sim.shops.set_wanted(BuildingTypes.KITCHEN, 0)
	check(sim.shops.staff_of(BuildingTypes.KITCHEN).is_empty(), "closing the post frees everyone")
	sim.town.demolish(kitchen.origin)
	for i in 50:
		sim.tick()
	check(true, "the town goes on without it")


func test_actors_sell_tickets() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.shops.enabled = true
	var theater := _place(sim, BuildingTypes.THEATER)
	var guest := sim.villagers[0]
	guest.purse = 10
	check(not sim.shops.buy_ticket(guest, theater.id), "no show, no ticket")
	sim.villagers[1].post = BuildingTypes.THEATER
	sim.villagers[1].task = Villager.Task.PERFORM
	sim.villagers[1].work_building = theater.id
	check(sim.shops.buy_ticket(guest, theater.id) and guest.purse == 8 and sim.shops.income == 2, "a show earns coins")


func test_a_person_obsessed_becomes_a_master() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.raids.peaceful = true
	sim.obsession.enabled = true
	var artist := sim.villagers[0]
	artist.craze = Obsession.Craze.ART
	artist.mastery = 0.9
	artist.talent = 1
	var teacher := sim.villagers[1]
	teacher.craze = -1
	teacher.practice[Skills.Kind.CRAFT] = Skills.rounds_for(7)
	for villager in sim.villagers.slice(1):
		villager.is_master = villager.craze != -1
	var studied := false
	for i in 9000:
		sim.tick()
		studied = studied or artist.task == Villager.Task.STUDY
		if artist.is_master:
			break
	check(studied and artist.is_master, "studied on their own to the top %.2f" % artist.mastery)
	check(artist.mentor == teacher.id, "learned from the best craftsman")
	check(artist.skill_level(Skills.Kind.CRAFT) >= Obsession.MASTER_SKILL and Obsession.title_of(artist) == "ปรมาจารย์ศิลปิน", "a master")
	check(sim.shops.ask_of(artist, BuildingTypes.CARVER) < sim.shops.ask_of(artist, BuildingTypes.ARMORY), "wants the carver's bench")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.obsession.enabled and copy.villagers[0].is_master, "saved")


func test_a_blade_lover_becomes_a_hero() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.obsession.enabled = true
	var fighter := sim.villagers[2]
	fighter.craze = Obsession.Craze.BLADE
	fighter.mastery = 1.0
	for i in Obsession.CHECK_TICKS + 1:
		sim.tick()
	check(fighter.hero == Heroes.Kind.SWORDSMAN and Heroes.level_of(fighter) >= 4, "a swordsman of level %d" % Heroes.level_of(fighter))


func test_few_people_are_obsessed() -> void:
	var count := 0
	for id in 600:
		var villager := Villager.new()
		villager.id = id
		villager.traits.assign([id % Traits.Kind.size()])
		Minds.give(villager)
		if Obsession.calling_of(villager) != -1:
			count += 1
	check(count > 40 and count < 150, "%d of 600 are obsessed" % count)


func test_people_lay_the_first_road_themselves() -> void:
	var sim := Simulation.new(Vector2i(48, 48), 3)
	sim.initiatives.enabled = true
	sim.town.stock.add(Goods.Kind.STONE, 50)
	for cell in sim.town.road_cells():
		sim.town.demolish(cell)
	check(sim.town.road_cells().is_empty(), "no road yet")
	var home: Building = null
	for cell in Town.cells_in(Rect2i(sim.world.heart, Vector2i.ONE).grow(7)):
		if home == null and cell.distance_to(sim.world.heart) > 5.0 and sim.town.check_building(BuildingTypes.COTTAGE, cell) == Town.BuildError.OK:
			# ต้องมีทางให้ปู บ้านที่ป่าล้อมรอบไม่นับ
			home = sim.town.place_building(BuildingTypes.COTTAGE, cell)
			if sim.initiatives._shortest_road_to_network(home).is_empty():
				sim.town.demolish(cell)
				home = null
	check(home != null and sim.initiatives.clear_paths() == 1 and sim.town.buildings[home.id].on_road, "a path up to the hall")


func test_survivors_found_a_new_town() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.exodus.enabled = true
	sim.trade.coins = 500
	for i in 300:
		sim.tick()
	var falls: Array[int] = []
	sim.exodus.fallen.connect(func(left: int) -> void: falls.append(left))
	var most := sim.villagers.size()
	var a := sim.villagers[0]
	var b := sim.villagers[1]
	sim.bonds.bring_closer(a, b, 1.0)
	a.practice[Skills.Kind.BOW] = 77
	sim.villagers.assign(sim.villagers.slice(0, 2))
	for i in Exodus.CHECK_TICKS + 1:
		sim.tick()
	check(falls == [2] and most >= Exodus.ONCE, "the town has fallen: %s" % [falls])
	var fresh := sim.exodus.found(Vector2i(48, 48), 5)
	check(fresh.villagers.size() == Exodus.LEAST and fresh.villagers[0].name == a.name and fresh.villagers[0].practice[Skills.Kind.BOW] == 77, "they arrive with new friends")
	check(fresh.bonds.between(fresh.villagers[0], fresh.villagers[1]) > 0.5, "still friends")
	check(fresh.trade.coins == 300 and fresh.town.stock.amount(Goods.Kind.CROPS) >= Stockpile.START[Goods.Kind.CROPS], "goods on the wagon")
	check(fresh.day() == 1 and fresh.town.era == 0 and fresh.exodus.past.size() == 1, "day one again")
	check(fresh.chronicle.entries.size() > 1 and Chronicle.day_name(fresh.chronicle.entries[0].tick) == "เมืองเดิม", "they remember")
	var ids := {}
	for who in fresh.villagers:
		ids[who.id] = true
	check(ids.size() == fresh.villagers.size() and fresh._next_villager_id > ids.keys().max(), "no two alike")
	fresh.leases.enabled = true
	fresh.leases.start_camp()
	fresh.exodus.park_wagon()
	check(fresh.exodus.has_wagon(), "the wagon stands by the camp")
	for i in 3000:
		fresh.tick()
	check(fresh.villagers.size() >= Exodus.LEAST, "life goes on")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(fresh.to_data())))
	check(copy.exodus.past == fresh.exodus.past and copy.exodus.wagon == fresh.exodus.wagon, "saved")


func test_the_world_has_no_end() -> void:
	var sim := _open_town(Eras.Era.CITY)
	sim.eras.is_endless = true
	sim.raids.peaceful = false
	check(sim.eras.goals().is_empty() and not sim.eras.can_advance(), "no last goal")
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if sim.eras.castle() == null and sim.town.check_building(BuildingTypes.CASTLE, cell) == Town.BuildError.OK:
			sim.town.place_building(BuildingTypes.CASTLE, cell)
	_run(sim, 60)
	check(sim.eras.won_day == 0 and sim.siege.state == Siege.State.NONE, "a castle ends nothing")


func test_every_neighbour_town_has_its_own_look() -> void:
	var seen: Dictionary[int, bool] = {}
	for place in Region.TOWNS:
		check(Region.CULTURES.has(place), "%s has a culture" % Region.NAMES[place])
		seen[Region.CULTURES[place]] = true
	check(seen.size() == Region.Culture.size() and Region.CULTURE_NAMES.size() == Region.Culture.size(), "all three cultures are out there")
	check(Region.CAPITAL in Region.TOWNS, "the castle stands in a town")
	for style in TownPictures.STYLES:
		for kind: String in ["house", "manor"]:
			check(ResourceLoader.exists("res://assets/models/rival_%s_%s.glb" % [style, kind]), "%s %s model" % [style, kind])


func test_smoke_follows_the_wind_and_dirt_runs_downstream() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	var town := sim.town
	var air := sim.pollution
	check(air.map().is_empty() and air.feelings(1).is_empty(), "off until the game turns it on")
	air.enabled = true
	var wind := air.wind()
	check(air.smoke_at(wind * 5.0, Vector2.ZERO, 1.0) > 0.4, "downwind")
	check(air.smoke_at(-wind * 5.0, Vector2.ZERO, 1.0) == 0.0, "upwind stays clean")
	check(air.smoke_at(wind * 11.0, Vector2.ZERO, 1.0) == 0.0, "too far")
	# ลำธารทำมือ ไหลจากซ้ายไปขวา
	town.brooks.all.clear()
	var brook := Brooks.Brook.new()
	for i in 20:
		brook.points.append(Vector2(20 + i, 40))
		brook.covered.append(false)
	town.brooks.all.append(brook)
	var spilled := air._spilled_by(Rect2i(28, 37, 2, 2))
	check(Vector2i(35, 40) in spilled and Vector2i(22, 40) not in spilled, "only below the works")
	var data := sim.to_data()
	check(Simulation.from_data(data).pollution.enabled, "saved")


func test_villagers_plant_trees_against_smoke() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	var air := sim.pollution
	air.enabled = true
	var found := false
	for home: Building in sim.town.buildings.values():
		if home.type != BuildingTypes.COTTAGE:
			continue
		for cell in Town.cells_in(home.footprint().grow(8)):
			var plan := sim.town.plan_building(BuildingTypes.SMITHY, cell)
			if not found and home in air.homes_hit(BuildingTypes.SMITHY, plan.footprint()) and sim.town.check_free(plan) == Town.BuildError.OK:
				var smithy := sim.town.place_building(BuildingTypes.SMITHY, cell)
				smithy.connected = true
				air.refresh()
				found = air.level_of(home.id, Pollution.Kind.SMOKE) >= Pollution.BAD and not air.screen_cells(home, smithy).is_empty()
				if not found:
					sim.town.demolish(cell)
	check(found, "a smithy smokes a home")
	if not found:
		return
	var pair := air.worst()
	var before := air.level_of(pair[0].id, Pollution.Kind.SMOKE)
	sim.initiatives.enabled = true
	sim.initiatives.pending = sim.initiatives._propose_trees()
	check(not sim.initiatives.pending.is_empty(), "they ask")
	check(sim.initiatives.approve(), "planted")
	pair[1].connected = true
	air.refresh()
	check(air.level_of(pair[0].id, Pollution.Kind.SMOKE) < before, "less smoke")


func test_sick_people_are_looked_after() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.shops.enabled = true
	sim.sickness.enabled = true
	var who := sim.villagers[0]
	sim.sickness.infect(who)
	check(who.pace() < 1.0 and sim.sickness.patients() == [who], "ill and slow")
	var hut := _place(sim, BuildingTypes.HERBALIST)
	check(hut != null, "a herb house")
	var nurse := sim.villagers[1]
	nurse.post = BuildingTypes.HERBALIST
	who.drop_task()
	check(sim.sickness.seek(who, 10.0) and who.task == Villager.Task.GO_TO_CARE, "walks to the herb house")
	who.position = Vector2(who.work_cell)
	who.path.clear()
	for i in 200:
		if who.task != Villager.Task.NONE:
			sim.sickness.advance(who, 0.1)
	check(who.care == Sickness.STAFF_CARE, "treated")
	for i in 125:
		sim.sickness._go_on(who, 1.0 / 60.0, sim.ticks)
		if who.ill == 0.0:
			break
	check(who.ill == 0.0 and nurse.helped == 1 and who.well_until > sim.ticks, "well after two days")
	nurse.helped = Sickness.HERO_CURES - 1
	var room := sim.heroes.count() < sim.heroes.limit()
	sim.sickness.infect(who)
	who.care = Sickness.STAFF_CARE
	sim.sickness._heal(who, sim.ticks)
	check(not room or nurse.hero == Heroes.Kind.HEALER, "many cures wake a healer")
	# ไม่มีใครดูแลนานเกินไป
	var alone := sim.villagers[2]
	sim.sickness.infect(alone)
	alone.ill = Sickness.DEADLY_DAYS + 1.0
	sim.sickness.dying[alone.id] = true
	sim.tick()
	check(alone not in sim.villagers and sim.chronicle.entries.any(func(e: Dictionary) -> bool: return e.kind == Chronicle.Kind.DIED_ILL), "remembered")


func test_neighbors_put_out_a_fire() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.fires.enabled = true
	sim.shops.enabled = true
	sim.raids.peaceful = false
	var home: Building = null
	for building: Building in sim.town.buildings.values():
		if sim.fires.can_burn(building):
			home = building
	check(home != null, "a home that burns")
	for i in 6:
		sim.villagers[i].drop_task()
		sim.villagers[i].traits.assign([])
		sim.villagers[i].health = 1.0
		sim.villagers[i].post = BuildingTypes.BELL_HALL
	sim.fires.ignite(home)
	check(sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.GO_TO_FIRE).size() >= 4, "people run to help")
	var copy := Simulation.from_data(sim.to_data())
	check(copy.fires.burning.has(home.id), "still burning after loading")
	check(home.is_burning and copy.town.buildings[home.id].is_burning, "a burning home is not joined or raised")
	for i in 1500:
		sim.tick()
		if sim.fires.burning.is_empty():
			break
	check(sim.fires.burning.is_empty() and home.is_done(), "put out in time")
	check(sim.villagers.any(func(v: Villager) -> bool: return v.helped > 0), "the crew remembers")
	# ไม่มีใครมา
	sim.fires.burning[home.id] = 0.999
	for v in sim.villagers:
		v.ill = 0.5
		v.drop_task()
	sim.fires._burn(1.0)
	check(not home.is_done() and home.labor_left > 0.0, "a ruin to rebuild")
	check(sim.villagers.all(func(v: Villager) -> bool: return v.home != home.id), "nobody sleeps in a ruin")


func test_the_guard_hall_adds_night_guards() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	var usual := ceili(float(sim.villagers.size()) / Watch.PEOPLE_PER_GUARD)
	for v in sim.villagers:
		v.drop_task()
		v.tiredness = 0.1
		v.hunger = 0.0
		v.traits.assign([])
	sim.villagers[3].post = BuildingTypes.GUARD_HALL
	sim.watch.fill(23.0)
	check(sim.watch.guards() == usual + 1 and sim.villagers[3].task == Villager.Task.WATCH, "the hired guard walks first")


## เมืองที่มีโรงเตี๊ยม โรงอบ และหอพิทักษ์ มีคนประจำครบ
func _shift_town() -> Simulation:
	var sim := _open_town(Eras.Era.TOWN)
	sim.raids.peaceful = true
	sim.shifts.enabled = true
	for type: StringName in [BuildingTypes.TAVERN, BuildingTypes.BAKERY, BuildingTypes.GUARD_HALL]:
		check(_place(sim, type) != null, "room for %s" % type)
	sim.town.stock.spend({Goods.Kind.BREAD: sim.town.stock.amount(Goods.Kind.BREAD)})
	for v in sim.villagers:
		v.traits.assign([Traits.Kind.KIND])
		v.trade = -1
		v.purse = 20
	sim.villagers[0].trade = Goods.Kind.ALE
	sim.villagers[1].trade = Goods.Kind.BREAD
	sim.villagers[2].post = BuildingTypes.GUARD_HALL
	return sim


func test_shifts_are_given_and_taken_back() -> void:
	var sim := _shift_town()
	var other := sim.villagers[3]
	other.trade = Goods.Kind.ALE
	other.traits.assign([Traits.Kind.NIGHT_OWL])
	sim.shifts.update()
	check(other.shift == Villager.Shift.NIGHT and sim.villagers[0].shift == Villager.Shift.DAY, "the night owl keeps the tavern")
	check(sim.villagers[1].shift == Villager.Shift.DAWN and sim.villagers[2].shift == Villager.Shift.NIGHT, "a baker before dawn and a guard at night")
	check(sim.villagers.filter(func(v: Villager) -> bool: return v.shift != Villager.Shift.DAY).size() == 3, "everyone else works by day")
	other.traits.clear()
	sim.shifts.update()
	check(other.shift == Villager.Shift.NIGHT, "nobody swaps without a reason")
	other.ill = 0.5
	sim.shifts.update()
	check(other.shift == Villager.Shift.DAY and sim.villagers[0].shift == Villager.Shift.NIGHT, "someone covers for the sick")
	var tired := Villager.new()
	for shift: int in Villager.Shift.values():
		tired.shift = shift as Villager.Shift
		var asleep: Array = [1.0, 4.0, 8.0, 13.0, 20.0, 23.0].map(func(hour: float) -> bool: return Rest.is_night_for(tired, hour))
		check(asleep == [[true, true, false, false, false, true], [false, true, true, false, false, false], [true, false, false, false, true, true]][shift], "sleeps at the right hours: %s" % Shifts.NAMES[shift])


func test_the_night_has_a_life_of_its_own() -> void:
	var sim := _shift_town()
	for v in sim.villagers.slice(3):
		v.traits.assign([Traits.Kind.SOCIABLE])
	var kept := 0
	var guests := 0
	var baked := 0
	var guarded := 0
	var slept := 0
	var worst := 0.0
	for i in roundi(Simulation.DAY_SECONDS * 2.0 / Simulation.STEP):
		sim.villagers[0].trade = Goods.Kind.ALE
		sim.villagers[1].trade = Goods.Kind.BREAD
		sim.villagers[2].post = BuildingTypes.GUARD_HALL
		if i % 500 == 0:
			sim.town.stock.spend({Goods.Kind.BREAD: sim.town.stock.amount(Goods.Kind.BREAD)})
		sim.tick()
		var hour := sim.hour()
		if sim.day() == 1:
			continue
		if Shifts.is_within(hour, Vector2(22.5, 2.0)):
			kept += int(Shifts.is_keeping(sim.villagers[0]))
			guests += sim.villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.DRINK).size()
		if Shifts.is_within(hour, Vector2(2.5, 5.0)):
			baked += int(sim.villagers[1].task in Crafts.TASKS)
		if Rest.is_late(hour):
			guarded += int(sim.villagers[2].task == Villager.Task.WATCH)
		if Shifts.is_within(hour, Vector2(5.0, 12.0)):
			slept += int(sim.villagers[0].task == Villager.Task.SLEEP)
		worst = maxf(worst, sim.villagers.reduce(func(most: float, v: Villager) -> float: return maxf(most, v.starving_time), 0.0))
	check(kept > 400, "the tavern stays open: %d" % kept)
	check(guests > 50, "someone drops in: %d" % guests)
	check(baked > 100, "bread before dawn: %d" % baked)
	check(guarded > 1000, "the guard walks all night: %d" % guarded)
	check(slept > 800, "sleeps in the morning: %d" % slept)
	check(worst == 0.0, "nobody starves for it: %.1f" % worst)
	check(sim.villagers.all(func(v: Villager) -> bool: return v.shift == Villager.Shift.DAY or v.mood > Memories.SAD), "shift work does not make them miserable")
	var copy := Simulation.from_data(sim.to_data())
	check(copy.shifts.enabled and copy.villagers[0].shift == Villager.Shift.NIGHT, "shifts are saved")
	for i in 600:
		sim.tick()
		copy.tick()
	check(var_to_bytes(copy.to_data()) == var_to_bytes(sim.to_data()), "same future")


func test_without_shifts_nobody_changes_hours() -> void:
	var sim := _shift_town()
	sim.shifts.enabled = false
	for i in 1200:
		sim.tick()
	check(sim.villagers.all(func(v: Villager) -> bool: return v.shift == Villager.Shift.DAY), "off by default")
	var saved := sim.villagers[0].to_data()
	saved.erase("shift")
	var old := Villager.new()
	old.load_data(saved)
	check(old.shift == Villager.Shift.DAY, "people in old saves work by day")


func test_the_penniless_get_soup() -> void:
	var sim := _village()
	sim.discipline.enabled = true
	sim.wages.meal_price = 0.4
	var who := sim.villagers[0]
	var town_coins := sim.trade.coins
	who.purse = 1
	who.owed = 0.0
	check(sim.discipline.pay_meal(who) and sim.discipline.pay_meal(who) and who.purse == 1, "small change is put on the slate")
	check(sim.discipline.pay_meal(who) and who.purse == 0 and sim.trade.coins == town_coins + 1, "and paid as a whole coin")
	while sim.discipline.pay_meal(who):
		check(who.owed <= Discipline.CREDIT, "only a little credit: %.1f" % who.owed)
	var total := sim.trade.coins + who.purse
	who.hunger = 0.9
	who.idle = 0.0
	who.shame = 0.0
	sim.discipline.eat_soup(who)
	check(is_equal_approx(who.hunger, Discipline.SOUP_HUNGER) and who.shame == 0.0, "still hungry, but nobody blames a worker")
	who.idle = 60.0
	sim.discipline.eat_soup(who)
	check(who.shame > 0.0, "an idler is ashamed of it")
	who.ill = 0.5
	check(sim.discipline.pay_meal(who) and sim.trade.coins + who.purse == total, "the sick eat for free")
	who.ill = 0.0
	sim.wages.pay_day(1, 0)
	check(sim.wages.book.soup == 1 and sim.wages.book.meals == 1, "the book: %s" % [sim.wages.book])
	# ไม่มีใครมีเงินเลย ก็ไม่มีใครอดตาย
	sim.wages.set_wage(Wages.Level.LOW)
	var seen := false
	var people := sim.villagers.size()
	var worst := 0.0
	for i in 9000:
		for v in sim.villagers:
			v.purse = 0
			worst = maxf(worst, v.starving_time)
		sim.tick()
		seen = seen or sim.villagers.any(func(v: Villager) -> bool: return v.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.ATE_SOUP))
	check(seen and sim.villagers.size() >= people and worst < Needs.NEAR_DEATH_MEMORY, "soup keeps everyone alive: %.0f" % worst)


func test_workmates_call_an_idler_at_once() -> void:
	var sim := _village_of([Traits.Kind.DILIGENT])
	sim.discipline.enabled = true
	var idler := sim.villagers[0]
	var worker := sim.villagers[1]
	idler.traits.assign([Traits.Kind.SOCIABLE])
	var said := []
	sim.discipline.nagged.connect(func(who: Villager, by: Villager, up: bool) -> void: said.append([who.id, by.id, up]))
	for v in sim.villagers:
		v.drop_task()
		v.position = Vector2(2, 2)
	worker.position = idler.position + Vector2(2, 0)
	worker.task = Villager.Task.BUILD
	idler.task = Villager.Task.LOAF
	idler.idle = 0.0
	for i in 60:
		sim.ticks = (i + 1) * Discipline.CHECK_TICKS
		sim.discipline.tick(sim.ticks)
	check(said.is_empty(), "a short rest is fine")
	idler.idle = Discipline.NOTICED
	for i in 60:
		sim.ticks += Discipline.CHECK_TICKS
		sim.memories.now = sim.ticks
		if said.is_empty():
			sim.discipline.tick(sim.ticks)
	check(said.size() == 1 and said[0][0] == idler.id and said[0][1] == worker.id, "the one next to them speaks up: %s" % [said])
	check(idler.shame > 0.0 and worker.memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.FED_IDLER), "both remember")
	# เรียกแล้วไม่กลับไปนั่งทันที และไม่มีใครเรียกซ้ำ
	sim.discipline.nag(idler, worker)
	check(sim.discipline.is_warned(idler) and not sim.minds.seek_idle(idler, 12.0), "not back to the bench")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.discipline.enabled and copy.discipline.is_warned(copy.villagers[0]) and copy.villagers[0].owed == idler.owed, "saved")
	idler.shame = 0.0
	idler.traits.assign([Traits.Kind.LAZY])
	var up := 0
	for i in 200:
		sim.ticks += 7
		idler.shame = 0.0
		idler.task = Villager.Task.LOAF
		sim.discipline.nag(idler, worker)
		up += int(said[-1][2])
	check(up > 60 and up < 130, "the lazy often stay seated: %d of 200" % up)


func test_without_discipline_meals_are_billed_in_the_evening() -> void:
	var sim := _village()
	var who := sim.villagers[0]
	who.purse = 0
	check(not sim.discipline.enabled and sim.discipline.pay_meal(who) and who.owed == 0.0, "off by default")
	who.purse = 5
	who.labor = 0.0
	who.meals = 3
	sim.wages.pay_day(1, 0)
	check(who.purse < 5 and not sim.wages.book.has("soup"), "the old bill")


func test_big_fights_have_a_champion_and_a_story() -> void:
	var sim := _village()
	sim.sagas.enabled = true
	check(not sim.sagas.is_big_pack(Foe.Kind.THIEF, 1) and sim.sagas.is_big_pack(Foe.Kind.WOLF, 2), "the first wolves are news, a thief never is")
	sim.sagas.remember([Foe.Kind.WOLF, Foe.Kind.OGRE])
	check(not sim.sagas.is_big_pack(Foe.Kind.WOLF, 5) and sim.sagas.is_big_pack(Foe.Kind.WOLF, 12) and sim.sagas.is_big_pack(Foe.Kind.OGRE, 1), "later only crowds and ogres are")
	# ภัยเล็ก: บันทึกแบบเดิม ไม่มีเรื่อง
	check(sim.raids.send(Foe.Kind.WOLF, 2) and not sim.sagas.is_big, "two wolves")
	for enemy: Foe in sim.raids.foes.duplicate():
		sim.raids.hurt(enemy, 9.0)
	for enemy: Foe in sim.raids.foes.duplicate():
		sim.raids.hurt(enemy, 9.0)
	check(sim.raids.is_calm() and sim.sagas.last.is_empty() and sim.chronicle.entries[-1].kind == Chronicle.Kind.RAID_WON, "a small matter")
	# ศึกใหญ่: คนล้มได้มากสุดเป็นยอดนักสู้ เรื่องเซฟได้กลางศึก
	var best := sim.villagers[1]
	var other := sim.villagers[2]
	best.position = Vector2(sim.world.heart)
	sim.raids.send(Foe.Kind.WOLF, 8)
	check(sim.sagas.is_big, "eight wolves")
	sim.battle._hurt(best, sim.raids.foes[0], 9.0)
	sim.battle._hurt(other, sim.raids.foes[0], 0.2)
	sim.sagas.took(sim.villagers[3], 5.0)
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	for town: Simulation in [sim, copy]:
		while not town.raids.is_calm():
			town.battle._hurt(town.villagers[1], town.raids.foes[0], 9.0)
		var story := town.sagas.last
		check(town.sagas.champion == town.villagers[1] and story.champion.felled >= 4 and story.fighters == 2 and story.won, "the champion: %s" % [story])
		var entry: Dictionary = town.chronicle.entries[-1]
		check(entry.kind == Chronicle.Kind.BATTLE and entry.story == story and "หมาป่า 8 ตัว" in Chronicle.text(entry), "written down: %s" % Chronicle.text(entry))
		check("2 คน" in Sagas.body(story) and "ล้มได้" in Sagas.feat(story), "told: %s %s" % [Sagas.body(story), Sagas.feat(story)])
		check(town.villagers[1].deeds[Battle.Deed.CHAMPION] == 1 and town.villagers[1].memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.CHAMPION), "proud")
	# มีคนล้มในภัยเล็ก เรื่องบานปลาย
	var grown := []
	sim.sagas.grew.connect(func(who: Villager) -> void: grown.append(who))
	sim.raids.send(Foe.Kind.WOLF, 2)
	sim.battle.wound(other, 9.0, sim.raids.foes[0])
	check(grown == [other] and sim.sagas.is_big, "it got out of hand")
	while not sim.raids.is_calm():
		sim.raids.hurt(sim.raids.foes[0], 9.0)
	check(sim.sagas.last.fallen == [other.name] and sim.sagas.champion == null and not sim.sagas.last.has("champion"), "nobody fought, nobody is praised")


func test_the_hero_statue_tells_the_town_s_story() -> void:
	var sim := _village()
	sim.chronicle.entries.clear()
	for who in sim.villagers:
		who.hero = -1
	check(Monument.hero_of(sim) == null and "รอฮีโร่คนแรก" in Monument.lines(sim)[0] and Monument.lines(sim).size() == 2, "a young town has little to tell: %s" % [Monument.lines(sim)])
	for i in 3:
		sim.villagers[i].hero = Heroes.Kind.values()[i]
		sim.villagers[i].valor = [1.0, 30.0, 30.0][i]
	check(Monument.hero_of(sim) == sim.villagers[1] and sim.villagers[1].name in Monument.lines(sim)[0], "the best of the heroes stands there")
	# ศึกที่แพ้ ศึกเล็ก และการดวล ไม่ใช่ศึกที่จารึก
	var story := {"foes": {Foe.Kind.WOLF: 8}, "won": true, "beaten": 8, "first": false}
	sim.chronicle.add(Chronicle.Kind.BATTLE, "", story.merged({"beaten": 3}, true))
	sim.chronicle.add(Chronicle.Kind.BATTLE, "", story)
	sim.chronicle.add(Chronicle.Kind.BATTLE, "", story.merged({"beaten": 20, "won": false}, true))
	sim.chronicle.add(Chronicle.Kind.DUEL, "", {"won": true, "place": 0})
	sim.chronicle.add(Chronicle.Kind.KILLED, "ก")
	check(Monument.greatest_battle(sim.chronicle).story.beaten == 8, "the greatest victory")
	var told := "\n".join(Monument.lines(sim))
	check("ล้มได้ 8" in told and "1 คนที่จากไป" in told, "all of it is on the plate: %s" % told)
	check(PropsView.decor_material(Decor.HERO_STATUE) in BuildingModels._painted.values(), "its stone gets the clock that lets it rise from the ground")


func test_the_chronicle_page_hides_small_matters() -> void:
	var sim := _village()
	sim.chronicle.entries.clear()
	for who in ["ก", "ข", "ค"]:
		sim.chronicle.add(Chronicle.Kind.ARRIVED, who)
	sim.chronicle.add(Chronicle.Kind.RAID_WON, "หมาป่า")
	sim.chronicle.now = 7000
	sim.chronicle.add(Chronicle.Kind.ARRIVED, "ง")
	var pages := sim.chronicle.pages()
	check(pages.size() == 2 and "ง" in pages[0].text and "3 คน: ก, ข, ค" in pages[1].text, "one line a day: %s" % [pages])
	check(sim.chronicle.pages(true).size() == 3, "small ones on request")
	# ไฟล์ก่อนมีระบบนี้ยังเปิดได้ และรู้ว่าเคยเจอหมาป่าแล้ว
	var data := sim.to_data()
	data.erase("sagas")
	var old := Simulation.from_data(data)
	check(not old.sagas.enabled and old.sagas.met() == [Foe.Kind.WOLF], "old saves remember: %s" % [old.sagas.met()])


func test_a_team_that_wins_far_away_has_a_story() -> void:
	var sim := _village()
	sim.sagas.enabled = true
	var trip := Trip.new()
	trip.kind = Trip.Kind.HUNT
	trip.members.assign(sim.villagers.slice(0, 3))
	sim.expeditions.skirmish.begin(trip, Foe.Kind.GOBLIN, 12)
	trip.felled = {trip.members[2].id: 5, trip.members[0].id: 1}
	var story := sim.sagas.of_trip(trip)
	check(sim.sagas.champion == trip.members[2] and story.champion.felled == 5 and story.beaten == 6, "the best of the team: %s" % [story])
	check(Sagas.title(story) != "" and "ที่พักนอกหมู่บ้าน" in Sagas.body(story), Sagas.body(story))
	sim.expeditions.skirmish.begin(trip, Foe.Kind.GOBLIN, 3)
	check(sim.sagas.of_trip(trip).is_empty(), "a few goblins are no story")


## ย่านที่สร้างเสร็จและมีคนอยู่เต็มทุกหลัง is_wide คือมีหญ้าว่างรอบๆ ให้ขยาย
func _lived_quarter(is_wide: bool) -> Town:
	var town := _quarter_town()
	town.paint_homes(Town.cells_in(Rect2i(22, 35, 8, 6)))
	_raise_homes(town)
	if not is_wide:
		for cell in Town.cells_in(Rect2i(19, 33, 14, 11)):
			if town.check_cell(cell) == Town.BuildError.OK and not town.quarter.has(cell):
				town.world.set_terrain(cell, WorldMap.Terrain.WATER)
	town.quarter.makes_room = true
	town.era = 1
	town.stock.add(Goods.Kind.TOOLS, 50)
	return town


func _homes_of(town: Town) -> Dictionary[int, Rect2i]:
	var found: Dictionary[int, Rect2i] = {}
	for building: Building in town.buildings.values():
		if building.in_quarter:
			found[building.id] = building.footprint()
	return found


## บ้านทุกหลังยังอยู่ อยู่ได้ครบคน มีทางเข้า และตรงกับผัง
func _check_homes(town: Town, before: Dictionary[int, Rect2i], places: Dictionary[int, int], what: String) -> void:
	check(before.keys().all(func(id: int) -> bool: return town.buildings.has(id)), "%s: every family keeps its home" % what)
	for id: int in before:
		var home: Building = town.buildings.get(id)
		if home == null:
			continue
		check(home.is_done() and Housing.places_of(home) >= places[id], "%s: the home is ready and large enough" % what)
		check(home.cells().all(func(cell: Vector2i) -> bool: return town.building_at(cell) == home and town.quarter.has(cell)), "%s: the home stands on its own cells" % what)
		check(HomePlan.beside(home.footprint(), home.facing).any(func(cell: Vector2i) -> bool: return not town.world.is_barrier(cell) and town.building_at(cell) == null), "%s: the door is open" % what)


func test_homes_move_aside_for_what_is_placed() -> void:
	for type: StringName in [BuildingTypes.TAVERN, BuildingTypes.SMITHY, Decor.CAMPFIRE, Decor.STATUE]:
		var tried := 0
		for origin: Vector2i in [Vector2i(22, 35), Vector2i(24, 36), Vector2i(26, 37), Vector2i(28, 39)]:
			var town := _lived_quarter(true)
			var is_decor := type in [Decor.CAMPFIRE, Decor.STATUE]
			var what := "%s at %s" % [type, origin]
			if (town.check_decor(type, origin) if is_decor else town.check_building(type, origin)) != Town.BuildError.OK:
				continue
			var before := _homes_of(town)
			var places: Dictionary[int, int] = {}
			for id in before:
				places[id] = Housing.places_of(town.buildings[id])
			var size := town.quarter.cells().size()
			var shift := town.room_for_decor(type, origin) if is_decor else town.room_for_building(town.plan_building(type, origin))
			var wanted := shift.moves.map(func(move: HomeShift.Move) -> Rect2i: return move.lot.rect)
			var ids := shift.moves.map(func(move: HomeShift.Move) -> int: return move.home.id)
			var square := shift.square.duplicate()
			var added := shift.added.size()
			check(shift.added.all(func(cell: Vector2i) -> bool: return town.check_cell(cell) == Town.BuildError.OK), "%s: only open meadow is added" % what)
			check(_homes_of(town) == before, "%s: looking changes nothing" % what)
			check(town.place_decor(type, origin) if is_decor else town.place_building(type, origin) != null, "%s: placed" % what)
			tried += 1
			_check_homes(town, before, places, what)
			for i in ids.size():
				check(town.buildings[ids[i]].footprint() == wanted[i], "%s: the home went where the preview said" % what)
			for id in before:
				check(id in ids or town.buildings[id].footprint() == before[id], "%s: the others stay" % what)
			var taken := 1 if is_decor else town.building_at(origin).cells().size()
			check(added <= taken + square.size() and town.quarter.cells().size() == size + added, "%s: the quarter grows no more than it lost" % what)
			for cell: Vector2i in square:
				check(town.quarter.squares.has(cell) and town.building_at(cell) == null, "%s: the square is open" % what)
			# เวลาผ่านไป บ้านไม่ถูกสร้างใหม่ตามมา
			_raise_homes(town)
			_check_homes(town, before, places, what + " later")
		check(tried >= (1 if type == BuildingTypes.SMITHY else 2), "%s finds room in a wide meadow: %d" % [type, tried])


func test_no_family_loses_its_home_when_there_is_no_room() -> void:
	var town := _lived_quarter(false)
	var before := _homes_of(town)
	check(town.check_building(BuildingTypes.TAVERN, Vector2i(24, 36)) == Town.BuildError.NO_ROOM, "no room for a tavern")
	check(town.place_building(BuildingTypes.TAVERN, Vector2i(24, 36)) == null and _homes_of(town) == before, "nothing happened")
	check(BuildController.ERROR_TEXT.has(Town.BuildError.NO_ROOM), "the player is told why")
	# บ้านว่างไม่ขวางใคร
	town.quarter.lived = func(_home: int) -> int: return 0
	town.quarter.forget_room()
	check(town.place_building(BuildingTypes.TAVERN, Vector2i(24, 36)) != null, "empty homes make way")
	# ปิดระบบอยู่ บ้านเปลี่ยนรูปตามที่เหลือแบบเดิม
	town = _lived_quarter(false)
	town.quarter.makes_room = false
	check(town.check_building(BuildingTypes.TAVERN, Vector2i(24, 36)) == Town.BuildError.OK, "the old way still works")


func test_the_quarter_does_not_spread_into_the_fog_or_shops() -> void:
	var town := _lived_quarter(true)
	var beside := Town.cells_in(Rect2i(21, 35, 10, 7)).filter(town.quarter.can_spread)
	check(not beside.is_empty(), "open meadow beside the quarter")
	var spot: Vector2i = beside[0]
	town.quarter.is_taken = func(cell: Vector2i) -> bool: return cell == spot
	check(not town.quarter.can_spread(spot), "kept for shops")
	town.quarter.is_taken = Callable()
	town.world.set_terrain(spot, WorldMap.Terrain.FOREST)
	check(not town.quarter.can_spread(spot), "woods stay")
	check(not town.quarter.can_spread(Vector2i(22, 34)) and not town.quarter.can_spread(Vector2i(22, 35)), "neither the road nor the quarter itself")


func test_homes_face_the_square_of_a_landmark() -> void:
	var town := _lived_quarter(true)
	var shift: HomeShift = null
	var spot := Vector2i.ZERO
	for cell in Town.cells_in(Rect2i(23, 36, 6, 4)):
		if town.check_decor(Decor.CAMPFIRE, cell) == Town.BuildError.OK and town.room_for_decor(Decor.CAMPFIRE, cell).square.size() >= 4:
			spot = cell
			shift = town.room_for_decor(Decor.CAMPFIRE, cell)
			break
	check(shift != null and town.place_decor(Decor.CAMPFIRE, spot), "a campfire with a square")
	if shift == null:
		return
	var facing := 0
	for building: Building in town.buildings.values():
		if building.in_quarter and HomePlan.beside(building.footprint(), building.facing).any(func(cell: Vector2i) -> bool: return town.quarter.squares.has(cell)):
			facing += 1
	check(facing >= 1, "homes look at the fire: %d" % facing)
	# เซฟแล้วเปิดใหม่ได้เหมือนเดิม
	var again := Town.new(town.world)
	again.load_data(town.to_data())
	check(again.quarter.makes_room and again.quarter.squares == town.quarter.squares and _homes_of(again) == _homes_of(town), "the square is saved")
	var held := func(from: Town) -> Array: return from.buildings.values().filter(func(b: Building) -> bool: return b.held).map(func(b: Building) -> int: return b.id)
	check(held.call(again) == held.call(town) and not held.call(town).is_empty(), "so are the homes that moved")
	check(again.quarter.waiting().size() == town.quarter.waiting().size(), "the plan is the same")
	# เซฟก่อนมีระบบนี้
	var data := town.to_data()
	data.erase("makes_room")
	data.erase("squares")
	for saved: Dictionary in data.buildings:
		saved.erase("held")
	var old := Town.new(town.world)
	old.load_data(data)
	check(not old.quarter.makes_room and old.quarter.squares.is_empty() and _homes_of(old).keys() == _homes_of(town).keys(), "old saves open")
	# เอากองไฟออก ลานหายไปด้วย
	check(town.demolish(spot) and town.quarter.squares.is_empty(), "no fire, no square")


func test_trees_grow_between_homes() -> void:
	var sim := _village()
	var town := sim.town
	for cell in Town.cells_in(Rect2i(36, 36, 12, 12)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.stock.add(Goods.Kind.STONE, 5000)
	sim.leases.enabled = false
	sim.paint_homes(Town.cells_in(Rect2i(37, 37, 9, 8)))
	var free := Vector2i(41, 41)
	check(not sim.groves.can_plant(free), "the old way: no trees among homes")
	town.quarter.makes_room = true
	var spots := Town.cells_in(Rect2i(37, 37, 9, 8)).filter(func(cell: Vector2i) -> bool: return town.quarter.has(cell) and not town.quarter.is_way(cell) and town.building_at(cell) == null)
	check(not spots.is_empty() and sim.groves.can_plant(spots[0]), "open ground in the quarter takes a tree")
	for cell: Vector2i in town.quarter.plan.lanes:
		check(not sim.groves.can_plant(cell), "lanes stay clear")
	_raise_homes(town)
	var before := _homes_of(town)
	for id in before:
		check(not sim.groves.can_plant(before[id].position), "no tree through a roof")
	# ถางบ้านหนึ่งหลังแล้วปลูกแทน บ้านรอบๆ อยู่ที่เดิมทั้งตอนปลูกและตอนถอน
	var gone: int = before.keys()[0]
	var garden := before[gone].position
	town.demolish(garden)
	town.paint_homes([garden] as Array[Vector2i])
	check(before.keys().all(func(id: int) -> bool: return id == gone or _homes_of(town).get(id) == before[id]), "taking one home down moves no other")
	check(sim.groves.plant([garden] as Array[Vector2i]) == 1, "a tree where a home was")
	before.erase(gone)
	for turn in 2:
		_raise_homes(town)
		var after := _homes_of(town)
		check(before.keys().all(func(id: int) -> bool: return after.get(id) == before[id]), "a tree moves no home")
		if turn == 0:
			check(sim.groves.lift([garden] as Array[Vector2i]) == 1, "and can be lifted")


## ครัวที่ชาวบ้านขอสร้างเองไม่มีสินค้าเข้าคลัง เจ้าของก็ต้องได้เปิดร้านเหมือนกัน
func test_a_villager_can_open_a_kitchen() -> void:
	var sim := _village()
	var who := sim.villagers[0]
	var spots := Town.cells_in(Rect2i(24, 24, 20, 20)).filter(func(cell: Vector2i) -> bool: return sim.town.check_building(BuildingTypes.KITCHEN, cell) == Town.BuildError.OK)
	var kitchen := sim.town.place_building(BuildingTypes.KITCHEN, spots[0])
	kitchen.keeper = who.id
	var opened := []
	sim.works.opened.connect(func(owner: Villager, building: Building) -> void: opened.append([owner, building]))
	var trade := who.trade
	sim.works._on_finished(kitchen)
	check(opened == [[who, kitchen]] and who.trade == trade, "the cook opened the kitchen")


## ทุ่งโล่ง มีแม่น้ำกว้างสามช่องที่ x = 26 เปิดทางเดินข้ามไว้ปลายล่าง และมีคนพอให้เสนอ
func _noticing_town() -> Simulation:
	var sim := Simulation.new(Vector2i(40, 40), 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	for cell in Town.cells_in(Rect2i(26, 0, 3, 37)):
		sim.world.set_terrain(cell, WorldMap.Terrain.WATER)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(sim.town)
	sim.town.stock.capacity = 5000
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		sim.town.stock.add(kind, 400)
	for i in 12:
		sim.take_in()
	sim.initiatives.enabled = true
	sim.notices.enabled = true
	return sim


## ทุกคนเจอเรื่องนี้คนละครั้ง
func _all_notice(sim: Simulation, kind: Notices.Kind, at: Vector2i, to := Town.NOWHERE) -> void:
	for villager in sim.villagers:
		sim.notices.note(kind, villager, at, to)


func _at_hour(sim: Simulation, hour: float) -> void:
	while absf(sim.hour() - hour) > 0.05:
		sim.ticks += 1


func test_villagers_notice_what_bothers_them() -> void:
	var sim := _noticing_town()
	var who := sim.villagers[0]
	var far := Vector2i(6, 6)
	who.position = Vector2(far)
	who.path = [Vector2i(7, 6), Vector2i(8, 6)] as Array[Vector2i]
	who.tiredness = 0.0
	_at_hour(sim, 12.0)
	sim.notices.observe(who)
	check(sim.notices._found.is_empty(), "nothing to say about a short walk at noon")
	who.tiredness = 0.9
	sim.notices.observe(who)
	check(sim.notices._found.size() == 1 and sim.notices._found.values()[0].kind == Notices.Kind.TIRED, "tired with nowhere to sit")
	sim.notices.observe(who)
	check(sim.notices._found.values()[0].who[who.id] == 1, "the same place counts once a day")
	who.tiredness = 0.0
	_at_hour(sim, 23.0)
	check(not sim.notices.is_lit(far), "no light out here")
	sim.notices.observe(who)
	check(sim.notices._found.size() == 2, "a dark road")
	sim.notices._found.clear()
	for cell in Town.cells_in(Rect2i(far, Vector2i.ONE).grow(1)):
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	sim.notices.observe(who)
	check(sim.notices._found.is_empty(), "the woods are meant to be dark")
	for cell in Town.cells_in(Rect2i(far, Vector2i.ONE).grow(1)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	check(sim.town.place_decor(Decor.LAMP, far + Vector2i(2, 2)) and sim.notices.is_lit(far), "a lamp lights the road")
	check(sim.town.place_decor(Decor.SEAT, far + Vector2i(-2, 2)) and sim.notices.has_seat_near(far), "a bench to rest on")
	var there := sim.pathfinder.find_path(Vector2i(23, 12), Vector2i(31, 12))
	check(sim.notices.is_detour(Vector2i(23, 12), Vector2i(31, 12), there.size()), "around the river takes %d steps" % there.size())
	check(not sim.notices.is_detour(Vector2i(6, 12), Vector2i(6, 32), 60), "a long way on dry land is not about water")
	who.path = []
	sim.notices.enabled = false
	sim.notices._found.clear()
	for i in 300:
		sim.tick()
	check(sim.notices._found.is_empty(), "switched off it notices nothing")


func test_villagers_ask_for_a_lamp_where_it_is_dark() -> void:
	var sim := _noticing_town()
	var town := sim.town
	town.place_road(_line(Vector2i(4, 8), Vector2i(12, 8)))
	var dark := Vector2i(8, 8)
	for villager in sim.villagers.slice(0, 2):
		sim.notices.note(Notices.Kind.DARK, villager, dark)
	check(sim.initiatives._propose_noticed().is_empty(), "two people are not enough")
	_all_notice(sim, Notices.Kind.DARK, dark)
	var item := sim.initiatives._propose_noticed()
	check(not item.is_empty() and item.target == Decor.LAMP and Vector2(item.cell - dark).length() <= 5.0, "a lamp near the dark road")
	check(not town.has_road(item.cell) and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return town.has_road(item.cell + step)), "beside the road, not on it")
	check(sim.villagers.any(func(who: Villager) -> bool: return who.id == item.who) and str(sim.notices.people(sim.notices.pressing()[0]).size() - 1) in item.reason, "from someone who walked there, with how many agree")
	sim.initiatives.pending = item
	sim.initiatives.approve()
	check(town.decor_at(item.cell) == Decor.LAMP and sim.notices.is_lit(dark), "the lamp stands and lights it")
	check(sim.notices.pressing().is_empty(), "nobody complains about it any more")
	check(sim.villagers[-1].memories.any(func(m: Dictionary) -> bool: return m.kind == Memories.Kind.HEARD), "those who walked in the dark are glad")
	_all_notice(sim, Notices.Kind.DARK, dark)
	check(sim.initiatives._propose_noticed().is_empty(), "no second lamp in the light")


func test_a_no_only_quiets_that_part_of_town() -> void:
	var sim := _noticing_town()
	for turn in 2:
		_all_notice(sim, Notices.Kind.TIRED, Vector2i(6, 6))
		_all_notice(sim, Notices.Kind.TIRED, Vector2i(6, 32))
		# คนละครั้งต่อวัน สองวันจึงพอ
		sim.notices._day += 1
	var first := sim.initiatives._propose_noticed()
	check(not first.is_empty() and first.target == Decor.SEAT, "a bench")
	sim.initiatives.pending = first
	sim.initiatives.veto()
	var second := sim.initiatives._propose_noticed()
	check(not second.is_empty() and Vector2(second.cell - first.cell).length() > 15.0, "another part of town may still ask")
	sim.initiatives.pending = second
	sim.initiatives.veto()
	check(sim.initiatives._propose_noticed().is_empty(), "both were told no")


func test_villagers_ask_for_a_bridge() -> void:
	var sim := _noticing_town()
	var from := Vector2i(23, 12)
	var to := Vector2i(31, 12)
	var before := sim.pathfinder.find_path(from, to).size()
	_all_notice(sim, Notices.Kind.DETOUR, from, to)
	var item := sim.initiatives._propose_noticed()
	check(not item.is_empty() and int(item.kind) == Initiatives.Kind.BRIDGE and int(item.kind) == 7, "a bridge")
	if item.is_empty():
		return
	check(sim.town.is_water(item.cell) and not sim.town.is_water(item.path[0]) and not sim.town.is_water(item.path[-1]), "from bank to bank")
	check(item.cost == sim.town.path_cost(item.path), "at the usual price")
	sim.initiatives.pending = item
	sim.initiatives.approve()
	sim.pathfinder.rebuild(sim.town)
	var after := sim.pathfinder.find_path(from, to).size()
	check(after > 0 and after + Initiatives.BRIDGE_SAVES <= before, "walking across takes %d steps, not %d" % [after, before])
	var near := Vector2i(23, 16)
	_all_notice(sim, Notices.Kind.DETOUR, near, Vector2i(31, 16))
	check(sim.initiatives._propose_noticed().is_empty(), "no second bridge next to it")


func test_asked_for_things_do_not_block_the_way() -> void:
	var sim := _noticing_town()
	# ช่องแคบกว้างหนึ่งช่องระหว่างน้ำสองผืน
	for cell in Town.cells_in(Rect2i(4, 20, 10, 1)):
		if cell.x != 8:
			sim.world.set_terrain(cell, WorldMap.Terrain.WATER)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(sim.town)
	check(sim.initiatives._is_in_the_way(Vector2i(8, 20)), "the only gap stays open")
	check(not sim.initiatives._is_in_the_way(Vector2i(8, 26)), "open ground is free")
	var home := sim.town.place_building(BuildingTypes.COTTAGE, Vector2i(8, 30))
	for cell: Vector2i in HomePlan.Lot.of(home).edges()[home.facing]:
		check(sim.initiatives._is_in_the_way(cell), "the front door stays clear")


func test_notices_survive_a_save() -> void:
	var sim := _noticing_town()
	_all_notice(sim, Notices.Kind.DARK, Vector2i(6, 6))
	_all_notice(sim, Notices.Kind.DETOUR, Vector2i(23, 12), Vector2i(31, 12))
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	check(copy.notices.enabled and copy.notices.pressing().size() == 2, "what they noticed is saved")
	check(copy.notices.to_data() == sim.notices.to_data(), "all of it")
	var old: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	old.erase("notices")
	var older := Simulation.from_data(old)
	check(not older.notices.enabled and older.notices.pressing().is_empty(), "an old save starts with nothing noticed")
	sim.notices._day = 0
	for i in Notices.KEEP_DAYS + 2:
		sim.notices._day += 1
		sim.notices._forget_old()
	check(sim.notices.pressing().is_empty(), "forgotten when nobody meets it again")


## เมืองที่เปิดระบบเงินมีที่ใช้ ของเต็มคลัง ไม่มีภัย
func _fit_town() -> Simulation:
	var sim := _open_town(Eras.Era.TOWN)
	sim.fitness.enabled = true
	sim.shops.enabled = true
	sim.raids.peaceful = true
	sim.stories.enabled = false
	sim.town.stock.capacity = 900
	for kind: int in Goods.Kind.values():
		sim.town.stock.add(kind as Goods.Kind, 200)
	return sim


func _run_errand(sim: Simulation, who: Villager) -> void:
	who.position = Vector2(who.work_cell)
	who.path.clear()
	for i in 900:
		if who.task == Villager.Task.NONE:
			return
		if who.task in Shops.TASKS:
			sim.shops.advance(who, 0.1)
		elif who.task in Sickness.TASKS:
			sim.sickness.advance(who, 0.1)
		else:
			sim.heroes.advance(who, 0.1)


func test_strength_agility_and_vigor_matter() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	var who := sim.villagers[0]
	var plain := [Battle.damage_of(who), Heroes.soften(who, 1.0), who.speed(), WorkSystem.effort(who)]
	check(is_equal_approx(plain[1], 1.0) and who.stat(Fitness.Stat.VIGOR) == 0.0, "nobody starts trained")
	who.train(Fitness.Stat.STRENGTH, 5.0)
	check(is_equal_approx(Battle.damage_of(who), plain[0] * 1.15) and is_equal_approx(WorkSystem.effort(who), plain[3] * 1.05), "strength hits harder and works faster")
	who.train(Fitness.Stat.AGILITY, 5.0)
	check(is_equal_approx(who.speed(), plain[2] * 1.06) and Heroes.soften(who, 1.0) < 1.0, "agility walks faster and dodges")
	var dodging := Heroes.soften(who, 1.0)
	who.train(Fitness.Stat.VIGOR, 50.0)
	check(who.vigor == Fitness.MOST and Heroes.soften(who, 1.0) < dodging, "vigor hurts less and stops at the top")
	var weary := sim.villagers[1]
	who.tiredness = 0.0
	weary.tiredness = 0.0
	sim.rest.grow_tired(who, 60.0)
	sim.rest.grow_tired(weary, 60.0)
	check(who.tiredness < weary.tiredness, "vigor tires later")
	who.gear = Fitness.HERO_GEAR
	check(Heroes.soften(who, 1.0) > 0.35, "even the best fighter still gets hurt")
	# ความสู้ของคนที่ไม่เคยลงทุนเหมือนเดิมทุกอย่าง
	check(Heroes.strike_of(weary) == 1.0 and Heroes.soften(weary, 1.0) == 1.0, "untrained people are as before")


func test_people_pay_to_train() -> void:
	var sim := _fit_town()
	var yard := _place(sim, BuildingTypes.TRAINING_YARD)
	check(yard != null, "a yard")
	var who := sim.villagers[0]
	who.traits.assign([Traits.Kind.BRAVE])
	who.tiredness = 0.0
	who.hunger = 0.0
	who.talent = 1
	who.purse = Fitness.KEEP
	var asks := func() -> bool:
		for i in 60:
			sim.ticks += 1
			if sim.fitness.seek(who, 17.0):
				return true
		return false
	check(not asks.call(), "no coins, no course")
	who.purse = 30
	sim.fitness.enabled = false
	check(not asks.call(), "nothing happens when it is off")
	sim.fitness.enabled = true
	who.gear = Fitness.FIGHTER_GEAR
	check(asks.call() and who.course != -1 and who.next_task == Villager.Task.TRAIN, "walks to the yard")
	var stat := who.course
	var fee := Fitness.fee_of(who, stat as Fitness.Stat)
	var town_had := sim.trade.coins
	_run_errand(sim, who)
	check(who.purse == 30 - fee and sim.trade.coins == town_had + fee, "the fee goes to the town")
	check(who.trained(stat) > 0.0 and who.course == -1, "and makes the person better")
	check(not asks.call(), "one course a day")
	var first := who.trained(stat)
	who.train(stat, 8.0 - first)
	check(Fitness.fee_of(who, stat as Fitness.Stat) > fee, "the better, the dearer")
	who.course = stat
	sim.fitness.finish_course(who)
	check(who.trained(stat) - 8.0 < first, "and the slower")
	check(Fitness.focus_of(who) != stat, "then other sides catch up")


func test_a_teaching_hero_earns_from_courses() -> void:
	var sim := _fit_town()
	var yard := _place(sim, BuildingTypes.TRAINING_YARD)
	var who := sim.villagers[0]
	var coach := sim.villagers[1]
	coach.hero = Heroes.Kind.SWORDSMAN
	coach.task = Villager.Task.TEACH
	coach.work_building = yard.id
	who.work_building = yard.id
	who.purse = 10
	var had := coach.purse
	who.course = Fitness.Stat.STRENGTH
	sim.fitness.begin_course(who)
	sim.fitness.finish_course(who)
	check(coach.purse == had + Fitness.COACH_COINS and is_equal_approx(who.strength, Fitness.GAIN * Fitness.COACHED * Minds.LEARNING[who.talent]), "the teacher earns and helps")


func test_armor_is_bought_step_by_step() -> void:
	var sim := _fit_town()
	var shop := _place(sim, BuildingTypes.ARMORY)
	var hero := sim.villagers[0]
	hero.hero = Heroes.Kind.SWORDSMAN
	hero.purse = 200
	var paid: Array[int] = []
	for i in Fitness.HERO_GEAR:
		shop.ready = 3.0
		var before := hero.purse
		check(sim.shops.cost_for(hero, BuildingTypes.ARMORY) == sim.fitness.gear_price(hero), "the shelf asks the price of the next step")
		sim.shops._buy(hero, shop)
		paid.append(before - hero.purse)
		check(hero.gear == i + 1, "one step at a time")
	check(paid[0] < paid[1] and paid[1] < paid[2], "each step costs more: %s" % [paid])
	check(not sim.fitness.wants_gear(hero) and sim.shops.cost_for(hero, BuildingTypes.ARMORY) == sim.shops.price_of(BuildingTypes.ARMORY), "then the shop is as before")
	var valor := hero.valor
	shop.ready = 1.0
	sim.shops._buy(hero, shop)
	check(hero.valor > valor and hero.gear == Fitness.HERO_GEAR, "more swords give valor as before")
	var brave := sim.villagers[1]
	brave.traits.assign([Traits.Kind.BRAVE])
	brave.gear = Fitness.FIGHTER_GEAR
	check(not sim.fitness.wants_gear(brave), "the best armor is for heroes")
	var timid := sim.villagers[2]
	timid.traits.assign([Traits.Kind.TIMID])
	check(not sim.fitness.wants_gear(timid), "timid people do not want armor")
	# เก็บเงินใกล้ครบแล้วไม่ใช้กับอย่างอื่น
	hero.gear = 0
	hero.purse = sim.fitness.gear_price(hero) + Fitness.HERO_KEEP - 1
	shop.ready = 1.0
	check(sim.fitness.is_saving(hero) and sim.fitness.dish_for(hero) == -1 and "เก็บเงินซื้อ" in sim.minds.thought(hero), "saves for it")
	check(sim.fitness.gear_fund(hero) == hero.purse and sim.wages._home_money(hero) == 0 and sim.wages._home_money(timid) == timid.purse, "the family does not spend it on the house")
	hero.purse += 1
	check(not sim.fitness.is_saving(hero), "until it can be paid")
	sim.fitness.enabled = false
	check(sim.wages._home_money(hero) == hero.purse and not sim.fitness.seek(hero, 12.0), "all as before when it is off")
	sim.fitness.enabled = true
	check(sim.fitness.seek(hero, 12.0) and hero.task == Villager.Task.GO_TO_SHOP, "then goes straight to the shop")


func test_a_special_dish_makes_people_better_for_a_day() -> void:
	var sim := _fit_town()
	var kitchen := _place(sim, BuildingTypes.KITCHEN)
	var who := sim.villagers[0]
	who.hero = Heroes.Kind.SWORDSMAN
	who.gear = Fitness.HERO_GEAR
	who.purse = 20
	kitchen.ready = 2.0
	var meat := sim.town.stock.amount(Goods.Kind.MEAT)
	sim.shops._buy(who, kitchen)
	check(who.boost == Fitness.Stat.STRENGTH and who.stat(Fitness.Stat.STRENGTH) == Fitness.BOOST and who.strength == 0.0, "strong for now")
	check(sim.town.stock.amount(Goods.Kind.MEAT) == meat - 1 and who.purse == 20 - sim.shops.price_of(BuildingTypes.KITCHEN) - Fitness.DISH_PRICE, "costs meat and coins")
	who.course = Fitness.Stat.STRENGTH
	sim.fitness.finish_course(who)
	check(is_equal_approx(who.strength, Fitness.GAIN * Fitness.FED * Minds.LEARNING[who.talent]), "and learns more at the yard")
	for i in int(Fitness.BOOST_DAYS * Simulation.DAY_SECONDS / Simulation.STEP / Fitness.CHECK_TICKS) + 2:
		sim.fitness.tick(i * Fitness.CHECK_TICKS)
	check(who.boost == -1 and who.boost_left == 0.0, "it wears off")
	for kind: Goods.Kind in Fitness.DISH_USES:
		sim.town.stock.spend({kind: sim.town.stock.amount(kind)})
	check(sim.fitness.dish_for(who) == -1, "no meat, fish or bread, no special dish")


func test_the_infirmary_heals_and_never_turns_away_the_poor() -> void:
	var sim := _fit_town()
	var house := _place(sim, BuildingTypes.INFIRMARY)
	check(house != null, "an infirmary")
	var hurt := sim.villagers[0]
	hurt.health = 0.6
	hurt.purse = 0
	check(not sim.fitness.seek(hurt, 10.0) and sim.fitness.ward_pace() == 1.0, "nobody works there yet")
	sim.villagers[1].post = BuildingTypes.INFIRMARY
	check(sim.fitness.ward_pace() == Fitness.WARD, "people in bed heal faster")
	check(sim.fitness.seek(hurt, 10.0) and hurt.task == Villager.Task.GO_TO_CARE and hurt.work_building == house.id, "the hurt walk there")
	_run_errand(sim, hurt)
	check(is_equal_approx(hurt.health, 0.6 + Fitness.CARE_HEAL) and hurt.purse == 0, "treated for free")
	var weary := sim.villagers[2]
	weary.tiredness = 0.9
	weary.purse = 20
	check(sim.fitness.seek(weary, 10.0), "tired people with coins come too")
	_run_errand(sim, weary)
	check(weary.purse == 20 - Fitness.CARE_PRICE and is_equal_approx(weary.tiredness, 0.9 - Fitness.CARE_REST), "rested for a fee")
	weary.tiredness = 0.9
	check(not sim.fitness._seek_care(weary, 10.0), "once a day")
	check(sim.fitness.quality_of(weary) > sim.fitness.quality_of(sim.villagers[3]), "good care is a better life")
	# คนป่วยยังไปเรือนสมุนไพรตามเดิม ไม่ปนกัน
	sim.sickness.enabled = true
	sim.sickness.infect(hurt)
	hurt.drop_task()
	check(not sim.sickness.seek(hurt, 10.0), "a cold is for the herb house")


func test_the_tavern_cheers_up_the_sad() -> void:
	var sim := _fit_town()
	var who := sim.villagers[0]
	who.dream = Minds.Dream.FRIENDS
	who.traits.clear()
	who.purse = 20
	who.tiredness = 0.5
	who.mood = 0.8
	for home: Building in sim.town.buildings.values():
		home.is_tent = false
	sim.fitness.pamper(who)
	check(who.purse == 20, "happy people just drink")
	who.mood = 0.4
	sim.fitness.pamper(who)
	check(who.purse == 20 - Fitness.PAMPER_PRICE and who.tiredness < 0.5 and Memories.Kind.RELAXED in who.memories.map(func(m: Dictionary) -> int: return m.kind), "the sad pay to relax")
	(sim.town.buildings[who.home] as Building).is_tent = true
	check(sim.fitness.spare_of(who) == 0, "tent families save for the house first")


func test_fitness_survives_a_save_and_old_saves_open() -> void:
	var sim := _fit_town()
	var who := sim.villagers[0]
	who.train(Fitness.Stat.AGILITY, 3.5)
	who.gear = 2
	who.boost = Fitness.Stat.VIGOR
	who.boost_left = 100.0
	sim.fitness._trained[who.id] = 4
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	var same := copy.villagers[0]
	check(same.agility == 3.5 and same.gear == 2 and same.boost == Fitness.Stat.VIGOR and copy.fitness.enabled and copy.fitness._trained[who.id] == 4, "kept")
	data.erase("fitness")
	for old: Dictionary in data.villagers:
		for field: String in ["strength", "agility", "vigor", "gear", "boost", "boost_left", "course"]:
			old.erase(field)
	var before := Simulation.from_data(data)
	check(not before.fitness.enabled and before.villagers[0].stat(Fitness.Stat.AGILITY) == 0.0 and before.villagers[0].course == -1, "an old save opens untrained")
	before.fitness.enabled = true
	for i in 300:
		before.tick()
	check(true, "and goes on")


func test_a_stronger_town_meets_more_foes() -> void:
	var sim := _fit_town()
	check(sim.fitness.renown() == 1.0, "an untrained town is as before")
	var plain := sim.raids.size_of(Foe.Kind.WOLF, sim.ticks, 3.0)
	for villager in sim.villagers:
		villager.gear = 2
		villager.strength = 8.0
		villager.vigor = 8.0
	var gain := Heroes.strike_of(sim.villagers[0]) / Heroes.soften(sim.villagers[0], 1.0)
	check(sim.fitness.renown() > 1.0 and sim.fitness.renown() <= Fitness.MOST_RENOWN and sim.fitness.renown() < gain, "more foes, but less than what was gained")
	check(sim.raids.size_of(Foe.Kind.WOLF, sim.ticks, 3.0) >= plain, "bigger packs")
	sim.fitness.enabled = false
	check(sim.fitness.renown() == 1.0 and sim.raids.size_of(Foe.Kind.WOLF, sim.ticks, 3.0) == plain, "nothing when it is off")


func test_saving_for_armor_skips_the_drink() -> void:
	var sim := _fit_town()
	var shop := _place(sim, BuildingTypes.ARMORY)
	shop.ready = 1.0
	var hero := sim.villagers[0]
	hero.hero = Heroes.Kind.SWORDSMAN
	hero.purse = sim.fitness.gear_price(hero) + Fitness.HERO_KEEP - 1
	var had := hero.purse
	sim.wages.buy_drink(hero)
	check(hero.purse == had, "just talks tonight")
	sim.fitness.enabled = false
	sim.wages.buy_drink(hero)
	check(hero.purse == had - Wages.DRINK_PRICE, "pays as before when it is off")


## เมืองของ _fit_town ที่มีเรือนสมุนไพรและนักปรุงยาหนึ่งคน
func _potion_town() -> Simulation:
	var sim := _fit_town()
	sim.potions.enabled = true
	check(_place(sim, BuildingTypes.HERBALIST) != null, "room for the herb house")
	for villager in sim.villagers:
		villager.traits.assign([Traits.Kind.KIND])
		villager.dream = Minds.Dream.FRIENDS
		villager.purse = 30
	sim.villagers[0].post = BuildingTypes.HERBALIST
	return sim


func _know_all(sim: Simulation) -> void:
	sim.potions.known.assign([1.0, 1.0, 1.0])
	sim.potions.project = -1


func test_potions_are_discovered_one_by_one() -> void:
	var sim := _potion_town()
	var maker := sim.villagers[0]
	sim.potions.choose(Potions.Kind.STAMINA)
	var crops := sim.town.stock.amount(Goods.Kind.CROPS)
	sim.potions.work(maker, 45.0)
	var by_day := sim.potions.known[Potions.Kind.STAMINA]
	check(by_day > 0.0 and by_day < 1.0 and sim.town.stock.amount(Goods.Kind.CROPS) == crops - 1, "each try takes time and a crop")
	sim.potions.choose(Potions.Kind.HEAL)
	sim.potions.choose(Potions.Kind.STAMINA)
	check(sim.potions.known[Potions.Kind.STAMINA] == by_day, "switching loses nothing")
	while Shifts.is_within(sim.hour(), Potions.NIGHT_HOURS) == false:
		sim.ticks += 100
	sim.potions.work(maker, 45.0)
	check(is_equal_approx(sim.potions.known[Potions.Kind.STAMINA] - by_day, by_day / Potions.DAY_PACE), "nights are quiet and go faster")
	var found: Array[int] = []
	sim.potions.discovered.connect(func(kind: Potions.Kind, _by: Villager) -> void: found.append(kind))
	for i in 120:
		sim.potions.work(maker, 45.0)
	check(found == [Potions.Kind.STAMINA, Potions.Kind.HEAL, Potions.Kind.STRENGTH] and sim.potions.project == -1, "the chosen one first, then the rest: %s" % [found])
	check(sim.potions.shelf == [Potions.SHELF, Potions.SHELF, Potions.SHELF], "then bottles fill the shelf and stop: %s" % [sim.potions.shelf])
	check(sim.chronicle.entries.any(func(entry: Dictionary) -> bool: return entry.kind == Chronicle.Kind.DISCOVERY and maker.name in Chronicle.text(entry)), "written in the chronicle")
	sim.potions.shelf.assign([0, 0, 0])
	sim.town.stock.spend({Goods.Kind.FRUIT: sim.town.stock.amount(Goods.Kind.FRUIT)})
	sim.potions.work(maker, 45.0)
	sim.potions.work(maker, 45.0)
	check(sim.potions.shelf[Potions.Kind.HEAL] == 0 and sim.potions.shelf[Potions.Kind.STRENGTH] > 0 and sim.potions.lacking() == Goods.Kind.FRUIT, "no fruit, no healing potion")


func test_potions_are_bought_and_drunk_in_time() -> void:
	var sim := _potion_town()
	_know_all(sim)
	sim.potions.shelf.assign([3, 3, 3])
	var hero := sim.villagers[1]
	hero.hero = Heroes.Kind.SWORDSMAN
	hero.gear = Fitness.HERO_GEAR
	check(sim.potions.seek(hero, 12.0) and hero.task == Villager.Task.GO_TO_SHOP, "goes to the herb house")
	_run_errand(sim, hero)
	check(Potions.carried(hero, Potions.Kind.HEAL) == 1 and hero.purse == 30 - Potions.PRICES[Potions.Kind.HEAL] and sim.potions.shelf[Potions.Kind.HEAL] == 2, "pays and carries it")
	check(not sim.potions.seek(hero, 23.0), "the shop is closed at night")
	sim.potions.sell(hero)
	sim.potions.sell(hero)
	check(hero.potions == {Potions.Kind.HEAL: 2, Potions.Kind.STRENGTH: 1} and sim.potions.want_of(hero) == -1, "a hero carries this much: %s" % [hero.potions])
	hero.health = 0.4
	sim.potions.heal(hero)
	check(is_equal_approx(hero.health, 0.4 + Potions.HEALS) and Potions.carried(hero, Potions.Kind.HEAL) == 1, "drinks when badly hurt")
	sim.potions.heal(hero)
	check(Potions.carried(hero, Potions.Kind.HEAL) == 1, "but not for a scratch")
	check(not sim.potions.prime(hero), "a hero keeps the tonic for a fight")
	var strike := Heroes.strike_of(hero)
	sim.potions.brace(hero)
	check(Heroes.strike_of(hero) > strike and hero.strength == 0.0, "stronger in the fight only")
	for i in int(Potions.TONIC_DAYS * Simulation.DAY_SECONDS / Simulation.STEP / Potions.CHECK_TICKS) + 2:
		sim.potions.tick(i * Potions.CHECK_TICKS)
	check(hero.tonic_left == 0.0 and Heroes.strike_of(hero) == strike, "it wears off")
	var worker := sim.villagers[2]
	check(sim.potions.want_of(worker) == Potions.Kind.STRENGTH or sim.potions.want_of(worker) == -1, "a rested neighbor has no need to wake up")
	worker.dream = Minds.Dream.RICH
	worker.tiredness = 0.8
	check(sim.potions.want_of(worker) == Potions.Kind.STAMINA, "a tired hard worker does")
	sim.potions.sell(worker)
	while Rest.is_night_for(worker, sim.hour()):
		sim.ticks += 100
	sim.potions.tick(0)
	check(is_equal_approx(worker.tiredness, 0.8 - Potions.WAKES) and worker.potions.is_empty(), "and goes on working")


func test_free_potions_and_the_poor() -> void:
	var sim := _potion_town()
	_know_all(sim)
	sim.potions.shelf.assign([1, 0, 0])
	var brave := sim.villagers[1]
	brave.traits.assign([Traits.Kind.BRAVE])
	brave.purse = 0
	check(sim.potions.want_of(brave) == -1, "no coins, no potion")
	sim.potions.is_free_for_fighters = true
	check(sim.potions.want_of(brave) == Potions.Kind.HEAL, "unless the town gives it")
	var coins := sim.trade.coins
	sim.potions.sell(brave)
	check(Potions.carried(brave, Potions.Kind.HEAL) == 1 and brave.purse == 0 and sim.trade.coins == coins, "for free")
	check(sim.potions.shelf[Potions.Kind.HEAL] == 0 and sim.potions.want_of(brave) == -1, "the shelf is empty")
	check(not sim.potions.sell_to_visitor(), "nothing left for visitors")
	sim.potions.shelf.assign([0, Potions.SHELF, 0])
	check(sim.potions.sell_to_visitor() and sim.trade.coins > coins, "visitors buy what is left over")


func test_an_alchemist_works_nights_when_another_minds_the_sick() -> void:
	var sim := _potion_town()
	sim.shifts.enabled = true
	sim.shifts.update()
	check(sim.villagers[0].shift == Villager.Shift.DAY, "the only healer stays with the sick")
	var second := sim.villagers[3]
	second.post = BuildingTypes.HERBALIST
	second.traits.assign([Traits.Kind.NIGHT_OWL])
	sim.shifts.update()
	check(second.shift == Villager.Shift.NIGHT and sim.villagers[0].shift == Villager.Shift.DAY, "the night owl brews")
	check(Shifts.work_of(second) == Shifts.BREWING, "and says so")
	check(sim.shifts.seek_duty(second, 23.0) and sim.town.buildings[second.work_building].type == BuildingTypes.HERBALIST, "at the herb house")
	check(not Shifts.is_keeping(second), "not at the tavern")
	var house: Building = sim.town.buildings[second.work_building]
	check((Vector2(second.work_cell) - house.middle()).normalized().dot(Vector2.from_angle(PI / 2.0 - house.yaw())) > 0.7, "the pot stands by the front door")
	var before := sim.potions.known[Potions.Kind.HEAL]
	_run_errand(sim, second)
	check(sim.potions.known[Potions.Kind.HEAL] > before, "a night of work brings it closer")
	sim.potions.enabled = false
	sim.shifts.update()
	check(second.shift == Villager.Shift.DAY, "days only when it is off")


func test_people_become_heroes_by_investing() -> void:
	var sim := _potion_town()
	var who := sim.villagers[1]
	who.traits.assign([Traits.Kind.KIND])
	who.agility = 4.0
	who.vigor = 2.0
	check(Heroes.by_investment(who) == 0.5, "strong but poorly kept is halfway")
	who.life = Heroes.INVEST_LIFE
	check(Heroes.readiness(who) == 1.0 and Heroes.by_deeds(who) < 1.0 and Heroes.by_work(who) < 1.0, "a good life and training are enough")
	check(Heroes.kind_for(who) == Heroes.Kind.RANGER, "the quick take the bow")
	var other := sim.villagers[2]
	other.traits.assign([Traits.Kind.KIND])
	other.life = 1.0
	other.strength = 9.0
	other.agility = 5.0
	check(Heroes.by_merit(sim.villagers)[0] == other, "who did more goes first")
	for i in range(3, 3 + sim.heroes.limit()):
		sim.villagers[i].hero = Heroes.Kind.SWORDSMAN
	check(not sim.heroes.spark(other), "no more heroes than before")
	sim.villagers[3].hero = -1
	check(sim.heroes.spark(other) and other.hero == Heroes.Kind.SWORDSMAN and not sim.heroes.spark(who), "one place, one hero")


func test_potions_survive_a_save_and_old_saves_open() -> void:
	var sim := _potion_town()
	var who := sim.villagers[1]
	who.potions = {Potions.Kind.HEAL: 1}
	who.tonic_left = 50.0
	who.life = 0.4
	sim.potions.known.assign([1.0, 0.3, 0.0])
	sim.potions.project = Potions.Kind.STRENGTH
	sim.potions.shelf.assign([2, 0, 0])
	sim.potions.is_free_for_fighters = true
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	check(copy.potions.to_data() == sim.potions.to_data() and copy.villagers[1].potions == who.potions and copy.villagers[1].tonic_left == 50.0, "kept")
	data.erase("potions")
	for person: Dictionary in data.villagers:
		for field: String in ["potions", "tonic_left", "life"]:
			person.erase(field)
	var before := Simulation.from_data(data)
	check(not before.potions.enabled and before.villagers[1].potions.is_empty() and not before.potions.seek(before.villagers[1], 12.0), "an old save opens without potions")
	before.potions.enabled = true
	for i in 300:
		before.tick()
	check(before.potions.project == Potions.Kind.HEAL, "and starts from the first recipe")


func test_every_post_can_say_what_it_makes() -> void:
	var who := Villager.new()
	who.work_kind = Goods.Kind.CLOTH
	for post: StringName in Shops.SERVICES + Shops.TYPES + ([&""] as Array[StringName]):
		who.post = post
		check(VillagerPanel._making(who) != "", "work left over after a new job as %s" % post)


# ===== หอกิลด์และผู้ท้าดวล (T113 เฟส 8)

func _duel_town(with_hall := true) -> Simulation:
	var sim := _open_town(1)
	sim.shops.enabled = true
	sim.fitness.enabled = true
	sim.guild.enabled = true
	sim.duels.enabled = true
	sim.raids.level = Raids.Level.CALM
	if with_hall:
		_place(sim, BuildingTypes.GUILD_HALL)
	for i in 2:
		sim.villagers[i].hero = [Heroes.Kind.SWORDSMAN, Heroes.Kind.HAMMER][i]
		sim.villagers[i].traits.assign([Traits.Kind.BRAVE])
	sim.trade.coins = 400
	sim.ticks = Raids.tick_of(Duels.FIRST_DAY, 9.0)
	return sim


func test_the_brave_join_the_guild_and_earn_ranks() -> void:
	var sim := _duel_town()
	var hero := sim.villagers[0]
	hero.purse = Guild.FEE
	var is_asking := func(who: Villager) -> bool:
		for i in 40:
			sim.ticks += 1
			if sim.guild.seek(who, 12.0):
				return true
		return false
	check(not is_asking.call(hero), "the last coins stay with him")
	hero.purse = 40
	sim.villagers[2].purse = 40
	sim.villagers[2].traits.assign([Traits.Kind.TIMID])
	check(not is_asking.call(sim.villagers[2]), "the timid do not ask")
	var coins := sim.trade.coins
	check(is_asking.call(hero) and hero.task == Villager.Task.JOIN_GUILD, "he goes to the hall")
	hero.position = Vector2(hero.work_cell)
	hero.path.clear()
	for i in 200:
		if hero.task == Villager.Task.JOIN_GUILD:
			sim.guild.advance(hero, Simulation.STEP)
	check(hero.rank == 0 and hero.purse == 40 - Guild.FEE and sim.trade.coins == coins + Guild.FEE, "pays the fee and gets a wooden badge")
	check(not is_asking.call(hero), "once is enough")
	sim.guild.reward(hero, Foe.Kind.WOLF)
	check(hero.purse == 40 - Guild.FEE + Guild.BOUNTY[Foe.Kind.WOLF] and hero.glory == Guild.FELL_GLORY, "a bounty for each foe")
	sim.guild.credit(hero, Guild.GLORY[1])
	check(hero.rank == 1 and Guild.bounty_of(hero, Foe.Kind.WOLF) > Guild.BOUNTY[Foe.Kind.WOLF], "a better badge pays better")
	check(sim.guild.members().size() == 1 and sim.guild.members()[0] == hero and Guild.short_of(hero) > 0, "one member")
	var before := hero.purse
	sim.guild.reward(sim.villagers[1], Foe.Kind.OGRE)
	check(sim.villagers[1].purse == 0 or sim.villagers[1].glory == 0.0, "others fight for free")
	sim.town.demolish(sim.guild.hall().origin)
	sim.guild.reward(hero, Foe.Kind.OGRE)
	check(hero.purse == before and hero.rank == 1, "no hall, no pay, but the badge stays")


func test_a_rival_comes_and_waits_for_an_answer() -> void:
	var sim := _duel_town(false)
	var state := sim._rng.state
	sim.duels.tick(sim.ticks - sim.ticks % Duels.CHECK_TICKS, Simulation.STEP)
	check(sim.duels.state == Duels.State.AWAY and sim.duels.next_tick > sim.ticks, "word travels first")
	check(sim.duels.send(Region.Place.SALT_BAY) and sim.duels.state == Duels.State.COMING, "sets out")
	check(sim._rng.state == state, "does not touch the dice of the town")
	check(sim.duels.guest.who not in sim.residents(), "a guest is not one of us")
	check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING), "walks in and asks")
	var people := sim.duels.candidates()
	check(people.size() == 2 and people.all(Heroes.is_hero), "only the heroes may answer")
	check(sim.duels.known_stance() == -1, "nobody knows how he fights")
	var best := maxf(sim.duels.chance_of(people[0], Bout.Stance.PRESS), sim.duels.chance_of(people[1], Bout.Stance.PRESS))
	check(best > 0.3 and best < 0.85, "an even fight: %s" % best)
	var coins := sim.trade.coins
	sim.duels.refuse()
	check(sim.duels.state == Duels.State.LEAVING and sim.trade.coins == coins and sim.region.friendship[Region.Place.SALT_BAY] == 0.0, "no is free")
	check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.AWAY), "and goes home")
	check(sim.duels.next_tick >= sim.ticks + 3 * roundi(Simulation.DAY_SECONDS / Simulation.STEP), "not again for days")


func test_the_duel_window_opens_with_or_without_a_volunteer() -> void:
	for has_fighter: bool in [true, false]:
		var sim := _duel_town()
		var panel := DuelPanel.new()
		root.add_child(panel)
		panel.setup(sim)
		if not has_fighter:
			for who in sim.villagers:
				who.health = 0.1
		sim.duels.send(Region.Place.SALT_BAY)
		check(_comes(sim, 3000, func() -> bool:
			if not has_fighter:
				for who in sim.villagers:
					who.health = 0.1
			return sim.duels.state == Duels.State.ASKING), "asks")
		check((sim.duels.volunteer() != null) == has_fighter, "someone can answer: %s" % has_fighter)
		check(panel.visible and panel._people.get_child_count() == int(has_fighter), "the window shows %d" % panel._people.get_child_count())
		check(panel._accept.disabled == not has_fighter, "yes only with a fighter")
		panel.queue_free()


func test_a_duel_is_fought_before_a_crowd_and_nobody_dies() -> void:
	for wins in 2:
		var sim := _duel_town()
		var hero := sim.villagers[0]
		hero.rank = 0
		hero.purse = 0
		sim.duels.send(Region.Place.GREY_MINE)
		check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING), "asks")
		var rival := sim.duels.guest
		check(sim.duels.known_stance() == rival.stance and Bout.BEATS[Duels.answer_to(rival.stance)] == rival.stance, "the guild knows his way")
		check(not sim.duels.accept(sim.villagers[5], Bout.Stance.PRESS), "not just anyone")
		var coins := sim.trade.coins
		var fame := sim.heroes.fame
		var valor := hero.valor
		var stake := sim.duels.stake
		check(sim.duels.pot() == stake * 2 and sim.trade.coins == coins, "both sides will put in the same")
		check(sim.duels.accept(hero, Duels.answer_to(rival.stance)), "accepted")
		check(sim.trade.coins == coins - stake and sim.duels.pot() == stake * 2, "the town puts in its half")
		check(_comes(sim, 1500, func() -> bool: return sim.duels.state == Duels.State.FIGHTING), "both in the ring")
		check(sim.duels.crowd().size() >= 3, "people come to watch: %d" % sim.duels.crowd().size())
		check(sim.duels.foe_of(hero) == rival.who and sim.duels.stamina_of(hero) > 0.0, "face to face")
		sim.duels.bout.health[wins] = 0.02
		sim.duels.bout._power[wins] = 0.0
		check(_comes(sim, 1500, func() -> bool: return sim.duels.state == Duels.State.BOWING), "one yields")
		var is_won := wins == 1
		check(sim.duels.is_winner(hero) == is_won and hero.health >= Battle.FIT and hero in sim.villagers, "tired but well")
		var betting: Dictionary = sim.chronicle.entries[-1].story.bets
		check(sim.trade.coins == coins + (stake if is_won else -stake) + int(betting.town) and sim.duels.bets.is_empty(), "the whole pot goes to the winner")
		check((hero.purse > 0) == is_won and (sim.heroes.fame > fame) == is_won, "the stake is paid")
		check(sim.trade.coins >= coins - Duels.STAKE.y, "a small loss")
		check(hero.valor > valor and sim.region.friendship[Region.Place.GREY_MINE] > 0.0 and (hero.glory > 0.0) == is_won, "both learn, and respect grows")
		check([rival.lost, rival.won] == [int(is_won), int(not is_won)] and rival.last.name == hero.name, "he will remember")
		var entry := sim.chronicle.entries[-1]
		check(entry.kind == Chronicle.Kind.DUEL and entry.story.won == is_won and Duels.story_of(entry.story) != "", "written down: %s" % Chronicle.text(entry))
		check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.AWAY), "goes home")
		check(sim.villagers.all(func(who: Villager) -> bool: return who.task not in Duels.TASKS), "and so does everyone")


func test_a_rival_returns_stronger_and_eases_off_for_a_weak_town() -> void:
	var sim := _duel_town()
	sim.duels.send(Region.Place.GRAIN_PLAIN)
	var rival := sim.duels.guest
	var first := rival.who.valor
	rival.last = {"name": "ใคร", "won": false, "day": 4}
	sim.duels._leave()
	sim.duels._go_away()
	for who in sim.villagers.slice(0, 2):
		who.valor = 200.0
		who.strength = 6.0
	sim.duels.send(Region.Place.GRAIN_PLAIN)
	check(sim.duels.guest == rival and rival.who.valor > first and sim.duels.ease > 0.93, "keeps up with the town: %s %s %s" % [first, rival.who.valor, sim.duels.ease])
	var second := rival.who.valor
	sim.duels._leave()
	sim.duels._go_away()
	for who in sim.villagers.slice(0, 2):
		who.valor = 0.0
		who.strength = 0.0
	sim.duels.send(Region.Place.GRAIN_PLAIN)
	check(rival.who.valor == second and sim.duels.ease < 1.0, "never forgets, but holds back")


func test_stances_beat_each_other() -> void:
	var a := Villager.new()
	a.hero = Heroes.Kind.SWORDSMAN
	var b := Villager.new()
	b.hero = Heroes.Kind.SWORDSMAN
	var even := Bout.chance(a, b)
	check(even > 0.3 and even < 0.7, "twins are even: %s" % even)
	for mine: Bout.Stance in Bout.Stance.values():
		var theirs := Bout.BEATS[mine]
		check(Bout.chance(a, b, Bout.edges_of(mine, theirs)) > even + 0.1 and Bout.chance(a, b, Bout.edges_of(theirs, mine)) < even - 0.1, "%s wins" % Bout.STANCE_NAMES[mine])
		check(Bout.edges_of(mine, mine) == Vector2.ONE, "the same way is even")
	check(Bout.chance(a, b) == even, "the same guess every time")


func test_a_raid_stops_the_duel() -> void:
	var sim := _duel_town()
	sim.duels.send(Region.Place.SILK_HILL)
	_wait_for(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING)
	var coins := sim.trade.coins
	sim.duels.accept(sim.villagers[0], Bout.Stance.GUARD)
	check(sim.trade.coins < coins, "the stake is on the table")
	sim.raids.send(Foe.Kind.WOLF, 2)
	sim.duels.tick(sim.ticks, Simulation.STEP)
	check(sim.duels.state == Duels.State.LEAVING and sim.trade.coins == coins, "called off, nobody loses")
	check(sim.villagers.all(func(who: Villager) -> bool: return who.task not in Duels.TASKS), "all hands are free")


func test_the_crowd_bets_and_the_wrong_ones_pay_the_town() -> void:
	for side in 2:
		var sim := _duel_town()
		sim.duels.send(Region.Place.SALT_BAY)
		check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING), "asks")
		for who in sim.villagers:
			who.purse = 50
		sim.duels.accept(sim.villagers[0], Bout.Stance.PRESS)
		check(_comes(sim, 1500, func() -> bool: return sim.duels.state == Duels.State.FIGHTING), "both in the ring")
		var ours := sim.duels.backing(0)
		var theirs := sim.duels.backing(1)
		check(ours.x + theirs.x > 0 and ours.y + theirs.y == (ours.x + theirs.x) * Duels.MOST_BET, "the crowd puts money down: %s %s" % [ours, theirs])
		# ตั้งกองเองเพื่อให้มีทั้งสองข้างเสมอ
		var right := sim.villagers[3]
		var wrong := sim.villagers[4]
		sim.duels.bets = {right.id: [side, 10], wrong.id: [1 - side, 12]}
		var before := [right.purse, wrong.purse, sim.trade.coins]
		var paid := sim.duels._settle_bets(side)
		check(right.purse == before[0] + 15 and wrong.purse == before[1] and sim.trade.coins == before[2] + 7, "a prize for a good guess, the rest to the town: %s" % paid)
		sim.duels.bets = {right.id: [side, 10], wrong.id: [1 - side, 2]}
		check(sim.duels._settle_bets(side).paid == 1 and right.purse == before[0] + 15 + 11, "never more than half of what the others lost")
		sim.duels.bets = {right.id: [side, 10]}
		check(sim.duels._settle_bets(side).town == 0 and right.purse == before[0] + 15 + 11 + 10, "nobody lost, everybody gets the coins back")
		sim.duels.bets = {right.id: [side, 10], wrong.id: [1 - side, 12]}
		var purses := [right.purse, wrong.purse]
		sim.duels.call_off()
		check(right.purse == purses[0] + 10 and wrong.purse == purses[1] + 12 and sim.duels.bets.is_empty(), "called off, all is given back")


func test_the_arena_is_asked_for_and_hosts_the_duel() -> void:
	var sim := _duel_town()
	sim.unlocks.enabled = true
	sim.town.opened.erase(BuildingTypes.ARENA)
	sim.unlocks.tick(Unlocks.CHECK_TICKS)
	check(not sim.town.opened.has(BuildingTypes.ARENA) and sim.unlocks.text_of(BuildingTypes.ARENA) != "", "nobody needs a stage before the first duel")
	sim.duels.send(Region.Place.SALT_BAY)
	sim.duels.guest.won = 1
	sim.unlocks.tick(Unlocks.CHECK_TICKS)
	check(sim.town.opened.has(BuildingTypes.ARENA), "the first duel gives the idea")
	var stage := _place(sim, BuildingTypes.ARENA)
	check(stage != null and sim.duels.arena() == stage, "it stands")
	if stage == null:
		return
	var floor := stage.cells().filter(sim.town.is_arena_floor)
	sim.duels._leave()
	sim.duels._go_away()
	sim.duels.send(Region.Place.SALT_BAY)
	check(floor.size() >= 4 and floor.size() < stage.cells().size(), "sand inside the fence: %d" % floor.size())
	check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING), "asks")
	check(sim.duels.is_in_arena() and sim.town.is_arena_floor(sim.duels.spot), "the duel is on the sand")
	sim.duels.accept(sim.villagers[0], Bout.Stance.PRESS)
	check(_comes(sim, 2500, func() -> bool: return sim.duels.state == Duels.State.FIGHTING), "both walk in through the gate")
	check(sim.duels.crowd().size() >= 3 and sim.duels.crowd().all(func(who: Villager) -> bool: return not sim.town.is_arena_floor(Vector2i(who.position.round()))), "the crowd stays outside the fence")
	check(_comes(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.AWAY), "and all go home")


func test_duels_and_guild_survive_a_save_and_old_saves_open() -> void:
	var sim := _duel_town()
	var hero := sim.villagers[0]
	hero.rank = 1
	hero.glory = 7.0
	sim.duels.send(Region.Place.SALT_BAY)
	_wait_for(sim, 3000, func() -> bool: return sim.duels.state == Duels.State.ASKING)
	sim.duels.accept(hero, Bout.Stance.FEINT)
	_wait_for(sim, 1500, func() -> bool: return sim.duels.state == Duels.State.FIGHTING)
	_run(sim, 20)
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	check(copy.duels.to_data() == sim.duels.to_data() and copy.guild.enabled and copy.villagers[0].rank == 1 and copy.villagers[0].glory == 7.0, "kept in the middle of a fight")
	_run(sim, 400)
	_run(copy, 400)
	check(copy.duels.guest != null and copy.duels.guest.won == sim.duels.guest.won and copy.chronicle.entries[-1].kind == Chronicle.Kind.DUEL, "and ends the same")
	data = bytes_to_var(var_to_bytes(_duel_town().to_data()))
	data.erase("duels")
	data.erase("guild")
	for person: Dictionary in data.villagers:
		person.erase("rank")
		person.erase("glory")
	var old := Simulation.from_data(data)
	check(not old.duels.enabled and not old.guild.enabled and old.villagers[0].rank == -1, "an old save opens without them")
	_run(old, 300)
	check(old.duels.next_tick == 0 and old.duels.state == Duels.State.AWAY, "and nobody comes")


## ค่ายใหม่พร้อมของในคลัง ให้ช่างสร้างจนเสร็จเอง
func _camp() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 3)
	sim.raids.next_tick = 1 << 40
	sim.town.begin_camp()
	for kind: int in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS]:
		sim.town.stock.add(kind, 40)
	var road: Array[Vector2i] = []
	for x in range(26, 42):
		if sim.town.check_road(Vector2i(x, 34)) == Town.BuildError.OK:
			road.append(Vector2i(x, 34))
	check(sim.town.place_road(road), "a way past the hall")
	return sim


func test_a_new_game_starts_as_a_camp() -> void:
	var sim := _camp()
	var town := sim.town
	check(town.level() == BuildingLevels.CAMP and town.buildings.values().all(func(b: Building) -> bool: return b.level == BuildingLevels.CAMP), "the hall is a tent")
	for type: StringName in BuildingTypes.BUILDABLE:
		check(town.is_known(type) == (type in BuildingLevels.IN_CAMP), "%s follows the camp" % type)
	check(town.is_known(Decor.WELL) and not town.is_known(Decor.STATUE) and not town.is_way_known(Streets.Way.COBBLE) and town.is_way_known(Streets.Way.LOGS), "so do decor and roads")
	check(town.check_building(BuildingTypes.BAKERY, Vector2i(20, 20)) == Town.BuildError.TOO_EARLY, "no bakery in a camp")
	var wood := town.stock.amount(Goods.Kind.WOOD)
	var hut := _place(sim, BuildingTypes.WOODCUTTER)
	check(hut != null and hut.level == 1 and wood - town.stock.amount(Goods.Kind.WOOD) == 6, "a camp hut costs 6 wood")
	town.demolish(hut.origin)
	check(town.stock.amount(Goods.Kind.WOOD) == wood - 3, "and gives half of that back")
	for type: StringName in BuildingLevels.IN_CAMP:
		for kind in BuildingLevels.cost(type, 1):
			check(BuildingLevels.cost(type, 1)[kind] <= BuildingLevels.cost(type, 2).get(kind, 0) and BuildingLevels.cost(type, 2)[kind] <= BuildingLevels.cost(type, 3)[kind], "%s never gets cheaper" % type)
		check(BuildingLevels.raise_labor(type, 1, 2) > 0.0 and BuildingLevels.raise_labor(type, 2, 3) > 0.0, "%s takes work to raise" % type)


func test_a_camp_becomes_a_village_one_building_at_a_time() -> void:
	var sim := _camp()
	var town := sim.town
	check(not sim.eras.advance() and town.is_camp, "not ready")
	var store := _place(sim, BuildingTypes.STOREHOUSE)
	var hut := _place(sim, BuildingTypes.WOODCUTTER)
	var room := town.stock.capacity
	check(sim.leases.build_homes() == 0, "families only save in a camp")
	town.leave_camp()
	check(town.level() == BuildingLevels.VILLAGE and town.is_known(BuildingTypes.BAKERY) and not town.is_known(BuildingTypes.MINE), "a village knows more")
	for kind: int in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		town.stock.add(kind, 300)
	var told: Array[StringName] = []
	sim.uplift.raised.connect(func(building: Building) -> void: told.append(building.type))
	_run(sim, Uplift.CHECK_TICKS + 1)
	var hall: Building = town.buildings.values()[0]
	check(hall.is_rising and hall.connected and Housing.places_of(hall) == 10 and not hall.is_done(), "the hall goes first and stays open")
	check(town.buildings.values().filter(func(b: Building) -> bool: return b.is_rising).size() == 1 and store.level == 1, "the others wait")
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	var copy := Simulation.from_data(data)
	var again: Building = copy.town.buildings[hall.id]
	check(again.is_rising and again.level == 1 and again.labor_left == hall.labor_left and copy.town.has_levels and not copy.town.is_camp, "kept in a save")
	_wait_for(sim, 40000, func() -> bool: return sim.uplift.left() == 0)
	check(told.size() == 3 and told[0] == BuildingTypes.TOWN_HALL and hut.level == 2 and store.level == 2 and hall.level == 2, "all raised in turn: %s" % [told])
	check(town.stock.capacity > room, "and hold more: %d after %d" % [town.stock.capacity, room])


func test_an_old_save_never_goes_back_to_a_camp() -> void:
	var sim := _open_town(0)
	var data: Dictionary = bytes_to_var(var_to_bytes(sim.to_data()))
	data.town.erase("is_camp")
	data.town.erase("has_levels")
	for saved: Dictionary in data.town.buildings:
		saved.erase("level")
		saved.erase("is_rising")
	var old := Simulation.from_data(data)
	check(not old.town.is_camp and not old.town.has_levels and old.town.buildings.values().all(func(b: Building) -> bool: return b.level == BuildingLevels.LAST), "looks as it did")
	check(old.town.is_known(BuildingTypes.BAKERY) and old.town.is_way_known(Streets.Way.COBBLE) and old.town.price_of(BuildingTypes.WOODCUTTER) == BuildingTypes.cost_of(BuildingTypes.WOODCUTTER), "nothing is taken away")


func test_camp_and_village_models_stay_on_their_land() -> void:
	BuildingModels.house(&"h_town_hall")
	for type: StringName in BuildingLevels.IN_CAMP + ([BuildingTypes.TOWN_HALL] as Array[StringName]):
		var kind := StringName("l1_" + type)
		check(BuildingModels._houses.has(kind) and BuildingModels._trial_colors.has(kind), "%s has a model" % kind)
	for kind: StringName in BuildingModels._houses:
		if not (String(kind).begins_with("l1_") or String(kind).begins_with("l2_")):
			continue
		# ขนาดของบ้านไม้ตรวจใน test_a_village_is_built_of_wood_in_one_style
		if String(kind).begins_with("l2_st_") or String(kind).begins_with("l2_fan_") or String(kind).begins_with("l2_home_"):
			continue
		var type := StringName(String(kind).substr(3))
		var box := BuildingModels.house(kind).get_aabb()
		var half: float = BuildingTypes.SIZES[type] * Grid3D.CELL / 2.0 + 0.25
		check(maxf(-box.position.x, box.end.x) <= half and maxf(-box.position.z, box.end.z) <= half, "%s fits: %s" % [kind, box])


func test_roofs_tell_what_a_building_is_for() -> void:
	# เจ้าของสั่ง: น้ำเงินรักษา เขียวอาหาร แดงต่อสู้ เหลืองที่เหลือ ทั้งหมู่บ้านและเมือง
	BuildingModels.house(&"h_town_hall")
	var hue := func(type: StringName) -> float: return (BuildingModels.ROOFS[type] as Color).h * 360.0
	for type: StringName in BuildingTypes.BUILDABLE + ([BuildingTypes.TOWN_HALL] as Array[StringName]):
		if type in [BuildingTypes.COTTAGE, BuildingTypes.RAMPART]:
			continue
		check(BuildingModels.ROOFS.has(type), "%s has a roof colour" % type)
		var village := StringName("l2_" + type)
		if BuildingModels._houses.has(village):
			check((BuildingModels.colors_of(village)[0] as Color).is_equal_approx(BuildingModels.ROOFS[type]), "%s wears its colour in its file too" % type)
			check(type == BuildingTypes.ARENA or BuildingModels.themed(StringName("old_" + type)) != null, "the first wooden %s is kept for other villages" % type)
		var h: float = hue.call(type)
		var heals := type in [BuildingTypes.INFIRMARY, BuildingTypes.HERBALIST, BuildingTypes.POTION_SHOP]
		var feeds := type in [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD, BuildingTypes.BAKERY, BuildingTypes.PASTURE, BuildingTypes.KITCHEN]
		var fights := type in [BuildingTypes.TRAINING_YARD, BuildingTypes.WATCHTOWER, BuildingTypes.ARMORY, BuildingTypes.GUARD_HALL, BuildingTypes.GUILD_HALL, BuildingTypes.ARENA]
		check(h > 195.0 and h < 230.0 if heals else (h > 80.0 and h < 160.0 if feeds else (h < 10.0 or h > 350.0 if fights else h > 40.0 and h < 52.0)), "%s is in the colour of its kind: %.0f" % [type, h])


## ที่ดินทุกขนาดทุกแนวได้บ้านไม้ที่ไม่ล้ำเขต และเมืองทั้งเมืองเป็นแนวเดียวกัน
func test_plain_homes_stand_alone() -> void:
	# เจ้าของสั่ง: วางบ้านแล้วเห็นแค่ตัวบ้าน ไม่มีสวน รั้ว ต้นไม้ ของวาง หรือลานแต่งระหว่างบ้าน
	for look: StringName in [HomeRules.HOME, HomeRules.TOWN, HomeRules.SHORE]:
		for wooden: bool in [true, false]:
			var site := HomeSite.new()
			site.look = look
			site.style = HomeRules.STREET
			site.front = Vector2i(3, 3)
			site.is_wooden = wooden
			var dressed := HomeBuilder.build(site, 0, 5)
			var was := site.key()
			site.is_plain = true
			check(site.key() != was, "a plain home is its own picture")
			var bare := HomeBuilder.build(site, 0, 5)
			check(bare.walls == dressed.walls, "%s wood %s: the house itself stays" % [look, wooden])
			check(bare.mesh.surface_get_array_len(0) < dressed.mesh.surface_get_array_len(0), "%s wood %s: nothing around it" % [look, wooden])
	var sim := _open_town(0)
	var town := sim.town
	for plain: bool in [false, true]:
		town.has_plain_homes = plain
		var middle := sim.world.heart + Vector2i(14, 0)
		for cell in Town.cells_in(Rect2i(middle - Vector2i(7, 6), Vector2i(14, 12))):
			if sim.world.in_bounds(cell):
				sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		town.paint_homes(Town.cells_in(Rect2i(middle - Vector2i(6, 5), Vector2i(12, 10))))
		town._after_change()
		if plain:
			var courts := town.courts()
			check(courts.courts.all(func(court: Courts.Court) -> bool: return court.feature == Courts.Feature.FIRE), "only the fires where people eat are left")
			check(courts.links.is_empty() and courts.fields.is_empty() and courts.seat_cells().is_empty(), "no washing lines, fields or benches")
			for home: Building in town.buildings.values():
				var site := town.site_of(home)
				check(site == null or site.is_plain, "homes know it")
	var game := Simulation.new(Vector2i(40, 40), 7, false)
	check(not game.town.has_plain_homes, "off until the game opens")
	game.go_live()
	check(game.town.has_plain_homes, "on in the game")


func test_a_village_is_built_of_wood_in_one_style() -> void:
	for theme: StringName in HomeRules.THEMES:
		for wide in range(1, 5):
			for deep in range(1, 5):
				for grown in 2:
					var site := HomeSite.new()
					site.look = HomeRules.HOME
					site.style = theme
					site.front = Vector2i(wide, deep)
					site.is_wooden = true
					site.grown = grown
					var home := HomeBuilder.build(site, 0, wide * 7 + deep)
					var box := home.mesh.get_aabb()
					check(maxf(-box.position.x, box.end.x) <= wide + 0.6 and maxf(-box.position.z, box.end.z) <= deep + 0.6, "%s %dx%d stays on its land: %s" % [theme, wide, deep, box])
					check(not home.walls.is_empty() and (theme != HomeRules.STREET or not home.smokes.is_empty()), "%s %dx%d has a house with a hearth" % [theme, wide, deep])
					if theme == HomeRules.STREET and grown == 1:
						site.grown = 0
						check(HomeBuilder.build(site, 0, wide * 7 + deep).height < home.height, "%dx%d grows a floor" % [wide, deep])
	var town := _grass_town()
	town.has_levels = true
	town.builds_wooden = true
	town.theme = HomeRules.STREET
	town.set_era(Eras.Era.VILLAGE)
	town.stock.capacity = 9000
	for kind: int in Goods.Kind.values():
		town.stock.add(kind, 900)
	town.paint_homes(Town.cells_in(Rect2i(28, 28, 8, 8)))
	town.grow_homes()
	var homes: Array[Building] = []
	homes.assign(town.buildings.values().filter(func(b: Building) -> bool: return b.in_quarter))
	check(not homes.is_empty() and homes.all(func(home: Building) -> bool: return home.level == BuildingLevels.VILLAGE and town.site_of(home).is_wooden and town.site_of(home).style == HomeRules.STREET), "a village builds of wood, all in one style: %d" % homes.size())
	var first := homes[0]
	check(town.name_of(first).contains("ไม้"), "the name says wood: %s" % town.name_of(first))
	town.set_era(Eras.Era.TOWN)
	check(town.site_of(first).is_wooden, "an old home stays wooden when the town comes")
	town.renew_home(first)
	check(first.level == BuildingLevels.LAST, "until it is made finer")
	town._after_change()
	check(not town.site_of(first).is_wooden, "then it looks like a town house")


func test_a_glance_tells_who_fights_well() -> void:
	var plain := _fit_villager(1)
	check(Prowess.best_side(plain) == -1 and Prowess.grade(Prowess.score(plain, Prowess.Power.DEFENCE)) == "C", "someone new stands out in nothing")
	var guard := _fit_villager(2)
	guard.hero = Heroes.Kind.GUARDIAN
	guard.gear = 3
	check(Prowess.best_side(guard) == Prowess.Power.DEFENCE and Prowess.grade(Prowess.score(guard, Prowess.Power.DEFENCE)) in ["A", "S"], "a guardian in armour is hard to hurt")
	var axe := _fit_villager(3)
	axe.hero = Heroes.Kind.AXEMAN
	axe.valor = 200.0
	var strong := Prowess.score(axe, Prowess.Power.ATTACK)
	check(strong > Prowess.score(plain, Prowess.Power.ATTACK) and Prowess.style(axe) == Prowess.STYLES[Prowess.Power.ATTACK], "an axe fighter hits hard")
	axe.hunger = 1.0
	axe.tiredness = 1.0
	check(is_equal_approx(Prowess.score(axe, Prowess.Power.ATTACK), strong), "an empty stomach does not change the grade")
	for value: float in [0.0, 0.3, 0.6, 1.0]:
		check(Prowess.grade(value) == ["C", "B", "A", "S"][int(minf(value, 0.99) * 4.0)], "grade of %.1f" % value)


func test_the_roster_sorts_people_into_tabs() -> void:
	var hero := _fit_villager(1)
	hero.hero = 0
	hero.trade = Goods.Kind.WOOD
	var idle := _fit_villager(2)
	var cutter := _fit_villager(3)
	cutter.trade = Goods.Kind.WOOD
	var baker := _fit_villager(4)
	baker.trade = Goods.Kind.BREAD
	var tabs := {hero: VillagerPanel.Show.HERO, idle: VillagerPanel.Show.IDLE, cutter: VillagerPanel.Show.GATHERER, baker: VillagerPanel.Show.MAKER}
	for who: Villager in tabs:
		for kind: int in VillagerPanel.Show.values():
			check(VillagerPanel.belongs(who, kind) == (kind in [VillagerPanel.Show.ALL, tabs[who]]), "%d in tab %d" % [who.id, kind])
	check(VillagerPanel.SHOW_NAMES.size() == VillagerPanel.Show.size() and VillagerPanel.EMPTY.size() == VillagerPanel.Show.size(), "every tab has words")


func _fit_villager(id: int) -> Villager:
	var who := Villager.new()
	who.id = id
	who.name = "คนที่ %d" % id
	return who


func test_a_card_follows_someone_carried_home() -> void:
	var sim := _village_of([Traits.Kind.KIND])
	var hurt := sim.villagers[0]
	sim.battle.wound(hurt, 5.0, Foe.new())
	check(sim.battle.helpers().is_empty(), "nobody helps yet")
	var cards := RescueCards.new()
	cards.setup(sim)
	cards.refresh()
	check(not cards.visible, "no card without a helper")
	_wait_for(sim, 1200, func() -> bool: return hurt.partner != 0)
	var helper := sim.battle.villager(hurt.partner)
	check(sim.battle.helpers()[0] == helper, "the one who carries comes first")
	var last := -1.0
	while hurt.partner != 0:
		cards.refresh()
		check(cards.visible and cards.part_done(helper) >= last - 0.001, "closer to home: %.2f after %.2f" % [cards.part_done(helper), last])
		last = cards.part_done(helper)
		for i in 5:
			sim.tick()
	cards.refresh()
	check(last > 0.5 and helper not in sim.battle.helpers(), "home, and the card is gone: %.2f" % last)
	cards.free()


func test_trouble_off_the_screen_is_marked_at_its_edge() -> void:
	var screen := Vector2(1280, 720)
	var room := Rect2(EdgePings.ROOM[0], EdgePings.ROOM[1], screen.x - EdgePings.ROOM[0] - EdgePings.ROOM[2], screen.y - EdgePings.ROOM[1] - EdgePings.ROOM[3]).grow(0.1)
	for spot: Vector2 in [Vector2(-300, 100), Vector2(5000, 360), Vector2(640, -90), Vector2(640, 3000), Vector2(1400, 900)]:
		var place := EdgePings.edge_spot(spot, screen)
		check(room.has_point(place) and (place - screen / 2.0).normalized().dot((spot - screen / 2.0).normalized()) > 0.999, "%s is marked at %s" % [spot, place])
	check(EdgePings.edge_spot(Vector2(640, 3000), screen, true).y < 200.0, "what is behind the camera is the other way")


func _open_field(size := Vector2i(48, 48)) -> Simulation:
	var sim := Simulation.new(size, 1)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.pathfinder.forget()
	sim.town.stock.capacity = 1000
	for kind: Goods.Kind in Goods.Kind.values():
		sim.town.stock.add(kind, 300)
	sim.raids.peaceful = true
	sim.elder.enabled = true
	sim.counsel.enabled = true
	sim.petitions.enabled = true
	sim.elder.name_head(sim.villagers[0])
	sim.town.place_road(Town.road_path(sim.world.heart + Vector2i(3, -2), sim.world.heart + Vector2i(3, 6)))
	sim.ticks = Raids.tick_of(2, 11.0)
	return sim


## คนที่ถนัดธนูไม่มีกระท่อมพรานให้ทำ หัวหน้ามาขอสร้างให้ ได้แล้วไม่ขอซ้ำ
func test_the_gifted_ask_for_a_place_to_work() -> void:
	var sim := _open_field()
	for who in sim.villagers:
		who.gift = Skills.Kind.BOW
	sim.counsel.tick(0, Simulation.STEP)
	var card := sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.JOB and card.target == BuildingTypes.HUNTER and card.people.size() == sim.villagers.size(), "hunters want a hut: %s" % [card])
	var panel := CounselPanel.new()
	panel.setup(sim)
	check(panel.visible and not panel._yes.text.is_empty(), "the card says so")
	panel.free()
	check(Simulation.from_data(sim.to_data()).counsel.top().target == BuildingTypes.HUNTER, "still asked after loading")
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(sim.town.sites().size() == 1 and sim.town.sites()[0].type == BuildingTypes.HUNTER, "being built")
	sim.ticks = Raids.tick_of(3, 11.0)
	sim.counsel.tick(0, Simulation.STEP)
	check(sim.counsel.top().get("kind", -1) != Counsel.Kind.JOB, "one hut is enough for this many")
	var no := _open_field()
	for who in no.villagers:
		who.gift = Skills.Kind.BOW
	no.counsel.tick(0, Simulation.STEP)
	no.counsel.answer(no.counsel.top(), Counsel.Choice.NO)
	no.ticks = Raids.tick_of(3, 11.0)
	no.counsel.tick(0, Simulation.STEP)
	check(no.counsel.top().get("target", &"") != BuildingTypes.HUNTER, "a no rests for days")


## บ้านไกลที่เดินจนเป็นทางเองไม่ได้ ชาวบ้านขอทางผ่านหัวหน้า ต้นไม้ขวางก็โค่นก่อน แล้วบ้านติดถนน
func test_a_cut_off_home_asks_for_a_road() -> void:
	for is_wooded: bool in [false, true]:
		var sim := _open_field()
		sim.initiatives.enabled = true
		sim.clearing.enabled = true
		var heart := sim.world.heart
		var home := sim.town.place_building(BuildingTypes.COTTAGE, heart + Vector2i(20, 2))
		sim.town.finish(home)
		if is_wooded:
			for y in sim.world.size.y:
				sim.world.set_terrain(Vector2i(heart.x + 12, y), WorldMap.Terrain.FOREST)
		sim.town.place_road([home.origin + Vector2i(-1, 0)] as Array[Vector2i])
		check(not home.on_road and sim.initiatives.clear_paths() == 0, "a stub of road leads nowhere")
		sim.counsel.tick(0, Simulation.STEP)
		var card := sim.counsel.top()
		check(card.get("kind", -1) == Counsel.Kind.ROAD and card.home == home.id and card.trees == (1 if is_wooded else 0), "they ask: %s" % [card])
		var panel := CounselPanel.new()
		panel.setup(sim)
		check(panel.visible and PlanMarks.proposal(sim) == card, "shown with its line")
		panel.free()
		sim.counsel.answer(card, Counsel.Choice.YES)
		if is_wooded:
			check(not home.on_road and sim.clearing.has(sim.petitions.trees()[0]), "someone is sent to fell the tree")
			sim.world.set_terrain(sim.petitions.trees()[0], WorldMap.Terrain.GRASS)
			sim.counsel.tick(0, Simulation.STEP)
		check(home.on_road and sim.petitions.orders.is_empty(), "the road is there")
		check(not Lacks.survey(sim).values().any(func(found: Dictionary) -> bool: return found.kind == Lacks.Kind.NO_ROAD), "and the mark is gone")


## ถนนหินเร็วกว่าทางไม้ ทางไม้เร็วกว่าทางดิน คนเลือกทางที่ถึงก่อน และขอปูเส้นที่เดินช้า
func test_people_care_how_long_the_way_takes() -> void:
	var sim := _open_field()
	sim.pathfinder.feels_ways = true
	var heart := sim.world.heart
	var row: Dictionary[int, float] = {}
	for way: int in [Streets.Way.PATH, Streets.Way.LOGS, Streets.Way.COBBLE]:
		sim.town.place_road([heart + Vector2i(8, 8)] as Array[Vector2i], way)
		row[way] = sim.pathfinder.cost_at(heart + Vector2i(8, 8))
	check(row[Streets.Way.COBBLE] < row[Streets.Way.LOGS] and row[Streets.Way.LOGS] < row[Streets.Way.PATH] and row[Streets.Way.PATH] < Pathfinder.TRAIL_COST, "stone, wood, dirt, trail: %s" % row)
	check(is_equal_approx(sim.pathfinder.cost_at(heart + Vector2i(12, 12)), Pathfinder.TERRAIN_COSTS[WorldMap.Terrain.GRASS]), "grass is as slow as before")
	var from := heart + Vector2i(4, 5)
	var to := heart + Vector2i(18, 5)
	sim.town.place_road(Town.road_path(from + Vector2i(0, 2), to + Vector2i(0, 2)), Streets.Way.COBBLE)
	check(sim.pathfinder.find_path(from, to).any(func(cell: Vector2i) -> bool: return cell.y == from.y + 2), "a longer way on stone is quicker")
	to = heart + Vector2i(18, -8)
	from = heart + Vector2i(4, -8)
	sim.notices.enabled = true
	check(sim.notices.is_slow(sim.pathfinder.find_path(from, to)), "all grass")
	for day in 3:
		sim.notices._day = day
		for who in sim.villagers.slice(0, 4):
			sim.notices.note(Notices.Kind.SLOW, who, from, to)
	check(sim.initiatives._propose_noticed().is_empty(), "this goes through the elder")
	for who in sim.villagers:
		who.gift = -1
	sim.counsel.tick(0, Simulation.STEP)
	var card := sim.counsel.top()
	check(card.get("kind", -1) == Counsel.Kind.PAVE and card.people.size() == 4 and card.faster > 10, "four people ask: %s" % [card])
	var panel := CounselPanel.new()
	panel.setup(sim)
	check(panel.visible, "the card opens")
	panel.free()
	var before := 0.0
	for cell in sim.pathfinder.find_path(from, to):
		before += sim.pathfinder.cost_at(cell)
	sim.counsel.answer(card, Counsel.Choice.YES)
	var after := 0.0
	for cell in sim.pathfinder.find_path(from, to):
		after += sim.pathfinder.cost_at(cell)
	check(after < before * 0.85, "and get there sooner: %.1f to %.1f" % [before, after])
	check(sim.notices.pressing().is_empty(), "settled")


## ไม่ตีเขตก็มีคนไปตัดไม้และขุดหิน ไล่จากต้นที่ใกล้ที่สุด ไม่แตะต้นที่ปลูกเอง และมีโรงแล้วนับจากโรง
func test_people_cut_the_nearest_trees_unasked() -> void:
	var sim := _open_field()
	var heart := sim.world.heart
	for x in range(6, 20):
		sim.world.grow(heart + Vector2i(x, 5))
	for x in range(6, 12):
		sim.world.grow(heart + Vector2i(-x, 5))
	sim.world.set_terrain(heart + Vector2i(0, 12), WorldMap.Terrain.ROCK)
	sim.pathfinder.forget()
	sim.pathfinder.rebuild(sim.town)
	var planted := heart + Vector2i(4, 5)
	check(sim.groves.plant([planted] as Array[Vector2i]) == 1, "a tree planted by hand")
	for kind: Goods.Kind in Harvest.PLACES:
		sim.town.stock.spend({kind: sim.town.stock.amount(kind)})
		sim.town.stock.request(kind)
	check(not sim._work.assign(sim.villagers[0]) or sim.villagers[0].work_kind not in Harvest.PLACES, "off in old towns")
	sim.harvest.enabled = true
	var first: Array = sim.harvest.cells(Goods.Kind.WOOD)
	var far: Array = first.map(func(cell: Vector2i) -> float: return Vector2(cell - heart).length())
	var sorted := far.duplicate()
	sorted.sort()
	check(first.size() == 20 and far == sorted and planted not in first, "near to far, the planted one stays: %s" % [first])
	check(sim.harvest.cells(Goods.Kind.STONE) == [heart + Vector2i(0, 12)], "and the rock")
	var got: Array[Vector2i] = []
	for who in sim.villagers:
		who.drop_task()
		who.trade = -1
	for who in sim.villagers:
		if sim._work.assign(who) and who.work_kind == Goods.Kind.WOOD:
			got.append(who.work_cell)
	check(got.size() == sim.harvest.most_workers(Goods.Kind.WOOD) and got == first.slice(0, got.size()), "each takes the next nearest: %s" % [got])
	check(sim.jobs.posts().get(Goods.Kind.WOOD, 0) == got.size(), "and it counts as a job")
	var before := sim.town.stock.amount(Goods.Kind.WOOD)
	for i in 1200:
		sim.tick()
	check(sim.town.stock.amount(Goods.Kind.WOOD) != before or first.any(func(cell: Vector2i) -> bool: return sim.world.remaining_at(cell) < 20), "wood is on its way")
	var copy := Simulation.from_data(sim.to_data())
	check(copy.harvest.enabled and copy.harvest.cells(Goods.Kind.WOOD) == sim.harvest.cells(Goods.Kind.WOOD), "same after loading")
	var hut := sim.town.place_building(BuildingTypes.WOODCUTTER, heart + Vector2i(-9, 6))
	sim.town.finish(hut)
	sim.town.place_road(sim.petitions.route_to_town(hut))
	sim.harvest.forget()
	var near: Vector2i = sim.harvest.cells(Goods.Kind.WOOD)[0]
	check(hut.connected and near.x < heart.x, "a hut starts from its own door: %s" % near)


## ผู้เล่นวางอาคารทับหิน ต้นไม้ และทางเดินได้ ชาวบ้านเก็บออกให้หมดก่อนแล้วจึงสร้าง
func test_ground_is_cleared_before_building() -> void:
	var sim := _open_field()
	var town := sim.town
	var under := Rect2i(sim.world.heart + Vector2i(6, -1), Vector2i(3, 3))
	var middle := Vector2(under.get_center())
	sim.world.set_terrain(under.position, WorldMap.Terrain.ROCK)
	sim.world.set_terrain(under.position + Vector2i(2, 2), WorldMap.Terrain.FOREST)
	var road: Array[Vector2i] = []
	for x in range(2, 13):
		road.append(sim.world.heart + Vector2i(x, 0))
	town.place_road(road)
	town.builds_on_trees = true
	sim.clearing.enabled = true
	check(town.place_free(BuildingTypes.STOREHOUSE, middle, 0.0, 10.0) == null, "blocked until the switch is on")
	town.clears_ground = true
	check(town.check_building(BuildingTypes.STOREHOUSE, under.position) != Town.BuildError.OK, "villagers who choose by themselves keep off roads and rocks")
	var plan := town.plan_free(BuildingTypes.STOREHOUSE, middle, 0.0)
	check(town.check_free(plan) == Town.BuildError.OK and town.roads_under(plan).size() == 3, "the player may build on them")
	var far := town.place_building(BuildingTypes.WOODCUTTER, sim.world.heart + Vector2i(11, 1))
	check(far.on_road and town.cut_off_by(plan) == 1, "and hears who loses the road: %s %d" % [far.on_road, town.cut_off_by(plan)])
	for kind: Goods.Kind in Harvest.PLACES:
		town.stock.spend({kind: maxi(town.stock.amount(kind) - 60, 0)})
	var stone := town.stock.amount(Goods.Kind.STONE)
	var site := sim.build_free(BuildingTypes.STOREHOUSE, middle, 0.0)
	stone -= BuildingTypes.COSTS[BuildingTypes.STOREHOUSE].get(Goods.Kind.STONE, 0)
	check(site != null and town.is_wooded(site) and sim.clearing.cells().size() == 5, "five cells to clear: %s" % [sim.clearing.cells()])
	check(sim.build(BuildingTypes.STOREHOUSE, under.position) == null, "never on another building")
	var copy := Simulation.from_data(sim.to_data())
	copy.town.clears_ground = true
	var early := false
	var began := site.labor_left
	for i in roundi(Simulation.DAY_SECONDS * 3.0 / Simulation.STEP):
		sim.tick()
		early = early or (site.labor_left < began and town.is_wooded(site))
		if site.is_done():
			break
	check(site.is_done() and not early, "cleared first, then built")
	check(town.roads_under(site).is_empty() and Town.cells_in(under).all(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS), "nothing left below")
	check(town.stock.amount(Goods.Kind.STONE) > stone, "the rock went to the store: %d %d" % [stone, town.stock.amount(Goods.Kind.STONE)])
	check(not sim.pathfinder.is_walkable(under.get_center()) and town.has_road(road[0]) and town.has_road(road[-1]), "solid now, the rest of the road stays")
	sim.world.set_terrain(sim.world.heart + Vector2i(-8, 0), WorldMap.Terrain.WATER)
	check(town.check_free(town.plan_free(BuildingTypes.STOREHOUSE, Vector2(sim.world.heart + Vector2i(-8, 0)), 0.0)) == Town.BuildError.BAD_TERRAIN, "water still blocks")


## คลังในเกมจริงจุมากขึ้น คนกลับไปหาไม้ก่อนของเหลือครึ่ง ใกล้เต็มแล้วขอคลังก่อนอย่างอื่น โหลดซ้ำแล้วไม่โตซ้ำ
func test_roomy_store_and_early_warning() -> void:
	var sim := _open_field()
	var stock := sim.town.stock
	var before := stock.capacity
	stock.set_targets(Goods.Kind.CROPS, 20, 30)
	sim.town.is_roomy = true
	check(stock.capacity == roundi(before * BuildingTypes.ROOMY), "half as much again: %d" % stock.capacity)
	check(stock.high_target(Goods.Kind.WOOD) == roundi(Stockpile.DEFAULT_HIGH * BuildingTypes.ROOMY) and stock.low_target(Goods.Kind.WOOD) == roundi(stock.high_target(Goods.Kind.WOOD) * Stockpile.TOP_UP), "and wood is topped up sooner")
	check(stock.low_target(Goods.Kind.CROPS) == 30 and stock.high_target(Goods.Kind.CROPS) == 45, "what the player set only grows with the store")
	var copy := Simulation.from_data(sim.to_data())
	copy.town.is_roomy = true
	check(copy.town.stock.capacity == stock.capacity and copy.town.stock.high_target(Goods.Kind.WOOD) == stock.high_target(Goods.Kind.WOOD) and copy.town.stock.low_target(Goods.Kind.CROPS) == 30, "loading does not grow it again")
	stock.add(Goods.Kind.WOOD, stock.capacity)
	stock.add(Goods.Kind.STONE, stock.capacity)
	sim.petitions.enabled = true
	sim.elder.enabled = true
	sim.elder.name_head(sim.villagers[0])
	var road: Array[Vector2i] = []
	for x in range(2, 14):
		road.append(sim.world.heart + Vector2i(x, 0))
	sim.town.place_road(road)
	sim.ticks = Raids.tick_of(2, 10.0)
	var never := func(_topic: String) -> bool: return false
	var ask := sim.petitions.hear(never)
	check(ask.get("kind", -1) == Counsel.Kind.STORE and ask.goods == Goods.Kind.WOOD and ask.cell != Town.NOWHERE, "the head asks for a store first: %s" % ask)
	for i in 1 + sim.residents().size() / Petitions.PEOPLE_A_STORE:
		var was := stock.capacity
		check(sim.petitions.do_job(sim.petitions.store_card(never)) and sim.petitions.store_card(never).is_empty(), "one at a time")
		sim.town.finish(sim.town.sites()[0])
		check(stock.capacity == was + int(ask.more), "as much room as promised")
		stock.add(Goods.Kind.WOOD, stock.capacity)
	check(sim.petitions.store_card(never).is_empty(), "a small town does not pile up stores")


## เดินลัดที่โล่งเป็นเส้นตรงทุกมุม เลี้ยวเป็นโค้ง ไม่ชนอาคารหรือรั้ว รั้วที่ล้อมครบวงมีประตู
func test_people_walk_at_any_angle() -> void:
	var sim := _open_field()
	var town := sim.town
	var ways := sim.pathfinder
	ways.walks_free = true
	ways.rebuild(town)
	var heart := sim.world.heart
	var who := sim.villagers[0]
	var trip := func(from: Vector2i, to: Vector2i) -> Array:
		who.position = Vector2(from)
		who.walk_to(to, ways)
		var long := 0.0
		var sharpest := 0.0
		var last := Vector2.ZERO
		var is_clear := true
		for i in 2000:
			if not who.is_walking():
				break
			var before := who.position
			who.walk(Simulation.STEP, ways)
			var moved := who.position - before
			long += moved.length()
			if last and moved.length() > 0.02:
				sharpest = maxf(sharpest, absf(last.angle_to(moved)))
			if moved.length() > 0.02:
				last = moved
			is_clear = is_clear and not ways.is_shut(who.position)
		return [who.position == Vector2(to), long, rad_to_deg(sharpest), is_clear]
	var a := heart + Vector2i(-12, 5)
	var b := heart + Vector2i(9, 12)
	var open: Array = trip.call(a, b)
	check(open[0] and open[1] < Vector2(b - a).length() * 1.05, "straight over open grass: %s for %.1f" % [open, Vector2(b - a).length()])
	for x in range(-6, 6, 3):
		town.finish(town.place_building(BuildingTypes.STOREHOUSE, heart + Vector2i(x, 7)))
	var around: Array = trip.call(heart + Vector2i(-3, 5), heart + Vector2i(-1, 13))
	check(around[0] and around[3] and around[2] < 60.0, "round the houses in a curve, never through: %s" % [around])
	# รั้วยาวกั้นจริง วงปิดมีประตูช่องเดียว
	var ring := Rect2i(heart + Vector2i(-14, -14), Vector2i(6, 6))
	for cell in Town.cells_in(ring):
		if not ring.grow(-1).has_point(cell):
			town.place_decor(Decor.FENCE_WOOD, cell)
	var inside := ring.get_center()
	check(ways.gates.size() == 1 and ways.is_reachable(heart + Vector2i(3, 3), inside), "a closed ring has one gate: %s" % [ways.gates])
	var into: Array = trip.call(ring.position + Vector2i(2, -3), inside)
	check(into[0] and into[3] and into[1] > 5.5, "through the gate, not the fence: %s" % [into])
	town.demolish(ways.gates.keys()[0])
	check(ways.gates.is_empty() and ways.is_reachable(heart + Vector2i(3, 3), inside), "a gap needs no gate")
	# ทางดินที่ถางเองโค้ง ไม่เป็นขั้นบันได
	var steps: Array[Vector2i] = []
	for cell: Vector2i in [Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 10), Vector2i(12, 11), Vector2i(12, 12), Vector2i(13, 12), Vector2i(14, 12), Vector2i(14, 13), Vector2i(15, 13)]:
		steps.append(cell - Vector2i(10, 10) + heart + Vector2i(3, -14))
	var line := town.natural_line(steps)
	var turn := 0.0
	for i in range(2, line.size()):
		turn = maxf(turn, absf((line[i - 1] - line[i - 2]).angle_to(line[i] - line[i - 1])))
	check(RoadLine.length_of(line) < 6.2 and rad_to_deg(turn) < 25.0, "a gentle line instead of steps: %.1f %.0f" % [RoadLine.length_of(line), rad_to_deg(turn)])


## ในเกมจริงทางเดินมีเฉพาะที่ผู้เล่นวาด: เดินซ้ำไม่เป็นทาง ไม่มีใครถางทางเอง และทุกอย่างลงตรงช่อง
func test_only_the_player_makes_paths() -> void:
	var sim := _open_field()
	var town := sim.town
	var heart := sim.world.heart
	town.trails.step(1, Vector2(heart) + Vector2(9, 9), town.is_soft)
	sim.go_live()
	sim.fog.set_enabled(false)
	check(town.trails.worn.is_empty(), "old footprints are gone")
	for i in 200:
		town.trails.step(i, Vector2(heart) + Vector2(9, 9), town.is_soft)
	check(town.trails.worn.is_empty() and town.trails.trodden().is_empty(), "walking makes no path")
	var home := town.place_building(BuildingTypes.COTTAGE, heart + Vector2i(9, 2))
	town.finish(home)
	var before := town.road_cells().size()
	sim.initiatives.tick(Initiatives.CLEAR_TICKS, Simulation.STEP)
	check(town.road_cells().size() == before and not home.on_road, "nobody clears a path")
	for kind: Counsel.Kind in [Counsel.Kind.ROAD, Counsel.Kind.PAVE]:
		check(not sim.counsel._acts_alone({"kind": kind, "path": [heart + Vector2i(9, 9)]}), "and none is laid without an answer")
	# ลากเฉียงได้ทางเป็นช่อง อยู่กลางช่องทุกช่อง
	var build := BuildController.new()
	var mouse := [Vector2(heart) + Vector2(8.3, 8.2)]
	build.sim = sim
	build.pick = func() -> Vector2i: return Vector2i(mouse[0].round())
	build.pick_point = func() -> Vector2: return mouse[0]
	build.select_tool(BuildController.Tool.ROAD)
	build._process(0.1)
	build._press()
	for i in 12:
		mouse[0] += Vector2(0.4, 0.25)
		build._process(0.1)
	build._release()
	check(town.lines.is_empty() and town.road_cells().size() > before + 5, "a drawn path is cells")
	var shape := town.road_shape()
	check(town.road_cells().all(func(cell: Vector2i) -> bool: return shape.spot(cell).distance_to(cell) < 0.21 and (not shape.turn(cell).is_empty() or shape.spot(cell) == Vector2(cell))), "in the middle of every cell, corners are round inside their own")
	check(town.road_cells().any(func(cell: Vector2i) -> bool: return shape.turn(cell).size() > 4), "the slanted way has round corners")
	# อาคารและกำแพงตรงช่อง
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.HUNTER)
	mouse[0] = Vector2(heart) + Vector2(-9.3, 9.4)
	build._process(0.1)
	check(not build.planned_building().is_free, "a building sits on the grid")
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.RAMPART)
	for ends: Array in [[Vector2(-12.3, -9.7), Vector2(3.4, -8.1)], [Vector2(-12.3, -9.7), Vector2(-11.2, 4.6)]]:
		mouse[0] = Vector2(heart) + ends[0]
		build._process(0.1)
		build._press()
		mouse[0] = Vector2(heart) + ends[1]
		build._process(0.1)
		var wall := build.planned_building()
		check(wall.cells().size() + wall.passage.size() == wall.extent.x * wall.extent.y and is_equal_approx(fposmod(wall.yaw() + 0.001, PI / 2.0), 0.001), "a wall fills whole cells: %d of %s, %.2f" % [wall.cells().size(), wall.extent, wall.yaw()])
		build._wall_from = Vector2.INF
	build.free()


## ในเกมจริงเกมไม่จัดของวางเอง ผู้เล่นวางทุกชิ้น และทุกชิ้นอยู่กลางช่อง
func test_only_the_player_places_things() -> void:
	var sim := _open_field()
	var town := sim.town
	var heart := sim.world.heart
	town.stock.capacity = 9000
	for kind: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE]:
		town.stock.add(kind, 500)
	for i in 3:
		town.finish(town.place_building(BuildingTypes.COTTAGE, heart + Vector2i(8 + i * 3, 5)))
	town.place_road(Town.cells_in(Rect2i(heart + Vector2i(8, 8), Vector2i(7, 7))), Streets.Way.COBBLE)
	var askew := heart + Vector2i(-8, 9)
	check(town.place_decor_free(Decor.SEAT, Vector2(askew) + Vector2(0.3, -0.2), 0.4), "a seat set askew in an old town")
	check(not town.street_things().is_empty() and not town.yards.is_empty() and sim.water.hall_well != Town.NOWHERE, "the game used to furnish the town")
	sim.go_live()
	sim.fog.set_enabled(false)
	check(town.street_things().is_empty() and Streets.lamp_cells(town).is_empty(), "nothing on the square, no lamps by the road")
	check(town.yards.is_empty() and sim.water.hall_well == Town.NOWHERE, "no fire and no well")
	check(town.decor_spot(askew) == Vector2(askew) and is_equal_approx(town.decor_yaw(askew), town.decor_facing(askew) * PI / 2.0), "the old seat is back in the middle of its cell")
	# กองไฟที่ผู้เล่นวาง
	var fire := heart + Vector2i(11, 3)
	check(sim.place_decor(Decor.CAMPFIRE, fire), "the player lights a fire")
	check(town.yards.size() == 1 and town.yards[0].cell == fire and town.yards[0].homes.size() == 3, "the homes around it share it")
	town.yards[0].portions = 2
	var beside := fire + Vector2i.UP
	check(sim.place_decor(Decor.LAMP, beside) and not Neighborhoods.is_seat(town, beside), "a lamp may stand right beside it, nobody sits there")
	check(town.yards[0].portions == 2, "the pot is kept")
	var copy := Simulation.from_data(sim.to_data())
	copy.go_live()
	check(copy.town.yards.size() == 1 and copy.town.yards[0].cell == fire and copy.town.yards[0].portions == 2, "a loaded town has the same fire")
	check(town.demolish(fire) and town.yards.is_empty(), "taken away, it is gone")
	# บ่อที่ผู้เล่นวาง
	var well := heart + Vector2i(9, 3)
	var home: Building = town.building_at(heart + Vector2i(8, 5))
	check(sim.place_decor(Decor.WELL, well) and sim.water.source_for(home.id) == Vector2(well), "water comes from the player's well")
	# ชาวบ้านขอได้ แต่ไม่วางเอง
	for kind: Initiatives.Kind in [Initiatives.Kind.WELL, Initiatives.Kind.DECOR, Initiatives.Kind.TREES]:
		check(not sim.initiatives.acts_alone({"kind": kind}), "villagers wait for an answer")
	check(sim.initiatives.acts_alone({"kind": Initiatives.Kind.BUILDING}), "buildings are as before")


## เครื่องมือรื้อทาง: ลากคลุมทางที่วางผิด อาคารและของตกแต่งไม่โดน เปลี่ยนใจกลางคันได้
func test_the_player_takes_roads_away() -> void:
	var sim := _open_field()
	var town := sim.town
	sim.go_live()
	sim.fog.set_enabled(false)
	var from := sim.world.heart + Vector2i(9, 9)
	town.stock.add(Goods.Kind.WOOD, 100)
	town.place_road(Town.cells_in(Rect2i(from, Vector2i(6, 1))), Streets.Way.COBBLE)
	var hut := town.place_building(BuildingTypes.HUNTER, from + Vector2i(1, 1))
	check(hut != null and sim.place_decor(Decor.SEAT, from + Vector2i(0, 1)), "a hut and a seat by the road")
	var build := BuildController.new()
	var mouse := [from]
	build.sim = sim
	build.pick = func() -> Vector2i: return mouse[0]
	var drag := func(a: Vector2i, b: Vector2i) -> void:
		mouse[0] = a
		build._process(0.1)
		build._press()
		mouse[0] = b
		build._process(0.1)
	build.select_road(2)
	build.toggle_demolish()
	check(build.tool == BuildController.Tool.DEMOLISH and build.can_toggle_demolish(), "the eraser is in hand")
	drag.call(from, from + Vector2i(3, 1))
	check(build.marks().size() == 5 and "ทาง 4 ช่อง" in build.hint_text(), "what will go is shown: %s" % build.hint_text())
	build.select_tool(BuildController.Tool.NONE)
	build._release()
	check(town.has_road(from), "a dropped tool takes nothing")
	build.select_road(2)
	build.toggle_demolish()
	var changes := [0]
	town.changed.connect(func() -> void: changes[0] += 1)
	drag.call(from, from + Vector2i(3, 1))
	build._release()
	check(range(6).map(func(i: int) -> bool: return town.has_road(from + Vector2i(i, 0))) == [false, false, false, false, true, true], "the road in the frame is gone, the rest stays")
	check(town.buildings.has(hut.id) and town.decor_at(from + Vector2i(0, 1)) == Decor.SEAT, "the hut and the seat stay")
	check(changes[0] == 1, "the town is worked out once: %d" % changes[0])
	drag.call(from + Vector2i(4, 0), from + Vector2i(4, 0))
	build._release()
	check(not town.has_road(from + Vector2i(4, 0)) and town.has_road(from + Vector2i(5, 0)), "a click takes one cell")
	build.toggle_demolish()
	check(build.tool == BuildController.Tool.ROAD and build.road_choice == 2, "back to the same road")
	build.free()
	# สะพาน: รื้อทั้งแนวทีเดียว ไม่เหลือชิ้นลอยน้ำ
	for y in range(from.y + 4, from.y + 7):
		for x in range(from.x - 3, from.x + 9):
			town.world.set_terrain(Vector2i(x, y), WorldMap.Terrain.WATER if y == from.y + 5 else WorldMap.Terrain.GRASS)
	var span := Town.cells_in(Rect2i(from + Vector2i(0, 4), Vector2i(1, 3)))
	check(town.place_road(span, Streets.Way.BOARDS), "a bridge")
	check(town.take_away(Rect2i(span[0], Vector2i(1, 3))) and not span.any(town.has_road), "taken away whole")
	check(not town.take_away(Rect2i(span[0], Vector2i(1, 3))), "nothing left to take")


## วางทางใหม่ลงบนทางเดิมคือเปลี่ยนชนิดตรงนั้น ทั้งทางตามช่องและทางเก่าที่เคยลากอิสระ
func test_a_new_road_replaces_the_old() -> void:
	var sim := _open_field()
	var town := sim.town
	var from := sim.world.heart + Vector2i(-14, 9)
	var row := Town.cells_in(Rect2i(from, Vector2i(10, 1)))
	check(town.place_road(row, Streets.Way.PATH), "a dirt path")
	var many := town.road_cells().size()
	sim.go_live()
	sim.fog.set_enabled(false)
	check(town.place_road(row.slice(2, 6), Streets.Way.COBBLE) and town.road_cells().size() == many, "stone on top is no new path")
	check(town.way_of(row[1]) == Streets.Way.PATH and town.way_of(row[2]) == Streets.Way.COBBLE and town.way_of(row[6]) == Streets.Way.PATH, "only those cells changed")
	# ทางเก่าที่ลากอิสระ เฉียงผ่านช่อง
	town.keeps_to_grid = false
	var a := Vector2(from) + Vector2(0, 4.2)
	check(town.draw_road(PackedVector2Array([a, a + Vector2(5, 0.5), a + Vector2(10, 0.1)]), Streets.Way.PATH), "an old free path")
	town.keeps_to_grid = true
	var path: Array[Vector2i] = []
	for cell in town.lines[0].cells():
		if cell.x < from.x + 6 and (path.is_empty() or cell.x != path[-1].x):
			path.append(cell)
	check(town.place_road(path, Streets.Way.COBBLE), "stone over the free path")
	check(path.all(func(cell: Vector2i) -> bool: return town.way_of(cell) == Streets.Way.COBBLE and not town.is_drawn(cell)), "the old line is gone there")
	check(not town.lines.is_empty() and town.lines.all(func(line: RoadLine) -> bool: return line.way == Streets.Way.PATH and not line.cells().any(path.has)), "the rest of it stays")
	check(town.has_road(path[-1] + Vector2i.RIGHT) or town.has_road(path[-1] + Vector2i(1, 1)) or town.has_road(path[-1] + Vector2i(1, -1)), "and still meets the new part")


## รอยเดินเป็นวงนุ่มรอบเท้า จางที่ขอบ และเปิดเฉพาะเมื่อสั่ง
func test_trails_wear_softly() -> void:
	var sim := _open_field()
	var trails := sim.town.trails
	check(not trails.is_soft_edged and not sim.pathfinder.walks_free, "off by default")
	trails.is_soft_edged = true
	trails.beside_road = sim.town.is_beside_road
	var y := float(sim.world.heart.y + 14)
	for who in 12:
		for i in 40:
			trails.step(who, Vector2(sim.world.heart.x - 6 + i * 0.25, y), sim.town.is_soft)
	var on := Trails.spot_at(Vector2(sim.world.heart.x - 2, y))
	var middle: int = trails.worn.get(on, 0)
	var edge: int = trails.worn.get(on + Vector2i.DOWN, 0)
	var far: int = trails.worn.get(on + Vector2i.DOWN * 2, 0)
	check(middle > edge and edge > 0 and far == 0, "worn in the middle, faint at the edge: %s" % [[middle, edge, far]])


## T117 ข้อ 018: อาคารกลางเกมเปิดทีละหลัง และบอกได้ว่ารออะไร
func test_places_open_step_by_step() -> void:
	var sim := _open_town(0)
	sim.villagers.clear()
	sim.town.is_camp = false
	check(not sim.town.is_known(BuildingTypes.MINE) and not sim.town.is_known(BuildingTypes.POTION_SHOP), "closed by default")
	check(sim.unlocks.text_of(BuildingTypes.MINE) == "", "says nothing when off")
	sim.unlocks.enabled = true
	check(sim.unlocks.text_of(BuildingTypes.MINE).contains("18 คน"), "tells how many people")
	check(sim.unlocks.text_of(BuildingTypes.SMITHY).contains(BuildingTypes.NAMES[BuildingTypes.MINE]), "tells what comes first")
	for i in 20:
		_newcomer(sim, Vector2i(30 + i % 5, 34 + i / 5))
	sim.unlocks.tick(Unlocks.CHECK_TICKS)
	check(sim.town.is_known(BuildingTypes.MINE) and not sim.town.is_known(BuildingTypes.SMITHY) and not sim.town.is_known(BuildingTypes.CHAPEL), "20 people open the mine only")
	check(sim.town.build_level(BuildingTypes.MINE) >= BuildingLevels.VILLAGE, "opened places have a level")
	sim.potions.known[Potions.Kind.HEAL] = 1.0
	sim.unlocks.tick(Unlocks.CHECK_TICKS)
	check(sim.town.is_known(BuildingTypes.POTION_SHOP), "a recipe opens the potion shop")
	sim.villagers.clear()
	sim.unlocks.tick(Unlocks.CHECK_TICKS)
	check(sim.town.is_known(BuildingTypes.MINE), "stays open")
	var again := Simulation.from_data(sim.to_data())
	check(again.unlocks.enabled and again.town.is_known(BuildingTypes.POTION_SHOP), "saved")


## T117 ข้อ 018: โรงหมอ > โรงปรุงยา > ร้านขายยา หัวหน้ามาขอทีละขั้น และยาทำให้แผลหายไวขึ้น
func test_medicine_grows_in_three_steps() -> void:
	var sim := _open_town(1)
	var head := _newcomer(sim, Vector2i(32, 34))
	sim.elder.enabled = true
	sim.elder.head_id = head.id
	var never := func(_topic: String) -> bool: return false
	var med := sim.medicine
	check(med.card(never).is_empty(), "off by default")
	med.enabled = true
	check(med.card(never).is_empty(), "nobody hurt yet")
	head.health = 0.4
	med.tick(Medicine.CHECK_TICKS)
	check(med.has_wounds, "sees the first wound")
	check(med.card(never).get("target", &"") in [&"", BuildingTypes.TRAINING_YARD], "the clinic comes first, as an urgent card")
	check(_place(sim, BuildingTypes.TRAINING_YARD) != null, "a yard, so only the medicine is asked for")
	var clinic := _place(sim, BuildingTypes.INFIRMARY)
	var card := med.card(never)
	check(card.get("target", &"") == BuildingTypes.HERBALIST and card.kind == Counsel.Kind.CARE, "then the brewery")
	check(med.card(func(_topic: String) -> bool: return true).is_empty(), "rests after a no")
	check(clinic != null and is_equal_approx(med.heal_of(head), Medicine.PLAIN_HEAL), "slow without a potion")
	var brewery := _place(sim, BuildingTypes.HERBALIST)
	check(brewery != null and med.card(never).is_empty(), "no shop before a recipe")
	var herbs := med.herbs
	med.tick(Medicine.CHECK_TICKS)
	check(med.herbs > herbs, "herbs grow")
	sim.potions.known[Potions.Kind.HEAL] = 1.0
	sim.potions.shelf[Potions.Kind.HEAL] = 3
	sim.town.open_up(BuildingTypes.POTION_SHOP)
	check(med.card(never).get("target", &"") == BuildingTypes.POTION_SHOP, "a recipe asks for the shop")
	med.deliver()
	check(med.ward == Medicine.LOAD and sim.potions.shelf[Potions.Kind.HEAL] == 3 - Medicine.LOAD, "potions move to the clinic")
	check(is_equal_approx(med.heal_of(head), Medicine.POTION_HEAL) and med.ward == Medicine.LOAD - 1, "a potion heals faster and is used up")
	head.health = 1.0
	med.heal_of(head)
	check(med.ward == Medicine.LOAD - 1, "a tired visitor uses no potion")
	# กดรับแล้วต้องได้สร้างหรือเข้าคิวหาของ ไม่ใช่หายไปเฉยๆ
	card = med.card(never)
	sim.counsel.cards.append(card)
	sim.counsel.answer(card, Counsel.Choice.YES)
	check(sim.town.has_any(BuildingTypes.POTION_SHOP) or card.get("has_no_room", false), "yes builds the shop")
	var again := Simulation.from_data(sim.to_data())
	check(again.medicine.enabled and again.medicine.has_wounds and again.medicine.ward == med.ward, "saved")
	for kind: int in Counsel.Kind.values():
		check(kind < CounselPanel.LINES.size() and kind < CounselPanel.TOPICS.size(), "card kind %d has a colour and a topic" % kind)


## T117 ข้อ 018: คนไม่มีเงินซ้อมกันเองได้ แต่ได้ผลน้อยกว่า
func test_the_poor_spar_for_half() -> void:
	var gains: Array[float] = []
	for coins: int in [200, 0]:
		var sim := _open_town(1)
		sim.fitness.enabled = true
		sim.medicine.enabled = true
		var who := _newcomer(sim, Vector2i(32, 34))
		who.purse = coins
		who.course = 0
		sim.fitness.begin_course(who)
		var before := who.trained(0)
		sim.fitness.finish_course(who)
		gains.append(who.trained(0) - before)
		check(who.purse == 0 if coins == 0 else who.purse < coins, "only those who can pay do")
	check(gains[0] > 0.0 and is_equal_approx(gains[1], gains[0] * Medicine.SPAR), "sparring gives half")


# ===== กำแพงหน้าเมือง (T119)

## เมืองที่มีกำแพงเสร็จแล้ว ห่างกลางเมืองไปทางขวา หันออกนอกเมือง คืน null ถ้าวางไม่ได้
func _wall_beside(sim: Simulation, length := 12) -> Building:
	var heart := sim.world.heart
	for x in range(6, 20):
		for y in [0, -3, 3, -6, 6]:
			var at := Vector2(heart) + Vector2(x, y)
			for cell in Town.cells_in(Rect2i(Vector2i(at) - Vector2i(5, 11), Vector2i(12, 23))):
				if sim.world.in_bounds(cell) and sim.town.building_at(cell) == null and not sim.town.has_road(cell):
					sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
			var wall := sim.town.place_free(BuildingTypes.RAMPART, at, PI / 2.0, 0.0, length)
			if wall:
				return wall
	return null


func test_the_wall_is_one_line_with_a_gate() -> void:
	var town := _grass_town()
	for cell in Town.cells_in(Rect2i(10, 10, 44, 44)):
		town.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	for turn in 12:
		var heading := turn * TAU / 12.0
		var plan := town.plan_free(BuildingTypes.RAMPART, Vector2(32, 32), heading, 14)
		check(town.room_for(plan) == Town.BuildError.OK, "there is room at %d" % turn)
		check(not plan.passage.is_empty() and plan.passage.all(func(cell: Vector2i) -> bool: return cell not in plan.cells()), "the way under the gate is open")
		# เดินผ่านประตูได้ แต่เดินทะลุกำแพงไม่ได้
		town.buildings[1] = plan
		town._claim(plan)
		town._after_change()
		var finder := Pathfinder.new(town)
		finder.rebuild(town)
		var ins := Vector2i(Ramparts.place_of(plan, Vector2(0, -5)).round())
		var out := Vector2i(Ramparts.place_of(plan, Vector2(0, 5)).round())
		var way := finder.find_path(ins, out)
		check(way.any(func(cell: Vector2i) -> bool: return cell in plan.passage) and way.size() < 20, "people walk through the gate at %d" % turn)
		check(town.check_cell(plan.passage[0]) == Town.BuildError.OCCUPIED and town.check_road(plan.passage[0]) == Town.BuildError.OK, "only a road fits under the gate")
		town._release(plan)
		town.buildings.erase(1)
		town._after_change()
	for level in [1, 2, 3]:
		for length in [BuildingTypes.WALL_LENGTHS.x, 16, 23, BuildingTypes.WALL_LENGTHS.y]:
			var plan := town.plan_free(BuildingTypes.RAMPART, Vector2(32, 32), 0.0, length)
			plan.level = level
			var spans := RampartModel.layout(plan)
			check(spans.size() >= 5 and spans.all(func(piece: Array) -> bool: return absf(piece[1]) < length and piece[2] > 0.6 and piece[2] < 1.6), "the pieces of %d at %d fit" % [level, length])
			check(RampartModel.feet(plan).size() == spans.size() + 1, "every piece leaves a print")


func test_a_longer_wall_costs_more_and_grows_with_the_town() -> void:
	var sim := _open_town(1)
	var town := sim.town
	var short := town.plan_free(BuildingTypes.RAMPART, Vector2(32, 32), 0.0, 10)
	var long := town.plan_free(BuildingTypes.RAMPART, Vector2(32, 32), 0.0, 20)
	check(town.cost_of(long, 3)[Goods.Kind.STONE] == town.cost_of(short, 3)[Goods.Kind.STONE] * 2 or town.cost_of(long, 3)[Goods.Kind.STONE] == town.cost_of(short, 3)[Goods.Kind.STONE] * 2 - 1, "twice as long, twice the stone")
	town.has_levels = true
	town.is_camp = false
	check(town.first_build(BuildingTypes.RAMPART) == 1 and not town.cost_of(short, 1).has(Goods.Kind.STONE), "it begins in wood")
	var before := town.stock.amount(Goods.Kind.WOOD)
	var wall := _wall_beside(sim)
	check(wall != null and wall.level == 1 and town.rampart() == wall, "a wooden wall stands")
	check(before - town.stock.amount(Goods.Kind.WOOD) == town.cost_of(wall, 1)[Goods.Kind.WOOD], "paid by its length")
	check(town.check_free(town.plan_free(BuildingTypes.RAMPART, Vector2(20, 20), 0.0)) == Town.BuildError.ONLY_ONE, "one wall for a town")
	check(sim.uplift.next_up() != null, "builders can raise it")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	var same := copy.town.rampart()
	check(same != null and same.extent == wall.extent and same.passage == wall.passage and same.cells() == wall.cells(), "the saved wall is the same")
	town.demolish(wall.cells()[0])
	check(town.rampart() == null, "it can be taken down")


func test_raiders_break_the_gate_and_people_mend_it() -> void:
	var sim := _open_town(1)
	var wall := _wall_beside(sim)
	check(wall != null and sim.ramparts.is_standing(), "a wall")
	if wall == null:
		return
	var front := Vector2i(Ramparts.place_of(wall, Vector2(3, 9)).round())
	var back := Vector2i(Ramparts.place_of(wall, Vector2(0, -6)).round())
	check(sim.ramparts.faces(front) and not sim.ramparts.faces(back), "it knows its front")
	sim.raids.send(Foe.Kind.BANDIT, 3)
	check(sim.raids.foes.size() == 3, "raiders")
	for enemy in sim.raids.foes:
		enemy.position = front
		enemy.previous_position = enemy.position
		enemy.path.clear()
		enemy.health = 50.0
	var hits := [0]
	var shots := [0]
	sim.ramparts.gate_struck.connect(func(_enemy: Foe) -> void: hits[0] += 1)
	sim.battle.tower_shot.connect(func(tower: Building, _enemy: Foe, _is_hit: bool) -> void: shots[0] += int(tower == wall))
	# ประตูหินรับโจรสามคนได้จนพวกมันถอดใจ จึงเริ่มจากประตูที่ถูกตีมาแล้ว
	sim.ramparts.gate = 0.3
	var was_inside := false
	for i in 2600:
		sim.tick()
		was_inside = was_inside or sim.ramparts.gate > 0.0 and sim.raids.foes.any(func(enemy: Foe) -> bool: return Ramparts.inside(wall, enemy.position).y < 0.0)
		if sim.ramparts.gate <= 0.0:
			break
	check(hits[0] > 3 and shots[0] > 3, "they beat on the gate (%d) under arrows (%d)" % [hits[0], shots[0]])
	check(sim.ramparts.gate <= 0.0 and not was_inside, "nobody is in before the gate falls")
	check(sim.ramparts.gate_state() == Ramparts.Gate.BROKEN, "and it is broken")
	_wait_for(sim, 900, func() -> bool: return sim.raids.foes.any(func(enemy: Foe) -> bool: return Ramparts.inside(wall, enemy.position).y < 0.0))
	check(sim.raids.foes.any(func(enemy: Foe) -> bool: return Ramparts.inside(wall, enemy.position).y < 0.0), "then they come in")
	for enemy: Foe in sim.raids.foes.duplicate():
		sim.raids.hurt(enemy, 99.0)
	for i in Ramparts.CHECK_TICKS * 2:
		sim.tick()
	check(wall.is_mending and wall.is_open(), "people set out to mend it")
	var copy := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	check(copy.town.rampart().is_mending and copy.ramparts.gate == sim.ramparts.gate, "and that is saved")
	_wait_for(sim, 6000, func() -> bool: return sim.ramparts.gate >= 1.0)
	check(sim.ramparts.gate >= 1.0 and wall.is_done() and sim.ramparts.was_mended, "the gate is whole again")
	check(sim.ramparts.gate_state() == Ramparts.Gate.OPEN, "and stands open")


func test_most_raids_come_to_the_front_of_the_wall() -> void:
	var sim := _open_town(1)
	var wall := _wall_beside(sim)
	var ahead := 0
	for i in 60:
		sim.raids.foes.clear()
		if sim.raids.send(Foe.Kind.BANDIT, 1):
			ahead += int(sim.ramparts.faces(sim.raids.foes[0].position))
	sim.raids.foes.clear()
	check(wall != null and ahead >= 36 and ahead < 60, "%d of 60 come to the front" % ahead)
	var pack := Pack.new()
	pack.id = 77
	pack.count = 3
	pack.spot = Vector2i(Ramparts.place_of(wall, Vector2(-4, 15)).round())
	sim.packs.packs.append(pack)
	for i in Ramparts.CHECK_TICKS + 1:
		sim.ramparts.tick(i)
	check(pack.seen, "the lookout reports a pack far from the wall")


## พืชตามฤดู (playtest 014): ข้าวไม่ขึ้นกลางหิมะ ดินผักปลูกกะหล่ำทนหนาวได้ และผลผลิตหยุดตามจริง
func test_crops_follow_the_seasons() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	var town := sim.town
	var farm := _place(sim, BuildingTypes.FARM)
	check(town.crops.of(farm) == Crops.Kind.WHEAT, "with the rule off a farm grows wheat all year")
	town.crops.enabled = true
	for when: Seasons.Kind in Seasons.Kind.values():
		for land: int in [-1, Virtues.Kind.WHEAT, Virtues.Kind.GREENS]:
			farm.land = land
			for id in 6:
				var crop := town.crops.pick(BuildingTypes.FARM, land, id, when)
				check(crop == Crops.Kind.NONE or Crops.GROWS[crop][when], "%s never grows out of season" % Crops.NAMES[crop])
				check((crop == Crops.Kind.NONE) == is_zero_approx(town.crops.growth(farm, when)), "a field yields only while something grows")
	farm.land = -1
	check(town.crops.of(farm, Seasons.Kind.WINTER) == Crops.Kind.NONE, "common soil rests in winter")
	check(town.crops.of(farm, Seasons.Kind.SUMMER) != town.crops.of(farm, Seasons.Kind.AUTUMN), "crops change through the year")
	farm.land = Virtues.Kind.GREENS
	check(town.crops.of(farm, Seasons.Kind.WINTER) == Crops.Kind.CABBAGE, "dark soil keeps cabbage in winter")
	for land in 2:
		var year: Array = Crops.GREENS_GROWTH if land else Crops.FIELD_GROWTH
		var sum: float = year.reduce(func(a: float, b: float) -> float: return a + b)
		check(absf(sum - 3.9) < 0.001, "a year yields as much as before")
	farm.land = -1
	farm.connected = true
	var turns: Array[int] = [0]
	town.crops.changed.connect(func() -> void: turns[0] += 1)
	sim.ticks = Raids.tick_of(Seasons.DAYS * Seasons.Kind.WINTER + 1, 12.0)
	farm.ready = 0.0
	for i in 40:
		sim.tick()
	check(is_zero_approx(farm.ready), "nothing ripens under the snow")
	check(turns[0] == 1, "the fields are redrawn once when the season turns")
	check("วันที่ 13" in town.crops.text_of(BuildingTypes.FARM, -1, 0, sim.day()), "the resting field tells when planting starts")


## ชุดตามฤดู (playtest 014): หน้าหนาวทุกคนใส่โค้ต ผ้าพันคอ หมวกอุ่น ไม่มีหมวกฟางหรือผ้ากันเปื้อน
func test_everyone_dresses_for_winter() -> void:
	for id in 40:
		var who := Villager.new()
		who.id = id
		who.has_coat = id % 7 == 0
		who.hero = id % Heroes.Kind.size() if id >= 30 else -1
		for season: Seasons.Kind in Seasons.Kind.values():
			var model: Node3D = VillagerView3D.LITTLE.instantiate()
			VillagerView3D.dress(model, who, id % Skills.Kind.size(), null, season)
			var worn: Array = model.find_children("*", "MeshInstance3D", true, false).filter(func(part: Node) -> bool: return part.visible).map(func(part: Node) -> StringName: return part.name)
			if season == Seasons.Kind.WINTER:
				check(&"scarf" in worn and &"hat_straw" not in worn and &"apron" not in worn, "no summer clothes in the snow")
				check(who.hero != -1 or (&"robe" in worn and &"hat_knit" in worn), "every villager has a coat and a warm hat")
			elif season == Seasons.Kind.SUMMER:
				check(who.has_coat or who.hero != -1 or (&"robe" not in worn and &"scarf" not in worn), "no winter clothes in summer")
			model.free()


## คำแนะนำทำเล (playtest 010): ครบทุกอาคาร อ่านจบไว และตรงกับตารางเสียง ควัน กลิ่น น้ำเสียของเกม
func test_every_building_says_where_it_belongs() -> void:
	for type: StringName in BuildingTypes.BUILDABLE + [BuildingTypes.TOWN_HALL]:
		var good := Tips.good_of(type)
		var bad := Tips.bad_of(type)
		check(good != "" and bad != "", "%s has both tips" % type)
		check(good.length() <= 62 and bad.length() <= 75, "%s can be read in a glance (%d, %d)" % [type, good.length(), bad.length()])
		check("{" not in good + bad, "%s numbers are filled in" % type)
		if Surroundings.RANGES.has(type):
			check("เสียงดังไกล %d ช่อง" % Surroundings.RANGES[type] in bad, "%s warns how far its noise goes" % type)
		check(Pollution.SMOKE.has(type) == ("ควันลอย" in bad), "%s warns of smoke only if it smokes" % type)
		check((type in Pollution.FOULS) == ("น้ำเสีย" in bad), "%s warns of foul water only if it spills" % type)


func test_the_tip_follows_the_spot() -> void:
	var sim := _open_town(Eras.Era.TOWN)
	sim.pollution.enabled = true
	var controller := BuildController.new()
	controller.sim = sim
	var home := _place(sim, BuildingTypes.COTTAGE)
	controller.select_tool(BuildController.Tool.BUILDING, BuildingTypes.SMITHY)
	controller._hover = home.origin + Vector2i(3, 0)
	check(Array(controller.verdict().bad).any(func(line: String) -> bool: return "รบกวนบ้าน" in line), "next to a home the tip counts the homes it disturbs")
	controller.select_tool(BuildController.Tool.NONE)
	check(controller.verdict().is_empty(), "no tip with empty hands")
	controller.free()


## ลำธารโค้งเป็นคุ้ง (playtest 004): ไม่หักมุมฉาก ไม่ตรงตามช่องยาวๆ ไม่ขาดกลางทุ่ง และเมืองเก่าได้แนวโค้งด้วย
func test_brooks_wind_through_the_land() -> void:
	for seed in [1, 2, 3, 7]:
		var sim := Simulation.new(Vector2i(64, 64), seed, true)
		var brooks := sim.town.brooks
		for pass_ in 2:
			for brook in brooks.all:
				var sharpest := 0.0
				var straight := 0
				var longest := 0
				for i in range(2, brook.points.size() - 2):
					var before := brook.points[i] - brook.points[i - 2]
					var after := brook.points[i + 2] - brook.points[i]
					sharpest = maxf(sharpest, absf(before.angle_to(after)))
					straight = straight + 1 if minf(absf(after.x), absf(after.y)) < 0.004 else 0
					longest = maxi(longest, straight)
				check(sharpest < deg_to_rad(72.0), "no square corner (%d degrees, map %d)" % [rad_to_deg(sharpest), seed])
				check(longest * Brooks.BEAT < 5.0, "never runs dead along the grid (%.1f cells, map %d)" % [longest * Brooks.BEAT, seed])
				check(brook.covered.size() == brook.points.size(), "every point knows if it is covered")
			# เซฟเก่าไม่มีเครื่องหมาย bent
			var old := sim.to_data()
			for saved: Dictionary in old.town.brooks:
				saved.erase("bent")
				# แนวเดิม: เดินตามช่องห้ามเฉียง แล้วลบมุมเล็กน้อย
				var from: int = saved.fall + 5 if saved.fall >= 0 else 0
				var steps := PackedVector2Array([saved.points[from]])
				for i in range(from + 4, saved.points.size(), 4):
					var next: Vector2 = saved.points[i].round()
					steps.append(Vector2(next.x, steps[-1].y))
					steps.append(next)
				steps.append(saved.points[-1])
				for i in 3:
					steps = Brooks._soften(steps)
				saved.points = saved.points.slice(0, from) + Brooks.even(steps)
			brooks = Simulation.from_data(old).town.brooks


## ผืนดินตามภูมิประเทศจริง (playtest 009): ข้าวใกล้น้ำ แร่ใกล้หิน ผืนแร่ไม้บางและมีปากถ้ำ ขอบผืนสีเกลี่ยเรียบ
func test_land_zones_follow_the_land() -> void:
	for seed in [1, 3, 7]:
		var sim := Simulation.new(Vector2i(64, 64), seed, true, true)
		sim.virtues.enabled = true
		var near := func(cells: Array, terrain: WorldMap.Terrain) -> float:
			return cells.filter(func(cell: Vector2i) -> bool:
				return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(4)).any(func(spot: Vector2i) -> bool: return sim.world.in_bounds(spot) and sim.world.terrain_at(spot) == terrain)).size() / float(cells.size())
		var of := func(kind: Virtues.Kind) -> Array:
			var cells: Array[Vector2i] = []
			for patch in sim.virtues.patches:
				if patch.kind == kind:
					cells.append_array(patch.cells)
			return cells
		check(near.call(of.call(Virtues.Kind.WHEAT), WorldMap.Terrain.WATER) > 0.6, "wheat land lies by water (map %d)" % seed)
		check(near.call(of.call(Virtues.Kind.ORE), WorldMap.Terrain.ROCK) > 0.6, "ore lies by rock (map %d)" % seed)
		var woods := func() -> int: return of.call(Virtues.Kind.ORE).filter(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST).size()
		var before: int = woods.call()
		sim.virtues.bare_the_ore()
		check(woods.call() <= before * 0.5 + 2, "few trees stand on ore: %d of %d" % [woods.call(), before])
		for patch in sim.virtues.patches:
			if patch.kind == Virtues.Kind.ORE:
				check(sim.virtues.cave_of(patch) != Town.NOWHERE, "ore land has a cave mouth")
		var cells: Array = sim.virtues.patches[0].cells
		var box := Rect2i(cells[0], Vector2i.ONE)
		for cell: Vector2i in cells:
			box = box.merge(Rect2i(cell, Vector2i.ONE))
		box = box.grow(2)
		var steepest := 0.0
		var mask := ZoneShapes.field(cells, box)
		for i in mask.size() - 1:
			steepest = maxf(steepest, absf(mask[i + 1] - mask[i]))
		check(steepest < 0.35 and Array(mask).max() > 0.9, "the border is soft, not a step: %.2f" % steepest)


## ปั้นที่ดินแล้วย้อน ทำซ้ำ และลบกลับเป็นของเดิม (playtest 012)
func test_land_work_can_be_undone_and_rubbed_out() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var town := sim.town
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.STONE, 1500)
	town.stock.add(Goods.Kind.WOOD, 1500)
	var spot := Vector2i(24, 26)
	for cell in Town.cells_in(Rect2i(spot, Vector2i(5, 5)).grow(3)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.world.set_terrain(spot, WorldMap.Terrain.FOREST)
	var first := sim.world.to_data()
	var stone := town.stock.amount(Goods.Kind.STONE)
	check(sim.undo_land() == Earthworks.Problem.NOT_HERE, "nothing to take back yet")
	var hill := Town.cells_in(Rect2i(spot, Vector2i(5, 5)))
	check(sim.work_land(hill, Earthworks.Work.RAISE, 0) == Earthworks.Problem.OK, "a hill")
	var second := sim.world.to_data()
	check(sim.work_land([spot + Vector2i(2, 2)] as Array[Vector2i], Earthworks.Work.DIG, 1) == Earthworks.Problem.OK, "a pond on it")
	check(sim.undo_land() == Earthworks.Problem.OK and sim.world.to_data() == second, "one step back")
	check(sim.undo_land() == Earthworks.Problem.OK and sim.world.to_data() == first, "all the way back, trees too")
	check(town.stock.amount(Goods.Kind.STONE) == stone, "and the stone is back in store: %d of %d" % [town.stock.amount(Goods.Kind.STONE), stone])
	check(sim.redo_land() == Earthworks.Problem.OK and sim.world.to_data() == second, "forward again")
	check(town.stock.amount(Goods.Kind.STONE) == stone - 50, "paid for again")
	check(town.place_road([spot + Vector2i(1, 6), spot + Vector2i(1, 5), spot + Vector2i(1, 4)] as Array[Vector2i]), "stairs up")
	check(sim.undo_land() == Earthworks.Problem.CHANGED_SINCE and sim.world.level_at(spot) == 1, "a hill with stairs on it stays")
	for i in range(6, 3, -1):
		town.demolish(spot + Vector2i(1, i))
	sim.work_land([spot + Vector2i(3, 2)] as Array[Vector2i], Earthworks.Work.DIG, 1)
	check(not town.land_log.can_redo(), "new work drops what was taken back")
	# ยางลบใช้ได้หลังโหลดด้วย
	var again := Simulation.from_data(sim.to_data())
	check(not again.town.land_log.can_undo(), "steps are not kept in a save")
	var wood := again.town.stock.amount(Goods.Kind.WOOD)
	check(again.work_land(hill, Earthworks.Work.RESTORE, 0) == Earthworks.Problem.OK, "rubbing it out")
	check(hill.all(func(cell: Vector2i) -> bool: return again.world.level_at(cell) == 0 and again.world.is_plain(cell)), "the hill and its pond are gone")
	check(_land_faults(again.world).is_empty() and again.town.stock.amount(Goods.Kind.WOOD) == wood, "well formed, and free")
	check(Earthworks.check(again.town, spot, Earthworks.Work.RESTORE) == Earthworks.Problem.NOT_HERE, "natural land has nothing to rub out")


## ปั้นมั่วๆ แล้วย้อนหมดต้องได้แผนที่เดิมทุกช่อง และยางลบไม่ทำให้ที่ดินเสียรูป
func test_random_land_work_comes_back_whole() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true)
	sim.raids.peaceful = true
	sim.town.stock.capacity = 90000
	sim.town.stock.add(Goods.Kind.STONE, 80000)
	sim.town.stock.add(Goods.Kind.WOOD, 80000)
	var first := sim.world.to_data()
	var brooks := sim.town.brooks.all.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var steps := 0
	while steps < LandLog.MOST:
		var cells := Town.cells_in(Rect2i(Vector2i(rng.randi_range(3, 57), rng.randi_range(3, 57)), Vector2i(rng.randi_range(2, 5), rng.randi_range(2, 5))))
		var work := rng.randi_range(0, 4) as Earthworks.Work
		steps += int(sim.work_land(cells, work, Earthworks.base_of(sim.town, cells[0], cells, work)) == Earthworks.Problem.OK)
		check(_land_faults(sim.world).is_empty(), "sound after %s" % Earthworks.Work.keys()[work])
	var last := sim.world.to_data()
	for i in steps:
		check(sim.undo_land() == Earthworks.Problem.OK, "step %d back" % i)
	check(sim.world.to_data() == first and sim.town.brooks.all.size() == brooks, "the first map is back")
	for i in steps:
		check(sim.redo_land() == Earthworks.Problem.OK, "step %d again" % i)
	check(sim.world.to_data() == last, "and the last one")


## ขุดคลองแล้วลากทางข้าม ได้สะพานไม้เอง และขุดคืนใต้สะพานไม่ได้ (playtest 012)
func test_path_over_a_dug_canal_is_a_bridge() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	var town := sim.town
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.STONE, 500)
	town.stock.add(Goods.Kind.WOOD, 500)
	var spot := Vector2i(24, 26)
	for cell in Town.cells_in(Rect2i(spot, Vector2i(8, 6)).grow(3)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	check(sim.work_land(Town.cells_in(Rect2i(spot + Vector2i(3, -2), Vector2i(2, 9))), Earthworks.Work.DIG, 0) == Earthworks.Problem.OK, "a canal")
	var path: Array[Vector2i] = []
	for x in 8:
		path.append(spot + Vector2i(x, 2))
	var wood := town.stock.amount(Goods.Kind.WOOD)
	check(town.place_road(path) and town.stock.amount(Goods.Kind.WOOD) < wood, "a path across it takes wood for the bridge")
	check(town.has_road(spot + Vector2i(3, 2)) and town.is_water(spot + Vector2i(3, 2)), "with the water still under it")
	check(Earthworks.check(town, spot + Vector2i(3, 2), Earthworks.Work.RESTORE) == Earthworks.Problem.IN_USE, "the eraser leaves the bridge alone")
	check(sim.undo_land() == Earthworks.Problem.CHANGED_SINCE, "and so does undo")


## อาคารที่ไม่ใช่บ้านมีตราบอกชนิดครบทุกแบบ และเมืองจริงไม่ตกหล่น (T120)
func test_every_working_building_has_a_sign() -> void:
	for type: StringName in BuildingTypes.NAMES:
		if BuildingSign.has(type):
			check(ResourceLoader.exists(BuildingSign.FOLDER % type), "a sign for %s" % type)
	check(not BuildingSign.has(BuildingTypes.COTTAGE), "homes have none")


## ระบายที่ดินแล้วเป็นแผน ชาวบ้านมาทำทีละช่อง มีค่าแรง ยกเลิกแล้วได้คืน (T121)
func test_villagers_are_hired_to_shape_the_land() -> void:
	var sim := _open_town(0)
	sim.raids.peaceful = true
	sim.groundwork.enabled = true
	var town := sim.town
	town.stock.capacity = 9000
	for kind: Goods.Kind in [Goods.Kind.STONE, Goods.Kind.WOOD, Goods.Kind.BREAD]:
		town.stock.add(kind, 900)
	sim.trade.coins = 500
	while sim.villagers.size() < 8:
		_newcomer(sim, sim.world.heart)
	# ที่ว่างผืนหนึ่งใกล้เมืองที่ยกได้ทั้งผืน
	var hill: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(sim.world.heart, Vector2i.ONE).grow(14)):
		var tried := Town.cells_in(Rect2i(cell, Vector2i(4, 3)))
		if sim.able_land(tried, Earthworks.Work.RAISE, 0).size() == 12:
			hill = tried
			break
	check(not hill.is_empty(), "room for a hill")
	var stone := town.stock.amount(Goods.Kind.STONE)
	var first := sim.world.to_data()
	check(sim.work_land(hill, Earthworks.Work.RAISE, 0) == Earthworks.Problem.OK, "ordered")
	check(sim.world.to_data() == first and sim.groundwork.cells_left() == 12, "the land waits for people")
	check(town.stock.amount(Goods.Kind.STONE) == stone - 24 and sim.trade.coins == 500 - 12 * Groundwork.WAGE, "paid when ordered")
	check(sim.able_land(hill, Earthworks.Work.RAISE, 0).is_empty(), "not sold twice")
	check(sim.undo_land() == Earthworks.Problem.OK and sim.trade.coins == 500 and town.stock.amount(Goods.Kind.STONE) == stone, "called off, all back")
	check(sim.redo_land() == Earthworks.Problem.OK and sim.groundwork.cells_left() == 12, "and ordered again")
	var up := func() -> int: return hill.filter(func(cell: Vector2i) -> bool: return sim.world.level_at(cell) == 1).size()
	check(_wait_for(sim, roundi(Simulation.DAY_SECONDS / Simulation.STEP), func() -> bool: return up.call() >= 3), "people come and raise it")
	check(up.call() < 12, "bit by bit")
	# บันทึกแล้วเปิดใหม่ก็ทำต่อ
	var again := Simulation.from_data(sim.to_data())
	check(again.groundwork.cells_left() == sim.groundwork.cells_left() and again.groundwork.enabled, "the plan is saved")
	check(_wait_for(sim, roundi(3.0 * Simulation.DAY_SECONDS / Simulation.STEP), sim.groundwork.is_empty), "finished within three days")
	check(up.call() == 12 and _land_faults(sim.world).is_empty(), "the whole hill stands")
	check(sim.villagers.all(func(who: Villager) -> bool: return who.task not in Groundwork.TASKS), "and everyone goes on with other things")
	# สระบนเนิน แล้วจ้างคืนที่ดินเดิมทั้งหมด
	sim.trade.coins = 500
	check(sim.work_land(hill, Earthworks.Work.RESTORE, 0) == Earthworks.Problem.OK, "hired to put it back")
	check(_wait_for(sim, roundi(4.0 * Simulation.DAY_SECONDS / Simulation.STEP), sim.groundwork.is_empty), "done")
	check(up.call() == 0 and _land_faults(sim.world).is_empty(), "flat again")


## ช่องในแผนที่มีของมาวางถูกตัดออกและคืนเงิน ยางลบยกเลิกแผนได้ (T121)
func test_land_plans_give_way() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 1)
	sim.groundwork.enabled = true
	sim.trade.coins = 100
	sim.town.stock.capacity = 9000
	sim.town.stock.add(Goods.Kind.WOOD, 500)
	var spot := Vector2i(24, 26)
	for cell in Town.cells_in(Rect2i(spot, Vector2i(6, 6)).grow(3)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var pond := Town.cells_in(Rect2i(spot, Vector2i(5, 1)))
	var wood := sim.town.stock.amount(Goods.Kind.WOOD)
	check(sim.work_land(pond, Earthworks.Work.DIG, 0) == Earthworks.Problem.OK, "a ditch is planned")
	check(sim.work_land([spot] as Array[Vector2i], Earthworks.Work.RESTORE, 0) == Earthworks.Problem.OK and sim.groundwork.cells_left() == 4, "the eraser takes one cell out")
	check(sim.town.stock.amount(Goods.Kind.WOOD) == wood - 8 and sim.trade.coins == 100 - 4 * Groundwork.WAGE, "and gives its price back")
	check(sim.town.place_road([spot + Vector2i(1, 0)] as Array[Vector2i]), "a path over the plan")
	sim.groundwork._ready_cells(sim.groundwork.orders()[0])
	check(sim.groundwork.cells_left() == 3, "that cell drops out")
	sim.trade.coins = 1
	check(sim.work_land(Town.cells_in(Rect2i(spot + Vector2i(0, 3), Vector2i(4, 1))), Earthworks.Work.DIG, 0) == Earthworks.Problem.CANT_PAY, "no work without wages")


## ทางไม้ปูกระดานขวางมีคานสองข้าง หัวมุม ทางแยก และผืนกว้างไม่มีกระดานซ้อนกัน เปลี่ยนเป็นทางหินแล้วกระดานหาย
func test_boards_follow_the_grid() -> void:
	var land := WorldMap.new(Vector2i(24, 24), 5)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, land.size)):
		land.set_terrain(cell, WorldMap.Terrain.GRASS)
	var shapes: Dictionary[String, Array] = {
		"straight": [Rect2i(4, 6, 8, 1)], "corner": [Rect2i(4, 6, 6, 1), Rect2i(9, 6, 1, 6)], "branch": [Rect2i(4, 6, 9, 1), Rect2i(8, 7, 1, 5)],
		"cross": [Rect2i(4, 8, 9, 1), Rect2i(8, 4, 1, 9)], "wide": [Rect2i(4, 6, 8, 2)], "square": [Rect2i(4, 6, 5, 5)], "one": [Rect2i(6, 6, 1, 1)],
		"wide with a branch": [Rect2i(4, 6, 8, 2), Rect2i(7, 8, 1, 4)]}
	for name in shapes:
		var town := Town.new(land)
		town.keeps_to_grid = true
		var cells: Array[Vector2i] = []
		for box: Rect2i in shapes[name]:
			for cell in Town.cells_in(box):
				if cell not in cells:
					cells.append(cell)
		check(town.place_road(cells, Streets.Way.BOARDS), "%s: wood is laid" % name)
		var set: Dictionary[Vector2i, bool] = {}
		for cell in cells:
			set[cell] = true
		var faces := PackedVector2Array()
		for piece in Boardwalk.pieces_of(set, town.road_shape(), town.has_road):
			var mesh := Boardwalk.build(piece)
			check(mesh != null, "%s: has boards" % name)
			for spot in mesh.get_faces():
				faces.append(Vector2(spot.x, spot.z) / Grid3D.CELL)
		check(Array(faces).all(func(at: Vector2) -> bool: return cells.any(func(cell: Vector2i) -> bool: return (at - Vector2(cell)).abs().x < 0.51 and (at - Vector2(cell)).abs().y < 0.51)), "%s: nothing sticks out" % name)
		for cell in cells:
			var near := town.road_shape().spot(cell)
			# ร่องระหว่างกระดานไม่กว้าง สองจุดนี้จึงมีอย่างน้อยจุดเดียวบนกระดาน
			check(range(0, faces.size(), 3).any(func(i: int) -> bool: return Geometry2D.point_is_inside_triangle(near, faces[i], faces[i + 1], faces[i + 2]) or Geometry2D.point_is_inside_triangle(near + Vector2(0.03, 0.03), faces[i], faces[i + 1], faces[i + 2])), "%s: %s is covered" % [name, cell])
	var sim := Simulation.new(Vector2i(24, 24), 5)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.keeps_to_grid = true
	var row := Town.cells_in(Rect2i(4, 6, 6, 1))
	sim.town.place_road(row, Streets.Way.BOARDS)
	var paving := PavingView.new()
	paving.setup(sim)
	paving.refresh()
	check(paving._patches.keys().any(func(key: String) -> bool: return key.begins_with("boards")), "the game shows the boards")
	sim.town.place_road(row, Streets.Way.COBBLE)
	paving.refresh()
	check(not paving._patches.keys().any(func(key: String) -> bool: return key.begins_with("boards")), "stone laid over takes them away")
	check(Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data()))).town.way_of(row[0]) == Streets.Way.COBBLE, "and it is saved")
	paving.free()


## พื้นใต้ทางเสมอกันเต็มความกว้าง หน้าผากลายเป็นทางลาดไม่ชัน ขึ้นได้แม้ตรงมุมผา ใต้อาคารกับหัวสะพานไม่ขยับ
func test_paths_level_the_ground_and_ramp_up_cliffs() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 5, true)
	var town := sim.town
	var world := sim.world
	town.stock.capacity = 9000
	town.stock.add(Goods.Kind.STONE, 5000)
	town.stock.add(Goods.Kind.WOOD, 5000)
	town.keeps_to_grid = true
	var corner := Vector2i.MAX
	var cliff := Vector2i.MAX
	for cell in Town.cells_in(Rect2i(Vector2i(8, 8), world.size - Vector2i(16, 16))):
		if world.terrain_at(cell) != WorldMap.Terrain.CLIFF:
			continue
		var up := world.uphill(cell)
		if up == Vector2i.ZERO:
			corner = cell
		elif range(-4, 5).all(func(i: int) -> bool: return i == 0 or town.check_road(cell + up * i) == Town.BuildError.OK and world.is_plain(cell + up * i)):
			cliff = cell
	check(cliff != Vector2i.MAX and corner != Vector2i.MAX, "the hills have both")
	check(town.check_road(corner) == Town.BuildError.TOO_STEEP, "no stairs at a corner")
	town.has_ramps = true
	check(town.check_road(corner) == Town.BuildError.OK, "but a ramp goes there")
	var soils := Soils.new(town)
	var relief := Relief.new(town, soils)
	var up := world.uphill(cliff)
	var side := Vector2(up.y, up.x)
	var path: Array[Vector2i] = []
	for i in range(-4, 5):
		path.append(cliff + up * i)
	var steep := absf(relief.height_at(Vector2(cliff) + Vector2(up) * 0.4) - relief.height_at(Vector2(cliff) - Vector2(up) * 0.4))
	var far := relief.height_at(Vector2(cliff) + side * 3.0)
	check(town.place_road(path, Streets.Way.PATH), "laid straight up the cliff")
	var changed := relief.level_roads()
	check(cliff in changed and relief.level_roads().is_empty(), "the ground changes once")
	for i in path.size():
		var at := Vector2(path[i])
		check(absf(relief.height_at(at + side * 0.28) - relief.height_at(at - side * 0.28)) < 0.06, "level from edge to edge at %s" % path[i])
		if i > 0:
			check(absf(relief.height_at(at) - relief.height_at(Vector2(path[i - 1]))) <= Relief.BED_STEEP + 0.05, "never too steep at %s" % path[i])
	check(steep > Relief.BED_STEEP and is_equal_approx(relief.height_at(Vector2(cliff) + side * 3.0), far), "it was a cliff, and is still one further along")
	check(relief._stairs.is_empty() and Pathfinder.new(town).find_path(path[0], path[-1]).size() <= path.size(), "people walk up it")
	# คิดใหม่ทั้งแผนที่ได้พื้นเดียวกัน
	var again := Relief.new(town, soils)
	check(path.all(func(cell: Vector2i) -> bool: return absf(again.height_at(cell) - relief.height_at(cell)) < 0.06), "the same after loading")
	# สร้างอาคารติดทาง ใต้อาคารยังราบ
	var spot := Vector2i.MAX
	for cell in Town.cells_in(Rect2i(Vector2i(8, 8), world.size - Vector2i(16, 16))):
		if town.check_building(BuildingTypes.STOREHOUSE, cell) == Town.BuildError.OK:
			spot = cell
			break
	var building := town.place_building(BuildingTypes.STOREHOUSE, spot)
	check(building != null, "a storehouse")
	if building:
		relief.settle(relief.level_lots())
		var box := building.footprint()
		var before := relief.height_at(Vector2(box.position) + Vector2(box.size - Vector2i.ONE) / 2.0)
		var beside: Array[Vector2i] = []
		for x in box.size.x:
			var cell := Vector2i(box.position.x + x, box.end.y)
			if town.check_road(cell) == Town.BuildError.OK:
				beside.append(cell)
		if not beside.is_empty():
			town.place_road(beside, Streets.Way.COBBLE)
			relief.level_roads()
		check(absf(relief.height_at(Vector2(box.position) + Vector2(box.size - Vector2i.ONE) / 2.0) - before) < 0.01, "the ground under a building stays")


## เมืองที่มีแค่บ้านกับทางเดิน: ลากกรอบแล้วบ้านขึ้นครบตามที่บอกไว้ คนมาอยู่จนเต็ม เดินเล่นอย่างเดียว
func test_a_town_of_only_homes_and_paths() -> void:
	SimpleTown.has_homes = true
	SimpleTown.has_people = true
	SimpleTown.has_hall = true
	_try_a_town_of_homes()
	SimpleTown.has_homes = false
	SimpleTown.has_people = false
	SimpleTown.has_hall = false


func _try_a_town_of_homes() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var town := sim.town
	check(town.road_cells().is_empty() and town.ruins().is_empty() and town.buildings.size() == 1, "only the hall stands at first")
	var start := sim.world.heart
	var frame := Rect2i(start + Vector2i(4, -4), Vector2i(9, 8))
	var held := town.stock.to_data()
	var lots := sim.simple.plan(frame).lots
	var promised := SimpleTown.people_in(lots)
	check(lots.size() > 3 and promised > 3 and town.buildings.size() == 1, "the number of homes is told before they are built")
	var homes := town.raise_homes(frame)
	check(homes.size() == lots.size() and sim.simple.places() == promised, "as many homes and places as promised")
	check(homes.all(func(home: Building) -> bool: return home.is_done() and home.connected and frame.encloses(home.footprint())), "ready at once, inside the frame, no road needed")
	check(homes.all(func(home: Building) -> bool: return home.cells().all(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) not in [WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK])), "the trees under them are gone")
	check(town.stock.to_data() == held, "it costs nothing")
	check(sim.simple.plan(frame).lots.size() < lots.size() and town.check_road(homes[0].origin) == Town.BuildError.OCCUPIED, "homes stay where they are")
	# กรอบที่สองไม่เปลี่ยนบ้านหลังเดิม
	var shapes := homes.map(func(home: Building) -> Rect2i: return home.footprint())
	town.raise_homes(Rect2i(start + Vector2i(4, 4), Vector2i(9, 5)))
	check(homes.map(func(home: Building) -> Rect2i: return home.footprint()) == shapes and homes.all(func(home: Building) -> bool: return town.buildings.has(home.id)), "a new frame leaves them alone")
	var path: Array[Vector2i] = []
	for x in range(-3, 4):
		path.append(start + Vector2i(x, 3))
	check(town.place_road(path, Streets.Way.COBBLE), "a stone path can be laid from the start")
	check(town.stock.to_data() == held, "paths cost nothing")
	var ticks := sim.ticks
	var stayed_in := false
	var moved := false
	var from := sim.villagers[0].position
	var hunger := sim.villagers[0].hunger
	for i in 6000:
		sim.tick()
		stayed_in = stayed_in or sim.villagers.any(func(who: Villager) -> bool: return who.indoors)
		moved = moved or sim.villagers[0].position.distance_to(from) > 2.0
	check(sim.ticks == ticks, "it is always the same bright day")
	check(sim.villagers.size() == mini(sim.simple.places(), SimpleTown.MOST_PEOPLE), "people move in until the homes are full")
	check(stayed_in and moved, "they stroll and go home")
	check(sim.villagers.all(func(who: Villager) -> bool: return who.health == 1.0 and who.task in [Villager.Task.NONE, Villager.Task.GO_TO_BED, Villager.Task.SLEEP]) and sim.villagers[0].hunger == hunger, "no hunger, no wounds and no work")
	# บันทึกแล้วโหลด
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	check(again.simple != null and again.town.is_simple and again.simple.places() == sim.simple.places(), "the same homes after loading")
	check(again.town.quarter.plan.lanes == town.quarter.plan.lanes and again.town.buildings.size() == town.buildings.size(), "the same lanes after loading")
	check(again.villagers.size() == sim.villagers.size() and is_equal_approx(again.seconds_played(), sim.seconds_played()), "the same people after loading")
	for i in 50:
		again.tick()
	# เอาบ้านออก
	var gone := town.remove_homes(frame)
	check(gone >= homes.size() and town.homes_in(frame).is_empty(), "homes can be taken away")
	for i in 50:
		sim.tick()
	check(sim.simple.plan(frame).lots.size() == lots.size(), "and the land is free again")
	var all := town.remove_homes(Rect2i(Vector2i.ZERO, sim.world.size))
	check(all > 0 and town.quarter.cells().is_empty() and town.quarter.plan.lanes.is_empty(), "nothing is left behind")
	check(Simulation.new(Vector2i(40, 40), 7).simple == null, "the full game is still there")


## เกมที่เปิดอยู่ตอนนี้: พื้นดินกับทางเดินเท่านั้น ไม่มีอาคารและคน
func test_the_game_is_only_land_and_paths() -> void:
	check(SimpleTown.is_chosen and not SimpleTown.has_homes and not SimpleTown.has_people and not SimpleTown.has_hall, "only land and paths are switched on")
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var town := sim.town
	check(town.buildings.is_empty() and sim.villagers.is_empty() and town.road_cells().is_empty() and town.ruins().is_empty(), "nothing but land")
	var heart := sim.world.heart
	var path := Town.road_path(heart + Vector2i(-3, 0), heart + Vector2i(3, 0))
	check(town.place_road(path, Streets.Way.PATH), "a path crosses where the hall was")
	var woods: Array[Vector2i] = [heart]
	for cell in Town.cells_in(Rect2i(heart - Vector2i(20, 20), Vector2i(40, 40))):
		if sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
			woods = [cell]
			break
	check(woods[0] != heart and town.place_road(woods, Streets.Way.COBBLE) and sim.world.terrain_at(woods[0]) == WorldMap.Terrain.FOREST, "a path over trees leaves them standing")
	check(not town.has_road(woods[0]) and town.waiting_roads() == {woods[0]: Streets.Way.COBBLE} and sim.clearing.cells().has(woods[0]), "it waits for someone to cut them")
	for i in 600:
		sim.tick()
	check(sim.villagers.is_empty() and town.buildings.is_empty(), "nobody comes and nothing is built")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	check(again.town.road_cells().size() == town.road_cells().size() and again.villagers.is_empty() and again.town.buildings.is_empty(), "the same after loading")
	again.tick()
	check(again.town.waiting_roads() == town.waiting_roads(), "the waiting path too")
	again.world.take(woods[0], again.world.remaining_at(woods[0]))
	check(again.town.waiting_roads().is_empty() and again.town.has_road(woods[0]) and again.town.way_of(woods[0]) == Streets.Way.COBBLE, "cut down, it becomes a path")


## แปลงบ้านและบ่อน้ำ: ผู้เล่นวางเองทีละอันตามช่อง เสร็จทันที ไม่ใช้ของ ต้นไม้ใต้แปลงหายไป หน้าหันหาทางแล้วอยู่อย่างนั้น (T137)
func test_homesteads_and_the_well_are_placed_one_by_one() -> void:
	SimpleTown.has_works = false
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var town := sim.town
	for cell in Town.cells_in(Rect2i(20, 20, 24, 24)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.world.set_terrain(Vector2i(25, 25), WorldMap.Terrain.FOREST)
	sim.world.set_terrain(Vector2i(26, 26), WorldMap.Terrain.ROCK)
	sim.world.set_terrain(Vector2i(30, 21), WorldMap.Terrain.WATER)
	check(SimpleTown.has_plots and not SimpleTown.has_homes, "new homes are on, the old ones are off")
	check(town.place_road([Vector2i(25, 25)] as Array[Vector2i]) and town.waiting_roads().size() == 1, "a path waits at the tree")
	var held := town.stock.to_data()
	var first := sim.build(BuildingTypes.HOMESTEAD, Vector2i(24, 24))
	check(first != null and first.is_done() and first.connected and first.footprint() == Rect2i(24, 24, 3, 3), "a home stands at once, three cells wide")
	check(first.cells().all(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS) and town.waiting_roads().is_empty(), "tree, rock and the waiting path under it are gone")
	check(town.stock.to_data() == held, "it costs nothing")
	check(town.check_road(Vector2i(25, 25)) == Town.BuildError.OCCUPIED and sim.build(BuildingTypes.HOMESTEAD, Vector2i(26, 26)) == null, "nothing goes on top of it")
	check(sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 20)) == null and sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(-1, 5)) == null, "not on water and not off the map")
	# ทางมาทีหลังทางตะวันออก บ้านหันไปหา แล้วทางด้านอื่นที่ยาวกว่าไม่ทำให้หมุนอีก
	check(first.turned == -1 and town.place_road(Town.cells_in(Rect2i(27, 25, 1, 1))) and first.facing == 1, "it turns to the first path")
	check(town.place_road(Town.cells_in(Rect2i(24, 27, 3, 1))) and first.facing == 1, "and stays that way")
	var second := sim.build(BuildingTypes.HOMESTEAD, Vector2i(24, 28))
	check(second != null and second.facing == 2 and second.variant != first.variant, "the next one faces the path to its north and looks different")
	var third := sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 28), 3)
	check(third != null and third.facing == 3 and third.variant not in [second.variant, first.variant], "turned by hand")
	check(sim.build(BuildingTypes.HOMESTEAD, Vector2i(32, 28)) != null and range(4).all(func(i: int) -> bool: return town.buildings.values().any(func(b: Building) -> bool: return b.type == BuildingTypes.HOMESTEAD and b.variant == i)), "four in a row are all four kinds")
	var well := sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(28, 24))
	check(well != null and well.footprint() == Rect2i(28, 24, 2, 2) and town.name_of(well) == "บ่อน้ำ" and town.name_of(first) == "บ้าน", "the well takes two by two")
	for i in 300:
		sim.tick()
	check(town.buildings.size() == 5 and sim.villagers.all(func(who: Villager) -> bool: return town.buildings[who.home].type == BuildingTypes.HOMESTEAD), "only people of the homes come by themselves")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	var shape := func(b: Building) -> Array: return [b.type, b.origin, b.variant, b.facing]
	check(again.town.buildings.values().map(shape) == town.buildings.values().map(shape), "the same after loading")
	check(again.town.check_road(Vector2i(25, 25)) == Town.BuildError.OCCUPIED, "and still in the way")
	SimpleTown.has_works = true


## คนเดินเล่นของแปลงบ้าน (T147): บ้านละสี่คน ไม่เดินทะลุอะไร แวะหน้าโรงได้ อยู่ในเซฟ และไปพร้อมบ้าน
func test_people_stroll_around_their_homes() -> void:
	SimpleTown.has_works = false
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var town := sim.town
	for cell in Town.cells_in(Rect2i(14, 14, 36, 36)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	for i in 50:
		sim.tick()
	check(sim.villagers.is_empty(), "nobody without a home")
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 28))
	sim.build(BuildingTypes.HOMESTEAD, Vector2i(34, 28))
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(28, 34))
	town.place_road(Town.cells_in(Rect2i(26, 32, 14, 1)))
	var walkers := sim.simple.strollers
	var is_outside := true
	var visited := false
	var is_centred := true
	var held := town.stock.to_data()
	var seen: Dictionary[Vector2i, bool] = {}
	for i in 3000:
		sim.tick()
		for who in sim.villagers:
			is_outside = is_outside and walkers.is_open(who.cell())
			if town.building_at(who.cell()) == camp:
				visited = true
				# ประตูอยู่กึ่งกลางสี่ช่อง เดินเข้าตรงกลางไม่ชนเสา
				is_centred = is_centred and absf(who.position.x - camp.middle().x) < 0.01
			seen[who.cell()] = true
	check(sim.villagers.size() == 2 * Strollers.PER_HOME and sim.villagers.size() == walkers.places(), "four people for every home")
	check(is_outside and seen.size() > 40, "they walk about and never through a house")
	check(is_centred and Strollers.gates_of(camp) == [Vector2i(29, 37), Vector2i(30, 37)], "through the middle of its gate: %s" % [Strollers.gates_of(camp)])
	check(visited and town.building_at(Strollers.gate_of(camp)) == camp and town.stock.to_data() == held, "they look in at the camp but do not work")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	check(again.villagers.map(func(who: Villager) -> Array: return [who.name, who.home, who.position]) == sim.villagers.map(func(who: Villager) -> Array: return [who.name, who.home, who.position]), "the same people after loading")
	# วางบ้านทับที่ยืนอยู่
	var who := sim.villagers[0]
	who.position = Vector2(40, 40)
	who.path.clear()
	check(sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(40, 40)) != null, "a well where someone stands")
	sim.tick()
	check(walkers.is_open(who.cell()), "they step aside")
	town.take_away(home.footprint())
	sim.tick()
	check(sim.villagers.size() == Strollers.PER_HOME and sim.villagers.all(func(other: Villager) -> bool: return other.home != home.id), "taken away, its people go too")
	SimpleTown.has_works = true


## โรงตัดไม้และโรงหิน (T145, T146, T150): วางเหมือนแปลงบ้าน 4x4 ช่อง หันหาทาง อยู่ในเซฟ และรื้อได้ ยังไม่ผลิตอะไร
func test_workplaces_are_placed_like_a_home() -> void:
	SimpleTown.has_works = false
	for type: StringName in [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD, BuildingTypes.WAREHOUSE, BuildingTypes.ORE_MINE, BuildingTypes.MARKET_SQUARE, BuildingTypes.MEETING_HALL]:
		var wide: int = 6 if type in BuildingTypes.OPEN_PLOTS else 4
		var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
		sim.go_simple()
		sim.simple.clear_old_things()
		var town := sim.town
		for cell in Town.cells_in(Rect2i(20, 20, 16, 16)):
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		sim.world.set_terrain(Vector2i(25, 25), WorldMap.Terrain.FOREST)
		var held := town.stock.to_data()
		var camp := sim.build(type, Vector2i(24, 24))
		check(camp != null and camp.is_done() and camp.footprint() == Rect2i(24, 24, wide, wide) and town.name_of(camp) == BuildingTypes.PLOTS[type], "it stands at once, as wide as its plot")
		check(sim.world.terrain_at(Vector2i(25, 25)) == WorldMap.Terrain.GRASS and sim.build(BuildingTypes.HOMESTEAD, Vector2i(26, 24)) == null, "the tree is gone and nothing goes on top")
		check(town.place_road(Town.cells_in(Rect2i(24 + wide, 25, 1, 1))) and camp.facing == 1, "it turns to the path")
		for i in 300:
			sim.tick()
		check(town.stock.to_data() == held and sim.villagers.is_empty(), "it costs and makes nothing yet")
		var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
		again.go_simple()
		check(again.town.buildings.values().map(func(b: Building) -> Array: return [b.type, b.origin, b.facing]) == [[type, Vector2i(24, 24), 1]], "the same after loading")
		check(BuildingTypes.PLOTS.keys().all(func(type: StringName) -> bool: return BuildingTypes.PLOT_UNITS.has(type)), "every plot can be counted")
		town.take_away(Rect2i(26, 26, 1, 1))
		if type == BuildingTypes.MEETING_HALL:
			check(town.buildings.size() == 1, "the hall cannot be taken away")
		else:
			check(town.buildings.is_empty() and sim.build(type, Vector2i(24, 24)) != null, "taken away from any corner, and the land is free")
	SimpleTown.has_works = true


## อัปเกรดโรง (T150): คลิกโรงแล้วกดปุ่ม ไม่ใช้ของ อยู่ในเซฟ อาคารอื่นไม่มีเลเวล
func test_workplaces_can_be_improved() -> void:
	SimpleTown.has_works = false
	for type: StringName in [BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD]:
		var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
		sim.go_simple()
		sim.simple.clear_old_things()
		var town := sim.town
		for cell in Town.cells_in(Rect2i(20, 20, 24, 24)):
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
		var camp := sim.build(type, Vector2i(24, 24))
		var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(30, 24))
		var held := town.stock.to_data()
		var build := BuildController.new()
		build.sim = sim
		var panel := PlotPanel.new()
		panel.setup(sim, build)
		panel.open(home)
		check(panel.visible and panel._go.visible, "a home has a card with an upgrade too")
		panel.open(camp)
		check(panel.visible and panel._title.text == BuildingTypes.PLOTS[type] and panel._go.visible and not panel._go.disabled, "a click on it shows what comes next")
		var plain := HomesteadModel.file_of(camp)
		panel._go.pressed.emit()
		panel._process(0.0)
		check(camp.tier == 1 and camp.footprint() == Rect2i(24, 24, 4, 4) and HomesteadModel.file_of(camp) != plain, "level two in the same place")
		check(not panel._go.visible and panel.visible and town.check_improve(camp) == Town.ImproveError.FINISHED and not town.improve(camp), "and no further")
		check(town.stock.to_data() == held, "it costs nothing yet")
		var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
		again.go_simple()
		check(again.town.building_at(Vector2i(25, 25)).tier == 1 and again.town.buildings.size() == 2, "the same after loading")
		town.take_away(Rect2i(24, 24, 1, 1))
		panel._process(0.0)
		check(panel.plot == null and not panel.visible, "gone with the building")
		panel.open(sim.build(type, Vector2i(24, 24)))
		build.select_tool(BuildController.Tool.ROAD)
		panel._process(0.0)
		check(not panel.visible, "and away while building")
		panel.free()
		build.free()
	SimpleTown.has_works = true


## เมืองทุ่งหญ้าที่มีเงิน ของ และเวลาสร้าง ยังไม่มีศาลากลางและคน ป่าเป็นแถบทางตะวันตก หินเป็นแถบทางตะวันออก
func _working_town() -> Simulation:
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	for cell in Town.cells_in(Rect2i(8, 8, 48, 48)):
		sim.world.set_terrain(cell, WorldMap.Terrain.FOREST if cell.x < 14 else WorldMap.Terrain.ROCK if cell.x > 48 else WorldMap.Terrain.GRASS)
	sim.town.stock.set_amounts({Goods.Kind.WOOD: 120, Goods.Kind.STONE: 40})
	sim.trade.coins = 300
	return sim


func _reopened(sim: Simulation) -> Simulation:
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	return again


## ก่อสร้าง (T153): จ่ายไม้ หิน และเหรียญตอนวาง รอเวลาสร้าง คนว่างมาช่วยแล้วเร็วขึ้น อยู่ในเซฟ รื้อได้คืน ของไม่พอวางไม่ได้
func test_plots_cost_goods_coins_and_time() -> void:
	check(SimpleTown.has_works, "switched on in the game")
	for type: StringName in BuildingTypes.PLOTS:
		check(PlotWorks.PRICES[type].size() == BuildingTypes.PLOT_TIERS.get(type, 0) + 1, "a price for every level of %s" % type)
	var sim := _working_town()
	var town := sim.town
	var works := sim.simple.works
	var have := func() -> Array: return [town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins]
	check(have.call() == [120, 40, 300] and town.stock.capacity_of(Goods.Kind.WOOD) == ResourceRegistry.town_hall_cap(ResourceRegistry.WOOD), "goods to start with: %s" % [have.call()])
	check(town.place_road(Town.cells_in(Rect2i(24, 27, 3, 1)), Streets.Way.COBBLE) and have.call() == [120, 40, 300], "paths are still free")
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(24, 24))
	check(have.call() == [105, 35, 270] and not home.is_done() and not home.connected and is_zero_approx(home.progress()), "a home is paid for and then built: %s" % [have.call()])
	for i in 120:
		sim.tick()
	check(sim.villagers.is_empty() and is_equal_approx(home.progress(), 12.0 / 25.0), "half way, nobody moves in yet: %f" % home.progress())
	var again := _reopened(sim)
	var same := again.town.building_at(Vector2i(25, 25))
	check(is_equal_approx(same.progress(), home.progress()) and again.trade.coins == 270 and again.town.stock.amount(Goods.Kind.WOOD) == 105, "the same after loading, nothing is given twice")
	again.town.take_away(Rect2i(24, 24, 1, 1))
	check([again.town.stock.amount(Goods.Kind.WOOD), again.town.stock.amount(Goods.Kind.STONE), again.trade.coins] == [120, 40, 300], "everything comes back while it is not finished")
	var news: Array[Building] = []
	works.finished.connect(func(plot: Building) -> void: news.append(plot))
	for i in 135:
		sim.tick()
	check(home.is_done() and news == [home] and town.sites().is_empty() and home.connected, "done on time")
	for i in 40:
		sim.tick()
	check(sim.villagers.size() == Strollers.PER_HOME, "then people move in")
	# คนว่างมาช่วย
	var store := sim.build(BuildingTypes.WAREHOUSE, Vector2i(28, 28))
	check(town.stock.capacity == ResourceRegistry.town_hall_cap(ResourceRegistry.WOOD), "no room in a store that is not finished")
	var most := 0
	var ticks := 0
	while not store.is_done() and ticks < 600:
		sim.tick()
		ticks += 1
		most = maxi(most, works.crew.helpers_of(store))
	check(most == PlotWorks.MOST_HELPERS and ticks < 400, "neighbours help and it goes faster: %d people %d ticks" % [most, ticks])
	check(town.stock.capacity_of(Goods.Kind.STONE) == ResourceRegistry.town_hall_cap(ResourceRegistry.STONE) + EconomyConfig.WAREHOUSE_ROOM, "then it holds more")
	sim.tick()
	check(sim.villagers.all(func(who: Villager) -> bool: return not PlotCrew.is_busy(who)), "and the helpers go home")
	var before: Array = have.call()
	town.take_away(Rect2i(28, 28, 1, 1))
	check(have.call() == [before[0] + 25, before[1] + 12, before[2] + 40], "half comes back from a finished one")
	# ค่าเช่า
	var coins := sim.trade.coins
	for i in 600:
		sim.tick()
	check(sim.trade.coins == coins + roundi(works.income()) and roundi(works.income()) == 8, "people pay rent")
	# ของไม่พอ
	town.stock.set_amounts({Goods.Kind.WOOD: 30, Goods.Kind.STONE: 10})
	check(sim.build(BuildingTypes.WAREHOUSE, Vector2i(28, 28)) == null and town.check_free(town.plan_building(BuildingTypes.WAREHOUSE, Vector2i(28, 28))) == Town.BuildError.CANT_AFFORD, "not enough goods")
	check(works.lack_text(works.price_of(BuildingTypes.WAREHOUSE)) == Goods.describe({Goods.Kind.WOOD: 20, Goods.Kind.STONE: 15} as Dictionary[int, int]), "it says what is missing")
	sim.trade.coins = 5
	town.stock.set_amounts({Goods.Kind.WOOD: 30, Goods.Kind.STONE: 10})
	check(sim.build(BuildingTypes.STONE_YARD, Vector2i(28, 28)) == null and town.check_free(town.plan_building(BuildingTypes.STONE_YARD, Vector2i(28, 28))) == Town.BuildError.NO_COINS, "not enough coins")
	check(sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 24)) == null, "a second home is not free")
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(28, 28))
	check(camp != null and sim.trade.coins == 5 and town.stock.amount(Goods.Kind.WOOD) == 30, "but the first lumber camp is, so no town gets stuck")
	town.take_away(Rect2i(28, 28, 1, 1))
	check(sim.trade.coins == 5 and town.stock.amount(Goods.Kind.WOOD) == 30, "and nothing comes back for it")


## ทางเข้าของแปลง: ดินต่อจากทางเดินถึงประตูของทุกแปลงทุกทิศ ไม่ผ่านอาคารอื่น ต้นไม้ หรือน้ำ หายเมื่อไม่มีทาง และไม่เพิ่มช่องทางเดินจริง
func test_every_plot_has_a_way_in() -> void:
	SimpleTown.has_works = false
	for facing in 4:
		for type: StringName in BuildingTypes.PLOTS:
			var sim := _working_town()
			var town := sim.town
			var plot := sim.build(type, Vector2i(30, 30), facing)
			var entrances := Entrances.new(town)
			check(entrances.lines().is_empty(), "no road, no way in")
			var out := Strollers.FRONTS[plot.facing]
			var area := plot.footprint()
			var row := Rect2i(area.position - Vector2i.ONE * 3, area.size + Vector2i.ONE * 6)
			# ทางขนานหน้าแปลง ติดแปลงหรือห่างสองช่อง
			for gap in [1, 3]:
				var road := Town.cells_in(row).filter(func(cell: Vector2i) -> bool:
					return (cell.x if out.x else cell.y) == ((area.end.x - 1 if out.x > 0 else area.position.x) if out.x else (area.end.y - 1 if out.y > 0 else area.position.y)) + (out.x + out.y) * gap)
				var cells: Array[Vector2i] = []
				cells.assign(road)
				check(town.place_road(cells), "a road in front")
				var count := town.road_cells().size()
				var lines := entrances.lines()
				check(lines.size() == 1 and entrances.has(plot), "%s facing %d gets one way in" % [type, facing])
				if lines.is_empty():
					continue
				var line := lines[0]
				check(town.building_at(Vector2i(line.points[0].round())) == plot and town.has_road(Vector2i(line.points[-1].round())), "from inside the plot to the road")
				check(entrances.lines()[0] == line and town.road_cells().size() == count, "it stays the same and is no road of its own")
				var paint := RoadPaint.new(town.world.size, GroundView.PAD)
				paint.refresh({} as Dictionary[Vector2i, Vector2], town.road_shape(), lines, town.is_water)
				var dot := Vector2i(((line.points[line.points.size() / 2] + Vector2.ONE * (GroundView.PAD + 0.5)) * RoadPaint.DOTS).floor())
				check(paint._image().get_pixelv(dot).r > 0.5, "earth is painted there")
				town.take_away(Rect2i(row.position, row.size) if gap == 3 else Rect2i(cells[0], cells[-1] - cells[0] + Vector2i.ONE))
	# ของขวาง และทางหินที่มีผิวของตัวเอง
	var sim := _working_town()
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(30, 30), 0)
	sim.town.place_road(Town.cells_in(Rect2i(28, 35, 8, 1)), Streets.Way.COBBLE)
	var line := Entrances.way_in(sim.town, home)
	check(line.size() > 2 and line[-1].y > 34.5 and line[-1].y < 34.7, "it stops at the kerb of a street: %s" % line)
	sim.world.set_terrain(Vector2i(line[2].round()), WorldMap.Terrain.FOREST)
	check(Entrances.way_in(sim.town, home).is_empty(), "not through a tree")
	SimpleTown.has_works = true


## ตลาดและศาลากลาง (T163): มีทางเข้าทุกด้านที่มีทาง คนเดินถึงประตูได้ทั้งสี่ด้าน และต้องจ่ายราคาของตัวเอง
func test_open_plots_are_entered_from_every_side() -> void:
	for type: StringName in BuildingTypes.OPEN_PLOTS:
		SimpleTown.has_works = false
		var sim := _working_town()
		var town := sim.town
		var plot := sim.build(type, Vector2i(30, 30), 0)
		var entrances := Entrances.new(town)
		for i in 4:
			var side := Rect2i([Vector2i(30, 37), Vector2i(37, 30), Vector2i(30, 28), Vector2i(28, 30)][i], Vector2i(6, 1) if i % 2 == 0 else Vector2i(1, 6))
			check(town.place_road(Town.cells_in(side)) and entrances.lines().size() == i + 1, "%s opens to road %d" % [type, i])
		check(entrances.has(plot), "and remembers them")
		var walkers := sim.simple.strollers
		for front in Strollers.sides_of(plot):
			var gates := Strollers.gates_of(plot, front)
			check(gates.size() == 2 and walkers.is_reachable(plot, front) and gates.all(func(gate: Vector2i) -> bool: return town.building_at(gate) == plot and town.building_at(gate + front) == null and walkers.is_open(gate)), "a gate to walk through at %s" % front)
			var inside := walkers.spot_of(gates[0])
			check(inside == walkers.spot_of(gates[1]) and walkers.spot_of(gates[0] + front).is_equal_approx(inside + Vector2(front)), "straight through the middle")
			check(not walkers._way(gates[0] + front * 2, gates[0]).is_empty(), "and it can be reached")
		check(not walkers.is_open(Vector2i(32, 32)) and not walkers.is_open(Vector2i(30, 30)), "but not through the building or its corners")
		SimpleTown.has_works = true
	var mine := Building.new()
	mine.type = BuildingTypes.ORE_MINE
	check(Strollers.sides_of(mine).size() == 1, "the mine has one gate")
	for type: StringName in BuildingTypes.PLOTS:
		for tier in PlotWorks.PRICES[type].size():
			var price := PlotWorks.full_price(type, tier)
			check(price.goods.values().all(func(amount: int) -> bool: return amount <= ResourceRegistry.town_hall_cap(ResourceRegistry.WOOD)), "%s can be paid without a warehouse" % type)


## ภาพของงานก่อสร้าง: นั่งร้านล้อมตัวอาคารทุกแบบแล้วหายไปเมื่อเสร็จ แถบบนและป้ายในสมุดบอกราคาตรงกับที่จ่าย
func test_scaffolds_stand_around_the_building() -> void:
	var sim := _working_town()
	sim.trade.coins = 2000
	var at := Vector2i(16, 24)
	for type: StringName in BuildingTypes.PLOTS:
		sim.town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
		if at.x + BuildingTypes.SIZES[type] > 48:
			at = Vector2i(16, at.y + 8)
		var plot := sim.build(type, at, at.x % 4)
		at.x += BuildingTypes.SIZES[type] + 2
		var body := HomesteadModel.body_of(plot)
		check(type != BuildingTypes.ORE_MINE or body.get_center().x > 0.0, "around the smithy, not the rock")
		var frame := PlotScaffold.mesh_of(body).get_aabb()
		check(body.size.y > 0.5 and frame.size.x > body.size.x and frame.size.z > body.size.z and frame.size.x < body.size.x + 2.0 and frame.end.y < body.end.y + 1.0, "it goes around the %s and no further: %s %s" % [type, body, frame])
		var view := BuildingView3D.new(plot)
		view.refresh()
		check(view._scaffold != null, "the %s is in a scaffold" % type)
		sim.town.finish(plot)
		view.refresh()
		check(view._scaffold == null or view._scaffold.is_queued_for_deletion(), "and then it is gone")
		view.free()
	var bar := PurseBar.new()
	var build := BuildController.new()
	build.sim = sim
	bar.setup(sim, build)
	bar._process(0.0)
	var words := " ".join(bar.find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text))
	check(words.contains("%d %d %d" % Currency.split(sim.trade.coins).values()) and words.contains(str(sim.town.stock.amount(Goods.Kind.WOOD))), "the bar counts: %s" % words)
	bar.free()
	build.free()


## อัปเกรดในเมืองที่มีเงิน: จ่ายก่อน โรงเดิมยังทำงานในนั่งร้าน เสร็จแล้วจึงเป็นเลเวล 2
func test_level_two_is_paid_for_and_built() -> void:
	var sim := _working_town()
	var town := sim.town
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(24, 24))
	var build := BuildController.new()
	build.sim = sim
	var panel := PlotPanel.new()
	panel.setup(sim, build)
	panel.open(camp)
	check(panel.visible and panel._bar.visible and not panel._go.visible and town.check_improve(camp) == Town.ImproveError.BUSY, "no upgrade while it is being built")
	town.finish(camp)
	town.stock.set_amounts({Goods.Kind.WOOD: 41, Goods.Kind.STONE: 3})
	panel._process(0.0)
	check(panel._go.visible and panel._go.disabled and panel._note.text == "ยังขาด " + Goods.describe({Goods.Kind.STONE: 27} as Dictionary[int, int]), "it says what is missing: %s" % panel._note.text)
	town.stock.add(Goods.Kind.STONE, 30)
	sim.trade.coins = 130
	panel._process(0.0)
	panel._go.pressed.emit()
	check(camp.is_rising and camp.tier == 0 and camp.is_open() and not camp.is_done() and [town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins] == [1, 3, 10], "paid, and the old one works on")
	check(panel._bar.visible and not panel._go.visible, "the card shows how far it is")
	var again := _reopened(sim)
	var ticks := 0
	for one: Simulation in [sim, again]:
		ticks = 0
		while one.town.has_sites() and ticks < 1000:
			one.tick()
			ticks += 1
		var plot := one.town.building_at(Vector2i(25, 25))
		check(plot.tier == 1 and not plot.is_rising and plot.is_done() and absi(ticks - 600) <= 1, "level two after a minute: %d" % ticks)
	panel._process(0.0)
	check(not panel._bar.visible and not panel._go.visible, "nothing more to do")
	var store := sim.town.place_plot(BuildingTypes.WAREHOUSE, Vector2i(30, 24))
	check(store == null, "no money left for a store")
	panel.free()
	build.free()


## คนงาน (T154): ได้งานเอง ตัดไม้และขุดหินจนหมดช่องแล้วต้นไม้หาย แบกไปส่ง คลังเต็มแล้วหยุด ทางที่รอตัดต้นไม้เปิดได้ ไม่มีใครเดินทะลุอะไร
func test_people_cut_wood_and_quarry_stone() -> void:
	var sim := _working_town()
	var town := sim.town
	var crew := sim.simple.works.crew
	town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
	sim.trade.coins = 1000
	sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 28))
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(17, 28))
	var yard := sim.build(BuildingTypes.STONE_YARD, Vector2i(42, 28))
	check(crew.trouble_of(camp) != "", "nobody works there yet")
	for site: Building in town.sites().duplicate():
		town.finish(site)
	town.stock.set_amounts({})
	var orders := sim.simple.works.orders
	check(crew.trouble_of(camp).contains("ใบสั่งซื้อ") or crew.trouble_of(camp).contains("คนทำงาน"), "nothing is wanted yet")
	check(orders.issue(ResourceRegistry.WOOD, 100) != null and orders.issue(ResourceRegistry.STONE, 100) != null, "ordered")
	check(town.place_road(Town.cells_in(Rect2i(10, 30, 7, 1))) and town.waiting_roads().size() == 4, "a path into the wood waits")
	var trees := crew.supply(BuildingTypes.LUMBER_CAMP, camp.middle(), 0)
	var is_outside := true
	var was_loaded := false
	var stacked := 0
	var made_path_at := 0
	for i in 2400:
		sim.tick()
		for who in sim.villagers:
			is_outside = is_outside and (sim.simple.strollers.is_open(who.cell()) or sim.simple.strollers.is_in_yard(who))
			was_loaded = was_loaded or who.carried > 0
		var standing: Dictionary[Vector2, bool] = {}
		for who in sim.villagers:
			if not who.is_walking() and not PlotCrew.is_busy(who):
				stacked += int(standing.has(who.position))
				standing[who.position] = true
		if made_path_at == 0 and town.waiting_roads().is_empty():
			made_path_at = i
	check(crew.workers_of(camp).size() == 2 and crew.workers_of(yard).size() == 2, "two people at each")
	# สองคนส่งของที่ประตูเดียวกันพร้อมกันได้แวบเดียว
	check(stacked <= 10, "nobody stands inside someone else: %d ticks" % stacked)
	check(is_outside and was_loaded, "they walk around things and carry what they get")
	check(made_path_at > 0, "the path is cut first")
	check(town.stock.amount(Goods.Kind.WOOD) > 60 and town.stock.amount(Goods.Kind.STONE) > 30, "wood and stone come straight into the store: %d %d" % [town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE)])
	check(crew.supply(BuildingTypes.LUMBER_CAMP, camp.middle(), 0) <= trees - 4 and sim.regrowth.count() > 0, "trees go, and may grow back one day")
	town.stock.set_amounts({})
	var order_all := func() -> void:
		for id in ResourceRegistry.ids():
			orders.issue(id, orders.room_to_order(id))
	order_all.call()
	check(crew.trouble_of(camp) == "" and crew.trouble_of(yard) == "", "all is well")
	# เซฟกลางคัน
	var again := _reopened(sim)
	check(again.villagers.map(func(who: Villager) -> Array: return [who.employer, who.task, who.work_cell, who.carried]) == sim.villagers.map(func(who: Villager) -> Array: return [who.employer, who.task, who.work_cell, who.carried]), "everyone goes on with their work after loading")
	var had := again.town.stock.amount(Goods.Kind.WOOD)
	check(again.simple.works.orders.active().size() == 2, "the orders too")
	for i in 600:
		again.tick()
	check(again.town.stock.amount(Goods.Kind.WOOD) > had, "and brings more")
	# คลังเต็มทั้งที่ใบสั่งซื้อยังไม่ครบ
	order_all.call()
	town.stock.set_amounts({Goods.Kind.WOOD: town.stock.capacity, Goods.Kind.STONE: 0})
	for i in 600:
		sim.tick()
	check(town.stock.amount(Goods.Kind.WOOD) == town.stock.capacity and crew.trouble_of(camp).contains("เต็ม") and not crew.workers_of(camp).any(PlotCrew.is_busy), "they stop when it is full")
	# โรงถูกรื้อ
	town.take_away(yard.footprint())
	for i in 20:
		sim.tick()
	check(sim.villagers.filter(func(who: Villager) -> bool: return who.employer != 0).size() == 2, "no work at a yard that is gone")
	# ไม่เหลือหิน
	sim.trade.coins = 1000
	town.stock.set_amounts({Goods.Kind.WOOD: 90, Goods.Kind.STONE: 40})
	order_all.call()
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		if sim.world.terrain_at(cell) == WorldMap.Terrain.ROCK:
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var far := sim.build(BuildingTypes.STONE_YARD, Vector2i(30, 36))
	town.finish(far)
	for i in 200:
		sim.tick()
	check(crew.workers_of(far).size() == 2 and crew.trouble_of(far).contains("ไม่เหลือ"), "it says when there is nothing left: %s" % crew.trouble_of(far))


## เงินสามระดับ (T164) มาจากเลขทองแดงตัวเดียว
func test_currency_has_three_sizes() -> void:
	check(Currency.split(EconomyConfig.START_COPPER) == ({&"gold": 1, &"silver": 0, &"copper": 0} as Dictionary[StringName, int]), "a new town has one gold")
	check(Currency.split(12345) == ({&"gold": 1, &"silver": 23, &"copper": 45} as Dictionary[StringName, int]) and Currency.join(1, 23, 45) == 12345, "there and back")
	check(Currency.text(12345) == "1 ทอง 23 เงิน 45 ทองแดง" and Currency.text(500) == "5 เงิน" and Currency.text(0) == "0 ทองแดง" and Currency.full_text(500) == "0 ทอง 5 เงิน 0 ทองแดง", "in words: %s" % Currency.text(12345))
	var sim := _working_town()
	var treasury := sim.simple.works.treasury
	treasury.total_copper = 70
	check(not treasury.spend(71) and treasury.total_copper == 70 and treasury.spend(70) and treasury.total_copper == 0 and sim.trade.coins == 0, "never below zero")


## ความเก่งกับความชอบ (T164): สุ่มตอนเกิด ซ่อนไว้จนส่งของครบเที่ยว ความเก่งเปลี่ยนความเร็ว ความชอบไม่เกี่ยว
func test_knacks_are_found_by_trying() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen: Dictionary[String, int] = {}
	for i in 600:
		var who := Villager.new()
		Knacks.roll(who, rng)
		check(who.knacks.size() == Knacks.ROLLED.size() and not Knacks.is_known(who, Knacks.Work.MINING) and Knacks.text(who, Knacks.Work.MINING) == "?", "hidden at birth")
		var pair := "%d %d" % [Knacks.aptitude_of(who, Knacks.Work.LOGGING), Knacks.preference_of(who, Knacks.Work.LOGGING)]
		seen[pair] = seen.get(pair, 0) + 1
	check(seen.size() == 16, "every skill goes with every liking: %s" % seen)
	var who := Villager.new()
	who.name = "แก้ว"
	check(Knacks.speed_of(who, Knacks.Work.LOGGING) == 1.0 and not Knacks.add_trip(who, Knacks.Work.LOGGING), "someone without knacks works as usual")
	Knacks.roll(who, rng)
	who.knacks[Knacks.Work.LOGGING].aptitude = Knacks.Aptitude.GIFTED
	who.knacks[Knacks.Work.LOGGING].preference = Knacks.Preference.DISLIKES
	check(range(4).map(func(level: int) -> float:
		who.knacks[Knacks.Work.MINING].aptitude = level
		return Knacks.speed_of(who, Knacks.Work.MINING)) == [0.75, 1.0, 1.25, 1.5] and Knacks.speed_of(who, Knacks.Work.LOGGING) == 1.5, "how fast they are")
	var news: Array[bool] = []
	for i in EconomyConfig.DISCOVERY_TRIPS_REQUIRED + 1:
		news.append(Knacks.add_trip(who, Knacks.Work.LOGGING))
	check(news == ([false, false, true, false] as Array[bool]) and Knacks.trips_of(who, Knacks.Work.LOGGING) == 3 and not Knacks.is_known(who, Knacks.Work.MINING), "the third trip tells, for that work only")
	check(Knacks.news(who, Knacks.Work.LOGGING) == "ค้นพบแล้ว: แก้ว มีความเก่งระดับ มีพรสวรรค์ และไม่ชอบในงานตัดไม้", Knacks.news(who, Knacks.Work.LOGGING))


## ทะเบียนของและราคา (T167): เต็มราคาถึงครึ่งคลัง แล้วลดสองขั้น คิดทีละหน่วยข้ามขั้นได้แม่น
func test_prices_fall_one_unit_at_a_time() -> void:
	var wood := ResourceRegistry.WOOD
	var stone := ResourceRegistry.STONE
	check(ResourceRegistry.ids() == ([wood, stone] as Array[StringName]) and ResourceRegistry.base_price(wood) == 4 and ResourceRegistry.base_price(stone) == 5 and ResourceRegistry.town_hall_cap(wood) == 100 and ResourceRegistry.town_hall_cap(stone) == 100, "one place for all of it")
	for id in ResourceRegistry.ids():
		check(ResourceRegistry.id_of(ResourceRegistry.kind_of(id)) == id and ResourceRegistry.ITEMS[id].id == id and ResourceRegistry.ITEMS[id].category in ResourceRegistry.Category.values() and not ResourceRegistry.name_of(id).is_empty(), "%s is complete" % id)
	check([0, 50, 51, 80, 81, 100].map(func(amount: int) -> int: return ResourceRegistry.tier_at(amount, 100)) == [0, 0, 1, 1, 2, 2], "where the price changes")
	check([150, 151, 240, 241].map(func(amount: int) -> int: return ResourceRegistry.tier_at(amount, 300)) == [0, 1, 1, 2], "in a bigger store too")
	check(range(3).map(func(tier: int) -> Array: return [ResourceRegistry.price_at(wood, tier), ResourceRegistry.price_at(stone, tier)]) == [[4, 5], [3, 4], [2, 2]], "whole coppers")
	check(ResourceRegistry.calculate_marginal_cost(wood, 0, 50) == 200 and ResourceRegistry.calculate_marginal_cost(stone, 0, 20) == 100, "two silver and one silver")
	check(ResourceRegistry.calculate_marginal_cost(wood, 45, 10) == 5 * 4 + 5 * 3 and ResourceRegistry.calculate_marginal_cost(stone, 75, 10) == 5 * 4 + 5 * 2 and ResourceRegistry.calculate_marginal_cost(wood, 0, 100) == 200 + 90 + 40, "across the lines")
	check(ResourceRegistry.calculate_marginal_cost(wood, 30, 0) == 0 and ResourceRegistry.calculate_marginal_cost(wood, 45, 10, 300) == 40, "nothing costs nothing, and a warehouse moves the lines")
	var by_one := 0
	for stock in range(20, 95):
		by_one += ResourceRegistry.calculate_marginal_cost(wood, stock, 1)
	check(by_one == ResourceRegistry.calculate_marginal_cost(wood, 20, 75), "one by one or all at once")


## เมืองที่มีสามคนว่างและเงิน 1000 ใช้ในเทสต์ของเช็คและร้าน
func _cheque_town() -> Simulation:
	var sim := _working_town()
	sim.town.stock.set_amounts({})
	sim.simple.start_town()
	sim.trade.coins = 1000
	return sim


## เงินทั้งเมือง: เงินเมือง กระเป๋าทุกคน และรายได้ที่รอรับ หักเช็คที่ใช้ที่ร้านแล้วแต่ผู้เล่นยังไม่จ่าย
func _all_money(sim: Simulation) -> int:
	var works := sim.simple.works
	var sum := sim.trade.coins + works.shops.total_pending()
	for who in sim.villagers:
		sum += who.wallet_copper
	for batch in works.cheques.unpaid():
		sum -= batch.redeemed_at_shops_copper
	return sum


## ใบสั่งซื้อ (T167): สั่งซ้อนได้ไม่เกินที่เก็บ ส่งแล้วใช้ได้ทันที ได้เช็คตามราคาทีละหน่วย
func test_buy_orders_fill_the_store_and_write_cheques() -> void:
	var sim := _cheque_town()
	var works := sim.simple.works
	var orders := works.orders
	var cheques := works.cheques
	var stock := sim.town.stock
	var wood := ResourceRegistry.WOOD
	var folk := sim.villagers
	check(orders.deliver(folk[0], Goods.Kind.WOOD, 5) == 0 and stock.amount(Goods.Kind.WOOD) == 0, "nobody asked for it")
	stock.set_amounts({Goods.Kind.WOOD: 40})
	var first := orders.issue(wood, 20)
	check(first.created_day == 1 and first.due_day == 4 and orders.room_to_order(wood) == 40 and orders.estimate(wood, 30) == 20 * 3 + 10 * 2, "the next one counts what is on its way")
	check(orders.issue(wood, 41) == null and orders.issue(wood, 0) == null, "never more than fits")
	var second := orders.issue(wood, 40)
	check(second != null and orders.needs(Goods.Kind.WOOD) == 60 and orders.room_to_order(wood) == 0, "two at once")
	check(orders.deliver(folk[0], Goods.Kind.WOOD, 15) == 15 and stock.amount(Goods.Kind.WOOD) == 55 and first.delivered_amount == 15, "straight into the store")
	check(cheques.batches.size() == 1 and cheques.batches[0].total_issued_copper == 10 * 4 + 5 * 3 and cheques.get_total_cheque_copper(folk[0].id) == 55 and folk[0].wallet_copper == 0 and sim.trade.coins == 1000, "a cheque, not coins")
	check(orders.deliver(folk[1], Goods.Kind.WOOD, 8) == 8 and first.status == BuyOrder.Status.COMPLETED and second.delivered_amount == 3, "what is left over goes to the next order")
	check(cheques.batches.size() == 2 and cheques.get_total_cheque_copper(folk[1].id) == 24 and cheques.batches.all(func(batch: ChequeBatch) -> bool: return batch.is_balanced()), "a batch for each order")
	# จ่ายกลางคัน ของที่มาทีหลังขึ้นเช็คใหม่
	check(cheques.pay(cheques.batches[1]) and folk[1].wallet_copper == 9 and not cheques.pay(cheques.batches[1]), "paid once")
	orders.deliver(folk[1], Goods.Kind.WOOD, 2)
	check(cheques.batches.size() == 3 and cheques.batches[2].order_id == second.order_id and cheques.batches[2].total_issued_copper == 6, "what comes later is a new cheque")
	# คลังเต็มเพราะของที่คืนมา
	stock.set_amounts({Goods.Kind.WOOD: 98})
	check(orders.deliver(folk[2], Goods.Kind.WOOD, 6) == 2 and stock.amount(Goods.Kind.WOOD) == 100 and orders.wanted(Goods.Kind.WOOD) == 0, "never above the brim")
	var again := _reopened(sim)
	check(again.simple.works.orders.to_data() == orders.to_data() and again.simple.works.cheques.to_data() == cheques.to_data() and again.simple.works.orders.active()[0].remaining() == second.remaining(), "kept with the town")
	orders.cancel(second)
	check(second.status == BuyOrder.Status.CANCELLED and orders.active().is_empty() and orders.deliver(folk[2], Goods.Kind.WOOD, 1) == 0, "called off")


## เช็คที่ใช้ที่ร้าน (T167): ยอดที่ค้างจ่ายไม่ลด เงินทั้งเมืองเท่าเดิมทุกขั้น จะรับรายได้ร้านก่อนหรือหลังจ่ายเช็คก็ได้เท่ากัน
func test_cheques_at_shops_keep_every_copper() -> void:
	var ends: Array[Array] = []
	for collects_first: bool in [true, false]:
		var sim := _cheque_town()
		var works := sim.simple.works
		var cheques := works.cheques
		var shops := works.shops
		var who := sim.villagers[0]
		var money := _all_money(sim)
		works.orders.issue(ResourceRegistry.WOOD, 20)
		works.orders.issue(ResourceRegistry.STONE, 10)
		works.orders.deliver(sim.villagers[1], Goods.Kind.WOOD, 10)
		works.orders.deliver(who, Goods.Kind.WOOD, 5)
		works.days.tick(EconomyConfig.DAY_SECONDS)
		works.orders.deliver(who, Goods.Kind.STONE, 10)
		who.wallet_copper = 30
		money += 30
		check(cheques.get_total_cheque_copper(who.id) == 20 + 50 and shops.means_of(who) == 100, "seventy in cheques, thirty in coins")
		# ค้ากับข้างนอกไม่รับเช็ค
		check(not shops.pay_shop_or_trade(who.id, 31, false).success and who.wallet_copper == 30 and cheques.get_total_cheque_copper(who.id) == 70, "strangers want coins")
		check(shops.pay_shop_or_trade(who.id, 10, false) == {"success": true, "paid_by_coin": 10, "paid_by_cheque": 0} and who.wallet_copper == 20 and shops.total_pending() == 0, "and take them away")
		money -= 10
		# ใบที่ครบกำหนดก่อนใช้ก่อน
		var old := cheques.unpaid()[0]
		var late := cheques.unpaid()[1]
		check(shops.pay_shop_or_trade(who.id, 25, true, "7") == {"success": true, "paid_by_coin": 0, "paid_by_cheque": 25}, "cheques first")
		check(old.redeemed_at_shops_copper == 20 and late.redeemed_at_shops_copper == 5 and old.total_issued_copper == 60 and late.total_issued_copper == 50, "oldest first, and the bill stays whole")
		check(_all_money(sim) == money and old.is_balanced() and late.is_balanced(), "nothing made, nothing lost")
		check(not shops.pay_shop_or_trade(who.id, 66, true, "7").success and not shops.pay_shop_or_trade(who.id, 5, true).success and not shops.pay_shop_or_trade(who.id, 0, true, "7").success and shops.total_pending() == 25, "all or nothing")
		check(shops.pay_shop_or_trade(who.id, 60, true, "7") == {"success": true, "paid_by_coin": 15, "paid_by_cheque": 45} and who.wallet_copper == 5 and cheques.get_total_cheque_copper(who.id) == 0, "then coins for the rest")
		var till := shops.till_of("7")
		check(till.pending_coin_copper == 15 and till.pending_cheque_copper == 70 and _all_money(sim) == money, "kept apart at the shop")
		var collect := func() -> void:
			check(shops.collect_shop_revenue("7") == 85 and shops.total_pending() == 0 and shops.collect_shop_revenue("7") == 0 and _all_money(sim) == money, "the whole of it, once")
		var settle := func() -> void:
			check(cheques.total_unpaid() == 110 and cheques.pay_all() and cheques.total_unpaid() == 0 and _all_money(sim) == money, "the full bill is paid")
		for step: Callable in [collect, settle] if collects_first else [settle, collect]:
			var before := sim.trade.coins
			step.call()
			check(sim.trade.coins - before == (85 if step == collect else -110), "right into or out of the town's purse")
		check(sim.villagers[1].wallet_copper == 40 and who.wallet_copper == 5, "people get only what they had not spent")
		ends.append([sim.trade.coins, _all_money(sim)])
	check(ends[0] == ends[1] and ends[0][0] == 1000 + 85 - 110, "either way round: %s" % [ends])


## เช็คเกินกำหนด (T167): หยุดงาน สั่งซื้อไม่ได้ ความไว้ใจลดทุกวัน จ่ายใบที่เกินแล้วกลับมาทำงาน
func test_overdue_cheques_stop_the_work() -> void:
	var sim := _cheque_town()
	var works := sim.simple.works
	var cheques := works.cheques
	var day := func() -> void: works.days.tick(EconomyConfig.DAY_SECONDS)
	var turns: Array[bool] = []
	cheques.strike_changed.connect(func(is_on: bool) -> void: turns.append(is_on))
	sim.mark_zone(Rect2i(11, 22, 3, 8), Goods.Kind.WOOD)
	works.orders.issue(ResourceRegistry.WOOD, 90)
	works.orders.deliver(sim.villagers[0], Goods.Kind.WOOD, 10)
	var batch := cheques.batches[0]
	check(batch.issued_day == 1 and batch.due_day == 4 and cheques.days_left(batch) == 3, "three days")
	for i in 3:
		day.call()
	check(works.days.day == 4 and cheques.days_left(batch) == 0 and batch.status == ChequeBatch.Status.UNPAID and not cheques.is_on_strike, "the last day is still fine")
	works.orders.issue(ResourceRegistry.STONE, 5)
	works.orders.deliver(sim.villagers[1], Goods.Kind.STONE, 5)
	for i in 100:
		sim.tick()
	check(sim.villagers.any(PlotCrew.is_busy), "they are at work")
	var trust := cheques.town_trust
	day.call()
	check(batch.status == ChequeBatch.Status.OVERDUE and cheques.is_on_strike and cheques.town_trust == trust - EconomyConfig.TRUST_LOSS and turns == ([true] as Array[bool]), "then they stop")
	check(works.orders.issue(ResourceRegistry.STONE, 5) == null and works.orders.wanted(Goods.Kind.WOOD) == 0, "no new orders")
	for i in 400:
		sim.tick()
	check(not sim.villagers.any(func(who: Villager) -> bool: return who.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER]) and works.crew.idle_text(Goods.Kind.WOOD).contains("หยุดงาน"), "nobody gathers")
	day.call()
	check(cheques.town_trust == trust - EconomyConfig.TRUST_LOSS * 2, "worse every day")
	for i in 12:
		day.call()
	check(cheques.town_trust == 0, "but never below nothing")
	sim.trade.coins = batch.total_issued_copper - 1
	check(not cheques.pay(batch) and sim.trade.coins == batch.total_issued_copper - 1, "never into debt")
	sim.trade.coins = 1000
	check(cheques.pay_all() and not cheques.is_on_strike and turns == ([true, false] as Array[bool]), "paid, and it is over")
	for i in 200:
		sim.tick()
	check(sim.villagers.any(PlotCrew.is_busy) and works.orders.issue(ResourceRegistry.STONE, 5) != null, "back to work")
	day.call()
	check(cheques.town_trust == EconomyConfig.TRUST_GAIN, "and trust grows again")


## ตลาด (T167): คนว่างที่มีเช็คเดินไปซื้อของ เงินรออยู่ที่ตลาดจนกดรับ รื้อตลาดแล้วเงินไม่หาย
func test_people_spend_cheques_at_the_market() -> void:
	var sim := _cheque_town()
	var works := sim.simple.works
	sim.town.stock.set_amounts({Goods.Kind.WOOD: 100, Goods.Kind.STONE: 60})
	var hall := sim.town.meeting_hall()
	var market := sim.build(BuildingTypes.MARKET_SQUARE, hall.origin + Vector2i(9, 0))
	check(market != null, "a market by the hall")
	sim.town.finish(market)
	sim.town.stock.set_amounts({})
	sim.trade.coins = 1000
	for i in 600:
		sim.tick()
	check(works.shops.total_pending() == 0, "no money, no shopping")
	works.orders.issue(ResourceRegistry.WOOD, 50)
	for who in sim.villagers:
		works.orders.deliver(who, Goods.Kind.WOOD, 10)
	var money := _all_money(sim)
	for i in 1200:
		sim.tick()
	var id := str(market.id)
	var till := works.shops.till_of(id)
	check(till.pending_cheque_copper >= 15 and till.pending_coin_copper == 0 and till.total() % EconomyConfig.MARKET_PRICE == 0 and till.total() <= 5 * 3 * EconomyConfig.MARKET_PRICE, "they buy now and then: %d" % till.total())
	check(_all_money(sim) == money and works.cheques.total_unpaid() == 200, "and the bill is still whole")
	var panel := ShopRevenuePanel.new()
	panel.setup(works.shops)
	panel.show_shop(id)
	var words := func(row: HBoxContainer) -> String: return " ".join(row.get_children().filter(func(part: Node) -> bool: return part is Label).map(func(part: Label) -> String: return part.text))
	check(words.call(panel.coin) == "0" and words.call(panel.cheque) == str(till.total()) and words.call(panel.total) == str(till.total()) and not panel.take.disabled, "both kinds and the sum")
	var before := sim.trade.coins
	var sum := till.total()
	panel.take.pressed.emit()
	check(sim.trade.coins == before + sum and panel.take.disabled and words.call(panel.total) == "0" and panel.got.text.contains(Currency.text(sum)), "one click takes it all")
	panel.free()
	works.shops.pay_shop_or_trade(sim.villagers[0].id, 5, true, id)
	sim.town.take_away(market.footprint())
	sim.tick()
	check(works.shops.total_pending() == 0 and sim.trade.coins == before + sum + 5 + floori(PlotWorks.PRICES[BuildingTypes.MARKET_SQUARE][0][2] * PlotWorks.REFUND), "a market torn down hands over what it held")


## โต๊ะหน้าต่าง (T165): บานที่คลิกมาหน้าสุด ปรับขนาดแล้วไม่หลุดจอ ย่อเป็นวงกลมแล้วเปิดกลับได้
func test_windows_can_be_sized_shrunk_and_stacked() -> void:
	var view := Vector2(1280, 720)
	var rect := Rect2(300, 100, 600, 400)
	check(WindowDesk.sized(rect, Vector2i.ONE, Vector2(-120, -100), view) == Vector2(480, 300), "the corner takes both sides")
	check(WindowDesk.sized(rect, Vector2i.LEFT, Vector2(-50, 90), view) == Vector2(650, 400), "the left edge only the width")
	check(WindowDesk.sized(rect, Vector2i.ONE, Vector2(-9000, -9000), view) == WindowDesk.LEAST, "never to nothing")
	check(WindowDesk.sized(rect, Vector2i.ONE, Vector2(9000, 9000), view) == view - rect.position and WindowDesk.sized(rect, Vector2i(-1, 1), Vector2(-9000, 0), view).x == rect.end.x, "nor off the screen")
	var screen := Control.new()
	var desk := WindowDesk.new()
	screen.add_child(desk)
	var made: Array[PanelContainer] = []
	for name: String in ["one", "two"]:
		var window := PanelContainer.new()
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 400.0
		window.add_child(column)
		column.add_child(Kit.header(name, window.hide, "ปิด", Kit.glyph(&"help")))
		for i in 12:
			column.add_child(Kit.label("แถว %d" % i))
		screen.add_child(window)
		window.hide()
		desk.add(name, window)
		made.append(window)
	var one := desk.pane_of(made[0])
	var two := desk.pane_of(made[1])
	check(one.body.get_child(0).get_child_count() == 12 and made[0].get_child(0).get_child_count() == 2 and made[0].get_combined_minimum_size().x >= 400.0, "everything under the title is kept and still fits")
	desk.toggle(made[0])
	desk.toggle(made[1])
	check(made[0].visible and made[1].visible and desk.front() == two, "both stay open and the newest is in front")
	desk.toggle(made[0])
	check(made[0].visible and desk.front() == one, "the button brings a covered window forward")
	desk.toggle(made[0])
	check(not made[0].visible and desk.front() == two, "and closes the one in front")
	desk._add_icon("one", "one", Kit.glyph(&"help"), one.open)
	desk._add_icon("two", "two", Kit.glyph(&"help"), two.open)
	check(desk.icons.size() == 2 and not desk.icons["one"].get_rect().intersects(desk.icons["two"].get_rect()), "white circles, one beside the other")
	desk.icons["one"].chosen.emit()
	check(made[0].visible and desk.icons.keys() == ["two"], "a click opens it again")
	desk.forget(func(key: String) -> bool: return key == "two")
	check(desk.icons.is_empty(), "a circle for something gone goes too")
	desk.raise(one)
	check(desk.close_front() and not made[0].visible and made[1].visible, "Esc takes them one at a time")
	screen.free()


## หน้าต่างของเศรษฐกิจ (T164): หน้ารับซื้อบอกราคาและเงินตรงกับระบบ ปุ่มจ่ายได้จริง รายชื่อชาวบ้านซ่อนสิ่งที่ยังไม่รู้
func test_the_money_windows_tell_the_truth() -> void:
	var sim := Simulation.new(Vector2i(60, 60), 3, true, true)
	var old_works := SimpleTown.has_works
	SimpleTown.has_works = true
	sim.go_simple()
	sim.simple.start_town()
	var works := sim.simple.works
	var wood := ResourceRegistry.WOOD
	var panel := ProcurementPanel.new()
	panel.setup(sim)
	panel.refresh()
	var card := panel._sides[0]
	check(panel._pay.disabled and panel._empty.visible and not panel._note.visible and not panel._tickets.visible and card.send.text == "ออกใบสั่งซื้อ" and not card.send.disabled, "nothing ordered, nothing to pay, and no scolding")
	sim.town.stock.set_amounts({Goods.Kind.WOOD: 60})
	panel.refresh()
	check(card.store.text.contains("60/100") and card.tier.text == "ของเริ่มเยอะ 70%" and panel._sides[1].tier.text == "ราคาปกติ 100%" and card.price.text.contains("3 ทองแดง"), "how full and how much")
	card.choose(25)
	check(card.number.text == "25" and card.cost.get_meta(&"money")[0] == 20 * 3 + 5 * 2, "what it will come to")
	card.choose(500)
	check(card.amount == 40 and card.more.disabled, "no more than fits")
	card.less.pressed.emit()
	card.send.pressed.emit()
	panel.refresh()
	check(works.orders.active().size() == 1 and works.orders.active()[0].target_amount == 35 and (panel._tickets.get_child(0) as ProcurementPanel.Ticket).words.text == "ใบสั่งไม้: 0/35" and card.amount == 5, "ordered")
	works.orders.deliver(sim.villagers[0], Goods.Kind.WOOD, 20)
	works.orders.issue(ResourceRegistry.STONE, 10)
	works.orders.deliver(sim.villagers[1], Goods.Kind.STONE, 10)
	works.shops.pay_shop_or_trade(sim.villagers[0].id, 15, true, "9")
	sim.trade.coins = 55
	panel.refresh()
	check(panel._list.get_child_count() == 2 and panel._pay.disabled and panel._note.visible, "two cheques, too dear together")
	var due: ProcurementPanel.ChequeRow = panel._list.get_child(0)
	check(due.title.text == "เช็คค่าไม้ #1" and due.badge.text == "เหลือ 3 วัน" and due.pay.disabled and due.money.get_meta(&"money")[0] == 60, "the full face value")
	check(due.detail.text.contains("จ่ายสดชาวบ้าน 45 ทองแดง") and due.detail.text.contains("เคลียร์เช็คร้านค้า 15 ทองแดง"), "and where it goes: %s" % due.detail.text)
	(panel._list.get_child(1) as ProcurementPanel.ChequeRow).pay.pressed.emit()
	panel.refresh()
	check(sim.trade.coins == 5 and sim.villagers[1].wallet_copper == 50 and panel._list.get_child_count() == 1 and panel._list.get_child(0) == due, "one can be paid alone")
	for i in 4:
		works.days.tick(EconomyConfig.DAY_SECONDS)
	panel.refresh()
	check(due.badge.text == "เกินกำหนด!" and card.send.disabled and card.send.text == "หยุดงานอยู่", "late, and nothing more can be ordered")
	sim.trade.coins = 500
	panel.refresh()
	panel._pay.pressed.emit()
	panel.refresh()
	check(sim.trade.coins == 440 and sim.villagers[0].wallet_copper == 45 and panel._empty.visible and not card.send.disabled, "all paid")
	panel.free()
	var folk := FolkPanel.new()
	folk.setup(sim)
	folk.refresh()
	check(folk._list.get_child_count() == sim.villagers.size() and sim.villagers.size() >= EconomyConfig.START_PEOPLE, "everyone is listed: %d of %d" % [folk._list.get_child_count(), sim.villagers.size()])
	for row: FolkPanel.Row in folk._list.get_children():
		for i in row.knacks.size():
			check((row.knacks[i].text == "?") == not Knacks.is_known(row.who, Knacks.ROLLED[i]), "a question until it is known: %s" % row.knacks[i].text)
	folk.free()
	SimpleTown.has_works = old_works


## วางอาคารทับต้นไม้ (T171): ต้นไม้ไม่หาย รอคนมาตัดก่อนแล้วจึงสร้าง คนว่างมาเองโดยไม่ต้องจ้าง จ้างด่วนแล้วเร็วขึ้น ย้ายหนีได้เงินคืน
func test_trees_are_felled_before_a_plot_is_built() -> void:
	var took: Array[int] = []
	for is_hired: bool in [false, true]:
		var sim := _working_town()
		var town := sim.town
		sim.simple.start_town()
		sim.trade.coins = 1000
		town.stock.set_amounts({Goods.Kind.WOOD: 50, Goods.Kind.STONE: 50})
		var works := sim.simple.works
		var crew := works.crew
		check(sim.move_plot(town.meeting_hall(), Vector2i(20, 24)), "the hall stands by the wood")
		for who in sim.villagers:
			who.position = Vector2(22, 32)
			who.path.clear()
		# ทั้งเก้าช่องเป็นป่า ต้นกลางเข้าถึงได้เมื่อรอบๆ โล่งแล้ว
		var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(11, 30))
		check(home.awaits_ground and crew.in_the_way_of(home) == 9 and home.cells().all(town.can_clear) and sim.clearing.cells().size() == 9, "paid for, and every tree still stands")
		check("รอตัดต้นไม้และหินอีก 9 ช่อง" in PlotPanel.building_text(works, home), "and it says why nothing happens")
		var cells: Array[Vector2i] = []
		cells.assign(sim.clearing.cells().keys())
		var coins := sim.trade.coins
		if is_hired:
			check(works.urgent.cost_of(cells) == 9 * EconomyConfig.URGENT_WAGE and works.urgent.hire(cells), "hired for the whole plot")
			coins -= 9 * EconomyConfig.URGENT_WAGE
		var again := _reopened(sim)
		check(again.town.building_at(Vector2i(12, 31)).awaits_ground and again.clearing.cells().size() == 9, "still waiting after loading")
		var ticks := 0
		var most := 0
		while home.awaits_ground and ticks < 3000:
			sim.tick()
			ticks += 1
			most = maxi(most, crew.clearers_of(home))
			if home.awaits_ground and home.labor_left < home.labor_total():
				check(false, "nothing is built among the trees")
				break
		took.append(ticks)
		check(ticks < 1500 and home.cells().all(func(cell: Vector2i) -> bool: return sim.world.terrain_at(cell) == WorldMap.Terrain.GRASS), "all felled in %d ticks by %d" % [ticks, most])
		check(is_hired or most <= PlotWorks.MOST_HELPERS, "unasked, only a few leave what they do: %d" % most)
		check(sim.trade.coins == coins and works.urgent.cells.is_empty(), "no other cost")
		sim.tick()
		check(sim.villagers.all(func(who: Villager) -> bool: return sim.simple.strollers.is_open(who.cell())), "nobody is left inside the house")
		for i in 900:
			sim.tick()
		check(home.is_done() and sim.villagers.size() > EconomyConfig.START_PEOPLE, "then it is built and lived in")
		if is_hired:
			# ย้ายหนีก่อนตัดเสร็จ ได้ค่าจ้างคืน ต้นไม้อยู่ที่เดิม
			sim.trade.coins = 1000
			town.stock.set_amounts({Goods.Kind.WOOD: 50, Goods.Kind.STONE: 50})
			var second := sim.build(BuildingTypes.HOMESTEAD, Vector2i(8, 40))
			cells.assign(sim.clearing.cells().keys())
			coins = sim.trade.coins
			check(works.urgent.hire(cells) and sim.trade.coins < coins, "hired again")
			check(sim.move_plot(second, Vector2i(30, 40)) and not second.awaits_ground, "moved to open ground")
			sim.tick()
			check(sim.trade.coins == coins and sim.world.terrain_at(Vector2i(9, 41)) == WorldMap.Terrain.FOREST, "the wage comes back and the trees stay")
	# กลางป่าทึบ ไม่มีช่องว่างติดเลย คนแทรกเข้าไปตัดได้ ต้นไม้รอบๆ อยู่ครบ
	var deep := _working_town()
	deep.simple.start_town()
	deep.trade.coins = 1000
	check(deep.move_plot(deep.town.meeting_hall(), Vector2i(34, 30)), "the hall stands outside the wood")
	for who in deep.villagers:
		who.position = Vector2(36, 39)
		who.path.clear()
	for cell in Town.cells_in(Rect2i(8, 8, 22, 48)):
		if deep.town.building_at(cell) == null:
			deep.world.set_terrain(cell, WorldMap.Terrain.FOREST)
	var lodge := deep.build(BuildingTypes.HOMESTEAD, Vector2i(18, 40))
	var around := Town.cells_in(lodge.footprint().grow(2)).filter(func(cell: Vector2i) -> bool: return not lodge.footprint().has_point(cell))
	var waited := 0
	while lodge.awaits_ground and waited < 3000:
		deep.tick()
		waited += 1
	check(waited < 1800, "deep in the wood it is reached too: %d ticks" % waited)
	check(around.all(deep.town.can_clear), "the trees around it stay")
	for i in 600:
		deep.tick()
	check(lodge.is_done() and deep.villagers.all(func(who: Villager) -> bool: return deep.simple.strollers.is_open(who.cell())), "built, and everyone found the way out")
	check(took[1] * 1.3 < took[0], "hiring is clearly faster: %s" % [took])


## ต้นไม้ที่โตแล้วทุกชนิดสูงกว่าบ้านและโรงทุกเลเวล (T172) ยกเว้นหอของศาลากลาง ต้นที่มีผลเตี้ยเท่าเดิม
func test_grown_trees_stand_taller_than_houses() -> void:
	var roofs := 0.0
	for type: StringName in BuildingTypes.PLOTS:
		if type == BuildingTypes.MEETING_HALL:
			continue
		for tier in BuildingTypes.PLOT_TIERS.get(type, 0) + 1:
			for variant in BuildingTypes.HOMESTEAD_VARIANTS if type == BuildingTypes.HOMESTEAD else 1:
				var plot := Building.new()
				plot.type = type
				plot.size = BuildingTypes.SIZES[type]
				plot.tier = tier
				plot.variant = variant
				roofs = maxf(roofs, HomesteadModel.body_of(plot).end.y)
	check(roofs > 3.0 and roofs < 4.0, "the highest roof: %.2f" % roofs)
	for kind in PaintedNature.FRUITING:
		check(PaintedNature.grown(kind, 0.9) == Vector2(0.9, 0.9), "%s keeps its old size" % kind)
	for kind in PaintedNature.BIG:
		if kind in PaintedNature.FRUITING:
			continue
		var high := Look.mesh(kind).get_aabb().end.y
		# ต้นเล็กสุดที่ป่าที่ราบปลูก และตัวสุ่มความสูงต่ำสุด
		var least := high * PaintedNature.grown(kind, 0.62).y * 0.9
		var most := high * PaintedNature.grown(kind, 1.15).y * 1.12
		check(least > roofs * 1.1 and most < roofs * 3.2, "%s grows from %.1f to %.1f" % [kind, least, most])


## พุ่มไม้ขึ้นเป็นดงในทุ่งและใต้ต้นไม้ แต่ไม่ขึ้นรอบบ้าน และไม่มีพุ่มไหนสูงเท่าบ้าน (T173)
func test_bushes_grow_wild_but_not_by_homes() -> void:
	var old_relief := Grid3D.relief
	var sim := Simulation.new(Vector2i(64, 64), 5)
	var home := sim.world.heart
	var plot := Rect2i(home, Vector2i(3, 3))
	for cell in Town.cells_in(Rect2i(0, 0, 64, 64)):
		if sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST and plot.grow(2).has_point(cell):
			sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var ground := GroundView.new()
	ground.setup(sim)
	var nature := PaintedNature.new()
	nature.soils = ground.soils
	nature.setup(sim)
	for cell in Town.cells_in(plot):
		nature._occupied[cell] = true
	var wild := 0
	var thickets := 0
	for cell in Town.cells_in(Rect2i(home - Vector2i(20, 20), Vector2i(40, 40))):
		if not sim.world.in_bounds(cell):
			continue
		var found: Array[float] = []
		var add := func(kind: StringName, _spot: Vector2, scale: float, _color: Color) -> void: found.append(Look.mesh(kind).get_aabb().end.y * scale)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(cell * 13)
		nature._add_thicket(cell, rng, add)
		if nature._sides.has(cell) or (plot.grow(1).has_point(cell) and not plot.has_point(cell)):
			check(found.is_empty(), "no bush by a house at %s" % cell)
		elif not found.is_empty():
			wild += 1
			thickets += int(found.size() > 1)
			check(found.max() < 2.0, "a bush stays low at %s" % cell)
	check(wild > 60 and wild < 800, "bushes around the village: %d" % wild)
	check(thickets > 20, "some grow together: %d" % thickets)
	nature.free()
	ground.free()
	Grid3D.relief = old_relief


## รอยบนลานของแปลง: ฝุ่นหินอยู่ในโรงหิน ขี้เลื่อยอยู่ในโรงตัดไม้ รอยล้อเข้าทางประตู และหมุนตามแปลง (T174)
func test_yard_marks_follow_the_work() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	for cell in Town.cells_in(Rect2i(18, 26, 24, 14)):
		sim.world.set_level(cell, 0)
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	var marks := YardMarks.new()
	check(not marks.refresh(sim.town) or marks.area.has_area(), "nothing breaks without a plot")
	for facing in 4:
		var quarry := Building.new()
		quarry.type = BuildingTypes.STONE_YARD
		quarry.size = BuildingTypes.SIZES[quarry.type]
		quarry.origin = Vector2i(20, 30)
		quarry.facing = facing
		var mill := Building.new()
		mill.type = BuildingTypes.LUMBER_CAMP
		mill.size = quarry.size
		mill.origin = Vector2i(28, 30)
		mill.facing = facing
		marks.area = YardMarks._box_of(quarry).merge(YardMarks._box_of(mill))
		var image := Image.create_empty(marks.area.size.x * YardMarks.DOTS, marks.area.size.y * YardMarks.DOTS, false, Image.FORMAT_RGBA8)
		marks._stamp(image, quarry)
		marks._stamp(image, mill)
		var look := func(plot: Building, local: Vector2) -> Color:
			var spot := plot.middle() + local.rotated(-plot.yaw()) / Grid3D.CELL
			return image.get_pixelv(Vector2i(((spot + Vector2.ONE * 0.5 - Vector2(marks.area.position)) * YardMarks.DOTS).floor()))
		var crane: Color = look.call(quarry, Vector2(1.45, -0.3))
		check(crane.r > 0.5 and crane.g == 0.0, "stone dust by the crane, turned %d" % facing)
		var saw: Color = look.call(mill, Vector2(-0.05, 1.75))
		check(saw.g > 0.5 and saw.r == 0.0, "sawdust by the sawhorse, turned %d" % facing)
		var gate: Color = look.call(quarry, Vector2(0.0, 3.7))
		check(gate.a > 0.6, "wheels go in at the gate, turned %d" % facing)
		var corner: Color = look.call(quarry, Vector2(-3.8, 3.8))
		check(corner.r < 0.2 and corner.b < 0.3 and corner.a == 0.0, "the corner is quiet, turned %d" % facing)


## เร่งเวลา (T170): หยุด ปกติ 2 เท่า 4 เท่า มุมซ้ายบน เห็นทุกปุ่มและบอกเมื่อไม่ปกติ
func test_time_can_be_stopped_and_hurried() -> void:
	var bar := SpeedBar.new()
	bar._ready()
	bar.stand_alone()
	check(is_equal_approx(bar.speed, 1.0) and not bar._news.visible and bar._buttons.all(func(button: Button) -> bool: return button.visible), "as usual, every button in sight")
	var press := func(code: Key) -> void:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.pressed = true
		bar._unhandled_key_input(key)
	bar._buttons[3].pressed.emit()
	check(is_equal_approx(bar.speed, 4.0) and bar._news.visible and bar._words.text == "เร็ว 4 เท่า" and bar._buttons[3].button_pressed, "four times as fast")
	press.call(KEY_SPACE)
	check(is_zero_approx(bar.speed) and bar._words.text == "หยุดเวลาอยู่", "stopped, and it says so")
	press.call(KEY_SPACE)
	check(is_equal_approx(bar.speed, 4.0), "on as before")
	press.call(KEY_COMMA)
	check(is_equal_approx(bar.speed, 2.0), "slower by key")
	bar.slow_down()
	check(is_equal_approx(bar.speed, 1.0) and not bar._news.visible, "back to normal when something needs the player")
	bar.pause()
	bar.slow_down()
	check(is_zero_approx(bar.speed), "a stopped town stays stopped")
	bar.free()


## จุดยืนในลาน (T169): อยู่ในแปลง ช่องละจุดไม่ซ้ำ ไม่ทับประตู หมุนตามแปลงครบสี่ด้าน
func test_yard_spots_turn_with_their_plot() -> void:
	for type: StringName in Yards.SPOTS:
		check(Yards.SPOTS[type].size() == BuildingTypes.PLOT_TIERS.get(type, 0) + 1, "spots for every level of %s" % type)
		for tier in Yards.SPOTS[type].size():
			for facing in 4:
				var sim := _working_town()
				var plot := sim.town.plan_building(type, Vector2i(26, 26), facing)
				sim.town.finish(plot)
				plot.tier = tier
				var spots := Yards.spots_of(plot)
				var cells: Dictionary[Vector2i, bool] = {}
				var middle := plot.middle()
				for spot in spots:
					cells[spot.cell] = true
					check(plot.footprint().has_point(spot.cell) and spot.front in Strollers.sides_of(plot) and spot.cell not in Strollers.gates_of(plot, spot.front), "%s %d: inside, and not in the gate" % [type, tier])
					check(Yards.spot_at(plot, spot.cell).at == spot.at and spot.at.distance_to(spot.looks_at) < 0.8, "close to what they work on")
				check(cells.size() == spots.size() and spots.size() >= (PlotCrew.WORKERS[tier] if PlotCrew.is_maker(plot) else PlotCrew.SELLERS), "room for everyone who works there")
				if facing == 1:
					var straight: Array = Yards.SPOTS[type][tier][0]
					var at: Vector2 = straight[0]
					check(spots[0].at.is_equal_approx(middle + Vector2(at.y, -at.x) / 2.0), "the front turns to the east")


## คนในลาน (T169): คนงานเข้าไปทำงานในโรง คนขายยืนหลังแผง ลูกค้าเดินถึงหน้าแผง ไม่ยืนซ้อนกัน งานด่วนเรียกออกมาได้
func test_people_work_and_sell_inside_the_yards() -> void:
	var sim := _working_town()
	var town := sim.town
	var works := sim.simple.works
	var crew := works.crew
	var walkers := sim.simple.strollers
	var refill := func() -> void:
		town.stock.set_amounts({Goods.Kind.WOOD: 100, Goods.Kind.STONE: 100})
		sim.trade.coins = 5000
	for at: Vector2i in [Vector2i(24, 22), Vector2i(28, 22), Vector2i(32, 22)]:
		refill.call()
		sim.build(BuildingTypes.HOMESTEAD, at)
	refill.call()
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(17, 28))
	refill.call()
	var yard := sim.build(BuildingTypes.STONE_YARD, Vector2i(42, 28))
	refill.call()
	var market := sim.build(BuildingTypes.MARKET_SQUARE, Vector2i(28, 30))
	for site: Building in town.sites().duplicate():
		town.finish(site)
	town.stock.set_amounts({})
	works.orders.issue(ResourceRegistry.WOOD, 100)
	works.orders.issue(ResourceRegistry.STONE, 100)
	var seen: Dictionary[int, bool] = {}
	var tended: Dictionary[int, bool] = {}
	var is_sane := true
	var stacked := 0
	for i in 2400:
		sim.tick()
		var standing: Dictionary[Vector2i, bool] = {}
		for who in sim.villagers:
			is_sane = is_sane and (walkers.is_open(who.cell()) or walkers.is_in_yard(who))
			var spot := Yards.under(town, who)
			if spot:
				stacked += int(standing.has(spot.cell))
				standing[spot.cell] = true
				seen[spot.work] = true
				if who.task == Villager.Task.TEND:
					tended[who.work_building] = true
	check(crew.workers_of(market).size() == PlotCrew.SELLERS and sim.villagers.filter(func(who: Villager) -> bool: return who.employer == 0).size() >= PlotCrew.FREE_HANDS, "the market hires what is left over")
	check(tended.has(camp.id) and tended.has(yard.id) and seen.size() == Yards.Work.size(), "someone at every kind of work: %s" % [seen.keys()])
	check(is_sane and stacked == 0, "never through things, never two on one spot")
	check(town.stock.amount(Goods.Kind.WOOD) > 30 and town.stock.amount(Goods.Kind.STONE) > 20 and works.shops.total_pending() > 0, "and the goods still come in")
	var at_work := sim.villagers.filter(func(who: Villager) -> bool: return Yards.under(town, who) != null)
	check(not at_work.is_empty() and at_work.all(func(who: Villager) -> bool: return not crew.doing(who).is_empty()), "the cards can say what they do")
	# เซฟทั้งที่ยืนอยู่ในลาน
	var again := _reopened(sim)
	check(again.villagers.map(func(who: Villager) -> Array: return [who.task, who.position, who.path]) == sim.villagers.map(func(who: Villager) -> Array: return [who.task, who.position, who.path]), "in the same places after loading")
	# ไม่มีใบสั่งซื้อก็ยังจัดของในลาน มีงานด่วนก็ออกมาทันที
	for order in works.orders.active():
		works.orders.cancel(order)
	var ticks := 0
	while ticks < 1200 and not sim.villagers.any(func(who: Villager) -> bool: return who.employer == camp.id and who.task == Villager.Task.TEND and not who.is_walking()):
		sim.tick()
		ticks += 1
	var tidy := sim.villagers.filter(func(who: Villager) -> bool: return who.employer == camp.id and who.task == Villager.Task.TEND and not who.is_walking())
	check(not tidy.is_empty(), "they keep the yard tidy")
	var helper: Villager = tidy[0]
	check(crew._rush_to(helper, Vector2i(13, 30)) and helper.path[0] in Strollers.gates_of(camp) and helper.task == Villager.Task.GO_TO_WORK, "out through the gate when something is urgent")
	for i in 400:
		sim.tick()
	# อัปเกรดแล้วลานเปลี่ยน รื้อแล้วไม่มีใครค้าง
	camp.tier = 1
	town.version += 1
	town.take_away(market.footprint())
	sim.tick()
	check(sim.villagers.all(func(who: Villager) -> bool: return walkers.is_open(who.cell()) or walkers.is_in_yard(who)), "nobody is left inside something")
	for i in 100:
		sim.tick()
	check(not sim.villagers.any(func(who: Villager) -> bool: return who.task == Villager.Task.SELL or who.employer == market.id), "no market, no sellers")


## เมืองใหม่ (T164): 1 ทอง ศาลากลางกลางเมือง ห้าคน สองคนรู้ความถนัดแล้วคนละหนึ่งงาน
func test_a_new_town_starts_with_a_hall_and_five_people() -> void:
	for map_seed in 4:
		var sim := Simulation.new(Vector2i(96, 96), map_seed + 1, true, true)
		sim.go_simple()
		sim.simple.clear_old_things()
		sim.simple.start_town()
		var hall := sim.town.meeting_hall()
		check(hall != null and hall.is_open() and hall.middle().distance_to(sim.world.heart) < 30.0, "a hall near the heart of map %d" % map_seed)
		if hall == null:
			continue
		check(sim.trade.coins == EconomyConfig.START_COPPER and sim.town.stock.amount(Goods.Kind.WOOD) == 0 and sim.town.stock.amount(Goods.Kind.STONE) == 0, "one gold and empty stores")
		var known := sim.villagers.map(func(who: Villager) -> int: return Knacks.ROLLED.filter(func(work: Knacks.Work) -> bool: return Knacks.is_known(who, work)).size())
		check(known == [1, 1, 0, 0, 0], "two with one known knack: %s" % [known])
		check(sim.villagers.all(func(who: Villager) -> bool: return who.wallet_copper == 0 and sim.simple.strollers.is_open(who.cell()) and who.position.distance_to(hall.middle()) < 16.0), "by the hall, with empty purses")
		for i in 400:
			sim.tick()
		check(sim.villagers.size() == EconomyConfig.START_PEOPLE and sim.trade.coins == EconomyConfig.START_COPPER, "nobody else comes by themselves, and no rent from the hall")
		check(sim.town.plots_in(hall.footprint()).is_empty() and sim.build(BuildingTypes.MEETING_HALL, hall.origin + Vector2i(8, 8)) == null, "one hall, and it cannot be taken away")


## จ้างด่วน (T166): ทางที่รอตัดต้นไม้ กดป้ายแล้วคนว่างไปทันที ทำได้แม้คลังเต็ม ค่าจ้างเข้ากระเป๋าคนทำ รื้อทางแล้วได้เงินคืน
func test_idle_people_rush_to_urgent_work() -> void:
	var sim := _working_town()
	var town := sim.town
	town.stock.set_amounts({})
	sim.simple.start_town()
	sim.trade.coins = 100
	var works := sim.simple.works
	var urgent := works.urgent
	var crew := works.crew
	check(sim.move_plot(town.meeting_hall(), Vector2i(20, 24)), "the hall stands by the wood")
	for who in sim.villagers:
		who.position = Vector2(22, 32)
		who.path.clear()
	check(town.place_road(Town.cells_in(Rect2i(10, 31, 7, 1))) and town.waiting_roads().size() == 4, "a path into the wood")
	for i in 300:
		sim.tick()
	check(town.waiting_roads().size() == 4 and not sim.villagers.any(PlotCrew.is_busy), "nobody cuts it unasked")
	var cells: Array[Vector2i] = []
	cells.assign(town.waiting_roads().keys())
	var refused: Array[int] = []
	urgent.refused.connect(func(lacking: int) -> void: refused.append(lacking))
	sim.trade.coins = 3
	check(not urgent.hire(cells) and refused == [17] and urgent.cells.is_empty() and sim.trade.coins == 3, "not without the money")
	sim.trade.coins = 100
	# คลังเต็มก็ยังต้องเปิดทางได้
	town.stock.set_amounts({Goods.Kind.WOOD: 100})
	var done: Array[bool] = []
	urgent.finished.connect(func() -> void: done.append(true))
	check(urgent.cost_of(cells) == 20 and urgent.hire(cells) and sim.trade.coins == 80 and not urgent.hire(cells), "paid once, up front")
	check(crew.rushing_to(cells) == 1 and sim.villagers.any(func(who: Villager) -> bool: return crew.doing(who).begins_with("งานด่วน") and crew.pace_of(who) > PlotCrew.PACE), "someone sets off at once, in a hurry")
	var again := _reopened(sim)
	check(again.simple.works.urgent.cells == urgent.cells, "kept with the town")
	var ticks := 0
	while not town.waiting_roads().is_empty() and ticks < 900:
		sim.tick()
		ticks += 1
	var purses := func() -> int: return sim.villagers.reduce(func(sum: int, who: Villager) -> int: return sum + who.wallet_copper, 0)
	check(ticks < 600 and town.has_road(Vector2i(10, 31)), "the path opens soon: %d ticks" % ticks)
	check(purses.call() == 20 and sim.trade.coins == 80 and done == [true] and urgent.cells.is_empty(), "the wage is in their purses")
	for i in 20:
		sim.tick()
	check(sim.villagers.all(func(who: Villager) -> bool: return who.carried == 0) and town.stock.amount(Goods.Kind.WOOD) == 100 and works.cheques.batches.is_empty(), "nobody ordered it: the wood stays behind and nobody is stuck with it")
	# มีที่ว่าง ไม้ที่ตัดได้ยังขนกลับ และคนที่มีงานอยู่ไปต่อเมื่อเสร็จรอบ
	town.stock.set_amounts({})
	check(works.orders.issue(ResourceRegistry.WOOD, 90) != null, "wood is ordered")
	sim.mark_zone(Rect2i(11, 22, 3, 5), Goods.Kind.WOOD)
	for i in 80:
		sim.tick()
	check(town.place_road(Town.cells_in(Rect2i(12, 34, 5, 1))), "another path")
	var more: Array[Vector2i] = []
	more.assign(town.waiting_roads().keys())
	check(sim.villagers.all(PlotCrew.is_busy) and urgent.hire(more), "hired while all are busy")
	ticks = 0
	while not town.waiting_roads().is_empty() and ticks < 900:
		sim.tick()
		ticks += 1
	check(ticks < 700 and purses.call() == 20 + more.size() * EconomyConfig.URGENT_WAGE, "the first to finish goes: %d ticks" % ticks)
	sim.zones.clear(Rect2i(Vector2i.ZERO, sim.world.size))
	for i in 300:
		sim.tick()
	check(town.stock.amount(Goods.Kind.WOOD) > 10 and sim.villagers.all(func(who: Villager) -> bool: return who.carried == 0), "what they cut is brought home")
	# รื้อทางที่จ้างไว้
	check(town.place_road(Town.cells_in(Rect2i(10, 37, 6, 1))), "one more")
	more.assign(town.waiting_roads().keys())
	var before := sim.trade.coins
	check(urgent.hire(more) and sim.trade.coins < before, "hired")
	town.clear_old_things()
	sim.tick()
	sim.tick()
	sim.tick()
	check(urgent.cells.is_empty() and sim.trade.coins == before, "no longer needed: the money comes back")
	for i in 200:
		sim.tick()
	check(not sim.villagers.any(PlotCrew.is_busy), "and they stop")


## วงจรทั้งหมด (T164): ลากพื้นที่ คนไปเก็บ ขนเข้าศาลากลาง รอจ่าย รู้ความถนัด เต็มแล้วหยุด หมดแล้วว่าง
func test_people_gather_in_the_zones_drawn_for_them() -> void:
	var sim := _working_town()
	var town := sim.town
	town.stock.set_amounts({})
	sim.simple.start_town()
	sim.trade.coins = EconomyConfig.START_COPPER
	var hall := town.meeting_hall()
	check(sim.move_plot(hall, Vector2i(24, 24)), "the hall can be moved")
	for who in sim.villagers:
		who.position = Vector2(28, 32)
		who.path.clear()
	var works := sim.simple.works
	var orders := works.orders
	var wood := func() -> int: return town.stock.amount(Goods.Kind.WOOD)
	var crew := works.crew
	for i in 100:
		sim.tick()
	check(not sim.villagers.any(PlotCrew.is_busy), "nothing to do before a zone is drawn")
	var found: Array[String] = []
	crew.discovered.connect(func(who: Villager, work: Knacks.Work) -> void: found.append(Knacks.news(who, work)))
	var trees := Rect2i(11, 22, 3, 8)
	check(sim.mark_zone(trees, Goods.Kind.WOOD) == 24 and crew.has_zone(Goods.Kind.WOOD) and not crew.has_zone(Goods.Kind.STONE), "a zone of trees")
	for i in 100:
		sim.tick()
	check(not sim.villagers.any(PlotCrew.is_busy) and crew.idle_text(Goods.Kind.WOOD).contains("ใบสั่งซื้อ"), "and nobody goes before something is ordered")
	check(orders.issue(ResourceRegistry.WOOD, 60) != null, "sixty wood")
	var most := 0
	var outside := 0
	var ticks := 0
	while not orders.active().is_empty() and ticks < 9000:
		sim.tick()
		ticks += 1
		most = maxi(most, wood.call())
		for who in sim.villagers:
			outside += int(who.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and not trees.has_point(who.work_cell))
	check(most == 60 and outside == 0, "only there, as much as was ordered and no more: %d in %d ticks" % [most, ticks])
	check(found.size() >= 1 and sim.villagers.all(func(who: Villager) -> bool: return Knacks.is_known(who, Knacks.Work.LOGGING) == (Knacks.trips_of(who, Knacks.Work.LOGGING) >= 3 or sim.villagers.find(who) < 2 and Knacks.is_known(who, Knacks.Work.LOGGING))), "their knacks come out: %s" % [found])
	for i in 300:
		sim.tick()
	check(wood.call() == 60 and not sim.villagers.any(PlotCrew.is_busy) and sim.villagers.all(func(who: Villager) -> bool: return who.carried == 0), "done, and everyone rests")
	# หินสั่งแยกใบ
	check(sim.mark_zone(Rect2i(49, 22, 3, 8), Goods.Kind.STONE) > 0, "a zone of stone")
	check(orders.issue(ResourceRegistry.STONE, 50) != null, "and an order for it")
	for i in 900:
		sim.tick()
	check(town.stock.amount(Goods.Kind.STONE) > 0 and wood.call() == 60, "stone is counted on its own: %d" % town.stock.amount(Goods.Kind.STONE))
	# เลิกพื้นที่กลางคัน
	sim.zones.clear(Rect2i(Vector2i.ZERO, sim.world.size))
	for i in 300:
		sim.tick()
	check(not sim.villagers.any(PlotCrew.is_busy), "called off, they stop")
	for order in orders.active():
		orders.cancel(order)
	# จ่ายเช็ค ใช้ไม้ แล้วเก็บต่อจนหมดพื้นที่
	sim.trade.coins = 5000
	var purses := func() -> int: return sim.villagers.reduce(func(sum: int, who: Villager) -> int: return sum + who.wallet_copper, 0)
	var cost := works.cheques.total_unpaid()
	check(cost > 200 and works.cheques.pay_all() and sim.trade.coins == 5000 - cost and purses.call() == cost, "every copper goes into someone's purse")
	town.stock.set_amounts({})
	check(orders.issue(ResourceRegistry.WOOD, 100) != null, "more wood")
	var few := Rect2i(13, 34, 1, 2)
	check(sim.mark_zone(few, Goods.Kind.WOOD) == 2, "two trees")
	for i in 1500:
		sim.tick()
	check(sim.zones.cells().is_empty() and wood.call() == 40 and not sim.villagers.any(PlotCrew.is_busy), "all gone, and everyone is free again: %d" % wood.call())


## ย้ายแปลง: กำลังสร้างหรือเสร็จแล้วก็ย้ายได้ ฟรี งานและคนอยู่ครบ ที่ใหม่ซ้อนที่เดิมได้ ทับของอื่นไม่ได้ และอยู่ในเซฟ
func test_plots_can_be_moved() -> void:
	var sim := _working_town()
	var town := sim.town
	town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
	sim.trade.coins = 1000
	town.place_road(Town.cells_in(Rect2i(20, 30, 20, 1)))
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(22, 27))
	var camp := sim.build(BuildingTypes.LUMBER_CAMP, Vector2i(26, 26))
	for i in 50:
		sim.tick()
	var have := [town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins]
	var left := home.labor_left
	var look := home.variant
	check(not home.is_done() and left < home.labor_total(), "half built")
	check(not sim.move_plot(home, Vector2i(25, 27)), "not onto the camp")
	check(not sim.move_plot(home, Vector2i(22, 29)), "not onto the path")
	check(not sim.move_plot(home, home.origin), "nowhere is no move")
	check(home.origin == Vector2i(22, 27) and town.building_at(Vector2i(23, 28)) == home, "and it stays where it was")
	# ใต้ทาง หันกลับมาหาทางเอง
	check(sim.move_plot(home, Vector2i(32, 31)) and home.facing == 2 and town.building_at(Vector2i(33, 32)) == home and town.building_at(Vector2i(23, 28)) == null, "over to the other side, facing the path")
	check(home.labor_left == left and home.variant == look and not home.is_done() and town.sites().has(home), "the work done so far comes along")
	check([town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins] == have, "for free")
	check(sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(22, 28)) != null, "the old place is free")
	for site: Building in town.sites().duplicate():
		town.finish(site)
	for i in 100:
		sim.tick()
	var family := sim.villagers.filter(func(who: Villager) -> bool: return who.home == home.id)
	var workers := sim.simple.works.crew.workers_of(camp)
	check(family.size() == 4 and workers.size() == 2, "people live there and work at the camp")
	# ทีละช่อง ซ้อนที่เดิม แล้วไกลสุดแผนที่
	check(sim.move_plot(home, Vector2i(33, 31), 1) and home.facing == 1, "one step, overlapping itself, turned by hand")
	check(sim.move_plot(home, Vector2i(44, 50)), "far away")
	for i in 5:
		sim.tick()
	check(sim.villagers.size() == 4 and family.all(func(who: Villager) -> bool: return PlotCrew.is_busy(who) or who.position.distance_to(home.middle()) < 14.0), "the family goes with the house")
	check(sim.move_plot(camp, Vector2i(10, 20)) and camp.awaits_ground and not camp.is_open() and sim.world.terrain_at(Vector2i(11, 21)) == WorldMap.Terrain.FOREST, "a camp moved into the wood waits for the trees to be cut")
	check(town.check_improve(camp) == Town.ImproveError.BUSY, "no upgrade meanwhile")
	for i in 1500:
		if not camp.awaits_ground:
			break
		sim.tick()
	for i in 30:
		sim.tick()
	check(camp.is_open() and sim.simple.works.crew.workers_of(camp).size() == 2, "then it is in use again, with workers")
	check(town.improve(camp) and sim.move_plot(camp, Vector2i(16, 20)) and camp.is_rising and camp.tier == 0, "even while it grows")
	var again := _reopened(sim)
	check(again.town.building_at(Vector2i(45, 51)).id == home.id and again.town.building_at(Vector2i(17, 21)).is_rising, "and it is saved")
	var was_open := true
	for i in 600:
		sim.tick()
		was_open = was_open and sim.villagers.all(func(who: Villager) -> bool: return sim.simple.strollers.is_open(who.cell()) or sim.simple.strollers.is_in_yard(who))
	check(camp.tier == 1 and was_open, "life goes on")


## บ้านเลเวล 2 (T160): แต่ละแบบมีโมเดลและการ์ดของตัวเอง จ่ายแล้วรอ คนอยู่ต่อระหว่างนั้น เสร็จแล้วอยู่ได้หกคน ย้ายและเซฟได้ ทางเข้าถึงประตู
func test_homes_grow_to_level_two() -> void:
	var sim := _working_town()
	var town := sim.town
	town.stock.set_amounts({Goods.Kind.WOOD: 200, Goods.Kind.STONE: 200})
	sim.trade.coins = 1000
	town.place_road(Town.cells_in(Rect2i(16, 30, 30, 1)))
	var homes: Array[Building] = []
	for i in 4:
		homes.append(sim.build(BuildingTypes.HOMESTEAD, Vector2i(18 + i * 4, 27)))
		homes[i].variant = i
		town.finish(homes[i])
	for i in 200:
		sim.tick()
	check(sim.villagers.size() == 16 and Housing.places_of(homes[0]) == 4, "four people in each")
	var build := BuildController.new()
	build.sim = sim
	var panel := PlotPanel.new()
	panel.setup(sim, build)
	var files: Dictionary[String, bool] = {}
	for home in homes:
		var plain := HomesteadModel.file_of(home)
		var held := [town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins]
		panel.open(home)
		check(panel._go.visible and not panel._go.disabled and panel._note.text.contains("6"), "it says what comes next: %s" % panel._note.text)
		check(panel._pictures[0].texture != null and panel._pictures[1].texture != null and panel._pictures[0].texture != panel._pictures[1].texture, "pictures of this very house")
		panel._go.pressed.emit()
		check([town.stock.amount(Goods.Kind.WOOD), town.stock.amount(Goods.Kind.STONE), sim.trade.coins] == [held[0] - 25, held[1] - 20, held[2] - 60], "paid at once")
		check(home.is_rising and home.tier == 0 and HomesteadModel.file_of(home) == plain and Housing.places_of(home) == 4 and panel._state.text.contains("อยู่ได้ 6"), "the old house stands in its scaffold: %s" % panel._state.text)
	for i in 30:
		sim.tick()
	check(sim.villagers.size() == 16 and sim.simple.strollers.places() == 16, "everyone stays while it is built")
	check(sim.move_plot(homes[1], Vector2i(22, 31)) and homes[1].is_rising, "it can be moved meanwhile")
	for i in 800:
		sim.tick()
	check(homes.all(func(home: Building) -> bool: return home.tier == 1 and home.is_done()) and sim.villagers.size() == 24, "six people in each: %d" % sim.villagers.size())
	for home in homes:
		var file := HomesteadModel.file_of(home)
		files[file] = true
		var names := HomesteadModel.parts_of(file).map(func(part: HomesteadModel.Part) -> String: return part.name)
		check(not names.any(func(name: String) -> bool: return name.begins_with("fence")), "no fence around %s" % file)
		check("smoke" in names and ("fire" in names) == (file == "house3_lv2"), "smoke and fire in %s" % file)
		check(HomesteadModel.trees_of(home).size() == (0 if file in ["house2_lv2", "house4_lv2"] else 1), "its fruit tree in %s" % file)
		check(not Entrances.way_in(town, home).is_empty(), "a path to its gate")
		check(town.check_improve(home) == Town.ImproveError.FINISHED, "that is the last one")
	check(files.size() == 4, "a house of its own for each of the four")
	panel.open(homes[0])
	check(not panel._go.visible and panel._state.text == "คนในบ้าน 6/6" and panel._people.get_child_count() == 6, "all six are listed")
	var again := _reopened(sim)
	check(again.town.building_at(Vector2i(19, 28)).tier == 1 and again.villagers.size() == 24, "and it is saved")
	panel.free()
	build.free()


## คลิกบ้านเห็นว่าใครอยู่ กดย้าย ตัวแบบตามเมาส์ วางแล้วเรียกกลับ เลิกกลางคันไม่เปลี่ยนอะไร
func test_the_card_of_a_home_lists_people_and_moves_it() -> void:
	var sim := _working_town()
	var town := sim.town
	town.place_road(Town.cells_in(Rect2i(20, 30, 20, 1)))
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(22, 27))
	var build := BuildController.new()
	build.sim = sim
	var panel := PlotPanel.new()
	panel.setup(sim, build)
	for type: StringName in BuildingTypes.PLOTS:
		check(type == BuildingTypes.HOMESTEAD or PlotPanel.PICTURES.has(type), "a card for %s" % type)
	panel.open(home)
	check(panel.visible and panel._bar.visible and not panel._people.visible and panel._state.text.contains("ย้ายเข้ามา"), "a site says who will come: %s" % panel._state.text)
	town.finish(home)
	for i in 100:
		sim.tick()
	panel._process(0.1)
	check(panel._people.get_child_count() == 4 and panel._state.text == "คนในบ้าน 4/4", "everyone at home is listed")
	check(range(4).all(func(i: int) -> bool: return panel._people.get_child(i).get_child(1).text == panel.people()[i].name and panel._people.get_child(i).get_child(2).text != ""), "by name, and what they do")
	var asked: Array[Building] = []
	panel.move_requested.connect(func(plot: Building) -> void: asked.append(plot))
	(panel.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text.begins_with("ย้าย"))[0] as Button).pressed.emit()
	check(asked.size() == 1 and asked[0] == home, "the button asks to move it")
	var done: Array[bool] = []
	build.start_move_plot(home, func(is_moved: bool) -> void: done.append(is_moved))
	panel._process(0.1)
	check(build.is_moving() and build.moving == home and not panel.visible, "the card folds away")
	build._hover = Vector2i(23, 28)
	check(build.can_place() and build.planned_building().origin == home.origin and not build.is_on_last() and build._plot_marks().is_empty(), "its own place is no obstacle")
	build._hover = Vector2i(23, 30)
	check(not build.can_place() and build.problem_text() != "", "the path is")
	build.select_tool(BuildController.Tool.NONE)
	check(build.moving == null and done.is_empty() and home.origin == Vector2i(22, 27), "put down again, nothing happens")
	build.start_move_plot(home, func(is_moved: bool) -> void: done.append(is_moved))
	build._hover = Vector2i(33, 32)
	check(build.hint_text().begins_with("ย้ายบ้าน") and build.planned_building().variant == home.variant, "the same house follows the mouse")
	build._press()
	check(done.size() == 1 and done[0] and home.origin == Vector2i(32, 31) and build.tool == BuildController.Tool.NONE, "one click puts it there")
	panel.free()
	build.free()


## รื้อ: คลิกช่องไหนของแปลงก็หายทั้งแปลง ลากคลุมได้ทั้งทาง บ้าน บ่อน้ำ และทางที่รอตัดต้นไม้ ที่ว่างวางใหม่ได้
func test_homes_wells_and_paths_can_be_taken_away() -> void:
	SimpleTown.has_works = false
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var town := sim.town
	for cell in Town.cells_in(Rect2i(20, 20, 24, 24)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.world.set_terrain(Vector2i(33, 27), WorldMap.Terrain.FOREST)
	var home := sim.build(BuildingTypes.HOMESTEAD, Vector2i(24, 24))
	var other := sim.build(BuildingTypes.HOMESTEAD, Vector2i(28, 24))
	var well := sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(32, 24))
	check(town.place_road(Town.cells_in(Rect2i(24, 27, 10, 1))) and town.waiting_roads().size() == 1, "a path in front, one cell waits at a tree")
	var held := town.stock.to_data()
	var build := BuildController.new()
	var mouse := [Vector2i(26, 26)]
	build.sim = sim
	build.pick = func() -> Vector2i: return mouse[0]
	var drag := func(a: Vector2i, b: Vector2i) -> void:
		mouse[0] = a
		build._process(0.1)
		build._press()
		mouse[0] = b
		build._process(0.1)
	build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.HOMESTEAD)
	check(build.can_toggle_demolish(), "within reach while placing homes")
	build.toggle_demolish()
	drag.call(Vector2i(26, 26), Vector2i(26, 26))
	check(build.doomed_plots() == [home] and build.hint_text() == "รื้อบ้าน 1 หลัง", "the whole plot is shown: %s" % build.hint_text())
	check(build.marks().any(func(mark: Dictionary) -> bool: return mark.rect == home.footprint() and mark.filled), "in red on the ground")
	check(town.buildings.size() == 3, "nothing goes before the button is let go")
	build._release()
	check(town.buildings.size() == 2 and town.building_at(Vector2i(24, 24)) == null and town.has_road(Vector2i(24, 27)), "one click takes that home alone")
	check(build.doomed_plots().is_empty(), "nothing more under the mouse")
	build.toggle_demolish()
	check(build.tool == BuildController.Tool.BUILDING and build.building_type == BuildingTypes.HOMESTEAD, "back to placing homes")
	check(sim.build(BuildingTypes.VILLAGE_WELL, Vector2i(24, 24)) != null, "the land is free again")
	build.toggle_demolish()
	drag.call(Vector2i(30, 25), Vector2i(33, 27))
	check(build.doomed_plots() == [other, well] and build.hint_text() == "รื้อบ้าน 1 หลัง บ่อน้ำ 1 บ่อ ทาง 4 ช่อง", "all kinds at once: %s" % build.hint_text())
	build.select_tool(BuildController.Tool.NONE)
	build._release()
	check(town.buildings.size() == 3, "a dropped tool takes nothing")
	build.toggle_demolish()
	check(not build.can_toggle_demolish(), "nothing to go back to")
	drag.call(Vector2i(30, 25), Vector2i(33, 27))
	build._release()
	check(town.buildings.size() == 1 and town.waiting_roads().is_empty() and town.road_cells().size() == 6, "homes, well, path and the waiting path are gone")
	check(town.stock.to_data() == held and sim.world.terrain_at(Vector2i(33, 27)) == WorldMap.Terrain.FOREST, "nothing is paid back and the tree stays")
	var again := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	again.go_simple()
	check(again.town.buildings.size() == 1 and again.town.road_cells().size() == 6, "still gone after loading")
	build.free()
	SimpleTown.has_works = true


## ภาพตอนรื้อ: เมืองบอกว่ามีอะไรหายไป ทางดินแคบลงทีละนิด ทางหินจางลง แล้วไม่เหลือค้าง (T139)
func test_what_is_taken_away_fades_out() -> void:
	var town := _grass_town()
	town.is_simple = true
	var dirt := Town.cells_in(Rect2i(30, 30, 4, 1))
	var stone := Town.cells_in(Rect2i(30, 34, 4, 1))
	town.place_road(dirt, Streets.Way.PATH)
	town.place_road(stone, Streets.Way.COBBLE)
	var home := town.place_plot(BuildingTypes.HOMESTEAD, Vector2i(30, 31))
	var news := []
	town.taken_away.connect(func(roads: Dictionary[Vector2i, int], plots: Array[Building]) -> void: news.append([roads, plots]))
	var widths := func() -> Dictionary[Vector2i, Vector2]:
		var found: Dictionary[Vector2i, Vector2] = {}
		for cell in town.road_cells():
			found[cell] = GroundView.WAYS[town.way_of(cell)]
		return found
	var streets := func() -> Dictionary[Vector2i, bool]:
		var found: Dictionary[Vector2i, bool] = {}
		for cell in town.road_cells():
			if StreetPaint.is_street(town.way_of(cell)):
				found[cell] = true
		return found
	var none: Dictionary[Vector2i, bool] = {}
	var paint := RoadPaint.new(town.world.size, 2)
	var blocks := StreetPaint.new(town.world.size, 2)
	var redraw := func() -> void:
		paint.refresh(widths.call(), town.road_shape(), [] as Array[RoadLine], town.is_water)
		blocks.refresh(streets.call(), town.road_shape(), none)
	redraw.call()
	var middle := Vector2i(31 + 2, 30 + 2)
	var dot := middle * RoadPaint.DOTS + Vector2i.ONE * 2
	var block := Vector2i(31 + 2, 34 + 2)
	var wide := paint._image().get_pixelv(dot).r
	check(wide > 0.5 and blocks._shown().get_pixelv(block).g > 0.0, "both paths are drawn")
	check(town.take_away(Rect2i(30, 30, 4, 5)) and news.size() == 1 and news[0][0].size() == 8 and news[0][1] == [home], "the town tells what went")
	check(news[0][0][dirt[0]] == Streets.Way.PATH and news[0][0][stone[0]] == Streets.Way.COBBLE, "and of what kind")
	paint.lets_go = true
	blocks.let_go(news[0][0].keys())
	redraw.call()
	check(is_equal_approx(paint._image().get_pixelv(dot).r, wide), "still there at first")
	check(paint.step(0.5) and blocks.step(0.5), "going")
	var half := paint._image().get_pixelv(dot).r
	var pale := blocks._shown().get_pixelv(block)
	check(half > 0.0 and half < wide * 0.6, "the dirt path is narrower")
	check(pale.g > 0.0 and pale.b8 > 100 and pale.b8 < 150, "the stone path is paler")
	# วางใหม่ระหว่างที่ของเดิมยังจางไม่หมด ของใหม่เต็มทันที
	town.place_road([stone[1]] as Array[Vector2i], Streets.Way.COBBLE)
	redraw.call()
	check(blocks._shown().get_pixelv(block).b8 == 0, "a new path over it is solid at once")
	paint.step(0.6)
	blocks.step(0.6)
	check(paint._image().get_pixelv(dot).r == 0.0 and blocks._shown().get_pixelv(Vector2i(34, 36)).g == 0.0, "then gone")
	check(not paint.step(0.1) and not blocks.step(0.1), "and nothing is left to do")


## ภาพของแปลง: ทุกชิ้นอยู่ในที่ของตัวเอง ต้นไม้ในแปลงหมุนตามแปลง และพื้นเป็นดินของตัวเองทั้งแปลง (T137, T142)
func test_homestead_models_stay_on_their_plot() -> void:
	var town := _grass_town()
	var old_relief := Grid3D.relief
	Grid3D.relief = null
	for type: StringName in BuildingTypes.PLOTS:
		check(HomesteadModel.FILES[type].size() == (BuildingTypes.HOMESTEAD_VARIANTS if type == BuildingTypes.HOMESTEAD else 1), "a model for every kind of %s" % type)
		# ต่อจากแบบปกติ: เลเวล 2 ทุกแบบ
		var kinds := HomesteadModel.FILES[type].size()
		var better: int = HomesteadModel.BETTER[type].size() if HomesteadModel.BETTER.has(type) else 0
		check(better == (kinds if BuildingTypes.PLOT_TIERS.has(type) else 0), "and for every kind at level two")
		for variant in kinds + better:
			for facing in 4:
				var plot := town.plan_building(type, Vector2i(30, 30), facing)
				plot.variant = variant
				if variant >= kinds:
					plot.variant = variant - kinds
					plot.tier = 1
				var box := Rect2(plot.footprint())
				box.position -= Vector2(0.5, 0.5)
				var model := BuildingModels.create(plot)
				model.rotation.y = plot.yaw()
				HomesteadModel.settle(model, Grid3D.to_world(plot.middle()))
				for mesh: MeshInstance3D in BuildingModels.meshes(model):
					if mesh.mesh is QuadMesh:
						# เปลวไฟลอยเหนือฟืน
						continue
					var held := Transform3D(model.basis, Vector3.ZERO) * (mesh.transform * mesh.get_aabb())
					check(absf(mesh.position.y - (mesh.get_meta(&"rests_at", 0.0) as float)) < 0.1 and held.position.y < 0.05 and held.position.y > -1.0, "%s %d stands on the ground" % [type, variant])
					check(maxf(held.end.x, -held.position.x) < plot.size + 0.3 and maxf(held.end.z, -held.position.z) < plot.size + 0.3, "%s %d stays on its plot: %s" % [type, variant, held])
				model.free()
				for tree in HomesteadModel.trees_of(plot):
					check(type == BuildingTypes.HOMESTEAD and box.has_point(tree[1]) and HomesteadModel.TREE_TINTS.has(tree[0]), "its trees too")
				check(HomesteadModel.dirt_of(plot) >= 0.8, "%s has a floor of its own" % type)
	Grid3D.relief = old_relief


## เมนูของเกมตอนนี้มีแต่ทางดิน เปิดสวิตช์แล้วทางไม้กับทางหินกลับมา
func test_only_dirt_paths_are_on_the_menu() -> void:
	var build := BuildController.new()
	build.sim = Simulation.new(Vector2i(40, 40), 3, true, true)
	var bar := BuildBar.new()
	bar._controller = build
	check(bar.roads() == [0, 1, 2], "the full game keeps all three")
	build.sim.go_simple()
	check(not SimpleTown.has_boards and not SimpleTown.has_stones and bar.roads().map(func(i: int) -> int: return BuildController.ROADS[i][1]) == [Streets.Way.PATH], "only dirt here")
	check(BuildBar.simple_groups().map(func(group: Array) -> Array: return group[2]) == [[BuildController.Tool.DEMOLISH], [BuildingTypes.HOMESTEAD, BuildingTypes.VILLAGE_WELL, BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD, BuildingTypes.WAREHOUSE, BuildingTypes.MARKET_SQUARE, BuildingTypes.ORE_MINE, BuildController.Tool.DEMOLISH]] + ([BuildBar.GATHER_GROUP[2]] if SimpleTown.has_works else []), "then the new homes, the well, the workplaces, the market, the mine and taking away, the ground to gather from, and no old homes or hall")
	for picture: String in ["tile_homestead", "card_homestead", "card_village_well", "card_lumber_camp", "card_stone_yard", "card_lumber_camp_2", "card_stone_yard_2", "card_warehouse", "card_market_square", "card_meeting_hall", "card_ore_mine", "card_homestead_a", "card_homestead_b", "card_homestead_c", "card_house1_lv2", "card_house2_lv2", "card_house3_lv2", "card_house4_lv2"]:
		check(ResourceLoader.exists("res://assets/ui/pictures/%s.png" % picture), "a picture for %s" % picture)
	SimpleTown.has_boards = true
	SimpleTown.has_stones = true
	check(bar.roads() == [0, 1, 2], "boards and stones are only switched off")
	SimpleTown.has_boards = false
	SimpleTown.has_stones = false
	bar.free()
	build.free()


## สมุดก่อสร้างแบบการ์ดใหญ่: ป้าย ชื่อ ราคาเป็นเม็ด ของไม่พอเป็นเลขแดง และทั้งหน้าไม่ล้นจอ 1280x720
func test_the_book_shows_big_cards() -> void:
	var old_works := SimpleTown.has_works
	SimpleTown.has_works = true
	var build := BuildController.new()
	build.sim = Simulation.new(Vector2i(40, 40), 3, true, true)
	build.sim.go_simple()
	var stock := build.sim.town.stock
	stock.take_out({Goods.Kind.WOOD: stock.amount(Goods.Kind.WOOD), Goods.Kind.STONE: stock.amount(Goods.Kind.STONE)} as Dictionary[int, int])
	stock.add(Goods.Kind.WOOD, 30)
	build.sim.trade.coins = 60
	var bar := BuildBar.new()
	bar.setup(build)
	check(bar._last == 2 and bar._members[2].size() == 3 and bar._members[2].all(func(card: BuildBar.Card) -> bool: return card.name_label.text == BuildBar.ZONE_NAMES[card.tool] and card.line.text.length() <= 35), "opens at the ground to gather from")
	bar.show_group(1)
	# ศาลากลางมีมาให้แล้ว จึงไม่อยู่ในสมุด
	check(bar._members[1].size() == BuildingTypes.PLOTS.size() and bar._members[1].all(func(item: BuildBar.Item) -> bool: return item is BuildBar.Card), "a big card for every plot and one for taking away")
	for card: BuildBar.Card in bar._members[1]:
		check(card.tag.text != "" and card.name_label.text != "" and card.line.text != "", "%s says what it is" % card.name_label.text)
		check(card.get_child(0).get_combined_minimum_size().y <= BuildBar.CARD.y - 12.0, "%s fits its card" % card.name_label.text)
		var price := build.sim.town.works.price_of(card.type) if card.type else null
		check(card.price.get_child_count() == (price.goods.size() + int(price.coins > 0) if price else 0), "%s has its price" % card.name_label.text)
		# บ้านหลังแรกฟรีเมื่อของไม่พอ จึงไม่มีราคา
		if price and price.coins > 0:
			var numbers: Array = card.price.get_children().map(func(chip: Node) -> Label: return chip.get_child(0).get_child(1))
			var coins: Array = card.price.get_child(0).find_children("*", "Label", true, false).map(func(label: Label) -> String: return label.text)
			check(coins == Currency.split(price.coins).values().filter(func(part: int) -> bool: return part > 0).map(func(part: int) -> String: return str(part)) and (numbers[0].get_theme_color(&"font_color") == Kit.BAD) == (price.coins > 60), "%s: coins" % card.type)
			for i in price.goods.size():
				var kind: int = price.goods.keys()[i]
				check(numbers[i + 1].text == str(price.goods[kind]) and (numbers[i + 1].get_theme_color(&"font_color") == Kit.BAD) == (stock.amount(kind) < price.goods[kind]), "%s: goods" % card.type)
	check(bar.get_combined_minimum_size().y <= 720.0 - 60.0, "the book leaves the purse in sight on a small screen: %s" % bar.get_combined_minimum_size())
	check(ResourceLoader.exists("res://assets/ui/pictures/card_take_down.png"), "the picture for taking down")
	bar.free()
	build.free()
	SimpleTown.has_works = old_works


## ทางดิน: ขอบหญ้านูนอยู่นอกเนื้อดินเท่านั้น ไม่กั้นทางแยก ลาน และที่ต่อกับทางแบบอื่น หญ้ากลางทางเว้นที่ให้สองคนสวนกัน
func test_a_dirt_path_lies_between_banks_of_turf() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 5)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.GRASS)
	sim.town.keeps_to_grid = true
	sim.town.stock.add(Goods.Kind.STONE, 90)
	var old_relief := Grid3D.relief
	Grid3D.relief = null
	var paving := PavingView.new()
	paving.setup(sim)
	# ทางยาวมีทางแยก ปลายหนึ่งชนทางหิน และลานสามคูณสาม
	sim.town.place_road(Town.cells_in(Rect2i(4, 6, 12, 1)))
	sim.town.place_road(Town.cells_in(Rect2i(9, 7, 1, 5)))
	sim.town.place_road(Town.cells_in(Rect2i(16, 6, 3, 1)), Streets.Way.COBBLE)
	sim.town.place_road(Town.cells_in(Rect2i(22, 20, 3, 3)))
	paving.refresh()
	var clumps := PackedVector3Array()
	var tops := PackedVector3Array()
	for patch in paving.get_children():
		for blades in patch.get_children():
			var buffer: PackedFloat32Array = blades.multimesh.buffer
			for i in range(0, buffer.size(), DirtTurf.STRIDE):
				clumps.append(Vector3(buffer[i + 3] / Grid3D.CELL, buffer[i + 7], buffer[i + 11] / Grid3D.CELL))
		for spot in ((patch as MeshInstance3D).mesh as ArrayMesh).get_faces():
			if spot.y > 0.06:
				tops.append(Vector3(spot.x / Grid3D.CELL, spot.y, spot.z / Grid3D.CELL))
	check(clumps.size() > 500 and tops.size() > 500, "turf along the path: %d clumps, %d corners" % [clumps.size(), tops.size()])
	var high_in := func(box: Rect2) -> int: return Array(tops).filter(func(spot: Vector3) -> bool: return box.has_point(Vector2(spot.x, spot.z))).size()
	check(high_in.call(Rect2(5, 6.38, 3, 0.4)) > 50 and high_in.call(Rect2(5, 5.22, 3, 0.4)) > 50, "a bank on both sides")
	check(high_in.call(Rect2(5, 6.16, 3, 0.10)) == 0 and high_in.call(Rect2(5, 5.74, 3, 0.10)) == 0, "a bare rut for each way")
	check(high_in.call(Rect2(8.75, 5.75, 0.5, 1.5)) == 0, "the fork is open")
	check(high_in.call(Rect2(15.0, 5.75, 0.9, 0.5)) == 0, "and so is the way on to the stones")
	check(high_in.call(Rect2(22, 20, 2, 2)) == 0, "a yard is bare all over")
	check(high_in.call(Rect2(21.2, 20, 0.5, 2)) > 20, "with turf round it")
	# ต่อทางยาวขึ้น หญ้าเดิมอยู่ที่เดิม
	var wave := DirtTurf._wave(Vector2(5, 6), 0.3, 1.0)
	check(wave == DirtTurf._wave(Vector2(5, 6), 0.3, 1.0) and absf(wave) <= 1.0, "the same place always looks the same")
	var before := paving._patches.size()
	paving.refresh()
	check(paving._patches.size() == before, "nothing is laid twice")
	paving.free()
	Grid3D.relief = old_relief


## ทางข้ามน้ำ: ไม่มีแนวไม้กั้นน้ำพาดสะพาน แผ่นไม้ไม่จมน้ำหรือจมดิน
func test_a_bridge_has_no_sea_wall_across_it() -> void:
	var old_relief := Grid3D.relief
	for is_simple: bool in [false, true]:
		var sim := Simulation.new(Vector2i(32, 32), 5, false)
		for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
			sim.world.set_terrain(cell, WorldMap.Terrain.WATER if cell.x in [14, 15] else WorldMap.Terrain.GRASS)
		var town := sim.town
		town.keeps_to_grid = true
		town.has_ramps = true
		town.is_simple = is_simple
		town.stock.add(Goods.Kind.WOOD, 90)
		town.stock.add(Goods.Kind.STONE, 90)
		check(town.place_road(Town.cells_in(Rect2i(8, 20, 14, 1))), "a path over the water")
		var shores := Shores.new(town)
		check(shores.walls.is_empty() == is_simple, "sea walls only in the full game")
		if not is_simple:
			continue
		Grid3D.relief = Relief.new(town, Soils.new(town), shores)
		Grid3D.relief.level_roads()
		var streets := StreetsView.new()
		streets.setup(sim)
		var count := 0
		for piece: StringName in [&"s_deck_0", &"s_deck_1", &"s_sill"]:
			for spot: Transform3D in streets._places.get(piece, []):
				count += 1
				check(spot.origin.y > -0.05, "%s is above the water: %.2f" % [piece, spot.origin.y])
		check(count == 4, "two boards and a sill at each end: %d" % count)
		for x: int in [13, 14, 15, 16]:
			for side: float in [-0.4, 0.0, 0.4]:
				check(Grid3D.height_at(Vector2(x, 20.0 + side)) < StreetsView.SINK, "no earth over the boards at %d: %.3f" % [x, Grid3D.height_at(Vector2(x, 20.0 + side))])
		streets.free()
	Grid3D.relief = old_relief


## สะพานกว้าง ก้อนหินหัวสะพานอยู่ริมนอกเท่านั้น ทุกทิศ
func test_no_stones_in_the_way_onto_a_wide_bridge() -> void:
	var old_relief := Grid3D.relief
	Grid3D.relief = null
	for is_across: bool in [true, false]:
		for wide: int in [1, 2, 3]:
			var sim := Simulation.new(Vector2i(32, 32), 5, false)
			for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
				sim.world.set_terrain(cell, WorldMap.Terrain.WATER if (cell.x if is_across else cell.y) in [14, 15] else WorldMap.Terrain.GRASS)
			sim.town.keeps_to_grid = true
			sim.town.is_simple = true
			check(sim.town.place_road(Town.cells_in(Rect2i(11, 20, 8, wide) if is_across else Rect2i(20, 11, wide, 8))), "a bridge %d wide" % wide)
			var streets := StreetsView.new()
			streets.setup(sim)
			var stones := 0
			for piece: StringName in [&"s_sill", &"s_sill_left", &"s_sill_right", &"s_sill_bare"]:
				var arrays := (StreetsView.mesh_of(piece) as ArrayMesh).surface_get_arrays(0)
				for spot: Transform3D in streets._places.get(piece, []):
					for i: int in arrays[Mesh.ARRAY_INDEX]:
						if int(arrays[Mesh.ARRAY_TEX_UV][i].x * 16.0) == Carpentry.Tone.STONE:
							stones += 1
							var at: Vector3 = spot * (arrays[Mesh.ARRAY_VERTEX][i] as Vector3) / Grid3D.CELL
							var side := at.z if is_across else at.x
							if side > 19.65 and side < 20.0 + wide - 0.65:
								check(false, "a stone in the way at %.2f, %d wide" % [side, wide])
								break
			check(stones > 0, "stones at the corners")
			streets.free()
	Grid3D.relief = old_relief


## ราวสองข้างต่อเนื่องตลอดสะพาน มุมชนกันพอดี ไม่ขวางทางที่มาต่อ ท่าเรือปลายตันไม่มีราว
func test_bridges_have_rails_to_hold() -> void:
	var water := func(cell: Vector2i) -> bool: return cell.x >= 10 and cell.x <= 16
	var runs_for := func(roads: Array[Vector2i]) -> Array[BridgeRails.Run]:
		var wet: Array[Vector2i] = roads.filter(water)
		return BridgeRails.runs_of(wet, roads.has, water, func(_cell: Vector2i) -> float: return 0.0)
	var straight := Town.cells_in(Rect2i(8, 5, 11, 1))
	var runs: Array[BridgeRails.Run] = runs_for.call(straight)
	check(runs.size() == 2 and runs.all(func(run: BridgeRails.Run) -> bool: return run.is_first and run.is_last and run.from.distance_to(run.to) > 7.4), "one long rail on each side, on to both banks")
	check(BridgeRails.is_crossing(straight.filter(water), straight.has, water), "it is a bridge")
	var pier := Town.cells_in(Rect2i(8, 5, 5, 1))
	check(not BridgeRails.is_crossing(pier.filter(water), pier.has, water), "a pier is not")
	# กว้างสองช่อง ไม่มีราวคั่นกลาง
	check((runs_for.call(Town.cells_in(Rect2i(8, 5, 11, 2))) as Array).size() == 2, "a wide bridge has nothing down the middle")
	# เลี้ยวกลางน้ำ ราวสองเส้นของแต่ละมุมเจอกัน
	var bent := Town.cells_in(Rect2i(8, 5, 6, 1))
	bent.append_array(Town.cells_in(Rect2i(13, 6, 1, 3)))
	bent.append_array(Town.cells_in(Rect2i(14, 8, 5, 1)))
	runs = runs_for.call(bent)
	check(runs.size() == 6, "six rails round two bends: %d" % runs.size())
	var tips: Array[Vector2] = []
	for run in runs:
		if not run.is_first:
			tips.append(run.from)
		if not run.is_last:
			tips.append(run.to)
	for i in tips.size():
		var near := range(tips.size()).filter(func(k: int) -> bool: return k != i and tips[k].distance_to(tips[i]) < 0.01)
		check(near.size() == 1, "the rails meet at %s" % tips[i])
	for cell in bent:
		for step in Town.NEIGHBORS:
			if (cell + step) in bent:
				var gate := Vector2(cell) + Vector2(step) * 0.5
				check(runs.all(func(run: BridgeRails.Run) -> bool: return Geometry2D.get_closest_point_to_segment(gate, run.from, run.to).distance_to(gate) > 0.4), "the way is open at %s" % gate)
	check(BridgeRails.build(runs) != null, "and it can be drawn")


## ทางชันเป็นบันได ขั้นเท่ากัน คนก้าวได้ ไม่มีดินโผล่ ทางราบไม่มีบันได
func test_steep_paths_become_stairs() -> void:
	var was_on := PathStairs.is_on
	check(not was_on, "no stairs in the game now, paths just slope")
	PathStairs.is_on = true
	var sim := Simulation.new(Vector2i(64, 64), 5, false)
	var town := sim.town
	var world := sim.world
	town.keeps_to_grid = true
	town.has_ramps = true
	town.is_simple = true
	var old_relief := Grid3D.relief
	Grid3D.relief = Relief.new(town, Soils.new(town))
	# แนวที่ขึ้นสูงสุด แล้วเลี้ยวที่ปลาย
	var path: Array[Vector2i] = []
	var most := 0.0
	for cell in Town.cells_in(Rect2i(8, 8, 40, 48)):
		var line: Array[Vector2i] = []
		for i in 9:
			line.append(cell + Vector2i(i, 0))
		line.append(cell + Vector2i(8, 1))
		line.append(cell + Vector2i(8, 2))
		if line.all(func(at: Vector2i) -> bool: return town.check_road(at) == Town.BuildError.OK and not town.can_clear(at) and not town.is_water(at)):
			var rise := absf(Grid3D.height_at(Vector2(cell)) - Grid3D.height_at(Vector2(cell + Vector2i(6, 0))))
			if rise > most:
				most = rise
				path = line
	check(most > 1.0 and town.place_road(path, Streets.Way.PATH), "a path up a hill of %.1f" % most)
	Grid3D.relief.level_roads()
	var paving := PavingView.new()
	paving.setup(sim)
	paving.refresh()
	var steps := 0
	for group: Array in paving._flights.values():
		for flight: PathStairs.Flight in group:
			for k in flight.tops.size():
				steps += 1
				var before := flight.tops[k - 1] if k else Grid3D.height_at(flight.points[0])
				check(flight.tops[k] - before > 0.06 and flight.tops[k] - before < 0.17, "a step one can climb: %.3f" % (flight.tops[k] - before))
				check((flight.starts[k + 1] - flight.starts[k]) * PathStairs.FINE * Grid3D.CELL > 0.15, "with room for a foot")
				var middle := flight.spot((flight.starts[k] + flight.starts[k + 1]) / 2.0)
				check(Grid3D.height_at(middle) <= flight.tops[k], "no earth above the step")
				check(is_equal_approx(Grid3D.stand(middle).y, flight.tops[k]), "people stand on it")
	check(steps >= 6, "stairs: %d steps" % steps)
	paving.clear()
	check(Grid3D.flights.is_empty(), "and nobody climbs stairs that are gone")
	# ทางราบ
	Grid3D.relief = null
	check(PathStairs.flights_of(PackedVector2Array([Vector2(4, 4), Vector2(14, 4)])).is_empty(), "a level path has none")
	PathStairs.is_on = was_on
	paving.free()
	Grid3D.relief = old_relief


## ทางหินเต็มช่อง: ช่องข้างๆ รู้ว่าต่อกัน ผืนกว้างเรียงแถวทางเดียวกัน หัวมุมโค้ง ริมน้ำไม่ก่อขอบท่า
func test_stone_streets_join_into_one() -> void:
	var sim := Simulation.new(Vector2i(32, 32), 5, false)
	var town := sim.town
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		sim.world.set_terrain(cell, WorldMap.Terrain.WATER if cell.y == 9 else WorldMap.Terrain.GRASS)
	town.keeps_to_grid = true
	town.is_simple = true
	# ถนนกว้างสองช่องเลียบน้ำ ทางแคบที่แยกลงมาแล้วเลี้ยว และทางดินที่มาต่อ
	check(town.place_road(Town.cells_in(Rect2i(5, 10, 10, 2)), Streets.Way.COBBLE), "a broad street")
	var lane: Array[Vector2i] = [Vector2i(9, 12), Vector2i(9, 13), Vector2i(9, 14), Vector2i(10, 14), Vector2i(11, 14)]
	check(town.place_road(lane, Streets.Way.COBBLE) and town.place_road([Vector2i(12, 14), Vector2i(13, 14)], Streets.Way.PATH), "a lane and a dirt path")
	var streets: Dictionary[Vector2i, bool] = {}
	for cell in town.road_cells():
		if StreetPaint.is_street(town.way_of(cell)):
			streets[cell] = true
	var shape := town.road_shape()
	check(streets.size() == 25, "dirt is not a street")
	for cell in Town.cells_in(Rect2i(5, 10, 10, 2)):
		check(StreetPaint.lay_of(cell, streets, shape) == StreetPaint.Lay.ALONG_X, "rows run one way at %s" % cell)
	check(StreetPaint.lay_of(lane[1], streets, shape) == StreetPaint.Lay.ALONG_Y and StreetPaint.lay_of(lane[3], streets, shape) == StreetPaint.Lay.ALONG_X, "and turn with the lane")
	check(StreetPaint.lay_of(lane[2], streets, shape) == StreetPaint.Lay.TURN + 1, "round the corner between right and up")
	check(StreetPaint.sides_of(Vector2i(9, 10), town.has_road) & 15 == 7, "a walk only on the outer side")
	check(StreetPaint.sides_of(Vector2i(9, 11), town.has_road) == 255 - 16 - 32, "corners of the side street get a slab")
	check(StreetPaint.sides_of(lane[4], town.has_road) & 1 == 1, "no walk across the mouth of the dirt path")
	check(not Streets.Kind.QUAY in Streets.kinds(town).values(), "nothing is built along the water")
	# ภาพที่ shader อ่าน
	var paint := StreetPaint.new(sim.world.size, 4)
	paint.refresh(streets, shape, {lane[4]: true})
	var seen := paint._dots
	check(seen.get_pixelv(lane[2] + Vector2i(4, 4)).g8 == 4 and seen.get_pixelv(lane[4] + Vector2i(4, 4)).b8 == 255 and seen.get_pixelv(Vector2i(16, 18)).g8 == 0, "the shader is told")


## บันไดหินกว้างเต็มช่อง ทางเท้าสองข้างขึ้นเป็นขั้นไปด้วย
func test_stone_stairs_are_as_wide_as_the_street() -> void:
	var flight := PathStairs.Flight.new()
	for i in 21:
		flight.points.append(Vector2(4.0 + i * 0.05, 6.0))
	flight.starts = PackedFloat32Array([0.0, 7.0, 14.0, 20.0])
	flight.tops = PackedFloat32Array([0.12, 0.24, 0.36])
	var box := PathStairs.treads([flight]).get_aabb()
	check(is_equal_approx(box.position.z, 5.5 * Grid3D.CELL) and is_equal_approx(box.size.z, Grid3D.CELL), "the whole cell with both walks")
	check(is_equal_approx(box.end.y, 0.36) and is_equal_approx(box.size.x, Grid3D.CELL), "up to the top")
	var none: Array[PathStairs.Flight] = []
	check(PathStairs.treads(none) == null, "none on level ground")


## ทางเลียบลำธารบนที่สูงอยู่เหนือผิวน้ำทุกช่อง
func test_paths_beside_high_streams_stay_dry() -> void:
	var old_relief := Grid3D.relief
	for map_seed: int in [3, 8]:
		var sim := Simulation.new(Vector2i(64, 64), map_seed, true, true)
		sim.go_simple()
		var town := sim.town
		Grid3D.relief = Relief.new(town, Soils.new(town))
		var banks: Array[Vector2i] = []
		for cell in Town.cells_in(Rect2i(6, 6, 52, 52)):
			if not town.is_water(cell) and not town.can_clear(cell) and town.check_road(cell) == Town.BuildError.OK \
					and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return town.is_water(cell + step) and sim.world.level_at(cell + step) > 0):
				banks.append(cell)
		check(banks.size() > 8 and town.place_road(banks, Streets.Way.PATH), "seed %d: paths along the streams: %d" % [map_seed, banks.size()])
		Grid3D.relief.level_roads()
		for cell in banks:
			for step in Town.NEIGHBORS:
				if town.is_water(cell + step) and sim.world.level_at(cell + step) > 0:
					var over := Grid3D.height_at(Vector2(cell)) - HighWater.surface_at(sim.world, cell + step)
					check(over > 0.0, "seed %d: dry at %s: %.2f" % [map_seed, cell, over])
	Grid3D.relief = old_relief


## ทางที่กำลังลากบอกเฉพาะช่องที่จะเปลี่ยนจริง ช่องที่วางไม่ได้เป็นแผ่นแดง
func test_the_road_preview_is_the_road_itself() -> void:
	var sim := Simulation.new(Vector2i(64, 64), 3, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var build := BuildController.new()
	build.sim = sim
	build.select_road(0)
	var heart := sim.world.heart
	build._hover = heart
	check(build.planned_road() == {heart: Streets.Way.PATH} and build.marks().is_empty(), "one faint cell of path, no coloured sheet")
	var none: Dictionary[Vector2i, int] = {}
	sim.town.place_road([heart] as Array[Vector2i], Streets.Way.PATH)
	check(build.planned_road() == none and build.marks().is_empty(), "nothing to show where it is the same path already")
	build.select_road(2)
	check(build.planned_road() == {heart: Streets.Way.COBBLE}, "another kind shows over it")
	var paint := RoadPaint.new(sim.world.size, GroundView.PAD)
	var walks: Dictionary[Vector2i, Vector2] = {heart: GroundView.STONE_WAY, heart + Vector2i.RIGHT: GroundView.STONE_WAY}
	var faint: Dictionary[Vector2i, bool] = {heart + Vector2i.RIGHT: true}
	var cells: Array[Vector2i] = [heart, heart + Vector2i.RIGHT]
	var lines: Array[RoadLine] = []
	var dry := func(_cell: Vector2i) -> bool: return false
	paint.refresh(walks, RoadShape.new(cells), lines, dry, faint)
	var spot := func(cell: Vector2i) -> Color: return paint._image().get_pixelv((cell + Vector2i.ONE * GroundView.PAD) * RoadPaint.DOTS + Vector2i.ONE * 3)
	check(spot.call(heart).a == 0.0 and spot.call(heart + Vector2i.RIGHT).a == 1.0, "only the planned half is faint")
	faint = {}
	paint.refresh(walks, RoadShape.new(cells), lines, dry, faint)
	check(spot.call(heart + Vector2i.RIGHT).a == 0.0 and spot.call(heart + Vector2i.RIGHT).r > 0.5, "and it is solid once placed")
	build.free()


## โลกใบใหญ่: กติกาของที่ดินเหมือนแผนที่เล็ก แม่น้ำถึงทะเล และที่ตั้งเมืองราบ แห้ง อยู่บนแผ่นดินกว้าง
func test_the_wide_world_is_well_formed() -> void:
	var size := Vector2i(256, 256)
	check(WorldMap.is_wide(load("res://view/main.gd").map_size()), "the simple game opens a wide world")
	var layouts: Dictionary[int, bool] = {}
	for map_seed: int in [2, 9]:
		var map := WorldMap.new(size, map_seed, true, true)
		check(map.is_vast() and map.has_zones(), "map %d is a wide one" % map_seed)
		check(_land_faults(map).is_empty(), "map %d is well formed: %s" % [map_seed, _land_faults(map).slice(0, 5)])
		var counts: Dictionary[int, int] = {}
		for cell in Town.cells_in(Rect2i(Vector2i.ZERO, size)):
			counts[map.zone_at(cell)] = counts.get(map.zone_at(cell), 0) + 1
		for zone: int in Biomes.NAMES.size():
			check(counts.get(zone, 0) > 300, "map %d has room for zone %s" % [map_seed, Biomes.NAMES[zone]])
		for i in size.x:
			for cell: Vector2i in [Vector2i(i, 0), Vector2i(0, i), Vector2i(i, size.y - 1), Vector2i(size.x - 1, i)]:
				check(map.is_water(cell), "the sea goes round the world at %s" % cell)
		var heart := map.heart
		check(Town.cells_in(Rect2i(heart, Vector2i.ONE).grow(7)).all(func(cell: Vector2i) -> bool: return map.is_plain(cell) and map.level_at(cell) == 0), "level and dry round the start")
		check(MapFinder._land(map, heart) == 0 and map.rivers.size() > 1, "there are rivers, and land never touches the rim: %d" % map.rivers.size())
		for river in map.rivers:
			var wet := 0
			for point in river:
				wet += int(map.is_water(Vector2i(point.round())))
			check(wet > river.size() * 0.95 and map.level_at(Vector2i(river[-1].round())) == 0, "map %d: a river is water all the way down" % map_seed)
		layouts[hash(map.to_data().cells)] = true
	check(layouts.size() == 2, "every world is different")


## บันทึกแล้วโหลดได้โลกเดิม และใช้แผนที่ที่หน้าเลือกปั้นไว้แล้วได้ผลเท่าปั้นใหม่
func test_a_wide_town_is_saved_whole() -> void:
	var size := Vector2i(256, 256)
	var sim := Simulation.new(size, MapFinder.find(size, 9, true, true), true, true, MapFinder.found)
	sim.go_simple()
	sim.simple.clear_old_things()
	check(sim.world.to_data() == WorldMap.new(size, 9, true, true).to_data(), "the same number gives the same world")
	var heart := sim.world.heart
	check(sim.town.place_road([heart, heart + Vector2i.RIGHT] as Array[Vector2i], Streets.Way.PATH), "a path")
	sim.town.stock.set_amounts({Goods.Kind.WOOD: 50, Goods.Kind.STONE: 50})
	check(sim.town.place_plot(BuildingTypes.HOMESTEAD, heart + Vector2i(-1, -4)) != null, "a home")
	var brooks := sim.town.brooks.all.size()
	var loaded := Simulation.from_data(bytes_to_var(var_to_bytes(sim.to_data())))
	loaded.go_simple()
	check(loaded.world.to_data() == sim.world.to_data() and loaded.world.rivers == sim.world.rivers, "the same land and rivers")
	check(loaded.town.road_cells() == sim.town.road_cells() and loaded.town.buildings.size() == sim.town.buildings.size(), "the same town")
	check(brooks > 3 and loaded.town.brooks.all.size() == brooks, "the same brooks: %d" % brooks)


## ภาพทางรอบกล้องที่เลื่อนตามกล้อง เท่ากับวาดใหม่ทั้งภาพ
func test_the_road_picture_follows_the_camera() -> void:
	var size := Vector2i(300, 300)
	var start := Vector2i(150, 150)
	var moved := NearWindow.new(size, 4, start)
	var paint := RoadPaint.new(size, 4, moved)
	var cells: Array[Vector2i] = []
	for i in range(40, 260):
		cells.append(Vector2i(i, 150 + i / 30))
		cells.append(Vector2i(170, i))
	var walks: Dictionary[Vector2i, Vector2] = {}
	for cell in cells:
		walks[cell] = GroundView.STONE_WAY
	var lines: Array[RoadLine] = []
	var dry := func(_cell: Vector2i) -> bool: return false
	paint.refresh(walks, RoadShape.new(cells), lines, dry)
	check(not moved.follow(start + Vector2i(9, 0)), "a small step changes nothing")
	for goal: Vector2i in [Vector2i(183, 131), Vector2i(60, 220), Vector2i(290, 10)]:
		var before := moved.from
		check(moved.follow(goal) and Rect2i(moved.from, moved.size).grow(-60).has_point(goal), "the picture is round the camera")
		paint.moved(before)
		var near := NearWindow.new(size, 4, goal)
		var fresh := RoadPaint.new(size, 4, near)
		fresh.refresh(walks, RoadShape.new(cells), lines, dry)
		check(near.from == moved.from and paint._dots == fresh._dots, "the same as painted afresh at %s" % goal)
		check(paint._dots[0] == 0, "no road beyond the picture")
	check(NearWindow.new(Vector2i(64, 64), 4).size == Vector2i(72, 72), "small maps are covered whole")


## ของละเอียดมีเฉพาะรอบกล้อง ใกล้ก่อนไกล และไม่มีผืนไหนขึ้นซ้ำหรือค้างอยู่
func test_only_land_near_the_camera_is_loaded() -> void:
	var near := Nearby.new(Vector2i(512, 512))
	var there: Dictionary[Vector2i, int] = {}
	near.think = func(region: Vector2i, _area: Rect2i) -> Dictionary: return {"region": region}
	near.steps = [
		func(region: Vector2i, _area: Rect2i, data: Dictionary) -> void:
			check(data.region == region and not there.has(region), "each region gets its own thoughts once")
			there[region] = 1,
		func(region: Vector2i, _area: Rect2i, _data: Dictionary) -> void: there[region] += 1]
	near.drop = func(region: Vector2i, _area: Rect2i) -> void: there.erase(region)
	near.fill(Vector2i(256, 256))
	var first := there.size()
	check(first > 12 and near.has(Nearby.region_of(Vector2i(256, 256))), "the start is ready at once")
	for goal: Vector2i in [Vector2i(256, 256), Vector2i(300, 260), Vector2i(5, 500), Vector2i(0, 0)]:
		near.follow(goal)
		for i in 3000:
			near.carry_on()
			if i == 2:
				near.settle()
			if not near.is_busy():
				break
			OS.delay_usec(50)
		check(not near.is_busy() and there.values().all(func(done: int) -> bool: return done == 2), "everything is finished at %s" % goal)
		for y in 32:
			for x in 32:
				var far := Nearby._gap(Vector2i(x, y), goal)
				if far <= Nearby.REACH:
					check(there.has(Vector2i(x, y)), "%s is there" % Vector2i(x, y))
				elif far > Nearby.REACH + Nearby.SLACK:
					check(not there.has(Vector2i(x, y)), "%s is gone" % Vector2i(x, y))


## ภาพของโลกใบใหญ่: พื้นรอบกล้องละเอียด ที่ไกลหยาบแต่สูงเท่ากัน วางของแล้วพื้นเปลี่ยนตาม
func test_the_wide_world_is_drawn_in_parts() -> void:
	var old_relief := Grid3D.relief
	var sim := Simulation.new(Vector2i(256, 256), 9, true, true)
	sim.go_simple()
	sim.simple.clear_old_things()
	var ground := GroundView.new()
	ground.think(sim)
	ground.setup(sim)
	# หลายแกนเขียนภาพเดียวกัน ทำซ้ำได้ผลเดิมทุกครั้ง ต้นฉบับไม่ถูกแก้
	var heights := hash(ground._relief._heights)
	var bare := hash(ground._relief._bare)
	for i in 6:
		ground._relief._settle_wide()
		check(hash(ground._relief._heights) == heights and hash(ground._relief._bare) == bare, "the same land every time")
	var region := Nearby.region_of(sim.world.heart)
	var area := Nearby.area_of(region)
	check(not ground.has_area(area) and ground._chunks.is_empty(), "nothing is drawn before it is asked for")
	var far: GeometryInstance3D = ground.far_land._parts[region][0]
	check(far.visible and not ground.far_land._parts.has(Vector2i.ZERO), "the far land is there, the open sea has none")
	ground.show_area(area, ground.shape_of(area))
	ground.far_land.cover(region, true)
	check(ground.has_area(area) and not far.visible, "the fine land takes its place")
	var points: PackedVector3Array = (far as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for y: int in [0, 7, 16]:
		for x: int in [0, 5, 16]:
			var cell := Vector2(area.position) + Vector2(x, y) - Vector2.ONE * 0.5
			check(absf(points[y * 17 + x].y - Grid3D.height_at(cell)) < 0.05, "both are as high at %s" % cell)
	ground.drop_area(area)
	ground.far_land.cover(region, false)
	check(not ground.has_area(area) and far.visible, "and gives it back")
	# ต้นไม้และต้นไม้น้ำก็มีเฉพาะผืนที่ขอ
	var nature := PaintedNature.new()
	nature.soils = ground.soils
	nature.setup(sim)
	check(nature._chunks.is_empty(), "no trees before they are asked for")
	nature.show_chunk(sim.world.heart / nature.chunk_size)
	check(nature._chunks.size() == 1, "one patch of trees")
	nature.drop_chunk(sim.world.heart / nature.chunk_size)
	check(nature._chunks.is_empty(), "and it is gone again")
	nature.free()
	ground.free()
	Grid3D.relief = old_relief
