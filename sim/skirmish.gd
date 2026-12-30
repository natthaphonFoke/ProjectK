class_name Skirmish
extends RefCounted
## การสู้เป็นยกๆ ของกลุ่มที่ออกไปสู้ ทั้งที่ถิ่นของศัตรูและฝูงที่มีคนเห็นใกล้เมือง
## คนถืออาวุธสั้นยืนแนวหน้ารับแรง คนยิงไกลและผู้รักษายืนแนวหลัง ฮีโร่ใช้ความสามารถเมื่อพร้อม

## foe คือหมายเลขของศัตรูในการสู้นั้น เริ่มจาก 0 power เป็น 0 คือพลาด
signal struck(trip: Trip, who: Villager, foe: int, power: float, by_skill: bool)
signal bitten(trip: Trip, foe: int, who: Villager, power: float)
signal felled(trip: Trip, foe: int)
signal used_skill(trip: Trip, who: Villager)
## มีพวกตามเสียงมาเพิ่ม (Clamor)
signal joined(trip: Trip, ids: Array[int])

enum Result { GOING, WON, LOST }

const ROUND := 1.5
const FOE_HIT := 0.8
## แรงและการรักษาของทั้งสองฝ่ายคูณเท่านี้ การสู้จึงนานพอให้ดูหรือไปทำอย่างอื่น โดยโอกาสชนะเท่าเดิม
const PACE := 0.4
## ศัตรูเหลือสัดส่วนนี้แล้วแตกหนี
const BREAKS := 0.25
## รุมศัตรูตัวเดียวกันไม่เกินกี่คน
const GANG := 3
## โอกาสที่ศัตรูลอดแนวหน้าไปถึงแนวหลัง
const SLIP := 0.15
## โจมตีไกลเกินนี้คือแนวหลัง
const FRONT_REACH := 2.0
## ความสามารถที่โดนหลายตัว: แรงใส่ตัวหลัก แรงใส่ตัวอื่น และตัวอื่นได้กี่ตัว
const SKILLS: Dictionary[int, Array] = {
	Heroes.Kind.AXEMAN: [1.2, 0.96, 3], Heroes.Kind.MAGE: [Heroes.BLAST_POWER, 1.2, 4], Heroes.Kind.REAPER: [1.3, 1.17, 2],
	Heroes.Kind.HAMMER: [1.0, 0.5, 3], Heroes.Kind.SWORDSMAN: [Heroes.PIERCE, 0.0, 0], Heroes.Kind.RANGER: [Heroes.AIMED, 0.0, 0],
	Heroes.Kind.GUARDIAN: [1.0, 0.0, 0], Heroes.Kind.HEALER: [1.0, 0.0, 0]}
const TAUNT_SECONDS := 3.0
## ศัตรูไม่ได้อยู่ครบทุกตัวตลอดการสู้ ใช้ตอนคิดโอกาสชนะ
const CROWD_SHARE := 0.6

var potions: Potions
var guild: Guild
var _rng: RandomNumberGenerator
var _memories: Memories


func _init(rng: RandomNumberGenerator, memories: Memories) -> void:
	_rng = rng
	_memories = memories


func begin(trip: Trip, kind: Foe.Kind, count: int) -> void:
	trip.foe_kind = kind
	trip.foe_count = count
	trip.foes.clear()
	trip.foe_ids.clear()
	trip.dazed.clear()
	trip.felled.clear()
	trip.before.clear()
	trip.taunted_by = 0
	trip.seconds = 0.0
	for i in count:
		trip.foes.append(Foe.HEALTH[kind])
		trip.foe_ids.append(i)
	trip.round_left = ROUND
	for who in trip.members:
		who.skill_wait = 0.0
		if potions:
			potions.brace(who)
		trip.before[who.id] = who.health
		who.deeds[Battle.Deed.FOUGHT] = who.deeds.get(Battle.Deed.FOUGHT, 0) + 1
		_memories.record(who, Memories.Kind.FOUGHT, Foe.NAMES[kind])


