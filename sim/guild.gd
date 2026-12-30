class_name Guild
extends RefCounted
## กิลด์นักผจญภัย: คนกล้าเดินไปจ่ายค่าสมัครเองที่หอกิลด์ ล้มศัตรูแล้วได้เงินรางวัล ผลงานมากขึ้นได้ตราดีขึ้น
## ระดับและผลงานอยู่ในตัวคน (Villager.rank, glory) หอกิลด์ปิดอยู่ก็ไม่หาย แต่ไม่ได้เงินรางวัล

signal joined(villager: Villager)
signal ranked(villager: Villager)

const RANKS: Array[String] = ["ตราไม้", "ตราทองแดง", "ตราเงิน", "ตราทอง"]
## ผลงานที่ต้องมีของแต่ละตรา
const GLORY: Array[float] = [0.0, 6.0, 18.0, 40.0]
const FEE := 5
## เงินรางวัลต่อหนึ่งตัว ตราสูงขึ้นได้เพิ่มเท่านี้
const BOUNTY: Dictionary[int, int] = {Foe.Kind.WOLF: 1, Foe.Kind.BANDIT: 2, Foe.Kind.GOBLIN: 1, Foe.Kind.THIEF: 1, Foe.Kind.OGRE: 5}
const RANK_COINS: Array[int] = [0, 1, 1, 2]
## ผลงานจากการล้มศัตรู ช่วยชีวิต เป็นยอดนักสู้ และชนะดวล
const FELL_GLORY := 1.0
const OGRE_GLORY := 4.0
const SAVE_GLORY := 2.0
const CHAMPION_GLORY := 3.0
const DUEL_GLORY := 4.0
const HOURS := Vector2(8.0, 17.5)
const JOIN_CHANCE := 0.4
const SIGN_SECONDS := 6.0
const TASKS: Array[Villager.Task] = [Villager.Task.JOIN_GUILD]

var enabled := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.battle.saved.connect(func(_saved: Villager, helper: Villager) -> void: credit(helper, SAVE_GLORY))


static func is_member(villager: Villager) -> bool:
	return villager.rank >= 0


## หอกิลด์ที่สร้างเสร็จและมีทางไปถึง
func hall() -> Building:
	if enabled:
		for building: Building in _sim.town.buildings.values():
			if building.type == BuildingTypes.GUILD_HALL and building.connected and building.is_done():
				return building
	return null


func members() -> Array[Villager]:
	var found := _sim.residents().filter(is_member)
	found.sort_custom(func(a: Villager, b: Villager) -> bool: return a.glory > b.glory if a.glory != b.glory else a.id < b.id)
	return found


## เรียกตอนว่าง เงินค่าฝึกและเงินที่เก็บซื้อเกราะต้องเหลือก่อน
func seek(villager: Villager, hour: float) -> bool:
	if not enabled or is_member(villager) or hour < HOURS.x or hour >= HOURS.y or not Fitness.is_fighter(villager) \
			or villager.health < Battle.HEALED or _luck(villager, 51) >= JOIN_CHANCE or _sim.fitness.is_saving(villager) \
			or _sim.fitness.spare_of(villager) < FEE + Fitness.fee_of(villager, Fitness.focus_of(villager)) or hall() == null:
		return false
	return _sim.shops.go_near(villager, BuildingTypes.GUILD_HALL, Villager.Task.JOIN_GUILD, SIGN_SECONDS)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.cell() != villager.work_cell or not _sim.town.buildings.has(villager.work_building):
		villager.drop_task()
		return
	villager.work_left -= delta
	if villager.work_left > 0.0:
		return
	if not is_member(villager) and villager.purse >= FEE:
		villager.purse -= FEE
		_sim.shops.take_coins(BuildingTypes.GUILD_HALL, villager, FEE)
		villager.rank = _rank_for(villager.glory)
		_sim.memories.record(villager, Memories.Kind.JOINED_GUILD)
		joined.emit(villager)
	villager.drop_task()


## ล้มศัตรูได้ ทั้งในเมืองและนอกเมือง เรียกจาก Battle และ Skirmish
func reward(villager: Villager, kind: Foe.Kind) -> void:
	if not is_member(villager) or hall() == null:
		return
	villager.purse += bounty_of(villager, kind)
	credit(villager, OGRE_GLORY if kind == Foe.Kind.OGRE else FELL_GLORY)


static func bounty_of(villager: Villager, kind: Foe.Kind) -> int:
	return BOUNTY.get(kind, 1) + RANK_COINS[villager.rank]


## ผลงานเพิ่ม ถึงขั้นแล้วได้ตราใหม่
func credit(villager: Villager, glory: float) -> void:
	if not enabled or not is_member(villager) or hall() == null:
		return
	villager.glory += glory
	var rank := _rank_for(villager.glory)
	if rank > villager.rank:
		villager.rank = rank
		_sim.memories.record(villager, Memories.Kind.RANKED, RANKS[rank])
		ranked.emit(villager)


## ผลงานที่ยังขาดก่อนได้ตราถัดไป 0 ถ้าสูงสุดแล้ว
static func short_of(villager: Villager) -> int:
	return ceili(GLORY[villager.rank + 1] - villager.glory) if villager.rank + 1 < GLORY.size() else 0


func drop_cancelled() -> void:
	for villager in _sim.villagers:
		if villager.task in TASKS and not _sim.town.buildings.has(villager.work_building):
			villager.drop_task()


func to_data() -> Dictionary:
	return {"enabled": enabled}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)


static func _rank_for(glory: float) -> int:
	var rank := 0
	while rank + 1 < GLORY.size() and glory >= GLORY[rank + 1]:
		rank += 1
	return rank


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Fitness
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, villager.id, salt)) % 10007) / 10007.0
