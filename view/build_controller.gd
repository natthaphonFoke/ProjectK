class_name BuildController
extends Node
## รับคำสั่งก่อสร้างจากเมาส์ ใช้ได้ทั้งภาพ 2D และ 3D
## ฝั่งแสดงผลบอกว่าเมาส์ชี้ช่องไหนผ่าน pick และวาดตัวอย่างตาม marks()

signal tool_changed
signal preview_changed

enum Tool { NONE, ROAD, BUILDING, DEMOLISH, ZONE_WOOD, ZONE_STONE, ZONE_CLEAR, FLAG_ATTACK, FLAG_DEFEND, FLAG_POST, UPGRADE, DECOR }

const OK_COLOR := Color(0.4, 1.0, 0.4, 0.55)
const BAD_COLOR := Color(1.0, 0.25, 0.2, 0.6)
const ZONE_GOODS: Dictionary[int, Goods.Kind] = {
	Tool.ZONE_WOOD: Goods.Kind.WOOD,
	Tool.ZONE_STONE: Goods.Kind.STONE,
}
const FLAG_ORDERS: Dictionary[int, Battle.Order] = {
	Tool.FLAG_ATTACK: Battle.Order.ATTACK, Tool.FLAG_DEFEND: Battle.Order.DEFEND,
}
const FLAG_COLORS: Dictionary[int, Color] = {
	Tool.FLAG_ATTACK: Color(1.0, 0.4, 0.3, 0.55), Tool.FLAG_DEFEND: Color(0.4, 0.65, 1.0, 0.55),
}
const POST_COLOR := Color(0.95, 0.72, 0.25, 0.55)
## ระยะรบกวนของโรงงาน และบ้านหรือโรงงานที่เกี่ยวข้อง
const NOISE_COLOR := Color(1.0, 0.62, 0.2, 0.55)
const NO_CELL := Vector2i(-9999, -9999)
const ERROR_TEXT: Dictionary[int, String] = {
	Town.BuildError.OK: "",
	Town.BuildError.OUT_OF_BOUNDS: "อยู่นอกแผนที่",
	Town.BuildError.BAD_TERRAIN: "สร้างได้บนทุ่งหญ้าเท่านั้น",
	Town.BuildError.OCCUPIED: "มีสิ่งก่อสร้างอยู่แล้ว",
	Town.BuildError.CANT_AFFORD: "ทรัพยากรไม่พอ",
	Town.BuildError.TOO_EARLY: "ยังสร้างไม่ได้ในยุคนี้",
	Town.BuildError.ONLY_ONE: "มีได้หลังเดียว",
	Town.BuildError.NOT_CLOSE: "ต้องเป็นเมืองพี่เมืองน้องกันก่อน",
	Town.BuildError.NO_COINS: "เหรียญไม่พอ",
}
const UPGRADE_TEXT: Dictionary[int, String] = {
	Town.UpgradeError.OK: "",
	Town.UpgradeError.NOT_HOME: "คลิกที่บ้านที่ติดถนน",
	Town.UpgradeError.ALREADY_FINE: "บ้านหลังนี้งามแล้ว",
	Town.UpgradeError.NO_TAVERN: "ต้องมีโรงเตี๊ยมก่อน",
	Town.UpgradeError.CANT_AFFORD: "ทรัพยากรไม่พอ",
	Town.UpgradeError.TOO_EARLY: "ยกระดับต่อเป็นคฤหาสน์ได้ในยุคเมือง",
}

var sim: Simulation
var town: Town:
	get:
		return sim.town
## คืนช่องที่เมาส์ชี้อยู่
var pick: Callable
var tool := Tool.NONE
var building_type: StringName
## ทิศที่ผู้เล่นหมุนไว้ -1 คือหันหาถนนเอง
var turned := -1
var _hover := NO_CELL
var _drag_start := NO_CELL
var _erasing_roads := false
## กดค้างแล้วลากเพื่อวางของตกแต่งต่อเนื่อง
var _painting := false


