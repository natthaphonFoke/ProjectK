class_name Migration
extends RefCounted
## คนที่อยากย้ายเข้าหมู่บ้าน มาทีละคนเมื่อมีบ้านว่างและอาหารพอ ผู้เล่นเลือกรับหรือปฏิเสธ

signal newcomers_changed

enum Blocker { NONE, NO_HOUSING, NO_FOOD, CROWDED }

const INTERVAL_MIN := 40.0
const INTERVAL_MAX := 80.0
## วินาทีที่ผู้มาขออยู่รอคำตอบ
const PATIENCE := 60.0
## ถ้าคนเหลือน้อยกว่านี้ จะมีคนมาแม้อาหารไม่พอ เพื่อให้หมู่บ้านที่เกือบร้างฟื้นได้
const PIONEER_POPULATION := 5
const COMMON_SKILL := Vector2i(1, 4)
const EXPERT_SKILL := Vector2i(5, 7)
const EXPERT_CHANCE := 0.12
const NAMES: Array[String] = [
	"บุญ", "แก้ว", "ทองดี", "มะลิ", "สิงห์", "จันทร์", "เพชร", "ดาว", "ขาม", "พิกุล",
	"คำ", "อิน", "แสง", "ปราง", "เมฆ", "ฟ้า", "ภูผา", "ลำดวน", "ชบา", "กล้า",
	"หาญ", "มั่น", "ศรี", "นวล", "ทอง", "เงิน", "ไผ่", "สน", "ตาล", "บัว",
	"จำปา", "พลอย", "หยก", "เดือน", "ตะวัน", "น้ำผึ้ง", "ยอด", "ขวัญ", "สาย", "ธาร",
]

## จำคนใหม่ที่เจ้าเมืองยังไม่ได้ดูไว้ไม่เกินเท่านี้
const MOST_NEW := 8

## หมายเลขคนใหม่ที่เจ้าเมืองยังไม่ได้ดู เก่าสุดก่อน
var newcomers: Array[int] = []
## เปิดแล้วรับทุกคนทันทีโดยไม่ถาม
var auto_accept := false
## null ถ้าไม่มีใครรออยู่
var applicant: Applicant
## บอกว่ามีฮีโร่พเนจรสนใจเมืองหรือไม่ คืนอาชีพหรือ -1
var find_hero: Callable
## ที่ว่างให้เช่าที่คนใหม่มากางเต็นท์ได้ (Leases)
var leases: Leases
var _town: Town
var _rng: RandomNumberGenerator
var _next_arrival := 0.0
## หมู่บ้านใหญ่มีคนรู้จักมาก จึงมีคนมาบ่อยขึ้น
const KNOWN_AT := 40.0
var attention: Attention


func _init(town: Town, rng: RandomNumberGenerator) -> void:
	_town = town
	_rng = rng
	_schedule()


## คืนผู้ที่ถูกรับเข้าหมู่บ้านอัตโนมัติใน tick นี้ หรือ null
## กลางคืนไม่มีใครเดินทาง คนที่ถึงกำหนดมาจะมาตอนเช้า
func tick(delta: float, villagers: Array[Villager], is_late := false) -> Applicant:
	if applicant:
		applicant.patience -= delta * (attention.pace(Attention.Topic.GUEST, PATIENCE) if attention else 1.0)
		if auto_accept:
			return accept()
		if applicant.patience <= 0.0:
			refuse()
	elif blocker(villagers.size()) == Blocker.NONE:
		_next_arrival -= delta * (1.0 + villagers.size() / KNOWN_AT)
		if _next_arrival <= 0.0 and not is_late:
			applicant = _create_applicant(villagers)
	return null


func accept() -> Applicant:
	var accepted := applicant
	refuse()
	return accepted


func refuse() -> void:
	applicant = null
	_schedule()


