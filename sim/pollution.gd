class_name Pollution
extends RefCounted
## ควันและฝุ่นลอยตามลม กลิ่นรอบคอกสัตว์ และน้ำเสียไหลลงท้ายน้ำ ส่วนเสียงดังอยู่ใน Surroundings
## คิดใหม่เมื่อเมืองหรือฤดูเปลี่ยน จึงบันทึกแค่ว่าเปิดอยู่ไหม

enum Kind { SMOKE, SMELL, WATER }

const SMOKE: Dictionary[StringName, float] = {
	BuildingTypes.SMITHY: 1.0, BuildingTypes.QUARRY: 0.7, BuildingTypes.MINE: 0.9, BuildingTypes.BAKERY: 0.3}
const SMOKE_REACH := 10.0
## ใกล้กว่านี้โดนควันแม้อยู่เหนือลม
const CLOSE := 2.5
const CLOSE_PART := 0.4
## ทิศที่ทำมุมกับลมน้อยกว่านี้จึงโดน (cos)
const EDGE := 0.60
const CORE := 0.92
const SMELL: Dictionary[StringName, float] = {BuildingTypes.PASTURE: 0.8, BuildingTypes.HUNTER: 0.5}
const SMELL_REACH := 5.0
## ดอกไม้และสวนรอบบ้านกลบกลิ่น
const FRESHENS := 10.0
const FOULS: Array[StringName] = [BuildingTypes.MINE, BuildingTypes.WEAVER, BuildingTypes.SMITHY]
## โรงงานห่างลำธารเท่านี้น้ำเสียยังไหลลงไป และในน้ำกว้างกระจายไปกี่ช่อง
const SPILL := 4.0
const SPREAD := 8
## ลมของแต่ละฤดู ตาม Seasons.Kind หน่วยเป็นช่อง x y
const WINDS: Array[Vector2] = [Vector2(0.93, 0.36), Vector2(0.36, 0.93), Vector2(-0.80, 0.60), Vector2(-0.28, -0.96)]
const WIND_NAMES: Array[String] = ["ทิศตะวันออก", "ทิศใต้", "ทิศตะวันตกเฉียงใต้", "ทิศเหนือ"]
const FELT := 0.10
## ตั้งแต่เท่านี้คนรวมตัวขอให้แก้
const BAD := 0.35
const MOST := 1.4
const SMOKE_MOOD := -0.12
const SMELL_MOOD := -0.08
const WATER_MOOD := -0.09
const REASONS: Array[String] = ["ควันและฝุ่นจาก%sลอยมาถึงบ้าน", "กลิ่นจาก%sลอยมาถึงบ้าน", "น้ำที่ตักมีน้ำเสียจาก%sปน"]

var enabled := false:
	set(on):
		enabled = on
		refresh()
var _sim: Simulation
var _wind := 0
## บ้าน -> {Kind: {level, from}}
var _homes: Dictionary[int, Dictionary] = {}
## จุดน้ำที่เสีย ปัดเป็นช่อง -> โรงงานต้นเหตุ
var _foul: Dictionary[Vector2i, StringName] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


func wind() -> Vector2:
	return WINDS[_wind]


## เรียกทุก tick ลมเปลี่ยนตามฤดู
func tick() -> void:
	if enabled and _sim.ticks % 100 == 0 and _wind != int(_sim.season()):
		refresh()


## เรียกเมื่อเมืองเปลี่ยน ก่อน Water.refresh เพราะคนเลี่ยงไปตักน้ำที่สะอาด
func refresh() -> void:
	_homes.clear()
	_foul.clear()
	if not enabled:
		return
	_wind = int(_sim.season())
	_spill()
	for house: Building in _sim.town.buildings.values():
		if house.type == BuildingTypes.COTTAGE:
			_homes[house.id] = {Kind.SMOKE: _drift(house, SMOKE, true), Kind.SMELL: _drift(house, SMELL, false)}


func level_of(home: int, kind: Kind) -> float:
	if kind == Kind.WATER:
		return 1.0 if enabled and _source_of(home) != &"" else 0.0
	return _homes[home][kind].level if _homes.has(home) else 0.0


