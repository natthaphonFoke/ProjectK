class_name Sagas
extends RefCounted
## แยกภัยเล็กกับศึกใหญ่ จำว่าใครทำอะไรในศึก เลือกยอดนักสู้ และเขียนเรื่องลงพงศาวดาร

## ภัยเล็กที่บานปลายเพราะมีคนล้ม
signal grew(who: Villager)

## พลังชีวิตรวมของผู้บุกรุกตั้งแต่นี้เป็นศึกใหญ่ ยักษ์ตัวเดียวก็ถึง
const BIG := 5.0
## คะแนนของยอดนักสู้: ล้มหนึ่งตัว ช่วยหนึ่งคน และรับแรงแทนเพื่อน เทียบกับแรงที่ตีได้
const FELL_SCORE := 1.0
const SAVE_SCORE := 2.0
const SOAK_SCORE := 1.5
## ประสบการณ์ของฮีโร่ที่ได้เป็นยอดนักสู้
const VALOR := 6.0

var enabled := false
## ศึกที่กำลังสู้อยู่เป็นศึกใหญ่
var is_big := false
## เรื่องและยอดนักสู้ของการบุกครั้งล่าสุดที่จบไป ว่างถ้าเป็นภัยเล็ก
var last: Dictionary = {}
var champion: Villager
## ชนิดที่เมืองเคยสู้แล้ว ครั้งแรกเป็นเรื่องใหญ่เสมอ
var _met: Dictionary[int, bool] = {}
var _is_first := false
var _foes: Dictionary[int, int] = {}
var _side := ""
var _began := 0
## หมายเลขคน -> แรงที่ตีได้ จำนวนที่ล้ม คนที่ช่วย แรงที่รับ
var _tally: Dictionary[int, Dictionary] = {}
var _fallen: Array[String] = []
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.started.connect(_on_started)
	sim.raids.ended.connect(_on_ended)
	sim.battle.fell.connect(_on_fell)
	sim.battle.saved.connect(func(_saved: Villager, helper: Villager) -> void:
		if _is_open():
			_line(helper).saved += 1)


## ฝูงขนาดนี้เป็นศึกใหญ่ไหม หัวขโมยไม่ใช่ศึก
func is_big_pack(kind: Foe.Kind, count: int) -> bool:
	return kind != Foe.Kind.THIEF and (not _met.has(kind) or _weight({kind: count}) >= BIG)


# ===== เรียกโดย Battle

## ก่อนตีถูก เพราะศึกอาจจบทันทีที่ตัวสุดท้ายล้ม
func hit(who: Villager, enemy: Foe, power: float) -> void:
	if _is_open():
		var line := _line(who)
		line.damage += minf(power, enemy.health)
		line.felled += int(power >= enemy.health)


func took(who: Villager, damage: float) -> void:
	if _is_open():
		_line(who).soaked += damage


# ===== เรื่องของศึก

## เรื่องของทีมที่ชนะนอกเมือง ว่างถ้าเป็นฝูงเล็ก
func of_trip(trip: Trip) -> Dictionary:
	var is_lair := trip.kind == Trip.Kind.FIGHT
	if not enabled or not (is_lair or is_big_pack(trip.foe_kind, trip.foe_count)):
		if enabled:
			_met[trip.foe_kind] = true
		return {}
	var tally: Dictionary[int, Dictionary] = {}
	for who in trip.members:
		var felled: int = trip.felled.get(who.id, 0)
		var fought := maxf(trip.valor.get(who.id, 0.0) - felled * Heroes.FELL_VALOR, 0.0) / (Heroes.FIGHT_VALOR * Skirmish.PACE)
		tally[who.id] = {"damage": fought * Battle.damage_of(who) * Skirmish.PACE, "felled": felled, "saved": 0,
			"soaked": maxf(trip.before.get(who.id, who.health) - who.health, 0.0)}
	var story := _tell({trip.foe_kind: trip.foe_count}, trip.members, tally)
	story.where = Region.NAMES[trip.place] if is_lair else "ที่พักนอกหมู่บ้าน"
	story.beaten = trip.felled.values().reduce(func(sum: int, many: int) -> int: return sum + many, 0)
	story.fallen = trip.fallen().map(func(who: Villager) -> String: return who.name)
	story.won = true
	return story


