class_name MapFinder
extends RefCounted
## เลือกแผนที่ที่ตั้งเมืองได้ดี: ใกล้ป่าและหิน มีที่โล่งพอ มีน้ำบ้าง และเดินถึงขอบแผนที่ได้

const LAND := 0.6
## แผนที่มีภูเขาเดินได้น้อยกว่า
const HILLY_LAND := 0.52
const WATER := Vector2(0.03, 0.24)
const FOREST := 0.12
const ROCK := 0.03
## ต้องมีป่าและหินเท่านี้ช่องในระยะนี้จากกลางเมือง
const NEAR := 15.0
const NEAR_FOREST := 40
const NEAR_ROCK := 12
const TRIES := 200


## หมายเลขแผนที่ดีแผ่นแรกนับจาก first
static func find(size: Vector2i, first: int, is_hilly := false, wanders := false) -> int:
	for i in TRIES:
		if is_good(WorldMap.new(size, first + i, is_hilly, wanders)):
			return first + i
	return first


static func is_good(world: WorldMap) -> bool:
	var cells := world.size.x * world.size.y
	var center := world.heart
	var counts: Array[int] = []
	counts.resize(WorldMap.Terrain.size())
	counts.fill(0)
	var near := counts.duplicate()
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		var terrain := world.terrain_at(cell)
		counts[terrain] += 1
		if Vector2(cell - center).length() <= NEAR:
			near[terrain] += 1
	var water := float(counts[WorldMap.Terrain.WATER]) / cells
	if water < WATER.x or water > WATER.y or counts[WorldMap.Terrain.FOREST] < FOREST * cells or counts[WorldMap.Terrain.ROCK] < ROCK * cells:
		return false
	if near[WorldMap.Terrain.FOREST] < NEAR_FOREST or near[WorldMap.Terrain.ROCK] < NEAR_ROCK:
		return false
	return _land(world, center) >= (HILLY_LAND if world.is_hilly() else LAND) * cells


## ช่องที่เดินถึงจากกลางแผนที่ 0 ถ้าเดินไม่ถึงขอบ
static func _land(world: WorldMap, from: Vector2i) -> int:
	var seen: Dictionary[Vector2i, bool] = {from: true}
	var queue: Array[Vector2i] = [from]
	var bridges: Dictionary[Vector2i, bool] = {}
	for bridge in world.old_bridges:
		for cell: Vector2i in bridge:
			bridges[cell] = true
	var touches_edge := false
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		touches_edge = touches_edge or cell.x == 0 or cell.y == 0 or cell.x == world.size.x - 1 or cell.y == world.size.y - 1
		for step in Town.NEIGHBORS:
			var next := cell + step
			if not seen.has(next) and (not world.is_barrier(next) or bridges.has(next)):
				seen[next] = true
				queue.append(next)
	return seen.size() if touches_edge else 0
