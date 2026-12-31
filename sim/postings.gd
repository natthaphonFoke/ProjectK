class_name Postings
extends RefCounted
## ใบประกาศรับคน: เจ้าเมืองบอกแค่ไปไหน รับกี่คน จ่ายเท่าไร คนที่สนใจเดินมาลงชื่อที่กระดานเอง
## ครบแล้วออกเดินทางเอง ไม่ครบไปเช้าวันถัดไปด้วยคนเท่าที่มี เรื่องสู้รอจนได้เปรียบก่อน

signal changed
signal posted(posting: Dictionary)
signal signed(posting: Dictionary, who: Villager, why: String)
## ไม่มีใครมานานแล้ว pay คือค่าจ้างที่จะมีคนมา 0 คือไม่มีใครว่างเลย
signal quiet(posting: Dictionary, pay: int)
signal left(posting: Dictionary, people: Array[Villager])
## ออกเดินทางไม่ได้เพราะเหตุนี้ ยังติดประกาศไว้
signal held(posting: Dictionary, why: String)
signal removed(posting: Dictionary, why: String)
## ตีระฆังเรียกคนสู้ภัยในเมือง
signal rang(people: Array[Villager])

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { SCOUT, SEARCH, HUNT, LAIR, CARAVAN, RESCUE }

const TASKS: Array[Villager.Task] = [Villager.Task.SIGN_UP]
const CHECK_TICKS := 20
const SIGN_SECONDS := 3.0
## เรียกแล้วยังมาไม่ถึงกระดานนานเท่านี้ ฝากเพื่อนลงชื่อ (ชั่วโมงในเกม)
const PATIENCE_HOURS := 5.0
const QUIET_HOURS := 3.0
const SIGN_HOURS := Vector2(6.0, 20.0)
const LEAVE_HOURS := Vector2(6.5, 17.0)
const MORNING := 7.0
## ค่าจ้างต่ำสุดที่คนทั่วไปรับ ไล่ฝูง บุกถิ่นศัตรู ค้าขาย ไปช่วยคน และเพิ่มเมื่อเป็นยักษ์
const BASE: Dictionary[int, int] = {Kind.HUNT: 4, Kind.LAIR: 7, Kind.CARAVAN: 4, Kind.RESCUE: 5}
## ข้อเสนอของหัวหน้าไม่ต่ำกว่านี้ งานเสี่ยงให้เป็นรางวัลสมน้ำสมเนื้อ แม้บางคนยอมไปถูกกว่า
const FAIR: Dictionary[int, int] = {Kind.HUNT: 5, Kind.LAIR: 7, Kind.CARAVAN: 4}
const OGRE := 4
const DEPOSIT := 0.3
const MOST_PAY := 60
## สามระดับที่เลือกได้: ประหยัด พอดี จูงใจ
const LEVELS: Array[float] = [0.7, 1.0, 1.5]
const LEVEL_NAMES: Array[String] = ["ประหยัด", "พอดี", "จูงใจ"]
## สู้เมื่อได้เปรียบเท่านี้ หรือเจ้าเมืองสั่งไปเลย
const GOOD_ODDS := 1.3
## ข้อเสนอของหัวหน้าเผื่อไว้มากกว่านั้น เพราะคนที่มาจริงอาจไม่ใช่คนที่คิดไว้
const SAFE_ODDS := 1.7
## ค่าจ้างรวมของใบที่หัวหน้าแนะนำไม่เกินกี่ส่วนของเงินเมือง
const TREASURY_SHARE := 0.5
const FRIEND := 0.25
## ออกไปเกินส่วนนี้ของเมืองให้เตือน และต้องเหลือคนอยู่บ้านอย่างน้อยเท่านี้
const MANY_AWAY := 0.25
const AT_HOME := 0.4
## ฝูงจะบุกในไม่ถึงเท่านี้วัน เรียกคนด่วน
const HURRY := 0.45

