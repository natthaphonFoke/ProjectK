class_name Ruins
extends RefCounted
## ซากโบราณในป่า: คนแรกที่เดินผ่านใกล้ๆ อาจเจอหีบเก่า แต่ละแห่งเจอได้ครั้งเดียว

signal found(villager: Villager, coins: int)

const LOOK_SECONDS := 2.0
## เห็นซากได้จากกี่ช่อง และโอกาสเจอหีบต่อการมองหนึ่งครั้ง
const REACH := 2.6
const CHANCE := 0.12
const COINS := Vector2i(35, 80)

## แห่งที่เจอหีบไปแล้ว
var searched: Array[Vector2i] = []
var _sim: Simulation
var _rng: RandomNumberGenerator


func _init(sim: Simulation, rng: RandomNumberGenerator) -> void:
	_sim = sim
	_rng = rng


## ยังมีหีบที่ไม่มีใครเจออยู่หรือไม่
func has_chest(cell: Vector2i) -> bool:
	return cell not in searched


func tick(now: int) -> void:
	if now % roundi(LOOK_SECONDS / Simulation.STEP) != 0:
		return
	for cell in _sim.town.ruins():
		if not has_chest(cell):
			continue
		for villager in _sim.villagers:
			if not villager.indoors and villager.position.distance_squared_to(cell) < REACH * REACH and _rng.randf() < CHANCE:
				searched.append(cell)
				var coins := _rng.randi_range(COINS.x, COINS.y)
				_sim.trade.earn(coins)
				_sim.memories.record(villager, Memories.Kind.TREASURE)
				_sim.chronicle.add(Chronicle.Kind.STORY, "%s เจอหีบเก่าในซากโบราณกลางป่า ได้ %d เหรียญ" % [villager.name, coins])
				found.emit(villager, coins)
				break


func to_data() -> Dictionary:
	return {"searched": searched.duplicate()}


func load_data(data: Dictionary) -> void:
	searched.assign(data.get("searched", []))
