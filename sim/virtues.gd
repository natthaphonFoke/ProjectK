class_name Virtues
extends RefCounted
## จุดเด่นของพื้นที่: ดินข้าว ดินผัก เนินผลไม้ ลมดี แร่เยอะ เป็นผืนใหญ่ไม่กี่ผืน ช่องหนึ่งเด่นเรื่องเดียว
## สร้างตรงจุดเด่นได้ผลมากขึ้น ที่ธรรมดาได้เท่าเดิม ไม่มีโทษ

signal changed

enum Kind { WHEAT, GREENS, FRUIT, WIND, ORE }

const NAMES: Dictionary[Kind, String] = {
	Kind.WHEAT: "ดินข้าวดี", Kind.GREENS: "ดินผักดี", Kind.FRUIT: "เนินผลไม้", Kind.WIND: "ลมดี", Kind.ORE: "แร่เยอะ"}
const WHY: Dictionary[Kind, String] = {
	Kind.WHEAT: "ที่ราบใกล้น้ำ ดินอุ้มน้ำ", Kind.GREENS: "ดินดำชายป่า", Kind.FRUIT: "เนินรับแดด", Kind.WIND: "ที่โล่งลมพัดผ่าน", Kind.ORE: "ตีนเขาใกล้หิน"}
## อาคารไหนได้ประโยชน์จากจุดเด่นใด
const SUITS: Dictionary[StringName, Array] = {
	BuildingTypes.FARM: [Kind.WHEAT, Kind.GREENS], BuildingTypes.ORCHARD: [Kind.FRUIT],
	BuildingTypes.PASTURE: [Kind.WIND], BuildingTypes.MINE: [Kind.ORE]}
## ทั้งฐานอยู่บนจุดเด่นได้เพิ่มเท่านี้
const BONUS := 0.3
## ชาวบ้านถือว่าเป็นที่ดีเมื่อฐานอยู่บนจุดเด่นอย่างน้อยเท่านี้
const GOOD := 0.5

## ผืนอยู่ห่างใจกลางเมืองกี่ช่อง ห่างกันกี่ช่อง และกว้างราวเท่าใด
const NEAREST := 9.0
const FARTHEST := 24.0
const APART := 10.5
const REACH := 5.4
const WAVES := 4.0
## ผืนเล็กกว่านี้ไม่นับ
const SMALLEST := 25
## ลำดับที่แจก แร่มีได้เฉพาะที่ใกล้หินจริง
const ORDER: Array[Kind] = [Kind.WHEAT, Kind.ORE, Kind.GREENS, Kind.WIND, Kind.FRUIT]
const MOST := 11

var enabled := false:
	set(value):
		enabled = value
		if value and patches.is_empty():
			_find()
		changed.emit()
## แต่ละผืนคือ {kind, cells: Array[Vector2i], middle: Vector2i}
var patches: Array[Dictionary] = []
var _at: Dictionary[Vector2i, int] = {}
var _world: WorldMap


func _init(world: WorldMap) -> void:
	_world = world


## จุดเด่นของช่องนี้ -1 คือที่ธรรมดา
func kind_at(cell: Vector2i) -> int:
	return _at.get(cell, -1) if enabled else -1


## ฐานอาคารอยู่บนจุดเด่นที่เหมาะกับมันกี่ส่วน 0 ถึง 1
func share(type: StringName, cells: Array[Vector2i]) -> float:
	if not enabled or not SUITS.has(type) or cells.is_empty():
		return 0.0
	var kinds: Array = SUITS[type]
	return float(cells.filter(func(cell: Vector2i) -> bool: return _at.get(cell, -1) in kinds).size()) / cells.size()


func factor(type: StringName, cells: Array[Vector2i]) -> float:
	return 1.0 + BONUS * share(type, cells)


## ดินใต้อาคารนี้เป็นแบบไหนมากที่สุด -1 คือไม่มี
func main_kind(cells: Array[Vector2i]) -> int:
	var counts: Dictionary[int, int] = {}
	for cell in cells:
		counts[kind_at(cell)] = counts.get(kind_at(cell), 0) + 1
	var best := -1
	for kind in counts:
		if kind != -1 and counts[kind] * 2 >= cells.size() and (best == -1 or counts[kind] > counts[best]):
			best = kind
	return best


func to_data() -> Dictionary:
	return {"enabled": enabled, "patches": patches.map(func(patch: Dictionary) -> Dictionary: return {"kind": patch.kind, "cells": patch.cells.duplicate(), "middle": patch.middle})}


## เซฟเก่าไม่มีข้อมูลนี้ คิดจากแผนที่ตอนเปิดใช้
func load_data(data: Dictionary) -> void:
	patches.clear()
	_at.clear()
	for saved: Dictionary in data.get("patches", []):
		var cells: Array[Vector2i] = []
		cells.assign(saved.cells)
		_add(saved.kind, cells, saved.middle)
	enabled = data.get("enabled", false)


func _add(kind: int, cells: Array[Vector2i], middle: Vector2i) -> void:
	patches.append({"kind": kind, "cells": cells, "middle": middle})
	for cell in cells:
		_at[cell] = kind


