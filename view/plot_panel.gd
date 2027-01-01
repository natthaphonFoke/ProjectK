class_name PlotPanel
extends PanelContainer
## การ์ดของโรงตัดไม้หรือโรงหินที่คลิก (T150): ภาพตอนนี้เทียบกับเลเวลถัดไป และปุ่มอัปเกรด ยังไม่ใช้ของ

## plot เป็น null เมื่อปิด
signal chosen(plot: Building)

const WIDTH := 292.0
const PICTURE := Vector2(132, 116)
## ภาพการ์ดของเลเวล 1 และ 2
const PICTURES: Dictionary[StringName, Array] = {
	BuildingTypes.LUMBER_CAMP: [&"card_lumber_camp", &"card_lumber_camp_2"],
	BuildingTypes.STONE_YARD: [&"card_stone_yard", &"card_stone_yard_2"],
}

var plot: Building
var _sim: Simulation
var _build: BuildController
var _title: Label
var _sides: Array[VBoxContainer] = []
var _pictures: Array[TextureRect] = []
var _names: Array[Label] = []
var _arrow := Kit.image(Kit.glyph(&"arrow"), 20.0)
var _go: Button
var _note := Kit.label("", 12, Kit.SOFT)
var _seen := -1


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	theme_type_variation = &"WindowPanel"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -12.0
	offset_right = -12.0
	offset_top = 12.0
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	column.add_child(Kit.header("โรง", close, "ปิด", Kit.glyph(&"star"), Kit.LINE_GREEN))
	_title = column.find_child("Title", true, false)
	var pair := HBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override(&"separation", 2)
	column.add_child(pair)
	for i in 2:
		if i == 1:
			pair.add_child(_arrow)
		var side := VBoxContainer.new()
		side.add_theme_constant_override(&"separation", -2)
		pair.add_child(side)
		_sides.append(side)
		var picture := TextureRect.new()
		picture.custom_minimum_size = PICTURE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		side.add_child(picture)
		_pictures.append(picture)
		var name := Kit.title("เลเวล %d" % (i + 1), 15)
		side.add_child(name)
		_names.append(name)
	_go = Kit.button("", Kit.glyph(&"star"), _improve)
	_go.custom_minimum_size.y = 36.0
	column.add_child(_go)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	hide()


## คลิกที่อื่นหรืออาคารที่ไม่มีเลเวลคือปิด
func open(target: Building) -> void:
	if target == null or not PICTURES.has(target.type):
		close()
		return
	plot = target
	_refresh()
	show()
	chosen.emit(plot)


func close() -> void:
	hide()
	if plot:
		plot = null
		chosen.emit(null)


func _process(_delta: float) -> void:
	if plot == null:
		return
	if not _sim.town.buildings.has(plot.id) or _build.tool != BuildController.Tool.NONE:
		close()
	elif _seen != _sim.town.version:
		_refresh()
		chosen.emit(plot)


func _refresh() -> void:
	_seen = _sim.town.version
	var error := _sim.town.check_improve(plot)
	var is_top := error == Town.ImproveError.FINISHED
	_title.text = _sim.town.name_of(plot)
	for i in 2:
		_pictures[i].texture = Kit.picture(PICTURES[plot.type][i])
	# เลเวลสูงสุดแล้วเห็นแต่ภาพของเลเวลนั้น
	_sides[0].visible = not is_top
	_arrow.visible = not is_top
	_names[0].add_theme_color_override(&"font_color", Kit.SOFT)
	_go.visible = not is_top
	_go.text = "อัปเกรดเป็นเลเวล %d" % (plot.tier + 2)
	_go.disabled = error != Town.ImproveError.OK
	_note.add_theme_color_override(&"font_color", Kit.BAD if error == Town.ImproveError.NO_ROOM else Kit.SOFT)
	_note.text = note_of(error, _sim.town.is_old_size(plot))
	reset_size()


static func note_of(error: Town.ImproveError, is_old: bool) -> String:
	match error:
		Town.ImproveError.FINISHED:
			return "เลเวลสูงสุดแล้ว"
		Town.ImproveError.NO_ROOM:
			return "ที่ไม่พอ โรงต้องใช้ 4x4 ช่อง\nรื้อทางหรือบ้านที่ติดโรงออกก่อน"
	return "โรงจะขยายเป็น 4x4 ช่อง ต้นไม้ที่ติดโรงจะหายไป" if is_old else "ตอนนี้ยังไม่ต้องใช้ของ"


func _improve() -> void:
	if plot:
		_sim.town.improve(plot)
