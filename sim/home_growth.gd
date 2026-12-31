class_name HomeGrowth
extends RefCounted
## บ้านในย่านที่หันหน้าติดถนนต่อเติมสูงขึ้นเองทุกเย็นเมื่อมีคนอยู่และของในคลังเหลือ ถนนกว้าง หัวมุม หรือริมน้ำโตได้อีกขั้น
## ถนนหายทีหลังบ้านไม่เตี้ยลง ขั้นที่โตแล้วเก็บใน Building.grown

## คืนบ้านที่เพิ่งโตในเย็นนี้
signal grew(homes: Array[Building])

const MOST := 2
## โตได้วันละหลัง และเพิ่มอีกหลังทุกบ้านเท่านี้หลัง
const HOMES_PER_EXTRA := 10
## คลังต้องมีของอย่างน้อยกี่เท่าของค่าต่อเติม จะได้ไม่แย่งของที่ผู้เล่นจะใช้
const SPARE := 3
## ค่าต่อเติมเป็นส่วนเท่าใดของค่าสร้างบ้านขนาดนั้น
const COST_SHARE := 0.5
## บ้านแบบที่ต่อชั้นได้ และขั้นสูงสุด กระท่อมโดดเดี่ยวไม่สูงมาก บ้านแบบพิเศษคงทรงเดิม
const LIMITS: Dictionary[StringName, int] = {
	HomeRules.HUT: 1, HomeRules.HOME: 2, HomeRules.TOWN: 2, HomeRules.SHORE: 2, HomeRules.WHEEL: 1}

## ที่เช่า: คนในบ้านจ่ายค่าต่อเติมเอง (Leases) null คือใช้ของเมือง
var leases: Leases
var _town: Town


func _init(town: Town) -> void:
	_town = town


## คนที่อยู่เพิ่มได้ต่อหนึ่งขั้นที่โต
static func places(area: int) -> int:
	return maxi(area / BuildingTypes.HOME_CELLS, 1)


static func cost_of(area: int) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	for kind: int in BuildingTypes.HOME_COSTS[area]:
		cost[kind] = ceili(BuildingTypes.HOME_COSTS[area][kind] * COST_SHARE)
	return cost


## บ้านหลังนี้โตได้ถึงขั้นไหนจากถนนรอบบ้านตอนนี้
static func limit_of(town: Town, home: Building) -> int:
	if not home.in_quarter:
		return 0
	var most: int = LIMITS.get(town.look_of(home), 0)
	var lot := HomePlan.Lot.of(home)
	var edges := lot.edges()
	var front: Array[Vector2i] = edges[0 if lot.is_free else lot.facing]
	# บ้านริมน้ำเบียดกันสูงขึ้นได้แม้หน้าบ้านเป็นซอยหรือชานไม้
	var by_water := edges.any(func(edge: Array[Vector2i]) -> bool: return edge.filter(town.is_open_water).size() * 2 >= edge.size() and not edge.is_empty())
	if most == 0 or not _is_along(town, front):
		return mini(most, int(by_water))
	var out := Vector2i(Plot.front_of(lot.yaw()).round())
	var is_wide := front.filter(func(cell: Vector2i) -> bool: return town.has_road(cell) and town.has_road(cell + out)).size() * 2 >= front.size()
	var sides := edges.filter(func(edge: Array[Vector2i]) -> bool: return _is_along(town, edge)).size()
	return mini(most, 2 if is_wide or sides >= 2 or by_water else 1)


static func _is_along(town: Town, edge: Array[Vector2i]) -> bool:
	return not edge.is_empty() and edge.filter(town.has_road).size() * 2 >= edge.size()


## เรียกวันละครั้งตอนเย็น lived_in คือบ้านที่มีคนอยู่ หลังที่ยังเตี้ยและใกล้ศาลากลางก่อน
func end_day(lived_in: Dictionary[int, bool]) -> void:
	var ready: Array[Building] = []
	var homes := 0
	for home: Building in _town.buildings.values():
		if not home.in_quarter:
			continue
		homes += 1
		if home.grown < MOST and not home.is_tent and home.is_done() and home.connected and lived_in.has(home.id) and home.grown < limit_of(_town, home):
			ready.append(home)
	var middle := Vector2(_town.world.heart)
	ready.sort_custom(func(a: Building, b: Building) -> bool:
		if a.grown != b.grown:
			return a.grown < b.grown
		var far_a := a.middle().distance_squared_to(middle)
		var far_b := b.middle().distance_squared_to(middle)
		return far_a < far_b if far_a != far_b else a.id < b.id)
	var done: Array[Building] = []
	for home in ready:
		if done.size() > homes / HOMES_PER_EXTRA:
			break
		var cost := cost_of(home.area())
		if cost.keys().any(func(kind: int) -> bool: return _town.stock.amount(kind) < cost[kind] * SPARE + _town.quarter.reserve.get(kind, 0)):
			continue
		if leases and leases.enabled:
			if not leases.buy(leases.family_of(home), cost, SPARE):
				continue
		else:
			_town.stock.spend(cost)
		home.grown += 1
		_town.renew_home(home)
		done.append(home)
	if not done.is_empty():
		_town.homes_grew()
		grew.emit(done)