static func title(story: Dictionary) -> String:
	if story.get("siege", false):
		return "ศึกปราสาท"
	var enemy := foes_text(story.foes)
	if story.get("where", ""):
		return "ยกทีมไปสู้%s" % enemy
	return "เจอ%sครั้งแรก" % enemy if story.first else "ศึก%s" % enemy


## หนึ่งถึงสามประโยค ไม่รวมยอดนักสู้
static func body(story: Dictionary) -> String:
	var parts := PackedStringArray()
	if story.get("where", ""):
		parts.append("สู้กันที่%s ทีม %d คน" % [story.where, story.fighters])
	else:
		parts.append("%sบุกมาทาง%s %s" % [foes_text(story.foes) + " " if story.get("siege", false) else "", story.side, story.when])
		if story.fighters > 0:
			parts.append("ออกไปสู้ %d คน" % story.fighters)
	parts.append("ล้มได้ %d" % story.beaten if story.beaten > 0 else "ล้มไม่ได้เลย")
	if not story.lost.is_empty():
		parts.append("เสีย%s" % " ".join(story.lost.keys().map(func(goods: int) -> String: return "%s %d" % [Goods.NAMES[goods], story.lost[goods]])))
	if not story.fallen.is_empty():
		parts.append("%s บาดเจ็บสาหัส" % names_text(story.fallen))
	elif story.won:
		parts.append("ไม่มีใครบาดเจ็บหนัก")
	return "  ".join(parts)


## ยอดนักสู้ทำอะไรไว้
static func feat(story: Dictionary) -> String:
	var parts := PackedStringArray()
	if story.champion.felled > 0:
		parts.append("ล้มได้ %d" % story.champion.felled)
	if story.champion.saved > 0:
		parts.append("ช่วยชีวิต %d คน" % story.champion.saved)
	if parts.is_empty():
		parts.append("สู้หนักที่สุด")
	return " ".join(parts)


static func foes_text(foes: Dictionary) -> String:
	return " ".join(foes.keys().map(func(kind: int) -> String: return Foe.many(kind, foes[kind])))


static func names_text(names: Array, most := 3) -> String:
	return ", ".join(names.slice(0, most)) + (" และอีก %d คน" % (names.size() - most) if names.size() > most else "")


static func side_of(cell: Vector2i, middle: Vector2i) -> String:
	var way := Vector2(cell - middle)
	if absf(way.x) > absf(way.y):
		return "ทิศตะวันออก" if way.x > 0.0 else "ทิศตะวันตก"
	return "ทิศใต้" if way.y > 0.0 else "ทิศเหนือ"


static func when(hour: float) -> String:
	return "กลางดึก" if hour < 4.5 or hour >= 22.0 else "ตอนเช้า" if hour < 11.0 else "ตอนบ่าย" if hour < 17.0 else "ตอนค่ำ"


func met() -> Array:
	return _met.keys()


## คนที่ย้ายเมืองยังจำศัตรูเก่าได้
func remember(kinds: Array) -> void:
	for kind: int in kinds:
		_met[kind] = true


func to_data() -> Dictionary:
	return {"enabled": enabled, "is_big": is_big, "first": _is_first, "met": _met.keys(), "foes": _foes.duplicate(), "side": _side, "began": _began,
		"tally": _tally.duplicate(true), "fallen": _fallen.duplicate()}


## ไฟล์เก่าดูจากพงศาวดารว่าเคยเจอชนิดไหนแล้ว เรียกหลังโหลดพงศาวดาร
func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	is_big = data.get("is_big", false)
	_is_first = data.get("first", false)
	_foes.assign(data.get("foes", {}))
	_side = data.get("side", "")
	_began = data.get("began", 0)
	_tally.assign(data.get("tally", {}))
	_fallen.assign(data.get("fallen", []))
	_met.clear()
	remember(data.get("met", _seen_before()))


