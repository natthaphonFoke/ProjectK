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

var size: Vector2i
var _cells: PackedByteArray
var _remaining: PackedInt32Array
## พื้นแต่ละช่องอยู่ชั้นที่เท่าไร 0 คือที่ราบเดิม
var _levels: PackedByteArray
## สะพานเก่าข้ามแม่น้ำของแผนที่ใหม่ ใช้ครั้งเดียวตอนตั้งเมือง
var old_bridges: Array[Array] = []
## ที่ซ่อนซากโบราณในป่าของแผนที่ใหม่ ใช้ครั้งเดียวตอนตั้งเมือง
var old_ruins: Array[Vector2i] = []


func _init(map_size: Vector2i, map_seed: int, is_hilly := false) -> void:
	size = map_size
	_cells.resize(size.x * size.y)
	_remaining.resize(size.x * size.y)
	_levels.resize(size.x * size.y)
	_generate(map_seed)
	if is_hilly:
		Land.shape(self, map_seed)


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## นอกแผนที่ถือเป็นน้ำ
func terrain_at(cell: Vector2i) -> Terrain:
	if not in_bounds(cell):
		return Terrain.WATER
	return _cells[cell.y * size.x + cell.x] as Terrain


func level_at(cell: Vector2i) -> int:
	return _levels[cell.y * size.x + cell.x] if in_bounds(cell) else 0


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


## ใช้ตอนปั้นที่ดินเท่านั้น คนเรียกแจ้ง land_changed เองเมื่อเสร็จ
func set_terrain(cell: Vector2i, terrain: Terrain) -> void:
	_cells[cell.y * size.x + cell.x] = terrain
	_remaining[cell.y * size.x + cell.x] = YIELDS.get(terrain, 0)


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
	return {"size": size, "cells": _cells.duplicate(), "remaining": _remaining.duplicate(), "levels": _levels.duplicate()}


func load_data(data: Dictionary) -> void:
	_cells = data.cells.duplicate()
	_remaining = data.remaining.duplicate()
	_levels = PackedByteArray()
	if data.has("levels"):
		_levels = data.levels.duplicate()
	# เมืองก่อนมีเนินเป็นที่ราบทั้งแผนที่
	_levels.resize(_cells.size())


func _generate(map_seed: int) -> void:
	var height := FastNoiseLite.new()
	height.seed = map_seed
	height.frequency = 0.05
	var growth := FastNoiseLite.new()
	growth.seed = map_seed + 1
	growth.frequency = 0.09
	var center := Vector2(size - Vector2i.ONE) / 2.0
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


## ช่องขอบแผนที่ ทางเข้าออกของคน
func edge_cells() -> Array[Vector2i]:
	return Town.cells_in(Rect2i(Vector2i.ZERO, size)).filter(func(cell: Vector2i) -> bool:
		return cell.x == 0 or cell.y == 0 or cell.x == size.x - 1 or cell.y == size.y - 1)