var enabled := false
## {id, kind, target, want, pay, signed, opened, cargo, buy, is_told, is_ordered, held}
var open: Array[Dictionary] = []
var _next_id := 1
## หมายเลขคน -> {post, since} คนที่กำลังจะเดินมาลงชื่อ
var _called: Dictionary[int, Dictionary] = {}
## หมายเลขคณะ -> {pay, deposit} ค่าจ้างที่ค้างจ่ายตอนกลับ
var _owed: Dictionary[int, Dictionary] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.expeditions.returned.connect(_pay_off)


static func is_fight(kind: Kind) -> bool:
	return kind in [Kind.HUNT, Kind.LAIR]


func find(id: int) -> Dictionary:
	for posting in open:
		if posting.id == id:
			return posting
	return {}


## ประกาศเรื่องนี้ที่ติดอยู่ ว่างถ้าไม่มี
func about(kind: Kind, target: int) -> Dictionary:
	for posting in open:
		if posting.kind == kind and posting.target == target:
			return posting
	return {}


# ===== ติดประกาศ

## คืนว่างถ้าติดซ้ำเรื่องเดิม
func post(kind: Kind, target: int, want: int, pay: int, cargo: Dictionary[int, int] = {}, buy := -1) -> Dictionary:
	if not about(kind, target).is_empty():
		return {}
	var posting := {"id": _next_id, "kind": kind, "target": target, "want": clampi(want, 1, most_of(kind)), "pay": clampi(pay, 0, MOST_PAY),
		"signed": [], "opened": _sim.ticks, "cargo": cargo.duplicate(), "buy": buy, "is_told": false, "is_ordered": false, "held": ""}
	_next_id += 1
	open.append(posting)
	posted.emit(posting)
	changed.emit()
	return posting


static func most_of(kind: Kind) -> int:
	return FogOfWar.MAX_SCOUTS if kind in [Kind.SCOUT, Kind.SEARCH] else Expeditions.MAX_PARTY


## เพิ่มค่าจ้างให้พอมีคนมาอีกอย่างน้อยหนึ่งคน
func raise_pay(posting: Dictionary) -> void:
	var more := maxi(posting.pay + 2, _pay_for(posting, posting.signed.size() + _coming(posting.id) + 1))
	posting.pay = mini(more, MOST_PAY)
	posting.opened = _sim.ticks
	posting.is_told = false
	changed.emit()


func set_want(posting: Dictionary, want: int) -> void:
	posting.want = clampi(want, maxi(posting.signed.size(), 1), most_of(posting.kind))
	posting.held = ""
	changed.emit()


## ไปเดี๋ยวนี้ด้วยคนที่ลงชื่อแล้ว
func go_now(posting: Dictionary) -> void:
	posting.is_ordered = true
	_leave(posting)


func take_down(posting: Dictionary, why := "") -> void:
	open.erase(posting)
	for id: int in _called.keys():
		if _called[id].post == posting.id:
			_dismiss(id)
	removed.emit(posting, why)
	changed.emit()


func _dismiss(id: int) -> void:
	_called.erase(id)
	var who := _sim.battle.villager(id)
	if who and who.task == Villager.Task.SIGN_UP:
		who.drop_task()


# ===== ใครสนใจ

## คนที่ว่างพอจะไป หัวหน้าหมู่บ้านอยู่เฝ้าบ้าน
func _free() -> Array[Villager]:
	var taken: Dictionary[int, bool] = {}
	for posting in open:
		for id: int in posting.signed:
			taken[id] = true
	var head := _sim.elder.head() if _sim.elder.enabled else null
	return _sim.villagers.filter(func(who: Villager) -> bool: return not taken.has(who.id) and who != head and Expeditions.can_go(who) and who.ill <= 0.0)


## คนที่จะไปถ้าจ่ายเท่านี้ เหมาะที่สุดก่อน แต่ละคนมี who least why
func interested(posting: Dictionary) -> Array[Dictionary]:
	return _feelings(posting).filter(func(item: Dictionary) -> bool: return item.least <= posting.pay)


