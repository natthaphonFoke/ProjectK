extends Node
## ควบคุมเกมทั้งหมด: เวลา และหน้าจอเมนู ยังไม่มีระบบบันทึก (T164)
## โหนด World เป็นภาพของเมือง เป็น 2D (view/world_2d.gd) หรือ 3D (view3d/world_3d.gd) ก็ได้

const MAP_SIZE := Vector2i(128, 128)
## เมืองที่เลือกวางเองได้โลกใบใหญ่ เห็นและวาดเฉพาะรอบกล้อง
const WIDE_SIZE := Vector2i(512, 512)
const MAP_SEED := 1
const TERRAIN_NAMES: Dictionary[int, String] = {
	WorldMap.Terrain.GRASS: "ทุ่งหญ้า",
	WorldMap.Terrain.FOREST: "ป่า",
	WorldMap.Terrain.ROCK: "หิน",
	WorldMap.Terrain.WATER: "น้ำ",
	WorldMap.Terrain.CLIFF: "หน้าผา",
	WorldMap.Terrain.SLOPE: "ทางลาด",
	WorldMap.Terrain.PEAK: "ภูเขา",
}

## ที่เก็บไฟล์ของระบบบันทึกเก่าที่เอาออกไปแล้ว
const OLD_SAVES := "user://saves"
## กดปิดเกมซ้ำภายในเวลานี้จึงออกจริง
const QUIT_MSEC := 8000
const SEASON_NEWS: Array[String] = [
	"ใบไม้ผลิมาแล้ว หิมะละลาย ชาวไร่ลงข้าวและผักรอบใหม่", "เข้าฤดูร้อน ข้าวและฟักทองโตไว",
	"ใบไม้ร่วง ไร่เปลี่ยนเป็นฟักทองกับแครอท ให้ผลมากที่สุดของปี เก็บอาหารและไม้ไว้ก่อนหิมะมาวันที่ %d", "หิมะแรกตกแล้ว ไร่พักดิน มีแต่ดินผักดีที่ปลูกกะหล่ำได้ ใช้ฟืนสองเท่า และหมาป่ามาบ่อยขึ้น"]
## หน้าแรก: กล้องหมุนกี่องศาต่อวินาที และใช้กี่วินาทีเลื่อนเข้าเมือง
const TITLE_SPIN := 2.5
const TITLE_SECONDS := 1.6
## ชี้อาคารนานเท่านี้ถือว่าอ่านคำแนะนำของชนิดนั้นแล้ว
const LEARN_SECONDS := 3.0

## เมืองที่จะใช้หลังเปิดฉากใหม่ (สลับแนวภาพ อพยพ) ว่างเปล่าคือเมืองใหม่
static var _next_data: Dictionary = {}
static var _started := false
static var _next_seed := MAP_SEED
static var _next_level := Raids.Level.NORMAL
## แผนที่ที่หน้าเลือกปั้นไว้แล้ว ใช้ต่อเลย ไม่ต้องปั้นซ้ำ
static var _next_world: WorldMap
## ปิดไว้เมื่อสคริปต์ทดสอบเปิดฉากนี้ตรงๆ
static var shows_title := true

var sim: Simulation
## วันที่ข้อความเรื่องคนไม่ยอมลุกไปทำงานขึ้นครั้งล่าสุด
var _nag_day := 0
## ชนิดอาคารที่เคยอ่านคำแนะนำแล้ว และชนิดที่กำลังชี้อยู่
var _known: Array = Settings.read("game", "tips_seen", [])
var _looked_at := &""
var _look_time := 0.0
var _quit_until := 0
## บอกเรื่องของที่รอจ่ายเงินครั้งแรกไปแล้ว
var _told_delivery := false
var _told_sale := false
## เธรดที่กำลังปั้นโลกใบใหญ่ ปกติว่าง
var _loader: Thread
var _pending_time := 0.0
## null เมื่อเข้าเมืองแล้ว
var _title: TitleScreen
var _music := Music.new()
## มุมกล้องของเมืองก่อนหน้าแรกเอาไปหมุน
var _town_view: Dictionary = {}

@onready var _world: Node = $World
@onready var _build: BuildController = $Build
@onready var _build_bar: BuildBar = $UI/BuildBar
@onready var _stock_bar: StockBar = $UI/StockBar
@onready var _town_menu: TownMenu = $UI/TownMenu
@onready var _speed_bar: SpeedBar = $UI/SpeedBar
@onready var _applicant_panel: ApplicantPanel = $UI/Left/ApplicantPanel
@onready var _messages: MessageLog = $UI/Messages
@onready var _news: Announcer = $UI/Announcer
@onready var _target_panel: TargetPanel = $UI/TargetPanel
@onready var _villager_panel: VillagerPanel = $UI/VillagerPanel
@onready var _work_panel: WorkPanel = $UI/WorkPanel
@onready var _person_panel: PersonPanel = $UI/Side/PersonPanel
var _job_board: JobBoard
@onready var _home_panel: HomePanel = $UI/Side/HomePanel
@onready var _modes: ModeBar = $UI/ModeBar
var _ring := HallRing.new()
@onready var _talk_panel: TalkPanel = $UI/TalkPanel
@onready var _hero_bar: HeroBar = $UI/Left/HeroBar
@onready var _alert: AlertPanel = $UI/Left/AlertPanel
@onready var _trade_panel: TradePanel = $UI/Left/TradePanel
@onready var _trip_cards: TripCards = $UI/Left/TripCards
@onready var _posting_panel: PostingPanel = $UI/PostingPanel
@onready var _fight_panel: FightPanel = $UI/FightPanel
@onready var _map_panel: WorldMapPanel = $UI/WorldMapPanel
@onready var _story_panel: StoryPanel = $UI/StoryPanel
var _duel_panel: DuelPanel
var _dock := NoticeDock.new()
var _counsel_panel := CounselPanel.new()
var _initiative_panel := InitiativePanel.new()
@onready var _clock: ClockPanel = $UI/Clock
@onready var _compass: Compass = $UI/Compass
@onready var _guide: GuidePanel = $UI/Side/GuidePanel
@onready var _info: HoverPanel = $UI/Info
var _plot_panel := PlotPanel.new()
var _purse_bar: PurseBar
## null ถ้าเมืองนี้ไม่มีระบบเงินของ SimpleTown
var _buy_panel: ProcurementPanel
var _folk_panel: FolkPanel
## ปรับขนาด ย่อ และเรียงหน้าหลังของหน้าต่าง null ในเกมเต็ม
var _desk: WindowDesk


func _init() -> void:
	Kit.install()


func _ready() -> void:
	add_child(Portraits.new())
	add_child(HomePictures.new())
	add_child(TownPictures.new())
	var data := _next_data
	_next_data = {}
	var on_title := shows_title and not _started
	if on_title and Settings.read("view", "full_screen", false):
		SettingsPanel.set_full_screen(true)
	if on_title:
		_drop_old_saves()
	var is_new := data.is_empty()
	get_tree().auto_accept_quit = false
	var loading: LoadingView
	if WorldMap.is_wide(map_size() if is_new else data.sim.world.size):
		loading = LoadingView.new()
		add_child(loading)
		await _make_town_aside(data, loading)
	else:
		sim = _make_town(data)
	_build.sim = sim
	_build.pick = _world.hovered_cell
	if _world.has_method(&"hovered_point"):
		_build.pick_point = _world.hovered_point
	_world.setup(sim, _build, data.get("info", {}))
	_build_bar.setup(_build)
	_modes.setup(_build, _build_bar)
	$UI.add_child(_ring)
	$UI.move_child(_ring, _modes.get_index())
	_ring.setup(_build)
	_stock_bar.setup(sim, _build)
	_info.side = $UI/Side
	_applicant_panel.setup(sim)
	_target_panel.setup(sim)
	_target_panel.storehouse_requested.connect(func() -> void:
		_target_panel.hide()
		_build.select_tool(BuildController.Tool.BUILDING, BuildingTypes.STOREHOUSE))
	_villager_panel.setup(sim)
	_person_panel.setup(sim)
	_villager_panel.person_chosen.connect(func(villager: Villager) -> void:
		_villager_panel.hide()
		_person_panel.open(villager, true))
	_work_panel.setup(sim)
	_work_panel.person_chosen.connect(func(villager: Villager) -> void:
		_work_panel.hide()
		_person_panel.open(villager, true))
	_stock_bar.money_pressed.connect(func() -> void: _work_panel.visible = not _work_panel.visible)
	_stock_bar.people_pressed.connect(func() -> void: _villager_panel.visible = not _villager_panel.visible)
	_stock_bar.store_pressed.connect(func() -> void: _target_panel.visible = not _target_panel.visible)
	_person_panel.watched.connect(_world.watch)
	_home_panel.setup(sim)
	$UI.add_child(_plot_panel)
	$UI.move_child(_plot_panel, _info.get_index() + 1)
	_plot_panel.setup(sim, _build)
	_plot_panel.chosen.connect(_world.choose)
	_plot_panel.move_requested.connect(_move_plot)
	_home_panel.chosen.connect(_world.choose)
	_home_panel.person_chosen.connect(func(villager: Villager) -> void:
		_home_panel.close()
		_person_panel.open(villager, true))
	var settings: SettingsPanel = $UI/SettingsPanel
	# สลับแนวภาพโดยเปิดฉากใหม่จากเมืองเดียวกัน มีเฉพาะตัวเกม 3D
	settings.can_choose_look = _world is World3DView
	settings.painted_chosen.connect(func(on: bool) -> void:
		Look.choose(on)
		_switch_to({"sim": sim.to_data(), "info": _world.view_state()}))
	_ring.cards[&"accept"].set_pressed_no_signal(sim.migration.auto_accept)
	_ring.cards[&"accept"].toggled.connect(func(on: bool) -> void:
		sim.migration.auto_accept = on
		_applicant_panel.show_auto(on))
	_applicant_panel.auto_changed.connect(func(on: bool) -> void: _ring.cards[&"accept"].button_pressed = on)
	_applicant_panel.person_chosen.connect(func(villager: Villager) -> void: _person_panel.open(villager, true))
	sim.villager_joined.connect(func(villager: Villager) -> void:
		if sim.simple:
			return
		_messages.post("%s ย้ายเข้ามาอยู่แล้ว  %s" % [villager.name, Traits.text(villager.traits)], Kit.GOOD, villager.cell(), "joined", "มีคนย้ายเข้ามาใหม่ %d คน"))
	sim.villager_died.connect(func(villager: Villager) -> void:
		_news.announce(Announcer.Kind.LOSS, "หมู่บ้านสูญเสียคนไป", "ลาก่อน %s" % villager.name, villager)
		_messages.post("%s %s" % [villager.name, "บาดเจ็บจนเสียชีวิต" if villager.health <= 0.0 else "อดอาหารจนเสียชีวิต"], Kit.BAD))
	$UI/Left.add_child(_dock)
	$UI/Left.move_child(_dock, _alert.get_index() + 1)
	_dock.setup(sim)
	var rescues := RescueCards.new()
	$UI/Left.add_child(rescues)
	$UI/Left.move_child(rescues, _alert.get_index() + 1)
	rescues.setup(sim)
	rescues.chosen.connect(func(helper: Villager) -> void: _person_panel.open(helper, true))
	var pings := EdgePings.new()
	$UI.add_child(pings)
	$UI.move_child(pings, 0)
	pings.setup(sim, _world.camera)
	pings.chosen.connect(func(villager: Villager) -> void: _world.look_at_cell(villager.cell()))
	_messages.setup(sim, _dock)
	_watch_raids()
	_watch_trade()
	_watch_requests()
	_watch_trips()
	_watch_fights()
	_watch_stories()
	_watch_eras()
	_watch_work()
	_fill_dock()
	sim.departures.warned.connect(func(villager: Villager) -> void:
		var causes := sim.memories.causes(villager).filter(func(cause: Dictionary) -> bool: return cause.effect < 0.0)
		_messages.note("%s คิดจะย้ายออก" % villager.name, "%s ทุกข์ใจจนคิดจะย้ายออก%s" % [villager.name, " เพราะ" + causes[0].text if causes else ""], Kit.WARN))
	sim.construction.finished.connect(func(building: Building) -> void:
		if building.type == BuildingTypes.RAMPART and sim.ramparts.was_mended:
			_messages.post("ซ่อมประตูกำแพงเสร็จแล้ว", Kit.GOOD, building.origin)
			return
		_messages.post("สร้าง%sเสร็จแล้ว" % BuildingTypes.NAMES[building.type], Kit.GOOD, building.origin, "built %s" % building.type, "สร้าง%sเสร็จ %%d หลัง" % BuildingTypes.NAMES[building.type]))
	sim.hearth.went_cold.connect(func(people: int) -> void:
		_messages.note("ไม้ไม่พอ คืนนี้หนาว %d คน" % people, "ไม้ไม่พอก่อไฟ คืนนี้มีคนนอนหนาว %d คน" % people, Kit.BLUE))
	sim.season_began.connect(func(season: Seasons.Kind) -> void:
		_messages.post(SEASON_NEWS[season] % Seasons.next_start(Seasons.Kind.WINTER, sim.day()) if "%d" in SEASON_NEWS[season] else SEASON_NEWS[season], Kit.TITLE))
	sim.villager_left.connect(func(villager: Villager) -> void:
		_messages.post("%s ย้ายออกจากหมู่บ้านแล้ว" % villager.name, Kit.BAD))
	_town_menu.setup()
	_town_menu.title_requested.connect(func() -> void:
		_started = false
		_switch_to({}))
	_town_menu.quit_requested.connect(func() -> void: get_tree().quit())
	var exodus := ExodusPanel.new()
	$UI.add_child(exodus)
	exodus.setup(sim)
	exodus.departed.connect(_leave_for_new_home)
	_town_menu.exodus_requested.connect(func() -> void:
		_town_menu.hide()
		exodus.open())
	sim.exodus.fallen.connect(func(left: int) -> void:
		_speed_bar.pause()
		_news.announce(Announcer.Kind.LOSS, "เมืองเหลือคนไม่พอแล้ว", "เหลือ %d คน" % left)
		exodus.open())
	var new_town: NewTownPanel = $UI/NewTownPanel
	new_town.setup(map_size())
	new_town.chosen.connect(_start_new_town)
	_town_menu.new_town_requested.connect(func() -> void:
		_town_menu.hide()
		new_town.show())
	if sim.simple and sim.simple.works:
		_watch_works()
	_watch_help()
	_dress_buttons()
	_watch_modes()
	_compass.pressed.connect(func() -> void:
		if _world is World3DView:
			_world.camera.yaw = GameCamera3D.HOME_YAW)
	if sim.simple:
		_leave_only_homes()
		_lay_desk()
	_music.sim = null if on_title else sim
	add_child(_music)
	if on_title:
		_show_title()
	elif data.get("info", {}).get("exodus", false):
		_speed_bar.pause()
		_news.announce(Announcer.Kind.ERA, "เริ่มต้นใหม่ด้วยกัน", "ที่ราบ%s" % sim.world.place_name())
	elif sim.simple:
		if is_new:
			_greet()
	elif shows_title and not Settings.read("game", "guide_done", false):
		_guide.start()
		$UI/Side/GoalPanel.muted = true
	_started = true
	if loading:
		loading.leave()