## พวกเดียวกันตามมาสมทบ
func join(trip: Trip, count: int) -> void:
	var ids: Array[int] = []
	for i in count:
		ids.append(trip.foe_count + i)
		trip.foes.append(Foe.HEALTH[trip.foe_kind])
	trip.foe_ids.append_array(ids)
	trip.foe_count += count
	joined.emit(trip, ids)


## สู้หนึ่งยก
func play(trip: Trip) -> Result:
	trip.seconds += ROUND
	while trip.foe_ids.size() < trip.foes.size():
		trip.foe_ids.append(trip.foe_ids.size())
	var ours := standing(trip)
	for i in ours.size():
		if trip.foes.is_empty():
			break
		var who := ours[i]
		var aim := (i / GANG) % trip.foes.size()
		var power := Battle.damage_of(who) * PACE * ROUND / Battle.STRIKE_TIME
		who.skill_wait = maxf(who.skill_wait - ROUND, 0.0)
		if Heroes.is_hero(who) and who.skill_wait <= 0.0:
			who.skill_wait = Heroes.SKILL_TIME[who.hero]
			_use_skill(trip, who, aim, power)
		elif _rng.randf() < Battle.HIT_CHANCE:
			_hit(trip, who, trip.foe_ids[aim], power, false)
		else:
			struck.emit(trip, who, trip.foe_ids[aim], 0.0, false)
	if trip.foes.size() <= trip.foe_count * BREAKS:
		return Result.WON
	for i in trip.foes.size():
		var id := trip.foe_ids[i]
		if trip.dazed.get(id, 0.0) > 0.0:
			trip.dazed[id] -= ROUND
			continue
		var victim := _victim(trip)
		if victim == null:
			break
		if _rng.randf() >= FOE_HIT:
			bitten.emit(trip, id, victim, 0.0)
			continue
		var power := Heroes.soften(victim, Foe.DAMAGE[trip.foe_kind] * PACE * ROUND / Foe.STRIKE_TIME[trip.foe_kind])
		victim.health = maxf(victim.health - power, 0.0)
		_memories.record(victim, Memories.Kind.WOUNDED if victim.health > 0.0 else Memories.Kind.FELL, Foe.NAMES[trip.foe_kind])
		bitten.emit(trip, id, victim, power)
		if potions:
			potions.heal(victim)
	trip.taunt_left = maxf(trip.taunt_left - ROUND, 0.0)
	return Result.LOST if standing(trip).is_empty() else Result.GOING


static func is_back(who: Villager) -> bool:
	return Battle.reach_of(who) > FRONT_REACH


## คนที่ยังสู้ไหว คนเจ็บหนักถอยไปข้างหลังเอง
static func standing(trip: Trip) -> Array[Villager]:
	return trip.members.filter(func(who: Villager) -> bool: return who.health > _give_up(who))


## เทียบกำลังสองฝ่าย มากกว่า 1 คือเราได้เปรียบ
static func odds(people: Array[Villager], kind: Foe.Kind, many: int) -> float:
	if people.is_empty() or many <= 0:
		return 0.0
	var crowd := maxi(roundi(many * CROWD_SHARE), 1)
	var force := 0.0
	var toughness := 0.0
	var healing := 0.0
	var daze := 0.0
	for who in people:
		force += _force_of(who, crowd)
		toughness += (maxf(who.health - _give_up(who), 0.0) + Potions.reserve(who)) / Heroes.soften(who, 1.0)
		if who.hero == Heroes.Kind.HEALER:
			healing += Heroes.HEAL * Heroes.power_of(who) / _skill_time(who) * minf(people.size(), 4.0) * 0.5
		elif who.hero == Heroes.Kind.HAMMER:
			daze += ROUND / _skill_time(who) * minf(4.0, crowd) / crowd
	var mass := many * Foe.HEALTH[kind] * (1.0 - BREAKS)
	toughness += healing * mass / force
	return force * toughness / (many * Foe.DAMAGE[kind] * FOE_HIT / Foe.STRIKE_TIME[kind] * maxf(1.0 - daze, 0.4) * mass)


