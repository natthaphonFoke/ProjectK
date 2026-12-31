class_name ClearingMarks
extends CanvasLayer
## ป้ายเล็กเหนือที่ที่รอถาง บอกว่าเหลืออีกกี่ช่อง หนึ่งป้ายต่อหนึ่งดง

const REFRESH_SECONDS := 0.5
const HIGH := 3.0
const ICON := 30.0

var _sim: Simulation
var _until_refresh := 0.0
var _pills: Array[PanelContainer] = []
var _spots: Array[Vector3] = []


func _init(sim: Simulation) -> void:
	_sim = sim
	layer = 0


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()
	var camera := get_viewport().get_camera_3d()
	for i in _spots.size():
		var pill := _pills[i]
		pill.visible = camera != null and not camera.is_position_behind(_spots[i])
		if pill.visible:
			pill.position = (camera.unproject_position(_spots[i]) - Vector2(pill.size.x / 2.0, pill.size.y)).round()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	_spots.clear()
	var groups := groups_of(_sim.clearing.cells())
	for i in groups.size():
		if _pills.size() <= i:
			_add_pill()
		var middle := Vector2.ZERO
		for cell in groups[i]:
			middle += Vector2(cell) / groups[i].size()
		_spots.append(Grid3D.to_world(middle) + Vector3.UP * HIGH)
		(_pills[i].get_child(0).get_child(1) as Label).text = str(groups[i].size())
		var trees := groups[i].filter(_sim.clearing.is_tree).size()
		(_pills[i].get_child(0).get_child(0) as TextureRect).texture = Kit.picture(&"card_zone_wood" if trees * 2 >= groups[i].size() else &"card_zone_stone")
		_pills[i].reset_size()
	for i in range(groups.size(), _pills.size()):
		_pills[i].hide()


func _add_pill() -> void:
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"PillPanel"
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 2)
	row.add_child(Kit.image(Kit.picture(&"card_zone_wood"), ICON))
	row.add_child(Kit.title("", 15))
	pill.add_child(row)
	# ไม่กินคลิก ผู้เล่นยังระบายหรือวางของตรงนั้นได้
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in row.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)
	_pills.append(pill)


## ช่องที่ติดกันรวมเป็นดงเดียว นับทแยงด้วย
static func groups_of(cells: Dictionary[Vector2i, bool]) -> Array[Array]:
	var groups: Array[Array] = []
	var seen: Dictionary[Vector2i, bool] = {}
	for start in cells:
		if seen.has(start):
			continue
		seen[start] = true
		var group: Array[Vector2i] = [start]
		var head := 0
		while head < group.size():
			for near in Town.cells_in(Rect2i(group[head], Vector2i.ONE).grow(1)):
				if cells.has(near) and not seen.has(near):
					seen[near] = true
					group.append(near)
			head += 1
		groups.append(group)
	return groups