## รวมทุกอย่างที่ทำให้ป่วยง่าย 0 คือสะอาด
func harm_of(home: int) -> float:
	return level_of(home, Kind.SMOKE) + level_of(home, Kind.WATER) + level_of(home, Kind.SMELL) * 0.4


func reason_of(home: int, kind: Kind) -> String:
	var from: StringName = _source_of(home) if kind == Kind.WATER else _homes[home][kind].from
	return REASONS[kind] % BuildingTypes.NAMES[from]


## ข้อความและผลต่ออารมณ์ของคนในบ้านนี้
func feelings(home: int) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for kind: Kind in Kind.values():
		var level := level_of(home, kind)
		if level >= FELT:
			found.append({"text": reason_of(home, kind), "effect": [SMOKE_MOOD, SMELL_MOOD, WATER_MOOD][kind] * minf(level, 1.0)})
	return found


func is_foul(water: Vector2) -> bool:
	return _foul.has(Vector2i(water.round()))


func foul_cells() -> Array[Vector2i]:
	return _foul.keys()


## ควันจากโรงงานที่ตั้งตรงนี้ถึงช่อง cell แค่ไหน
func smoke_at(cell: Vector2, from: Vector2, power: float) -> float:
	var away := cell - from
	var far := away.length()
	if far >= SMOKE_REACH:
		return 0.0
	var near := CLOSE_PART if far < CLOSE else 0.0
	var along := smoothstep(EDGE, CORE, away.normalized().dot(wind().normalized())) if far > 0.01 else 1.0
	return power * (1.0 - far / SMOKE_REACH) * maxf(along, near)


func smell_at(cell: Vector2, from: Rect2i, power: float) -> float:
	var near := cell.clamp(Vector2(from.position), Vector2(from.end - Vector2i.ONE))
	return power * maxf(1.0 - cell.distance_to(near) / SMELL_REACH, 0.0)


## บ้านที่จะโดนถ้าตั้งโรงงานตรงนี้
func homes_hit(type: StringName, rect: Rect2i) -> Array[Building]:
	var found: Array[Building] = []
	if not enabled:
		return found
	var middle := Vector2(rect.position) + Vector2(rect.size - Vector2i.ONE) / 2.0
	for house: Building in _sim.town.buildings.values():
		if house.type != BuildingTypes.COTTAGE:
			continue
		var at := house.middle()
		var smoke := smoke_at(at, middle, SMOKE.get(type, 0.0)) * _shade(rect, house.footprint())
		if smoke >= FELT or smell_at(at, rect, SMELL.get(type, 0.0)) >= FELT:
			found.append(house)
	return found


## โรงงานนี้จะทำน้ำเสียไหม
func would_spill(type: StringName, rect: Rect2i) -> bool:
	return enabled and type in FOULS and _spilled_by(rect).size() > 0


## ทุกช่องที่มีมลพิษ ใช้วาดบนพื้น: ช่อง -> {Kind: ระดับ}
func map() -> Dictionary[Vector2i, Dictionary]:
	var found: Dictionary[Vector2i, Dictionary] = {}
	if not enabled:
		return found
	for building: Building in _sim.town.buildings.values():
		if not building.connected or not (SMOKE.has(building.type) or SMELL.has(building.type)):
			continue
		for cell in Town.cells_in(building.footprint().grow(ceili(SMOKE_REACH))):
			if not _sim.world.in_bounds(cell):
				continue
			var smoke := smoke_at(cell, building.middle(), SMOKE.get(building.type, 0.0))
			var smell := smell_at(cell, building.footprint(), SMELL.get(building.type, 0.0))
			for part: Array in [[Kind.SMOKE, smoke], [Kind.SMELL, smell]]:
				if part[1] >= FELT:
					var here: Dictionary = found.get_or_add(cell, {})
					here[part[0]] = minf(here.get(part[0], 0.0) + part[1], MOST)
	for cell in _foul:
		(found.get_or_add(cell, {}) as Dictionary)[Kind.WATER] = 1.0
	return found


