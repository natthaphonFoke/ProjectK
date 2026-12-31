class_name Bout
extends RefCounted
## ดวลหนึ่งยก 1 ต่อ 1 สู้จนฝ่ายหนึ่งยอมแพ้ แรงในสนามแยกจากพลังชีวิตจริง จึงไม่มีใครตาย
## ใช้ตัวเดียวกันทั้งดวลจริงและคิดโอกาสชนะล่วงหน้า ไม่ใช้ตัวสุ่มของเกม

enum Stance { PRESS, GUARD, FEINT }

const STANCE_NAMES: Array[String] = ["บุกหนัก", "ตั้งรับ", "ล่อหลอก"]
const STANCE_HINTS: Array[String] = ["ชนะทางล่อหลอก แพ้ทางตั้งรับ", "ชนะทางบุกหนัก แพ้ทางล่อหลอก", "ชนะทางตั้งรับ แพ้ทางบุกหนัก"]
## ท่านี้ชนะทางท่าไหน
const BEATS: Array[Stance] = [Stance.FEINT, Stance.PRESS, Stance.GUARD]
## ชนะทางแล้วตีแรงขึ้นเท่านี้
const EDGE := 1.2
## ตัวต่อตัวทุกสายสูสีกัน ต่างแค่ทางถนัด: แรงตี และโดนตีแล้วเจ็บเท่าใด สิ่งที่ตัดสินคือระดับ แรง ไว อึด เกราะ และท่า
const POWER: Array[float] = [0.107, 0.092, 0.088, 0.101, 0.110, 0.100, 0.103, 0.101]
const SOFT: Array[float] = [0.96, 0.79, 0.94, 1.0, 1.06, 0.94, 0.94, 0.94]
## ชาวบ้านที่เป็นสมาชิกกิลด์
const PLAIN_POWER := 0.088
const PLAIN_SOFT := 1.05
## เก่งกว่ากันสองเท่าไม่ได้ชนะขาดสองเท่า คนรองจึงมีลุ้น
const CLOSE := 0.62
const SPREAD := 0.5
## เหลือแรงเท่านี้แล้วฮึดขึ้นมาหนึ่งครั้ง
const RALLY_AT := 0.35
const RALLY := 1.22
## ท่าของแต่ละสายเมื่อสู้ตัวต่อตัว แรงกี่เท่าของตีปกติ
const SKILL_POWER: Array[float] = [1.6, 1.4, 2.2, 2.2, 2.2, 0.8, 1.6, 1.3]
const HEAL := 0.10
const DAZE := 1.0
const TRIES := 60
const MOST_BLOWS := 200

## ด้าน 0 คือคนของเรา ด้าน 1 คือผู้ท้า
var health: Array[float] = [1.0, 1.0]
var rallied: Array[bool] = [false, false]
var _power: Array[float] = [0.0, 0.0]
var _soft: Array[float] = [1.0, 1.0]
var _hero: Array[int] = [-1, -1]
var _until: Array[float] = [0.0, 0.0]
var _skill: Array[float] = [0.0, 0.0]
var _blows := 0
var _seed := 0


## edges คือแรงที่ได้จากท่าและอย่างอื่นของแต่ละด้าน
static func between(ours: Villager, theirs: Villager, edges: Vector2, bout_seed: int) -> Bout:
	var bout := Bout.new()
	bout._seed = bout_seed
	var sides: Array[Villager] = [ours, theirs]
	for i in 2:
		var who := sides[i]
		bout._power[i] = (POWER[who.hero] if who.hero != -1 else PLAIN_POWER) * pow(might_of(who), CLOSE) * edges[i]
		bout._soft[i] = (SOFT[who.hero] if who.hero != -1 else PLAIN_SOFT) * pow(toughness_of(who), CLOSE)
		bout._hero[i] = who.hero
		bout._skill[i] = Heroes.SKILL_TIME[who.hero] * 0.6 if who.hero != -1 else INF
	# ใครไวกว่าได้ลงมือก่อน
	bout._until[0] = Battle.STRIKE_TIME * (0.5 if ours.stat(Fitness.Stat.AGILITY) >= theirs.stat(Fitness.Stat.AGILITY) else 1.0)
	bout._until[1] = Battle.STRIKE_TIME * 1.5 - bout._until[0]
	return bout


