class_name Simulation
extends RefCounted
## สถานะทั้งเกม เดินเวลาด้วย tick() ช่วงละ STEP วินาทีเสมอ ผลจึงเหมือนเดิมทุกเครื่อง

## ออกจากแผนที่ไปกับกลุ่มเดินทาง และกลับเข้ามา
signal villager_set_out(villager: Villager)
signal villager_returned(villager: Villager)
signal villager_joined(villager: Villager)
signal villager_died(villager: Villager)
signal villager_left(villager: Villager)
## เช้าวันแรกของฤดู
signal season_began(season: Seasons.Kind)

const STEP := 0.1
## หลังเวลานี้เลิกงานไปนั่งกับเพื่อนบ้านได้ก่อนเข้านอน
const EVENING := 18.5
## หลังเวลานี้นั่งด้วยกันยาวจนเข้านอน
const FIRESIDE := 20.0
## หนึ่งวันในเกมยาวกี่วินาทีที่ความเร็ว 1x และเมืองเริ่มตอนกี่โมง
const DAY_SECONDS := 600.0
const START_HOUR := 8.0
const START_VILLAGERS := 10
const START_SKILL_MAX := 3
const WANDER_RADIUS := 9
## ย่านบ้านดูว่าของพอสร้างหลังถัดไปหรือยังทุกกี่ tick
const GROW_TICKS := 10
## หญ้าบนรอยเท้าขึ้นคืนทีละนิดทุกชั่วโมงในเกม
const TRAIL_TICKS := roundi(DAY_SECONDS / 24.0 / STEP)
const REST_MIN := 1.0
const REST_MAX := 4.0

## จำนวน tick ตั้งแต่เริ่มเมือง
var ticks := 0
var world: WorldMap
var town: Town
var pathfinder: Pathfinder
var villagers: Array[Villager] = []
var zones: WorkZones
var migration: Migration
var _work: WorkSystem
var _production: Production
var _needs: Needs
var neighbors: Neighbors
var rest: Rest
var watch: Watch
var memories: Memories
var bonds: Bonds
var departures: Departures
var surroundings: Surroundings
var chronicle := Chronicle.new()
var construction: Construction
var groundwork: Groundwork
var leisure: Leisure
var hearth: Hearth
var regrowth: Regrowth
var saplings: Saplings
var battle: Battle
var raids: Raids
var heroes: Heroes
var crafts: Crafts
var tavern: Tavern
var region := Region.new()
var trade: Trade
var expeditions: Expeditions
var packs: Packs
var festival: Festival
var stories: Stories
## เวลาที่เรื่องต่างๆ รอคำตอบ และข่าวที่อ่านย้อนหลังได้
var attention := Attention.new()
var news := News.new()
var eras: Eras
var uplift: Uplift
var taxes: Taxes
var wages: Wages
var jobs: Jobs
var minds: Minds
var talks: Talks
var works: WorkQuarter
var clearing: Clearing
var elder: Elder
var lookouts: Lookouts
var counsel: Counsel
var petitions: Petitions
var harvest: Harvest
var spoils: Spoils
var virtues: Virtues
var hunting: HuntingGrounds
var clamor: Clamor
var postings: Postings
var growth: HomeGrowth
var leases: Leases
var shops: Shops
var obsession: Obsession
var exodus: Exodus
var pollution: Pollution
var sickness: Sickness
var fires: Fires
var shifts: Shifts
var discipline: Discipline
var sagas: Sagas
var groves: Groves
var siege: Siege
var requests: Requests
var ruins: Ruins
var ramparts: Ramparts
var skies: Skies
var water: Water
var initiatives: Initiatives
var notices: Notices
var fitness: Fitness
var potions: Potions
var medicine: Medicine
var unlocks: Unlocks
var guild: Guild
var duels: Duels
var fog: FogOfWar
var market: Market
## เมืองที่มีแค่บ้านกับทางเดิน null คือเกมเต็ม
var simple: SimpleTown
## เมืองเปลี่ยนตอนที่ยังไม่มีคน ระบบที่คนใช้ยังไม่ได้คิดตาม (_catch_up)
var _is_behind := false
var _next_villager_id := 1
var _rng := RandomNumberGenerator.new()