## ทุกคนที่ว่างกับค่าจ้างต่ำสุดที่แต่ละคนยอมไป
func _feelings(posting: Dictionary) -> Array[Dictionary]:
	var free := _free()
	var found: Array[Dictionary] = []
	if posting.kind in [Kind.SCOUT, Kind.SEARCH]:
		var by_id: Dictionary[int, Villager] = {}
		for who in free:
			by_id[who.id] = who
		var ids: Array[int] = []
		ids.assign(posting.signed)
		var lost := _lost_people(posting)
		for item in _sim.fog.candidates(posting.pay, ids):
			if by_id.has(item.id) and not item.busy:
				var who := by_id[item.id]
				var is_close := _cares(who, lost)
				found.append({"who": who, "least": 0 if is_close else item.least, "why": "ไปช่วยเพื่อน ไม่คิดค่าจ้าง" if is_close else item.quote})
		found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.least < b.least if a.least != b.least else a.who.id < b.who.id)
		return found
	var order: Array[Villager] = _sim.expeditions.candidates(Trip.Kind.TRADE if posting.kind == Kind.CARAVAN else Trip.Kind.FIGHT)
	var lost := _lost_people(posting)
	var mates := people_of(posting)
	for who in order:
		if who in free:
			var feeling := _feel(who, posting, mates, lost)
			feeling["who"] = who
			found.append(feeling)
	return found


func _lost_people(posting: Dictionary) -> Array[Villager]:
	if posting.kind == Kind.SEARCH:
		for mission in _sim.fog.missions:
			if int(mission.id) == posting.target:
				return mission.people
	elif posting.kind == Kind.RESCUE:
		var stuck := _sim.expeditions.stranded_at(posting.target)
		if stuck:
			return stuck.members
	return []


func _cares(who: Villager, about_whom: Array[Villager]) -> bool:
	return about_whom.any(func(other: Villager) -> bool: return other != who and (other.home != 0 and other.home == who.home or _sim.bonds.between(who, other) >= FRIEND))


func _feel(who: Villager, posting: Dictionary, mates: Array[Villager], lost: Array[Villager]) -> Dictionary:
	var is_fighting := is_fight(posting.kind)
	var least: int = BASE[posting.kind]
	if is_fighting and _foe_of(posting) == Foe.Kind.OGRE:
		least += OGRE
	var why := "ค่าจ้างคุ้มก็ไป"
	if _cares(who, lost):
		return {"least": 0, "why": "ไปช่วยเพื่อน ไม่คิดค่าจ้าง"}
	var has_friend := _cares(who, mates)
	if is_fighting and Heroes.is_hero(who):
		least = 2
		why = "ปกป้องหมู่บ้านเป็นหน้าที่ของฮีโร่"
	elif is_fighting and who.dream == Minds.Dream.HERO:
		least = 1
		why = "อยากพิสูจน์ตัวเองให้ได้เป็นฮีโร่"
	elif is_fighting and Traits.Kind.TIMID in who.traits:
		least += 3 if has_friend else 12
		why = "กลัวนะ แต่เพื่อนไปด้วยเลยยอมไป" if has_friend else "กลัวอยู่ แต่ค่าจ้างดีเลยยอมไป"
	elif Traits.Kind.BRAVE in who.traits:
		least -= 3
		why = "กล้าอยู่แล้ว ไปไหนก็ไป"
	elif posting.kind == Kind.CARAVAN and who.dream == Minds.Dream.RICH:
		least -= 3
		why = "ฝันอยากรวย ขอไปดูตลาดเมืองอื่น"
	elif posting.kind == Kind.RESCUE and Traits.Kind.KIND in who.traits:
		least = 1
		why = "ใจดี ทิ้งใครไว้ไม่ได้"
	elif has_friend:
		least -= 2
		why = "เพื่อนสนิทลงชื่อแล้ว เลยไปด้วยกัน"
	if Traits.Kind.GREEDY in who.traits:
		least += 5
		why = "ค่าจ้างถึงใจจึงไป"
	if Traits.Kind.LAZY in who.traits:
		least += 3
	if who.mood < 0.32:
		least += 8
		why = "ไม่ค่อยสบายใจ แต่ค่าจ้างดีเลยยอมไป"
	return {"least": maxi(least, 0), "why": why}


