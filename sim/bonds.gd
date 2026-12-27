class_name Bonds
extends RefCounted
## ความสัมพันธ์ระหว่างสองคน -1 ไม่ถูกกัน ถึง 1 สนิทที่สุด เกิดจากเวลาที่อยู่ด้วยกันและนิสัยที่เข้ากัน

const FRIEND := 0.35
const CLOSE := 0.7
const RIVAL := -0.25
## ความสนิทที่เพิ่มต่อวินาทีเมื่อนั่งหรือกินด้วยกัน และเมื่อทำงานข้างกัน
const TOGETHER_SPEED := 0.006
const WORK_SPEED := 0.0007
const COURT_SHARE := 0.6
## ทำงานห่างกันไม่เกินนี้ถือว่าอยู่ข้างกัน หน่วยเป็นช่อง
const WORK_DISTANCE := 3.0
## นิสัยเหมือนกันเข้ากันง่ายขึ้น นิสัยตรงข้ามขัดกัน
const SAME_TRAIT := 0.6
const OPPOSITE_TRAIT := 0.9
const CHECK_TICKS := 50
## ไม่ได้พบกันแล้วห่างกันไปวันละเท่านี้
const FADE_PER_DAY := 0.05

var _town: Town
var _neighbors: Neighbors
var _villagers: Array[Villager]
var _memories: Memories
## หมายเลขสองคน น้อยก่อนมาก
var _bonds: Dictionary[Vector2i, float] = {}


func _init(town: Town, neighbors: Neighbors, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_neighbors = neighbors
	_villagers = villagers
	_memories = memories


func between(a: Villager, b: Villager) -> float:
	return _bonds.get(_key(a, b), 0.0)


## คนที่ความสัมพันธ์ถึงระดับ least สนิทที่สุดก่อน
func friends_of(villager: Villager, least := FRIEND) -> Array[Villager]:
	var found := _villagers.filter(func(other: Villager) -> bool: return other != villager and between(villager, other) >= least)
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return between(villager, a) > between(villager, b))
	return found


func rivals_of(villager: Villager) -> Array[Villager]:
	return _villagers.filter(func(other: Villager) -> bool: return other != villager and between(villager, other) <= RIVAL)


## เรื่องใหญ่ที่ทำให้สนิทกันทันที เช่น ช่วยชีวิต
func bring_closer(a: Villager, b: Villager, amount: float) -> void:
	_bonds[_key(a, b)] = clampf(between(a, b) + amount, -1.0, 1.0)


## ขัดใจกัน มากเข้าก็กลายเป็นไม่ถูกกัน
func strain(a: Villager, b: Villager, amount: float) -> void:
	_grow(a, b, -amount)


## อยู่ด้วยกันครั้งหนึ่ง สนิทขึ้นตามนิสัยที่เข้ากัน
func meet(a: Villager, b: Villager, amount: float) -> void:
	_grow(a, b, amount * harmony(a, b))


## เรียกทุก CHECK_TICKS
func update() -> void:
	var seconds := CHECK_TICKS * Simulation.STEP
	for yard in _town.yards:
		_meet(_neighbors.people_at(yard), TOGETHER_SPEED * seconds, INF)
	# นั่งคุยกันรอบบ่อน้ำ ต้นไม้ หรือโต๊ะในลานเดียวกัน
	var sitting: Dictionary[Courts.Court, Array] = {}
	for villager in _villagers:
		if villager.task == Villager.Task.SIT:
			var court := _town.courts().court_of_seat(villager.work_cell)
			if court:
				sitting.get_or_add(court, []).append(villager)
	for court in sitting:
		var people: Array[Villager] = []
		people.assign(sitting[court])
		_meet(people, TOGETHER_SPEED * COURT_SHARE * seconds, INF)
	_meet(_villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.GATHER), WORK_SPEED * seconds, WORK_DISTANCE)


## เรียกวันละครั้ง
func fade() -> void:
	for pair: Vector2i in _bonds.keys():
		_bonds[pair] *= 1.0 - FADE_PER_DAY
		if absf(_bonds[pair]) < 0.01:
			_bonds.erase(pair)


func forget(villager: Villager) -> void:
	for pair: Vector2i in _bonds.keys():
		if pair.x == villager.id or pair.y == villager.id:
			_bonds.erase(pair)


## 1 คือธรรมดา ติดลบคือยิ่งอยู่ด้วยกันยิ่งขัดใจ
static func harmony(a: Villager, b: Villager) -> float:
	var result := 1.0
	for kind in a.traits:
		if kind in b.traits:
			result += SAME_TRAIT
		elif Traits.opposite(kind) in b.traits:
			result -= OPPOSITE_TRAIT
	return result


func to_data() -> Dictionary:
	return _bonds.duplicate()


func load_data(data: Dictionary) -> void:
	_bonds.assign(data)


func _meet(people: Array[Villager], amount: float, reach: float) -> void:
	for i in people.size():
		for j in range(i + 1, people.size()):
			if people[i].position.distance_to(people[j].position) <= reach:
				_grow(people[i], people[j], amount * harmony(people[i], people[j]))


func _grow(a: Villager, b: Villager, amount: float) -> void:
	var before := between(a, b)
	# ยิ่งสนิทยิ่งเพิ่มช้า
	var after := clampf(before + amount * (1.0 - absf(before) * 0.6), -1.0, 1.0)
	_bonds[_key(a, b)] = after
	var kind := -1
	if before < FRIEND and after >= FRIEND:
		kind = Memories.Kind.MADE_FRIEND
	elif before > RIVAL and after <= RIVAL:
		kind = Memories.Kind.QUARREL
	if kind != -1:
		_memories.record(a, kind, b.name)
		_memories.record(b, kind, a.name)


static func _key(a: Villager, b: Villager) -> Vector2i:
	return Vector2i(mini(a.id, b.id), maxi(a.id, b.id))
