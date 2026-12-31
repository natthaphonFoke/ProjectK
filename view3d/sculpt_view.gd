class_name SculptView
extends Node3D
## ตัวชี้ของพู่กันปั้นที่ดิน: วงขอบแนบไปกับเนิน ผา และผิวน้ำ เส้นประตั้งสี่เส้นบอกความสูงที่จะได้
## ผืนที่ลากแล้วเห็นเป็นรูปล่วงหน้าที่ความสูงใหม่ พร้อมป้ายราคาข้างเมาส์

const RING_PARTS := 64
const WIDE := 0.13
const LIFT := 0.10
## เส้นประยาวเท่านี้ เว้นเท่านี้ หนาเท่านี้
const DASH := 0.26
const SPACE := 0.17
const THICK := 0.075
## เส้นประเลยความสูงใหม่ขึ้นไปอีก
const OVER := 0.35
## ป้ายราคาอยู่ห่างเมาส์เท่านี้
const PILL_AT := Vector2(26, -46)
const TINTS: Dictionary[int, Color] = {
	BuildController.Tool.RAISE: Color("ffe9a8"), BuildController.Tool.LOWER: Color("ffc592"), BuildController.Tool.DIG: Color("9fe0ff"),
	BuildController.Tool.FILL: Color("d3f0a0"), BuildController.Tool.RESTORE: Color("ffffff")}
const REFUSED := Color("ff6a55")

var _sim: Simulation
var _build: BuildController
var _zones := ZoneShapes.new(0.12)
var _ring := MeshInstance3D.new()
var _layer := CanvasLayer.new()
var _pill := PanelContainer.new()
var _count := Kit.title("", 14)
var _price := HBoxContainer.new()
## จุดกลางวงที่ตามเมาส์อย่างนุ่มนวล
var _at := Vector2.INF
var _tint := Color.WHITE


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	add_child(_zones)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.disable_fog = true
	material.render_priority = 2
	_ring.material_override = material
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	WaterMirror.hide_from(_ring)
	_layer.layer = 0
	add_child(_layer)
	_pill.theme_type_variation = &"PillPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.add_child(_count)
	row.add_child(_price)
	_pill.add_child(row)
	for part: Control in [_pill, row, _count, _price]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_pill)
	build.preview_changed.connect(refresh)
	sim.groundwork.changed.connect(refresh)
	# ปล่อยเมาส์แล้วผืนที่ลากหายไปพร้อมที่ดินเปลี่ยน
	sim.world.land_changed.connect(refresh.unbind(1), CONNECT_DEFERRED)
	refresh()


func is_on() -> bool:
	return BuildController.LAND_WORKS.has(_build.tool)


func refresh() -> void:
	if not is_on():
		if visible:
			visible = false
			_layer.hide()
			_zones.show_zones([] as Array[Dictionary])
			_at = Vector2.INF
		return
	visible = true
	var work := BuildController.LAND_WORKS[_build.tool]
	var cells := _build.land_cells()
	var able := _sim.able_land(cells, work, _build.land_base())
	var cost := Earthworks.cost_of(work, able.size())
	var wage := _sim.groundwork.wage(able.size())
	var is_paid := _sim.town.stock.missing(cost).is_empty() and _sim.trade.coins >= wage
	_tint = TINTS[_build.tool] if is_paid and not able.is_empty() else REFUSED
	var zones: Array[Dictionary] = []
	if not able.is_empty():
		zones.append({"cells": able, "color": _tint, "level": _goal(work, able[0])})
	_zones.show_zones(zones)
	_layer.visible = not able.is_empty()
	_count.text = "%d ช่อง" % able.size()
	Kit.fill_price(_price, cost, 14, wage, _sim.town.stock)
	_price.visible = not cost.is_empty() or wage > 0
	for part: Control in _price.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pill.reset_size()