## ขนาดแผนที่ของเมืองใหม่
static func map_size() -> Vector2i:
	return WIDE_SIZE if SimpleTown.is_chosen else MAP_SIZE


## เมืองใหม่ถ้า data ว่าง ไม่แตะฉาก เรียกในเธรดได้
static func _make_town(data: Dictionary) -> Simulation:
	var made: Simulation
	if data.is_empty():
		var ready_world := _next_world if _next_world and _next_world.size == map_size() else null
		_next_world = null
		made = Simulation.new(map_size(), _next_seed, true, true, ready_world)
		made.raids.level = _next_level
		if not SimpleTown.is_chosen:
			made.town.begin_camp()
	else:
		made = Simulation.from_data(data.sim)
	if SimpleTown.is_chosen:
		made.go_simple()
		if data.is_empty():
			made.simple.clear_old_things()
			made.simple.start_town()
	else:
		made.go_live()
	if data.is_empty() and made.simple == null:
		made.virtues.bare_the_ore()
	return made


## ปั้นโลกใบใหญ่ในเธรด ระหว่างนั้นทุกอย่างใต้ฉากนี้หยุดรอ
func _make_town_aside(data: Dictionary, loading: LoadingView) -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	$UI.hide()
	loading.tell("ปั้นภูเขา แม่น้ำ และทะเล", 0.35)
	_loader = Thread.new()
	_loader.start(func() -> Simulation:
		var made := _make_town(data)
		loading.tell.call_deferred("ปูหญ้าและระบายสีพื้น", 0.92)
		if _world.has_method(&"think"):
			_world.think(made)
		return made)
	while _loader.is_alive():
		await get_tree().process_frame
	sim = _loader.wait_to_finish()
	_loader = null
	loading.tell("ปลูกต้นไม้", 0.97)
	# ให้ข้อความขึ้นก่อน ขั้นต่อไปหยุดจอครู่หนึ่ง
	for i in 2:
		await get_tree().process_frame
	$UI.show()
	process_mode = Node.PROCESS_MODE_INHERIT


## ปิดเกมหรือเปลี่ยนฉากระหว่างปั้นโลก ต้องรอเธรดก่อน
func _exit_tree() -> void:
	if _loader and _loader.is_started():
		_loader.wait_to_finish()


## เมืองที่มีแค่บ้านกับทาง: หน้าจอเหลือปุ่มสร้าง ปุ่มระบบ เข็มทิศ และข้อความ แผ่นอื่นยังอยู่แต่ซ่อนและไม่รับปุ่มลัด
func _leave_only_homes() -> void:
	var hidden: Array[Control] = [_stock_bar, _clock, $UI/Left, $UI/Side, _ring]
	if sim.simple.works:
		_speed_bar.stand_alone()
	else:
		hidden.append(_speed_bar)
	for part in hidden:
		part.hide()
		part.process_mode = Node.PROCESS_MODE_DISABLED
	if sim.simple.works:
		_purse_bar = PurseBar.new()
		$UI.add_child(_purse_bar)
		$UI.move_child(_purse_bar, _info.get_index())
		_purse_bar.setup(sim, _build)
		_purse_bar.people_pressed.connect(func() -> void: _toggle(_folk_panel))
		_purse_bar.goods_pressed.connect(func() -> void: _toggle(_buy_panel))
		sim.simple.works.finished.connect(func(plot: Building) -> void:
			_messages.reply("%s%sเสร็จแล้ว%s" % ["อัปเกรด" if plot.tier > 0 else "สร้าง", sim.town.name_of(plot), "" if plot.type != BuildingTypes.HOMESTEAD else " อยู่ได้ %d คนแล้ว" % Strollers.places_at(plot.tier) if plot.tier > 0 else " มีคนย้ายเข้ามาอยู่"], Kit.GOOD))


## เศรษฐกิจของ SimpleTown (T164): หน้ารับซื้อ รายชื่อชาวบ้าน และข่าวสั้นที่ไม่บังจอ
func _watch_works() -> void:
	_buy_panel = ProcurementPanel.new()
	_folk_panel = FolkPanel.new()
	for panel: PanelContainer in [_buy_panel, _folk_panel]:
		$UI.add_child(panel)
		$UI.move_child(panel, $UI/SettingsPanel.get_index())
	_buy_panel.setup(sim)
	_folk_panel.setup(sim)
	_plot_panel.buying_requested.connect(func() -> void:
		_buy_panel.show()
		_desk.raise(_desk.pane_of(_buy_panel)))
	var works := sim.simple.works
	works.cheques.changed.connect(func() -> void: _modes.cards[&"buy"].has_news = works.cheques.unpaid().any(func(batch: ChequeBatch) -> bool: return works.cheques.days_left(batch) <= 1))
	works.orders.delivered.connect(func(_who: Villager, order: BuyOrder, _units: int, _copper: int) -> void:
		if not _told_delivery:
			_told_delivery = true
			_messages.announce("%sเข้าคลังแล้ว ใช้ได้เลย ชาวบ้านได้เช็คเมือง จ่ายภายใน %d วันที่หน้ารับซื้อ" % [ResourceRegistry.name_of(order.resource_id), EconomyConfig.CHEQUE_DAYS], Kit.GOOD))
	works.orders.issued.connect(func(order: BuyOrder) -> void:
		var is_lost := works.crew.lacks_source(ResourceRegistry.kind_of(order.resource_id))
		_messages.announce("ออกใบสั่งซื้อ%s %d แล้ว%s" % [ResourceRegistry.name_of(order.resource_id), order.target_amount, " กดสร้าง แล้วลากพื้นที่ให้ชาวบ้านไปเก็บด้วย" if is_lost else " ชาวบ้านกำลังไปเก็บ"], Kit.WARN if is_lost else Kit.GOOD))
	works.orders.completed.connect(func(order: BuyOrder) -> void: _messages.announce("ใบสั่งซื้อ%s %d ครบแล้ว" % [ResourceRegistry.name_of(order.resource_id), order.target_amount], Kit.GOOD))
	works.cheques.settled.connect(func(batch: ChequeBatch) -> void: _messages.announce("จ่ายเช็คค่า%s #%d แล้ว %s" % [ResourceRegistry.name_of(batch.resource_id), batch.batch_id, Currency.text(batch.total_issued_copper)], Kit.GOOD))
	works.shops.sold.connect(func(_shop: String, _who: int, _coin: int, _cheque: int) -> void:
		if not _told_sale:
			_told_sale = true
			_messages.announce("ชาวบ้านมาซื้อของที่ตลาดแล้ว คลิกที่ตลาดเพื่อรับเงิน", Kit.GOOD))
	works.shops.collected.connect(func(_shop: String, copper: int) -> void: _messages.announce("รับรายได้ร้านค้า %s เข้าเงินเมือง" % Currency.text(copper), Kit.GOOD))
	var banner := StrikeBanner.new()
	$UI.add_child(banner)
	$UI.move_child(banner, _info.get_index())
	banner.setup(works.cheques)
	banner.pressed.connect(_plot_panel.buying_requested.emit)
	# เร่งเวลาอยู่ก็กลับมาปกติเองเมื่อมีเช็คต้องจ่ายวันนี้ หรือเริ่มหยุดงาน
	works.days.day_changed.connect(func(_day: int) -> void:
		var last := works.cheques.unpaid().filter(func(batch: ChequeBatch) -> bool: return works.cheques.days_left(batch) == 0).size()
		if last > 0:
			_speed_bar.slow_down()
			_messages.announce("เช็ค %d ใบครบกำหนดวันนี้ จ่ายก่อนหมดวัน" % last, Kit.WARN))
	works.cheques.strike_changed.connect(func(is_on: bool) -> void:
		if is_on:
			_speed_bar.slow_down()
		_messages.call_drop = 40.0 if is_on else 0.0
		_messages.announce("เริ่มหยุดงานแล้ว ความไว้ใจจะลดทุกวันจนกว่าจะจ่ายเช็คที่เกินกำหนด" if is_on else "จ่ายครบแล้ว ชาวบ้านกลับมาทำงาน", Kit.BAD if is_on else Kit.GOOD))
	works.crew.discovered.connect(func(who: Villager, work: Knacks.Work) -> void:
		_modes.cards[&"folk"].has_news = not _folk_panel.visible
		_messages.announce(Knacks.news(who, work), Kit.GOOD))
	_folk_panel.visibility_changed.connect(func() -> void: _modes.cards[&"folk"].has_news = false)
	works.urgent.hired.connect(func(count: int, copper: int) -> void:
		var coming := works.crew.rushing_to(works.urgent.cells.keys())
		_messages.announce("จ้างด่วน %d ช่อง จ่าย %s %s" % [count, Currency.text(copper), "คนว่างกำลังไป" if coming > 0 else "ตอนนี้ไม่มีใครว่าง คนที่ทำงานเสร็จก่อนจะไปทันที"], Kit.GOOD if coming > 0 else Kit.WARN))
	works.urgent.refused.connect(func(lacking: int) -> void: _messages.announce("เงินไม่พอจ้างด่วน ขาดอีก %s" % Currency.text(lacking), Kit.BAD))
	works.urgent.finished.connect(func() -> void: _messages.announce("งานด่วนเสร็จแล้ว", Kit.GOOD))


## หน้าต่างของ SimpleTown เปิดพร้อมกันได้ ปรับขนาดได้ และย่อเป็นวงกลมได้ (T165)
func _lay_desk() -> void:
	_desk = WindowDesk.new()
	$UI.add_child(_desk)
	var parts: Array[Control] = [_desk, _build_bar, _plot_panel, $UI/SettingsPanel, $UI/HelpPanel, $UI/NewTownPanel, _town_menu]
	parts.append_array(_own_windows())
	# เรียงติดกันเหนือปุ่มของจอ ใต้ข้อความ วงกลมที่ย่อไว้อยู่ใต้หน้าต่าง
	for part in parts:
		$UI.move_child(part, $UI/WorldMapPanel.get_index() - 1)
	_desk.add("book", _build_bar.book(), _modes.choose.bind(ModeBar.Mode.BUILD), _modes.choose.bind(ModeBar.Mode.VIEW), _build_bar.stretch_book)
	_desk.add("plot", _plot_panel, Callable(), _plot_panel.close, Callable(), func() -> Array:
		var id := _plot_panel.plot.id if _plot_panel.plot else 0
		return [_plot_panel.title(), _plot_panel.picture(), _open_plot_of.bind(id), "plot %d" % id])
	_desk.add("settings", $UI/SettingsPanel)
	_desk.add("help", $UI/HelpPanel)
	_desk.add("new_town", $UI/NewTownPanel)
	_desk.add("town", _town_menu)
	if _buy_panel:
		_desk.add("buy", _buy_panel, Callable(), Callable(), _buy_panel.stretch)
		_desk.add("folk", _folk_panel, Callable(), Callable(), _folk_panel.stretch)
	# สมุดที่เปิดอยู่บานเดียว ModeBar ปิดเองเมื่อกด Esc
	_modes.has_window = func() -> bool: return _desk.panes.any(func(pane: WindowDesk.Pane) -> bool: return pane.key != "book" and pane.is_shown())
	sim.town.changed.connect(func() -> void: _desk.forget(func(key: String) -> bool: return key.begins_with("plot ") and not sim.town.buildings.has(key.to_int())))


