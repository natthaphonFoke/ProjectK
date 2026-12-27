extends SceneTree
## วัดสมดุลเกมด้วยผู้เล่นจำลอง พิมพ์สรุปทีละวัน
## godot --headless --path . --script res://tools/balance.gd -- <seed> <จำนวนวัน> [hard]

const WORK: Array[Villager.Task] = [Villager.Task.GO_TO_WORK, Villager.Task.GATHER, Villager.Task.HAUL,
	Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT, Villager.Task.CRAFT]


func _init() -> void:
	var arguments := OS.get_cmdline_user_args()
	var map_seed := int(arguments[0]) if arguments.size() > 0 else 1
	var days := int(arguments[1]) if arguments.size() > 1 else 3
	var player := AutoPlayer.new(Simulation.new(Vector2i(64, 64), map_seed, true))
	var sim := player.sim
	if arguments.size() > 2:
		sim.raids.level = Raids.Level.HARD
	var lost := {"ตาย": 0, "ย้าย": 0}
	sim.villager_died.connect(func(_who: Villager) -> void: lost["ตาย"] += 1)
	sim.villager_left.connect(func(_who: Villager) -> void: lost["ย้าย"] += 1)
	var visits: Array[int] = [0]
	sim.trade.arrived.connect(func(_place: Region.Place) -> void: visits[0] += 1)
	var raids: Array[String] = []
	sim.battle.fell.connect(func(_who: Villager) -> void: lost["ล้ม"] = lost.get("ล้ม", 0) + 1)
	sim.raids.ended.connect(func(kind: Foe.Kind, beaten: int, taken: Dictionary) -> void:
		raids.append("%s วัน %d ล้มได้ %d เสีย %s" % [Foe.NAMES[kind], sim.day(), beaten, taken]))
	var journeys: Array[String] = []
	sim.expeditions.fought.connect(func(trip: Trip) -> void:
		journeys.append("วัน %d %s %s" % [sim.day(), Region.NAMES[trip.place], "ชนะ" if trip.has_won else "แพ้"]))
	sim.expeditions.sold.connect(func(trip: Trip, coins: int) -> void: journeys.append("วัน %d %s +%d" % [sim.day(), Region.NAMES[trip.place], coins]))
	sim.expeditions.lost.connect(func(who: Villager) -> void: journeys.append("วัน %d เสีย %s" % [sim.day(), who.name]))
	var told: Array[String] = []
	sim.stories.ended.connect(func(kind: Stories.Kind, _choice: int, _result: String) -> void: told.append("วัน %d %s" % [sim.day(), Stories.TITLES[kind]]))
	sim.festival.ended.connect(func(guests: int) -> void: told.append("วัน %d เทศกาล %d คน" % [sim.day(), guests]))
	sim.eras.advanced.connect(func(era: int) -> void: told.append("★ วัน %d เป็น%s" % [sim.day(), Eras.NAMES[era]]))
	sim.eras.won.connect(func() -> void: told.append("★★ วัน %d ปราสาทเสร็จ" % sim.day()))
	sim.siege.planned.connect(func() -> void: told.append("⚔ วัน %d รู้ข่าวศึก" % sim.day()))
	sim.siege.ended.connect(func(beaten: int) -> void: told.append("⚔ วัน %d จบศึก ล้มได้ %d" % [sim.day(), beaten]))
	var tax := [0]
	var asked := {"ขอ": 0, "ส่ง": 0, "พลาด": 0, "เหรียญ": 0}
	sim.requests.arrived.connect(func(_r: Dictionary) -> void: asked["ขอ"] += 1)
	sim.requests.filled.connect(func(r: Dictionary) -> void:
		asked["ส่ง"] += 1
		asked["เหรียญ"] += r.coins)
	sim.requests.missed.connect(func(_r: Dictionary) -> void: asked["พลาด"] += 1)
	sim.taxes.collected.connect(func(coins: int, _homes: int, _short: int) -> void: tax[0] += coins)
	var forest := _forest(sim)
	for day in days:
		var working := 0
		var idle := 0
		var playing := 0
		var hungry := 0
		var awake := 0
		var made := {}
		var before := {}
		for kind: int in Goods.Kind.values():
			before[kind] = sim.town.stock.amount(kind)
			made[kind] = 0
		for i in roundi(Simulation.DAY_SECONDS / Simulation.STEP):
			player.tick()
			for kind: int in before:
				made[kind] += maxi(sim.town.stock.amount(kind) - before[kind], 0)
				before[kind] = sim.town.stock.amount(kind)
			if i % 20 == 0:
				for villager in sim.villagers:
					awake += int(villager.task != Villager.Task.SLEEP)
					working += int(villager.task in WORK)
					playing += int(villager.task in Leisure.TASKS or villager.task in Neighbors.TASKS)
					working += int(villager.task in Construction.TASKS or villager.task == Villager.Task.WATCH)
					idle += int(villager.task == Villager.Task.NONE)
					hungry += int(villager.hunger >= 1.0)
		var mood := 0.0
		for villager in sim.villagers:
			mood += villager.mood / sim.villagers.size()
		print("seed %d วัน %d คน %d/%d ไม้ %d(+%d) หิน %d(+%d) อาหาร %d(+%d) ทำงาน %d%% พักผ่อน %d%% ว่าง %d%% หิว %d%% อารมณ์ %.2f ป่า %d%% %s %s" % [
			map_seed, day + 1, sim.villagers.size(), sim.migration.housing(),
			sim.town.stock.amount(Goods.Kind.WOOD), made[Goods.Kind.WOOD],
			sim.town.stock.amount(Goods.Kind.STONE), made[Goods.Kind.STONE],
			sim.town.stock.food(), made[Goods.Kind.CROPS] + made[Goods.Kind.MEAT],
			100 * working / awake, 100 * playing / awake, 100 * idle / awake, 100 * hungry / awake, mood, 100 * _forest(sim) / forest, lost, player.built.values()])
		print("  ขนมปัง %d(+%d) ขนแกะ %d(+%d) ผ้า %d(+%d) เอล %d(+%d) บ้านงาม %d เหรียญ %d พ่อค้ามา %d ครั้ง" % [
			sim.town.stock.amount(Goods.Kind.BREAD), made[Goods.Kind.BREAD], sim.town.stock.amount(Goods.Kind.WOOL), made[Goods.Kind.WOOL],
			sim.town.stock.amount(Goods.Kind.CLOTH), made[Goods.Kind.CLOTH], sim.town.stock.amount(Goods.Kind.ALE), made[Goods.Kind.ALE],
			sim.town.buildings.values().filter(func(b: Building) -> bool: return b.tier > 0).size(), sim.trade.coins, visits[0]])
	print("seed %d ภัย: " % map_seed, raids)
	print("seed %d คำขอ: " % map_seed, asked, " ไมตรี ", sim.region.friendship)
	print("seed %d เดินทาง: " % map_seed, journeys)
	print("seed %d เหรียญ %d ภาษีรวม %d บ้านงาม %d คฤหาสน์ %d เป้าหมาย %s" % [map_seed, sim.trade.coins, tax[0], sim.town.homes_of_tier(1), sim.town.homes_of_tier(2), sim.eras.goals()])
	print("seed %d จากไป: " % map_seed, sim.chronicle.entries.filter(func(entry: Dictionary) -> bool:
		return entry.kind in [Chronicle.Kind.STARVED, Chronicle.Kind.KILLED, Chronicle.Kind.LOST_FAR]).map(func(entry: Dictionary) -> String:
			return "วัน %d %s" % [Simulation.day_at(entry.tick), Chronicle.text(entry)]))
	print("seed %d เหตุการณ์: " % map_seed, told)
	print("seed %d ฮีโร่: " % map_seed, sim.villagers.filter(Heroes.is_hero).map(func(v: Villager) -> String:
		return "%s %s %d %s" % [v.name, Heroes.NAMES[v.hero], Heroes.level_of(v), v.deeds]))
	quit()


static func _forest(sim: Simulation) -> int:
	return Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)).filter(func(cell: Vector2i) -> bool:
		return sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST).size()