## ความสูงของพื้นที่จะได้ -INF คือแนบไปกับพื้นเดิม
func _goal(work: Earthworks.Work, cell: Vector2i) -> float:
	match work:
		Earthworks.Work.RAISE:
			return (_build.land_base() + 1) * Relief.RISE
		Earthworks.Work.FILL:
			return _sim.world.level_at(cell) * Relief.RISE
	return -INF


func _process(delta: float) -> void:
	if not is_on():
		return
	var goal := _build.brush_spot()
	_at = goal if _at == Vector2.INF or _at.distance_to(goal) > 8.0 else _at.lerp(goal, 1.0 - exp(-delta * 26.0))
	_draw_ring()
	if _layer.visible:
		var screen := get_viewport().get_visible_rect().size
		_pill.position = (get_viewport().get_mouse_position() + PILL_AT).clamp(Vector2.ZERO, screen - _pill.size).round()


## พื้นหรือผิวน้ำที่เห็นตรงจุดนี้
func _top(point: Vector2) -> float:
	var cell := Vector2i(point.round())
	var ground := Grid3D.height_at(point)
	if _sim.world.in_bounds(cell) and _sim.world.is_water(cell):
		return _sim.world.level_at(cell) * Relief.RISE + GroundView.WATER_HEIGHT
	return ground


func _draw_ring() -> void:
	var reach := _build.land_brush / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots := PackedVector3Array()
	for i in RING_PARTS:
		var point := _at + Vector2.from_angle(TAU * i / RING_PARTS) * reach
		spots.append(Vector3(point.x * Grid3D.CELL, _top(point) + LIFT, point.y * Grid3D.CELL))
	_loop(tool, spots, WIDE, Color(_tint, 0.95))
	# ขอบเข้มบางๆ ให้เห็นบนหิมะและทราย
	_loop(tool, spots, WIDE * 1.9, Color(0.12, 0.10, 0.08, 0.28))
	var work := BuildController.LAND_WORKS[_build.tool]
	var level := _build.land_base() * Relief.RISE
	var goal := level + Relief.RISE if work == Earthworks.Work.RAISE else level - Relief.RISE if work == Earthworks.Work.LOWER else level - 1.2 if work == Earthworks.Work.DIG else level
	if work == Earthworks.Work.RAISE:
		var above := PackedVector3Array()
		for spot in spots:
			above.append(Vector3(spot.x, maxf(goal, spot.y), spot.z))
		_loop(tool, above, WIDE * 0.7, Color(_tint, 0.55))
	var across := get_viewport().get_camera_3d().global_basis.x if get_viewport().get_camera_3d() else Vector3.RIGHT
	for i in 4:
		var foot := spots[(RING_PARTS / 8 + i * RING_PARTS / 4) % RING_PARTS]
		var low := minf(foot.y, goal)
		var high := maxf(maxf(foot.y, goal), low + Relief.RISE * 0.55) + OVER
		var y := low
		while y < high:
			var end := minf(y + DASH, high)
			_quad(tool, Vector3(foot.x, y, foot.z) - across * THICK, Vector3(foot.x, y, foot.z) + across * THICK, Vector3(foot.x, end, foot.z) + across * THICK, Vector3(foot.x, end, foot.z) - across * THICK, Color(_tint, 0.9 if y >= foot.y - 0.01 else 0.45))
			y += DASH + SPACE
	_ring.mesh = tool.commit()


func _loop(tool: SurfaceTool, spots: PackedVector3Array, width: float, color: Color) -> void:
	var count := spots.size()
	var middle := Vector3(_at.x * Grid3D.CELL, 0, _at.y * Grid3D.CELL)
	for i in count:
		var a := spots[i]
		var b := spots[(i + 1) % count]
		var out_a := (Vector3(a.x, 0, a.z) - middle).normalized() * width / 2.0
		var out_b := (Vector3(b.x, 0, b.z) - middle).normalized() * width / 2.0
		_quad(tool, a - out_a, a + out_a, b + out_b, b - out_b, color)


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for corner: Vector3 in [a, b, c, a, c, d]:
		tool.set_color(color)
		tool.add_vertex(corner)