## is_hilly คือแผนที่แบบใหม่ที่มีเนิน ภูเขา และแม่น้ำ
## ready คือแผนที่ที่ปั้นหรือโหลดไว้แล้ว ไม่ต้องปั้นใหม่
func _init(map_size: Vector2i, map_seed: int, is_hilly := false, wanders := false, ready: WorldMap = null) -> void:
	_rng.seed = map_seed
	world = ready if ready else WorldMap.new(map_size, map_seed, is_hilly, wanders)
	town = Town.new(world)
	for bridge: Array[Vector2i] in world.old_bridges:
		town.lay_old_road(bridge)
	for cell in world.old_ruins:
		town.raise_ruin(cell)
	town.place_building(BuildingTypes.TOWN_HALL, world.heart - Vector2i.ONE)
	pathfinder = Pathfinder.new(town)
	zones = WorkZones.new(world)
	surroundings = Surroundings.new(town)
	memories = Memories.new(town, surroundings)
	_work = WorkSystem.new(world, town, zones, pathfinder, villagers, memories)
	crafts = Crafts.new(town, pathfinder, villagers, memories)
	_work.crafts = crafts
	virtues = Virtues.new(world)
	hunting = HuntingGrounds.new(town)
	_production = Production.new(town, virtues, hunting)
	_work.hunting = hunting
	virtues.changed.connect(_production.refresh)
	hunting.changed.connect(_production.refresh)
	hunting.changed.connect(_work.forget_cells)
	_needs = Needs.new(town, pathfinder, memories)
	neighbors = Neighbors.new(town, pathfinder, villagers, memories)
	rest = Rest.new(town, pathfinder, villagers, memories)
	watch = Watch.new(town, pathfinder, villagers, _rng, memories)
	bonds = Bonds.new(town, neighbors, villagers, memories)
	neighbors.bonds = bonds
	departures = Departures.new(world, pathfinder, villagers, bonds)
	construction = Construction.new(town, pathfinder, villagers, memories)
	groundwork = Groundwork.new(self)
	leisure = Leisure.new(town, pathfinder, villagers, memories, _rng)
	leisure.map_loaded()
	leisure.bonds = bonds
	water = Water.new(town, pathfinder, villagers, rest)
	water.map_loaded()
	memories.water = water
	hearth = Hearth.new(town, villagers, memories)
	regrowth = Regrowth.new(world, town)
	saplings = Saplings.new(self)
	battle = Battle.new(town, pathfinder, villagers, _rng, memories, bonds, rest)
	raids = Raids.new(town, pathfinder, villagers, _rng, battle)
	# เขียนเรื่องให้เสร็จก่อนใครจะอ่านผลของศึก
	sagas = Sagas.new(self)
	battle.sagas = sagas
	raids.ended.connect(_on_raid_ended)
	tavern = Tavern.new(town, pathfinder, villagers, _rng, memories, bonds)
	heroes = Heroes.new(town, pathfinder, villagers, _rng, memories, bonds)
	battle.heroes = heroes
	trade = Trade.new(town, pathfinder, _rng, region)
	trade.attention = attention
	raids.region = region
	heroes.everyone = residents
	expeditions = Expeditions.new(self, _rng)
	packs = Packs.new(self)
	festival = Festival.new(town, pathfinder, villagers, _rng, memories, bonds)
	festival.ended.connect(func(guests: int) -> void: chronicle.add(Chronicle.Kind.FESTIVAL, str(guests)))
	stories = Stories.new(self, _rng)
	eras = Eras.new(self)
	uplift = Uplift.new(self)
	siege = Siege.new(self)
	requests = Requests.new(self, _rng)
	ruins = Ruins.new(self, _rng)
	skies = Skies.new(self)
	taxes = Taxes.new(town, trade)
	wages = Wages.new(town, trade, villagers, memories)
	trade.coins = Wages.START_COINS
	memories.wages = wages
	tavern.wages = wages
	minds = Minds.new(town, pathfinder, villagers, memories, bonds, heroes)
	minds.wages = wages
	talks = Talks.new(town, villagers, memories, bonds, minds, surroundings)
	jobs = Jobs.new(town, zones, villagers, _work)
	jobs.minds = minds
	works = WorkQuarter.new(self)
	clearing = Clearing.new(self)
	_work.clearing = clearing
	harvest = Harvest.new(self)
	_work.harvest = harvest
	elder = Elder.new(self)
	lookouts = Lookouts.new(self)
	works.changed.connect(clearing.forget)
	groves = Groves.new(self)
	growth = HomeGrowth.new(town)
	leases = Leases.new(self)
	growth.leases = leases
	jobs.keeps_shop = works.shop_of
	notices = Notices.new(self)
	fitness = Fitness.new(self)
	potions = Potions.new(self)
	medicine = Medicine.new(self)
	unlocks = Unlocks.new(self)
	battle.potions = potions
	guild = Guild.new(self)
	battle.guild = guild
	expeditions.skirmish.guild = guild
	duels = Duels.new(self)
	expeditions.skirmish.potions = potions
	heroes.fitness = fitness
	battle.fitness = fitness
	tavern.fitness = fitness
	raids.fitness = fitness
	wages.fitness = fitness
	minds.fitness = fitness
	talks.notices = notices
	initiatives = Initiatives.new(self, _rng)
	counsel = Counsel.new(self)
	petitions = Petitions.new(self)
	spoils = Spoils.new(self)
	clamor = Clamor.new(self)
	postings = Postings.new(self)
	fog = FogOfWar.new(self, map_seed)
	town.hidden_at = fog.is_hidden
	raids.is_hidden = fog.is_hidden
	fog.changed.connect(_work.forget_cells)
	town.changed.connect(fog.follow_town)
	market = Market.new(self)
	trade.market = market
	wages.market = market
	jobs.market = market
	_work.market = market
	shops = Shops.new(self)
	obsession = Obsession.new(self)
	exodus = Exodus.new(self)
	pollution = Pollution.new(self)
	sickness = Sickness.new(self)
	fires = Fires.new(self)
	shifts = Shifts.new(self)
	ramparts = Ramparts.new(self)
	discipline = Discipline.new(self)
	_needs.discipline = discipline
	neighbors.discipline = discipline
	wages.discipline = discipline
	minds.discipline = discipline
	water.pollution = pollution
	memories.pollution = pollution
	wages.shops = shops
	tavern.shops = shops
	expeditions.left_map.connect(func(who: Villager) -> void: villager_set_out.emit(who))
	expeditions.came_back.connect(func(who: Villager) -> void: villager_returned.emit(who))
	expeditions.lost.connect(_bury.bind(Chronicle.Kind.LOST_FAR))
	heroes.risen.connect(func(hero: Villager) -> void:
		chronicle.add(Chronicle.Kind.HERO, "%s กลายเป็น%sของหมู่บ้าน" % [hero.name, Heroes.NAMES[hero.hero]]))
	battle.saved.connect(func(saved: Villager, helper: Villager) -> void:
		chronicle.add(Chronicle.Kind.SAVED, "%s ช่วยชีวิต %s ไว้ได้" % [helper.name, saved.name]))
	town.changed.connect(_on_town_changed)
	town.quarter.joined.connect(func(from: int, to: int) -> void:
		for villager in residents():
			if villager.home == from:
				villager.home = to)
	town.quarter.lived = func(home: int) -> int: return residents().filter(func(who: Villager) -> bool: return who.home == home).size()
	town.quarter.is_taken = works.has
	# เหรียญคืนครึ่งหนึ่งเหมือนของอย่างอื่น
	town.decor_removed.connect(func(type: StringName) -> void: trade.earn(Decor.COINS.get(type, 0) / 2))
	world.terrain_changed.connect(_on_terrain_changed)
	zones.changed.connect(func() -> void:
		# คนของ SimpleTown ดูเขตเองที่ PlotCrew
		if simple == null:
			_work.drop_cancelled())
	var start_cells := pathfinder.nearest_walkable(world.heart + Vector2i(3, 3), START_VILLAGERS)
	for i in START_VILLAGERS:
		# ทุกคนถนัดมาหนึ่งอย่าง สลับกันไปเพื่อให้เริ่มเกมมีครบทุกทักษะ
		var practice: Dictionary[int, int] = {
			i % Skills.GATHERING: Skills.rounds_for(_rng.randi_range(1, START_SKILL_MAX)),
		}
		_add_villager(Migration.NAMES[i], practice, Traits.pick(_rng), start_cells[i])
		memories.record(villagers[i], Memories.Kind.FOUNDED)
	chronicle.add(Chronicle.Kind.FOUNDED)
	Housing.settle(town, villagers)
	migration = Migration.new(town, _rng)
	migration.attention = attention
	migration.find_hero = heroes.wanderer
	migration.leases = leases


## เปิดทุกระบบของเกมจริง เมืองทดสอบเปิดเฉพาะที่ใช้ เรียกครั้งเดียวหลังสร้างหรือโหลดเมือง
func go_live() -> void:
	# ก่อนอย่างอื่น ไม่อย่างนั้นกองไฟที่ผู้เล่นวางในเซฟถูกมองว่าเป็นของขวางและหม้อหาย
	town.arranges_itself = false
	eras.is_endless = true
	attention.enabled = true
	guild.enabled = true
	duels.enabled = true
	initiatives.enabled = true
	notices.enabled = true
	fitness.enabled = true
	potions.enabled = true
	medicine.enabled = true
	unlocks.enabled = true
	fog.set_enabled(true)
	fog.is_risky = true
	town.forages = true
	market.spot_pay_enabled = true
	leases.enabled = true
	shops.enabled = true
	obsession.enabled = true
	minds.is_freelance = true
	exodus.enabled = true
	pollution.enabled = true
	sickness.enabled = true
	fires.enabled = true
	shifts.enabled = true
	discipline.enabled = true
	sagas.enabled = true
	town.quarter.makes_room = true
	town.builds_on_trees = true
	town.clears_ground = true
	town.is_roomy = true
	town.builds_wooden = true
	town.theme = HomeRules.STREET
	town.has_plain_homes = true
	clearing.enabled = true
	groundwork.enabled = true
	town.big_yards = true
	bonds.is_social = true
	saplings.enabled = true
	elder.enabled = true
	lookouts.enabled = true
	counsel.enabled = true
	petitions.enabled = true
	harvest.enabled = true
	spoils.enabled = true
	virtues.enabled = true
	town.crops.enabled = true
	clamor.enabled = true
	postings.enabled = true
	sickness.mends = true
	fog.opens_by_walking = true
	regrowth.avoids_people = true
	town.stock.allow_overflow = true
	pathfinder.feels_ways = true
	pathfinder.walks_free = true
	town.trails.stop()
	town.keeps_to_grid = true
	town.has_ramps = true
	initiatives.clears_paths = false
	pathfinder.rebuild(town)