func select_tool(new_tool: Tool, type: StringName = &"") -> void:
	tool = new_tool
	building_type = type
	# เลือกของที่ยังสร้างไม่ได้ คนจะไปหาของที่ขาดมาให้
	if tool == Tool.BUILDING:
		sim.gather_for(BuildingTypes.cost_of(type))
	elif tool == Tool.DECOR:
		sim.gather_for(Decor.cost_of(type))
	_drag_start = NO_CELL
	_erasing_roads = false
	_painting = false
	turned = -1
	preview_changed.emit()
	tool_changed.emit()


## เหตุผลที่วางตรงที่ชี้อยู่ไม่ได้ ว่างเปล่าถ้าวางได้
func problem_text() -> String:
	match tool:
		Tool.BUILDING:
			var error := town.check_building(building_type, _building_origin())
			if error == Town.BuildError.CANT_AFFORD:
				var cost := BuildingTypes.cost_of(building_type)
				var missing := town.stock.missing(cost)
				if cost.values().max() > town.stock.capacity:
					return "คลังเก็บได้ชนิดละ %d แต่ต้องใช้ %d สร้างคลังเพิ่มก่อน" % [town.stock.capacity, cost.values().max()]
				return "%s ขาด %s" % [ERROR_TEXT[error], Goods.describe(missing)]
			return ERROR_TEXT[error]
		Tool.DECOR:
			var error := sim.check_decor(building_type, _hover)
			if error == Town.BuildError.CANT_AFFORD:
				return "%s ขาด %s" % [ERROR_TEXT[error], Goods.describe(town.stock.missing(Decor.cost_of(building_type)))]
			return ERROR_TEXT[error]
		Tool.UPGRADE:
			var error := town.check_upgrade(_hover)
			if error == Town.UpgradeError.CANT_AFFORD:
				return "%s ขาด %s" % [UPGRADE_TEXT[error], Goods.describe(town.stock.missing(BuildingTypes.upgrade_cost(town.home_to_upgrade(_hover).tier + 1)))]
			return UPGRADE_TEXT[error]
		Tool.ROAD:
			for cell in _road_cells():
				var error := town.check_road(cell)
				if error != Town.BuildError.OK:
					return ERROR_TEXT[error]
	return ""


func hint_text() -> String:
	if tool == Tool.UPGRADE and town.check_upgrade(_hover) == Town.UpgradeError.OK:
		var home := town.building_at(_hover)
		var next := town.home_to_upgrade(_hover).tier + 1
		var text := "คลิกเพื่อยกระดับเป็น%s ใช้ %s" % [BuildingTypes.TIER_NAMES[next], Goods.describe(BuildingTypes.upgrade_cost(next))]
		if home.is_merged():
			text += " (%d/4)" % town.block_of(home).filter(func(part: Building) -> bool: return part.tier >= next).size()
		return text
	if tool == Tool.FLAG_ATTACK:
		return "คลิกที่จะให้บุก คนจะไล่ตามผู้บุกรุกในกรอบ"
	if tool == Tool.FLAG_POST:
		return "คลิกย่านที่ให้ฮีโร่ลาดตระเวน (%d/%d) คลิกธงเดิมเพื่อถอน" % [sim.heroes.posts.size(), Heroes.MAX_POSTS]
	if tool == Tool.FLAG_DEFEND:
		return "คลิกที่จะให้ป้องกัน คนจะยืนรอบธงและสู้ในกรอบ"
	if tool == Tool.DECOR:
		return "บ้านที่จะได้ชื่นชม %d หลัง\nกดค้างแล้วลากเพื่อวางต่อ" % Surroundings.homes_near_decor(town, _hover)
	if tool != Tool.BUILDING:
		return ""
	var lines := PackedStringArray()
	if building_type == BuildingTypes.HUNTER:
		lines.append("สัตว์ป่าในระยะ %d%%" % roundi(Production.hunting_efficiency(town.world, _building_rect()) * 100.0))
	if building_type == BuildingTypes.MINE:
		lines.append("แร่ในระยะ %d%%" % roundi(Production.mining_efficiency(town.world, _building_rect()) * 100.0))
	if Surroundings.CHEER.has(building_type):
		lines.append("บ้านที่จะได้ชื่นชม %d หลัง" % Surroundings.homes_cheered(town, building_type, _building_rect()))
	var near := _noise_partners()
	if building_type == BuildingTypes.COTTAGE and not near.is_empty():
		lines.append("ใกล้%s คนในบ้านจะไม่ค่อยพอใจ" % BuildingTypes.NAMES[near[0].type])
	elif not near.is_empty():
		lines.append("รบกวนบ้านใกล้ๆ %d หลัง วางห่างกว่านี้หรือให้มีป่าคั่นจะดีกว่า" % near.size())
	return "\n".join(lines)


