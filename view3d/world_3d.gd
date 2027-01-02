class_name World3DView
extends Node3D
## ภาพ 3D ของเมือง มีเมธอดชุดเดียวกับ view/world_2d.gd ให้ view/main.gd เรียก
## ปุ่ม T: เวลาเดินเอง > กลางวันตลอด > เย็นตลอด > กลางคืนตลอด (เปลี่ยนแค่ภาพและเสียง คนยังตื่นและนอนตามนาฬิกา)

signal site_move_requested(site: Building)

## หัวของคนสูงจากพื้นเท่านี้
## ปรับที่ดินผืนใหญ่มีฝุ่นไม่เกินราวนี้จุด
## สีคำที่ลอยขึ้นตอนดื่มยาแต่ละชนิด (Potions.Kind)
const POTION_COLORS: Array[Color] = [Color("ff9c90"), Color("ffc27a"), Color("a9d2f7")]
const HEAD := Vector3(0, 1.6, 0)
const ZONE_COLOR := Color(1.0, 0.85, 0.3)
const GHOST_OK := Color(0.45, 1.0, 0.45, 0.45)
const GHOST_BAD := Color(1.0, 0.25, 0.2, 0.5)
const HELD_NAMES: Array[String] = ["กลางวันตลอด", "เย็นตลอด", "กลางคืนตลอด"]
## ชั่วโมงที่บ้านก่อไฟทำอาหารหรือให้ความอบอุ่น และชั่วโมงที่โรงงานก่อไฟ
const HOME_FIRE: Array[Vector2] = [Vector2(5.0, 9.0), Vector2(16.0, 23.5)]
const WORK_FIRE: Array[Vector2] = [Vector2(6.5, 18.5)]
const LAMP_STEP := 0.02
## ระยะบนจอที่ถือว่าชี้โดนคน
## เครื่องมือที่ชี้อาคาร ไม่ใช่ชี้พื้น และช่วงความสูงที่ค้นหาอาคารตามสายตา
const POINTING: Array[BuildController.Tool] = [BuildController.Tool.NONE, BuildController.Tool.UPGRADE]
const PICK_HEIGHT := 9.0
const PICK_STEP := 0.4
const PICK_PIXELS := 26.0
## ความสูงของชานหอยาม
const TOWER_TOP := 3.4
## ชั่วโมงที่วิหารตีระฆัง
## รัศมีเส้นลานดวล หน่วยเป็นช่อง คนมุงยืนอยู่นอกเส้น
const DUEL_RING := 1.55
const BELL_HOURS: Array[int] = [7, 12, 18]

var camera := GameCamera3D.new()
var daylight := Daylight.new()
var _sim: Simulation
var _build: BuildController
var _ground := GroundView.new()
var _zones := MarksView.new(0.035)
var _zone_patches := ZoneShapes.new(0.09)
var _preview := MarksView.new(0.055)
var _pop := LandPop.new()
## เขตล่าสัตว์อยู่บนป่าเสมอ ต้นไม้บังพื้นมิด จึงระบายสีที่ระดับพุ่มใบ
var _canopy := MarksView.new(1.8, true)
var _cursor := ChalkRing.new()
## เส้นทองรอบบ้านที่เปิดการ์ดอยู่
var _chosen := ChalkRing.new(Color("ffd45e"))
var _duel_ring := ChalkRing.new(Color("fff3d6"))
var _buildings: Dictionary[int, BuildingView3D] = {}
var _villagers: Array[VillagerView3D] = []
## งานวาดที่ค้างหลังเมืองเปลี่ยน ทำเฟรมละอย่าง เกมจึงไม่กระตุกตอนวางของ
var _chores: Array[Callable] = []
## เวลาประกอบบ้านต่อเฟรม (ไมโครวินาที) บ้านที่เหลือรอใน _late เฟรมละส่วน จนครบจึงทำงานอื่นใน _chores ต่อ
const RAISE_TIME := 6000
var _late: Dictionary[int, bool] = {}
var _yards: Dictionary[Vector2i, YardView3D] = {}
var _foes: Dictionary[int, FoeView3D] = {}
## กำลังล้มลง ไม่อยู่ในเกมแล้ว
var _fallen_foes: Array[FoeView3D] = []
## ฝูงที่พักอยู่นอกหมู่บ้านและเมฆต่อสู้
var _packs := PacksView.new()
var _flag := FlagView.new()
## ธงเฝ้าย่านของฮีโร่
var _posts := Node3D.new()
var _props := PropsView.new()
var _streets := StreetsView.new()
var _bridges := BridgesView.new()
var _road_ghost: RoadGhost
## ทางที่ลากอยู่ และเมืองตอนที่วาดไว้
var _road_plan: Dictionary[Vector2i, int] = {}
var _road_plan_age := -1
var _courts: CourtsView
var _water_plants := WaterPlants.new()
var _cliffs := CliffsView.new()
var _brooks := BrooksView.new()
var _streams := HighWater.new()
var _sounds := TownSounds.new()
## ของที่มีเฉพาะแนวภาพวาด
var _nature: PaintedNature
var _critters: Critters
var _wildlife: Wildlife
var _wayfarers: Wayfarers
var _skies: SkiesView
var _ruins := RuinsView.new()
var _merchant: MerchantView
## เกวียนที่ขนของไปให้เมืองเพื่อนบ้าน
var _carts: Array[MerchantView] = []
var _festival: FestivalView
var _last_hour := -1
var _footprints: Footprints
var _drift: Drift
var _mist: Mist
var _cloud_fog: CloudFog3D
var _mirror: WaterMirror
var _finish: ShaderMaterial
## ช่วงเวลาที่ผู้เล่นให้อยู่กับที่ -1 คือเดินเองตามเกม
var _held := -1
var _shown_lamp := -1.0
var _until_smoke := 0.0
var _road_count := 0
var _last_tool := BuildController.Tool.NONE
var _last_shift: HomeShift
## บ้านตัวอย่างของแปลงที่ยังไม่ได้สร้าง ขึ้นและเปลี่ยนตามพู่กันทันที
var _lots := LotsView.new()
var _ghost: Node3D
## ต้นไม้และดอกไม้ป่า
var _wild: NatureView
## ชนิด แบบ และขนาดของตัวอย่างที่แสดงอยู่
var _ghost_kind: Array = []
## แปลงที่กำลังย้าย ซ่อนไว้ เห็นแต่ตัวแบบที่ตามเมาส์ 0 คือไม่มี
var _away := 0
## คนที่ผู้เล่นเปิดประวัติดูอยู่ และกล้องตามเขาหรือไม่
var _watched: Villager
var _ring := MeshInstance3D.new()
var _arrow := MeshInstance3D.new()
var _wagon: MeshInstance3D
var _plans := PlanView.new()
var _ghost_overlay := StandardMaterial3D.new()
## บ้านและบ่อน้ำที่กำลังจะรื้อ ย้อมแดงไว้
var _doomed: Array[int] = []
var _doom_overlay := StandardMaterial3D.new()
var _parting := Parting.new()
## เวลาที่ยังไม่ได้ขยับภาพตอนรื้อ ขยับ 30 ครั้งต่อวินาทีพอ
var _parting_due := 0.0
var _is_parting := false


