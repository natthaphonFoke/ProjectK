class_name StoryPanel
extends PanelContainer
## เหตุการณ์ที่รอผู้เล่นเลือก มีสองทาง บอกผลของแต่ละทางไว้ก่อน

const REFRESH_SECONDS := 0.25

var _sim: Simulation
var _title := Label.new()
var _text := Label.new()
var _buttons: Array[Button] = []
var _hints: Array[Label] = []
var _time := ProgressBar.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	_title.add_theme_font_size_override(&"font_size", 20)
	_title.modulate = Color("ffe08a")
	column.add_child(_title)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 440.0
	column.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	column.add_child(row)
	for choice in 2:
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(side)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(214.0, 40.0)
		button.pressed.connect(func() -> void: sim.stories.choose(choice))
		side.add_child(button)
		_buttons.append(button)
		var hint := Label.new()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override(&"font_size", 13)
		hint.modulate.a = 0.8
		hint.custom_minimum_size.x = 214.0
		side.add_child(hint)
		_hints.append(hint)
	_time.max_value = Stories.PATIENCE
	_time.show_percentage = false
	_time.custom_minimum_size.y = 6.0
	column.add_child(_time)
	sim.stories.came.connect(_fill)
	sim.stories.ended.connect(func(_kind: Stories.Kind, _choice: int, _result: String) -> void: hide())
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0 or _sim.stories.pending.is_empty():
		return
	_until_refresh = REFRESH_SECONDS
	_time.value = _sim.stories.pending.time_left
	_buttons[0].disabled = not _sim.stories.can_choose(0)


func _fill() -> void:
	var stories := _sim.stories
	visible = not stories.pending.is_empty()
	if not visible:
		return
	var kind: int = stories.pending.kind
	_title.text = Stories.TITLES[kind]
	_text.text = stories.fill(Stories.TEXTS[kind])
	for choice in 2:
		_buttons[choice].text = stories.fill(Stories.CHOICES[kind][choice][0])
		_hints[choice].text = stories.fill(Stories.CHOICES[kind][choice][1])
	var price := Goods.describe(stories.cost())
	if stories.coin_cost() > 0:
		price = "เหรียญ %d" % stories.coin_cost()
	if not price.is_empty():
		_hints[0].text = "จ่าย %s\n%s" % [price, _hints[0].text]
	_until_refresh = 0.0
	# ป้ายที่ตัดบรรทัดรู้ความสูงจริงหลังจัดวางหนึ่งครั้ง
	reset_size.call_deferred()
