class_name WorldMap
extends RefCounted
## ข้อมูลพื้นที่ของแผนที่ ไม่เกี่ยวกับการแสดงผล

signal terrain_changed(cell: Vector2i)

enum Terrain { GRASS, FOREST, ROCK, WATER }

## ของที่เก็บได้จากหนึ่งช่องก่อนกลายเป็นทุ่งหญ้า
const YIELDS: Dictionary[int, int] = {
	Terrain.FOREST: 20,
	Terrain.ROCK: 40,
}

var size: Vector2i
var _cells: PackedByteArray
var _remaining: PackedInt32Array


func _init(map_size: Vector2i, map_seed: int) -> void:
	size = map_size
	_cells.resize(size.x * size.y)
	_remaining.resize(size.x * size.y)
	_generate(map_seed)


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


## นอกแผนที่ถือเป็นน้ำ
func terrain_at(cell: Vector2i) -> Terrain:
	if not in_bounds(cell):
		return Terrain.WATER
	return _cells[cell.y * size.x + cell.x] as Terrain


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


## ต้นไม้งอกบนทุ่งหญ้า
func grow(cell: Vector2i) -> void:
	var index := cell.y * size.x + cell.x
	_cells[index] = Terrain.FOREST
	_remaining[index] = YIELDS[Terrain.FOREST]
	terrain_changed.emit(cell)


func to_data() -> Dictionary:
	return {"size": size, "cells": _cells.duplicate(), "remaining": _remaining.duplicate()}


func load_data(data: Dictionary) -> void:
	_cells = data.cells.duplicate()
	_remaining = data.remaining.duplicate()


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