## โลกใบใหญ่: ของละเอียดเฉพาะรอบกล้อง ว่างคือแผนที่ธรรมดา
var _nearby: Nearby


## งานคิดทั้งแผนที่ก่อน setup() เรียกในเธรดได้
func think(sim: Simulation) -> void:
	_ground.think(sim)


func _watch_nearby(nature: NatureView) -> void:
	_nearby = Nearby.new(_sim.world.size)
	_nearby.think = func(region: Vector2i, area: Rect2i) -> Dictionary:
		if FarLand.is_sea(_sim.world, region):
			return {}
		return {"ground": _ground.shape_of(area), "rocks": _cliffs.places_in(area), "plants": _water_plants.plants_in(area)}
	# ผืนที่เป็นทะเลล้วนไม่มีอะไรให้วาด
	var on_land := func(what: Callable) -> Callable:
		return func(region: Vector2i, area: Rect2i, data: Dictionary) -> void:
			if not data.is_empty():
				what.call(region, area, data)
	var steps: Array[Callable] = [
		func(region: Vector2i, area: Rect2i, data: Dictionary) -> void:
			_ground.show_area(area, data.ground)
			_ground.far_land.cover(region, true),
		func(_region: Vector2i, area: Rect2i, data: Dictionary) -> void: _cliffs.show_area(area, data.rocks),
		func(_region: Vector2i, area: Rect2i, data: Dictionary) -> void: _water_plants.show_area(area, data.plants),
		func(region: Vector2i, _area: Rect2i, _data: Dictionary) -> void: _brooks.show_region(region)]
	var part := Nearby.REGION / nature.chunk_size
	# ผืนย่อยใหญ่เท่าผืนต้นไม้ งานต่อขั้นจึงสั้น
	var part_of := func(chunk: Vector2i) -> Rect2i: return Rect2i(chunk * nature.chunk_size, Vector2i.ONE * nature.chunk_size)
	for y in part:
		for x in part:
			steps.append(func(region: Vector2i, _area: Rect2i, _data: Dictionary) -> void: _streams.show_area(part_of.call(region * part + Vector2i(x, y))))
			steps.append(func(region: Vector2i, _area: Rect2i, _data: Dictionary) -> void: nature.show_chunk(region * part + Vector2i(x, y)))
	for step in steps:
		_nearby.steps.append(on_land.call(step))
	_nearby.drop = func(region: Vector2i, area: Rect2i) -> void:
		if not _ground.has_area(area):
			return
		_ground.drop_area(area)
		_ground.far_land.cover(region, false)
		_cliffs.drop_area(area)
		_water_plants.drop_area(area)
		_brooks.drop_region(region, _nearby)
		for y in part:
			for x in part:
				nature.drop_chunk(region * part + Vector2i(x, y))
				_streams.drop_area(part_of.call(region * part + Vector2i(x, y)))


## คลิกซ้ายอาจวางหรือรื้อของ เธรดที่กำลังอ่านแผนที่ต้องเสร็จก่อนแผนที่เปลี่ยน
func _input(event: InputEvent) -> void:
	if _nearby and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_nearby.settle()


func _exit_tree() -> void:
	if _nearby:
		_nearby.settle()


## ของรอบกล้องตามกล้องไป วางของอยู่ก็รอให้เสร็จก่อน
func _stream() -> void:
	var cell := Grid3D.to_cell(camera.focus)
	_nearby.follow(cell)
	if not _ground.follow(cell):
		_nearby.carry_on()