func _open_plot_of(id: int) -> void:
	_open_plot(sim.town.buildings.get(id))


func _open_plot(plot: Building) -> void:
	_plot_panel.open(plot)
	if _plot_panel.visible and _desk:
		_desk.raise(_desk.pane_of(_plot_panel))


## เปิดหรือปิดหน้าต่าง ใน SimpleTown ถ้าถูกบังอยู่จะดึงมาหน้าสุดก่อน
func _toggle(window: Control) -> void:
	if _desk:
		_desk.toggle(window)
	else:
		window.visible = not window.visible


## ปุ่มในโหมดต่างๆ แต่ละปุ่มเปิดหน้าต่างของตัวเอง เกมเต็มเปิดได้ทีละหน้าต่าง
func _dress_buttons() -> void:
	var windows: Dictionary[StringName, Control] = {
		&"map": _map_panel, &"people": _villager_panel, &"targets": _target_panel, &"work": _work_panel, &"settings": $UI/SettingsPanel, &"help": $UI/HelpPanel, &"town": _town_menu}
	if _buy_panel:
		windows[&"buy"] = _buy_panel
		windows[&"folk"] = _folk_panel
	for name in windows:
		var card: ToolCard = _ring.cards[name] if _ring.cards.has(name) else _modes.cards[name]
		var window := windows[name]
		card.pressed.connect(_toggle.bind(window))
		window.visibility_changed.connect(func() -> void:
			card.is_picked = window.visible
			if window.visible and _desk == null:
				_ring.close()
				for other: Control in windows.values():
					if other != window:
						other.hide()
				$UI/NewTownPanel.hide()
				_posting_panel.hide()
				_fight_panel.hide()
				_talk_panel.hide()
				if window != _map_panel:
					_person_panel.close()
					_plot_panel.close()
					_home_panel.close())
		if window.has_signal(&"closed"):
			window.connect(&"closed", window.hide)


## แต่ละโหมดเห็นเฉพาะของที่ใช้ ชมเมืองเห็นแต่ภาพ
func _watch_modes() -> void:
	_modes.has_window = func() -> bool: return _windows().any(func(window: Control) -> bool: return window.visible)
	_modes.cards[&"home"].pressed.connect(_world.go_home)
	_ring.cards[&"team"].pressed.connect(_open_team)
	_ring.cards[&"chief"].pressed.connect(_talk_to_chief)
	_ring.anchor = func() -> Vector2:
		var hall := sim.town.building_at(sim.town.hall_cells()[0])
		return (_world as World3DView).screen_spot(hall) if _world is World3DView and hall else _ring.size / 2.0
	_talk_panel.visibility_changed.connect(func() -> void: NameTags.is_talking = _talk_panel.visible)
	_ring.opened.connect(func() -> void:
		_close_windows(null)
		_person_panel.close()
		_home_panel.close()
		_modes.choose(ModeBar.Mode.VIEW))
	_talk_panel.setup(sim)
	_talk_panel.look_requested.connect(_world.look_at_cell)
	_talk_panel.details_requested.connect(func(villager: Villager) -> void:
		_talk_panel.close()
		_person_panel.open(villager, true))
	_speed_bar.nook = _clock
	_modes.mode_changed.connect(_dress_mode)
	_dress_mode()
	var parts: Array[Control] = [_clock, _speed_bar, _stock_bar, $UI/Left, $UI/Side, _compass, _modes, _info]
	var fade := IdleFade.new(parts, func() -> bool:
		return _modes.mode == ModeBar.Mode.VIEW and not _ring.is_open and not _modes.has_window.call() and _person_panel.person == null and not _home_panel.visible and not _guide.visible and not _alert.visible and not _dock.is_busy())
	add_child(fade)
	HudRoom.parts.assign(parts.filter(func(part: Control) -> bool: return part not in [_modes, _info, $UI/Left, $UI/Side]) + $UI/Left.get_children() + $UI/Side.get_children() + _modes.cards.values())
	($UI/SettingsPanel as SettingsPanel).fade_chosen.connect(func(on: bool) -> void: fade.is_on = on)


func _dress_mode() -> void:
	_hero_bar.visible = _modes.mode == ModeBar.Mode.ADVENTURE
	NameTags.is_quiet = _modes.mode == ModeBar.Mode.BUILD
	NameTags.is_adventure = _modes.mode == ModeBar.Mode.ADVENTURE
	($UI/Side/GoalPanel as GoalPanel).fold()
	if _modes.mode != ModeBar.Mode.VIEW:
		_ring.close()
		if _talk_panel.visible:
			_talk_panel.close()


func _talk_to(villager: Villager) -> void:
	_close_windows(_talk_panel)
	_ring.close()
	_person_panel.close()
	_home_panel.close()
	_talk_panel.open(villager)


## หัวหน้ามีเรื่องรออยู่ก็เปิดใบเรื่อง ไม่มีก็คุยกันเฉยๆ
func _talk_to_chief() -> void:
	var chief := sim.elder.head()
	if _counsel_panel.visible or _initiative_panel.visible or not sim.counsel.top().is_empty():
		_dock.open(&"chief")
	elif chief:
		_talk_to(chief)
	else:
		_messages.reply("ยังไม่มีหัวหน้า ชาวบ้านจะเลือกกันเองเมื่อรู้จักกันมากพอ", Kit.TITLE)


## ย้ายแผ่นของแต่ละเรื่องเข้าไปอยู่หลังวงกลม
func _fill_dock() -> void:
	var away := AwayPanel.new()
	away.setup(sim)
	away.search_requested.connect(_posting_panel.open_search)
	var news := NewsPanel.new()
	news.setup(sim)
	news.look_requested.connect(_world.look_at_cell)
	_trip_cards.skips_easy = true
	NoticeTopics.build(_dock, $UI, sim, {&"counsel": _counsel_panel, &"initiative": _initiative_panel, &"story": _story_panel, &"duel": _duel_panel,
		&"requests": $UI/Side/RequestPanel, &"trade": _trade_panel, &"applicant": _applicant_panel, &"trips": _trip_cards, &"away": away, &"news": news})


## ไปสู้กับพวกที่บุกมาก่อน ไม่มีก็ฝูงที่พักอยู่นอกหมู่บ้าน
func _open_team() -> void:
	if _has_seen_foe():
		_ring_bell()
	elif not sim.packs.seen().is_empty():
		_posting_panel.open_pack(sim.packs.seen()[0])


## เรียกคนกล้ามาสู้ภัยในเมือง ไม่ต้องเลือกทีละคน
func _ring_bell() -> void:
	var people := sim.postings.ring_bell()
	if people:
		_messages.reply("ตีระฆังแล้ว %s วิ่งมาสู้" % ", ".join(people.slice(0, 4).map(func(who: Villager) -> String: return who.name)) + (" และอีก %d คน" % (people.size() - 4) if people.size() > 4 else ""), Kit.TITLE)
	elif _has_seen_foe():
		_messages.reply("ตีระฆังแล้ว แต่ไม่มีใครสู้ไหวเลย", Kit.BAD)


func _has_seen_foe() -> bool:
	return sim.raids.foes.any(func(enemy: Foe) -> bool: return enemy.spotted)


## จุดแดงบอกว่าโหมดไหนมีเรื่องรออยู่ และปุ่มที่ใช้ได้หรือยังใช้ไม่ได้
func _refresh_modes() -> void:
	var has_foe := _has_seen_foe()
	var has_pack := not sim.packs.seen().is_empty()
	var team := _ring.cards[&"team"]
	team.set_locked(not has_foe and not has_pack)
	team.tooltip_text = "เรียกคนไปสู้\n%s" % ("ตีระฆังเรียกคนกล้ามาสู้พวกที่บุกมา" if has_foe else "ติดประกาศหาคนไปไล่ฝูงนอกหมู่บ้าน" if has_pack else "ตอนนี้ไม่มีศัตรู")
	var trips := sim.expeditions.trips
	_ring.cards[&"map"].has_news = trips.any(func(trip: Trip) -> bool: return trip.state == Trip.State.STRANDED)
	_ring.cards[&"post"].has_news = has_foe or has_pack or _ring.cards[&"map"].has_news
	_ring.cards[&"chief"].has_news = not sim.counsel.top().is_empty()
	_ring.cards[&"work"].has_news = sim.villagers.any(func(who: Villager) -> bool: return who.unpaid > 0)
	_ring.cards[&"care"].has_news = _ring.cards[&"work"].has_news


func _show_title() -> void:
	_speed_bar.pause()
	$UI.hide()
	_town_view = _world.view_state()
	_title = TitleScreen.new()
	add_child(_title)
	_title.setup(map_size())
	_title.play_requested.connect(_leave_title)
	_title.new_town_requested.connect(_start_new_town)
	_title.quit_requested.connect(_quit)
	if _world is World3DView:
		_world.camera.pitch = 24.0
		_world.camera.distance = 46.0
		_world.camera.focus = _world.camera.home
		# เมืองอยู่ขวาของปุ่ม
		_world.camera.h_offset = -7.0
		_world.camera.snap()


func _leave_title() -> void:
	_title.queue_free()
	_title = null
	_music.sim = sim
	$UI.show()
	if _world is World3DView:
		var camera: GameCamera3D = _world.camera
		var view: Dictionary = _town_view.camera3d
		var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(camera, "yaw", view.yaw + 360.0 * roundf((camera.yaw - view.yaw) / 360.0), TITLE_SECONDS)
		tween.tween_property(camera, "pitch", view.pitch, TITLE_SECONDS)
		tween.tween_property(camera, "distance", view.distance, TITLE_SECONDS)
		tween.tween_property(camera, "focus", view.focus, TITLE_SECONDS)
		tween.tween_property(camera, "h_offset", 0.0, TITLE_SECONDS)
	if sim.simple:
		_speed_bar.resume()
		_greet()
	else:
		_messages.reply("กดเว้นวรรคเพื่อเดินเวลาต่อ", Kit.GOOD)


## คำแรกของเมืองใหม่ บอกว่าเริ่มจากอะไร
func _greet() -> void:
	if sim.simple.works:
		_messages.reply("มีชาวบ้าน %d คนกับเงิน %s เริ่มจากกดรับซื้อเพื่อสั่งไม้หรือหิน แล้วกดสร้าง ลากพื้นที่ให้ไปเก็บ" % [sim.villagers.size(), Currency.text(sim.trade.coins)], Kit.GOOD)
	else:
		_messages.reply("กดปุ่มสร้างข้างล่าง แล้วเลือกของที่จะวาง", Kit.GOOD)


func _start_new_town(map_seed: int, level: Raids.Level) -> void:
	_next_seed = map_seed
	_next_level = level
	_next_world = null
	if MapFinder.found and MapFinder.found_seed == map_seed and MapFinder.found.is_vast():
		_next_world = MapFinder.found
		MapFinder.found = null
		MapFinder.found_seed = 0
	_switch_to({})


## พาคนที่เหลือไปเริ่มเมืองใหม่ กลับมาเมืองเก่าไม่ได้
func _leave_for_new_home() -> void:
	var fresh := sim.exodus.found(MAP_SIZE, MapFinder.find(MAP_SIZE, randi_range(1, 1000000), true, true))
	_switch_to({"sim": fresh.to_data(), "info": {"exodus": true}})


func _watch_help() -> void:
	var help: HelpPanel = $UI/HelpPanel
	help.setup()
	_guide.setup(sim, _build_bar, _world, _person_panel, _build)
	help.guide_requested.connect(func() -> void:
		_guide.start()
		$UI/Side/GoalPanel.muted = true)
	_guide.finished.connect(func() -> void: $UI/Side/GoalPanel.muted = false)


func _watch_trade() -> void:
	_trade_panel.setup(sim)
	_trade_panel.look_requested.connect(_world.look_at_cell)
	sim.trade.arrived.connect(func(place: Region.Place) -> void:
		_messages.post("พ่อค้าจาก%sมาถึงศาลากลางแล้ว" % Region.NAMES[place], Kit.TITLE))
	sim.trade.left.connect(func(place: Region.Place) -> void:
		_messages.post("พ่อค้าจาก%sเดินทางกลับแล้ว" % Region.NAMES[place], Kit.TITLE))


