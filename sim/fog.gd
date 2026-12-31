class_name FogOfWar
extends RefCounted
## หมอกเมฆหนาปกคลุมแผนที่ที่ยังไม่สำรวจ และระบบจ้างคณะสำรวจตามนิสัย-ความรู้สึก
## แผนที่ฝั่งผู้เล่นจะยังไม่เปิดระหว่างคณะเดินทาง ต้องรอคณะรอดกลับมาถึงหมู่บ้านก่อนจึงจะเปิดเส้นทาง
## แยกการรับรู้เป็น 2 ระดับ: เห็นด้วยตา (บันทึกจริง) และได้ยินเสียงไกลกว่า (ปักหมุดเดา '?')

signal changed
signal mission_started(mission: Dictionary)
signal mission_returned(report: Dictionary)
## ไม่มีใครออกเดินทางได้ คืนมัดจำแล้ว
signal mission_cancelled(mission: Dictionary)
## เลยกำหนดกลับแล้วยังเงียบ แผนที่ที่ไปเห็นมายังอยู่กับพวกเขา
signal contact_lost(mission: Dictionary)
## ชุดกู้ภัยเจอคณะที่หาย names คือคนที่ช่วยได้
signal rescued(names: Array, mission: Dictionary)
## ไม่มีใครไปช่วยทัน home คือชื่อคนที่ซมซานกลับมาเอง dead คือคนที่ไม่ได้กลับ
signal given_up(home: Array, dead: Array, mission: Dictionary)

## คนที่ไปทำงานนอกหมู่บ้านกลับมาเล่าว่าเห็นที่ใหม่ เรียกวันละครั้ง
signal paths_told(cells: int)

enum State { UNSEEN, HEARD, EXPLORED }

const START_RADIUS := 11
const SIGHT_RADIUS := 4
const HEARING_RADIUS := 9
const MAX_SCOUTS := 4
const BASE_ASK := 6
const DEFAULT_BOUNTY := 10
## เวลาเดินทางไป-กลับต่อช่อง (วินาทีเกม) เพื่อให้รอลุ้นได้สนุกในรอบการเล่นจริง
const SECONDS_PER_CELL := 1.4
const CHECK_TICKS := 5
## โอกาสเกิดเหตุกลางทางของคนธรรมดาคนเดียว ยิ่งไกลยิ่งมาก ไปหลายคนหรือคนกล้าไปด้วยเสี่ยงน้อยลง
const BASE_RISK := 0.20
const RISK_PER_STEP := 0.010
const PACK_RISK := 0.25
const WINTER_RISK := 0.10
const RISK_LIMITS := Vector2(0.04, 0.65)
## ชุดกู้ภัยเดินตามรอยเดิม เสี่ยงน้อยกว่า
const TRAIL_RISK := 0.5
## เหตุกลางทางที่ถึงขั้นขาดการติดต่อ ที่เหลือแค่มีคนเจ็บและกลับช้า
const LOST_SHARE := 0.4
const HURT_HEALTH := 0.45
const HURT_SLOW := 1.4
## เสบียงของคณะที่หายพอเท่านี้วัน และโอกาสที่แต่ละคนซมซานกลับมาเองเมื่อเสบียงหมด
const SUPPLIES_DAYS := 3
const CRAWL_HOME := 0.5
## หมุดของสิ่งที่เคลื่อนที่ได้เชื่อไม่ค่อยได้หลังเท่านี้วัน และลบทิ้งหลังเท่านี้วัน
const STALE_DAYS := 2
const FORGET_DAYS := 7
## เดินออกจากเมืองนานเกินนี้ (วินาที) ให้ถือว่าออกเดินทางแล้ว
const LEAVE_TIME := 30.0
## อาคารและถนนที่สร้างใหม่เปิดหมอกรอบตัวเท่านี้ช่อง
const BUILDING_REVEAL := 5
const ROAD_REVEAL := 3
## ชาวบ้านเดินผ่านหมอกแล้วกลับมาถึง เปิดรอบทางเท่านี้ ไกลจากกลางเมืองเกินนี้ต้องใช้คณะสำรวจ
const WALK_REVEAL := 3
const WALK_REACH := 22.0
## รวมเปิดเป็นรอบๆ เพราะเมฆวาดใหม่ทั้งผืน (tick)
const WALK_TICKS := 60
## เปิดใหม่ทั้งวันน้อยกว่านี้ไม่ต้องบอก
const WORTH_TELLING := 40

const DIRS: Array[Dictionary] = [
	{"id": &"N", "name": "ทิศเหนือ", "vec": Vector2(0, -1)},
	{"id": &"NE", "name": "ตะวันออกเฉียงเหนือ", "vec": Vector2(0.707, -0.707)},
	{"id": &"E", "name": "ทิศตะวันออก", "vec": Vector2(1, 0)},
	{"id": &"SE", "name": "ตะวันออกเฉียงใต้", "vec": Vector2(0.707, 0.707)},
	{"id": &"S", "name": "ทิศใต้", "vec": Vector2(0, 1)},
	{"id": &"SW", "name": "ตะวันตกเฉียงใต้", "vec": Vector2(-0.707, 0.707)},
	{"id": &"W", "name": "ทิศตะวันตก", "vec": Vector2(-1, 0)},
	{"id": &"NW", "name": "ตะวันตกเฉียงเหนือ", "vec": Vector2(-0.707, -0.707)},
]