## เปิดแค่บ้านกับทางเดิน เรียกแทน go_live() ระบบอื่นไม่ถูกเปิดและไม่เดินเวลา
func go_simple() -> void:
	if simple == null:
		simple = SimpleTown.new(self)
	if not town.is_simple:
		# ศาลากลางและบ้านเป็นไม้แบบหมู่บ้าน
		town.has_levels = true
		town.builds_wooden = true
		for building: Building in town.buildings.values():
			building.level = town.build_level(building.type)
	town.builds_wooden = true
	town.arranges_itself = false
	town.has_plain_homes = true
	town.theme = HomeRules.STREET
	town.keeps_to_grid = true
	town.has_ramps = true
	town.is_simple = true
	town.trails.stop()
	# เมืองเก่าอาจเปิดหมอกสำรวจค้างไว้ เมืองแบบนี้เห็นทั้งแผนที่
	fog.set_enabled(false)
	pathfinder.feels_ways = true
	pathfinder.walks_free = true
	pathfinder.rebuild(town)
	simple.open_works()
	ticks = roundi((SimpleTown.HOUR - START_HOUR) / 24.0 * DAY_SECONDS / STEP)
	memories.now = ticks


## คนใหม่หนึ่งคนเดินเข้ามาอยู่ ใช้กับ SimpleTown
func welcome_stranger() -> void:
	if _is_behind:
		_catch_up()
	_welcome(migration.stranger(villagers))


## คนเดินเล่นหนึ่งคนของแปลงบ้าน (Strollers)
func add_stroller(home: Building, cell: Vector2i) -> Villager:
	var person := migration.stranger(villagers)
	var villager := _add_villager(person.name, person.practice, person.traits, cell)
	villager.home = home.id
	Knacks.roll(villager, _rng)
	villager_joined.emit(villager)
	return villager


func random_between(span: Vector2) -> float:
	return _rng.randf_range(span.x, span.y)


func tick() -> void:
	if simple:
		simple.tick(STEP)
		return
	ticks += 1
	var now_hour := hour()
	memories.now = ticks
	chronicle.now = ticks
	_production.season = season()
	town.crops.season = season()
	hearth.season = season()
	if ticks % roundi(DAY_SECONDS / STEP) == roundi(fposmod(Seasons.NOTICE_HOUR - START_HOUR, 24.0) / 24.0 * DAY_SECONDS / STEP) and Seasons.is_first_day(day()):
		_greet_season()
	_production.tick(STEP)
	var newcomer := migration.tick(STEP, residents(), Rest.is_late(now_hour))
	if newcomer:
		_welcome(newcomer)
	neighbors.is_late = Rest.is_late(now_hour)
	neighbors.is_evening = now_hour >= FIRESIDE and not neighbors.is_late
	if ticks % Watch.CHECK_TICKS == 0:
		watch.fill(now_hour)
	if ticks % Bonds.CHECK_TICKS == 0:
		bonds.update()
	if ticks % roundi(DAY_SECONDS / STEP) == 0:
		bonds.fade()
	if ticks % roundi(DAY_SECONDS / STEP) == roundi((Hearth.LIGHT_HOUR - START_HOUR) / 24.0 * DAY_SECONDS / STEP):
		hearth.light_all()
	if ticks % roundi(DAY_SECONDS / STEP) == roundi((Taxes.HOUR - START_HOUR) / 24.0 * DAY_SECONDS / STEP):
		var lived_in: Dictionary[int, bool] = {}
		for villager in residents():
			lived_in[villager.home] = true
		_end_work_day(taxes.collect(lived_in))
		var before := town.sites().size()
		leases.end_day()
		growth.end_day(lived_in)
		if town.sites().size() > before:
			call_builders()
	if ticks % Jobs.CHECK_TICKS == 0:
		jobs.update()
	if ticks % roundi(DAY_SECONDS / STEP) == roundi(fposmod(Jobs.MORNING - START_HOUR, 24.0) / 24.0 * DAY_SECONDS / STEP):
		jobs.reconsider()
	if ticks % WorkQuarter.CHECK_TICKS == 0:
		works.grow(now_hour)
	leases.tick(ticks)
	shops.tick(ticks)
	obsession.tick(ticks)
	exodus.tick(ticks)
	pollution.tick()
	sickness.tick(ticks)
	fires.tick(ticks)
	shifts.tick(ticks)
	discipline.tick(ticks)
	minds.is_calm = raids.is_calm()
	if ticks % Regrowth.CHECK_TICKS == 0:
		regrowth.update(ticks)
	saplings.tick(ticks)
	if ticks % GROW_TICKS == 0:
		_grow_homes()
	elder.tick(ticks)
	packs.tick(ticks)
	lookouts.tick(ticks)
	ramparts.tick(ticks)
	raids.tick(ticks, STEP)
	trade.tick(ticks, STEP, raids.is_calm())
	expeditions.tick(ticks, STEP)
	stories.tick(ticks, STEP)
	notices.tick(ticks)
	fitness.tick(ticks)
	potions.tick(ticks)
	medicine.tick(ticks)
	unlocks.tick(ticks)
	duels.tick(ticks, STEP)
	counsel.tick(ticks, STEP)
	clamor.tick(STEP)
	postings.tick(ticks)
	initiatives.tick(ticks, STEP)
	fog.tick(ticks, STEP)
	market.tick(ticks, STEP)
	siege.tick(ticks)
	requests.tick(ticks, STEP)
	ruins.tick(ticks)
	skies.tick(ticks)
	water.tick(ticks)
	eras.tick(ticks)
	uplift.tick(ticks)
	festival.tick(day(), now_hour, raids.is_calm())
	battle.update(ticks, STEP, now_hour)
	if ticks % TRAIL_TICKS == 0:
		pathfinder.refresh_trails(town, town.trails.fade())
	for villager in villagers:
		_needs.grow_hungry(villager, STEP)
		neighbors.grow_lonely(villager, STEP)
		rest.grow_tired(villager, STEP)
		# กระจายคนละ tick ไม่ให้ทั้งเมืองคิดพร้อมกันจนเกมสะดุด
		if (ticks + villager.id) % Memories.CHECK_TICKS == 0:
			memories.update(villager)
			departures.update(villager, Memories.CHECK_TICKS * STEP)
			_free_if_trapped(villager)
		villager.previous_position = villager.position
		if villager.is_walking():
			villager.walk(STEP, pathfinder)
			pathfinder.refresh_trails(town, town.trails.step(villager.id, villager.position, town.is_soft))
			if not villager.is_walking() and villager.task == Villager.Task.NONE:
				villager.rest_time = _rng.randf_range(REST_MIN, REST_MAX)
		elif villager.task in [Villager.Task.GO_TO_EAT, Villager.Task.EAT]:
			_needs.advance(villager, STEP)
		elif villager.task in Neighbors.TASKS:
			neighbors.advance(villager, STEP, now_hour)
		elif villager.task in Rest.TASKS:
			rest.advance(villager, STEP, now_hour)
		elif villager.task in [Villager.Task.BUILD, Villager.Task.DIG] and (_needs.seek_food(villager) or rest.seek_sleep(villager, now_hour)):
			# งานใหญ่ใช้เวลาหลายวัน ต้องหยุดไปกินและนอน
			pass
		elif villager.task in Construction.TASKS:
			construction.advance(villager, STEP)
		elif villager.task in Groundwork.TASKS:
			groundwork.advance(villager, STEP)
		elif villager.task in Leisure.TASKS:
			leisure.advance(villager, STEP)
		elif villager.task in Water.TASKS:
			water.advance(villager, STEP)
		elif villager.task == Villager.Task.LOAF:
			minds.advance(villager, STEP)
		elif villager.task in Crafts.TASKS:
			crafts.advance(villager, STEP)
		elif villager.task in Tavern.TASKS:
			tavern.advance(villager, STEP)
		elif villager.task in Obsession.TASKS:
			obsession.advance(villager, STEP)
		elif villager.task in Sickness.TASKS:
			sickness.advance(villager, STEP)
		elif villager.task in Fires.TASKS:
			fires.advance(villager, STEP)
		elif villager.task in Shops.TASKS:
			shops.advance(villager, STEP)
		elif villager.task in Festival.TASKS:
			festival.advance(villager, STEP, now_hour)
		elif villager.task in Battle.TASKS:
			battle.advance(villager, STEP)
		elif villager.task in Lookouts.TASKS:
			lookouts.advance(villager)
		elif villager.task in Counsel.TASKS:
			counsel.advance(villager)
		elif villager.task in Postings.TASKS:
			postings.advance(villager, STEP)
		elif villager.task in Guild.TASKS:
			guild.advance(villager, STEP)
		elif villager.task in Duels.TASKS:
			duels.advance(villager, STEP)
		elif villager.task in Heroes.TASKS:
			heroes.advance(villager, STEP)
		elif villager.task == Villager.Task.WATCH:
			watch.advance(villager, STEP, now_hour)
		elif villager.task == Villager.Task.LEAVE:
			departures.advance(villager)
		elif villager.task == Villager.Task.HAUL and villager.rest_time > 0.0 \
				and (_needs.seek_food(villager) or rest.seek_sleep(villager, now_hour)):
			# คลังเต็มจนส่งของไม่ได้ ไปกินหรือนอนก่อนได้ ไม่ต้องยืนรอจนอดตาย
			pass
		elif villager.task != Villager.Task.NONE:
			_work.advance(villager, STEP)
		else:
			villager.rest_time -= STEP
			if villager.rest_time <= 0.0 and not _decide(villager):
				wander(villager)
	var dead := villagers.filter(func(v: Villager) -> bool: return _needs.is_dead(v) or Battle.is_dead(v) or sickness.dying.has(v.id))
	for villager: Villager in dead:
		villagers.erase(villager)
		_bury(villager, Chronicle.Kind.KILLED if Battle.is_dead(villager) else Chronicle.Kind.DIED_ILL if sickness.dying.has(villager.id) else Chronicle.Kind.STARVED)
	sickness.dying.clear()
	var gone := villagers.filter(departures.has_left)
	for villager: Villager in gone:
		villagers.erase(villager)
		for friend in bonds.friends_of(villager):
			memories.record(friend, Memories.Kind.MOVED_AWAY, villager.name)
		bonds.forget(villager)
		chronicle.add(Chronicle.Kind.MOVED_OUT, villager.name)
		villager_left.emit(villager)
	if not dead.is_empty() or not gone.is_empty():
		_settle()