## งานประจำ ค่าจ้าง และเรื่องที่ชาวบ้านคิดทำเอง
func _watch_work() -> void:
	sim.works.planned.connect(func(who: Villager, building: Building) -> void:
		_messages.post("%s ขอเปิด%sในย่านงาน" % [who.name, BuildingTypes.NAMES[building.type]], Kit.TITLE))
	sim.works.opened.connect(func(who: Villager, building: Building) -> void:
		_news.announce(Announcer.Kind.SUCCESS, "ร้านใหม่ในย่านงาน", "%sของ%s" % [BuildingTypes.NAMES[building.type], who.name], who))
	sim.wages.paid.connect(func(book: Dictionary) -> void:
		if book.unpaid > 0:
			_messages.post("เงินเมืองไม่พอ มี %d คนได้ค่าจ้างไม่ครบ" % book.unpaid, Kit.BAD)
		elif book.wages > 0:
			_messages.post("จ่ายค่าจ้าง %d คน %d เหรียญ เก็บภาษีได้ %d" % [book.workers, book.wages, book.tax + book.homes], Kit.SOFT)
		if book.get("soup", 0) > 0:
			_messages.note("คนเงินหมดกินหม้อรวม %d คน" % book.soup, "วันนี้มีคนเงินหมดกินข้าวต้มหม้อรวม %d คน" % book.soup, Kit.WARN))
	sim.discipline.nagged.connect(func(idler: Villager, by: Villager, gets_up: bool) -> void:
		# วันละเรื่องพอ ที่เหลือเห็นได้จากไอคอนบนหัว
		if not gets_up and _nag_day != sim.day():
			_nag_day = sim.day()
			_messages.post("%s เรียก%sไปช่วยงาน แต่ยังไม่ยอมลุก" % [by.name, idler.name], Kit.WARN))
	sim.wages.home_improved.connect(func(_home: Building, by: Villager) -> void:
		_messages.post("%s เก็บเงินแต่งบ้านเองจนงามขึ้น" % by.name, Kit.GOOD, by.cell(), "pretty", "แต่งบ้านเองจนงามขึ้น %d หลัง"))
	sim.growth.grew.connect(func(homes: Array[Building]) -> void:
		_messages.post("บ้านริมถนน %d หลังต่อเติมสูงขึ้น อยู่ได้เพิ่ม %d คน" % [homes.size(), homes.reduce(func(sum: int, home: Building) -> int: return sum + HomeGrowth.places(home.area()), 0)], Kit.GOOD))
	sim.minds.scolded.connect(func(idler: Villager, by: Villager) -> void:
		_messages.post("%s ว่า%s เรื่องไม่ช่วยงาน" % [by.name, idler.name], Kit.WARN))
	sim.minds.reformed.connect(func(who: Villager) -> void:
		_messages.post("%s ลุกมาช่วยงานจนเพื่อนบ้านยอมรับแล้ว" % who.name, Kit.GOOD))


## เลือกที่ใหม่ให้ของที่ชาวบ้านหรือหัวหน้าเสนอ เวลาหยุดรอจนกว่าจะตอบ
func _move_proposal(item: Dictionary) -> void:
	if item.is_empty():
		return
	sim.initiatives.is_held = true
	if item.cell != Town.NOWHERE:
		_world.look_at_cell(item.cell)
	var type := Decor.WELL if not item.has("topic") and int(item.kind) == Initiatives.Kind.WELL else StringName(item.target)
	_build.start_move(type, func(at: Vector2, yaw: float) -> void: sim.initiatives.move_to(item, at, yaw),
		func(at: Vector2, yaw: float) -> Town.BuildError:
			var error := sim.initiatives.problem_of(item.merged({"at": at, "yaw": yaw, "cell": Vector2i(at.round())}, true))
			return Town.BuildError.OK if error == Town.BuildError.CANT_AFFORD else error)


## ย้ายไซต์ที่ยังไม่มีใครลงแรง
func _move_site(site: Building) -> void:
	_build.start_move(site.type, func(at: Vector2, yaw: float) -> void:
			if sim.move_site(site, at, yaw):
				_messages.reply("ย้ายที่สร้าง%sแล้ว" % BuildingTypes.NAMES[site.type], Kit.SOFT),
		func(at: Vector2, yaw: float) -> Town.BuildError: return sim.town.check_move(site, at, yaw))


## ย้ายบ้านหรืออาคารของ SimpleTown วางแล้วการ์ดเปิดกลับมา
func _move_plot(plot: Building) -> void:
	_build.start_move_plot(plot, func(is_moved: bool) -> void:
		if is_moved:
			_messages.reply("ย้าย%sแล้ว" % sim.town.name_of(plot), Kit.GOOD)
		_plot_panel.open(plot))


## เรื่องที่หัวหน้าหมู่บ้านคัดกรองมาแล้ว
func _watch_counsel() -> void:
	var panel := _counsel_panel
	panel.setup(sim)
	panel.look_requested.connect(_world.look_at_cell)
	panel.move_requested.connect(_move_proposal)
	sim.counsel.met.connect(func(who: Villager) -> void:
		_messages.post("%s ไปคุยกับพ่อค้าแทนทั้งหมู่บ้าน" % who.name, Kit.SOFT))
	sim.counsel.raised.connect(func(card: Dictionary) -> void:
		if card.kind == Counsel.Kind.URGENT:
			_speed_bar.slow_down())
	sim.counsel.settled.connect(func(card: Dictionary, choice: Counsel.Choice, by_self: bool) -> void:
		var text := CounselPanel.result_text(card, choice, by_self)
		if text:
			if not by_self:
				_messages.reply(text, Kit.GOOD if choice == Counsel.Choice.YES else Kit.WARN)
			_messages.post(text, Kit.GOOD if choice == Counsel.Choice.YES else Kit.WARN))


func _watch_requests() -> void:
	var panel: RequestPanel = $UI/Side/RequestPanel
	panel.setup(sim)
	sim.requests.arrived.connect(func(request: Dictionary) -> void:
		_messages.post("%sขอ%s %d ให้ %d เหรียญ" % [Region.NAMES[request.place], Goods.NAMES[request.kind], request.amount, request.coins], Kit.TITLE))
	sim.requests.filled.connect(func(request: Dictionary) -> void:
		_messages.post("ส่ง%sให้%sแล้ว ได้ %d เหรียญ" % [Goods.NAMES[request.kind], Region.NAMES[request.place], request.coins], Kit.GOOD))
	sim.region.became_close.connect(func(place: Region.Place) -> void:
		_news.announce(Announcer.Kind.SUCCESS, "ไมตรีเต็มเปี่ยม", "เป็นเมืองพี่เมืองน้องกับ%s" % Region.NAMES[place])
		_messages.post("★ เป็นเมืองพี่เมืองน้องกับ%sแล้ว! สั่ง%sมาวางได้ที่หมวดของขวัญ" % [Region.NAMES[place], Decor.NAMES[Decor.GIFTS.find_key(place)]], Kit.TITLE))
	sim.requests.missed.connect(func(request: Dictionary) -> void:
		_messages.post("ส่ง%sให้%sไม่ทัน ไมตรีลดลง" % [Goods.NAMES[request.kind], Region.NAMES[request.place]], Kit.BAD))


func _watch_trips() -> void:
	_map_panel.setup(sim)
	var trips := sim.expeditions
	var update := func() -> void:
		_ring.cards[&"map"].tooltip_text = "แผนที่โลก (M)" + ("" if trips.trips.is_empty() else "\nมี %d กลุ่มอยู่ข้างนอก" % trips.trips.size())
	trips.changed.connect(update)
	update.call()
	trips.set_out.connect(func(trip: Trip) -> void:
		_messages.post("%sออกเดินทางแล้ว" % _trip_name(trip), Kit.TITLE))
	trips.sold.connect(func(trip: Trip, coins: int) -> void:
		_messages.post("ขายของที่%sได้ %d เหรียญ กำลังกลับ" % [Region.NAMES[trip.place], coins], Kit.GOOD))
	trips.ambushed.connect(func(trip: Trip) -> void:
		_messages.post("%sถูกโจรดักกลางทาง!" % _trip_name(trip), Kit.BAD))
	trips.fought.connect(func(trip: Trip) -> void:
		if trip.has_won:
			if _fight_panel.trip() != trip:
				_news.announce(Announcer.Kind.SUCCESS, _trip_name(trip), "ชนะ%sแล้ว" % Foe.NAMES[trip.foe_kind])
			_messages.post("%sชนะ%s!" % [_trip_name(trip), Foe.NAMES[trip.foe_kind]], Kit.GOOD)
			var story: Dictionary = sim.chronicle.entries[-1].get("story", {})
			if trip.kind != Trip.Kind.TRADE and not story.is_empty():
				_praise(story, sim.sagas.champion)
		elif trip.state != Trip.State.STRANDED:
			_messages.post("%sสู้ไม่ไหว กำลังถอยกลับ" % _trip_name(trip), Kit.BAD))
	trips.got_stranded.connect(func(trip: Trip) -> void:
		_speed_bar.slow_down()
		_messages.note("%sล้มหมดแล้ว" % _trip_name(trip), "%sล้มหมดแล้ว! เปิดแผนที่โลกแล้วส่งคนไปช่วยให้ทัน" % _trip_name(trip), Kit.BAD))
	trips.lost.connect(func(villager: Villager) -> void:
		_messages.post("ไม่มีใครไปช่วย %s ทัน" % villager.name, Kit.BAD))
	trips.returned.connect(func(trip: Trip) -> void:
		if trip.kind == Trip.Kind.HUNT:
			# อยู่ใกล้เมือง ใบรายงานบอกครบแล้ว
			return
		var brought := PackedStringArray(["%d เหรียญ" % trip.coins] if trip.coins > 0 else [])
		for goods in trip.cargo:
			brought.append("%s %d" % [Goods.NAMES[goods], trip.cargo[goods]])
		_messages.post("%sกลับถึงเมืองแล้ว%s" % [_trip_name(trip), " ได้ " + " ".join(brought) if brought else ""], Kit.GOOD))


## กิลด์ คำท้าดวล และผลของการดวล
func _watch_duels() -> void:
	_duel_panel = DuelPanel.new()
	_duel_panel.setup(sim)
	_duel_panel.look_requested.connect(_world.look_at_cell)
	_duel_panel.watch_requested.connect(_fight_panel.watch_duel)
	sim.guild.joined.connect(func(who: Villager) -> void:
		_messages.post("%s เข้ากิลด์นักผจญภัยแล้ว" % who.name, Kit.GOOD))
	sim.guild.ranked.connect(func(who: Villager) -> void:
		_messages.post("%s ได้%sของกิลด์" % [who.name, Guild.RANKS[who.rank]], Kit.TITLE))
	sim.duels.coming.connect(func(rival: Rival) -> void:
		_messages.post("%s ฮีโร่จาก%s กำลังเดินเข้าเมืองมา" % [rival.title(), Region.NAMES[rival.place]], Kit.TITLE))
	sim.duels.came.connect(func(rival: Rival) -> void:
		_speed_bar.slow_down()
		_news.fold()
		_messages.post("%s มาท้าดวลคนเก่งของเมือง" % rival.title(), Kit.TITLE))
	sim.duels.accepted.connect(func(who: Villager, rival: Rival) -> void:
		_world.look_at_cell(sim.duels.ring)
		_messages.post("%s รับคำท้าของ %s" % [who.name, rival.who.name], Kit.TITLE))
	sim.duels.refused.connect(func(rival: Rival) -> void:
		_messages.post("%s เข้าใจและขอตัวกลับ%s ไว้วันหลังจะแวะมาใหม่" % [rival.who.name, Region.NAMES[rival.place]], Kit.SOFT))
	sim.duels.began.connect(func(_who: Villager, _rival: Rival) -> void: _speed_bar.slow_down())
	sim.duels.called_off.connect(func(_rival: Rival) -> void:
		_messages.post("ยกเลิกการดวล ไม่มีใครแพ้ใครชนะ", Kit.SOFT))
	sim.duels.ended.connect(func(result: Dictionary) -> void:
		var who := sim.battle.villager(result.champion.id)
		if result.won:
			_news.announce(Announcer.Kind.HERO, "ดวลชนะ %s" % result.rival, who.name, who)
			_messages.post("★ %s  %s" % [Duels.headline(result), Duels.money_text(result)], Kit.GOOD)
		else:
			_news.announce(Announcer.Kind.LOSS, "แพ้ดวลอย่างสมศักดิ์ศรี", who.name, who)
			_messages.post("%s  %s ได้ประสบการณ์กลับมา" % [Duels.headline(result), Duels.money_text(result)], Kit.WARN))