func _foe_of(posting: Dictionary) -> Foe.Kind:
	if posting.kind == Kind.LAIR:
		return Region.LAIR_FOES[posting.target]
	var pack := _sim.packs.find(posting.target)
	return pack.kind if pack else Foe.Kind.WOLF


func _foes_in(posting: Dictionary) -> int:
	if posting.kind == Kind.LAIR:
		return _sim.region.foes_at(posting.target)
	var pack := _sim.packs.find(posting.target)
	return pack.count if pack else 0


## โอกาสชนะของคนกลุ่มนี้
func odds_with(posting: Dictionary, people: Array[Villager]) -> float:
	return Skirmish.odds(people, _foe_of(posting), _foes_in(posting))


func odds_of(posting: Dictionary) -> float:
	return odds_with(posting, people_of(posting))


## ค่าจ้างต่ำสุดที่จะมีคนมาอีกเท่านี้คน มากสุดที่หาได้ถ้าไม่พอ 0 คือไม่มีใครว่าง
func _pay_for(posting: Dictionary, many: int) -> int:
	var asks: Array[int] = []
	for item in _feelings(posting):
		asks.append(item.least)
	asks.sort()
	return asks[clampi(many - 1, 0, asks.size() - 1)] if asks else 0


## ข้อเสนอของหัวหน้า: ควรรับกี่คน จ่ายเท่าไร และคนที่น่าจะมา
func plan(kind: Kind, target: int, want := 0, cargo: Dictionary[int, int] = {}) -> Dictionary:
	var draft := {"id": 0, "kind": kind, "target": target, "want": want, "pay": FogOfWar.DEFAULT_BOUNTY, "signed": [], "cargo": cargo}
	if want == 0:
		if is_fight(kind):
			# รับเพิ่มทีละคนจนคนที่น่าจะมาได้เปรียบพอ
			draft.pay = FAIR[kind]
			draft.want = 1
			var most := mini(most_of(kind), room_left())
			while draft.want < most and odds_with(draft, team_for(draft)) < SAFE_ODDS:
				# คนถัดไปขอแพงเกินครึ่งของเงินที่มี ไม่ชวนเพิ่ม
				var pay := maxi(_pay_for(draft, draft.want + 1), FAIR[kind])
				if pay > FAIR[kind] and pay * (draft.want + 1) > _sim.trade.coins * TREASURY_SHARE:
					break
				draft.want += 1
				draft.pay = pay
		elif kind == Kind.CARAVAN:
			draft.want = clampi(ceili(weight_of(cargo) / float(Expeditions.CARRY_EACH)), 1, most_of(kind))
		elif kind == Kind.RESCUE:
			var stuck := _sim.expeditions.stranded_at(target)
			draft.want = clampi(stuck.hands_needed() + 1 if stuck else 2, 1, most_of(kind))
		else:
			draft.want = 2
	draft.want = mini(draft.want, maxi(room_left(), 1))
	# เผื่อให้มีคนสนใจเกินที่รับหนึ่งคน ถ้าไม่ทำให้ค่าจ้างรวมแพงเกินไป
	var spare_pay := maxi(_pay_for(draft, draft.want + 1), FAIR.get(kind, 3))
	var just_pay := maxi(_pay_for(draft, draft.want), FAIR.get(kind, 3))
	draft.pay = clampi(spare_pay if spare_pay * draft.want <= _sim.trade.coins * TREASURY_SHARE else just_pay, 2, MOST_PAY)
	draft["team"] = team_for(draft)
	draft["odds"] = odds_with(draft, draft.team) if is_fight(kind) else 0.0
	return draft


## คนที่น่าจะมาลงชื่อครบตามที่รับ
func team_for(posting: Dictionary) -> Array[Villager]:
	var team: Array[Villager] = []
	for item in interested(posting).slice(0, posting.want):
		team.append(item.who)
	return team