func _seen_before() -> Array:
	return Foe.Kind.values().filter(func(kind: int) -> bool:
		return _sim.chronicle.entries.any(func(entry: Dictionary) -> bool:
			return entry.kind in Chronicle.SMALL and String(entry.who).begins_with(Foe.NAMES[kind])))


func _is_open() -> bool:
	return enabled and not _foes.is_empty()


func _line(who: Villager) -> Dictionary:
	if not _tally.has(who.id):
		_tally[who.id] = {"damage": 0.0, "felled": 0, "saved": 0, "soaked": 0.0}
	return _tally[who.id]


static func _weight(foes: Dictionary) -> float:
	var sum := 0.0
	for kind: int in foes:
		sum += foes[kind] * Foe.HEALTH[kind]
	# ยักษ์ตัวเดียวก็เป็นศึกใหญ่
	return maxf(sum, BIG if foes.has(Foe.Kind.OGRE) else 0.0)


func _on_started(kind: Foe.Kind, count: int, from: Vector2i) -> void:
	if not enabled:
		return
	if _foes.is_empty():
		is_big = false
		_is_first = false
		_side = side_of(from, _sim.world.heart)
		_began = _sim.ticks
	_foes[kind] = _foes.get(kind, 0) + count
	_is_first = _is_first or not _met.has(kind)
	is_big = is_big or is_big_pack(kind, count) or _weight(_foes) >= BIG


func _on_fell(who: Villager) -> void:
	if not _is_open():
		return
	if who.name not in _fallen:
		_fallen.append(who.name)
	if not is_big:
		is_big = true
		grew.emit(who)


func _on_ended(_kind: Foe.Kind, beaten: int, lost: Dictionary) -> void:
	last = {}
	champion = null
	if _is_open() and is_big:
		var story := _tell(_foes, _sim.villagers, _tally)
		story.side = _side
		story.when = when(fposmod(Simulation.START_HOUR + _began * Simulation.STEP * 24.0 / Simulation.DAY_SECONDS, 24.0))
		story.beaten = beaten
		story.lost = lost.duplicate()
		story.fallen = _fallen.duplicate()
		story.won = beaten > 0 and lost.is_empty()
		story.first = _is_first
		story.siege = _sim.siege.state == Siege.State.FIGHTING
		last = story
	for kind in _foes:
		_met[kind] = true
	_foes.clear()
	_tally.clear()
	_fallen.clear()
	is_big = false


## เลือกยอดนักสู้และให้รางวัล คนที่ยังอยู่เท่านั้น
func _tell(foes: Dictionary, people: Array[Villager], tally: Dictionary[int, Dictionary]) -> Dictionary:
	var story := {"foes": foes.duplicate(), "first": foes.keys().any(func(kind: int) -> bool: return not _met.has(kind)),
		"fighters": 0, "lost": {}, "fallen": []}
	for kind: int in foes:
		_met[kind] = true
	champion = null
	var best := 0.0
	for who in people:
		if not tally.has(who.id):
			continue
		var line := tally[who.id]
		story.fighters += int(line.damage > 0.0)
		var score: float = line.damage + line.felled * FELL_SCORE + line.saved * SAVE_SCORE
		# คนที่โดนรุมเฉยๆ ไม่ใช่นักสู้
		if score > 0.0:
			score += line.soaked * SOAK_SCORE
		if score > best:
			best = score
			champion = who
	if champion:
		story.champion = {"id": champion.id, "name": champion.name, "felled": tally[champion.id].felled, "saved": tally[champion.id].saved}
		champion.deeds[Battle.Deed.CHAMPION] = champion.deeds.get(Battle.Deed.CHAMPION, 0) + 1
		_sim.memories.record(champion, Memories.Kind.CHAMPION, " ".join(foes.keys().map(func(kind: int) -> String: return Foe.NAMES[kind])))
		_sim.heroes.gain(champion, VALOR)
		_sim.guild.credit(champion, Guild.CHAMPION_GLORY)
	return story