func _watch_stories() -> void:
	_story_panel.setup(sim)
	sim.stories.came.connect(_speed_bar.slow_down)
	sim.stories.ended.connect(func(_kind: Stories.Kind, _choice: int, result: String) -> void:
		_messages.post(result, Kit.TITLE))
	_watch_duels()
	var initiative_panel := _initiative_panel
	initiative_panel.setup(sim)
	initiative_panel.look_requested.connect(_world.look_at_cell)
	initiative_panel.move_requested.connect(_move_proposal)
	if _world is World3DView:
		_world.site_move_requested.connect(_move_site)
	_watch_counsel()
	_watch_spoils()
	sim.initiatives.acted.connect(func(item: Dictionary, by_self: bool) -> void:
		var how := "ลงมือเองแล้ว" if by_self else "เริ่มทำตามที่อนุมัติแล้ว"
		_messages.post("★ %s%s: %s" % [str(item.get("who_name", "ชาวบ้าน")), how, str(item.get("title", ""))], Kit.GOOD))
	sim.initiatives.vetoed.connect(func(item: Dictionary) -> void:
		_messages.reply("เจ้าเมืองระงับข้อเสนอของ %s (%s)" % [str(item.get("who_name", "ชาวบ้าน")), str(item.get("title", ""))], Kit.SOFT))
	sim.elder.chosen.connect(func(who: Villager) -> void:
		_messages.post("%s เป็นหัวหน้าหมู่บ้านคนใหม่%s" % [who.name, "" if sim.elder.is_named else " ชาวบ้านเลือกกันเอง"], Kit.TITLE))
	sim.lookouts.followed.connect(func(who: Villager) -> void:
		_messages.note("%s เจอรอยเท้าแปลกๆ" % who.name, "%s เจอรอยเท้าแปลกๆ เลยตามออกไปดู" % who.name, Kit.WARN))
	sim.fog.paths_told.connect(func(_cells: int) -> void:
		_messages.post("คนที่ออกไปทำงานนอกหมู่บ้านกลับมาเล่าทางใหม่ แผนที่กว้างขึ้น", Kit.GOOD))
	sim.shifts.changed.connect(func(who: Villager) -> void:
		if Shifts.work_of(who) and not Shifts.is_guard(who):
			_messages.post("%s รับ%s %s" % [who.name, Shifts.NAMES[who.shift], Shifts.work_of(who)], Kit.BLUE, who.cell(), "shift", "มีคนเปลี่ยนกะงาน %d คน"))
	sim.sickness.caught.connect(func(who: Villager) -> void:
		_messages.note("%s ไม่สบาย" % who.name, "%s ไม่สบาย" % who.name + ("" if sim.sickness.staff() else " โรงปรุงยาช่วยให้หายเร็วขึ้น"), Kit.WARN, who.cell(), "sick", "มีคนไม่สบาย %d คน"))
	sim.sickness.worsened.connect(func(who: Villager) -> void:
		_messages.note("%s อาการทรุด" % who.name, "%s อาการทรุด ไม่มีใครดูแล" % who.name, Kit.BAD, who.cell()))
	sim.fires.started.connect(func(building: Building) -> void:
		_speed_bar.slow_down()
		_world.look_at_cell(building.origin)
		_news.announce(Announcer.Kind.DANGER, "ไฟไหม้!", BuildingTypes.NAMES[building.type]))
	sim.fires.put_out.connect(func(building: Building, helpers: Array[Villager]) -> void:
		_messages.post("ดับไฟที่%sได้แล้ว ช่วยกัน %d คน" % [BuildingTypes.NAMES[building.type], helpers.size()], Kit.GOOD, building.origin))
	sim.fires.burnt.connect(func(building: Building) -> void:
		sim.chronicle.add(Chronicle.Kind.FIRE, "ไฟไหม้%sจนเหลือแต่ซาก" % BuildingTypes.NAMES[building.type])
		_messages.post("%sไหม้หมดแล้ว ชาวบ้านจะช่วยกันซ่อม" % BuildingTypes.NAMES[building.type], Kit.BAD, building.origin))
	if sim.ticks == 0 and sim.town.quarter.is_empty():
		sim.leases.start_camp()
		sim.exodus.park_wagon()
		_messages.post("ชาวบ้านเดินทางมาไกล หยุดตั้งค่ายที่%s" % sim.world.place_name(), Kit.TITLE)
	sim.leases.pitched.connect(func(_home: Building, by: Villager) -> void:
		_messages.post("%s เช่าที่ดินและกางเต็นท์แล้ว" % by.name, Kit.SOFT, by.cell(), "tent", "เช่าที่ดินและกางเต็นท์แล้ว %d หลัง"))
	sim.leases.bought.connect(func(home: Building, by: Villager, coins: int) -> void:
		_messages.post("ครอบครัวของ %s เก็บเงินครบ ซื้อของ %d เหรียญ เริ่มสร้าง%s" % [by.name, coins, sim.town.name_of(home)], Kit.GOOD))
	var warned_overflow: Dictionary[int, bool] = {}
	sim.town.stock.changed.connect(func() -> void:
		for k: int in Goods.Kind.values():
			var kind := k as Goods.Kind
			if sim.town.stock.is_overflowing(kind):
				if not warned_overflow.get(k, false):
					warned_overflow[k] = true
					_messages.note("%sล้นคลัง ขายได้ถูกลง" % Goods.NAMES[kind], "%sล้นคลัง กองอยู่หน้าคลังและขายได้ถูกลง สร้างคลังเพิ่มได้" % Goods.NAMES[kind], Kit.WARN, Town.NOWHERE, "overflow", "ของล้นคลัง %d ชนิด ขายได้ถูกลง สร้างคลังเพิ่มได้")
			else:
				warned_overflow[k] = false)
	var board := JobBoard.new()
	_job_board = board
	$UI/Side.add_child(board)
	board.setup(sim)
	_work_panel.board_requested.connect(func() -> void:
		_work_panel.hide()
		board.open())
	board.scouting_requested.connect(_posting_panel.open_scout)
	board.posting_chosen.connect(_posting_panel.open_posting)
	sim.obsession.caught.connect(func(who: Villager) -> void:
		_messages.post("%s เริ่มเป็น%s วันๆ เอาแต่%s" % [who.name, Obsession.NAMES[who.craze], Obsession.DOING[who.craze]], Kit.TITLE, who.cell()))
	sim.obsession.apprenticed.connect(func(who: Villager, mentor: Villager) -> void:
		_messages.post("%s ฝากตัวเป็นศิษย์ของ %s" % [who.name, mentor.name], Kit.GOOD))
	sim.obsession.perfected.connect(func(who: Villager) -> void:
		if not Heroes.is_hero(who):
			_news.announce(Announcer.Kind.HERO, "ปรมาจารย์คนใหม่ของเมือง", "%s %s" % [Obsession.MASTER_NAMES[who.craze], who.name], who))
	sim.potions.discovered.connect(func(kind: Potions.Kind, by: Villager) -> void:
		_news.announce(Announcer.Kind.HERO, "คิดค้น%sได้แล้ว" % Potions.NAMES[kind], "ฝีมือของ %s" % by.name, by)
		_messages.post("%s: %s" % [Potions.NAMES[kind], Potions.HINTS[kind]], Kit.GOOD))
	sim.fitness.geared.connect(func(who: Villager) -> void:
		if Heroes.is_hero(who):
			_messages.post("%s เก็บเงินซื้อ%sได้แล้ว" % [who.name, Fitness.GEAR_NAMES[who.gear]], Kit.GOOD))
	sim.fitness.coated.connect(func(who: Villager) -> void:
		_messages.post("%s ได้%sตัวใหม่ เกราะ +1" % [who.name, Fitness.COAT_NAME], Kit.GOOD))
	sim.shops.hired.connect(func(who: Villager, type: StringName) -> void:
		_messages.post("%s สมัครเป็น%sตามใบประกาศ" % [who.name, Shops.TITLES[type]], Kit.GOOD))
	sim.shops.quit.connect(func(who: Villager, type: StringName) -> void:
		_messages.post("%s เลิกเป็น%s" % [who.name, Shops.TITLES[type]], Kit.SOFT))
	_ring.cards[&"scout"].pressed.connect(_posting_panel.toggle_scout)
	_watch_postings()
	sim.fog.mission_started.connect(func(m: Dictionary) -> void:
		_messages.post("%s ออกสำรวจ%s" % [", ".join(m.member_names), str(m.dir_name)], Kit.TITLE, m.exit, "scouts", "คณะสำรวจออกเดินทาง %d ชุด"))
	sim.fog.mission_cancelled.connect(func(m: Dictionary) -> void:
		_messages.note("คณะ%sออกเดินทางไม่ได้" % m.dir_name, "คณะสำรวจ%sออกเดินทางไม่ได้ คืนค่ามัดจำแล้ว" % str(m.dir_name), Kit.WARN))
	sim.fog.contact_lost.connect(func(m: Dictionary) -> void:
		_speed_bar.slow_down()
		_news.announce(Announcer.Kind.DANGER, "คณะสำรวจยังไม่กลับ", "ขาดการติดต่อทาง%s" % m.dir_name)
		_messages.note("คณะ%sขาดการติดต่อ" % m.dir_name, "คณะของ %s ขาดการติดต่อ แผนที่อยู่กับพวกเขา ส่งคนไปช่วยได้ภายใน %d วัน" % [", ".join(m.member_names), ceili(sim.fog.days_left(m))], Kit.BAD)
		_posting_panel.open_search(int(m.id)))
	sim.fog.rescued.connect(func(names: Array, _m: Dictionary) -> void:
		_news.announce(Announcer.Kind.SUCCESS, "ช่วยกลับมาได้แล้ว", ", ".join(names))
		_messages.post("★ ชุดกู้ภัยพา %s กลับบ้านพร้อมแผนที่ที่ทำไว้" % ", ".join(names), Kit.GOOD))
	sim.fog.given_up.connect(func(home: Array, dead: Array, _m: Dictionary) -> void:
		if home:
			_messages.note("%s ซมซานกลับมาเอง" % ", ".join(home), "%s ซมซานกลับมาถึงเมืองเอง แผนที่หายไปแล้ว" % ", ".join(home), Kit.WARN)
		if dead:
			_messages.post("%s ไม่ได้กลับมาจากการสำรวจ" % ", ".join(dead), Kit.BAD))
	sim.fog.mission_returned.connect(func(r: Dictionary) -> void:
		var extra := ""
		if str(r.hurt):
			extra += " | %s บาดเจ็บ" % r.hurt
		if not r.sightings.is_empty():
			extra += " | เห็น: %s" % str(r.sightings[0].label)
		if not r.rumors.is_empty():
			extra += " | ?: %s" % str(r.rumors[0].label)
		_messages.note("คณะ%sกลับมาแล้ว" % r.dir_name, "★ คณะสำรวจ%sกลับมาแล้ว! เปิดแผนที่ +%d ช่อง%s" % [str(r.dir_name), int(r.cells_revealed), extra], Kit.GOOD))
	_ring.cards[&"festival"].pressed.connect(func() -> void: sim.festival.hold(sim.day(), sim.hour(), sim.raids.is_calm()))
	sim.festival.planned.connect(func() -> void:
		_messages.post("%sนี้มีงานเทศกาลที่ลานกลางเมือง" % ("เย็น" if sim.festival.on_day == sim.day() else "เย็นวันพรุ่ง"), Kit.TITLE))
	sim.festival.began.connect(func() -> void:
		_news.announce(Announcer.Kind.FESTIVAL, "ลานกลางเมืองคึกคัก", "งานเทศกาลเริ่มแล้ว")
		_messages.post("งานเทศกาลเริ่มแล้ว!", Kit.TITLE))
	sim.ruins.found.connect(func(villager: Villager, coins: int) -> void:
		_messages.post("★ %s เจอหีบเก่าในซากโบราณ ได้ %d เหรียญ" % [villager.name, coins], Kit.TITLE, villager.cell()))
	sim.skies.began.connect(func(_watching: int) -> void: _messages.post("★ คืนนี้มีฝนดาวตก คนที่ยังไม่นอนออกมาดูกัน", Kit.TITLE))
	sim.festival.ended.connect(func(guests: int) -> void:
		if guests > 0:
			_messages.post("งานเลิกแล้ว ทุกคนกลับบ้านอย่างมีความสุข", Kit.TITLE))


