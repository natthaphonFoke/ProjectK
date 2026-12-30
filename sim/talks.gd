class_name Talks
extends RefCounted
## คุยกับชาวบ้าน: คำตอบมาจากเรื่องจริงของคนนั้น (ความจำ งาน บ้าน เพื่อน) ให้กำลังใจได้วันละครั้งต่อคน

enum Topic { TODAY, WORK, HOME, PEOPLE }

const ASKS: Array[String] = ["วันนี้เป็นอย่างไร", "งานไปได้ดีไหม", "บ้านอยู่สบายไหม", "สนิทกับใครบ้าง"]
const THANKS: Array[String] = ["ขอบคุณที่แวะมาคุยด้วย สบายใจขึ้นเยอะเลย", "มีคนฟังแบบนี้ค่อยมีแรงหน่อย", "ไม่คิดว่าจะแวะมาถึงนี่ ดีใจจัง"]
## เกินเท่านี้คือมีเรื่องอยากคุยจริงๆ
const PRESSING := 1.0

## สิ่งที่เจอระหว่างเดิน ตั้งโดย Simulation
var notices: Notices
var _town: Town
var _memories: Memories
var _bonds: Bonds
var _minds: Minds
var _surroundings: Surroundings
var _villagers: Array[Villager]


func _init(town: Town, villagers: Array[Villager], memories: Memories, bonds: Bonds, minds: Minds, surroundings: Surroundings) -> void:
	_town = town
	_villagers = villagers
	_memories = memories
	_bonds = bonds
	_minds = minds
	_surroundings = surroundings


## คำแรกที่เขาพูด เรื่องที่หนักใจที่สุดมาก่อน
func greeting(villager: Villager) -> String:
	if Departures.is_considering(villager):
		var worst := _worst(villager)
		return "อยู่ที่นี่แล้วไม่ค่อยมีความสุข%s กำลังคิดว่าจะย้ายไปที่อื่น" % (" เพราะ" + worst if worst else "")
	if villager.hunger >= 1.0:
		return "หิวจนไม่มีแรงแล้ว มีอะไรให้กินบ้างไหม"
	return _minds.thought(villager)


func answer(villager: Villager, topic: Topic) -> String:
	match topic:
		Topic.TODAY:
			return _today(villager)
		Topic.WORK:
			return _work(villager)
		Topic.HOME:
			return _home(villager)
	return _people(villager)


## ให้กำลังใจ คืนคำขอบคุณ ว่างคือวันนี้คุยไปแล้ว
func cheer(villager: Villager) -> String:
	if not can_cheer(villager):
		return ""
	_memories.record(villager, Memories.Kind.TALKED)
	return THANKS[villager.id % THANKS.size()]


func can_cheer(villager: Villager) -> bool:
	var today := Simulation.day_at(_memories.now)
	return not villager.memories.any(func(memory: Dictionary) -> bool:
		return memory.kind == Memories.Kind.TALKED and Simulation.day_at(memory.tick) == today)


## อยากคุยแค่ไหน ใช้เรียงว่าใครควรไปหาก่อน
func urgency(villager: Villager) -> float:
	var need := 1.0 - villager.mood
	if Departures.is_considering(villager):
		need += 2.0
	if villager.mood < Memories.SAD:
		need += 0.6
	if villager.unpaid > 0:
		need += 0.2
	if not can_cheer(villager):
		need -= 0.8
	return need


## คนที่ควรไปหา เรียงจากหนักใจที่สุด
func callers(most: int) -> Array[Villager]:
	var needs: Dictionary[Villager, float] = {}
	for villager in _villagers:
		needs[villager] = urgency(villager)
	var found: Array[Villager] = needs.keys()
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return needs[a] > needs[b] if absf(needs[a] - needs[b]) > 0.02 else a.id < b.id)
	return found.slice(0, most)


func _worst(villager: Villager) -> String:
	for cause in _memories.causes(villager):
		if cause.effect < 0.0:
			return cause.text
	return ""


func _today(villager: Villager) -> String:
	var good := ""
	var bad := _worst(villager)
	for cause in _memories.causes(villager):
		if cause.effect > 0.0 and good.is_empty():
			good = cause.text
	if good and bad:
		return "มีเรื่องดีคือ%s แต่ก็ไม่สบายใจที่%s" % [good, bad]
	if bad:
		return "ไม่ค่อยดีเลย %s" % bad
	return "วันนี้ดีเลย %s" % good if good else "เรื่อยๆ ไม่มีอะไรพิเศษ"


func _work(villager: Villager) -> String:
	if villager.unpaid > 0:
		return "ทำงานไปแล้วแต่ยังไม่ได้ค่าจ้างครบเลย"
	if villager.trade == -1:
		return "ยังไม่มีงานประจำ ใครขาดคนก็ไปช่วย ถนัดใช้%sที่สุด" % Skills.NAMES[villager.gift]
	var skill := villager.best_skill()
	var level := villager.skill_level(skill as Skills.Kind) if skill != -1 else 0
	var feeling: String = ["ยังต้องฝึกอีกเยอะ", "กำลังไปได้ดี", "ไม่มีใครในเมืองทำได้ดีเท่านี้แล้ว"][clampi(level / 4, 0, 2)]
	return "เป็น%sอยู่ ใช้%sได้ระดับ %d %s" % [Jobs.TITLES[villager.trade], Skills.NAMES[skill], level, feeling] if skill != -1 else "เพิ่งเริ่มเป็น%s %s" % [Jobs.TITLES[villager.trade], feeling]


func _home(villager: Villager) -> String:
	var home: Building = _town.buildings.get(villager.home)
	if home == null or home.type != BuildingTypes.COTTAGE:
		return "ยังไม่มีบ้านเป็นของตัวเองเลย อยากมีสักหลัง"
	var complaints := PackedStringArray()
	if _surroundings.level_of(home.id) > 0.0:
		complaints.append(_surroundings.reason_of(home.id))
	if _memories.water and _memories.water.is_short(home.id):
		complaints.append("แถวนี้ไม่มีน้ำใช้ ต้องอดทนเอา")
	if notices and notices.trouble_of(villager):
		complaints.append(notices.trouble_of(villager))
	if complaints:
		return "มีเรื่องอยากบอก %s" % " แล้วก็".join(complaints)
	var cheers := _surroundings.cheers_of(home.id)
	if cheers:
		return "อยู่สบายมาก %s" % Surroundings.CHEER_NAMES[cheers[0]]
	return "ชอบแถวบ้านนะ แต่งไว้สวยดี" if _surroundings.beauty_of(home.id) > 0.0 else "อยู่ได้สบายดี ถ้ามีต้นไม้หรือดอกไม้แถวบ้านก็คงดี"


func _people(villager: Villager) -> String:
	var friends := _bonds.friends_of(villager)
	var rivals := _bonds.rivals_of(villager)
	var words := "ยังไม่มีเพื่อนสนิทเลย"
	if friends:
		words = "สนิทกับ%s" % " และ".join(friends.slice(0, 2).map(func(friend: Villager) -> String: return " " + friend.name))
	if rivals:
		words += " แต่ไม่ค่อยลงรอยกับ %s" % rivals[0].name
	return words