func _process(_delta: float) -> void:
	var cell: Vector2i = pick.call()
	if cell == _hover:
		return
	_hover = cell
	if _erasing_roads and town.has_road(cell):
		town.demolish(cell)
	if _painting:
		sim.place_decor(building_type, cell, turned)
	preview_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		select_tool(Tool.NONE)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool in [Tool.BUILDING, Tool.DECOR]:
		# เริ่มหมุนต่อจากทิศที่เห็นอยู่
		turned = ((planned_building().facing if tool == Tool.BUILDING else town.planned_facing(_hover, turned)) + 1) % 4
		preview_changed.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hover = pick.call()
		if event.pressed:
			_press()
		else:
			_release()
		preview_changed.emit()


func _press() -> void:
	match tool:
		Tool.ROAD, Tool.ZONE_WOOD, Tool.ZONE_STONE, Tool.ZONE_CLEAR:
			_drag_start = _hover
		Tool.BUILDING:
			sim.build(building_type, _building_origin(), turned)
		Tool.DECOR:
			_painting = true
			sim.place_decor(building_type, _hover, turned)
		Tool.UPGRADE:
			town.upgrade(_hover)
		Tool.FLAG_ATTACK, Tool.FLAG_DEFEND:
			if sim.battle.place_flag(FLAG_ORDERS[tool], _hover):
				select_tool(Tool.NONE)
		Tool.FLAG_POST:
			if sim.heroes.toggle_post(_hover):
				select_tool(Tool.NONE)
		Tool.DEMOLISH:
			# ลากต่อเพื่อลบถนนได้ แต่อาคารต้องคลิกทีละหลัง กันลบพลาด
			_erasing_roads = town.has_road(_hover)
			town.demolish(_hover)


func _release() -> void:
	if _drag_start != NO_CELL:
		match tool:
			Tool.ROAD:
				town.place_road(_road_cells())
			Tool.ZONE_WOOD, Tool.ZONE_STONE:
				sim.mark_zone(_drag_rect(), ZONE_GOODS[tool])
			Tool.ZONE_CLEAR:
				sim.zones.clear(_drag_rect())
	_drag_start = NO_CELL
	_erasing_roads = false
	_painting = false


func _building_origin() -> Vector2i:
	var half := BuildingTypes.SIZES[building_type] / 2
	return _hover - Vector2i(half, half)


func _building_rect() -> Rect2i:
	var size := BuildingTypes.SIZES[building_type]
	return Rect2i(_building_origin(), Vector2i(size, size))


func _road_cells() -> Array[Vector2i]:
	return Town.road_path(_hover if _drag_start == NO_CELL else _drag_start, _hover)


func _drag_rect() -> Rect2i:
	var start := _hover if _drag_start == NO_CELL else _drag_start
	return Rect2i(start, _hover - start).abs().grow_individual(0, 0, 1, 1)


