class_name Saplings
extends RefCounted
## ต้นไม้ที่ขึ้นเองในเมือง เป็นป่าจริงของแผนที่ ตัดเอาไม้และตีเขตได้ ขึ้นเฉพาะที่ว่างที่คนไม่ค่อยเดินและไม่ใช่ที่สร้างบ้าน
## ค่อยๆ โตวันละขั้น ถ้าคนเริ่มเดินผ่านบ่อยจะค่อยๆ เฉาแล้วหายไป

signal resized(cell: Vector2i)

## ขนาดเทียบกับต้นโตเต็มที่ เพิ่มหรือลดวันละเท่านี้
const FIRST := 0.4
const GROW := 0.2
const WITHER := 0.3
## ขึ้นวันละไม่เกินเท่านี้ต้น และไม่เกินหนึ่งต้นต่อที่ว่างเท่านี้ช่อง
const PER_DAY := 2
const CELLS_EACH := 14
## ห่างอาคาร ถนน ลาน และย่านที่ระบายไว้ (ช่อง)
const OFF := 1
## หาที่ขึ้นรอบกลางเมืองไกลเท่านี้
const REACH := 16
## ขึ้นเป็นหย่อม ที่ค่าความเป็นหย่อมต่ำกว่านี้ไม่ขึ้น
const CLUMP := 0.15
const HOUR := 6.0

var enabled := false
var _sim: Simulation
var _sizes: Dictionary[Vector2i, float] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


func has(cell: Vector2i) -> bool:
	return _sizes.has(cell)


## ขนาดของต้นในช่องนี้ ต้นอื่นที่ไม่ได้ขึ้นเองเต็มขนาดเสมอ
func size_at(cell: Vector2i) -> float:
	return _sizes.get(cell, 1.0)


func count() -> int:
	return _sizes.size()


func tick(ticks: int) -> void:
	var day := roundi(Simulation.DAY_SECONDS / Simulation.STEP)
	if enabled and ticks % day == roundi(fposmod(HOUR - Simulation.START_HOUR, 24.0) / 24.0 * day):
		pass_day()


## ต้นที่ยังเหมาะโตขึ้น ต้นที่คนเดินผ่านเฉาลง แล้วต้นใหม่ขึ้น
func pass_day() -> void:
	for cell: Vector2i in _sizes.keys():
		if _sim.world.terrain_at(cell) != WorldMap.Terrain.FOREST:
			_sizes.erase(cell)
			continue
		var now := _sizes[cell] + (-WITHER if _is_used(cell) else GROW)
		if now <= 0.0:
			_sizes.erase(cell)
			_sim.world.take(cell, _sim.world.remaining_at(cell))
			_sim.regrowth.forget(cell)
		elif minf(now, 1.0) != _sizes[cell]:
			_sizes[cell] = minf(now, 1.0)
			resized.emit(cell)
	_sprout()


func _sprout() -> void:
	if _sim.season() == Seasons.Kind.WINTER:
		return
	var open := Town.cells_in(Rect2i(_sim.world.heart, Vector2i.ONE).grow(REACH)).filter(can_sprout)
	var room := mini(open.size() / CELLS_EACH - _sizes.size(), PER_DAY)
	var today := _sim.day()
	# เลขสุ่มมาจากช่องกับวันที่ จึงไม่ยุ่งกับลำดับสุ่มของเกม
	open = open.filter(func(cell: Vector2i) -> bool: return _clump_at(cell) > CLUMP)
	open.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return hash([a, today]) < hash([b, today]))
	for cell: Vector2i in open.slice(0, maxi(room, 0)):
		_sizes[cell] = FIRST
		_sim.world.grow(cell, Groves.YIELD)


static func _clump_at(cell: Vector2i) -> float:
	return sin(cell.x * 0.75 + 1.3) * cos(cell.y * 0.65 + cell.x * 0.2)


## ทุ่งหญ้าว่าง ไม่มีรอยเท้า และห่างจากทุกอย่างที่คนใช้
func can_sprout(cell: Vector2i) -> bool:
	return _sim.world.in_bounds(cell) and _sim.town.check_cell(cell) == Town.BuildError.OK and not _sim.town.is_hidden(cell) and not _sim.works.has(cell) and not _is_used(cell)


## มีคนเดินผ่านบ่อย หรือมีของที่คนใช้อยู่ติดกัน
func _is_used(cell: Vector2i) -> bool:
	return is_busy(_sim.town, cell) or _sim.works.has(cell)


static func is_busy(town: Town, cell: Vector2i) -> bool:
	if town.trails.is_worn(cell) or town.quarter.has(cell):
		return true
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(OFF)).any(func(near: Vector2i) -> bool:
		return town.has_road(near) or town.building_at(near) != null or town.decor_at(near) != &"" or town.is_yard(near) or town.trails.is_trodden(near))


func to_data() -> Dictionary:
	return {"enabled": enabled, "sizes": _sizes.duplicate()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_sizes.assign(data.get("sizes", {}))
