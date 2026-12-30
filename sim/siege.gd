class_name Siege
extends RefCounted
## ศึกใหญ่ของยุคนคร: พอวางปราสาทแล้ว กองทัพก็อบลินกับยักษ์ยกมาเย็นวันถัดไป
## ผ่านศึกนี้และสร้างปราสาทเสร็จจึงจะบรรลุเป้าหมายใหญ่ เมืองสงบไม่มีศึก

## รู้ล่วงหน้าหนึ่งวันว่ากองทัพจะมา
signal planned
signal began(count: int)
signal ended(beaten: int)

enum State { NONE, COMING, FIGHTING, OVER }

const HOUR := 17.0
const PEOPLE_PER_GOBLIN := 7.0
const GOBLINS := Vector2i(8, 22)
const PEOPLE_PER_OGRE := 50.0
const OGRES := Vector2i(1, 3)
const FAME := 3
const CHECK_TICKS := 10

var state := State.NONE
## tick ที่กองทัพมาถึง
var due := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.ended.connect(_on_raid_ended)


func tick(now: int) -> void:
	if now % CHECK_TICKS != 0 or (_sim.eras.is_endless and state == State.NONE) or state in [State.FIGHTING, State.OVER]:
		return
	if state == State.NONE:
		if _sim.town.era >= Eras.LAST and _sim.eras.won_day == 0 and _sim.eras.castle() != null and not _sim.raids.peaceful:
			state = State.COMING
			due = Raids.tick_of(_sim.day() + 1, HOUR)
			planned.emit()
	elif _sim.raids.peaceful:
		state = State.OVER
	elif now >= due and _sim.raids.is_calm():
		var people := _sim.villagers.size()
		var ogres := roundi(clampi(roundi(people / PEOPLE_PER_OGRE), OGRES.x, OGRES.y) * Raids.CROWD[_sim.raids.level])
		var goblins := roundi(clampi(roundi(people / PEOPLE_PER_GOBLIN), GOBLINS.x, GOBLINS.y) * Raids.CROWD[_sim.raids.level])
		# ไม่มีทางเข้าเมืองเลย กองทัพก็มาไม่ได้
		if not _sim.raids.send(Foe.Kind.OGRE, ogres):
			state = State.OVER
			return
		_sim.raids.send(Foe.Kind.GOBLIN, goblins)
		state = State.FIGHTING
		began.emit(ogres + goblins)


func is_over() -> bool:
	return state == State.OVER or _sim.raids.peaceful


func day() -> int:
	return Simulation.day_at(due)


func to_data() -> Dictionary:
	return {"state": state, "due": due}


func load_data(data: Dictionary) -> void:
	state = data.get("state", State.NONE)
	due = data.get("due", 0)


func _on_raid_ended(_kind: Foe.Kind, beaten: int, _lost: Dictionary) -> void:
	if state != State.FIGHTING:
		return
	state = State.OVER
	_sim.heroes.fame += FAME
	_sim.chronicle.add(Chronicle.Kind.SIEGE, str(beaten), _sim.sagas.last)
	ended.emit(beaten)
