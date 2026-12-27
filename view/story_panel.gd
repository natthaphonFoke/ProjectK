class_name StoryPanel
extends PanelContainer
## เหตุการณ์ที่รอผู้เล่นเลือก มีสองทาง บอกราคาและผลของแต่ละทางไว้ก่อน

const REFRESH_SECONDS := 0.25

var _sim: Simulation
var _title := Kit.title("", 21)
var _text := Kit.label("", 16)
var _buttons: Array[Button] = []
var _hints: Array[Label] = []
var _prices: Array[HBoxContainer] = []
var _time := Kit.bar(&"brass", 9.0)
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	column.add_child(_title)
	column.add_child(Kit.divider(180.0))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = 470.0
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 14)
	column.add_child(row)
	for choice in 2:
		var side := VBoxContainer.new()
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(side)
		var button := Kit.button("", null, func() -> void: sim.stories.choose(choice))
		button.custom_minimum_size = Vector2(228.0, 42.0)
		side.add_child(button)
		_buttons.append(button)
		var price := HBoxContainer.new()
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_child(price)
		_prices.append(price)
		var hint := Kit.label("", 13, Kit.SOFT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.custom_minimum_size.x = 228.0
		side.add_child(hint)
		_hints.append(hint)
	_time.max_value = Stories.PATIENCE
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
	Kit.fill_price(_prices[0], stories.cost(), 16, stories.coin_cost(), _sim.town.stock)
	_prices[0].visible = _prices[0].get_child_count() > 0
	_until_refresh = 0.0
	# ป้ายที่ตัดบรรทัดรู้ความสูงจริงหลังจัดวางหนึ่งครั้ง
	reset_size.call_deferred()