## บ้านที่ควันหนักสุดกับโรงงานต้นเหตุ [Building, Building] ว่างถ้าไม่มีบ้านไหนหนัก
func worst() -> Array[Building]:
	var home: Building = null
	var most := BAD
	for id in _homes:
		if level_of(id, Kind.SMOKE) >= most and _sim.town.buildings.has(id):
			most = level_of(id, Kind.SMOKE)
			home = _sim.town.buildings[id]
	if home == null:
		return []
	var best: Building = null
	for other: Building in _sim.town.buildings.values():
		if other.connected and other.type == _homes[home.id][Kind.SMOKE].from and (best == null or other.middle().distance_to(home.middle()) < best.middle().distance_to(home.middle())):
			best = other
	return [home, best]


## ช่องที่ปลูกต้นไม้กั้นระหว่างบ้านกับโรงงานได้
func screen_cells(home: Building, factory: Building) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var from := factory.middle()
	var way := home.middle() - from
	for i in range(1, ceili(way.length())):
		var on := from + way.normalized() * i
		for side in [0.0, 1.0, -1.0]:
			var cell := Vector2i((on + way.normalized().orthogonal() * side).round())
			if cell not in found and _sim.groves.can_plant(cell):
				found.append(cell)
	return found


func to_data() -> Dictionary:
	return {"enabled": enabled}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)


func _drift(house: Building, powers: Dictionary[StringName, float], is_smoke: bool) -> Dictionary:
	var total := 0.0
	var most := 0.0
	var from := &""
	for other: Building in _sim.town.buildings.values():
		if not other.connected or not powers.has(other.type):
			continue
		var level := smoke_at(house.middle(), other.middle(), powers[other.type]) if is_smoke else smell_at(house.middle(), other.footprint(), powers[other.type])
		if level <= 0.0:
			continue
		level *= _shade(other.footprint(), house.footprint()) if is_smoke else 1.0
		total += level
		if level > most:
			most = level
			from = other.type
	if not is_smoke:
		total *= 1.0 - minf(_sim.surroundings.beauty_of(house.id) * FRESHENS, 0.7)
	return {"level": minf(total, MOST) if total >= FELT else 0.0, "from": from}


## แนวต้นไม้กรองควัน
func _shade(from: Rect2i, to: Rect2i) -> float:
	return 1.0 - minf(Surroundings._trees_between(_sim.town, from, to) * Surroundings.TREE_SOFTENS, Surroundings.MAX_SOFTENED)


func _source_of(home: int) -> StringName:
	var at := _sim.water.source_for(home)
	return _foul.get(Vector2i(at.round()), &"") if at != Vector2(Town.NOWHERE) else &""


func _spill() -> void:
	for building: Building in _sim.town.buildings.values():
		if building.connected and building.type in FOULS:
			for cell in _spilled_by(building.footprint()):
				_foul[cell] = building.type


## ช่องน้ำที่เสียเพราะโรงงานตรงนี้ ลำธารเสียเฉพาะท้ายน้ำ
func _spilled_by(rect: Rect2i) -> Array[Vector2i]:
	var found: Dictionary[Vector2i, bool] = {}
	for brook in _sim.town.brooks.all:
		var is_below := false
		for point in brook.points:
			is_below = is_below or point.distance_to(point.clamp(Vector2(rect.position), Vector2(rect.end - Vector2i.ONE))) <= SPILL
			if is_below:
				found[Vector2i(point.round())] = true
	var world := _sim.world
	var edge: Array[Vector2i] = []
	for cell in Town.cells_in(rect.grow(2)):
		if world.is_water(cell):
			found[cell] = true
			edge.append(cell)
	for step in SPREAD:
		var next: Array[Vector2i] = []
		for cell in edge:
			for side in Town.NEIGHBORS:
				var to := cell + side
				# น้ำไม่ไหลขึ้นที่สูง
				if world.is_water(to) and not found.has(to) and world.level_at(to) <= world.level_at(cell):
					found[to] = true
					next.append(to)
		edge = next
	return found.keys()
