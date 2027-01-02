class_name ClearingMarks
extends CanvasLayer
## ป้ายเล็กเหนือที่ที่รอถาง ทั้งทางที่ลากไว้และใต้อาคารที่รอสร้าง (T171) บอกว่าเหลืออีกกี่ช่อง หนึ่งป้ายต่อหนึ่งดง
## ใน SimpleTown กดที่ป้ายแล้วจ้างคนว่างมาตัดทันที (UrgentWork) ท้ายป้ายบอกค่าจ้าง แล้วเปลี่ยนเป็นมีใครกำลังไปหรือยัง (T166)

const REFRESH_SECONDS := 0.5
const HIGH := 4.5
const ICON := 30.0

var _sim: Simulation
var _crew: PlotCrew
var _until_refresh := 0.0
var _pills: Array[Pill] = []
var _spots: Array[Vector3] = []


class Pill:
	extends PanelContainer
	signal chosen(cells: Array[Vector2i])

	var cells: Array[Vector2i] = []
	var icon := Kit.image(Kit.picture(&"card_zone_wood"), ICON)
	var count := Kit.title("", 15)
	var _chip := PanelContainer.new()
	var _word := Kit.label("จ้างด่วน", 13)
	var _wage := HBoxContainer.new()
	var _is_hireable := false
	var _is_rushed := false
	var _is_pressed := false
	var _is_over := false

	func _init() -> void:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 2)
		row.add_child(icon)
		row.add_child(count)
		var inside := HBoxContainer.new()
		inside.add_theme_constant_override(&"separation", 4)
		inside.add_child(_word)
		inside.add_child(_wage)
		_chip.add_child(inside)
		_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_chip.hide()
		var gap := Control.new()
		gap.custom_minimum_size.x = 2.0
		row.add_child(gap)
		row.add_child(_chip)
		add_child(row)
		for part: Control in [row, icon, count, _chip, inside, _word, _wage, gap]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		mouse_entered.connect(_point_at.bind(true))
		mouse_exited.connect(_point_at.bind(false))
		_paint()

	## ยังจ้างได้อีก wage ทองแดง หรือ news บอกว่างานที่จ้างไว้ไปถึงไหน
	func tell(wage: int, purse: int, news: String) -> void:
		_is_hireable = wage > 0
		_is_rushed = not _is_hireable
		_chip.show()
		_wage.visible = _is_hireable
		_word.text = "จ้างด่วน" if _is_hireable else news
		if _is_hireable:
			Kit.fill_money(_wage, wage, 13, Kit.BAD if wage > purse else Kit.INK)
		tooltip_text = "กดเพื่อจ้างคนว่างมาทำตรงนี้ก่อนงานอื่น จ่าย %s" % Currency.text(wage) if _is_hireable else ""
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _is_hireable else Control.CURSOR_ARROW
		_paint()

	func _point_at(is_over: bool) -> void:
		_is_over = is_over
		_paint()

	func _paint() -> void:
		var paper := Kit.patch(Color(Kit.PICKED if _is_over and _is_hireable else Kit.PAPER, 0.96), 10, 6.0)
		paper.shadow_size = 3
		paper.shadow_color = Color(0, 0, 0, 0.22)
		add_theme_stylebox_override(&"panel", paper)
		_chip.add_theme_stylebox_override(&"panel", Kit.patch(Kit.PICKED if _is_rushed else Kit.RING, 7, 6.0))

	## กดป้ายได้แม้ถือเครื่องมืออยู่ แต่ถ้ากำลังลากอะไรในฉาก ป้ายไม่ขวางเมาส์
	func heed_mouse() -> void:
		var is_dragging := Input.get_mouse_button_mask() != 0 and not _is_pressed
		mouse_filter = Control.MOUSE_FILTER_STOP if _is_hireable and not is_dragging or _is_pressed else Control.MOUSE_FILTER_IGNORE

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press == null or press.button_index != MOUSE_BUTTON_LEFT:
			return
		if _is_pressed and not press.pressed and Rect2(Vector2.ZERO, size).has_point(press.position):
			chosen.emit(cells)
		_is_pressed = press.pressed


func _init(sim: Simulation) -> void:
	_sim = sim
	_crew = sim.simple.works.crew if sim.simple and sim.simple.works else null
	layer = 0
	if _crew:
		_crew.urgent.hired.connect(func(_count: int, _copper: int) -> void: _until_refresh = 0.0)
		_crew.urgent.finished.connect(func() -> void: _until_refresh = 0.0)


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
			pill.heed_mouse()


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
		var pill := _pills[i]
		pill.cells.assign(groups[i])
		pill.count.text = str(groups[i].size())
		var trees := groups[i].filter(_sim.clearing.is_tree).size()
		pill.icon.texture = Kit.picture(&"card_zone_wood" if trees * 2 >= groups[i].size() else &"card_zone_stone")
		if _crew:
			pill.tell(_crew.urgent.cost_of(pill.cells), _sim.trade.coins, _news_of(pill.cells))
		pill.reset_size()
	for i in range(groups.size(), _pills.size()):
		_pills[i].hide()


func _news_of(cells: Array[Vector2i]) -> String:
	var coming := _crew.rushing_to(cells)
	return "มา %d คน" % coming if coming > 0 else _crew.urgent_trouble(cells)


func _add_pill() -> void:
	var pill := Pill.new()
	if _crew:
		pill.chosen.connect(_crew.urgent.hire)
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