func _watch_eras() -> void:
	$UI/Side/GoalPanel.setup(sim)
	($UI/Side/GoalPanel as GoalPanel).help_wanted.connect(_help_with)
	$UI/VictoryPanel.setup(sim)
	sim.eras.advanced.connect(func(era: int) -> void:
		_news.announce(Announcer.Kind.ERA, "ยุคใหม่เริ่มขึ้น", "ที่นี่คือ%sแล้ว" % Eras.NAMES[era])
		_messages.post("★ ตอนนี้ที่นี่คือ%sแล้ว! สร้างอาคารใหม่ได้ในสมุดก่อสร้าง" % Eras.NAMES[era], Kit.TITLE))
	sim.uplift.raised.connect(func(building: Building) -> void:
		if building.type == BuildingTypes.TOWN_HALL:
			_messages.post("ศาลากลางหลังใหม่เสร็จแล้ว ช่างจะไล่เปลี่ยนอาคารอื่นทีละหลัง", Kit.TITLE))
	sim.eras.won.connect(_speed_bar.slow_down)
	sim.siege.planned.connect(func() -> void:
		_speed_bar.slow_down()
		_news.announce(Announcer.Kind.DANGER, "ข่าวด่วน", "กองทัพผู้บุกรุกจะมาพรุ่งนี้ %d:00" % int(Siege.HOUR))
		_messages.note("กองทัพผู้บุกรุกจะมาพรุ่งนี้", "ข่าวด่วน: กองทัพก็อบลินกับยักษ์เห็นปราสาทของเราแล้ว จะมาถึงวันพรุ่งนี้ %d:00" % int(Siege.HOUR), Kit.BAD))
	sim.siege.began.connect(func(count: int) -> void:
		_news.announce(Announcer.Kind.DANGER, "ผู้บุกรุก %d ตัว" % count, "ศึกใหญ่เริ่มแล้ว")
		_messages.note("ศึกใหญ่เริ่มแล้ว %d ตัว" % count, "ศึกใหญ่เริ่มแล้ว! ผู้บุกรุก %d ตัว ปักจุดบุกหรือจุดป้องกันเพื่อรวมคน" % count, Kit.BAD))
	sim.siege.ended.connect(func(beaten: int) -> void:
		_news.announce(Announcer.Kind.SUCCESS, "ล้มผู้บุกรุกได้ %d ตัว" % beaten, "ผ่านศึกใหญ่แล้ว")
		_messages.post("★ ผ่านศึกใหญ่แล้ว! ล้มได้ %d ตัว" % beaten, Kit.TITLE))
	sim.taxes.collected.connect(func(coins: int, homes: int, short: int) -> void:
		var text := "บ้านงาม %d หลังจ่ายภาษี %d เหรียญ" % [homes, coins] if homes > 0 else "วันนี้ไม่มีบ้านจ่ายภาษี"
		_messages.post(text + (" อีก %d หลังไม่จ่ายเพราะเอลหรือผ้าไม่พอ" % short if short > 0 else ""), Kit.TITLE if short == 0 else Kit.WARN))


func _refresh_festival() -> void:
	var festival := sim.festival
	var error := festival.check_hold(sim.day(), sim.raids.is_calm())
	_ring.cards[&"festival"].set_locked(error != Festival.HoldError.OK)
	var price := "ใช้ %s" % Goods.describe(festival.cost())
	match error:
		Festival.HoldError.ALREADY:
			price = "มีงานอยู่แล้ว"
		Festival.HoldError.TOO_SOON:
			price = "เพิ่งจัดไป จัดได้อีกวันที่ %d" % (festival.last_day + Festival.GAP_DAYS)
		Festival.HoldError.DANGER:
			price = "มีภัยอยู่ จัดงานไม่ได้"
		Festival.HoldError.NO_GOODS:
			price = "ของไม่พอ %s" % price
	_ring.cards[&"festival"].tooltip_text = "จัดเทศกาล\nงานเลี้ยงเย็นนี้ที่ลานกลางเมือง ทุกคนสนุกและสนิทกันมากขึ้น\n" + price


## ข่าวของประกาศ: ออกเดินทาง ไม่มีใครมา รออะไรอยู่ หรือไม่ต้องไปแล้ว
func _watch_postings() -> void:
	var title := func(posting: Dictionary) -> String: return PostingPanel.title_of(sim, posting.kind, posting.target)
	sim.postings.left.connect(func(posting: Dictionary, people: Array[Villager]) -> void:
		if posting.kind != Postings.Kind.SCOUT:
			_messages.post("%s: %s ออกเดินทางแล้ว" % [title.call(posting), ", ".join(people.map(func(who: Villager) -> String: return who.name))], Kit.TITLE))
	sim.postings.quiet.connect(func(posting: Dictionary, pay: int) -> void:
		_messages.note("ยังไม่มีใครมาลงชื่อ", "%s: ยังไม่มีใครมาลงชื่อ %s" % [title.call(posting), "ถ้าจ่าย %d เหรียญจะมีคนมา" % pay if pay > posting.pay else "ตอนนี้ไม่มีใครว่างหรือแข็งแรงพอ"], Kit.WARN))
	sim.postings.held.connect(func(posting: Dictionary, why: String) -> void:
		_messages.note(why, "%s: %s" % [title.call(posting), why], Kit.WARN))
	sim.postings.removed.connect(func(posting: Dictionary, why: String) -> void:
		if why:
			_messages.post("ปลดประกาศแล้ว %s" % why, Kit.SOFT))


## จัดทีม ดูฉากสู้ ตั๋วของกลุ่มที่ออกไป และฝูงที่มีคนเห็น
func _watch_fights() -> void:
	_posting_panel.setup(sim)
	_posting_panel.look_requested.connect(func(cell: Vector2i) -> void:
		_posting_panel.hide()
		_world.look_at_cell(cell))
	_posting_panel.watch_requested.connect(_fight_panel.watch)
	_fight_panel.setup(sim)
	_trip_cards.setup(sim)
	for window: Control in [_posting_panel, _fight_panel]:
		window.connect(&"closed", window.hide)
		window.visibility_changed.connect(func() -> void:
			if window.visible:
				_news.fold()
				_close_windows(window))
	_map_panel.team_requested.connect(_posting_panel.open_lair)
	_map_panel.rescue_requested.connect(_posting_panel.open_rescue)
	_map_panel.caravan_requested.connect(_posting_panel.open_caravan)
	_trip_cards.posting_chosen.connect(_posting_panel.open_posting)
	_map_panel.watch_requested.connect(_fight_panel.watch)
	_trip_cards.watch_requested.connect(_fight_panel.watch)
	_trip_cards.person_chosen.connect(func(villager: Villager) -> void:
		if villager in sim.villagers:
			_person_panel.open(villager, true))
	_alert.team_requested.connect(_ring_bell)
	_alert.watch_requested.connect(_fight_panel.watch_raid)
	sim.expeditions.fight_began.connect(func(trip: Trip) -> void:
		_speed_bar.slow_down()
		if _posting_panel.watches:
			_fight_panel.watch(trip)
		else:
			_messages.post("%sเริ่มสู้แล้ว กดเมฆต่อสู้เพื่อดู" % _trip_name(trip), Kit.TITLE))
	sim.packs.spotted.connect(func(pack: Pack, who: Villager) -> void:
		var many := Foe.many(pack.kind, pack.count)
		if not sim.sagas.is_big_pack(pack.kind, pack.count):
			_messages.note("%sอยู่นอกหมู่บ้าน" % many, "%sพักอยู่นอกหมู่บ้าน %sจะบุก" % [many, TeamPanel.time_left(sim)], Kit.WARN)
			return
		_speed_bar.slow_down()
		_news.announce(Announcer.Kind.DANGER, "หอคอยสังเกตเห็นแต่ไกล" if sim.ramparts.sees(pack.spot) else "%s กลับมาแจ้งข่าว" % who.name if who else "พบรอยเท้านอกหมู่บ้าน", many, who)
		_messages.note("%sอยู่นอกหมู่บ้าน" % many, "%sพักอยู่นอกหมู่บ้าน %sจะบุก กดที่ป้ายหน้าของมันเพื่อติดประกาศหาคนไปไล่" % [many, TeamPanel.time_left(sim)], Kit.BAD))


func _windows() -> Array[Control]:
	return [_map_panel, _villager_panel, _target_panel, _work_panel, _town_menu, _posting_panel, _fight_panel, _talk_panel, $UI/SettingsPanel, $UI/HelpPanel, $UI/NewTownPanel] + _own_windows()


func _own_windows() -> Array[Control]:
	var found: Array[Control] = []
	if _buy_panel:
		found.append(_buy_panel)
		found.append(_folk_panel)
	return found


func _close_windows(but: Control) -> void:
	for window in _windows():
		if window != but:
			window.hide()


## ปุ่ม "ดูวิธี" ของเป้าหมาย: หยิบเครื่องมือที่ต้องใช้ให้เลย
func _help_with(goal: StringName) -> void:
	_close_windows(null)
	_modes.choose(ModeBar.Mode.BUILD)
	match goal:
		&"people":
			_build.select_tool(BuildController.Tool.HOMES)
			_messages.reply("มีบ้านว่างและอาหารพอ คนจะย้ายเข้ามาเอง ลากที่ดินให้เช่าข้างถนนได้เลย", Kit.TITLE)
		&"tents":
			_build.select_tool(BuildController.Tool.HOMES)
			_messages.reply("ลากที่ดินให้เช่าใกล้กระโจมใหญ่ คนที่ยังไม่มีที่นอนจะมากางเต็นท์เอง", Kit.TITLE)
		&"wood", &"stone":
			_build.select_tool(BuildController.Tool.ZONE_WOOD if goal == &"wood" else BuildController.Tool.ZONE_STONE)
			_messages.reply("ชาวบ้านเก็บที่ใกล้ๆ เองอยู่แล้ว ลากคลุม%sที่อยากให้ไปก่อนได้" % ("ต้นไม้" if goal == &"wood" else "ก้อนหิน"), Kit.TITLE)
		&"homes" when sim.town.has_levels and sim.town.era == 0:
			_build.select_tool(BuildController.Tool.HOMES)
			_messages.reply("คนในเต็นท์เก็บเงินครบแล้วสร้างบ้านไม้เอง ให้มีที่ดินเช่า ไม้ และหินพอ", Kit.TITLE)
		&"homes":
			_build.select_tool(BuildController.Tool.UPGRADE)
			_messages.reply("คลิกบ้านที่คนอยู่ครบและมีของพอ เพื่อยกระดับ", Kit.TITLE)
		_:
			var type: StringName = {&"tavern": BuildingTypes.TAVERN, &"tools": BuildingTypes.SMITHY, &"castle": BuildingTypes.CASTLE, &"store": BuildingTypes.STOREHOUSE, &"woodcutter": BuildingTypes.WOODCUTTER}[goal]
			_build.select_tool(BuildController.Tool.BUILDING, type)
			_messages.reply("เลือก%sให้แล้ว คลิกที่ว่างข้างถนนเพื่อวาง" % BuildingTypes.NAMES[type], Kit.TITLE)


static func _trip_name(trip: Trip) -> String:
	return WorldMapPanel.trip_name(trip)