## ชาวเมืองทุกคนรวมคนที่เดินทางอยู่
func residents() -> Array[Villager]:
	var found := villagers
	if expeditions and not expeditions.trips.is_empty():
		found = found + expeditions.away()
	if fog and not fog.missions.is_empty():
		found = found + fog.away()
	return found


## คนที่ถูกอาคารล้อมเบียดออกมาเอง ไม่อย่างนั้นจะอดตายทั้งที่อาหารเต็มคลัง
func _free_if_trapped(villager: Villager) -> void:
	if villager.is_walking() or not pathfinder.is_cut_off(villager.cell()):
		return
	var way := pathfinder.way_out(villager.cell(), town)
	if way.is_empty():
		return
	if villager.task == Villager.Task.DOWN:
		villager.position = Vector2(way[-1])
		villager.previous_position = villager.position
		return
	villager.drop_task()
	villager.path = way


## คนที่ไม่ได้กลับจากการสำรวจ
func bury_far(villager: Villager) -> void:
	_bury(villager, Chronicle.Kind.LOST_FAR)


func _bury(villager: Villager, how: Chronicle.Kind) -> void:
	_mourn(villager)
	bonds.forget(villager)
	chronicle.add(how, villager.name)
	villager_died.emit(villager)


## เลือกสิ่งที่จะทำต่อ คืน false ถ้าไม่มีอะไรให้ทำ
func _decide(villager: Villager) -> bool:
	var now_hour := hour()
	return departures.seek_exit(villager, now_hour) or lookouts.seek(villager) or postings.seek(villager) or festival.seek(villager) or neighbors.seek_meal(villager) or _needs.seek_food(villager) or shifts.seek_night_out(villager, now_hour) or rest.seek_sleep(villager, now_hour) \
		or sickness.seek(villager, now_hour) or fitness.seek(villager, now_hour) or potions.seek(villager, now_hour) or guild.seek(villager, now_hour) or shifts.seek_duty(villager, now_hour) or water.seek(villager, now_hour) \
		or (minds.works_late(villager, now_hour) and _work.assign(villager)) \
		or minds.seek_practice(villager, now_hour) or obsession.seek(villager, now_hour) \
		or neighbors.seek_company(villager, now_hour < EVENING) \
		or tavern.seek(villager, now_hour) or shops.seek(villager, now_hour) or heroes.seek(villager, now_hour) or minds.seek_idle(villager, now_hour) \
		or (now_hour < EVENING and (construction.seek(villager) or groundwork.seek(villager) or clearing.seek(villager))) or shops.seek_work(villager, now_hour) or _work.assign(villager) \
		or neighbors.seek_company(villager, false) or (not Rest.is_late(now_hour) and (heroes.seek_lesson(villager) or leisure.seek(villager)))


## เลิกงาน: เพื่อนบ้านคุยกันว่าใครช่วยใครไม่ช่วย จ่ายค่าจ้าง นับวันทำงาน และดูว่าใครพร้อมเป็นฮีโร่
func _end_work_day(homes: int) -> void:
	minds.judge()
	var odd := leases.pay_odd_jobs()
	wages.pay_day(day(), homes)
	wages.book.wages += odd
	wages.improve_a_home()
	jobs.end_day()
	for villager in Heroes.by_merit(villagers) if fitness.enabled else villagers:
		if heroes.spark(villager):
			break
	wages.start_day()
	market.start_day()
	town.stock.start_day()
	trade.start_day()
	fog.start_day()


## ชั่วโมงของวัน 0-24 คิดจากเวลาที่เล่น จึงไม่ต้องบันทึกเพิ่ม
func hour() -> float:
	return fposmod(START_HOUR + seconds_played() * 24.0 / DAY_SECONDS, 24.0)


