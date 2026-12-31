class_name Fray
extends RefCounted
## การสู้หนึ่งครั้งที่หน้าต่างดูฉากสู้กำลังเล่น: คณะที่ออกไป การดวล หรือการบุกเมือง อ่านจาก sim อย่างเดียว

enum Kind { TRIP, DUEL, RAID }

## คนที่ขึ้นฉากพร้อมกันมากสุดในศึกในเมือง
const MOST_PEOPLE := 8
const MOST_FOES := 10

var kind: Kind
var trip: Trip
var _sim: Simulation


static func of_trip(sim: Simulation, which: Trip) -> Fray:
	var made := Fray.new()
	made._sim = sim
	made.kind = Kind.TRIP
	made.trip = which
	return made


static func of_town(sim: Simulation, what: Kind) -> Fray:
	var made := Fray.new()
	made._sim = sim
	made.kind = what
	return made


func title() -> String:
	match kind:
		Kind.DUEL:
			return "ดวลกับ %s" % _sim.duels.guest.title()
		Kind.RAID:
			return "ป้องกันหมู่บ้าน"
	return WorldMapPanel.trip_name(trip)


## คนของเรา ศึกในเมืองนับคนที่กำลังสู้กับผู้บุกรุก
func people() -> Array[Villager]:
	var found: Array[Villager] = []
	match kind:
		Kind.TRIP:
			found = trip.members
		Kind.DUEL:
			var who := _sim.battle.villager(_sim.duels.champion)
			if who:
				found.append(who)
		Kind.RAID:
			for who in _sim.villagers:
				if who.task == Villager.Task.FIGHT and found.size() < MOST_PEOPLE:
					found.append(who)
	return found


## หมายเลขของอีกฝ่าย -> ชนิด การดวลเป็นคน จึงได้ -1
func foes() -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	match kind:
		Kind.TRIP:
			for id in trip.foe_ids:
				found[id] = trip.foe_kind
		Kind.DUEL:
			if _sim.duels.guest:
				found[_sim.duels.guest.who.id] = -1
		Kind.RAID:
			for enemy in _sim.raids.foes:
				if found.size() < MOST_FOES and not _sim.fog.is_hidden(enemy.cell()):
					found[enemy.id] = enemy.kind
	return found


func rival() -> Villager:
	return _sim.duels.guest.who if kind == Kind.DUEL and _sim.duels.guest else null


## แรงที่เหลือของอีกฝ่ายหนึ่งตัว 0 ถึง 1
func foe_health(id: int) -> float:
	match kind:
		Kind.TRIP:
			var at := trip.foe_ids.find(id)
			return maxf(trip.foes[at], 0.0) / Foe.HEALTH[trip.foe_kind] if at >= 0 else 0.0
		Kind.DUEL:
			return _sim.duels.bout.health[1] if _sim.duels.bout else 1.0
	var enemy := _sim.raids.foe(id)
	return maxf(enemy.health, 0.0) / Foe.HEALTH[enemy.kind] if enemy else 0.0


## แรงที่เหลือของคนเรา ตอนดวลใช้แรงในสนาม ไม่ใช่พลังชีวิตจริง
func health_of(who: Villager) -> float:
	if kind == Kind.DUEL:
		return _sim.duels.bout.health[0] if _sim.duels.bout else 1.0
	return who.health


## ส่วนที่เหลือของทั้งฝั่งโน้น
func foes_left() -> float:
	match kind:
		Kind.TRIP:
			var left := 0.0
			for foe in trip.foes:
				left += maxf(foe, 0.0)
			return left / maxf(trip.foe_count * Foe.HEALTH[trip.foe_kind], 0.01)
		Kind.DUEL:
			return foe_health(0)
	var sum := 0.0
	for enemy in _sim.raids.foes:
		sum += maxf(enemy.health, 0.0) / Foe.HEALTH[enemy.kind]
	return sum / maxf(_sim.raids.party(), 1.0)


func foe_text() -> String:
	match kind:
		Kind.TRIP:
			return "%s เหลือ %d จาก %d%s" % [Foe.NAMES[trip.foe_kind], trip.foes.size(), trip.foe_count, "  เสียงดังจนพวกมันใกล้ตามมา" if _sim.clamor.is_stirred(trip.id) else ""]
		Kind.DUEL:
			return _sim.duels.guest.title() if _sim.duels.guest else ""
	return "%s เหลือ %d จาก %d" % [Foe.NAMES[_sim.raids.party_kind()], _sim.raids.foes.size(), maxi(_sim.raids.party(), _sim.raids.foes.size())]


func foe_face() -> Texture2D:
	var who := rival()
	return Portraits.of(who) if who else Portraits.of_foe(trip.foe_kind if trip else _sim.raids.party_kind())


func has_ogre() -> bool:
	return trip.foe_kind == Foe.Kind.OGRE if trip else kind == Kind.RAID and _sim.raids.party_kind() == Foe.Kind.OGRE


## ถิ่นที่สู้กัน ใช้เลือกฉาก -1 คือทุ่งหญ้ารอบเมือง
func place() -> int:
	return trip.place if trip and trip.kind == Trip.Kind.FIGHT else -1


## สู้บนเวทีประลองของเมือง null ถ้าไม่ใช่
func arena() -> Building:
	return _sim.duels.arena() if kind == Kind.DUEL and _sim.duels.is_in_arena() else null


func crowd() -> Array[Villager]:
	var found: Array[Villager] = []
	if kind == Kind.DUEL:
		found = _sim.duels.crowd()
	return found


func is_winter() -> bool:
	return _sim.season() == Seasons.Kind.WINTER


func is_dark() -> bool:
	return _sim.hour() >= 19.0 or _sim.hour() < 5.5