## ให้คะแนนทุกช่องทั้งห้าแบบจากภูมิประเทศ แล้วแจกผืนให้จุดที่คะแนนสูงสุดทีละแบบ
func _find() -> void:
	var size := _world.size
	var noise := FastNoiseLite.new()
	noise.seed = hash([_world.heart, size]) % 100000
	noise.frequency = 0.05
	var water := _sums(func(cell: Vector2i) -> float: return float(_world.terrain_at(cell) == WorldMap.Terrain.WATER))
	var wood := _sums(func(cell: Vector2i) -> float: return float(_world.terrain_at(cell) == WorldMap.Terrain.FOREST))
	var rock := _sums(func(cell: Vector2i) -> float: return float(_world.terrain_at(cell) == WorldMap.Terrain.ROCK))
	var land := func(cell: Vector2i) -> bool:
		return _world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] and Vector2(cell - _world.heart).length() >= 5.0
	var level := func(cell: Vector2i) -> int: return _world.level_at(cell)
	var scores: Dictionary[Kind, PackedFloat64Array] = {
		Kind.WHEAT: _sums(func(cell: Vector2i) -> float:
			return _near(water, cell, 4) / 16.0 + (0.4 if level.call(cell) == 0 else -0.6) + noise.get_noise_2d(cell.x, cell.y) if land.call(cell) else 0.0),
		Kind.GREENS: _sums(func(cell: Vector2i) -> float:
			return _near(wood, cell, 3) / 22.0 + noise.get_noise_2d(cell.x + 200, cell.y) if land.call(cell) else 0.0),
		Kind.FRUIT: _sums(func(cell: Vector2i) -> float:
			return (0.7 if level.call(cell) == 1 else 0.0) + noise.get_noise_2d(cell.x, cell.y + 200) * 1.2 if land.call(cell) else 0.0),
		Kind.WIND: _sums(func(cell: Vector2i) -> float:
			return level.call(cell) * 0.42 - _near(wood, cell, 2) / 20.0 + noise.get_noise_2d(cell.x + 400, cell.y) if land.call(cell) else 0.0),
		Kind.ORE: _sums(func(cell: Vector2i) -> float: return _near(rock, cell, 4) / 9.0 if land.call(cell) else 0.0),
	}
	var open := _sums(func(cell: Vector2i) -> float: return float(land.call(cell)))
	var starts: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, size)):
		var far := Vector2(cell - _world.heart).length()
		if far >= NEAREST and far <= FARTHEST and land.call(cell) and _near(open, cell, 4) >= SMALLEST * 1.6:
			starts.append(cell)
	for turn in MOST:
		var kind := ORDER[turn % ORDER.size()]
		var top := Town.NOWHERE
		var most := -INF
		for cell in starts:
			if patches.any(func(patch: Dictionary) -> bool: return Vector2(patch.middle - cell).length() < APART):
				continue
			var score := _near(scores[kind], cell, 3)
			if score > most and (kind != Kind.ORE or _near(rock, cell, 5) >= 3.0):
				most = score
				top = cell
		if top == Town.NOWHERE:
			continue
		var cells := _spread(top, noise, land)
		if cells.size() >= SMALLEST:
			_add(kind, cells, top)


## ช่องรอบจุดเริ่มที่ต่อถึงกัน ขอบเป็นคลื่นตามธรรมชาติ
func _spread(top: Vector2i, noise: FastNoiseLite, land: Callable) -> Array[Vector2i]:
	var cells: Array[Vector2i] = [top]
	var seen: Dictionary[Vector2i, bool] = {top: true}
	var head := 0
	while head < cells.size():
		for step in Town.NEIGHBORS:
			var next := cells[head] + step
			if seen.has(next) or not _world.in_bounds(next) or _at.has(next) or not land.call(next):
				continue
			seen[next] = true
			if Vector2(next - top).length() + noise.get_noise_2d(next.x * 3.0, next.y * 3.0) * WAVES < REACH:
				cells.append(next)
		head += 1
	return cells


## ผลรวมสะสม ทำให้ถามผลรวมรอบช่องใดก็ได้โดยไม่ต้องไล่ทุกช่อง
func _sums(value: Callable) -> PackedFloat64Array:
	var wide := _world.size.x + 1
	var sums := PackedFloat64Array()
	sums.resize(wide * (_world.size.y + 1))
	for y in _world.size.y:
		var row := 0.0
		for x in _world.size.x:
			row += value.call(Vector2i(x, y))
			sums[(y + 1) * wide + x + 1] = sums[y * wide + x + 1] + row
	return sums


func _near(sums: PackedFloat64Array, cell: Vector2i, reach: int) -> float:
	var wide := _world.size.x + 1
	var from := (cell - Vector2i(reach, reach)).clamp(Vector2i.ZERO, _world.size)
	var to := (cell + Vector2i(reach + 1, reach + 1)).clamp(Vector2i.ZERO, _world.size)
	return sums[to.y * wide + to.x] - sums[from.y * wide + to.x] - sums[to.y * wide + from.x] + sums[from.y * wide + from.x]