## ทุกคนนอกจากยามหลับแล้ว และไม่มีใครรอคำตอบอยู่ จึงเร่งเวลาผ่านไปได้
func is_quiet() -> bool:
	var asleep := rest.sleeping()
	return asleep > 0 and raids.is_calm() and not expeditions.is_anyone_fighting() and migration.applicant == null and stories.pending.is_empty() and asleep + watch.guards() == villagers.size()


## ดึกแล้วและคนส่วนใหญ่หลับ เหลือแค่คนนอนดึกหรือคนตื่นก่อน
func is_winding_down() -> bool:
	return Rest.is_late(hour()) and raids.is_calm() and not expeditions.is_anyone_fighting() and migration.applicant == null and stories.pending.is_empty() and rest.sleeping() * 2 >= villagers.size()


## วันที่เท่าใดนับจากวันแรก
func day() -> int:
	return day_at(ticks)


func season() -> Seasons.Kind:
	return Seasons.of(day())


func _greet_season() -> void:
	var kind := {Seasons.Kind.WINTER: Memories.Kind.FIRST_SNOW, Seasons.Kind.SPRING: Memories.Kind.SPRING_CAME}
	if kind.has(season()):
		for villager in villagers:
			memories.record(villager, kind[season()])
	season_began.emit(season())


static func day_at(tick_number: int) -> int:
	return 1 + int((START_HOUR + tick_number * STEP * 24.0 / DAY_SECONDS) / 24.0)


func seconds_played() -> float:
	return simple.seconds if simple else ticks * STEP


func to_data() -> Dictionary:
	return {
		"ticks": ticks, "world": world.to_data(), "town": town.to_data(), "zones": zones.cells(),
		"villagers": villagers.map(func(v: Villager) -> Dictionary: return v.to_data()),
		"next_villager_id": _next_villager_id, "migration": migration.to_data(), "bonds": bonds.to_data(),
		"chronicle": chronicle.to_data(), "news": news.to_data(), "cut": regrowth.to_data(), "saplings": saplings.to_data(), "elder": elder.to_data(), "lookouts": lookouts.to_data(), "counsel": counsel.to_data(), "petitions": petitions.to_data(), "harvest": harvest.to_data(), "spoils": spoils.to_data(), "virtues": virtues.to_data(), "hunting": hunting.to_data(), "clamor": clamor.to_data(), "postings": postings.to_data(),
		"raids": raids.to_data(), "battle": battle.to_data(), "heroes": heroes.to_data(),
		"region": region.to_data(), "trade": trade.to_data(), "expeditions": expeditions.to_data(),
		"festival": festival.to_data(), "stories": stories.to_data(), "eras": eras.to_data(), "siege": siege.to_data(),
		"requests": requests.to_data(), "ruins": ruins.to_data(), "wages": wages.to_data(), "works": works.to_data(),
		"packs": packs.to_data(), "ramparts": ramparts.to_data(), "groundwork": groundwork.to_data(), "initiatives": initiatives.to_data(), "notices": notices.to_data(), "fitness": fitness.to_data(), "potions": potions.to_data(), "medicine": medicine.to_data(), "unlocks": unlocks.to_data(), "guild": guild.to_data(), "duels": duels.to_data(), "fog": fog.to_data(), "market": market.to_data(), "leases": leases.to_data(), "shops": shops.to_data(), "obsession": obsession.enabled, "freelance": minds.is_freelance, "exodus": exodus.to_data(), "pollution": pollution.to_data(), "sickness": sickness.to_data(), "fires": fires.to_data(), "shifts": shifts.to_data(), "discipline": discipline.to_data(), "sagas": sagas.to_data(),
		"simple_seconds": simple.seconds if simple else 0.0, "plot_works": simple.works.to_data() if simple and simple.works else {},
		"rng_seed": _rng.seed, "rng_state": _rng.state,
	}


static func from_data(data: Dictionary) -> Simulation:
	var sim := Simulation.new(data.world.size, 0, false, false, WorldMap.loaded(data.world) if WorldMap.is_wide(data.world.size) else null)
	# คนเริ่มเกมต้องออกก่อน ไม่อย่างนั้นการเปลี่ยนแผนที่จะไปยุ่งกับเส้นทางของเขา
	sim.villagers.clear()
	sim.world.load_data(data.world)
	sim.pathfinder.forget()
	sim.leisure.map_loaded()
	sim.water.map_loaded()
	sim.town.load_data(data.town)
	sim.zones.load_cells(data.zones)
	for saved: Dictionary in data.villagers:
		var villager := Villager.new()
		villager.load_data(saved)
		if villager.traits.is_empty():
			villager.traits = Traits.for_id(villager.id)
		if not saved.has("talent"):
			Minds.give(villager)
		if not saved.has("history"):
			Memories.restore_history(villager)
		sim.villagers.append(villager)
	sim.expeditions.load_data(data.get("expeditions", {}))
	# หมอกต้องมาก่อนจัดบ้าน เพราะคนที่ออกสำรวจยังมีบ้านอยู่
	sim.fog.load_data(data.get("fog", {}))
	Housing.settle(sim.town, sim.residents())
	sim._next_villager_id = data.next_villager_id
	sim.migration.load_data(data.migration)
	sim.bonds.load_data(data.get("bonds", {}))
	sim.regrowth.load_data(data.get("cut", {}))
	sim.saplings.load_data(data.get("saplings", {}))
	sim.elder.load_data(data.get("elder", {}))
	sim.lookouts.load_data(data.get("lookouts", {}))
	sim.ticks = data.ticks
	sim.raids.load_data(data.get("raids", {}), sim.ticks)
	sim.battle.load_data(data.get("battle", {}))
	sim.heroes.load_data(data.get("heroes", {}))
	sim.region.load_data(data.get("region", {}))
	sim.trade.load_data(data.get("trade", {}), sim.ticks)
	sim.festival.load_data(data.get("festival", {}))
	sim.counsel.load_data(data.get("counsel", {}))
	sim.petitions.load_data(data.get("petitions", {}))
	sim.harvest.load_data(data.get("harvest", {}))
	sim.spoils.load_data(data.get("spoils", {}))
	sim.virtues.load_data(data.get("virtues", {}))
	sim.hunting.load_data(data.get("hunting", []))
	sim.clamor.load_data(data.get("clamor", {}))
	sim.postings.load_data(data.get("postings", {}))
	sim.stories.load_data(data.get("stories", {}), sim.ticks)
	sim.eras.load_data(data.get("eras", {}))
	sim.siege.load_data(data.get("siege", {}))
	sim.requests.load_data(data.get("requests", {}))
	sim.ruins.load_data(data.get("ruins", {}))
	sim.wages.load_data(data.get("wages", {}))
	sim.works.load_data(data.get("works", {}))
	sim.packs.load_data(data.get("packs", {}))
	sim.ramparts.load_data(data.get("ramparts", {}))
	sim.groundwork.load_data(data.get("groundwork", {}))
	sim.initiatives.load_data(data.get("initiatives", {}), sim.ticks)
	sim.notices.load_data(data.get("notices", {}))
	sim.fitness.load_data(data.get("fitness", {}))
	sim.potions.load_data(data.get("potions", {}))
	sim.medicine.load_data(data.get("medicine", {}))
	sim.unlocks.load_data(data.get("unlocks", {}))
	sim.guild.load_data(data.get("guild", {}))
	sim.duels.load_data(data.get("duels", {}))
	sim.market.load_data(data.get("market", {}))
	sim.leases.load_data(data.get("leases", {}))
	sim.shops.load_data(data.get("shops", {}))
	sim.obsession.enabled = data.get("obsession", false)
	sim.minds.is_freelance = data.get("freelance", false)
	sim.exodus.load_data(data.get("exodus", {}))
	sim.pollution.load_data(data.get("pollution", {}))
	sim.sickness.load_data(data.get("sickness", {}))
	sim.fires.load_data(data.get("fires", {}))
	sim.shifts.load_data(data.get("shifts", {}))
	sim.discipline.load_data(data.get("discipline", {}))
	sim.memories.now = sim.ticks
	sim.chronicle.now = sim.ticks
	sim.news.load_data(data.get("news", {}))
	if data.has("chronicle"):
		sim.chronicle.load_data(data.chronicle)
	sim.sagas.load_data(data.get("sagas", {}))
	if sim.town.is_simple:
		sim.simple = SimpleTown.new(sim)
		sim.simple.seconds = data.simple_seconds
		if not data.get("plot_works", {}).is_empty():
			sim.simple.open_works(data.plot_works)
	# การสร้างเมืองใช้เลขสุ่มไปแล้ว จึงตั้งกลับเป็นลำดับสุดท้าย
	sim._rng.seed = data.rng_seed
	sim._rng.state = data.rng_state
	return sim


