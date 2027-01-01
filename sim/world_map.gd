class_name WorldMap
extends RefCounted
## ข้อมูลพื้นที่ของแผนที่ ไม่เกี่ยวกับการแสดงผล

signal terrain_changed(cell: Vector2i)
## ผู้เล่นปรับที่ดิน ระดับหรือชนิดของช่องเหล่านี้เปลี่ยนไปพร้อมกัน
signal land_changed(cells: Array[Vector2i])

## CLIFF หน้าผาระหว่างที่ราบสองระดับ เดินผ่านไม่ได้จนกว่าจะมีบันได SLOPE ทางลาดธรรมชาติ PEAK ตัวภูเขา
enum Terrain { GRASS, FOREST, ROCK, WATER, CLIFF, SLOPE, PEAK }

## ของที่เก็บได้จากหนึ่งช่องก่อนกลายเป็นทุ่งหญ้า
const YIELDS: Dictionary[int, int] = {
	Terrain.FOREST: 20,
	Terrain.ROCK: 40,
}

## จุดตั้งหมู่บ้านห่างขอบแผนที่และห่างกลางแผนที่อย่างน้อยเท่านี้ส่วน
const HEART_MARGIN := 0.30
const HEART_OFF := 0.10
## กว้างตั้งแต่เท่านี้เป็นโลกใบใหญ่ (WideLand) มีทะเลล้อม ภาพทำเฉพาะรอบกล้อง
const VAST := 256

var size: Vector2i
## มาจากไฟล์บันทึก (loaded)
var is_loaded := false
## จุดที่ชาวบ้านมาหยุดตั้งหมู่บ้าน เกมจริงสุ่มจากหมายเลขแผนที่ (heart_of) ผู้เล่นเลือกไม่ได้
var heart: Vector2i
var _cells: PackedByteArray
var _remaining: PackedInt32Array
## พื้นแต่ละช่องอยู่ชั้นที่เท่าไร 0 คือที่ราบเดิม
var _levels: PackedByteArray
## โซนภูมิประเทศของแต่ละช่อง (Biomes.Kind) ว่างคือแผนที่เล็กแบบเดิม เป็นที่ราบทั้งผืน
var _zones := PackedByteArray()
## สะพานเก่าข้ามแม่น้ำของแผนที่ใหม่ ใช้ครั้งเดียวตอนตั้งเมือง
var old_bridges: Array[Array] = []
## ที่ซ่อนซากโบราณในป่าของแผนที่ใหม่ ใช้ครั้งเดียวตอนตั้งเมือง
var old_ruins: Array[Vector2i] = []
## กลางสายของแม่น้ำในโลกใบใหญ่ จากต้นน้ำถึงปากน้ำ หน่วยเป็นช่อง ภาพใช้หาทิศน้ำไหล
var rivers: Array[PackedVector2Array] = []


func _init(map_size: Vector2i, map_seed: int, is_hilly := false, wanders := false) -> void:
	size = map_size
	heart = heart_of(size, map_seed) if wanders else size / 2
	_cells.resize(size.x * size.y)
	_remaining.resize(size.x * size.y)
	_levels.resize(size.x * size.y)
	if is_hilly and Biomes.fits(size):
		_zones.resize(_cells.size())
		if is_vast():
			WideLand.form(self, map_seed)
			return
		GreatLand.form(self, map_seed)
		return
	_generate(map_seed)
	if is_hilly:
		Land.shape(self, map_seed)


static func heart_of(map_size: Vector2i, map_seed: int) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([map_seed, 0xCA3B])
	var spot := map_size / 2
	while Vector2(spot - map_size / 2).length() < map_size.x * HEART_OFF:
		spot = Vector2i((Vector2(rng.randf_range(HEART_MARGIN, 1.0 - HEART_MARGIN), rng.randf_range(HEART_MARGIN, 1.0 - HEART_MARGIN)) * Vector2(map_size)).round())
	return spot


## รอบหมู่บ้านเป็นที่แบบไหน ใช้บอกผู้เล่นตอนเริ่มเกม
func place_name() -> String:
	var near: Array[int] = []
	near.resize(Terrain.size())
	near.fill(0)
	for cell in Town.cells_in(Rect2i(heart, Vector2i.ONE).grow(14)):
		if in_bounds(cell):
			near[terrain_at(cell)] += 1
	var choices: Dictionary[String, float] = {"ริมน้ำ": near[Terrain.WATER] * 1.6, "ชายป่า": near[Terrain.FOREST] * 0.95,
		"เชิงเขา": (near[Terrain.CLIFF] + near[Terrain.SLOPE]) * 1.2 + near[Terrain.PEAK] * 2.0 + near[Terrain.ROCK] * 0.6}
	var best := "ชายป่า"
	for name in choices:
		if choices[name] > choices[best]:
			best = name
	return best


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## นอกแผนที่ถือเป็นน้ำ
func terrain_at(cell: Vector2i) -> Terrain:
	if not in_bounds(cell):
		return Terrain.WATER
	return _cells[cell.y * size.x + cell.x] as Terrain