## ปิดไว้ใน Simulation.new() เพื่อให้ชุดทดสอบเดิมนิ่ง เปิดอัตโนมัติใน Main ตอนเล่นจริง
var enabled := false
## การสำรวจมีอันตรายจริง เปิดใน Main
var is_risky := false
## หมอกเปิดตามทางที่ชาวบ้านเดินไปแล้วกลับมาได้ เปิดใน Main
var opens_by_walking := false
## สถานะแต่ละช่องตามขนาดแผนที่ (0=UNSEEN, 1=HEARD, 2=EXPLORED)
var _grid := PackedByteArray()
var _size := Vector2i.ZERO
## หมุดที่เห็นจริงเมื่อคณะกลับมาแล้ว: Array[{cell, kind, label, day}]
var sightings: Array[Dictionary] = []
## หมุดคาดเดาจากเสียงที่ได้ยิน (?): Array[{cell, guess, label, day}]
var rumors: Array[Dictionary] = []
## คณะสำรวจที่กำลังเดินทางอยู่ในหมอก (ยังไม่เปิดแผนที่จนกว่าจะกลับถึงบ้าน)
var missions: Array[Dictionary] = []
## รายงานล่าสุดจากคณะที่เพิ่งกลับมา
var last_report: Dictionary = {}

var _next_id := 1
## หมายเลขคน -> ช่องในหมอกที่เดินผ่านแต่ยังไม่ได้กลับมาเล่า
var _walked: Dictionary[int, Dictionary] = {}
var _told: Dictionary[Vector2i, bool] = {}
var _opened_today := 0
## อาคารและช่องถนนที่เปิดหมอกให้แล้ว
var _known_buildings: Dictionary[int, bool] = {}
var _known_roads: Dictionary[Vector2i, bool] = {}
var _sim: Simulation
var _rng := RandomNumberGenerator.new()


func _init(sim: Simulation, map_seed := 1) -> void:
	_sim = sim
	_size = sim.world.size
	_rng.seed = hash([map_seed, 0x5F06])
	_grid.resize(_size.x * _size.y)
	_grid.fill(State.UNSEEN)
	reset_starting_area()


## เปิดเฉพาะพื้นที่ตั้งรากฐานรอบศาลากลางและอาคาร/ถนนที่มีอยู่แล้ว
func reset_starting_area() -> void:
	_grid.fill(State.UNSEEN)
	var center := _home_cell()
	_reveal_circle(center, START_RADIUS)
	_known_buildings.clear()
	_known_roads.clear()
	_reveal_town()


## เมืองโตไปถึงไหน หมอกเปิดตามไปถึงนั่น เรียกเมื่อเมืองเปลี่ยน
func follow_town() -> void:
	if enabled and _reveal_town():
		changed.emit()


## เปิดรอบอาคารและถนนที่ยังไม่เคยนับ คืน true ถ้ามีช่องใหม่เปิด
func _reveal_town() -> bool:
	var opened := 0
	for b: Building in _sim.town.buildings.values():
		if not _known_buildings.has(b.id):
			_known_buildings[b.id] = true
			opened += _reveal_circle(Vector2i(b.middle().round()), BUILDING_REVEAL)
	for cell in _sim.town.road_cells():
		if not _known_roads.has(cell):
			_known_roads[cell] = true
			opened += _reveal_circle(cell, ROAD_REVEAL)
	return opened > 0


func set_enabled(on: bool) -> void:
	if enabled == on:
		return
	enabled = on
	if on:
		_reveal_town()
	changed.emit()


func state_at(cell: Vector2i) -> int:
	if not enabled:
		return State.EXPLORED
	if cell.x < 0 or cell.y < 0 or cell.x >= _size.x or cell.y >= _size.y:
		return State.UNSEEN
	return _grid[cell.y * _size.x + cell.x]


func is_explored(cell: Vector2i) -> bool:
	return state_at(cell) == State.EXPLORED


func is_hidden(cell: Vector2i) -> bool:
	return not is_explored(cell)


func is_unseen(cell: Vector2i) -> bool:
	return state_at(cell) == State.UNSEEN


## สัดส่วนพื้นที่ที่เปิดแล้วทั้งแผนที่ (0.0..1.0)
func total_explored_ratio() -> float:
	if _grid.is_empty():
		return 1.0
	var count := 0
	for v in _grid:
		if v == State.EXPLORED:
			count += 1
	return float(count) / float(_grid.size())


## สัดส่วนที่สำรวจแล้วในทิศที่เลือก (0.0..1.0)
func explored_ratio(dir_idx: int) -> float:
	if dir_idx < 0 or dir_idx >= DIRS.size():
		return 1.0
	var dir_vec: Vector2 = DIRS[dir_idx].vec
	var center := Vector2(_home_cell())
	var total := 0
	var seen := 0
	for y in range(2, _size.y - 2, 2):
		for x in range(2, _size.x - 2, 2):
			var d := Vector2(x, y) - center
			var dist := d.length()
			if dist < START_RADIUS - 1:
				continue
			if d.normalized().dot(dir_vec) >= 0.68:
				total += 1
				if _grid[y * _size.x + x] == State.EXPLORED:
					seen += 1
	return 1.0 if total == 0 else float(seen) / float(total)