## ช่องในกรอบที่สั่งเก็บได้ ไม่รวมที่อยู่ในหมอก
func zone_cells(rect: Rect2i, kind: Goods.Kind) -> Array[Vector2i]:
	return zones.harvestable_in(rect, kind).filter(func(cell: Vector2i) -> bool: return fog.is_explored(cell) and (simple == null or simple.can_reach(cell)))


## สั่งเก็บของในกรอบ คนที่ว่างอยู่จะเลิกเดินเล่นแล้วมาทำทันที คืนจำนวนช่องที่เพิ่ม
func mark_zone(rect: Rect2i, kind: Goods.Kind) -> int:
	var added := zones.mark_cells(zone_cells(rect, kind))
	town.stock.request(kind)
	for villager in villagers:
		if villager.task == Villager.Task.NONE or villager.task in Leisure.TASKS:
			villager.drop_task()
	return added


## หาของที่ยังขาดสำหรับสร้างสิ่งนี้ แม้ของชนิดนั้นยังไม่ต่ำกว่าเป้า คืนสิ่งที่ขาด
func gather_for(cost: Dictionary[int, int]) -> Dictionary[int, int]:
	var missing := town.stock.missing(cost)
	for kind in missing:
		town.stock.request(kind)
	return missing


## สร้างอาคาร คนที่ว่างอยู่มาช่วยทันที คืน null ถ้าวางไม่ได้
func build(type: StringName, origin: Vector2i, turned := -1) -> Building:
	if type in BuildingTypes.PLOTS:
		return town.place_plot(type, origin, turned)
	var site := town.place_site(type, origin, turned)
	if site:
		call_builders()
	return site


## วางตรงไหนและเอียงเท่าไรก็ได้
func build_free(type: StringName, at: Vector2, heading: float, length := 0) -> Building:
	var site := town.place_free(type, at, heading, BuildingTypes.LABOR.get(type, 0.0), length)
	if site:
		call_builders()
	return site


## ระบายย่านบ้าน ป่าในย่านถูกสั่งโค่นให้ด้วย บ้านขึ้นเองเมื่อของพอ
func paint_homes(cells: Array[Vector2i]) -> Array[Vector2i]:
	var added := town.paint_homes(cells)
	works.erase(added)
	if added.any(town.is_water):
		# ซอยเหนือน้ำเดินได้ทันทีที่ระบาย
		pathfinder.rebuild(town)
		for villager in villagers:
			villager.map_changed(pathfinder)
	var trees := added.filter(func(cell: Vector2i) -> bool: return world.terrain_at(cell) == WorldMap.Terrain.FOREST)
	clearing.forget()
	if clearing.enabled:
		call_builders()
	elif not trees.is_empty():
		zones.mark_cells(trees)
	return added


## เรียกเมื่อระบายเสร็จหนึ่งครั้ง บ้านที่ของพอเริ่มทันที
func settle_homes() -> void:
	_grow_homes()


func _grow_homes() -> void:
	var before := town.sites().size()
	town.grow_homes()
	if town.sites().size() > before:
		call_builders()


## คนที่ว่างอยู่มาช่วยสร้างทันที
func call_builders() -> void:
	for villager in villagers:
		if villager.task == Villager.Task.NONE or villager.task in Leisure.TASKS:
			villager.drop_task()


## ย้ายไซต์ที่ยังไม่มีใครลงแรง คนที่กำลังเดินไปที่เดิมเลือกงานใหม่
func move_site(site: Building, at: Vector2, heading: float) -> bool:
	if not town.move_site(site, at, heading):
		return false
	for villager in villagers:
		if villager.task in Construction.TASKS and villager.work_building == site.id:
			villager.drop_task()
	call_builders()
	return true


## ย้ายแปลงของ SimpleTown คนในบ้านย้ายตามบ้าน
func move_plot(plot: Building, origin: Vector2i, turned := -1) -> bool:
	if not town.move_plot(plot, origin, turned):
		return false
	simple.strollers.follow_home(plot)
	return true


## ช่องที่พู่กันปรับที่ดินทำได้ ไม่รวมที่จ้างไว้แล้ว
func able_land(cells: Array[Vector2i], work: Earthworks.Work, base: int) -> Array[Vector2i]:
	return groundwork.able(cells, work, base)


## ช่องที่พู่กันปรับที่ดินทำได้ และเหตุผลถ้าทำไม่ได้เลย at คือช่องใต้เมาส์
func check_land(cells: Array[Vector2i], work: Earthworks.Work, base: int, at: Vector2i) -> Earthworks.Problem:
	var able := able_land(cells, work, base)
	if able.is_empty():
		return Earthworks.Problem.OK if groundwork.has(at) else Earthworks.check(town, at, work, base)
	if groundwork.enabled:
		return groundwork.check(able, work)
	return Earthworks.Problem.OK if town.stock.missing(Earthworks.cost_of(work, able.size())).is_empty() else Earthworks.Problem.CANT_AFFORD


## คนที่จ้างปรับเสร็จหนึ่งช่อง จ่ายไปแล้วตอนสั่ง
func shape_cell(cell: Vector2i, work: Earthworks.Work) -> Earthworks.Problem:
	var step := town.land_log.way_back(world, cell) if work == Earthworks.Work.RESTORE else work
	return _shape_land(func() -> Array[Vector2i]: return Earthworks.apply(town, [cell], step), {}, false)


