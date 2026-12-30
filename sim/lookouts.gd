class_name Lookouts
extends RefCounted
## ข่าวฝูงนอกหมู่บ้าน: คนที่เห็นต้องวิ่งกลับมาบอกหัวหน้าหมู่บ้านก่อน เมืองจึงรู้ แล้วแผนที่ตรงนั้นเปิดให้เห็นฝูง
## ถ้าไม่มีใครผ่านไปเห็น ตอนกลางวันจะมีคนเจอรอยเท้าแล้วตามไปดู

## who คือคนที่เห็น
signal reported(pack: Pack, who: Villager)
## มีคนตามรอยเท้าออกไปดู
signal followed(who: Villager)

const TASKS: Array[Villager.Task] = [Villager.Task.FOLLOW_TRACKS, Villager.Task.REPORT]
const CHECK_TICKS := 10
## มองเห็นฝูงไกลเท่านี้ (ช่อง) คนตามรอยเดินเข้าไปจนใกล้กว่านั้นเล็กน้อย
const SIGHT := 11.0
const CREEP := 8.0
const DAYLIGHT := Vector2(5.5, 19.0)
## หัวหน้าเดินไปที่อื่นไกลเท่านี้ คนแจ้งข่าวเปลี่ยนทางตาม
const FOLLOW := 2.0
## เปิดแผนที่รอบฝูง และตามทางที่เดินมา
const REVEAL := 5
const TRAIL := 2
## พักเหนื่อยหลังเล่าจบ (วินาที)
const REST := 4.0

var enabled := false
var _sim: Simulation
## หมายเลขคน -> หมายเลขฝูงที่เห็นแล้วแต่ยังไม่ได้บอกใคร
var _news: Dictionary[int, int] = {}
## หมายเลขคน -> หมายเลขฝูงที่กำลังตามรอยไป
var _trails: Dictionary[int, int] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


## คนนี้มีข่าวที่ยังไม่ได้บอกหัวหน้า
func has_news(villager: Villager) -> bool:
	return _news.has(villager.id)


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0:
		return
	_forget_old()
	for pack in _sim.packs.packs:
		if pack.seen or _news.values().has(pack.id):
			continue
		var who := _who_sees(pack)
		if who:
			_trails.erase(who.id)
			_news[who.id] = pack.id
			_run_home(who)
		elif not _trails.values().has(pack.id) and now - pack.came > Packs.TRACKS * Simulation.DAY_SECONDS / Simulation.STEP \
				and _sim.hour() >= DAYLIGHT.x and _sim.hour() < DAYLIGHT.y:
			_follow(pack)
	for who in _sim.villagers:
		if who.task == Villager.Task.REPORT and who.is_walking() and Vector2(_sim.elder.seat()).distance_to(who.path[-1]) > FOLLOW:
			_run_home(who)


## เรียกตอนตัดสินใจ คนที่ถูกขัดจังหวะ (เช่น หนีภัย) กลับมาเล่าต่อ
func seek(villager: Villager) -> bool:
	return enabled and _news.has(villager.id) and _run_home(villager)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager) -> void:
	if villager.task == Villager.Task.FOLLOW_TRACKS:
		# ไปถึงแล้วยังไม่เห็น ฝูงไปแล้ว
		_trails.erase(villager.id)
		villager.drop_task()
	elif villager.position.distance_to(_sim.elder.seat()) <= Elder.TALK_DISTANCE:
		_tell(villager)
	elif not _run_home(villager) or not villager.is_walking():
		_tell(villager)


func _tell(villager: Villager) -> void:
	var pack := _sim.packs.find(_news.get(villager.id, 0))
	_news.erase(villager.id)
	villager.drop_task()
	villager.rest_time = REST
	if pack == null or pack.seen:
		return
	open_way(pack.spot)
	_sim.packs.report(pack.id, villager)
	reported.emit(pack, villager)


## เปิดแผนที่รอบจุดนี้และตามทางจากเมืองไปถึง จึงไม่เป็นเกาะกลางหมอก
func open_way(spot: Vector2i) -> void:
	var places: Dictionary[Vector2i, int] = {spot: REVEAL}
	for cell in _sim.pathfinder.find_path(_sim.pathfinder.in_town(_sim.world.heart + Vector2i(3, 3)), spot):
		if _sim.fog.is_hidden(cell):
			places.get_or_add(cell, TRAIL)
	_sim.fog.open_at(places)


func _run_home(villager: Villager) -> bool:
	var goal := _sim.elder.seat()
	if not _sim.pathfinder.is_reachable(villager.cell(), goal):
		return false
	_put_down(villager)
	villager.task = Villager.Task.REPORT
	villager.walk_to(goal, _sim.pathfinder)
	return true


func _follow(pack: Pack) -> void:
	var who := _tracker(pack)
	if who == null:
		return
	var goal := who.cell()
	for cell in _sim.pathfinder.find_path(who.cell(), pack.spot):
		goal = cell
		if cell.distance_to(pack.spot) <= CREEP:
			break
	_put_down(who)
	_trails[who.id] = pack.id
	who.task = Villager.Task.FOLLOW_TRACKS
	who.walk_to(goal, _sim.pathfinder)
	followed.emit(who)


func _put_down(villager: Villager) -> void:
	villager.drop_task()
	if villager.carried > 0:
		_sim.town.stock.deliver(villager.carried_kind, villager.carried)
		villager.carried = 0


## พราน ฮีโร่ และคนกล้าไปก่อน คนขี้กลัวไม่ไป
func _tracker(pack: Pack) -> Villager:
	var best: Villager = null
	var least := INF
	for who in _sim.villagers:
		if not Battle.can_fight(who) or not Expeditions.can_go(who) or who.indoors or who.task in Battle.TASKS or who.task == Villager.Task.WATCH \
				or not _sim.pathfinder.is_reachable(who.cell(), pack.spot):
			continue
		var far := who.position.distance_to(pack.spot) - 14.0 * float(who.best_skill() == Skills.Kind.BOW) - 8.0 * float(Battle.is_brave(who) or Heroes.is_hero(who))
		if far < least:
			least = far
			best = who
	return best


func _who_sees(pack: Pack) -> Villager:
	var best: Villager = null
	var nearest := SIGHT
	for who in _sim.villagers:
		var gap := who.position.distance_to(pack.spot)
		if gap <= nearest and not who.indoors and who.task not in [Villager.Task.SLEEP, Villager.Task.DOWN, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY]:
			nearest = gap
			best = who
	return best


## คนที่ล้มหรือจากไป และฝูงที่ไม่อยู่แล้ว
func _forget_old() -> void:
	for list: Dictionary[int, int] in [_news, _trails]:
		for id: int in list.keys():
			var who := _sim.battle.villager(id)
			if who == null or who.task == Villager.Task.DOWN or _sim.packs.find(list[id]) == null \
					or (list == _trails and who.task != Villager.Task.FOLLOW_TRACKS):
				list.erase(id)
				if who and who.task in TASKS:
					who.drop_task()


func to_data() -> Dictionary:
	return {"enabled": enabled, "news": _news.duplicate(), "trails": _trails.duplicate()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_news.assign(data.get("news", {}))
	_trails.assign(data.get("trails", {}))