func level_at(cell: Vector2i) -> int:
	return _levels[cell.y * size.x + cell.x] if in_bounds(cell) else 0


func is_vast() -> bool:
	return is_wide(size)


static func is_wide(map_size: Vector2i) -> bool:
	return mini(map_size.x, map_size.y) >= VAST


## ชนิด + ระดับ * 8 ของทุกช่อง ใช้กับ WideFields
func codes() -> PackedByteArray:
	var made := PackedByteArray()
	made.resize(_cells.size())
	for i in made.size():
		made[i] = _cells[i] | _levels[i] << 3
	return made


## แผนที่จากไฟล์ โดยไม่ปั้นของใหม่ทิ้งเปล่าๆ
static func loaded(data: Dictionary) -> WorldMap:
	var world := WorldMap.new(Vector2i.ZERO, 0)
	world.size = data.size
	world.load_data(data)
	world.is_loaded = true
	return world


## แผนที่นี้แบ่งโซนไหม
func has_zones() -> bool:
	return not _zones.is_empty()


func zone_at(cell: Vector2i) -> Biomes.Kind:
	return _zones[cell.y * size.x + cell.x] as Biomes.Kind if has_zones() and in_bounds(cell) else Biomes.Kind.PLAIN


func set_zone(cell: Vector2i, zone: Biomes.Kind) -> void:
	_zones[cell.y * size.x + cell.x] = zone


func is_water(cell: Vector2i) -> bool:
	return in_bounds(cell) and terrain_at(cell) == Terrain.WATER


## ที่ราบบนดิน ไม่ใช่น้ำ หน้าผา ทางลาด หรือภูเขา
func is_plain(cell: Vector2i) -> bool:
	return in_bounds(cell) and terrain_at(cell) <= Terrain.ROCK


## เดินไม่ได้ถ้าไม่มีสะพานหรือบันได
func is_barrier(cell: Vector2i) -> bool:
	return terrain_at(cell) in [Terrain.WATER, Terrain.CLIFF, Terrain.PEAK]


## แผนที่นี้มีเนินไหม
func is_hilly() -> bool:
	return _levels.count(0) < _levels.size()


## ทิศขึ้นของช่องทางลาดหรือหน้าผาที่ขึ้นลงตรงๆ ได้ ศูนย์คือไม่มี
func uphill(cell: Vector2i) -> Vector2i:
	var here := level_at(cell)
	match terrain_at(cell):
		Terrain.CLIFF:
			for step in Town.NEIGHBORS:
				if is_plain(cell + step) and level_at(cell + step) == here + 1 and is_plain(cell - step) and level_at(cell - step) == here:
					return step
		Terrain.SLOPE:
			for step in Town.NEIGHBORS:
				if is_plain(cell + step) and level_at(cell + step) == here + 1:
					return step
			for step in Town.NEIGHBORS:
				if terrain_at(cell + step) == Terrain.SLOPE and is_plain(cell + step * 2) and level_at(cell + step * 2) == here + 1:
					return step
	return Vector2i.ZERO


## น้ำที่ไหลตกไปอีกชั้น หรือน้ำที่รับน้ำตก
func is_fall(cell: Vector2i) -> bool:
	return terrain_at(cell) == Terrain.WATER and in_bounds(cell) and Town.NEIGHBORS.any(func(step: Vector2i) -> bool:
		return in_bounds(cell + step) and terrain_at(cell + step) == Terrain.WATER and level_at(cell + step) != level_at(cell))


## แทนที่ที่ดินทั้งแผนที่ในครั้งเดียว (WideLand)
func take_land(cells: PackedByteArray, levels: PackedByteArray, zones: PackedByteArray) -> void:
	_cells = cells.duplicate()
	_levels = levels.duplicate()
	_zones = zones.duplicate()
	for i in _cells.size():
		_remaining[i] = 20 if _cells[i] == Terrain.FOREST else 40 if _cells[i] == Terrain.ROCK else 0