## info คือข้อมูลที่ view_state() เคยคืนไว้ ว่างเปล่าถ้าเป็นเมืองใหม่
func setup(sim: Simulation, build: BuildController, info: Dictionary) -> void:
	_sim = sim
	_build = build
	add_child(daylight)
	_ground.setup(sim)
	add_child(_ground)
	add_child(_props)
	if Look.painted:
		_courts = CourtsView.new()
		add_child(_courts)
		_courts.setup(sim)
		_props.reserved = _courts.taken
	_props.setup(sim)
	add_child(_streets)
	_streets.setup(sim)
	add_child(_bridges)
	_bridges.setup(sim)
	_road_ghost = RoadGhost.new(sim.town)
	add_child(_road_ghost)
	if Look.painted:
		add_child(_water_plants)
		_water_plants.setup(sim, _ground.shores)
		add_child(_streams)
		_streams.setup(sim)
		add_child(_cliffs)
		_cliffs.setup(sim, _ground.soils)
		add_child(_brooks)
		_brooks.setup(sim, _ground.soils)
	var nature := PaintedNature.new() if Look.painted else NatureView.new()
	add_child(nature)
	if Look.painted:
		_nature = nature
		_nature.furnished = _props.furnished
		_nature.soils = _ground.soils
	nature.setup(sim)
	if Look.painted:
		_paint_scene()
	_cloud_fog = CloudFog3D.new()
	add_child(_cloud_fog)
	_cloud_fog.setup(sim)
	_show_wagon()
	sim.town.changed.connect(_show_wagon)
	sim.exodus.parked.connect(_show_wagon)
	add_child(_sounds)
	for marks: Node3D in [_zones, _zone_patches, _cursor, _chosen, _preview, _canopy]:
		add_child(marks)
	_ring.mesh = _ring_mesh()
	_arrow.mesh = _arrow_mesh()
	for mark: MeshInstance3D in [_ring, _arrow]:
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.hide()
		add_child(mark)
	_ghost_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_doom_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_doom_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_doom_overlay.albedo_color = GHOST_BAD
	camera.limit = Vector2(sim.world.size) * Grid3D.CELL
	camera.furthest = GameCamera3D.DISTANCE_MAX_BIG if sim.world.has_zones() else GameCamera3D.DISTANCE_MAX
	var view: Dictionary = info.get("camera3d", {})
	camera.home = Vector3(sim.world.heart.x, 0, sim.world.heart.y) * Grid3D.CELL
	camera.focus = view.get("focus", camera.home)
	camera.yaw = view.get("yaw", GameCamera3D.HOME_YAW)
	camera.pitch = view.get("pitch", GameCamera3D.HOME_PITCH)
	camera.distance = view.get("distance", GameCamera3D.HOME_DISTANCE)
	add_child(camera)
	camera.snap()
	camera.make_current()
	if sim.world.is_vast():
		_watch_nearby(nature)
		_ground.follow(Grid3D.to_cell(camera.focus))
		_nearby.fill(Grid3D.to_cell(camera.focus))
	for villager in sim.villagers:
		_add_villager(villager)
	sim.villager_joined.connect(_add_villager)
	sim.villager_died.connect(_remove_villager)
	sim.villager_left.connect(_remove_villager)
	sim.villager_set_out.connect(_remove_villager)
	sim.villager_returned.connect(_add_villager)
	sim.construction.finished.connect(func(_done: Building) -> void: _sounds.event(&"build"))
	if sim.simple and sim.simple.works:
		sim.simple.works.finished.connect(func(_done: Building) -> void: _sounds.event(&"build"))
	if sim.simple == null:
		sim.villager_joined.connect(func(_who: Villager) -> void: _sounds.event(&"welcome"))
		sim.villager_left.connect(func(_who: Villager) -> void: _sounds.event(&"farewell"))
	sim.town.quarter.planned.connect(func() -> void:
		if sim.simple:
			_sounds.event(&"build"))
	sim.villager_died.connect(func(_who: Villager) -> void: _sounds.event(&"farewell"))
	sim.memories.recorded.connect(_show_feeling)
	_watch_battle()
	_merchant = MerchantView.new()
	add_child(_merchant)
	sim.trade.arrived.connect(func(_place: Region.Place) -> void: _sounds.event(&"bell"))
	sim.trade.dealt.connect(func(_is_sale: bool, _kind: Goods.Kind, _amount: int, _coins: int) -> void: _sounds.event(&"coins"))
	sim.requests.arrived.connect(func(_request: Dictionary) -> void: _sounds.event(&"bell"))
	sim.requests.filled.connect(func(_request: Dictionary) -> void: _sounds.event(&"coins"))
	_festival = FestivalView.new(sim)
	add_child(_festival)
	sim.stories.came.connect(func() -> void: _sounds.event(&"bell"))
	sim.eras.advanced.connect(func(_era: int) -> void: _celebrate(18))
	sim.eras.won.connect(func() -> void: _celebrate(40))
	sim.siege.planned.connect(_sounds.event.bind(&"horn"))
	sim.siege.ended.connect(func(_beaten: int) -> void: _celebrate(12))
	sim.festival.began.connect(func() -> void: _sounds.event(&"glory"))
	_road_count = sim.town.road_cells().size()
	_sync_buildings(false)
	# เมืองที่มีแค่บ้านกับทางไม่มีอะไรให้ขาด
	if sim.simple == null:
		add_child(NeedMarks.new(sim, _buildings))
	add_child(NameTags.new(sim, _villagers, _foes, hovered_villager))
	add_child(_packs)
	_packs.setup(sim)
	_ground.things = [_props.feet, _streets.feet]
	if _courts:
		_ground.things.append(_courts.feet)
	_ground.show_feet()
	add_child(_parting)
	if sim.simple and Look.painted:
		var warmup := Warmup.new()
		add_child(warmup)
		warmup.setup(sim.town, camera, [_ghost_overlay, _doom_overlay] as Array[Material])
	_wild = nature
	_wild.is_patient = true
	sim.town.taken_away.connect(_see_off)
	sim.town.lifted.connect(_lift)
	# เนินเตี้ยราบลงก่อนที่อาคารจะวางตัว แล้วค่อยวาดของรอบๆ ใหม่
	# ทำเฟรมละอย่าง คลิกวางของจึงไม่ค้าง
	_ground.is_patient = true
	_ground.settled.connect(_reset_around.bind(nature))
	sim.town.changed.connect(_play_change)
	var chores: Array[Callable] = [_ground.settle, _ground.settle_roads, _lay_roads, _sync_buildings.bind(true), _show_road_plan, _props.refresh, _streets.refresh, _bridges.refresh, _ground.refresh, _ground.show_feet, nature.refresh]
	if Look.painted:
		chores.append(_water_plants.refresh)
		chores.append(_cliffs.refresh)
	if _courts:
		chores.insert(5, _courts.refresh)
	if _nature:
		chores.append(func() -> void: _nature.take_sides(_props.furnished))
	sim.town.changed.connect(func() -> void:
		# ของที่ค้างอยู่ทำใหม่ตามลำดับเดิม พื้นมาก่อนบ้านเสมอ
		_chores.assign(chores + _chores.filter(func(chore: Callable) -> bool: return chore not in chores)))
	# เปลี่ยนฤดู ไร่เปลี่ยนพืช วาดเฉพาะพื้นแปลงและต้นพืช
	sim.town.crops.changed.connect(func() -> void:
		for chore: Callable in [_ground.refresh, chores[-1]] if _nature else [_ground.refresh]:
			if chore not in _chores:
				_chores.append(chore))
	sim.world.land_changed.connect(_reshape_land.bind(nature))
	add_child(_lots)
	_lots.setup(sim, build)
	# ผังเปลี่ยนแล้ว บ้านตัวอย่างขึ้นในเฟรมถัดไป
	sim.town.quarter.planned.connect(func() -> void: _lots.is_waiting = true)
	sim.town.changed.connect(func() -> void: _lots.is_waiting = true)
	_show_lots()
	sim.zones.changed.connect(_show_zones)
	_show_zones()
	add_child(ClearingMarks.new(sim))
	add_child(_plans)
	_plans.setup(sim)
	var marks := PlanMarks.new(sim, func(site: Building) -> Vector3:
		return _buildings[site.id].crown() if _buildings.has(site.id) else Grid3D.to_world(site.middle()), _plans)
	marks.move_requested.connect(site_move_requested.emit)
	add_child(marks)
	var virtues := VirtuesView.new()
	add_child(virtues)
	virtues.setup(sim, build)
	add_child(_pop)
	_pop.setup(sim.world)
	add_child(LandPlansView.new(sim, _pop))
	var sculpt := SculptView.new()
	add_child(sculpt)
	sculpt.setup(sim, build)
	build.preview_changed.connect(_show_preview)
	_show_road_plan()
	var fire := FireView.new()
	add_child(fire)
	fire.top_of = func(id: int) -> Vector3: return _buildings[id].crown()
	fire.setup(sim)
	sim.town.changed.connect(func() -> void:
		if build.shows_air:
			_show_preview())


## เนินเตี้ยหรือลำธารตรงนี้เปลี่ยน ต้นไม้ หญ้า และน้ำวาดใหม่
func _reset_around(cells: Array[Vector2i], nature: NatureView) -> void:
	_brooks.touch(cells)
	_bridges.touch(cells)
	nature.reshape(cells)
	for chore: Callable in [_brooks.reshape, _streets.reshape, _bridges.reshape, _critters.reshape, _ruins.reshape]:
		if chore not in _chores:
			_chores.append(chore)


## ปรับพื้นใต้ทางทีละส่วนจนครบ บ้านที่จะวางรออยู่ถัดไปในคิว
func _lay_roads() -> void:
	if _ground.lay_roads():
		_chores.push_front(_lay_roads)


## พื้นเปลี่ยนรูปทันที ของที่เหลือวาดใหม่เฟรมละอย่าง ฝุ่นช่วยบังระหว่างนั้น
func _reshape_land(cells: Array[Vector2i], nature: NatureView) -> void:
	var shaped := cells
	_pop.before(shaped)
	var is_wet := _pop.touches_water(shaped)
	cells = _ground.reshape(cells, is_wet)
	_brooks.touch(cells)
	_bridges.touch(cells)
	_pop.after(shaped)
	if Look.painted:
		var chores: Array[Callable] = [_cliffs.reshape, _brooks.reshape, _bridges.reshape, _critters.reshape, _wildlife.reshape, _ruins.reshape]
		if is_wet:
			chores.append_array([_streams.reshape, _water_plants.reshape])
		for chore in chores:
			if chore not in _chores:
				_chores.append(chore)
	nature.reshape(cells)
	_sounds.event(&"build")


