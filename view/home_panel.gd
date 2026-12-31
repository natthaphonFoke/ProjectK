class_name HomePanel
extends PanelContainer
## การ์ดของบ้านหลังหนึ่ง: ภาพตอนนี้เทียบกับหลังยกระดับ ได้อะไรเพิ่ม ใครอยู่ ราคา และปุ่มยกระดับ

signal person_chosen(villager: Villager)
## home เป็น null เมื่อปิด
signal chosen(home: Building)

const REFRESH_SECONDS := 0.4
const WIDTH := 292.0
const PICTURE := Vector2(140, 122)
const FACE := 34.0

var home: Building
var _sim: Simulation
var _title: Label
var _pictures: Array[TextureRect] = []
var _names: Array[Label] = []
var _next := VBoxContainer.new()
var _arrow := Kit.image(Kit.glyph(&"arrow"), 20.0)
var _cells := GridContainer.new()
var _faces := HFlowContainer.new()
var _living := Kit.label("", 12, Kit.SOFT)
var _price := HBoxContainer.new()
var _go: Button
var _reason := Kit.label("", 12, Kit.BAD)
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	column.add_child(Kit.header("บ้าน", close, "ปิด", Kit.picture(&"tile_homes"), Kit.LINE_GREEN))
	_title = column.find_child("Title", true, false)
	var pair := HBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override(&"separation", 0)
	column.add_child(pair)
	for i in 2:
		var side := VBoxContainer.new() if i == 0 else _next
		side.add_theme_constant_override(&"separation", -2)
		if i == 1:
			pair.add_child(_arrow)
		pair.add_child(side)
		var picture := TextureRect.new()
		picture.custom_minimum_size = PICTURE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		side.add_child(picture)
		_pictures.append(picture)
		var name := Kit.title("", 15)
		side.add_child(name)
		_names.append(name)
	_cells.columns = 3
	_cells.add_theme_constant_override(&"h_separation", 0)
	column.add_child(_cells)
	for cell: Array in [[&"people", "อยู่ได้"], [&"coin", "ภาษีต่อวัน"], [&"mood_4", "ความสุข"]]:
		_cells.add_child(_create_cell(cell[0], cell[1], _cells.get_child_count() < 2))
	var people := HBoxContainer.new()
	people.add_theme_constant_override(&"separation", 8)
	column.add_child(people)
	people.add_child(_living)
	_faces.add_theme_constant_override(&"h_separation", 3)
	_faces.add_theme_constant_override(&"v_separation", 3)
	_faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	people.add_child(_faces)
	_price.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_price)
	_go = Kit.button("", Kit.glyph(&"star"), _upgrade)
	_go.custom_minimum_size.y = 36.0
	column.add_child(_go)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_reason)
	hide()