static func weight_of(cargo: Dictionary[int, int]) -> int:
	var total := 0
	for goods in cargo:
		total += cargo[goods]
	return total


## คนที่ออกไปหรือลงชื่อแล้วเป็นสัดส่วนเท่าไรของเมือง
func share_away(more := 0) -> float:
	var out := more + _sim.expeditions.away().size() + _sim.fog.away().size()
	for posting in open:
		out += posting.signed.size()
	return out / maxf(_sim.residents().size(), 1.0)


## ออกไปได้อีกกี่คนโดยยังเหลือคนอยู่บ้านพอ
func room_left() -> int:
	var signed_up := 0
	for posting in open:
		signed_up += posting.signed.size()
	return maxi(_sim.villagers.size() - signed_up - maxi(Expeditions.KEEP_HOME, ceili(_sim.residents().size() * AT_HOME)), 0)


# ===== เดินมาลงชื่อ

func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0:
		return
	var hour := _sim.hour()
	for posting: Dictionary in open.duplicate():
		var gone := _why_gone(posting)
		if gone:
			take_down(posting, gone)
			continue
		posting.signed = posting.signed.filter(func(id: int) -> bool:
			var who := _sim.battle.villager(id)
			return who != null and who.health >= Battle.FIT)
		if _sim.raids.is_calm():
			_call_people(posting, hour)
		_check_leaving(posting, now, hour)
	for id: int in _called.keys():
		_check_called(id, now)


static func hours(ticks: int) -> float:
	return ticks * Simulation.STEP / Simulation.DAY_SECONDS * 24.0


func _why_gone(posting: Dictionary) -> String:
	match posting.kind as Kind:
		Kind.HUNT:
			return "" if _sim.packs.find(posting.target) else "ฝูงไม่อยู่ที่เดิมแล้ว"
		Kind.LAIR:
			return "ที่นั่นสงบแล้ว" if _sim.region.is_quiet(posting.target, _sim.ticks) else ""
		Kind.SEARCH:
			return "" if _sim.fog.lost_missions().any(func(m: Dictionary) -> bool: return int(m.id) == posting.target and not _sim.fog.is_being_rescued(m)) else "ไม่ต้องไปช่วยแล้ว"
		Kind.RESCUE:
			return "" if _sim.expeditions.stranded_at(posting.target) else "ไม่ต้องไปช่วยแล้ว"
	return ""


## เรื่องที่รอไม่ได้ คนวางมือจากงานมาลงชื่อเลย
func is_urgent(posting: Dictionary) -> bool:
	return posting.kind in [Kind.SEARCH, Kind.RESCUE] or posting.kind == Kind.HUNT and _sim.packs.days_left(_sim.ticks) < HURRY


func _coming(id: int) -> int:
	return _called.values().filter(func(call: Dictionary) -> bool: return call.post == id).size()


func _call_people(posting: Dictionary, hour: float) -> void:
	var urgent := is_urgent(posting)
	var need: int = mini(posting.want - posting.signed.size() - _coming(posting.id), room_left() - _called.size())
	if need <= 0 or not urgent and (hour < SIGN_HOURS.x or hour >= SIGN_HOURS.y):
		return
	for item in interested(posting):
		var who: Villager = item.who
		if _called.has(who.id) or who.task == Villager.Task.SLEEP and not urgent:
			continue
		_called[who.id] = {"post": posting.id, "since": _sim.ticks, "why": item.why}
		if urgent and who.task not in Battle.TASKS and who.task not in Lookouts.TASKS:
			who.drop_task()
			_walk_over(who)
		need -= 1
		if need == 0:
			return


## เรียกตอนตัดสินใจว่าจะทำอะไรต่อ
func seek(villager: Villager) -> bool:
	return enabled and _called.has(villager.id) and _walk_over(villager)