## ปรับที่ดินทั้งแนวที่ระบาย ในเกมจริงเป็นการจ้างคนมาทำ (Groundwork) ทำเฉพาะช่องที่ทำได้ ถ้าเมืองจะถูกปิดทางเข้าออกทั้งหมดจะไม่ทำเลย
func work_land(cells: Array[Vector2i], work: Earthworks.Work, base: int) -> Earthworks.Problem:
	if work == Earthworks.Work.RESTORE and groundwork.cancel(cells) > 0:
		# ลบแผนที่ยังไม่ได้ทำก่อน ลบซ้ำอีกครั้งจึงจ้างคืนที่ดินเดิม
		return Earthworks.Problem.OK
	var able := able_land(cells, work, base)
	if able.is_empty():
		return Earthworks.check(town, cells[0], work, base) if not cells.is_empty() else Earthworks.Problem.NOT_HERE
	var cost := Earthworks.cost_of(work, able.size())
	if not town.stock.missing(cost).is_empty():
		return Earthworks.Problem.CANT_AFFORD
	if groundwork.enabled:
		return groundwork.order(able, work, base)
	return _shape_land(func() -> Array[Vector2i]:
		return Earthworks.restore(town, able) if work == Earthworks.Work.RESTORE else Earthworks.apply(town, able, work), cost)


## ย้อนการปรับที่ดินครั้งล่าสุด ได้ของที่ใช้ไปคืนครบ
func undo_land() -> Earthworks.Problem:
	return groundwork.undo() if groundwork.enabled else _step_land(false)


func redo_land() -> Earthworks.Problem:
	return groundwork.redo() if groundwork.enabled else _step_land(true)


func _step_land(is_redo: bool) -> Earthworks.Problem:
	var land := town.land_log
	if not (land.can_redo() if is_redo else land.can_undo()):
		return Earthworks.Problem.NOT_HERE
	var entry := land.latest(is_redo)
	var cost: Dictionary[int, int] = {}
	cost.assign(entry.cost)
	if is_redo and not town.stock.missing(cost).is_empty():
		return Earthworks.Problem.CANT_AFFORD
	var before := world.snapshot()
	var changed: Array[Vector2i] = []
	changed.assign(entry.before.keys())
	var had_way_in := _has_way_in()
	var problem := Earthworks.put(town, entry.before if is_redo else entry.after, entry.after if is_redo else entry.before)
	if problem != Earthworks.Problem.OK:
		return problem
	if not _keeps_way_in(before, changed, had_way_in):
		return Earthworks.Problem.WOULD_SHUT_IN
	if is_redo:
		town.stock.spend(cost)
	else:
		town.stock.give_back(cost)
		town.brooks.all.append_array(entry.brooks)
	land.move(is_redo)
	if is_redo:
		town.brooks.lose_near(changed)
	_tell_land(changed)
	return Earthworks.Problem.OK


func _shape_land(work: Callable, cost: Dictionary[int, int], can_step_back := true) -> Earthworks.Problem:
	var before := world.snapshot()
	var had_way_in := _has_way_in()
	var changed: Array[Vector2i] = work.call()
	if changed.is_empty():
		return Earthworks.Problem.IN_USE
	if not _keeps_way_in(before, changed, had_way_in):
		return Earthworks.Problem.WOULD_SHUT_IN
	town.stock.spend(cost)
	var brooks := town.brooks.all.duplicate()
	town.brooks.lose_near(changed)
	var lost: Array[Brooks.Brook] = []
	lost.assign(brooks.filter(func(brook: Brooks.Brook) -> bool: return brook not in town.brooks.all))
	town.land_log.add(world, before, changed, cost, lost, can_step_back)
	_tell_land(changed)
	return Earthworks.Problem.OK


## ที่ดินใหม่ปิดทางเข้าออกเมืองไหม ถ้าปิดก็คืนที่ดินเดิม
func _keeps_way_in(before: Array, changed: Array[Vector2i], had_way_in: bool) -> bool:
	pathfinder.look_again(changed)
	pathfinder.rebuild(town)
	if not had_way_in or _has_way_in():
		return true
	world.put_back(before)
	pathfinder.look_again(changed)
	pathfinder.rebuild(town)
	return false


func _tell_land(changed: Array[Vector2i]) -> void:
	# ภาพต้องได้ความสูงใหม่ก่อนทุกอย่างที่วาดตาม
	world.land_changed.emit(changed)
	zones.drop_spent(changed)
	_production.refresh()
	leisure.land_changed(changed)
	water.land_changed(changed)
	town.land_reshaped()


func _has_way_in() -> bool:
	var home := pathfinder.in_town(world.heart + Vector2i(3, 3))
	return world.edge_cells().any(func(cell: Vector2i) -> bool: return pathfinder.is_reachable(home, cell))


## วางของตกแต่งได้หรือไม่ ของขวัญจากเพื่อนบ้านต้องสนิทกันก่อนและจ่ายเป็นเหรียญ
func check_decor(type: StringName, cell: Vector2i) -> Town.BuildError:
	if Decor.GIFTS.has(type) and not region.is_close(Decor.GIFTS[type]):
		return Town.BuildError.NOT_CLOSE
	if world.in_bounds(cell) and town.is_hidden(cell):
		return Town.BuildError.IN_FOG
	var error := town.check_decor(type, cell)
	if error == Town.BuildError.OK and trade.coins < Decor.COINS.get(type, 0):
		return Town.BuildError.NO_COINS
	return error


func place_decor(type: StringName, cell: Vector2i, turned := -1) -> bool:
	return check_decor(type, cell) == Town.BuildError.OK and town.place_decor(type, cell, turned) and _pay_decor(type)


func place_decor_free(type: StringName, spot: Vector2, heading: float) -> bool:
	return check_decor(type, Vector2i(spot.round())) == Town.BuildError.OK and town.place_decor_free(type, spot, heading) and _pay_decor(type)


func _pay_decor(type: StringName) -> bool:
	if Decor.COINS.has(type):
		trade.earn(-Decor.COINS[type])
	return true


func accept_applicant() -> void:
	if migration.applicant:
		_welcome(migration.accept())


## หมายเลขที่คนใหม่คนถัดไปจะได้ หน้าตามาจากเลขนี้ ภาพของคนที่ยืนรอจึงตรงกับตัวจริง
func next_villager_id() -> int:
	return _next_villager_id


## รับคนที่มาโดยไม่ได้นัด แม้ยังไม่มีบ้านว่าง
func take_in() -> Villager:
	return _welcome(migration.stranger(residents()))


## คนใหม่เดินเข้ามาจากขอบแผนที่
func _welcome(person: Migration.Applicant) -> Villager:
	var home := pathfinder.in_town(world.heart + Vector2i(3, 3))
	var entrances: Array[Vector2i] = world.edge_cells().filter(
		func(cell: Vector2i) -> bool: return pathfinder.is_reachable(home, cell))
	var start := home if entrances.is_empty() else entrances[_rng.randi_range(0, entrances.size() - 1)]
	var villager := _add_villager(person.name, person.practice, person.traits, start)
	memories.record(villager, Memories.Kind.ARRIVED)
	if person.hero == -1:
		chronicle.add(Chronicle.Kind.ARRIVED, villager.name)
	else:
		heroes.raise(villager, person.hero as Heroes.Kind)
		heroes.settled += 1
		chronicle.add(Chronicle.Kind.WANDERER, villager.name)
	_settle()
	villager.walk_to(home, pathfinder)
	migration.note_newcomer(villager.id)
	villager_joined.emit(villager)
	return villager