static func _create_cell(symbol: StringName, text: String, is_ruled: bool) -> PanelContainer:
	var cell := Kit.cell(is_ruled)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", -2)
	cell.add_child(column)
	column.add_child(Kit.label(text, 11, Kit.SOFT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	column.add_child(row)
	row.add_child(Kit.image(Kit.picture(symbol), 20.0))
	row.add_child(Kit.title("", 16))
	row.add_child(Kit.title("", 16))
	return cell


func open(target: Building) -> void:
	home = target
	chosen.emit(home)
	show()
	_refresh()


func close() -> void:
	if home:
		home = null
		chosen.emit(null)
	hide()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if visible and _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var town := _sim.town
	if home == null or not town.buildings.has(home.id):
		close()
		return
	var whole := town.home_to_upgrade(home.origin)
	if whole and whole != home:
		home = whole
		chosen.emit(home)
	var site := town.site_of(home)
	if home.is_tent:
		_show_tent(site)
		return
	var is_top := home.tier >= BuildingTypes.MAX_TIER
	var next := mini(home.tier + 1, BuildingTypes.MAX_TIER)
	_title.text = town.name_of(home)
	for i in 2:
		var tier := home.tier if i == 0 else next
		if i == 0 or not is_top:
			_pictures[i].texture = HomePictures.of(home, tier, site)
		_names[i].text = BuildingTypes.TIER_NAMES[tier]
	_names[0].add_theme_color_override(&"font_color", Kit.SOFT if not is_top else Kit.TITLE)
	_next.visible = not is_top
	_arrow.visible = not is_top
	_pictures[0].custom_minimum_size.x = WIDTH if is_top else PICTURE.x
	_fill(0, str(Housing.places_of(home)), str(Housing.places_of(home, next)))
	_fill(1, str(Taxes.coins_of(home)), str(Taxes.coins_of(home, next)))
	_fill(2, "%d" % roundi(Memories.joy_of_tier(home.tier) * 100.0), "%d" % roundi(Memories.joy_of_tier(next) * 100.0))
	var uses := Taxes.uses_of(home, next)
	(_cells.get_child(1) as Control).tooltip_text = "จ่ายทุกเย็นถ้าได้ใช้ %s จากคลัง" % Goods.describe(uses) if uses else "ขั้นนี้ยังไม่จ่ายภาษี"
	(_cells.get_child(0) as Control).tooltip_text = _growth_text()
	_show_people()
	var error := town.check_upgrade(home.origin)
	_price.visible = not is_top
	_go.visible = not is_top
	if not is_top:
		Kit.fill_price(_price, town.upgrade_cost_of(home), 15, 0, town.stock)
		_go.text = "ยกระดับเป็น%s" % BuildingTypes.TIER_NAMES[next]
		_go.disabled = error != Town.UpgradeError.OK
	_reason.add_theme_color_override(&"font_color", Kit.BAD)
	_reason.visible = not is_top and error != Town.UpgradeError.OK
	_reason.text = "กำลังสร้างอยู่" if not home.is_done() else "ต้องติดถนนก่อน" if error == Town.UpgradeError.NOT_HOME \
		else "ในคลังขาด %s" % Goods.describe(town.stock.missing(town.upgrade_cost_of(home))) if error == Town.UpgradeError.CANT_AFFORD else BuildController.UPGRADE_TEXT[error]
	reset_size()


## เต็นท์: เทียบกับบ้านที่ครอบครัวกำลังเก็บเงินสร้าง ผู้เล่นไม่ต้องกดอะไร
func _show_tent(site: HomeSite) -> void:
	var town := _sim.town
	var house := HomeSite.of(town, HomePlan.Lot.of(home))
	house.look = site.look
	house.style = site.style
	house.is_wooden = town.home_level() < BuildingLevels.LAST
	_title.text = town.name_of(home)
	_pictures[0].texture = HomePictures.of(home, 0, site)
	_pictures[1].texture = HomePictures.of(home, 0, house)
	_names[0].text = "เต็นท์"
	_names[1].text = BuildingTypes.TIER_NAMES[0]
	_names[0].add_theme_color_override(&"font_color", Kit.SOFT)
	_next.show()
	_arrow.show()
	_pictures[0].custom_minimum_size.x = PICTURE.x
	_fill(0, str(Housing.places_of(home)), str(Housing.places_of(home, 0)))
	_fill(1, "0", "0")
	_fill(2, "%d" % roundi(Memories.TENT_EFFECT * 100.0), "0")
	(_cells.get_child(0) as Control).tooltip_text = ""
	(_cells.get_child(1) as Control).tooltip_text = "ค่าเช่าที่ดินวันละ %d เหรียญ" % Leases.rent_of(home)
	_show_people()
	var cost := town.quarter.worth_as_house(home)
	var price := Leases.price_of(cost)
	var saved := home.fund
	var missing := town.stock.missing(cost)
	_price.show()
	Kit.fill_price(_price, cost, 15, 0, town.stock)
	_go.hide()
	_reason.show()
	_reason.add_theme_color_override(&"font_color", Kit.BAD if saved >= price and missing else Kit.SOFT)
	_reason.text = "ค่าเช่าวันละ %d เหรียญ\n%s" % [Leases.rent_of(home), "เก็บเงินสร้างบ้านได้ %d จาก %d เหรียญ" % [saved, price] if saved < price
		else "เงินครบแล้ว แต่ในคลังขาด %s" % Goods.describe(missing) if missing else "ต้องติดถนนก่อนจึงสร้างได้" if not home.connected else "เงินครบแล้ว จะซื้อของสร้างบ้านเย็นนี้"]
	reset_size()


## บ้านโตเองได้อีกไหม และต้องทำอะไร
func _growth_text() -> String:
	var most := HomeGrowth.limit_of(_sim.town, home)
	if home.grown < most:
		return "บ้านหลังนี้จะต่อเติมสูงขึ้นเองเมื่อมีคนอยู่และในคลังมีของเหลือ"
	if most == 1 and HomeGrowth.LIMITS.get(_sim.town.look_of(home), 0) > 1:
		return "ถนนหน้าบ้านกว้างขึ้น มีถนนสองด้าน หรือบ้านติดน้ำและหันหาถนน บ้านจะต่อเติมได้อีกขั้น"
	return "หน้าบ้านติดถนนแล้วบ้านจะต่อเติมสูงขึ้นเอง" if home.in_quarter and home.grown == 0 and HomeGrowth.LIMITS.has(_sim.town.look_of(home)) else ""


## เลขตอนนี้สีหม่น ถ้าหลังยกระดับดีขึ้นมีเลขใหม่สีเขียวต่อท้าย
func _fill(index: int, now: String, then: String) -> void:
	var row := _cells.get_child(index).get_child(0).get_child(1)
	var first: Label = row.get_child(1)
	var second: Label = row.get_child(2)
	first.text = now
	first.add_theme_color_override(&"font_color", Kit.SOFT if now != then else Kit.INK)
	second.text = "→ " + then
	second.add_theme_color_override(&"font_color", Kit.GOOD)
	second.visible = now != then


func _show_people() -> void:
	var people := _sim.villagers.filter(func(who: Villager) -> bool: return who.home == home.id)
	_living.text = "คนในบ้าน %d" % people.size() if people else "ยังไม่มีคนอยู่"
	while _faces.get_child_count() < people.size():
		var button := Button.new()
		button.theme_type_variation = &"PlainButton"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2.ONE * FACE
		var face := Kit.portrait(null, FACE)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(face)
		button.pressed.connect(func() -> void: person_chosen.emit(button.get_meta(&"who")))
		_faces.add_child(button)
	_faces.visible = not people.is_empty()
	for i in _faces.get_child_count():
		var button: Button = _faces.get_child(i)
		button.visible = i < people.size()
		if button.visible:
			button.set_meta(&"who", people[i])
			button.tooltip_text = "%s\n%s" % [people[i].name, VillagerPanel.activity(people[i])]
			(button.get_child(0) as TextureRect).texture = Portraits.of(people[i])


func _upgrade() -> void:
	if _sim.town.upgrade(home.origin):
		_refresh()
