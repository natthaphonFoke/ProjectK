class_name LandPlansView
extends Node3D
## แผนปรับที่ดินที่จ้างไว้ (Groundwork): ผืนสีจางบนพื้น หมุดไม้ปักรอบแนว และฝุ่นตรงช่องที่คนกำลังขุด

const PEG := Vector3(0.10, 0.55, 0.10)
const PEG_COLOR := Color(0.62, 0.42, 0.26)
## ฝุ่นขึ้นทุกกี่วินาทีที่แต่ละช่อง
const DUST_SECONDS := 1.1
const FADED := 0.55

var _sim: Simulation
var _pop: LandPop
var _zones := ZoneShapes.new(0.07)
var _pegs := MultiMeshInstance3D.new()
var _until_dust := 0.0
var _is_due := true


func _init(sim: Simulation, pop: LandPop) -> void:
	_sim = sim
	_pop = pop
	add_child(_zones)
	var peg := BoxMesh.new()
	peg.size = PEG
	var paint := StandardMaterial3D.new()
	paint.albedo_color = PEG_COLOR
	paint.roughness = 1.0
	peg.material = paint
	_pegs.multimesh = MultiMesh.new()
	_pegs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_pegs.multimesh.mesh = peg
	add_child(_pegs)
	sim.groundwork.changed.connect(func() -> void: _is_due = true)


func _process(delta: float) -> void:
	if _is_due:
		_is_due = false
		_draw_plans()
	if _sim.groundwork.is_empty():
		return
	_until_dust -= delta
	if _until_dust > 0.0:
		return
	_until_dust = DUST_SECONDS
	for villager in _sim.villagers:
		if villager.task == Villager.Task.DIG and not villager.is_walking():
			_pop.kick_up(_sim.groundwork.cell_of(villager))


func _draw_plans() -> void:
	var zones: Array[Dictionary] = []
	var spots: Array[Transform3D] = []
	for order in _sim.groundwork.orders():
		var cells: Array[Vector2i] = []
		cells.assign(order.left.keys())
		var tool: int = BuildController.LAND_WORKS.find_key(order.work)
		zones.append({"cells": cells, "color": Color(SculptView.TINTS[tool], FADED)})
		for cell in cells:
			for step in Town.NEIGHBORS:
				if not order.left.has(cell + step):
					var at := Vector2(cell) + Vector2(step) * 0.5
					var place := Grid3D.to_water(at) if _sim.world.is_water(cell) else Grid3D.to_world(at)
					spots.append(Transform3D(Basis(Vector3.UP, (cell.x * 7 + cell.y * 13) * 0.4), place + Vector3.UP * PEG.y * 0.4))
	_zones.show_zones(zones)
	_pegs.multimesh.instance_count = spots.size()
	for i in spots.size():
		_pegs.multimesh.set_instance_transform(i, spots[i])