func _watch_battle() -> void:
	add_child(_flag)
	_flag.refresh(_sim.battle)
	_sim.battle.flag_changed.connect(func() -> void:
		_flag.refresh(_sim.battle)
		if _sim.battle.order != Battle.Order.NONE:
			_sounds.alarm(&"horn"))
	_sim.raids.sighted.connect(func(kind: Foe.Kind, _count: int, _from: Vector2i) -> void:
		_sounds.alarm(&"howl" if kind == Foe.Kind.WOLF else &"horn"))
	_sim.raids.fell.connect(func(enemy: Foe) -> void:
		if _foes.has(enemy.id):
			_foes[enemy.id].fall()
			_fallen_foes.append(_foes[enemy.id])
			_foes.erase(enemy.id))
	_sim.raids.struck.connect(func(enemy: Foe, victim: Villager) -> void:
		var place := Grid3D.to_world(victim.position)
		if _foes.has(enemy.id):
			_foes[enemy.id].strike(place)
		_sounds.strike(&"bite" if enemy.kind == Foe.Kind.WOLF else &"hit", place)
		for view in _villagers:
			if view.villager == victim:
				view.be_hit())
	_sim.raids.fell.connect(func(_enemy: Foe) -> void: _show_gate())
	_sim.raids.ended.connect(func(_kind: Foe.Kind, _beaten: int, _lost: Dictionary) -> void: _show_gate())
	_sim.ramparts.changed.connect(_show_gate)
	_sim.ramparts.gate_struck.connect(func(enemy: Foe) -> void:
		var place := RampartModel.gate_place(_sim.town.rampart())
		if _foes.has(enemy.id):
			_foes[enemy.id].strike(place)
		_sounds.strike(&"hit", place))
	_watch_heroes()
	_watch_duels()
	_sim.battle.tower_shot.connect(func(tower: Building, enemy: Foe, is_hit: bool) -> void:
		var goal := Grid3D.to_world(enemy.position)
		add_child(ShotView.new(RampartModel.bow_place(tower) if tower.type == BuildingTypes.RAMPART else Grid3D.to_world(tower.middle()) + Vector3(0, TOWER_TOP, 0), goal))
		_sounds.strike(&"bow", goal)
		if is_hit and _foes.has(enemy.id):
			_foes[enemy.id].be_hit())
	_sim.battle.struck.connect(func(who: Villager, enemy: Foe, is_hit: bool) -> void:
		if Battle.reach_of(who) > Battle.REACH:
			_shoot(who, Grid3D.to_world(enemy.position))
		if is_hit and _foes.has(enemy.id):
			_foes[enemy.id].be_hit()
			_sounds.strike(&"hit", _foes[enemy.id].position))


## สร้างและลบภาพผู้บุกรุกให้ตรงกับเกม
func _watch_heroes() -> void:
	add_child(_posts)
	_show_posts()
	_sim.heroes.posts_changed.connect(_show_posts)
	_sim.heroes.used_skill.connect(func(who: Villager, at: Vector2) -> void:
		var place := Grid3D.to_world(at)
		if who.hero in [Heroes.Kind.MAGE, Heroes.Kind.RANGER]:
			_shoot(who, place, true).landed.connect(func() -> void: add_child(SkillEffect.at_target(place, who.hero)))
		else:
			add_child(SkillEffect.at_target(place, who.hero))
		_sounds.strike([&"slash", &"horn_short", &"slash", &"bow", &"magic", &"heal", &"slash", &"horn_short"][who.hero], place)
		_view_of(who).shout(Heroes.SKILL_NAMES[who.hero]))
	_sim.potions.drunk.connect(func(who: Villager, kind: Potions.Kind) -> void:
		var view := _view_of(who)
		if view and view.visible:
			view.shout(Potions.NAMES[kind], POTION_COLORS[kind])
			if kind == Potions.Kind.HEAL:
				_sounds.strike(&"heal", view.position))
	for change: Signal in [_sim.heroes.risen, _sim.heroes.leveled]:
		change.connect(func(who: Villager) -> void:
			add_child(SkillEffect.glory(Grid3D.to_world(who.position))))
	_sim.heroes.risen.connect(func(_who: Villager) -> void: _sounds.event(&"glory"))


## ผู้ท้าไม่ได้อยู่ในรายชื่อชาวบ้าน จึงสร้างและลบภาพตามคำท้า เปิดเซฟกลางคันก็มีเขายืนอยู่
func _watch_duels() -> void:
	var duels := _sim.duels
	add_child(_duel_ring)
	if duels.guest:
		_add_villager(duels.guest.who)
	_show_duel_ring()
	duels.coming.connect(func(rival: Rival) -> void: _add_villager(rival.who))
	duels.left.connect(func(rival: Rival) -> void: _remove_villager(rival.who))
	duels.came.connect(func(_rival: Rival) -> void: _sounds.event(&"horn_short"))
	for change: Signal in [duels.accepted, duels.ended, duels.called_off, duels.left]:
		change.connect(func(_a: Variant = null, _b: Variant = null) -> void: _show_duel_ring())
	duels.struck.connect(func(who: Villager, other: Villager, is_hit: bool, is_skill: bool) -> void:
		var place := Grid3D.to_world(other.position)
		if Battle.reach_of(who) > Battle.REACH:
			_shoot(who, place, is_skill)
		if is_skill:
			add_child(SkillEffect.glint(place, who.hero))
			_view_of(who).shout(Heroes.SKILL_NAMES[who.hero])
		if is_hit:
			_view_of(other).be_hit()
			_sounds.strike(&"hit", place))
	duels.rallied.connect(func(who: Villager) -> void: _view_of(who).shout("ฮึดสู้!", SkillEffect.GOLD))
	duels.ended.connect(func(result: Dictionary) -> void:
		var winner := _sim.battle.villager(result.champion.id) if result.won else duels.guest.who
		if winner:
			add_child(SkillEffect.glory(Grid3D.to_world(winner.position)))
		_sounds.event(&"glory"))


## เส้นชอล์กรอบลานตั้งแต่รับคำท้าจนดวลจบ มีเวทีประลองแล้วไม่ต้องขีด
func _show_duel_ring() -> void:
	var is_on := _sim.duels.state in [Duels.State.GATHERING, Duels.State.FIGHTING, Duels.State.BOWING] and not _sim.duels.is_in_arena()
	var corners := PackedVector2Array()
	for i in 12 if is_on else 0:
		corners.append(_sim.duels.middle() + Vector2.from_angle(TAU * i / 12.0) * DUEL_RING)
	_duel_ring.outline(corners)


func _view_of(who: Villager) -> VillagerView3D:
	for view in _villagers:
		if view.villager == who:
			return view
	return null


