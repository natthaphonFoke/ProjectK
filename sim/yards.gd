class_name Yards
extends RefCounted
## จุดยืนในลานของแปลง (T169): คนงานโรงตัดไม้และโรงหินเข้าไปทำงานข้างใน คนขายยืนหน้าโถงและข้างร่มในตลาด (ใต้หลังคาโถงมองไม่เห็นจากกล้อง) ลูกค้ายืนหน้าแผง
## เดินจากประตูตรงไปจุดยืนเส้นเดียว จึงเลือกแต่จุดที่เส้นนั้นไม่ชนของในลาน วัดจากโมเดลจริง ปั้นลานใหม่แล้วต้องวัดใหม่ด้วย (tools/blender/yard_map.py)

enum Work { CHOP, CARVE, SORT, SELL, BUY }

## หนึ่งช่องกว้างกี่เมตรในไฟล์โมเดล จุดข้างล่างเป็นเมตรจากกลางแปลง หน้าแปลงคือ +y
const METRES := 2.0
const SOUTH := Vector2i(0, 1)
const NORTH := Vector2i(0, -1)
const EAST := Vector2i(1, 0)
const WEST := Vector2i(-1, 0)
## ต่อแปลง ต่อเลเวล: [ยืนตรงไหน, มองไปที่ไหน, ทำอะไร, เข้าทางประตูด้านไหน] ช่องหนึ่งมีได้จุดเดียว
const SPOTS: Dictionary[StringName, Array] = {
	BuildingTypes.LUMBER_CAMP: [
		[
			[Vector2(-2.15, 1.92), Vector2(-1.45, 1.55), Work.CHOP, SOUTH],
			[Vector2(0.9, 1.3), Vector2(0.0, 1.7), Work.SORT, SOUTH],
		],
		[
			[Vector2(-0.68, 1.98), Vector2(-0.5, 1.45), Work.CHOP, SOUTH],
			[Vector2(0.75, 1.98), Vector2(0.9, 1.4), Work.SORT, SOUTH],
			[Vector2(2.2, 1.0), Vector2(3.0, 1.0), Work.SORT, SOUTH],
			[Vector2(-2.1, 3.25), Vector2(-2.1, 2.6), Work.SORT, SOUTH],
		],
	],
	BuildingTypes.STONE_YARD: [
		[
			[Vector2(-1.2, 1.9), Vector2(-0.5, 1.7), Work.SORT, SOUTH],
			[Vector2(0.25, 1.5), Vector2(1.0, 1.75), Work.CARVE, SOUTH],
			[Vector2(2.1, 2.7), Vector2(3.0, 2.8), Work.CARVE, SOUTH],
		],
		[
			[Vector2(-0.55, 1.97), Vector2(-0.55, 1.45), Work.SORT, SOUTH],
			[Vector2(0.8, 1.98), Vector2(0.95, 1.4), Work.CARVE, SOUTH],
			[Vector2(2.2, 1.0), Vector2(3.0, 0.9), Work.CARVE, SOUTH],
			[Vector2(0.05, -0.3), Vector2(0.05, -0.95), Work.CARVE, SOUTH],
			[Vector2(2.15, 2.7), Vector2(3.0, 2.7), Work.SORT, SOUTH],
		],
	],
	BuildingTypes.MARKET_SQUARE: [
		[
			[Vector2(0.05, 2.75), Vector2(-0.4, 4.0), Work.SELL, SOUTH],
			[Vector2(-0.05, -2.75), Vector2(0.4, -4.0), Work.SELL, NORTH],
			[Vector2(-3.35, 3.85), Vector2(-2.4, 3.2), Work.SELL, SOUTH],
			[Vector2(3.2, 3.75), Vector2(2.3, 3.1), Work.SELL, SOUTH],
			[Vector2(-0.8, 3.7), Vector2(0.05, 2.75), Work.BUY, SOUTH],
			[Vector2(0.8, -3.7), Vector2(-0.05, -2.75), Work.BUY, NORTH],
			[Vector2(-3.6, 1.7), Vector2(-4.5, 2.1), Work.BUY, WEST],
			[Vector2(-3.6, -1.9), Vector2(-4.5, -2.3), Work.BUY, WEST],
			[Vector2(3.5, 1.55), Vector2(4.5, 2.1), Work.BUY, EAST],
		],
	],
}


class Spot:
	## ช่องที่จองไว้ จุดยืนจริง จุดที่มอง และประตูที่เดินเข้ามา (ด้านของแปลงหลังหมุนแล้ว)
	var cell: Vector2i
	var at: Vector2
	var looks_at: Vector2
	var work: Work
	var front: Vector2i


static func _make(plot: Building, row: Array) -> Spot:
	var spot := Spot.new()
	var turn := -plot.yaw()
	var at: Vector2 = row[0]
	var looks_at: Vector2 = row[1]
	var front: Vector2i = row[3]
	spot.at = plot.middle() + at.rotated(turn) / METRES
	spot.looks_at = plot.middle() + looks_at.rotated(turn) / METRES
	spot.work = row[2]
	spot.cell = Vector2i(spot.at.round())
	spot.front = Vector2i(Vector2(front).rotated(turn).round())
	return spot


static func spots_of(plot: Building) -> Array[Spot]:
	var found: Array[Spot] = []
	if plot and plot.is_open() and SPOTS.has(plot.type):
		for row: Array in SPOTS[plot.type][mini(plot.tier, SPOTS[plot.type].size() - 1)]:
			found.append(_make(plot, row))
	return found


## จุดยืนของช่องนี้ null ถ้าไม่ใช่จุดยืนในลาน
static func spot_at(plot: Building, cell: Vector2i) -> Spot:
	if plot == null or not SPOTS.has(plot.type) or not plot.footprint().has_point(cell):
		return null
	for spot in spots_of(plot):
		if spot.cell == cell:
			return spot
	return null


## จุดที่คนนี้ยืนอยู่ตอนนี้ null ถ้ากำลังเดินหรือไม่ได้อยู่ที่จุดยืนในลาน
static func under(town: Town, villager: Villager) -> Spot:
	return null if villager.is_walking() else spot_at(town.building_at(villager.cell()), villager.cell())
