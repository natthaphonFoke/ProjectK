class_name Elder
extends RefCounted
## หัวหน้าหมู่บ้าน: คนที่คนอื่นสนิทด้วยมากที่สุด ชาวบ้านเลือกกันเองตอนเช้า เจ้าเมืองเปลี่ยนตัวได้
## ข่าวและเรื่องที่ต้องจัดการมาถึงหัวหน้าก่อน แล้วหัวหน้าจึงมาบอกเจ้าเมือง

signal chosen(villager: Villager)

const MIN_PEOPLE := 5
const HOUR := 7.0
const CHECK_TICKS := 50
## อยู่มานานกว่าได้เปรียบเล็กน้อย คนใจดีและปรมาจารย์คนเชื่อถือ
const KIND := 0.6
const MASTER := 0.8
## หัวหน้าอยู่ไกลศาลากลางเกินนี้ (ช่อง) คนแจ้งข่าวไปรอที่ศาลากลางแทน
const REACH := 16.0
## ยืนคุยห่างกันเท่านี้
const TALK_DISTANCE := 1.7

var enabled := false
var head_id := 0
## เจ้าเมืองแต่งตั้งเอง
var is_named := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## หัวหน้าคนปัจจุบัน รวมตอนเดินทางอยู่นอกเมือง คืน null ถ้ายังไม่มี
func head() -> Villager:
	if not enabled or head_id == 0:
		return null
	for who in _sim.residents():
		if who.id == head_id:
			return who
	return null


func is_head(villager: Villager) -> bool:
	return enabled and villager.id == head_id


## เจ้าเมืองเลือกคนอื่น คืน false ถ้าเป็นหัวหน้าอยู่แล้ว
func name_head(villager: Villager) -> bool:
	if not enabled or villager.id == head_id:
		return false
	is_named = true
	_seat(villager)
	return true


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0 or _sim.hour() < HOUR or _sim.villagers.size() < MIN_PEOPLE:
		return
	# เมืองใหม่ยังไม่รู้จักกัน เลือกเช้าวันที่สอง
	if head() == null and _sim.day() > 1:
		is_named = false
		_seat(by_votes()[0])


func _seat(villager: Villager) -> void:
	head_id = villager.id
	chosen.emit(villager)


## คนที่ชาวบ้านอยากให้เป็นหัวหน้า มากที่สุดก่อน
func by_votes() -> Array[Villager]:
	var score: Dictionary[int, float] = {}
	for who in _sim.villagers:
		score[who.id] = KIND * float(Traits.Kind.KIND in who.traits) + MASTER * float(who.is_master) - 0.001 * who.id
		for friend in _sim.bonds.friends_of(who):
			score[who.id] += _sim.bonds.between(who, friend)
	var found: Array[Villager] = _sim.villagers.duplicate()
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return score[a.id] > score[b.id])
	return found


## ที่ที่ไปหาหัวหน้าได้ตอนนี้ อยู่ไกล หลับ หรือไม่มีหัวหน้า ก็ไปบอกที่ศาลากลาง
func seat() -> Vector2i:
	var office := _sim.pathfinder.in_town(_sim.world.heart + Vector2i(3, 3))
	var who := head()
	if who == null or who.indoors or who not in _sim.villagers or who.position.distance_to(office) > REACH or not _sim.pathfinder.is_reachable(office, who.cell()):
		return office
	return who.cell()


func to_data() -> Dictionary:
	return {"enabled": enabled, "head": head_id, "is_named": is_named}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	head_id = data.get("head", 0)
	is_named = data.get("is_named", false)