## รายชื่อชาวบ้านที่เปิดรับสมัครออกสำรวจ พร้อมเหตุผลและค่าจ้างที่เรียกตามนิสัย-ความรู้สึก-เพื่อนสนิท
func candidates(bounty: int, chosen_ids: Array[int] = []) -> Array[Dictionary]:
	var busy := _busy_scout_ids()
	var chosen_people: Array[Villager] = []
	for cid in chosen_ids:
		var found := _find_villager(cid)
		if found:
			chosen_people.append(found)
	var out: Array[Dictionary] = []
	for v in _sim.villagers:
		var is_busy := busy.has(v.id)
		if v.health < 0.7 or not (is_busy or Expeditions.can_go(v)):
			continue
		var is_hero := Heroes.is_hero(v)
		var ask := BASE_ASK
		var score := 50.0 + (v.mood - 0.5) * 30.0
		var quote := "ถ้าค่าจ้างพอคุ้ม ก็พร้อมลองออกไปดูทางให้"
		var has_friend := false
		for mate in chosen_people:
			if mate.id != v.id and _sim.bonds.between(v, mate) >= 0.25:
				has_friend = true
				break
		if is_hero:
			score += 35.0
			ask = maxi(BASE_ASK - 1, 4)
			quote = "ในฐานะฮีโร่ ข้าจะนำทางฝ่าหมอกให้เอง!"
		elif Traits.Kind.BRAVE in v.traits:
			score += 30.0
			ask = maxi(BASE_ASK - 2, 4)
			quote = "กล้าหาญ: ข้างนอกน่าตื่นเต้นดี ขอลุยเปิดทางให้หมู่บ้านเอง!"
		elif Traits.Kind.TIMID in v.traits:
			score -= 48.0
			ask += 10
			quote = "ขี้กลัว: ในหมอกนั่นอาจมีหมาป่าหรือตัวประหลาด... ต้องได้ถึง %d เหรียญถึงจะกล้าไป" % ask
		elif Traits.Kind.GREEDY in v.traits:
			ask += 6
			score += 10.0
			quote = "โลภ: งานเสี่ยงชีวิตนะ ถ้าจ่ายถึง %d เหรียญเดี๋ยวไปให้!" % ask
		elif Traits.Kind.KIND in v.traits:
			score += 16.0
			quote = "ใจดี: เผื่อเจอแหล่งอาหารหรือที่ปลอดภัยให้ทุกคนในหมู่บ้าน"
		if has_friend:
			score += 28.0
			ask = maxi(ask - 2, 3)
			if Traits.Kind.TIMID in v.traits:
				quote = "จริงๆ ก็กลัวนะ... แต่เพื่อนสนิทไปด้วยเลยยอมตามไป!"
			else:
				quote = "เพื่อนสนิทลงชื่อไปด้วย แบบนี้ลุยไหนลุยกัน!"
		if v.mood < 0.32:
			score -= 25.0
			quote = "ช่วงนี้เหนื่อยและไม่สบายใจ ต้องจ่ายหนักหน่อยถึงจะไป"
		var willing := (not is_busy) and (bounty >= ask and score + float(bounty - ask) * 3.0 >= 40.0)
		if is_busy:
			quote = "กำลังออกสำรวจอยู่ในหมอก"
		var trait_names := PackedStringArray()
		for t in v.traits:
			trait_names.append(Traits.NAMES[t])
		out.append({
			"id": v.id,
			"name": v.name,
			"willing": willing,
			"ask_coins": ask,
			# จ่ายเท่านี้จึงจะไปจริง
			"least": ask + maxi(ceili((40.0 - score) / 3.0), 0),
			"busy": is_busy,
			"is_hero": is_hero,
			"traits_text": ", ".join(trait_names),
			"quote": quote,
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.willing != b.willing:
			return a.willing
		if a.is_hero != b.is_hero:
			return a.is_hero
		return int(a.ask_coins) < int(b.ask_coins))
	return out


## ส่งคณะสำรวจออกไปตามทิศที่เลือก: หักมัดจำ 30% ทันที แผนที่จะยังไม่เปิดจนกว่าคณะจะเดินกลับมาถึงเมือง!
func dispatch(dir_idx: int, member_ids: Array[int], bounty: int) -> Dictionary:
	if dir_idx < 0 or dir_idx >= DIRS.size() or member_ids.is_empty() or member_ids.size() > MAX_SCOUTS:
		return {"ok": false, "reason": "เลือกคนสำรวจ 1 ถึง %d คน" % MAX_SCOUTS}
	var busy := _busy_scout_ids()
	var names: Array[String] = []
	var valid_ids: Array[int] = []
	var has_timid := false
	var courage := 0.0
	for vid in member_ids:
		var v := _find_villager(vid)
		if v == null or busy.has(vid) or vid in valid_ids or not Expeditions.can_go(v):
			return {"ok": false, "reason": "มีคนที่กำลังติดภารกิจอื่นอยู่"}
		valid_ids.append(vid)
		names.append(v.name)
		if Traits.Kind.TIMID in v.traits:
			has_timid = true
		courage += 1.5 if Heroes.is_hero(v) else (1.3 if Traits.Kind.BRAVE in v.traits else (0.7 if Traits.Kind.TIMID in v.traits else 1.0))
	if _sim.villagers.size() - valid_ids.size() < Expeditions.KEEP_HOME:
		return {"ok": false, "reason": "ต้องเหลือคนอยู่เมืองอย่างน้อย %d คน" % Expeditions.KEEP_HOME}
	var total_bounty := maxi(bounty, 1) * valid_ids.size()
	var deposit := maxi(1, ceili(float(total_bounty) * 0.30))
	if _sim.trade.coins < deposit:
		return {"ok": false, "reason": "เหรียญไม่พอจ่ายค่ามัดจำ (%d เหรียญ)" % deposit}
	_sim.trade.earn(-deposit)
	var route := _plan_route(dir_idx)
	var duration := maxf(18.0, float(route.size()) * SECONDS_PER_CELL * 2.0)
	var mission := {
		"id": _next_id,
		"dir_idx": dir_idx,
		"dir_name": DIRS[dir_idx].name,
		"member_ids": valid_ids,
		"member_names": names,
		"bounty_each": maxi(bounty, 1),
		"deposit_paid": deposit,
		# ออกจากเมืองจริง: waiting ยังเดินไปทางออก people ไม่อยู่ในเมืองแล้ว
		"waiting": valid_ids.duplicate(),
		"people": [] as Array[Villager],
		"exit": _exit_along(route),
		"leaving": 0.0,
		"route": route,
		"step_index": 0,
		"elapsed": 0.0,
		"duration": duration,
		"returning": false,
		"has_timid": has_timid,
		"courage": courage,
		"departed_day": _sim.day(),
		# สมุดบันทึกที่ติดตัวคณะสำรวจไป (ยังไม่รวมเข้าแผนที่เมืองจนกว่าจะกลับถึงบ้าน!)
		"journal_seen": {},
		"journal_sightings": [],
		"journal_rumors": [],
		"risk": risk_of(route, valid_ids),
		"lost": false,
		"told": false,
		"lost_tick": 0,
		"rescues": 0,
	}
	_next_id += 1
	missions.append(mission)
	for vid in valid_ids:
		_send_off(_find_villager(vid), mission.exit)
	mission_started.emit(mission)
	changed.emit()
	return {"ok": true, "mission": mission}


## เปิดหลายจุดพร้อมกัน ค่าคือรัศมี คืนจำนวนช่องที่เปิดใหม่
func open_at(places: Dictionary[Vector2i, int]) -> int:
	var opened := 0
	for cell in places:
		opened += _reveal_circle(cell, places[cell])
	if opened > 0 and enabled:
		changed.emit()
	return opened


func _watch_walkers(now: int) -> void:
	var home := Vector2(_home_cell())
	for who in _sim.villagers:
		if who.indoors:
			continue
		var cell := who.cell()
		if is_hidden(cell):
			if home.distance_to(cell) <= WALK_REACH:
				_walked.get_or_add(who.id, {})[cell] = true
		elif _walked.has(who.id):
			_told.merge(_walked[who.id])
			_walked.erase(who.id)
	if now % WALK_TICKS == 0 and not _told.is_empty():
		var places: Dictionary[Vector2i, int] = {}
		for cell in _told:
			places[cell] = WALK_REVEAL
		_told.clear()
		_opened_today += open_at(places)


func tick(now: int, delta: float) -> void:
	if enabled and opens_by_walking and now % CHECK_TICKS == 0:
		_watch_walkers(now)
	if not enabled or missions.is_empty():
		return
	var step_dt := delta
	var finished: Array[int] = []
	for i in missions.size():
		var m: Dictionary = missions[i]
		if not m.waiting.is_empty():
			_leave_town(m, delta)
			continue
		if bool(m.get("is_over", false)):
			finished.append(i)
			continue
		if bool(m.get("lost", false)):
			if _wait_for_help(m, now, delta):
				finished.append(i)
			continue
		if m.people.is_empty():
			finished.append(i)
			continue
		m.elapsed = float(m.elapsed) + step_dt
		var half := float(m.duration) * 0.5
		var route: Array = m.route
		if not route.is_empty():
			var frac := clampf(float(m.elapsed) / half, 0.0, 1.0) if not bool(m.returning) else clampf(1.0 - (float(m.elapsed) - half) / half, 0.0, 1.0)
			var target_step := clampi(int(round(frac * float(route.size() - 1))), 0, route.size() - 1)
			if now % CHECK_TICKS == 0:
				_record_field_journal(m, route[target_step] as Vector2i)
			m.step_index = target_step
		if not bool(m.returning) and float(m.elapsed) >= half:
			m.returning = true
			_meet_fate(m, now)
			changed.emit()
		if float(m.elapsed) >= float(m.duration):
			finished.append(i)
	for j in range(finished.size() - 1, -1, -1):
		var m: Dictionary = missions.pop_at(finished[j])
		if m.get("is_over", false):
			changed.emit()
		elif m.people.is_empty():
			_sim.trade.earn(int(m.deposit_paid))
			mission_cancelled.emit(m)
			changed.emit()
		else:
			_complete_mission(m)


## คนที่กำลังสำรวจอยู่นอกเมือง
func away() -> Array[Villager]:
	var found: Array[Villager] = []
	for m: Dictionary in missions:
		found.append_array(m.people)
	return found


## ช่องไกลสุดบนเส้นทางที่ยังเดินถึงได้และยังไม่เข้าหมอก
func _exit_along(route: Array[Vector2i]) -> Vector2i:
	var middle := _sim.pathfinder.in_town(_home_cell())
	var gate := middle
	for cell in route:
		if _grid[cell.y * _size.x + cell.x] != State.EXPLORED:
			break
		if _sim.pathfinder.is_walkable(cell) and _sim.pathfinder.is_reachable(middle, cell):
			gate = cell
	return gate


func _send_off(who: Villager, gate: Vector2i) -> void:
	who.drop_task()
	if who.carried > 0:
		_sim.town.stock.deliver(who.carried_kind, who.carried)
		who.carried = 0
	who.partner = 0
	who.target = 0
	who.task = Villager.Task.SET_OUT
	who.walk_to(gate, _sim.pathfinder)


## รอทุกคนเดินออกจากเมือง คนที่บาดเจ็บหรือมีเหตุกลางทางไม่ได้ไป
func _leave_town(mission: Dictionary, delta: float) -> void:
	mission.leaving = float(mission.leaving) + delta
	var is_late := float(mission.leaving) >= LEAVE_TIME
	for vid: int in mission.waiting.duplicate():
		var who := _find_villager(vid)
		if who == null or who.task != Villager.Task.SET_OUT and not Expeditions.can_go(who):
			mission.waiting.erase(vid)
			mission.member_ids.erase(vid)
		elif who.task != Villager.Task.SET_OUT:
			_send_off(who, mission.exit)
		elif is_late or not who.is_walking() and (who.cell() == mission.exit or not who.walk_to(mission.exit, _sim.pathfinder)):
			mission.waiting.erase(vid)
			mission.people.append(who)
			_sim.villagers.erase(who)
			_sim.villager_set_out.emit(who)
	if mission.waiting.is_empty():
		mission.member_names = mission.people.map(func(who: Villager) -> String: return who.name)
		changed.emit()


## กลับเข้าเมืองที่ทางออกเดิม อยู่ลำดับเดิมในรายชื่อ
func _come_home(mission: Dictionary) -> void:
	var gate: Vector2i = mission.exit
	var middle := _sim.pathfinder.in_town(_home_cell())
	if not _sim.pathfinder.is_reachable(middle, gate):
		gate = middle
	for who: Villager in mission.people:
		who.task = Villager.Task.NONE
		who.position = Vector2(gate)
		who.previous_position = who.position
		who.path.clear()
		who.rest_time = 0.0
		var at := 0
		while at < _sim.villagers.size() and _sim.villagers[at].id < who.id:
			at += 1
		_sim.villagers.insert(at, who)
		_sim.villager_returned.emit(who)


## บันทึกลงสมุดสนามของคณะระหว่างเดินทาง: แยก "เห็นด้วยตา" (SIGHT_RADIUS) vs "ได้ยินแล้วเดา" (HEARING_RADIUS)
## สำคัญ: ยังไม่แก้ _grid ของเมืองจนกว่าคณะจะเดินกลับถึงหมู่บ้าน!
func _record_field_journal(mission: Dictionary, at: Vector2i) -> void:
	var seen_map: Dictionary = mission.journal_seen
	for dy in range(-SIGHT_RADIUS, SIGHT_RADIUS + 1):
		for dx in range(-SIGHT_RADIUS, SIGHT_RADIUS + 1):
			if dx * dx + dy * dy <= SIGHT_RADIUS * SIGHT_RADIUS:
				var c := at + Vector2i(dx, dy)
				if c.x >= 0 and c.y >= 0 and c.x < _size.x and c.y < _size.y:
					seen_map[_cell_key(c)] = c
	# 1) ตรวจสิ่งที่ "มองเห็นด้วยตา" ในระยะ SIGHT_RADIUS
	_scan_pois(mission, at, SIGHT_RADIUS, true)
	# 2) ตรวจสิ่งที่ "ได้ยินเสียง" ในวงนอก SIGHT_RADIUS < d <= HEARING_RADIUS (ได้แค่เดา!)
	_scan_pois(mission, at, HEARING_RADIUS, false)


func _scan_pois(mission: Dictionary, at: Vector2i, radius: int, is_sight: bool) -> void:
	var w := _sim.world
	var sightings_list: Array = mission.journal_sightings
	var rumors_list: Array = mission.journal_rumors
	var has_nearby := func(list: Array, pos: Vector2i, min_gap: float) -> bool:
		for entry: Dictionary in list:
			var ec: Vector2i = entry.cell
			if Vector2(ec).distance_to(Vector2(pos)) < min_gap:
				return true
		return false
	# ฝูงมอนสเตอร์นอกเมือง
	for pack: Pack in _sim.packs.packs:
		var pcell := Vector2i(pack.spot)
		var dist := Vector2(pcell).distance_to(Vector2(at))
		if is_sight and dist <= float(radius):
			if not has_nearby.call(sightings_list, pcell, 4.0):
				var fname: String = Foe.NAMES[pack.kind] if pack.kind < Foe.NAMES.size() else "ผู้บุกรุก"
				sightings_list.append({"cell": pcell, "kind": &"pack", "label": "พบฝูง%s %d ตัว" % [fname, pack.count], "day": _sim.day(), "pack": pack.id})
		elif not is_sight and dist > float(SIGHT_RADIUS) and dist <= float(radius):
			if not has_nearby.call(rumors_list, pcell, 5.0) and not has_nearby.call(sightings_list, pcell, 4.0):
				var guess := "ได้ยินเสียงหอนและฝีเท้า — คาดว่าเป็นฝูงหมาป่าหรือโจร?"
				if bool(mission.has_timid):
					guess = "ได้ยินเสียงคำรามน่ากลัวในหมอก — อาจเป็นฝูงอสูรร้าย?"
				rumors_list.append({"cell": pcell, "guess": &"danger", "label": guess, "day": _sim.day()})
	# ซากโบราณ น้ำตก และแหล่งหิน/ป่า
	for ruin in _sim.town.ruins():
		var dist := Vector2(ruin).distance_to(Vector2(at))
		if is_sight and dist <= float(radius):
			if not has_nearby.call(sightings_list, ruin, 4.0):
				sightings_list.append({"cell": ruin, "kind": &"ruin", "label": "พบซากโบราณเก่าแก่", "day": _sim.day()})
		elif not is_sight and dist > float(SIGHT_RADIUS) and dist <= float(radius):
			if not has_nearby.call(rumors_list, ruin, 5.0) and not has_nearby.call(sightings_list, ruin, 4.0):
				rumors_list.append({"cell": ruin, "guess": &"ruin", "label": "ได้ยินเสียงลมหวีดลอดแนวหิน — น่าจะมีซากโบราณ?", "day": _sim.day()})
	# ตรวจภูมิประเทศเด่น (น้ำตก/แม่น้ำ แหล่งหิน ป่าใหญ่)
	var rock_count := 0
	var rock_spot := at
	var fall_spot := Vector2i(-1, -1)
	var water_spot := Vector2i(-1, -1)
	var step := 1 if is_sight else 2
	for dy in range(-radius, radius + 1, step):
		for dx in range(-radius, radius + 1, step):
			var d2 := dx * dx + dy * dy
			if d2 > radius * radius:
				continue
			if not is_sight and d2 <= SIGHT_RADIUS * SIGHT_RADIUS:
				continue
			var c := at + Vector2i(dx, dy)
			if not w.in_bounds(c):
				continue
			if w.is_fall(c) and fall_spot.x < 0:
				fall_spot = c
			elif w.terrain_at(c) == WorldMap.Terrain.WATER and water_spot.x < 0:
				water_spot = c
			elif w.terrain_at(c) == WorldMap.Terrain.ROCK:
				rock_count += 1
				rock_spot = c
	if is_sight:
		if fall_spot.x >= 0 and not has_nearby.call(sightings_list, fall_spot, 7.0):
			sightings_list.append({"cell": fall_spot, "kind": &"water", "label": "พบน้ำตกและลำธารใส", "day": _sim.day()})
		elif water_spot.x >= 0 and not has_nearby.call(sightings_list, water_spot, 9.0):
			sightings_list.append({"cell": water_spot, "kind": &"water", "label": "พบแหล่งน้ำธรรมชาติ", "day": _sim.day()})
		if rock_count >= 4 and not has_nearby.call(sightings_list, rock_spot, 8.0):
			sightings_list.append({"cell": rock_spot, "kind": &"rock", "label": "พบแนวโขดหินขนาดใหญ่", "day": _sim.day()})
	else:
		if fall_spot.x >= 0 and not has_nearby.call(rumors_list, fall_spot, 8.0) and not has_nearby.call(sightings_list, fall_spot, 6.0):
			rumors_list.append({"cell": fall_spot, "guess": &"water", "label": "ได้ยินเสียงน้ำตกดังแว่วๆ — น่าจะมีแหล่งน้ำใหญ่?", "day": _sim.day()})
		elif rock_count >= 4 and not has_nearby.call(rumors_list, rock_spot, 8.0) and not has_nearby.call(sightings_list, rock_spot, 6.0):
			rumors_list.append({"cell": rock_spot, "guess": &"rock", "label": "ได้ยินเสียงก้อนหินร่วง — อาจเป็นผาหินหรือเหมือง?", "day": _sim.day()})


## คณะสำรวจเดินกลับถึงหมู่บ้านแล้ว: เปิดหมอกตามสมุดบันทึก + ปักหมุดเห็นจริงและหมุดเดา '?' + จ่ายค่าจ้างส่วนที่เหลือ!
func _complete_mission(mission: Dictionary) -> void:
	var newly_explored := 0
	var seen_map: Dictionary = mission.journal_seen
	for key in seen_map:
		var c: Vector2i = seen_map[key]
		var idx := c.y * _size.x + c.x
		if _grid[idx] != State.EXPLORED:
			_grid[idx] = State.EXPLORED
			newly_explored += 1
	if int(mission.get("rescues", 0)) != 0:
		_sightings_of_camp(mission)
	_come_home(mission)
	var added_sightings: Array[Dictionary] = []
	for s_item: Dictionary in mission.journal_sightings:
		var sc: Vector2i = s_item.cell
		# ฝูงศัตรูในหมอกรู้ได้จากรายงานนี้เท่านั้น
		if s_item.has("pack"):
			_sim.packs.report(int(s_item.pack), mission.people[0])
		if s_item.kind == &"pack":
			# ข่าวใหม่แทนข่าวเก่าของฝูงแถวนั้น
			sightings = sightings.filter(func(old: Dictionary) -> bool: return old.kind != &"pack" or Vector2(old.cell).distance_to(Vector2(sc)) >= HEARING_RADIUS)
		if not sightings.any(func(old: Dictionary) -> bool: return Vector2(old.cell).distance_to(Vector2(sc)) < 4.5 and old.kind == s_item.kind):
			sightings.append(s_item)
			added_sightings.append(s_item)
		# ลบหมุดเดาเก่าที่จุดเดียวกันเมื่อเห็นจริงแล้ว
		rumors = rumors.filter(func(r: Dictionary) -> bool: return Vector2(r.cell).distance_to(Vector2(sc)) >= 4.5)
	var added_rumors: Array[Dictionary] = []
	for r_item: Dictionary in mission.journal_rumors:
		var rc: Vector2i = r_item.cell
		if _grid[rc.y * _size.x + rc.x] == State.UNSEEN:
			_grid[rc.y * _size.x + rc.x] = State.HEARD
		if _grid[rc.y * _size.x + rc.x] != State.EXPLORED:
			if not rumors.any(func(old: Dictionary) -> bool: return Vector2(old.cell).distance_to(Vector2(rc)) < 5.5):
				rumors.append(r_item)
				added_rumors.append(r_item)
	# จ่ายค่าจ้างส่วนที่เหลือ (70%) เข้ากระเป๋าชาวบ้านที่กลับมา
	var ids: Array = mission.member_ids
	var rem_total := maxi(int(mission.bounty_each) * ids.size() - int(mission.deposit_paid), 0)
	var pay_actual := mini(rem_total, maxi(_sim.trade.coins, 0))
	if pay_actual > 0:
		_sim.trade.earn(-pay_actual)
	var share := int(floor(float(int(mission.deposit_paid) + pay_actual) / float(maxi(ids.size(), 1))))
	for vid in ids:
		var v := _find_villager(int(vid))
		if v:
			v.purse += share
			v.mood = minf(1.0, v.mood + 0.08)
	var report := {
		"dir_name": mission.dir_name,
		"members": mission.member_names,
		"cells_revealed": newly_explored,
		"sightings": added_sightings,
		"rumors": added_rumors,
		"paid_total": int(mission.deposit_paid) + pay_actual,
		"day": _sim.day(),
		"hurt": str(mission.get("hurt", "")),
		"found": mission.get("found", []),
	}
	last_report = report
	mission_returned.emit(report)
	changed.emit()


func _plan_route(dir_idx: int) -> Array[Vector2i]:
	var home := _home_cell()
	var dir_vec: Vector2 = DIRS[dir_idx].vec
	var perp := Vector2(-dir_vec.y, dir_vec.x)
	# หาขอบหมอกที่ใกล้ที่สุดในทิศนั้น แล้วเดินลึกเข้าไปอีก ~12 ช่อง
	var best_far := float(START_RADIUS) + 12.0
	for dist in range(START_RADIUS - 1, maxi(_size.x, _size.y) / 2, 2):
		var probe := Vector2i((Vector2(home) + dir_vec * float(dist)).round())
		if not _sim.world.in_bounds(probe):
			break
		if _grid[probe.y * _size.x + probe.x] != State.EXPLORED:
			best_far = minf(float(dist) + 12.0, float(maxi(_size.x, _size.y)) * 0.48)
			break
	var route: Array[Vector2i] = []
	var steps := maxi(8, int(round(best_far / 1.5)))
	var sway := _rng.randf_range(-2.2, 2.2)
	for i in steps + 1:
		var t := float(i) / float(steps)
		var curve := sin(t * PI) * sway
		var pt := Vector2(home) + dir_vec * (best_far * t) + perp * curve
		var c := Vector2i(
			clampi(int(round(pt.x)), 2, _size.x - 3),
			clampi(int(round(pt.y)), 2, _size.y - 3))
		if route.is_empty() or route[-1] != c:
			route.append(c)
	return route


## คืนจำนวนช่องที่เพิ่งเปิด
func _reveal_circle(center: Vector2i, radius: int) -> int:
	var opened := 0
	var r2 := radius * radius
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			if dx * dx + dy * dy <= r2:
				var c := center + Vector2i(dx, dy)
				if c.x >= 0 and c.y >= 0 and c.x < _size.x and c.y < _size.y:
					opened += int(_grid[c.y * _size.x + c.x] != State.EXPLORED)
					_grid[c.y * _size.x + c.x] = State.EXPLORED
	return opened


func _home_cell() -> Vector2i:
	for b: Building in _sim.town.buildings.values():
		if b.type == BuildingTypes.TOWN_HALL:
			return Vector2i(b.middle().round())
	return _sim.world.heart


func _busy_scout_ids() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for m: Dictionary in missions:
		for vid in m.member_ids:
			out[int(vid)] = true
	return out


func _find_villager(id: int) -> Villager:
	for v in _sim.villagers:
		if v.id == id:
			return v
	return null


## โอกาสเกิดเหตุกลางทาง 0 ถึง 1
func risk_of(route: Array[Vector2i], ids: Array[int], on_trail := false) -> float:
	if not is_risky or ids.is_empty():
		return 0.0
	var courage := 0.0
	for id in ids:
		var who := _find_villager(id)
		if who:
			courage += 2.2 if Heroes.is_hero(who) else 1.4 if Traits.Kind.BRAVE in who.traits else 0.7 if Traits.Kind.TIMID in who.traits else 1.0
	var risk := BASE_RISK + route.size() * RISK_PER_STEP + WINTER_RISK * int(_sim.season() == Seasons.Kind.WINTER)
	# ผู้เล่นเห็นตัวเลขนี้ จึงนับเฉพาะฝูงที่รู้แล้ว ไม่บอกใบ้สิ่งที่อยู่ในหมอก
	for pack: Pack in _sim.packs.packs:
		if pack.seen and route.any(func(cell: Vector2i) -> bool: return Vector2(cell).distance_to(pack.spot) < HEARING_RADIUS):
			risk += PACK_RISK
			break
	return clampf(risk / sqrt(maxf(courage, 0.5)) * (TRAIL_RISK if on_trail else 1.0), RISK_LIMITS.x, RISK_LIMITS.y)


func risk_towards(dir_idx: int, ids: Array[int]) -> float:
	var state := _rng.state
	var risk := risk_of(_plan_route(dir_idx), ids)
	_rng.state = state
	return risk


## ถึงจุดไกลสุดแล้ว ทอยว่าเกิดเหตุไหม
func _meet_fate(mission: Dictionary, now: int) -> void:
	if int(mission.get("rescues", 0)) != 0:
		_find_lost(mission)
	if not is_risky or _rng.randf() >= float(mission.get("risk", 0.0)):
		return
	var victim: Villager = mission.people[_rng.randi_range(0, mission.people.size() - 1)]
	victim.health = minf(victim.health, HURT_HEALTH)
	mission["hurt"] = victim.name
	# ชุดกู้ภัยที่เจอคนหายแล้วไม่หายซ้ำ อย่างแย่คือบาดเจ็บ
	if int(mission.get("rescues", 0)) == 0 and _rng.randf() < LOST_SHARE:
		mission.lost = true
		mission.lost_tick = now
	else:
		var half := float(mission.duration) * 0.5
		mission.duration = half + half * HURT_SLOW
		# ช่วงกลับคิดจากครึ่งทาง จึงเลื่อนเวลาที่ผ่านไปให้ตรงกัน
		mission.elapsed = float(mission.duration) * 0.5


## คณะที่หายรอคนมาช่วย คืน true เมื่อหมดหวังแล้ว
func _wait_for_help(mission: Dictionary, now: int, delta: float) -> bool:
	mission.elapsed = float(mission.elapsed) + delta
	if not bool(mission.told) and float(mission.elapsed) >= float(mission.duration) * 1.1:
		mission.told = true
		contact_lost.emit(mission)
		changed.emit()
	if missions.any(func(other: Dictionary) -> bool: return int(other.get("rescues", 0)) == int(mission.id)):
		return false
	if days_left(mission, now) > 0.0:
		return false
	var home: Array[Villager] = []
	var dead: Array[Villager] = []
	for who: Villager in mission.people:
		var odds := CRAWL_HOME + (0.25 if Heroes.is_hero(who) or Traits.Kind.BRAVE in who.traits else 0.0)
		(home if _rng.randf() < odds else dead).append(who)
	mission.people = home
	for who in home:
		who.health = minf(who.health, HURT_HEALTH)
	_come_home(mission)
	mission.people = [] as Array[Villager]
	mission["is_over"] = true
	for who in dead:
		_sim.bury_far(who)
	given_up.emit(home.map(func(who: Villager) -> String: return who.name), dead.map(func(who: Villager) -> String: return who.name), mission)
	return true


## เสบียงของคณะที่หายเหลืออีกกี่วัน
func days_left(mission: Dictionary, now := -1) -> float:
	var at := now if now >= 0 else _sim.ticks
	return SUPPLIES_DAYS - (at - int(mission.lost_tick)) * Simulation.STEP / Simulation.DAY_SECONDS


## คณะที่ขาดการติดต่อและเมืองรู้แล้ว
func lost_missions() -> Array[Dictionary]:
	return missions.filter(func(m: Dictionary) -> bool: return bool(m.get("lost", false)) and bool(m.told))


func is_being_rescued(mission: Dictionary) -> bool:
	return missions.any(func(other: Dictionary) -> bool: return int(other.get("rescues", 0)) == int(mission.id))


## ส่งชุดกู้ภัยเดินตามรอยคณะที่หาย
func send_rescue(mission_id: int, member_ids: Array[int], bounty: int) -> Dictionary:
	var gone: Dictionary = {}
	for m in missions:
		if int(m.id) == mission_id and bool(m.get("lost", false)):
			gone = m
	if gone.is_empty() or is_being_rescued(gone):
		return {"ok": false, "reason": "มีคนไปช่วยแล้ว" if gone else "ไม่มีคณะที่ต้องช่วย"}
	var result := dispatch(int(gone.dir_idx), member_ids, bounty)
	if not result.ok:
		return result
	var mission: Dictionary = result.mission
	mission.rescues = mission_id
	mission.route = (gone.route as Array[Vector2i]).duplicate()
	mission.duration = maxf(18.0, mission.route.size() * SECONDS_PER_CELL * 2.0)
	mission.risk = risk_of(mission.route, mission.member_ids, true)
	changed.emit()
	return result


## ชุดกู้ภัยถึงค่ายของคณะที่หาย รับคนและสมุดแผนที่กลับมาด้วยกัน
func _find_lost(mission: Dictionary) -> void:
	for i in missions.size():
		var gone: Dictionary = missions[i]
		if int(gone.id) != int(mission.rescues) or not bool(gone.lost):
			continue
		for who: Villager in gone.people:
			mission.people.append(who)
		mission["found"] = gone.people.map(func(who: Villager) -> String: return who.name)
		mission["found_bounty"] = int(gone.bounty_each)
		mission.journal_seen.merge(gone.journal_seen)
		mission.journal_sightings.append_array(gone.journal_sightings)
		mission.journal_rumors.append_array(gone.journal_rumors)
		mission["camp"] = gone.route[-1]
		gone.people = [] as Array[Villager]
		gone["is_over"] = true
		return


func _sightings_of_camp(mission: Dictionary) -> void:
	if not mission.has("camp"):
		return
	sightings.append({"cell": mission.camp, "kind": &"camp", "label": "ค่ายพักของคณะที่หลงทาง", "day": _sim.day()})
	# คนที่ช่วยกลับมาได้ค่าจ้างที่ค้างด้วย
	for who: Villager in mission.people:
		if who.name in mission.found:
			var owed := mini(int(mission.found_bounty), maxi(_sim.trade.coins, 0))
			_sim.trade.earn(-owed)
			who.purse += owed
			_sim.memories.record(who, Memories.Kind.RESCUED, mission.people[0].name)
	rescued.emit(mission.found, mission)


## สิ่งที่เดินได้เป็นข่าวเก่าเร็ว บอกว่าเห็นเมื่อไร
func age_text(sighting: Dictionary) -> String:
	var days := _sim.day() - int(sighting.day)
	var words := "วันนี้" if days <= 0 else "เมื่อวาน" if days == 1 else "เมื่อ %d วันก่อน" % days
	return "%s (%s%s)" % [sighting.label, words, " อาจย้ายไปแล้ว" if is_stale(sighting) else ""]


func is_stale(sighting: Dictionary) -> bool:
	return sighting.kind == &"pack" and _sim.day() - int(sighting.day) >= STALE_DAYS


func start_day() -> void:
	if _opened_today >= WORTH_TELLING:
		paths_told.emit(_opened_today)
	_opened_today = 0
	var before := sightings.size()
	sightings = sightings.filter(func(s: Dictionary) -> bool: return s.kind != &"pack" or _sim.day() - int(s.day) < FORGET_DAYS)
	if sightings.size() != before:
		changed.emit()


static func _cell_key(c: Vector2i) -> int:
	return c.y * 10000 + c.x


func to_data() -> Dictionary:
	return {
		"enabled": enabled, "is_risky": is_risky,
		"grid": Array(_grid),
		"sightings": sightings.map(func(s: Dictionary) -> Dictionary: return {"x": s.cell.x, "y": s.cell.y, "kind": String(s.kind), "label": s.label, "day": s.day}),
		"rumors": rumors.map(func(r: Dictionary) -> Dictionary: return {"x": r.cell.x, "y": r.cell.y, "guess": String(r.guess), "label": r.label, "day": r.day}),
		"missions": missions.map(_mission_data),
		"next_id": _next_id,
		"walked": _walked.duplicate(true), "opened_today": _opened_today,
		"rng_seed": _rng.seed,
		"rng_state": _rng.state,
	}


static func _mission_data(mission: Dictionary) -> Dictionary:
	var data := mission.duplicate(true)
	data.people = mission.people.map(func(who: Villager) -> Dictionary: return who.to_data())
	return data


## เมืองต้องโหลดเสร็จก่อน เพราะเปิดหมอกตามอาคารและถนนที่มี
func load_data(data: Dictionary) -> void:
	missions.clear()
	if data.is_empty():
		reset_starting_area()
		return
	for saved: Dictionary in data.get("missions", []):
		var mission := saved.duplicate(true)
		var people: Array[Villager] = []
		for person: Dictionary in saved.people:
			var who := Villager.new()
			who.load_data(person)
			people.append(who)
		mission.people = people
		missions.append(mission)
	enabled = bool(data.get("enabled", false))
	is_risky = bool(data.get("is_risky", false))
	var saved_grid: Array = data.get("grid", [])
	if saved_grid.size() == _grid.size():
		for i in saved_grid.size():
			_grid[i] = int(saved_grid[i])
	_known_buildings.clear()
	_known_roads.clear()
	if enabled:
		# ไฟล์จากรุ่นที่หมอกยังไม่เปิดตามเมือง
		_reveal_town()
	sightings.clear()
	for s: Dictionary in data.get("sightings", []):
		sightings.append({"cell": Vector2i(int(s.x), int(s.y)), "kind": StringName(s.kind), "label": str(s.label), "day": int(s.day)})
	rumors.clear()
	for r: Dictionary in data.get("rumors", []):
		rumors.append({"cell": Vector2i(int(r.x), int(r.y)), "guess": StringName(r.guess), "label": str(r.label), "day": int(r.day)})
	_next_id = int(data.get("next_id", 1))
	_walked.assign(data.get("walked", {}))
	_opened_today = data.get("opened_today", 0)
	if data.has("rng_seed"):
		_rng.seed = int(data.rng_seed)
		_rng.state = int(data.rng_state)
	changed.emit()