## สิ่งที่ต้องวาดบนพื้นตอนนี้ แต่ละชิ้นคือ {rect, color, filled}
func marks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	match tool:
		Tool.ROAD:
			for cell in _road_cells():
				result.append(_fill(Rect2i(cell, Vector2i.ONE), town.check_road(cell) == Town.BuildError.OK))
		Tool.BUILDING:
			if building_type == BuildingTypes.HUNTER:
				result.append(_outline(_building_rect().grow(Production.HUNT_RANGE), OK_COLOR))
			if Surroundings.RANGES.has(building_type):
				result.append(_outline(_building_rect().grow(Surroundings.RANGES[building_type] - 1), NOISE_COLOR))
			if building_type == BuildingTypes.MINE:
				result.append(_outline(_building_rect().grow(Production.MINE_RANGE), OK_COLOR))
			if building_type == BuildingTypes.WATCHTOWER:
				result.append(_outline(_building_rect().grow(roundi(Battle.TOWER_REACH)), FLAG_COLORS[Tool.FLAG_DEFEND]))
			if building_type in [BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN]:
				result.append(_outline(_building_rect().grow(Surroundings.CHEER_RANGES[building_type] - 1), OK_COLOR))
			for other in _noise_partners():
				result.append({"rect": other.footprint().grow(1), "color": NOISE_COLOR, "filled": true})
			result.append(_fill(_building_rect(), can_place()))
		Tool.DECOR:
			result.append(_outline(Rect2i(_hover, Vector2i.ONE).grow(Decor.RANGE), OK_COLOR))
			result.append(_fill(Rect2i(_hover, Vector2i.ONE), can_place()))
		Tool.UPGRADE:
			var home := town.building_at(_hover)
			if home and home.type == BuildingTypes.COTTAGE:
				result.append(_fill(home.block if home.is_merged() else home.footprint(), town.check_upgrade(_hover) == Town.UpgradeError.OK))
		Tool.DEMOLISH:
			if town.can_demolish(_hover):
				var building := town.building_at(_hover)
				result.append(_fill(building.footprint() if building else Rect2i(_hover, Vector2i.ONE), false))
		Tool.ZONE_WOOD, Tool.ZONE_STONE:
			result.append(_outline(_drag_rect(), OK_COLOR))
			for cell in sim.zones.harvestable_in(_drag_rect(), ZONE_GOODS[tool]):
				result.append(_fill(Rect2i(cell, Vector2i.ONE), true))
		Tool.FLAG_ATTACK, Tool.FLAG_DEFEND:
			var reach := roundi(Battle.ATTACK_RANGE if tool == Tool.FLAG_ATTACK else Battle.DEFEND_RANGE)
			result.append(_outline(Rect2i(_hover, Vector2i.ONE).grow(reach), FLAG_COLORS[tool]))
			result.append({"rect": Rect2i(_hover, Vector2i.ONE).grow(1), "color": FLAG_COLORS[tool], "filled": true})
		Tool.FLAG_POST:
			for post: Vector2i in sim.heroes.posts + [_hover]:
				result.append(_outline(Rect2i(post, Vector2i.ONE).grow(roundi(Heroes.POST_RANGE)), POST_COLOR))
			result.append({"rect": Rect2i(_hover, Vector2i.ONE), "color": POST_COLOR, "filled": true})
		Tool.ZONE_CLEAR:
			result.append(_outline(_drag_rect(), BAD_COLOR))
	return result


## บ้านที่จะโดนรบกวน หรือถ้ากำลังวางบ้านคือโรงงานที่รบกวน
func _noise_partners() -> Array[Building]:
	if building_type == BuildingTypes.COTTAGE:
		return Surroundings.noise_near(town, _building_rect())
	return Surroundings.homes_near(town, building_type, _building_rect())


func hovered() -> Vector2i:
	return _hover


func can_place() -> bool:
	if tool == Tool.DECOR:
		return sim.check_decor(building_type, _hover) == Town.BuildError.OK
	return town.check_building(building_type, _building_origin()) == Town.BuildError.OK


## อาคารตัวอย่างที่เมาส์ชี้อยู่ คืน null ถ้าไม่ได้กำลังวางอาคาร
func planned_building() -> Building:
	if tool != Tool.BUILDING:
		return null
	return town.plan_building(building_type, _building_origin(), turned)


func _outline(rect: Rect2i, color: Color) -> Dictionary:
	return {"rect": rect, "color": Color(color, 1.0), "filled": false}


func _fill(rect: Rect2i, ok: bool) -> Dictionary:
	return {"rect": rect, "color": OK_COLOR if ok else BAD_COLOR, "filled": true}
