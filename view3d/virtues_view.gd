class_name VirtuesView
extends Node3D
## ผืนที่ดินมีจุดเด่น ขึ้นสีพร้อมป้ายตอนเลือกอาคารที่เหมาะกับมัน หรือตอนเปิดดู "ดินและลม" ผืนในหมอกยังไม่บอก

const COLORS: Dictionary[int, Color] = {
	Virtues.Kind.WHEAT: Color("ffc21f"), Virtues.Kind.GREENS: Color("b0623a"), Virtues.Kind.FRUIT: Color("e8695a"),
	Virtues.Kind.WIND: Color("6cc3e8"), Virtues.Kind.ORE: Color("9a7fd0")}
## สูงพ้นปลายหญ้าสั้น ไม่อย่างนั้นหญ้าบังสี
const HEIGHT := 0.30
const HIGH := 1.2

var _sim: Simulation
var _build: BuildController
var _marks := MarksView.new(HEIGHT)
var _layer := CanvasLayer.new()
var _pills: Array[PanelContainer] = []
var _spots: Array[Vector3] = []
## สิ่งที่แสดงอยู่ ไม่เปลี่ยนก็ไม่วาดใหม่
var _shown := []


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	_layer.layer = 0
	add_child(_layer)
	add_child(_marks)
	build.preview_changed.connect(refresh)


## แบบที่ควรขึ้นสีตอนนี้
func kinds() -> Array:
	if not _sim.virtues.enabled:
		return []
	if _build.shows_land:
		return Virtues.NAMES.keys()
	return Virtues.SUITS.get(_build.building_type, []) if _build.tool == BuildController.Tool.BUILDING else []


func refresh() -> void:
	var now := kinds()
	if now.is_empty():
		if _shown:
			_shown = []
			_spots.clear()
			_marks.show_marks([] as Array[Dictionary])
			_layer.hide()
		return
	# หมอกเปิดเพิ่มระหว่างดูอยู่ได้ จึงนับช่องที่เห็นด้วย
	var seen: Array[Dictionary] = []
	var count := 0
	for patch in _sim.virtues.patches:
		if patch.kind in now:
			var cells: Array = patch.cells.filter(func(cell: Vector2i) -> bool: return not _sim.fog.is_hidden(cell))
			if cells:
				seen.append({"kind": patch.kind, "cells": cells, "middle": patch.middle})
				count += cells.size()
	if _shown == [now, count]:
		return
	_shown = [now, count]
	var marks: Array[Dictionary] = []
	_spots.clear()
	for i in seen.size():
		var tint := COLORS[seen[i].kind]
		for cell: Vector2i in seen[i].cells:
			marks.append({"rect": Rect2i(cell, Vector2i.ONE), "color": Color(tint, 0.42), "filled": true})
			marks.append({"rect": Rect2i(cell, Vector2i.ONE), "color": Color(tint, 0.95), "filled": false})
		var middle: Vector2i = seen[i].middle
		if middle not in seen[i].cells:
			middle = seen[i].cells[seen[i].cells.size() / 2]
		_spots.append(Grid3D.to_world(Vector2(middle)) + Vector3.UP * HIGH)
		if _pills.size() <= i:
			_pills.append(_pill())
		var row := _pills[i].get_child(0)
		(row.get_child(0) as ColorRect).color = tint
		(row.get_child(1) as Label).text = Virtues.NAMES[seen[i].kind]
		(row.get_child(2) as Label).text = Virtues.WHY[seen[i].kind]
		_pills[i].reset_size()
	_marks.show_marks(marks)
	_layer.show()


func _process(_delta: float) -> void:
	if _shown.is_empty():
		return
	var camera := get_viewport().get_camera_3d()
	for i in _pills.size():
		if i >= _spots.size():
			_pills[i].hide()
			continue
		# ไกลแล้วเหลือแค่ชื่อ
		var far := camera != null and camera.global_position.distance_to(_spots[i]) > PlanMarks.FAR
		var why: Label = _pills[i].get_child(0).get_child(2)
		if why.visible == far:
			why.visible = not far
			_pills[i].reset_size()
		_pills[i].visible = camera != null and not camera.is_position_behind(_spots[i])
		if _pills[i].visible:
			_pills[i].position = (camera.unproject_position(_spots[i]) - Vector2(_pills[i].size.x / 2.0, _pills[i].size.y)).round()


func _pill() -> PanelContainer:
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"PillPanel"
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(12, 12)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	row.add_child(Kit.title("", 13))
	row.add_child(Kit.label("", 12, Kit.SOFT))
	pill.add_child(row)
	for part: Control in [pill, row] + row.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(pill)
	return pill
