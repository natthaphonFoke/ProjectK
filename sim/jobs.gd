class_name Jobs
extends RefCounted
## งานประจำ: เขตงานและอาคารแต่ละหลังเปิดรับคน แล้วชาวบ้านมาสมัครเองตามที่ถนัด
## มีงานประจำแล้วเลือกทำงานนั้นก่อน แต่ยังไปช่วยงานอื่นเมื่อเมืองขาด

signal hired(villager: Villager, trade: Goods.Kind)

const TITLES: Dictionary[int, String] = {
	Goods.Kind.WOOD: "คนตัดไม้", Goods.Kind.STONE: "ช่างหิน", Goods.Kind.CROPS: "ชาวไร่", Goods.Kind.MEAT: "นายพราน",
	Goods.Kind.BREAD: "คนทำขนมปัง", Goods.Kind.WOOL: "คนเลี้ยงแกะ", Goods.Kind.CLOTH: "ช่างทอผ้า", Goods.Kind.ALE: "คนหมักเอล",
	Goods.Kind.ORE: "คนขุดแร่", Goods.Kind.TOOLS: "ช่างตีเหล็ก", Goods.Kind.FISH: "ชาวประมง", Goods.Kind.FRUIT: "ชาวสวนผลไม้",
}
## ที่ว่างต่ออาคารหนึ่งหลัง โรงงานรับเท่า Crafts.MAX_WORKERS
const POSTS: Dictionary[StringName, int] = {
	BuildingTypes.FARM: 3, BuildingTypes.HUNTER: 2, BuildingTypes.FISHERY: 2, BuildingTypes.ORCHARD: 3, BuildingTypes.PASTURE: 2, BuildingTypes.MINE: 3}
## เขตตัดไม้และขุดหินรับหนึ่งคนต่อช่องเท่านี้
const ZONE_CELLS := 6
const MOST_IN_ZONE := 8
## งานประจำของตัวเองน่าทำกว่างานอื่นเท่านี้
const FACTOR := 1.8
const GIFT := 1.6
const HABIT := 1.7
const CHECK_TICKS := 50
const MORNING := 7.0

var minds: Minds
var market: Market
## ร้านของคนนี้ เจ้าของร้านไม่เปลี่ยนงาน ตั้งโดย Simulation
var keeps_shop: Callable
var _town: Town
var _zones: WorkZones
var _villagers: Array[Villager]
var _work: WorkSystem


func _init(town: Town, zones: WorkZones, villagers: Array[Villager], work: WorkSystem) -> void:
	_town = town
	_zones = zones
	_villagers = villagers
	_work = work


## ที่ว่างทั้งหมดของแต่ละอาชีพ รวมที่มีคนทำแล้ว
func posts() -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	var groups := _zones.cells_by_kind()
	for kind in groups:
		if TITLES.has(kind) and not groups[kind].is_empty():
			found[kind] = mini(ceili(groups[kind].size() / float(ZONE_CELLS)), MOST_IN_ZONE)
	if _work.harvest and _work.harvest.enabled:
		for kind in Harvest.PLACES:
			if not _work.harvest.cells(kind).is_empty():
				found[kind] = maxi(found.get(kind, 0), _work.harvest.most_workers(kind))
	for building: Building in _town.buildings.values():
		if not building.connected:
			continue
		if POSTS.has(building.type):
			var kind := BuildingTypes.PRODUCES[building.type]
			found[kind] = found.get(kind, 0) + POSTS[building.type]
		elif Crafts.RECIPES.has(building.type):
			var made: int = Crafts.RECIPES[building.type].makes
			found[made] = found.get(made, 0) + Crafts.MAX_WORKERS
	if _town.forages:
		for kind in WorkSystem.WILD:
			if not _work.wild_cells(kind).is_empty():
				found[kind] = found.get(kind, 0) + WorkSystem.WILD_WORKERS
	for kind: int in found.keys():
		if not _town.stock.is_buying(kind):
			found.erase(kind)
	return found


func workers_of(trade: int) -> Array[Villager]:
	return _villagers.filter(func(villager: Villager) -> bool: return villager.trade == trade)


## คนที่ว่างงานมาสมัคร คนที่งานหมดแล้วออกหางานใหม่ เรียกทุก CHECK_TICKS
func update() -> void:
	var free := posts()
	for villager in _villagers:
		if villager.trade == -1:
			continue
		if Heroes.is_hero(villager) or not free.has(villager.trade):
			villager.trade = -1
			villager.trade_days = 0
		else:
			free[villager.trade] -= 1
	for villager in _villagers:
		if villager.trade != -1 or villager.post != &"" or Heroes.is_hero(villager) or villager.health < 0.5:
			continue
		# คนไม่ค่อยอยากทำงานใช้เวลานานกว่าจะมาสมัคร
		var will := minds.drive_of(villager) if minds else 1.0
		if will >= 0.8 or minds._luck(villager, 6) < will * 0.12:
			_take(villager, free)


## เช้าๆ แต่ละคนคิดใหม่ว่างานไหนเหมาะกับตัวเอง คนที่อยากเป็นยอดฝีมือไม่เปลี่ยนใจ
func reconsider() -> void:
	var free := posts()
	for villager in _villagers:
		if villager.trade != -1:
			free[villager.trade] = free.get(villager.trade, 0) - 1
	for villager in _villagers:
		if villager.trade == -1 or villager.dream == Minds.Dream.MASTER or keeps_shop.is_valid() and keeps_shop.call(villager) != null:
			continue
		free[villager.trade] += 1
		_take(villager, free)


## ครบวัน นับวันที่ทำงานเดิมต่อเนื่อง เรียกก่อนล้างยอดของวัน
func end_day() -> void:
	for villager in _villagers:
		if villager.trade != -1 and villager.labor >= 1.0:
			villager.trade_days += 1


func _take(villager: Villager, free: Dictionary[int, int]) -> void:
	var best := -1
	var best_score := 0.0
	for kind in free:
		if free[kind] <= 0:
			continue
		var skill := Skills.FOR_GOODS[kind]
		var wage_pull := market.job_wage_multiplier(kind as Goods.Kind) if market != null else 1.0
		var score := _work.need_of(kind, _town.stock.amount(kind)) * _work.skill_factor(villager, kind) * wage_pull \
			* (GIFT if skill == villager.gift else 1.0) * (HABIT if kind == villager.trade else 1.0) / (1.0 + 0.35 * workers_of(kind).size())
		if score > best_score:
			best = kind
			best_score = score
	if best == -1:
		best = villager.trade
	if best == -1:
		return
	free[best] -= 1
	if best == villager.trade:
		return
	villager.trade = best
	villager.trade_days = 0
	hired.emit(villager, best)