## ใช้ตอนปั้นที่ดินเท่านั้น คนเรียกแจ้ง land_changed เองเมื่อเสร็จ
func set_terrain(cell: Vector2i, terrain: Terrain) -> void:
	_cells[cell.y * size.x + cell.x] = terrain
	_remaining[cell.y * size.x + cell.x] = YIELDS.get(terrain, 0)


func set_remaining(cell: Vector2i, amount: int) -> void:
	_remaining[cell.y * size.x + cell.x] = amount


func set_level(cell: Vector2i, level: int) -> void:
	_levels[cell.y * size.x + cell.x] = level


## สำเนาไว้คืนที่ดินเดิม ใช้คู่กับ put_back
func snapshot() -> Array:
	return [_cells.duplicate(), _remaining.duplicate(), _levels.duplicate()]


func put_back(before: Array) -> void:
	_cells = before[0]
	_remaining = before[1]
	_levels = before[2]


func remaining_at(cell: Vector2i) -> int:
	return _remaining[cell.y * size.x + cell.x] if in_bounds(cell) else 0


## ใช้ได้เฉพาะช่องที่ remaining_at มากกว่า 0
func goods_at(cell: Vector2i) -> Goods.Kind:
	return Goods.Kind.WOOD if terrain_at(cell) == Terrain.FOREST else Goods.Kind.STONE


## คืนจำนวนที่เก็บได้จริง ช่องที่หมดจะกลายเป็นทุ่งหญ้า
func take(cell: Vector2i, count: int) -> int:
	var taken := mini(count, remaining_at(cell))
	if taken == 0:
		return 0
	var index := cell.y * size.x + cell.x
	_remaining[index] -= taken
	if _remaining[index] == 0:
		_cells[index] = Terrain.GRASS
		terrain_changed.emit(cell)
	return taken


## ต้นไม้งอกบนทุ่งหญ้า wood คือไม้ที่จะได้เมื่อตัด
func grow(cell: Vector2i, wood := YIELDS[Terrain.FOREST]) -> void:
	var index := cell.y * size.x + cell.x
	_cells[index] = Terrain.FOREST
	_remaining[index] = wood
	terrain_changed.emit(cell)


func to_data() -> Dictionary:
	var data := {"size": size, "cells": _cells.duplicate(), "remaining": _remaining.duplicate(), "levels": _levels.duplicate(), "heart": heart}
	if has_zones():
		data.zones = _zones.duplicate()
	if not rivers.is_empty():
		data.rivers = rivers.duplicate()
	return data


func load_data(data: Dictionary) -> void:
	_cells = data.cells.duplicate()
	heart = data.get("heart", size / 2)
	_remaining = data.remaining.duplicate()
	_levels = PackedByteArray()
	if data.has("levels"):
		_levels = data.levels.duplicate()
	_zones = data.get("zones", PackedByteArray()).duplicate()
	rivers.assign(data.get("rivers", []))
	# เมืองก่อนมีเนินเป็นที่ราบทั้งแผนที่
	_levels.resize(_cells.size())


func _generate(map_seed: int) -> void:
	var height := FastNoiseLite.new()
	height.seed = map_seed
	height.frequency = 0.05
	var growth := FastNoiseLite.new()
	growth.seed = map_seed + 1
	growth.frequency = 0.09
	var center := middle()
	var clearing := minf(size.x, size.y) * 0.12
	for y in size.y:
		for x in size.x:
			var terrain := Terrain.GRASS
			# เว้นลานกลางแผนที่ไว้ตั้งหมู่บ้านเสมอ
			if Vector2(x, y).distance_to(center) > clearing:
				if height.get_noise_2d(x, y) < -0.3:
					terrain = Terrain.WATER
				elif height.get_noise_2d(x, y) > 0.3:
					terrain = Terrain.ROCK
				elif growth.get_noise_2d(x, y) > 0.1:
					terrain = Terrain.FOREST
			_cells[y * size.x + x] = terrain
			_remaining[y * size.x + x] = YIELDS.get(terrain, 0)


## กลางหมู่บ้านเป็นทศนิยม
func middle() -> Vector2:
	return Vector2(heart) - Vector2.ONE / 2.0


## ช่องขอบแผนที่ ทางเข้าออกของคน
func edge_cells() -> Array[Vector2i]:
	return Town.cells_in(Rect2i(Vector2i.ZERO, size)).filter(func(cell: Vector2i) -> bool:
		return cell.x == 0 or cell.y == 0 or cell.x == size.x - 1 or cell.y == size.y - 1)