func _walk_over(villager: Villager) -> bool:
	var spot := board()
	if spot == Town.NOWHERE or not _sim.pathfinder.is_reachable(villager.cell(), spot):
		return false
	villager.task = Villager.Task.SIGN_UP
	villager.work_left = SIGN_SECONDS
	villager.walk_to(spot, _sim.pathfinder)
	return true


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	villager.work_left -= delta
	if villager.work_left > 0.0 and _called.has(villager.id):
		return
	villager.drop_task()
	_sign(villager)


func _check_called(id: int, now: int) -> void:
	var call := _called[id]
	var who := _sim.battle.villager(id)
	if who == null or find(call.post).is_empty() or not Expeditions.can_go(who):
		_dismiss(id)
	elif hours(now - call.since) > PATIENCE_HOURS:
		if who.task == Villager.Task.SIGN_UP:
			who.drop_task()
		_sign(who)


func _sign(who: Villager) -> void:
	if not _called.has(who.id):
		return
	var call := _called[who.id]
	_called.erase(who.id)
	var posting := find(call.post)
	if posting.is_empty() or posting.signed.size() >= posting.want:
		return
	posting.signed.append(who.id)
	signed.emit(posting, who, call.why)
	changed.emit()


## ข้างกระดานประกาศที่ผู้เล่นตั้งไว้ ไม่มีก็กระดานหน้าศาลากลาง
func board() -> Vector2i:
	var middle := _sim.pathfinder.in_town(_sim.world.heart + Vector2i(3, 3))
	for cell in _sim.town.decor_cells():
		if _sim.town.decor_at(cell) == Decor.NOTICE_BOARD:
			for near: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _sim.pathfinder.is_walkable(cell + near) and _sim.pathfinder.is_reachable(middle, cell + near):
					return cell + near
	for cell in _sim.town.hall_cells():
		if _sim.pathfinder.is_walkable(cell) and _sim.pathfinder.is_reachable(middle, cell):
			return cell
	return Town.NOWHERE


# ===== ออกเดินทาง

func people_of(posting: Dictionary) -> Array[Villager]:
	var found: Array[Villager] = []
	for id: int in posting.signed:
		var who := _sim.battle.villager(id)
		if who:
			found.append(who)
	return found


func _check_leaving(posting: Dictionary, now: int, hour: float) -> void:
	var many: int = posting.signed.size()
	if many == 0:
		if not posting.is_told and _coming(posting.id) == 0 and hours(now - posting.opened) >= QUIET_HOURS and hour >= SIGN_HOURS.x and hour < SIGN_HOURS.y:
			posting.is_told = true
			quiet.emit(posting, _pay_for(posting, 1))
		return
	var urgent := is_urgent(posting)
	if not urgent and (hour < LEAVE_HOURS.x or hour >= LEAVE_HOURS.y) or not _sim.raids.is_calm():
		return
	var is_next_day := Simulation.day_at(now) > Simulation.day_at(posting.opened) and hour >= MORNING
	# เรื่องด่วนที่ไม่มีใครกำลังเดินมาแล้ว ไปเท่าที่มี
	if many < posting.want and not is_next_day and not (urgent and _coming(posting.id) == 0):
		return
	if is_fight(posting.kind) and not posting.is_ordered and odds_of(posting) < GOOD_ODDS:
		# ครบแล้วแต่ยังสู้ยาก เปิดรับเพิ่มเอง
		if many >= posting.want and posting.want < most_of(posting.kind):
			posting.want += 1
		_hold(posting, "ยังไม่ได้เปรียบ รอคนเพิ่มก่อน")
		return
	_leave(posting)


func _hold(posting: Dictionary, why: String) -> void:
	if posting.held != why:
		posting.held = why
		held.emit(posting, why)
		changed.emit()