## แรงของคนนี้เป็นกี่เท่าของคนสายเดียวกันที่เพิ่งเริ่ม และโดนตีแล้วเจ็บเหลือเท่าใด
static func might_of(who: Villager) -> float:
	return Battle.damage_of(who) / (Heroes.DAMAGE[who.hero] if who.hero != -1 else Battle.DAMAGE[who.best_skill()])


static func toughness_of(who: Villager) -> float:
	return Heroes.soften(who, 1.0) / (Heroes.TOUGH[who.hero] if who.hero != -1 else 1.0)


static func edges_of(ours: Stance, theirs: Stance) -> Vector2:
	return Vector2(EDGE if BEATS[ours] == theirs else 1.0, EDGE if BEATS[theirs] == ours else 1.0)


## ชนะกี่ส่วนถ้าลองหลายยก
static func chance(ours: Villager, theirs: Villager, edges := Vector2.ONE, tries := TRIES) -> float:
	var won := 0
	for i in tries:
		var bout := between(ours, theirs, edges, i * 7919 + 17)
		while bout.winner() == -1:
			bout.step(minf(bout._until[0], bout._until[1]))
		won += int(bout.winner() == 0)
	return won / float(tries)


## ด้านที่ชนะ -1 ถ้ายังไม่จบ
func winner() -> int:
	if health[0] > 0.0 and health[1] > 0.0:
		return -1 if _blows < MOST_BLOWS else 0 if health[0] >= health[1] else 1
	return 0 if health[0] > 0.0 else 1


## เดินเวลา คืนการลงมือที่เกิดขึ้น แต่ละครั้งมี side is_hit is_skill rallied
func step(delta: float) -> Array[Dictionary]:
	var blows: Array[Dictionary] = []
	for side in 2:
		_until[side] -= delta
		_skill[side] -= delta
	for side in 2:
		if _until[side] > 0.0001 or winner() != -1:
			continue
		_until[side] += Battle.STRIKE_TIME
		blows.append(_strike(side))
	return blows


func _strike(side: int) -> Dictionary:
	_blows += 1
	var other := 1 - side
	var is_skill := _skill[side] <= 0.0
	var is_hit := is_skill or _luck(1) < Battle.HIT_CHANCE
	var power := _power[side] * (1.0 + SPREAD * (_luck(2) * 2.0 - 1.0)) * (RALLY if rallied[side] else 1.0)
	if is_skill:
		_skill[side] = Heroes.SKILL_TIME[_hero[side]]
		power *= SKILL_POWER[_hero[side]]
		if _hero[side] == Heroes.Kind.HEALER:
			health[side] = minf(health[side] + HEAL, 1.0)
		elif _hero[side] == Heroes.Kind.HAMMER:
			_until[other] += DAZE
	var blow := {"side": side, "is_hit": is_hit, "is_skill": is_skill, "rallied": false, "power": power * _soft[other] if is_hit else 0.0}
	if is_hit:
		health[other] = maxf(health[other] - power * _soft[other], 0.0)
		if health[other] > 0.0 and health[other] <= RALLY_AT and not rallied[other]:
			rallied[other] = true
			blow.rallied = true
	return blow


func _luck(salt: int) -> float:
	return float(hash(Vector3i(_seed, _blows, salt)) % 10007) / 10007.0


func to_data() -> Dictionary:
	return {"health": health.duplicate(), "rallied": rallied.duplicate(), "power": _power.duplicate(), "soft": _soft.duplicate(), "hero": _hero.duplicate(),
		"until": _until.duplicate(), "skill": _skill.duplicate(), "blows": _blows, "seed": _seed}


static func from_data(data: Dictionary) -> Bout:
	var bout := Bout.new()
	bout.health.assign(data.health)
	bout.rallied.assign(data.rallied)
	bout._power.assign(data.power)
	bout._soft.assign(data.soft)
	bout._hero.assign(data.hero)
	bout._until.assign(data.until)
	bout._skill.assign(data.skill)
	bout._blows = data.blows
	bout._seed = data.seed
	return bout