func _watch_raids() -> void:
	_alert.setup(sim)
	_news.below = _stock_bar
	_news.is_busy = func() -> bool: return _windows().any(func(window: Control) -> bool: return window.visible)
	# บอกทีละอัน: ป้ายกลางจอขึ้นก่อน แล้วหดไปเป็นแถบเตือนภัยทางซ้าย
	_news.nook = $UI/Left
	_alert.is_held = _news.is_warning
	_alert.look_requested.connect(_world.look_at_cell)
	_hero_bar.setup(sim)
	_hero_bar.hero_chosen.connect(_person_panel.open.bind(true))
	sim.heroes.risen.connect(func(villager: Villager) -> void:
		_news.announce(Announcer.Kind.HERO, "ฮีโร่คนใหม่ของหมู่บ้าน", "%s %s" % [Heroes.NAMES[villager.hero], villager.name], villager)
		var how := " ด้วยการฝึกและดูแลตัวเอง" if Heroes.by_investment(villager) >= 1.0 else ""
		_messages.post("★ %s กลายเป็น%sของหมู่บ้าน%s!" % [villager.name, Heroes.NAMES[villager.hero], how], Kit.TITLE))
	sim.heroes.leveled.connect(func(villager: Villager) -> void:
		_messages.post("★ %s เก่งขึ้นเป็นระดับ %d" % [villager.name, Heroes.level_of(villager)], Kit.TITLE))
	_town_menu.level_picker.level = sim.raids.level
	_town_menu.level_chosen.connect(func(level: Raids.Level) -> void: sim.raids.level = level)
	sim.sagas.grew.connect(func(who: Villager) -> void:
		_speed_bar.slow_down()
		_modes.call_to_arms(true)
		_news.announce(Announcer.Kind.DANGER, "เรื่องบานปลายแล้ว", "%s ล้มลงแล้ว" % who.name, who))
	sim.raids.sighted.connect(func(kind: Foe.Kind, count: int, from: Vector2i) -> void:
		if not sim.sagas.is_big:
			_messages.note("%sกำลังมา" % Foe.many(kind, count), "%sมาทาง%s" % [Foe.many(kind, count), Sagas.side_of(from, sim.world.heart)], Kit.WARN)
			return
		_speed_bar.slow_down()
		_modes.call_to_arms(true)
		var side := Sagas.side_of(from, sim.world.heart)
		_news.announce(Announcer.Kind.DANGER, "ได้ยินเสียงหอนทาง%s" % side if kind == Foe.Kind.WOLF else "%s %d %s จาก%s" % [Foe.NAMES[kind], count, "คน" if kind == Foe.Kind.BANDIT else "ตัว", side],
			"หมาป่ากำลังมา" if kind == Foe.Kind.WOLF else "หมู่บ้านถูกโจมตี")
		_messages.post("ได้ยินเสียงหมาป่าหอนทาง%s" % side if kind == Foe.Kind.WOLF
			else "%s %d %sกำลังมาทาง%s!" % [Foe.NAMES[kind], count, "คน" if kind == Foe.Kind.BANDIT else "ตัว", side], Kit.BAD))
	sim.ramparts.gate_fell.connect(func() -> void:
		_messages.post("ประตูกำแพงพังแล้ว! พวกมันกำลังเข้ามา", Kit.BAD, Vector2i(sim.town.rampart().middle().round())))
	sim.raids.spotted.connect(func(enemy: Foe) -> void:
		if enemy.kind == Foe.Kind.THIEF:
			_messages.post("มีคนเห็นหัวขโมย!", Kit.BAD))
	sim.battle.fell.connect(func(villager: Villager) -> void:
		_messages.post("%s บาดเจ็บสาหัส ต้องมีคนไปช่วย" % villager.name, Kit.BAD, villager.cell()))
	sim.battle.saved.connect(func(villager: Villager, helper: Villager) -> void:
		_messages.post("%s พา %s กลับถึงบ้านทันเวลา" % [helper.name, villager.name], Kit.GOOD))
	sim.raids.ended.connect(func(kind: Foe.Kind, beaten: int, lost: Dictionary) -> void:
		_modes.call_to_arms(false)
		var story := sim.sagas.last
		var is_big := not story.is_empty()
		if not lost.is_empty():
			var taken := " ".join(lost.keys().map(func(goods: int) -> String: return "%s %d" % [Goods.NAMES[goods], lost[goods]]))
			if is_big:
				_news.announce(Announcer.Kind.LOSS, "%sหนีไปได้" % Foe.NAMES[kind], "เสีย%s" % taken)
			_messages.post("%sเอา%s ไปจากคลัง" % [Foe.NAMES[kind], taken], Kit.BAD)
		elif beaten > 0:
			# ศึกปราสาทประกาศเองแล้ว
			if is_big and not story.siege:
				_news.announce(Announcer.Kind.SUCCESS, "ล้ม%sได้ %d" % [Foe.NAMES[kind], beaten], "ป้องกันหมู่บ้านสำเร็จ")
			_messages.post("ล้ม%sได้ %d ที่เหลือหนีไปแล้ว" % [Foe.NAMES[kind], beaten], Kit.GOOD)
		else:
			_messages.post("%sไปแล้ว" % Foe.NAMES[kind], Kit.GOOD)
		if is_big:
			_praise(story, sim.sagas.champion))


## ของดรอปและเสียงการต่อสู้
func _watch_spoils() -> void:
	sim.spoils.gathered.connect(func(coins: int, loot: Dictionary) -> void:
		var found := PackedStringArray(["เหรียญ %d" % coins] if coins else [])
		for goods: int in loot:
			found.append("%s %d" % [Goods.NAMES[goods], loot[goods]])
		_messages.post("เก็บของจากสนามรบได้ %s" % " ".join(found), Kit.GOOD))
	sim.clamor.stirred.connect(func(kind: Foe.Kind, trip: Trip) -> void:
		_messages.note("เสียงดังไป พวกอื่นอาจตามมา", "สู้กันเสียงดัง %s%s รีบจบก่อนพวกมันจะตามมา" % [["ได้ยินเสียงหอนตอบมา", "มีคนเห็นเงาโจรแถวชายป่า", "", "ได้ยินเสียงก็อบลินร้องเรียกกัน", "พื้นสั่น มียักษ์อีกตัวใกล้ๆ"][kind], " ตรงที่คณะล่าสู้อยู่" if trip else ""], Kit.WARN))
	sim.clamor.drawn.connect(func(kind: Foe.Kind, count: int, trip: Trip) -> void:
		_speed_bar.slow_down()
		_news.announce(Announcer.Kind.DANGER, "%s ตามเสียงมา" % Foe.many(kind, count), "คณะล่าเจอพวกมันเพิ่ม" if trip else "กำลังเข้าเมืองอีกทาง"))


## ยอดนักสู้ขึ้นป้ายพร้อมหน้า เฉพาะศึกใหญ่ที่ชนะ
func _praise(story: Dictionary, who: Villager) -> void:
	if who == null:
		return
	if story.won:
		_news.announce(Announcer.Kind.HERO, "ยอดนักสู้ของศึกนี้", who.name, who)
	_messages.post("★ ยอดนักสู้: %s %s อ่านเรื่องเต็มได้ที่พงศาวดาร" % [who.name, Sagas.feat(story)], Kit.TITLE)


func _process(delta: float) -> void:
	# จำกัดเวลาที่ไล่ตาม กันเกมค้างหลังเครื่องกระตุก
	var game_delta := delta * _speed_bar.speed
	_pending_time = minf(_pending_time + game_delta, 0.5)
	while _pending_time >= Simulation.STEP:
		_pending_time -= Simulation.STEP
		sim.tick()
	if _title and _world is World3DView:
		_world.camera.yaw += delta * TITLE_SPIN
	_fight_panel.pace = _speed_bar.speed
	_world.show_villagers(_pending_time / Simulation.STEP, game_delta)
	_update_info()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_quit()


func _quit() -> void:
	if sim == null or _title or Time.get_ticks_msec() < _quit_until:
		get_tree().quit()
		return
	_quit_until = Time.get_ticks_msec() + QUIT_MSEC
	_messages.reply("กดปิดอีกครั้งเพื่อออก เมืองนี้จะหายไป เพราะเกมยังไม่มีระบบบันทึก", Kit.BAD)


## เจ้าของสั่งล้างเซฟของระบบเก่า (T164) ย้ายทั้งโฟลเดอร์ลงถังขยะของเครื่อง เกมไม่อ่านไฟล์พวกนี้อีกแล้ว
static func _drop_old_saves() -> void:
	if DirAccess.dir_exists_absolute(OLD_SAVES):
		OS.move_to_trash(ProjectSettings.globalize_path(OLD_SAVES))


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if (event as InputEventKey).keycode == KEY_F1:
		_toggle($UI/HelpPanel)
	elif (event as InputEventKey).keycode == KEY_F11:
		SettingsPanel.set_full_screen(not SettingsPanel.is_full_screen())
	elif (event as InputEventKey).physical_keycode == KEY_B and _buy_panel:
		_toggle(_buy_panel)
	elif (event as InputEventKey).physical_keycode == KEY_V and _folk_panel:
		_toggle(_folk_panel)
	elif (event as InputEventKey).physical_keycode in [KEY_M, KEY_J] and sim.simple:
		return
	elif (event as InputEventKey).physical_keycode == KEY_M:
		_map_panel.visible = not _map_panel.visible
	elif (event as InputEventKey).physical_keycode == KEY_J:
		_work_panel.visible = not _work_panel.visible
	elif (event as InputEventKey).keycode == KEY_ESCAPE and _desk:
		# ถือเครื่องมืออยู่ก็วางเครื่องมือก่อน หน้าต่างอยู่ต่อ
		if _build.tool == BuildController.Tool.NONE:
			_desk.close_front()
	elif (event as InputEventKey).keycode == KEY_ESCAPE:
		_close_windows(null)
		_plot_panel.close()
		_dock.close_open()


## สมาชิกเรียงตามผลงาน และข่าวของผู้ท้าดวล
func _guild_text() -> String:
	var members := sim.guild.members()
	var lines := PackedStringArray(["สมาชิก %d คน" % members.size() if members else "ยังไม่มีสมาชิก คนกล้าที่มีเงิน %d เหรียญเหลือใช้จะมาสมัครเอง" % Guild.FEE])
	for who in members.slice(0, 5):
		lines.append("%s %s ผลงาน %d" % [who.name, Guild.RANKS[who.rank], int(who.glory)])
	for rival: Rival in sim.duels.rivals.values():
		if rival.won + rival.lost > 0:
			lines.append("%s จาก%s เมืองเราชนะ %d แพ้ %d" % [rival.title(), Region.NAMES[rival.place], rival.lost, rival.won])
	return "\n" + "\n".join(lines)


## โรงหมอ: ใครประจำ และมียาพอให้คนเจ็บหายไวไหม
func _ward_text() -> String:
	var staff := sim.shops.staff_of(BuildingTypes.INFIRMARY).map(func(who: Villager) -> String: return who.name)
	return "\nผู้ดูแล: %s\n%s" % [", ".join(staff) if staff else "ยังไม่มีคนทำ",
		"มียาสมานแผล %d ขวด แผลหายไวขึ้น" % sim.medicine.ward if sim.medicine.ward > 0 else "ยังไม่มียา ทำแผลได้แต่หายช้า"]


func _potions_text(type: StringName) -> String:
	var lines := PackedStringArray()
	if sim.medicine.enabled and type == BuildingTypes.POTION_SHOP:
		var staff := sim.shops.staff_of(type).map(func(who: Villager) -> String: return who.name)
		lines.append("คนขายยา: %s" % (", ".join(staff) if staff else "ยังไม่มีคนทำ จึงยังไม่เปิดขาย"))
	elif sim.medicine.enabled:
		lines.append("สมุนไพรในสวน %d กำ" % int(sim.medicine.herbs))
	for kind: Potions.Kind in Potions.Kind.values():
		if sim.potions.is_known(kind):
			lines.append("%s %d ขวด" % [Potions.NAMES[kind], sim.potions.shelf[kind]])
		elif sim.potions.project == kind:
			lines.append("กำลังคิดค้น%s %d%%" % [Potions.NAMES[kind], floori(sim.potions.known[kind] * 100.0)])
	return "\n" + "\n".join(lines) + "\nคลิกเพื่อเลือกสูตร"


## คลิกคนเพื่อดูประวัติ คลิกที่ว่างเพื่อปิด
func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT or _build.tool != BuildController.Tool.NONE:
		return
	if sim.simple:
		if $UI.visible:
			_open_plot(sim.town.building_at(_world.hovered_cell()))
		return
	if _world is World3DView:
		var fight: Trip = _world.hovered_fight()
		var pack: Pack = _world.hovered_pack()
		if fight:
			_fight_panel.watch(fight)
			return
		if pack:
			_posting_panel.open_pack(pack)
			return
	_dock.close_open()
	var villager: Villager = _world.hovered_villager()
	var building := sim.town.building_at(_world.hovered_cell())
	if villager == null and _world is World3DView and _world.hovered_foe():
		_ring_bell()
	elif villager and sim.duels.guest and villager == sim.duels.guest.who:
		if _duel_panel.visible:
			_dock.open(&"letters")
		else:
			_messages.reply("%s ฮีโร่จาก%s" % [sim.duels.guest.title(), Region.NAMES[sim.duels.guest.place]], Kit.TITLE)
	elif villager:
		_talk_to(villager)
	elif building and building.type == BuildingTypes.TOWN_HALL:
		_ring.open()
	elif building and building.type == BuildingTypes.COTTAGE:
		_person_panel.close()
		_home_panel.open(building)
	elif building and building.is_done() and building.type in Potions.COUNTERS:
		_person_panel.close()
		_home_panel.close()
		_job_board.open()
	else:
		_person_panel.close()
		_home_panel.close()


## เปิดฉากใหม่จาก data ที่ถือไว้ในหน่วยความจำ ว่างคือเมืองใหม่ เมืองเดิมที่ไม่อยู่ใน data หายไป
func _switch_to(data: Dictionary) -> void:
	_next_data = data
	get_tree().reload_current_scene()