## ท่าของจอมเวทและนักธนูมีสี การยิงธรรมดาเป็นลูกธนู
func _shoot(who: Villager, target: Vector3, is_skill := false) -> ShotView:
	var is_magic := is_skill or who.hero in [Heroes.Kind.MAGE, Heroes.Kind.HEALER]
	var shot := ShotView.new(Grid3D.to_world(who.position), target, SkillEffect.COLORS[who.hero] if is_magic else Color.TRANSPARENT)
	add_child(shot)
	return shot


func _celebrate(count: int) -> void:
	_sounds.event(&"glory")
	add_child(Fireworks.new(Grid3D.to_world(Vector2(_sim.world.heart)), count))


func _show_posts() -> void:
	for child in _posts.get_children():
		child.queue_free()
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for post in _sim.heroes.posts:
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.85), Grid3D.to_world(Vector2(post))))
		colors.append(Color("e0a83c"))
	if places:
		Look.scatter(_posts, &"p_flag", places, colors, Look.body())


func _show_foes(fraction: float, delta: float) -> void:
	for enemy in _sim.raids.foes:
		if not _foes.has(enemy.id):
			_foes[enemy.id] = FoeView3D.new(enemy)
			add_child(_foes[enemy.id])
		_foes[enemy.id].show_at(fraction, delta)
		if _sim.fog.enabled and not _sim.fog.is_explored(enemy.cell()):
			_foes[enemy.id].visible = false
	if _foes.size() > _sim.raids.foes.size():
		for id: int in _foes.keys():
			if _sim.raids.foe(id) == null:
				_foes[id].queue_free()
				_foes.erase(id)
	# ตัวที่ล้มจบแล้วลบตัวเองไป เหลือแต่ช่องว่างในรายการ
	_fallen_foes = _fallen_foes.filter(func(view: Variant) -> bool: return is_instance_valid(view) and not view.is_queued_for_deletion())
	for view: FoeView3D in _fallen_foes:
		view.show_at(fraction, delta)


## ย้ายกล้องไปดูช่องนั้น
func go_home() -> void:
	camera.go_home()


func look_at_cell(cell: Vector2i) -> void:
	camera.following = false
	camera.focus = Grid3D.to_world(Vector2(cell))
	camera.distance = minf(camera.distance, 40.0)


func _paint_scene() -> void:
	_footprints = Footprints.new(_sim.world.size)
	Look.grass().set_shader_parameter(&"steps", _footprints.texture)
	Look.grass().set_shader_parameter(&"steps_size", Vector2(_footprints.tile))
	_critters = Critters.new()
	add_child(_critters)
	_critters.setup(_sim)
	_wildlife = Wildlife.new()
	add_child(_wildlife)
	_wildlife.setup(_sim)
	_sim.town.changed.connect(_wildlife.reshape)
	_wayfarers = Wayfarers.new()
	add_child(_wayfarers)
	_wayfarers.setup(_sim)
	_skies = SkiesView.new(_sim)
	add_child(_skies)
	add_child(_ruins)
	_ruins.setup(_sim)
	Look.set_season(Seasons.time_of_year(_sim.seconds_played()))
	_drift = Drift.new()
	add_child(_drift)
	var layer := CanvasLayer.new()
	layer.layer = -1
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if Mist.is_on:
		_mist = Mist.new()
		add_child(_mist)
	_mirror = WaterMirror.new()
	add_child(_mirror)
	_mirror.setup(_sim)
	_finish = ShaderMaterial.new()
	_finish.shader = preload("res://view3d/painted/finish.gdshader")
	sheet.material = _finish
	layer.add_child(sheet)
	add_child(layer)


func _move_scene(delta: float) -> void:
	Look.advance(delta)
	if _footprints.is_due(delta):
		for view in _villagers:
			if view.visible and view.villager.is_walking():
				_footprints.step_on(view.position)
		_footprints.refresh()
	_critters.update(delta, _footprints)
	var night := clampf(daylight.lamp_power / 1.5, 0.0, 1.0)
	_wildlife.update(delta, night, camera.focus, _footprints)
	_ruins.show_at(night)
	daylight.stars = move_toward(daylight.stars, _skies.show_at(camera, camera.distance, delta), delta * 0.4)
	_drift.follow(camera.focus, camera.distance)
	if _mist:
		_mist.show_at(daylight.hour, camera.distance)
	if _cloud_fog:
		_cloud_fog.show_at(daylight.hour)
	_mirror.follow(camera, daylight.air, delta)
	_finish.set_shader_parameter(&"haze", daylight.haze_on(camera))
	_finish.set_shader_parameter(&"day", 1.0 - 0.45 * daylight.lamp_power / 1.5)


## เทียบกับชั่วโมงก่อนหน้า จึงดังครั้งเดียวต่อชั่วโมงแม้เร่งเวลา
func _ring_bell() -> void:
	var hour := int(_sim.hour())
	if hour != _last_hour and _last_hour != -1 and hour in BELL_HOURS and _sim.town.count_of(BuildingTypes.CHAPEL) > 0:
		_sounds.event(&"bell")
	_last_hour = hour


func view_state() -> Dictionary:
	return {"camera3d": {
		"focus": camera.focus, "yaw": camera.yaw, "pitch": camera.pitch, "distance": camera.distance}}


## ตอนไม่ได้วางของ ชี้ตรงไหนของตัวอาคารก็นับเป็นอาคารนั้น ไม่ใช่พื้นที่อยู่ข้างหลัง
func hovered_cell() -> Vector2i:
	if _build.tool in POINTING:
		var building := building_under(get_viewport().get_mouse_position())
		if building:
			return building.origin
	return Vector2i(hovered_point().round())


## อาคารแรกที่เส้นสายตาผ่านจุดนี้บนจอ ไล่จากระดับยอดหลังคาลงมาถึงพื้น
func building_under(pixel: Vector2) -> Building:
	var from := camera.project_ray_origin(pixel)
	var along := camera.project_ray_normal(pixel)
	if along.y > -0.05:
		return null
	var ground := Grid3D.ground_point(from, along)
	var length := minf(PICK_HEIGHT / -along.y, from.distance_to(ground))
	var steps := ceili(length / PICK_STEP)
	for i in steps + 1:
		var point := ground - along * length * (1.0 - float(i) / steps)
		var building := _sim.town.building_at(Vector2i((Vector2(point.x, point.z) / Grid3D.CELL).round()))
		if building and _buildings.has(building.id) and _buildings[building.id].holds(point):
			return building
	return null