## แรงต่อวินาทีเฉลี่ย รวมความสามารถของฮีโร่
static func _force_of(who: Villager, crowd: int) -> float:
	var power := Battle.damage_of(who) / Battle.STRIKE_TIME
	if not Heroes.is_hero(who):
		return power * Battle.HIT_CHANCE
	var skill: Array = SKILLS[who.hero]
	var burst: float = skill[0] + skill[1] * mini(skill[2], crowd - 1)
	return power * (Battle.HIT_CHANCE + maxf(burst - Battle.HIT_CHANCE, 0.0) * ROUND / _skill_time(who))


## ใช้ความสามารถได้ตอนเริ่มยกเท่านั้น
static func _skill_time(who: Villager) -> float:
	return ceilf(Heroes.SKILL_TIME[who.hero] / ROUND) * ROUND


static func _give_up(who: Villager) -> float:
	return Battle.BRAVE_GIVE_UP if Battle.is_brave(who) or Heroes.is_hero(who) else Battle.GIVE_UP


func _use_skill(trip: Trip, who: Villager, aim: int, power: float) -> void:
	used_skill.emit(trip, who)
	var skill: Array = SKILLS[who.hero]
	var hit: Array[int] = [trip.foe_ids[aim]]
	for i in mini(skill[2], trip.foes.size() - 1):
		hit.append(trip.foe_ids[(aim + 1 + i) % trip.foes.size()])
	match who.hero:
		Heroes.Kind.HAMMER:
			for id in hit:
				trip.dazed[id] = ROUND
		Heroes.Kind.GUARDIAN:
			trip.taunted_by = who.id
			trip.taunt_left = TAUNT_SECONDS
		Heroes.Kind.HEALER:
			for other in trip.able():
				other.health = minf(other.health + Heroes.HEAL * PACE * Heroes.power_of(who), 1.0)
		Heroes.Kind.REAPER:
			who.health = minf(who.health + Heroes.REAP_HEAL * PACE * hit.size(), 1.0)
	for i in hit.size():
		_hit(trip, who, hit[i], power * (skill[0] if i == 0 else skill[1]), true)


func _hit(trip: Trip, who: Villager, id: int, power: float, by_skill: bool) -> void:
	var at := trip.foe_ids.find(id)
	trip.foes[at] -= power
	trip.valor[who.id] = trip.valor.get(who.id, 0.0) + Heroes.FIGHT_VALOR * PACE
	struck.emit(trip, who, id, power, by_skill)
	if trip.foes[at] > 0.0:
		return
	trip.foes.remove_at(at)
	trip.foe_ids.remove_at(at)
	trip.valor[who.id] += Heroes.FELL_VALOR
	trip.felled[who.id] = trip.felled.get(who.id, 0) + 1
	who.deeds[Battle.Deed.FELLED] = who.deeds.get(Battle.Deed.FELLED, 0) + 1
	_memories.record(who, Memories.Kind.FELLED, Foe.NAMES[trip.foe_kind])
	if guild:
		guild.reward(who, trip.foe_kind)
	felled.emit(trip, id)


## ผู้พิทักษ์ที่ท้าอยู่รับแทนทุกคน ไม่อย่างนั้นแนวหน้ารับก่อน
func _victim(trip: Trip) -> Villager:
	var ours := standing(trip)
	if ours.is_empty():
		return null
	if trip.taunt_left > 0.0:
		for who in ours:
			if who.id == trip.taunted_by:
				return who
	var front := ours.filter(func(who: Villager) -> bool: return not is_back(who))
	if front.is_empty() or _rng.randf() < SLIP:
		front = ours
	return front[_rng.randi_range(0, front.size() - 1)]