func note_newcomer(id: int) -> void:
	newcomers.append(id)
	if newcomers.size() > MOST_NEW:
		newcomers.pop_front()
	newcomers_changed.emit()


## เจ้าเมืองดูคนใหม่ครบแล้ว
func greet_all() -> void:
	newcomers.clear()
	newcomers_changed.emit()


func housing() -> int:
	return Housing.total(_town) + (leases.room() if leases else 0)


## เหตุผลที่ยังไม่มีใครมา
func blocker(population: int) -> Blocker:
	if population >= Eras.CROWD[_town.era]:
		return Blocker.CROWDED
	if population >= housing():
		return Blocker.NO_HOUSING
	if population >= PIONEER_POPULATION and _town.stock.food() < Needs.MEAL * (population + 1):
		return Blocker.NO_FOOD
	return Blocker.NONE


func to_data() -> Dictionary:
	var waiting := {}
	if applicant:
		waiting = {"name": applicant.name, "practice": applicant.practice.duplicate(), "traits": applicant.traits.duplicate(), "patience": applicant.patience, "hero": applicant.hero}
	return {"auto_accept": auto_accept, "next_arrival": _next_arrival, "applicant": waiting, "newcomers": newcomers.duplicate()}


func load_data(data: Dictionary) -> void:
	auto_accept = data.auto_accept
	_next_arrival = data.next_arrival
	newcomers.assign(data.get("newcomers", []))
	applicant = null
	if not data.applicant.is_empty():
		applicant = Applicant.new()
		applicant.name = data.applicant.name
		applicant.practice.assign(data.applicant.practice)
		applicant.traits.assign(data.applicant.get("traits", Traits.for_id(hash(applicant.name))))
		applicant.patience = data.applicant.patience
		applicant.hero = data.applicant.get("hero", -1)


func _schedule() -> void:
	_next_arrival = _rng.randf_range(INTERVAL_MIN, INTERVAL_MAX)


## คนแปลกหน้าหนึ่งคนที่ไม่ได้มาขออยู่ตามปกติ
func stranger(villagers: Array[Villager]) -> Applicant:
	var person := _create_applicant(villagers)
	person.hero = -1
	return person


func _create_applicant(villagers: Array[Villager]) -> Applicant:
	var person := Applicant.new()
	person.name = _unused_name(villagers)
	person.patience = PATIENCE
	# ช่างฝีมือมาเมื่อเมืองมีโรงงานให้ทำ
	var skill := _rng.randi_range(0, (Skills.Kind.size() if Crafts.has_workshop(_town) else Skills.GATHERING) - 1)
	var levels := EXPERT_SKILL if _rng.randf() < EXPERT_CHANCE else COMMON_SKILL
	person.practice[skill] = Skills.rounds_for(_rng.randi_range(levels.x, levels.y))
	person.traits = Traits.pick(_rng)
	if find_hero:
		person.hero = find_hero.call()
		if person.hero != -1 and Traits.Kind.TIMID in person.traits:
			person.traits[person.traits.find(Traits.Kind.TIMID)] = Traits.Kind.BRAVE
	return person


## ชื่อไม่ซ้ำกับคนที่อยู่ ถ้าใช้ครบทุกชื่อแล้วจะเติมเลข
func _unused_name(villagers: Array[Villager]) -> String:
	var used: Dictionary[String, bool] = {}
	for villager in villagers:
		used[villager.name] = true
	var suffix := ""
	var number := 1
	while true:
		var free: Array[String] = []
		for candidate in NAMES:
			if not used.has(candidate + suffix):
				free.append(candidate + suffix)
		if not free.is_empty():
			return free[_rng.randi_range(0, free.size() - 1)]
		number += 1
		suffix = " %d" % number
	return ""


class Applicant:
	## อาชีพถ้าเป็นฮีโร่พเนจร (Heroes.Kind)
	var hero := -1
	var name: String
	var practice: Dictionary[int, int] = {}
	var traits: Array[int] = []
	var patience: float