## จุดที่เมาส์ชี้ หน่วยเป็นช่อง
func hovered_point() -> Vector2:
	var mouse := get_viewport().get_mouse_position()
	var ground := Grid3D.ground_point(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	return Vector2(ground.x, ground.z) / Grid3D.CELL


func hovered_villager() -> Villager:
	var mouse := get_viewport().get_mouse_position()
	var nearest: Villager = null
	var best := PICK_PIXELS
	for view in _villagers:
		var middle := view.position + Vector3(0, 0.6, 0)
		if not view.visible or camera.is_position_behind(middle):
			continue
		var gap := camera.unproject_position(middle).distance_to(mouse)
		if gap < best:
			best = gap
			nearest = view.villager
	return nearest


## ผู้บุกรุกที่มีคนเห็นแล้วใต้เมาส์
func hovered_foe() -> Foe:
	var mouse := get_viewport().get_mouse_position()
	var nearest: Foe = null
	var best := PICK_PIXELS * 1.3
	for view: FoeView3D in _foes.values():
		var middle := view.position + Vector3(0, 0.6, 0)
		if not view.foe.spotted or not view.visible or camera.is_position_behind(middle):
			continue
		var gap := camera.unproject_position(middle).distance_to(mouse)
		if gap < best:
			best = gap
			nearest = view.foe
	return nearest


## ฝูงที่พักอยู่นอกหมู่บ้านใต้เมาส์
func hovered_pack() -> Pack:
	return _packs.pack_at(get_viewport().get_mouse_position())


## กลุ่มที่กำลังสู้อยู่ในเมฆใต้เมาส์
func hovered_fight() -> Trip:
	return _packs.fight_at(get_viewport().get_mouse_position())


func _show_carts(fraction: float, delta: float) -> void:
	var trade := _sim.trade
	var is_here := trade.state != Trade.State.AWAY
	_merchant.show_at(trade.merchant if is_here else null, trade.place, trade.state == Trade.State.STAYING and fmod(trade.time_left, 16.0) < 5.0, fraction, delta)
	var couriers := _sim.requests.couriers
	while _carts.size() < couriers.size():
		_carts.append(MerchantView.new())
		add_child(_carts[-1])
	for i in _carts.size():
		var courier: Requests.Courier = couriers[i] if i < couriers.size() else null
		_carts[i].show_at(courier, courier.place if courier else Region.Place.SALT_BAY, false, fraction, delta)


func show_villagers(fraction: float, delta: float) -> void:
	if _lots.is_waiting:
		_show_lots()
	if _nearby and not (_late.is_empty() and _chores.is_empty()):
		_nearby.settle()
	if not _late.is_empty():
		_raise_late()
	elif not _chores.is_empty() and _chores[0] in [_ground.settle, _ground.settle_roads, _lay_roads]:
		_chores.pop_front().call()
	elif not _ground.carry_on() and not _wild.carry_on():
		if not _chores.is_empty():
			_chores.pop_front().call()
		elif not _bridges.carry_on() and _nearby:
			_stream()
	for view in _villagers:
		# ดูทั้งเท้าและหัว คนที่ขอบจอล่างอาจเห็นแค่หัว
		view.show_at(fraction, delta, camera.is_position_in_frustum(view.position) or camera.is_position_in_frustum(view.position + HEAD))
	_show_foes(fraction, delta)
	_packs.show_at(delta)
	_show_carts(fraction, delta)
	_show_watched()
	var real_delta := get_process_delta_time()
	_part(real_delta)
	_pass_time(real_delta)
	if Look.painted:
		_wayfarers.show_at(delta)
		_move_scene(real_delta)
	_sounds.update(daylight.hour, camera.distance, real_delta)
	daylight.follow(camera.distance)
	_ring_bell()
	_festival.show_at(clampf(daylight.lamp_power / 1.5, 0.0, 1.0), real_delta)
	for yard: YardView3D in _yards.values():
		yard.show_at(real_delta)
	_cursor.outline(_pointed_at())
	_plans.pointed = _sim.town.building_at(hovered_cell()) if _build.tool == BuildController.Tool.NONE and get_viewport().gui_get_hovered_control() == null else null


## มุมของอาคารที่กำลังจะวาง หรืออาคารหรือช่องที่เมาส์ชี้
func _pointed_at() -> PackedVector2Array:
	var planned := _build.planned_building()
	if planned:
		return ChalkRing.corners_of(planned)
	var cell := hovered_cell()
	if _build.tool != BuildController.Tool.NONE or not _sim.world.in_bounds(cell):
		return PackedVector2Array()
	var building := _sim.town.building_at(cell)
	return ChalkRing.corners_of(building) if building else ChalkRing.around(Rect2(cell, Vector2.ONE))


## เส้นทองรอบอาคารที่เลือก null คือไม่เลือก
func choose(building: Building) -> void:
	_chosen.outline(ChalkRing.corners_of(building) if building else PackedVector2Array())


## กลางอาคารอยู่ตรงไหนของจอ
func screen_spot(building: Building) -> Vector2:
	return camera.unproject_position(Grid3D.to_world(building.middle()) + Vector3.UP * 1.4)


## วงแหวนใต้คนที่เลือก null คือไม่เลือกใคร
func watch(villager: Villager, following: bool) -> void:
	_watched = villager
	camera.following = following and villager != null


func _show_watched() -> void:
	_ring.hide()
	_arrow.hide()
	for view in _villagers:
		if view.villager == _watched:
			_ring.visible = view.visible
			_ring.position = view.position + Vector3(0, 0.05, 0)
			_arrow.visible = view.visible
			_arrow.position = view.position + Vector3(0, 2.1 + 0.12 * sin(Time.get_ticks_msec() * 0.005), 0)
			_arrow.scale = Vector3.ONE * maxf(camera.distance / 24.0, 0.6)
			if camera.following:
				camera.focus = Vector3(view.position.x, camera.focus.y, view.position.z)


static func _ring_mesh() -> Mesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.42
	mesh.outer_radius = 0.5
	mesh.rings = 28
	mesh.ring_segments = 4
	mesh.material = _mark_material()
	return mesh


## ลูกศรชี้ลงเหนือหัว
static func _arrow_mesh() -> Mesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.2
	mesh.bottom_radius = 0.0
	mesh.height = 0.36
	mesh.radial_segments = 6
	mesh.rings = 0
	mesh.material = _mark_material()
	return mesh


## เห็นได้แม้คนอยู่หลังต้นไม้หรืออาคาร
static func _mark_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.no_depth_test = true
	material.albedo_color = Color("ffe08a")
	return material


## ให้เวลาอยู่กับที่ เริ่มเดินใหม่ด้วย release_time()
func set_time(time: Daylight.Phase) -> void:
	_held = time


func release_time() -> void:
	_held = -1


## ข้อความต่อท้ายนาฬิกา
func time_note() -> String:
	return "" if _held == -1 else "แสง: " + HELD_NAMES[_held]


func _pass_time(delta: float) -> void:
	Look.set_season(Seasons.time_of_year(_sim.seconds_played()))
	daylight.set_hour(_sim.hour() if _held == -1 else Daylight.PHASE_HOURS[_held])
	if Look.painted:
		daylight.drift_clouds(Look.now, _sim.day() + _sim.hour() / 24.0)
	_until_smoke -= delta
	if _until_smoke <= 0.0:
		_until_smoke = 0.5
		_refresh_smoke()
	if absf(daylight.lamp_power - _shown_lamp) < LAMP_STEP:
		return
	_shown_lamp = daylight.lamp_power
	_props.set_power(_shown_lamp)
	for view: BuildingView3D in _buildings.values():
		_light(view)
	for yard: YardView3D in _yards.values():
		yard.set_power(daylight.lamp_power)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_T:
		_held = _held + 1 if _held + 1 < Daylight.Phase.size() else -1


## บ้านที่มีคนอยู่ก่อไฟเช้าและเย็น โรงงานก่อไฟในเวลางาน
func _refresh_smoke() -> void:
	var lived_in: Dictionary[int, bool] = {}
	for villager in _sim.villagers:
		lived_in[villager.home] = true
	for view: BuildingView3D in _buildings.values():
		var building := view.building
		var lit: bool
		if building.type in BuildingTypes.PLOTS:
			# ในเมืองแบบ SimpleTown เวลาหยุด ปล่องไฟของหลังที่สร้างเสร็จมีควันตลอด
			lit = building.is_open()
		elif building.type == BuildingTypes.COTTAGE:
			var homes := _sim.town.buildings.values().filter(func(b: Building) -> bool:
				return b == building or (building.is_merged() and b.is_merged() and b.block == building.block))
			lit = _is_within(HOME_FIRE) and homes.any(func(b: Building) -> bool: return lived_in.has(b.id))
		else:
			lit = building.connected and _is_within(WORK_FIRE)
		view.set_smoking(lit, _sim.pollution.wind() if _sim.pollution.enabled else Vector2.ZERO)


func _is_within(spans: Array[Vector2]) -> bool:
	return spans.any(func(span: Vector2) -> bool: return daylight.hour >= span.x and daylight.hour < span.y)


func _light(view: BuildingView3D) -> void:
	view.lamp.light_energy = daylight.lamp_power
	view.lamp.visible = daylight.lamp_power > 0.0 and view.building.connected


func _add_villager(villager: Villager) -> void:
	var view := VillagerView3D.new(villager, _sim)
	_villagers.append(view)
	view.struck.connect(_sounds.strike)
	if _nature:
		view.struck.connect(func(_tool: StringName, place: Vector3) -> void: _nature.strike(place))
	add_child(view)


func _show_feeling(villager: Villager, kind: Memories.Kind) -> void:
	for view in _villagers:
		if view.villager == villager and view.visible and kind not in Emote.SILENT:
			view.feel(kind)


func _remove_villager(villager: Villager) -> void:
	for view: VillagerView3D in _villagers.filter(func(v: VillagerView3D) -> bool: return v.villager == villager):
		_villagers.erase(view)
		view.queue_free()


func _sync_buildings(animate: bool) -> void:
	for id: int in _buildings.keys():
		if not _sim.town.buildings.has(id):
			_buildings[id].queue_free()
			_buildings.erase(id)
	_late.clear()
	for id in _sim.town.buildings:
		_sync_building(id, animate, 0 if animate else -1)
	for yard: YardView3D in _yards.values():
		yard.queue_free()
	_yards.clear()
	for yard in _sim.town.yards:
		var view := YardView3D.new(yard, _sim)
		view.set_power(daylight.lamp_power)
		_yards[yard.cell] = view
		add_child(view)


## from คือเวลาที่เริ่มเฟรมนี้ หลังที่ต้องประกอบใหม่เกินเวลาแล้วรอเฟรมหน้า 0 คือรอทุกหลัง -1 คือทำทันทีทุกหลัง
func _sync_building(id: int, animate: bool, from: int) -> void:
	var building: Building = _sim.town.buildings[id]
	var tier := _sim.town.tier_of(building)
	var site := _sim.town.site_of(building)
	if from >= 0 and Time.get_ticks_usec() - from > RAISE_TIME and not BuildingModels.is_ready(building, tier, site):
		_late[id] = true
		return
	_late.erase(id)
	var is_new := not _buildings.has(id)
	if is_new:
		_buildings[id] = BuildingView3D.new(building)
		_buildings[id].town = _sim.town
		add_child(_buildings[id])
	_buildings[id].refresh(tier, site)
	_buildings[id].show_clearing(_sim.town.is_wooded(building))
	_light(_buildings[id])
	if id == _away:
		_buildings[id].hide()
	if is_new and animate and building.is_done():
		_buildings[id].rise()
	if building.type == BuildingTypes.RAMPART:
		_show_gate()


## ประตูกำแพงเปิดตอนสงบ ปิดตอนมีภัย และพังได้
func _show_gate() -> void:
	var wall := _sim.town.rampart()
	if wall and _buildings.has(wall.id):
		_buildings[wall.id].show_gate(_sim.ramparts.gate_state() if wall.is_open() else Ramparts.Gate.OPEN, _sim.ramparts.gate, not _sim.raids.is_calm())


func _raise_late() -> void:
	var from := Time.get_ticks_usec()
	for id: int in _late.keys():
		if _sim.town.buildings.has(id):
			_sync_building(id, true, from)
		else:
			_late.erase(id)
	_show_lots()


## เพิ่งรื้อทางหรือแปลงบ้าน ของในเมืองหายไปแล้ว ภาพค่อยๆ หาย
func _see_off(roads: Dictionary[Vector2i, int], plots: Array[Building]) -> void:
	_is_parting = true
	_sounds.event(&"demolish")
	_road_count = _sim.town.road_cells().size()
	_ground.let_go(roads, plots)
	for plot in plots:
		for cell in plot.cells():
			_wild.resting[cell] = Parting.SECONDS
		if _buildings.has(plot.id):
			_parting.take_plot(_buildings[plot.id])
			_buildings.erase(plot.id)
	for cell in roads:
		_wild.resting[cell] = Parting.SECONDS
	_parting.take_roads(_sim.town, roads, GroundView.planned_shape(_sim.town, roads))


## แปลงกำลังย้าย ดินตรงที่เดิมค่อยๆ มีหญ้าคลุม ตัวอาคารไปโผล่ที่ใหม่เองใน _sync_building
func _lift(plot: Building) -> void:
	_is_parting = true
	_sounds.event(&"build")
	_ground.let_go({} as Dictionary[Vector2i, int], [plot] as Array[Building])
	for cell in plot.cells():
		_wild.resting[cell] = Parting.SECONDS
	_parting.lift_plot(plot)


func _hide_moving() -> void:
	var now := _build.moving.id if _build.moving else 0
	if now == _away:
		return
	if _buildings.has(_away):
		_buildings[_away].show()
	_away = now
	if _buildings.has(_away):
		_buildings[_away].hide()


func _part(delta: float) -> void:
	if not _is_parting:
		return
	_parting_due += delta
	if _parting_due < 1.0 / 30.0:
		return
	# พื้นวาดใหม่ช้ากว่าตอนรื้อไม่กี่เฟรม จึงหายหลังช่องที่พักอยู่นิดหนึ่ง
	_is_parting = _ground.step_out(_parting_due / Parting.SECONDS) or not _wild.resting.is_empty()
	for cell: Vector2i in _wild.resting.keys():
		_wild.resting[cell] -= _parting_due
		if _wild.resting[cell] <= 0.0:
			_wild.resting.erase(cell)
			if _wild.refresh not in _chores:
				_chores.append(_wild.refresh)
	_parting_due = 0.0


## เรียกก่อนปรับโมเดล จึงเทียบกับของเดิมได้
func _play_change() -> void:
	var roads := _sim.town.road_cells().size()
	if _sim.town.buildings.keys().any(func(id: int) -> bool: return not _buildings.has(id) and not _late.has(id)):
		_sounds.event(&"build")
	elif _buildings.keys().any(func(id: int) -> bool: return not _sim.town.buildings.has(id)):
		_sounds.event(&"demolish")
	elif roads != _road_count:
		_sounds.event(&"road")
	_road_count = roads


## SimpleTown เห็นเป็นผืนสีตามชนิดของ ไม้สีเหลือง หินสีม่วง ผืนกว้างกว่าที่ลากหนึ่งช่องเพื่อให้ขอบโผล่พ้นพุ่มไม้และก้อนหิน
func _show_zones() -> void:
	if _sim.simple:
		var patches: Array[Dictionary] = []
		var by_kind := _sim.zones.cells_by_kind()
		for kind in by_kind:
			if BuildController.ZONE_COLORS.has(kind):
				var wide: Dictionary[Vector2i, bool] = {}
				for cell: Vector2i in by_kind[kind]:
					wide[cell] = true
					for near: Vector2i in Neighborhoods.around(cell):
						wide[near] = true
				patches.append({"cells": wide.keys(), "color": BuildController.ZONE_COLORS[kind]})
		_zone_patches.show_zones(patches)
		return
	var marks: Array[Dictionary] = []
	for cell in _sim.zones.cells():
		var rect := Rect2i(cell, Vector2i.ONE)
		marks.append({"rect": rect, "color": Color(ZONE_COLOR, 0.20), "filled": true})
		marks.append({"rect": rect, "color": Color(ZONE_COLOR, 0.55), "filled": false})
	_zones.show_marks(marks)


func _decor_ghost(type: StringName) -> MeshInstance3D:
	var ghost := MeshInstance3D.new()
	ghost.mesh = PropsView.decor_mesh(type, _sim.town.level())
	ghost.material_override = _ghost_overlay
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return ghost


## ตอนลากพู่กัน บ้านเดิมที่กำลังจะเปลี่ยนซ่อนไว้ เห็นแต่แบบใหม่
func _show_lots() -> void:
	var hidden := _lots.refresh()
	for view: BuildingView3D in _buildings.values():
		if view.building.in_quarter:
			view.visible = not hidden.has(view.building.id)


func _show_preview() -> void:
	_show_road_plan()
	_lots.show_brush()
	if _plans.is_away != _build.is_moving():
		_plans.is_away = _build.is_moving()
		_plans.refresh()
	var shift := _build.planned_shift()
	if _build.tool != _last_tool or shift != _last_shift:
		_last_tool = _build.tool
		_last_shift = shift
		_show_lots()
	var marks := _build.marks()
	var over := marks.filter(func(mark: Dictionary) -> bool: return mark.has("on_trees"))
	_canopy.show_marks(over)
	_preview.show_marks(marks if over.is_empty() else marks.filter(func(mark: Dictionary) -> bool: return not mark.has("on_trees")))
	_ground.show_grid(_build.tool != BuildController.Tool.NONE)
	_show_doomed()
	_hide_moving()
	var planned := _build.planned_building()
	var is_decor := _build.tool == BuildController.Tool.DECOR
	var kind := [planned.type, planned.variant, planned.tier, planned.size, planned.extent, [planned.spot, planned.heading] if planned.type == BuildingTypes.RAMPART else []] if planned else [_build.building_type] if is_decor else []
	if kind != _ghost_kind:
		_ghost_kind = kind
		if _ghost:
			_ghost.queue_free()
			_ghost = null
		if is_decor:
			_ghost = _decor_ghost(_build.building_type)
			add_child(_ghost)
		if planned:
			_ghost = HomesteadModel.create(planned, true) if planned.type in BuildingTypes.PLOTS else BuildingModels.create(planned)
			for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
				if planned.type not in BuildingTypes.PLOTS:
					mesh.material_overlay = _ghost_overlay
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(_ghost)
	if planned:
		_ghost_overlay.albedo_color = GHOST_OK if _build.can_place() else GHOST_BAD
		_ghost.position = Grid3D.to_world(planned.middle())
		_ghost.rotation.y = planned.yaw()
		if planned.type in BuildingTypes.PLOTS:
			# ของจริงแบบจาง เหมือนตอนลากทาง แดงเมื่อวางไม่ได้
			_ghost.visible = not _build.is_on_last() and _sim.world.in_bounds(_build.hovered())
			HomesteadModel.settle(_ghost, _ghost.position)
			for mesh: GeometryInstance3D in _ghost.get_children():
				mesh.material_overlay = null if _build.can_place() else _ghost_overlay
	elif is_decor:
		_ghost_overlay.albedo_color = GHOST_OK if _build.can_place() else GHOST_BAD
		_ghost.transform = PropsView.decor_place(_build.building_type, _build.decor_spot(), _build.decor_yaw())
		_ghost.visible = _sim.world.in_bounds(_build.hovered())


## ย้อมแดงบ้านและบ่อน้ำที่จะหายไปถ้าปล่อยเมาส์ตอนนี้
func _show_doomed() -> void:
	var now: Array[int] = []
	now.assign(_build.doomed_plots().map(func(plot: Building) -> int: return plot.id))
	for id in _doomed:
		if id not in now and _buildings.has(id):
			_buildings[id].tint(null)
	for id in now:
		if _buildings.has(id):
			_buildings[id].tint(_doom_overlay)
	_doomed = now


## ทางที่ลากอยู่และทางที่รอคนมาตัดต้นไม้ เห็นเป็นทางจริงแบบจาง
func _show_road_plan() -> void:
	var plan := _sim.town.waiting_roads().duplicate()
	plan.merge(_build.planned_road(), true)
	if plan == _road_plan and (plan.is_empty() or _road_plan_age == _sim.town.version):
		return
	_road_plan = plan
	_road_plan_age = _sim.town.version
	_ground.show_plan(plan)
	_road_ghost.show_plan(plan, GroundView.planned_shape(_sim.town, plan))
	var covered: Dictionary[Vector2i, bool] = {}
	for cell in plan:
		if Streets.look_of(plan[cell] as Streets.Way) != Streets.Way.BOARDS and _sim.town.has_road(cell) and Streets.look_of(_sim.town.way_of(cell)) == Streets.Way.BOARDS:
			covered[cell] = true
	_bridges.cover(covered)


## เกวียนที่พาคนอพยพมาถึงที่นี่ จอดข้างค่ายจนกว่าจะสร้างอะไรทับ
func _show_wagon() -> void:
	if not _sim.exodus.has_wagon():
		if _wagon:
			_wagon.hide()
		return
	if _wagon == null:
		_wagon = MeshInstance3D.new()
		_wagon.mesh = BuildingModels.single(&"p_evac_wagon")
		_wagon.material_override = BuildingModels.thing_material()
		_wagon.rotation.y = 0.6
		add_child(_wagon)
	_wagon.position = Grid3D.stand(Vector2(_sim.exodus.wagon))
	_wagon.show()