func _update_info() -> void:
	if sim.simple:
		_update_simple_info()
		return
	_refresh_festival()
	_refresh_modes()
	_clock.show_time(sim.day(), sim.hour(), sim.season(), sim.rest.sleeping(), sim.shifts.working() + sim.watch.guards(), _world.time_note())
	if _world is World3DView:
		_compass.turn(_world.camera.yaw - GameCamera3D.HOME_YAW)
	var cell: Vector2i = _world.hovered_cell()
	var in_fog := sim.fog.enabled and sim.world.in_bounds(cell) and not sim.fog.is_explored(cell)
	# ทุ่งหญ้าเปล่าหรือพื้นใต้อาคารไม่ต้องบอก พื้นที่ในทะเลหมอกจะไม่เปิดเผยข้อมูลทรัพยากร/มอนสเตอร์
	var terrain := sim.world.terrain_at(cell)
	var info := ""
	if in_fog:
		info = "ยังไม่มีใครไปสำรวจตรงนี้"
	else:
		info = TERRAIN_NAMES[terrain] if sim.world.in_bounds(cell) and terrain != WorldMap.Terrain.GRASS else ""
		if sim.world.remaining_at(cell) > 0:
			info += " (%s เหลือ %d)" % [Goods.NAMES[sim.world.goods_at(cell)], sim.world.remaining_at(cell)]
	if _world is World3DView and not in_fog:
		var pack: Pack = _world.hovered_pack()
		var enemy: Foe = _world.hovered_foe()
		if _world.hovered_fight():
			info += "\nกำลังสู้กันอยู่ คลิกเพื่อดูฉากสู้"
		elif pack:
			info += "\n%s %d ตัว พักอยู่นอกหมู่บ้าน\n%sจะบุก\n%s" % [Foe.NAMES[pack.kind], pack.count, TeamPanel.time_left(sim),
				"คนของเรากำลังไปไล่" if sim.expeditions.hunters_of(pack) else "คลิกเพื่อจัดทีมไปไล่"]
		elif enemy:
			info += "\n%s\nคลิกเพื่อเลือกคนไปสู้" % Foe.NAMES[enemy.kind]
	var villager: Villager = _world.hovered_villager()
	if villager:
		info += "\n%s: %s" % [villager.name, VillagerPanel.activity(villager)]
		var reason := VillagerPanel.reason_text(villager)
		if reason:
			info += "\nเพราะ" + reason
		info += "\n%s\nอารมณ์: %s\nคลิกเพื่อ%s" % [Traits.text(villager.traits), Memories.level_name(villager.mood), "คุยด้วย"]
		if Departures.is_considering(villager):
			info += "\nกำลังคิดจะย้ายออก"
	if not in_fog and sim.town.decor_at(cell):
		info += "\n" + Decor.NAMES[sim.town.decor_at(cell)]
		if sim.town.decor_at(cell) == Decor.HERO_STATUE:
			info += "\n" + "\n".join(Monument.lines(sim))
	var building := sim.town.building_at(cell)
	if building and not building.is_done():
		info += "\n%s%s %d%%" % ["กำลังซ่อม" if building.is_mending else "กำลังต่อเติม" if building.is_open() else "กำลังสร้าง", sim.town.name_of(building), roundi(building.progress() * 100.0)]
		if not building.is_open():
			building = null
	if building and not BuildingTypes.PRODUCES.has(building.type):
		info += "\n" + sim.town.name_of(building)
	if building and building.type == BuildingTypes.RAMPART:
		info += "\n" + _gate_text(building)
	if building and Shops.RECIPES.has(building.type):
		info += "\nบนชั้นมี%s %d ชิ้น ชิ้นละ %d เหรียญ" % [Shops.WARES[building.type], int(building.ready), sim.shops.price_of(building.type)]
		var staff: Array = sim.shops.staff_of(building.type).map(func(who: Villager) -> String: return who.name)
		info += "\n%s: %s" % [Shops.TITLES[building.type], ", ".join(staff) if staff else "ยังไม่มีคนทำ"]
	if building and building.type in Potions.COUNTERS and sim.potions.enabled:
		info += _potions_text(building.type)
	if building and building.type == BuildingTypes.INFIRMARY and sim.medicine.enabled:
		info += _ward_text()
	if building and building.type == BuildingTypes.TRAINING_YARD and sim.fitness.enabled:
		info += "\nวันนี้มาฝึกแล้ว %d คน ฝึกได้วันละครั้ง" % sim.fitness.trained_today()
	if building and building.type == BuildingTypes.GUILD_HALL and sim.guild.enabled:
		info += _guild_text()
	if building and building.type == BuildingTypes.COTTAGE:
		if building.tier > 0:
			var uses := Taxes.uses_of(building)
			info += " (%s) ทุกเย็น%sจ่าย %d เหรียญ" % [BuildingTypes.TIER_NAMES[building.tier], "ใช้ %s " % Goods.describe(uses) if uses else "", Taxes.coins_of(building)]
		info += _neighbors_text(building)
	if building and BuildingTypes.PRODUCES.has(building.type):
		info += "\n%s: %sพร้อมเก็บ %d/%d" % [BuildingTypes.NAMES[building.type],
			Goods.NAMES[BuildingTypes.PRODUCES[building.type]], int(building.ready), int(Production.MAX_READY)]
		if building.type == BuildingTypes.HUNTER:
			var ground := sim.hunting.cells_of(building.footprint()).size()
			info += "\n%s" % ("ล่าในเขตที่ระบาย %d ช่อง" % ground if ground > 0 else "ล่าในป่ารอบกระท่อม ระบายเขตล่าสัตว์เลือกป่าเองได้")
		var growth := sim.town.crops.growth(building, sim.season())
		if building.type in Crops.GROWERS:
			info += "\n" + sim.town.crops.text_of(building.type, building.land, building.id, sim.day())
		if growth != 1.0 and growth > 0.0:
			info += "\n%s โต%s %d%%" % [Seasons.NAMES[sim.season()], "ไวขึ้น" if growth > 1.0 else "ช้าลง", roundi(absf(growth - 1.0) * 100.0)]
		if building.efficiency > 1.0:
			var land := sim.virtues.main_kind(building.cells())
			info += "\n%s ได้ผล %d%%" % [Virtues.NAMES[land] if land != -1 else "คาบที่ดี", roundi(building.efficiency * 100.0)]
		if building.efficiency < 1.0:
			info += " (%sน้อย ได้ %d%%)" % ["หิน" if building.type == BuildingTypes.MINE else "ป่า", roundi(building.efficiency * 100.0)]
	var starving := sim.villagers.filter(func(v: Villager) -> bool: return v.hunger >= 1.0)
	if not starving.is_empty():
		var longest: float = starving.map(func(v: Villager) -> float: return v.starving_time).max()
		info += "\nหิวจัด %d คน! คนแรกจะอดตายใน %d วินาที" % [
			starving.size(), ceili(Needs.SECONDS_TO_DEATH - longest)]
	_info.low = maxf(HoverPanel.ABOVE_BAR if _build_bar.visible else HoverPanel.LOW, HoverPanel.LOW + Compass.SIZE + 8.0 if _compass.visible else 0.0)
	var hint := _build.hint_text()
	if hint:
		# กำลังวางอาคาร บอกแค่เรื่องของอาคารที่จะวาง ไม่ปนกับหลังที่อยู่ใต้เมาส์
		info = hint if _build.tool == BuildController.Tool.BUILDING and not _build.is_moving() else info + "\n" + hint
	_info.is_near = in_fog and _build.tool == BuildController.Tool.NONE and info.strip_edges().count("\n") == 0
	var tips: Dictionary = _build.verdict()
	if tips.is_empty():
		tips = _first_look(building.type if building and not in_fog and _build.tool == BuildController.Tool.NONE else &"")
	_info.show_tips(tips.get(&"good", PackedStringArray()), tips.get(&"bad", PackedStringArray()))
	_info.show_text(info.strip_edges(), _build.problem_text())


## ชื่อของที่ชี้ คนในบ้าน และจำนวนบ้านในกรอบที่ลาก
func _update_simple_info() -> void:
	if _world is World3DView:
		_compass.turn(_world.camera.yaw - GameCamera3D.HOME_YAW)
	var cell: Vector2i = _world.hovered_cell()
	var info := _build.hint_text()
	if _build.tool == BuildController.Tool.NONE:
		var villager: Villager = _world.hovered_villager()
		var building := sim.town.building_at(cell)
		if villager:
			info = villager.name
			if sim.simple.works:
				info += "\n%s\nเงินในกระเป๋า %s" % [sim.simple.works.crew.doing(villager), Currency.text(villager.wallet_copper)]
				var held := sim.simple.works.cheques.get_total_cheque_copper(villager.id)
				if held > 0:
					info += "\nถือเช็คเมือง %s" % Currency.text(held)
				for work in Knacks.ROLLED:
					info += "\nงาน%s: %s" % [Knacks.NAMES[work], Knacks.text(villager, work)]
		elif building:
			info = sim.town.name_of(building)
			if BuildingTypes.PLOT_TIERS.has(building.type):
				info += " เลเวล %d" % (building.tier + 1)
				if sim.simple.works and PlotCrew.is_maker(building):
					var trouble := sim.simple.works.crew.trouble_of(building)
					info += "\n" + (trouble if trouble else "คนงาน %d คน" % sim.simple.works.crew.workers_of(building).size())
			if sim.simple.works and (building.awaits_ground or not building.is_done()):
				info = "%s\n%s" % [sim.town.name_of(building), PlotPanel.building_text(sim.simple.works, building)]
			elif building.type == BuildingTypes.HOMESTEAD and sim.simple.works:
				var family := sim.villagers.filter(func(who: Villager) -> bool: return who.home == building.id)
				info += "\nอยู่ %d คน ทำงานประจำ %d คน" % [family.size(), family.filter(func(who: Villager) -> bool: return who.employer != 0).size()]
			elif building.type == BuildingTypes.WAREHOUSE and sim.simple.works:
				info += "\nเก็บไม้และหินได้เพิ่มชนิดละ %d" % EconomyConfig.WAREHOUSE_ROOM
			elif building.type == BuildingTypes.MEETING_HALL and sim.simple.works:
				info += "\nชาวบ้านขนไม้และหินตามใบสั่งซื้อมาเก็บที่นี่"
			if building.type in BuildingTypes.PLOTS:
				var can_grow: bool = building.is_done() and not building.awaits_ground and building.tier < BuildingTypes.PLOT_TIERS.get(building.type, 0)
				info += "\nคลิกเพื่อ%s" % ("อัปเกรดหรือย้าย" if can_grow else "ดูคนในบ้านหรือย้าย" if building.type == BuildingTypes.HOMESTEAD and building.is_done() else "รับซื้อของหรือย้าย" if building.type == BuildingTypes.MEETING_HALL else "รับรายได้หรือย้าย" if building.type == BuildingTypes.MARKET_SQUARE and building.is_done() else "ย้าย")
			if building.type == BuildingTypes.COTTAGE:
				var people := sim.villagers.filter(func(who: Villager) -> bool: return who.home == building.id).size()
				info += "\nคนในบ้าน %d/%d" % [people, Housing.places_of(building)]
	_info.low = maxf(HoverPanel.ABOVE_BAR if _build_bar.visible else HoverPanel.LOW, HoverPanel.LOW + Compass.SIZE + 8.0 if _compass.visible else 0.0)
	_info.is_near = _build.frames_homes()
	_info.is_instant = _info.is_near
	_info.show_tips(PackedStringArray(), PackedStringArray())
	_info.show_text(info, _build.problem_text())


## ชี้อาคารชนิดนี้ครั้งแรกๆ บอกว่าวางตรงไหนดีและควรเลี่ยงอะไร อ่านจบแล้วไม่ขึ้นอีก
func _first_look(type: StringName) -> Dictionary:
	if type != _looked_at:
		if _look_time > LEARN_SECONDS:
			_known.append(String(_looked_at))
			Settings.write("game", "tips_seen", _known)
		_looked_at = type
		_look_time = 0.0
	if type == &"" or String(type) in _known:
		return {}
	_look_time += get_process_delta_time()
	return {&"good": PackedStringArray([Tips.good_of(type)]), &"bad": PackedStringArray([Tips.bad_of(type)])}


func _gate_text(wall: Building) -> String:
	var gate := "ประตูพัง ผ่านเข้าออกได้" if sim.ramparts.gate <= 0.0 else "ประตูแข็งแรง %d%%" % ceili(sim.ramparts.gate * 100.0)
	if sim.ramparts.gate < 1.0 and wall.is_done():
		gate += "\nชาวบ้านจะมาซ่อมเมื่อสงบ ใช้ %s" % Goods.describe(sim.ramparts.mend_cost())
	return gate


func _neighbors_text(house: Building) -> String:
	var names := PackedStringArray()
	for villager in sim.villagers:
		if villager.home == house.id:
			names.append(villager.name)
	var text := "\nคนในบ้าน %d/%d: %s" % [names.size(), Housing.places_of(house), ", ".join(names) if names else "ยังไม่มี"]
	var yard := sim.town.yard_of(house.id)
	if yard:
		text += "\nใช้ลานกองไฟร่วมกัน %d หลัง" % yard.homes.size()
	for liked: StringName in sim.surroundings.cheers_of(house.id):
		text += "\n" + Surroundings.CHEER_NAMES[liked]
	var noise := sim.surroundings.level_of(house.id)
	if noise > 0.0:
		text += "\n%s (%s)" % [sim.surroundings.reason_of(house.id), "รบกวนมาก" if noise >= 0.5 else "รบกวนเล็กน้อย"]
	for feeling in sim.pollution.feelings(house.id):
		text += "\n" + str(feeling.text)
	return text