## จัดบ้าน และจำว่าใครได้หรือเสียบ้าน
func _settle() -> void:
	var before := villagers.map(func(v: Villager) -> int: return v.home)
	Housing.settle(town, residents())
	for i in villagers.size():
		if before[i] == 0 or before[i] == villagers[i].home:
			continue
		var has_house := town.buildings[villagers[i].home].type == BuildingTypes.COTTAGE
		var was_at_hall := town.buildings.has(before[i]) and town.buildings[before[i]].type == BuildingTypes.TOWN_HALL
		if has_house and was_at_hall:
			memories.record(villagers[i], Memories.Kind.NEW_HOME)
		elif not has_house:
			memories.record(villagers[i], Memories.Kind.LOST_HOME)


## ทุกคนจำว่าหมู่บ้านไล่ภัยไปได้ หรือถูกบุก
func _on_raid_ended(kind: Foe.Kind, beaten: int, lost: Dictionary) -> void:
	var enemy := Foe.NAMES[kind]
	if beaten > 0:
		heroes.fame += 1
	var has_wounded := villagers.any(func(v: Villager) -> bool: return v.task == Villager.Task.DOWN)
	if not sagas.last.is_empty():
		# ศึกปราสาทมีบรรทัดของตัวเองแล้ว
		if not sagas.last.siege:
			chronicle.add(Chronicle.Kind.BATTLE, "%s ล้มได้ %d" % [Sagas.title(sagas.last), beaten], sagas.last)
	elif not lost.is_empty():
		var goods := " ".join(lost.keys().map(func(k: int) -> String: return "%s %d" % [Goods.NAMES[k], lost[k]]))
		chronicle.add(Chronicle.Kind.ROBBED, "%sเอา%s ไปจากคลัง" % [enemy, goods])
	elif beaten > 0:
		chronicle.add(Chronicle.Kind.RAID_WON, enemy)
	else:
		chronicle.add(Chronicle.Kind.RAIDED, enemy)
	for villager in villagers:
		if kind == Foe.Kind.THIEF:
			if not lost.is_empty():
				memories.record(villager, Memories.Kind.ROBBED)
		elif beaten > 0 and lost.is_empty() and not has_wounded:
			memories.record(villager, Memories.Kind.WON, enemy)
		else:
			memories.record(villager, Memories.Kind.RAIDED, enemy)


## เพื่อนเสียใจที่สุด รองลงมาคือคนบ้านหรือลานเดียวกัน
func _mourn(dead: Villager) -> void:
	var yard := town.yard_of(dead.home)
	for villager in villagers:
		var close := villager.home == dead.home and town.buildings[dead.home].type == BuildingTypes.COTTAGE \
			or yard != null and villager.home in yard.homes
		var bond := bonds.between(villager, dead)
		var kind := Memories.Kind.SAD_NEWS
		if bond >= Bonds.FRIEND:
			kind = Memories.Kind.LOST_FRIEND
		elif close and bond > Bonds.RIVAL:
			kind = Memories.Kind.LOST_NEIGHBOR
		memories.record(villager, kind, dead.name)


func _add_villager(villager_name: String, practice: Dictionary[int, int], traits: Array[int], cell: Vector2i) -> Villager:
	var villager := Villager.new()
	villager.id = _next_villager_id
	_next_villager_id += 1
	villager.name = villager_name
	villager.practice = practice
	villager.traits = traits
	Minds.give(villager)
	villager.position = Vector2(cell)
	villager.previous_position = villager.position
	villager.rest_time = _rng.randf_range(0.0, REST_MAX)
	villager.hunger = _rng.randf_range(0.0, 0.4)
	villagers.append(villager)
	return villager


## เดินเล่นแถวศาลากลางเมื่อไม่มีงาน
func wander(villager: Villager) -> void:
	var offset := Vector2i(
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS),
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS))
	# คนมีบ้านเดินเล่นแถวบ้านตัวเอง
	var middle: Vector2i = town.buildings[villager.home].origin if _rng.randf() < 0.6 else world.heart
	# ไม่ไปยืนเหยียบแปลงดอกไม้
	if town.decor_at(middle + offset) or not villager.walk_to(middle + offset, pathfinder) or not villager.is_walking():
		villager.rest_time = REST_MIN


## คิดเส้นทางและระบบอื่นที่ข้ามไว้ตอนเมืองยังไม่มีคน
func _catch_up() -> void:
	_is_behind = false
	pathfinder.is_asleep = false
	pathfinder.forget()
	pathfinder.rebuild(town)
	surroundings.refresh()
	surroundings.refresh_beauty()
	pollution.refresh()
	_settle()
	water.refresh()
	leisure.refresh()
	_production.refresh()


func _on_terrain_changed(cell: Vector2i) -> void:
	if town.is_clearing:
		return
	if simple and not SimpleTown.has_people:
		# ระบบของเกมเต็มไม่ได้เดินอยู่ ไม่ต้องคิดใหม่ทุกครั้งที่ตัดต้นไม้
		if world.terrain_at(cell) == WorldMap.Terrain.GRASS:
			regrowth.note_cut(cell, simple.clock())
		zones.drop_spent([cell] as Array[Vector2i])
		clearing.forget()
		town.tree_felled(cell)
		town.open_waiting(cell)
		simple.strollers.land_changed()
		return
	pathfinder.refresh_cost(town, cell)
	if world.terrain_at(cell) == WorldMap.Terrain.GRASS:
		regrowth.note_cut(cell, ticks)
	zones.clear(Rect2i(cell, Vector2i.ONE))
	clearing.forget()
	town.tree_felled(cell)
	town.open_waiting(cell)
	_production.refresh()
	_work.forget_cells()
	surroundings.refresh_near(cell)
	if Courts.matters(town, cell):
		_refresh_courts(town.quarter.has(cell))


## ป่าใกล้บ้านเปลี่ยน ที่ว่างตรงนั้นอาจกลายเป็นลานหรือหายไป
func _refresh_courts(is_planned: bool) -> void:
	var before := town.courts().in_the_way()
	town.quarter.replan()
	town.forget_courts()
	if town.courts().in_the_way() != before:
		town.brooks.cover(town)
		town.changed.emit()
	if is_planned:
		town.quarter.planned.emit()


func _on_town_changed() -> void:
	clearing.forget()
	_work.forget_cells()
	# เมืองที่ยังไม่มีคน ไม่มีใครใช้เส้นทางและระบบอื่น คิดครั้งเดียวตอนคนแรกมา วางของจึงไม่ค้าง
	if simple and (villagers.is_empty() or not SimpleTown.has_people):
		_is_behind = true
		return
	_is_behind = false
	pathfinder.rebuild(town)
	for villager in villagers:
		villager.map_changed(pathfinder)
		if villager.task == Villager.Task.NONE and town.decor_at(villager.cell()):
			villager.rest_time = 0.0
	surroundings.refresh()
	surroundings.refresh_beauty()
	pollution.refresh()
	_settle()
	battle.map_changed()
	raids.map_changed()
	trade.map_changed()
	requests.map_changed()
	duels.map_changed()
	guild.drop_cancelled()
	neighbors.drop_cancelled()
	rest.drop_cancelled()
	construction.drop_cancelled()
	leisure.refresh()
	leisure.drop_cancelled()
	water.refresh()
	water.drop_cancelled()
	heroes.drop_cancelled()
	crafts.drop_cancelled()
	tavern.drop_cancelled()
	shops.drop_cancelled()
	sickness.drop_cancelled()
	fires.drop_cancelled()
	obsession.drop_cancelled()
	festival.drop_cancelled()
	_production.refresh()
	_work.drop_cancelled()