func _leave(posting: Dictionary) -> void:
	var people := people_of(posting).filter(Expeditions.can_go)
	var ids: Array[int] = []
	for who: Villager in people:
		ids.append(who.id)
	if ids.is_empty():
		return
	var deposit := maxi(1, ceili(posting.pay * people.size() * DEPOSIT)) if posting.pay > 0 else 0
	if is_fight(posting.kind):
		# ปกป้องบ้านตัวเอง เมืองไม่มีเงินก็ไปก่อน จ่ายตอนกลับเท่าที่มี
		deposit = clampi(deposit, 0, maxi(_sim.trade.coins, 0))
	if _sim.trade.coins < deposit:
		_hold(posting, "เหรียญไม่พอจ่ายมัดจำ %d" % deposit)
		return
	var trip: Trip = null
	match posting.kind as Kind:
		Kind.SCOUT, Kind.SEARCH:
			var result := _sim.fog.dispatch(posting.target, ids, posting.pay) if posting.kind == Kind.SCOUT else _sim.fog.send_rescue(posting.target, ids, posting.pay)
			if not result.ok:
				_hold(posting, result.reason)
				return
		Kind.HUNT:
			trip = _sim.expeditions.hunt(_sim.packs.find(posting.target), people)
		_:
			var cargo: Dictionary[int, int] = {}
			if posting.kind == Kind.CARAVAN:
				cargo = _load_up(posting, people.size())
			trip = _sim.expeditions.send([Trip.Kind.FIGHT, Trip.Kind.TRADE, Trip.Kind.RESCUE][posting.kind - Kind.LAIR], posting.target, people, _sim.ticks, cargo, posting.buy)
	if posting.kind not in [Kind.SCOUT, Kind.SEARCH]:
		if trip == null:
			_hold(posting, "ยังไปไม่ได้ ของหรืออาหารไม่พอ หรือไม่มีทางไป")
			return
		_sim.trade.earn(-deposit)
		_owed[trip.id] = {"pay": posting.pay, "deposit": deposit}
	open.erase(posting)
	for id: int in _called.keys():
		if _called[id].post == posting.id:
			_dismiss(id)
	left.emit(posting, people)
	changed.emit()


## ขนได้ตามคนที่มาและของที่ยังเหลือในคลัง
func _load_up(posting: Dictionary, many: int) -> Dictionary[int, int]:
	var cargo: Dictionary[int, int] = {}
	var room := many * Expeditions.CARRY_EACH
	for goods: int in posting.cargo:
		var amount := mini(mini(posting.cargo[goods], _sim.town.stock.amount(goods)), room)
		if amount > 0:
			cargo[goods] = amount
			room -= amount
	return cargo


## กลับถึงบ้านแล้วจ่ายที่เหลือ ถ้ายังไม่ทันออกจากเมืองก็คืนมัดจำ
func _pay_off(trip: Trip) -> void:
	if not _owed.has(trip.id):
		return
	var owed := _owed[trip.id]
	_owed.erase(trip.id)
	if trip.members.is_empty():
		_sim.trade.earn(owed.deposit)
		return
	var total: int = owed.pay * trip.members.size()
	var rest := clampi(total - owed.deposit, 0, _sim.trade.coins)
	_sim.trade.earn(-rest)
	for who in trip.members:
		who.purse += floori((owed.deposit + rest) / float(trip.members.size()))


# ===== ภัยในเมือง

## ตีระฆัง: คนกล้าพอจะสู้วิ่งมาทันที ไม่ต้องเลือกทีละคน
func ring_bell() -> Array[Villager]:
	var seen := _sim.raids.foes.filter(func(enemy: Foe) -> bool: return enemy.spotted)
	var people: Array[Villager] = []
	if seen:
		people = _sim.expeditions.best_team(seen[0].kind, seen.size()).filter(func(who: Villager) -> bool: return Heroes.is_hero(who) or Traits.Kind.TIMID not in who.traits)
		_sim.battle.call_up(people)
		rang.emit(people)
	return people


func to_data() -> Dictionary:
	return {"enabled": enabled, "open": open.duplicate(true), "next_id": _next_id, "called": _called.duplicate(true), "owed": _owed.duplicate(true)}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	open.assign(data.get("open", []).duplicate(true))
	_next_id = data.get("next_id", 1)
	_called.assign(data.get("called", {}).duplicate(true))
	_owed.assign(data.get("owed", {}).duplicate(true))
