class_name BuildController
extends Node
## รับคำสั่งก่อสร้างจากเมาส์ ใช้ได้ทั้งภาพ 2D และ 3D
## ฝั่งแสดงผลบอกว่าเมาส์ชี้ช่องไหนผ่าน pick และวาดตัวอย่างตาม marks()

signal tool_changed
signal preview_changed

enum Tool { NONE, ROAD, BUILDING, ZONE_WOOD, ZONE_STONE, ZONE_CLEAR, FLAG_ATTACK, FLAG_DEFEND, FLAG_POST, UPGRADE, DECOR, HOMES, RAISE, LOWER, DIG, FILL, WORKS, TREES, HUNT, RESTORE, DEMOLISH }

## ขยับไม่เกินกี่จุดและกดไม่นานเกินเท่านี้จึงนับเป็นคลิก
const CLICK_REACH := 6.0
const CLICK_MSEC := 350
const OK_COLOR := Color(0.4, 1.0, 0.4, 0.55)
const BAD_COLOR := Color(1.0, 0.25, 0.2, 0.6)
## สีของพื้นที่ตัดไม้และขุดหินใน SimpleTown
const ZONE_COLORS: Dictionary[int, Color] = {Goods.Kind.WOOD: Color(1.0, 0.76, 0.22), Goods.Kind.STONE: Color(0.80, 0.56, 1.0)}
const ZONE_GOODS: Dictionary[int, Goods.Kind] = {
	Tool.ZONE_WOOD: Goods.Kind.WOOD,
	Tool.ZONE_STONE: Goods.Kind.STONE,
}
const LAND_WORKS: Dictionary[int, Earthworks.Work] = {
	Tool.RAISE: Earthworks.Work.RAISE, Tool.LOWER: Earthworks.Work.LOWER,
	Tool.DIG: Earthworks.Work.DIG, Tool.FILL: Earthworks.Work.FILL,
	Tool.RESTORE: Earthworks.Work.RESTORE,
}
const LAND_TEXT: Dictionary[int, String] = {
	Earthworks.Problem.OUT_OF_BOUNDS: "อยู่นอกแผนที่",
	Earthworks.Problem.IN_FOG: "ยังไม่ได้สำรวจ ส่งคณะสำรวจไปก่อน",
	Earthworks.Problem.IN_USE: "ติดถนน อาคาร หรือย่านบ้าน ต้องเว้นที่ไว้เป็นหน้าผา",
	Earthworks.Problem.NEAR_WATER: "ติดน้ำเกินไป เว้นริมฝั่งไว้หนึ่งช่อง",
	Earthworks.Problem.NEAR_MOUNTAIN: "ติดตัวภูเขา ปรับไม่ได้",
	Earthworks.Problem.TOO_HIGH: "สูงได้อีกไม่เกินนี้ ต้องยกทีละชั้นและเว้นชั้นล่างไว้หนึ่งช่อง",
	Earthworks.Problem.WOULD_SPILL: "น้ำจะล้นลงข้างเนิน ถอยเข้ามา หรือขุดตรงกลางขอบผาที่ตรงเพื่อให้เป็นน้ำตก",
	Earthworks.Problem.WOULD_SHUT_IN: "เมืองจะไม่เหลือทางเข้าออก",
	Earthworks.Problem.CANT_PAY: "เงินค่าแรงไม่พอ",
	Earthworks.Problem.CANT_REACH: "ไกลจากที่ที่คนเดินไปถึง เริ่มจากริมฝั่งก่อน",
	Earthworks.Problem.CHANGED_SINCE: "มีของมาวางหรือที่ดินเปลี่ยนไปแล้ว ย้อนครั้งนั้นไม่ได้",
}
const NOT_HERE_TEXT: Dictionary[int, String] = {
	Tool.RAISE: "ยกได้บนพื้นดินที่สูงเท่าจุดที่เริ่มลาก", Tool.LOWER: "ลดได้เฉพาะบนเนิน",
	Tool.DIG: "ขุดได้บนพื้นราบ", Tool.FILL: "ถมได้เฉพาะในน้ำ",
	Tool.RESTORE: "ตรงนี้ยังเป็นที่ดินเดิม ไม่มีอะไรให้ลบ",
}
const DRY_HINT := "แถวนี้ไม่มีน้ำใช้ ต้องขุดบ่อน้ำใกล้ๆ ด้วย"
const LAND_HINTS: Dictionary[int, String] = {
	Tool.RAISE: "ลากเพื่อจ้างคนมายกพื้นขึ้นหนึ่งชั้น ขอบเป็นหน้าผา ลากทางเดินทับหน้าผาจะได้บันได",
	Tool.LOWER: "ลากเพื่อจ้างคนมาลดเนินลงหนึ่งชั้น",
	Tool.DIG: "ลากเพื่อจ้างคนมาขุดสระหรือลำธาร ขุดถึงริมผาจะเป็นน้ำตก",
	Tool.FILL: "ลากเพื่อจ้างคนมาถมน้ำให้เป็นดิน",
	Tool.RESTORE: "ลากทับแผนที่ยังไม่ได้ทำเพื่อยกเลิก ได้ของคืน ลากทับที่ปรับไปแล้วเพื่อจ้างคนมาคืนเป็นที่ดินเดิม",
}
const MAX_LAND_BRUSH := 6
const FLAG_ORDERS: Dictionary[int, Battle.Order] = {
	Tool.FLAG_ATTACK: Battle.Order.ATTACK, Tool.FLAG_DEFEND: Battle.Order.DEFEND,
}
const FLAG_COLORS: Dictionary[int, Color] = {
	Tool.FLAG_ATTACK: Color(1.0, 0.4, 0.3, 0.55), Tool.FLAG_DEFEND: Color(0.4, 0.65, 1.0, 0.55),
}
const POST_COLOR := Color(0.95, 0.72, 0.25, 0.55)
## ระยะรบกวนของโรงงาน และบ้านหรือโรงงานที่เกี่ยวข้อง
const WATER_COLOR := Color(0.35, 0.75, 1.0, 0.34)
const NOISE_COLOR := Color(1.0, 0.62, 0.2, 0.55)
## ควัน กลิ่น น้ำเสีย ตาม Pollution.Kind
const AIR_COLORS: Array[Color] = [Color("8a3fc0"), Color("e09a14"), Color("6fae10")]
## ย่านบ้านที่ระบายแล้ว และแปลงที่ยังรอของ
const QUARTER_COLOR := Color(1.0, 0.93, 0.76, 0.17)
const LOT_COLOR := Color(1.0, 0.97, 0.88, 0.75)
## บ้านที่จะได้จากกรอบที่ลาก
const FRAME_COLOR := Color(0.45, 0.95, 0.55, 0.42)
const BRUSH_COLOR := Color(1.0, 0.98, 0.90, 0.42)
## ที่เดิมและที่ใหม่ของบ้านที่ต้องขยับ หน้าบ้านใหม่ และลานที่จะได้
const LEAVING_COLOR := Color(1.0, 0.62, 0.30, 0.85)
const MOVED_COLOR := Color(0.42, 0.78, 1.0, 0.42)
const DOOR_COLOR := Color(1.0, 0.98, 0.86, 0.95)
const SQUARE_COLOR := Color(1.0, 0.86, 0.52, 0.5)
## ย่านงานที่ระบายแล้ว
const WORKS_COLOR := Color(0.30, 0.62, 1.0, 0.40)
const WORKS_BRUSH_COLOR := Color(0.62, 0.84, 1.0, 0.45)
const MAX_BRUSH := 3
## เครื่องมือที่ระบายเป็นช่องสี่เหลี่ยมใต้เมาส์ กด R เปลี่ยนขนาด Shift ค้างคือลบ
const BRUSHES: Array[Tool] = [Tool.HOMES, Tool.WORKS, Tool.TREES, Tool.HUNT]
const HUNT_COLOR := Color(1.0, 0.62, 0.16, 0.34)
const HUNT_EDGE_COLOR := Color(1.0, 0.72, 0.28, 0.95)
const HUNT_WAY_COLOR := Color(1.0, 0.95, 0.72, 0.75)
const HUNT_BRUSH_COLOR := Color(1.0, 0.84, 0.50, 0.50)
## ต้นไม้ หิน ทางเดิน ที่จะถูกเก็บออกก่อนสร้าง
## ขอบทางบนยอดไม้และหินที่บังพื้น
const TREE_EDGE_COLOR := Color(1.0, 0.97, 0.88, 0.85)
const CLEAR_COLOR := Color(1.0, 0.80, 0.25, 0.30)
const TREES_COLOR := Color(0.62, 0.95, 0.55, 0.42)
const LAND_COLORS: Dictionary[int, Color] = {
	Tool.RAISE: Color(0.98, 0.90, 0.62, 0.55), Tool.LOWER: Color(0.80, 0.62, 0.42, 0.55),
	Tool.DIG: Color(0.42, 0.78, 1.0, 0.55), Tool.FILL: Color(0.72, 0.86, 0.46, 0.55),
	Tool.RESTORE: Color(1.0, 1.0, 1.0, 0.45),
}
const FAINT_COLOR := Color(1.0, 0.45, 0.35, 0.22)
## ลากย้อนกลับไม่เกินกี่ช่องจึงนับว่าลบปลาย ไกลกว่านั้นคือวนมาตัดแนวเดิม
const TAKE_BACK := 6
## หมุนอาคารและของตกแต่งทีละเท่านี้ และเมาส์ต้องขยับเกินนี้ช่องจึงคิดที่วางใหม่
const TURN := PI / 12.0
const NUDGE := 0.04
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
	Town.BuildError.NO_COINS: "เงินไม่พอ",
	Town.BuildError.TOO_STEEP: "ภูเขาชันเกินไป",
	Town.BuildError.NO_SHORE: "ต้องวางติดฝั่งน้ำ",
	Town.BuildError.IN_FOG: "ยังไม่ได้สำรวจ ส่งคณะสำรวจไปก่อน",
	Town.BuildError.NO_ROOM: "วางไม่ได้ แถวนี้ไม่มีที่พอให้ครอบครัวที่ต้องย้ายบ้าน",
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
## คืนจุดที่เมาส์ชี้ หน่วยเป็นช่อง ไม่มีในภาพ 2D ซึ่งวางตามช่องอย่างเดียว
var pick_point: Callable
## ทุกอย่างวางตรงตามช่อง (เจ้าของสั่ง) ปิดได้จากเทสต์เท่านั้น ผู้เล่นไม่มีปุ่มสลับ
var on_grid := true
## มุมที่ผู้เล่นหมุนไว้ตอนวางอิสระ NAN คือหันหาถนนเอง
var aim := NAN
var tool := Tool.NONE
var building_type: StringName
## ทิศที่ผู้เล่นหมุนไว้ -1 คือหันหาถนนเอง
var turned := -1
## ขนาดพู่กันระบายบ้าน กี่ช่องต่อด้าน
var brush := 2
## ทางที่เลือกวางได้: ชื่อ ผิวทาง ความกว้างเป็นช่อง และความกว้างตอนลากเป็นเส้นอิสระ (0 คือวางตามช่องเสมอ)
## ทางเล็กมาก่อนเพราะพอดีกับตัวคน
const ROADS: Array[Array] = [["ทางดิน", Streets.Way.PATH, 1, 1.0], ["ทางไม้", Streets.Way.BOARDS, 1, 1.0], ["ทางหิน", Streets.Way.COBBLE, 1, 1.0], ["ทางหินกว้าง 2 ช่อง", Streets.Way.COBBLE, 2, 2.0], ["ลานหินกว้าง 3 ช่อง", Streets.Way.COBBLE, 3, 0.0]]
## จุดของเส้นที่ลากห่างกันอย่างน้อยเท่านี้ช่อง และเมาส์ที่ย้อนมาใกล้เส้นเดิมเท่านี้คือลบปลาย
const TRAIL_STEP := 0.15
const TRAIL_BACK := 0.2
var road_choice := 0
## ขนาดของทาง 1 เล็ก 2 กลาง 3 ใหญ่ เปลี่ยนด้วย R
var road_size := 1
const MAX_ROAD_SIZE := 3
const SIZE_NAMES: Array[String] = ["เล็ก", "กลาง", "ใหญ่"]
## ทางหินขนาดเล็ก กลาง และลานใหญ่ คือลำดับนี้ใน ROADS ทางแบบอื่นกว้างขึ้นตามขนาดเอง
const STONE_SIZES: Array[int] = [2, 3, 4]
var road_width: int:
	get:
		return ROADS[STONE_SIZES[road_size - 1]][2] if road_choice in STONE_SIZES else road_size
## ความกว้างของเส้นที่ลากอิสระ 0 คือวางตามช่อง
var line_width: float:
	get:
		return ROADS[STONE_SIZES[road_size - 1]][3] if road_choice in STONE_SIZES else ROADS[road_choice][3] * road_size
## เปิดดูอากาศและน้ำทั้งเมืองอยู่ไหม
var shows_air := false:
	set(on):
		shows_air = on
		preview_changed.emit()
## เปิดดูจุดเด่นของพื้นที่ทั้งแผนที่อยู่ไหม
var shows_land := false:
	set(on):
		shows_land = on
		preview_changed.emit()
## กำลังย้ายจุดของข้อเสนอหรือไซต์ คลิกแล้วส่ง (จุด, มุมเอียง) ให้ on_drop แทนการสร้าง is_ok_at ตรวจจุดเดียวกัน คืน Town.BuildError
var on_drop: Callable
var is_ok_at: Callable
## แปลงของ SimpleTown ที่กำลังย้าย null คือไม่ได้ย้าย ใช้คู่กับ on_drop
var moving: Building
var _hover := NO_CELL
var _right_at := Vector2.INF
var _right_since := 0
var _point := Vector2(NO_CELL)
var _plan: Building
var _planned_for := []
## พู่กันปรับที่ดินกว้างกี่ช่อง ช่องที่ลากผ่านแล้ว และระดับที่เริ่มลาก
var land_brush := 3
var _land_cells: Dictionary[Vector2i, bool] = {}
var _land_base := 0
var _land_problem := Earthworks.Problem.OK
## กำลังลากพู่กันอยู่ และช่องสุดท้ายที่พู่กันผ่าน
var _brushing := false
var _erasing := false
var _brushed := NO_CELL
var _drag_start := NO_CELL
## แนวถนนที่ลากมาแล้ว ลากย้อนกลับคือลบปลาย
var _stroke: Array[Vector2i] = []
## เส้นที่ลากอิสระ หน่วยเป็นช่อง และทางที่จะได้จากเส้นนั้น
var _trail := PackedVector2Array()
var _line: RoadLine
var _line_for := []
## เครื่องมือที่ถืออยู่ก่อนหยิบเครื่องมือรื้อ
var _before_demolish := Tool.NONE
var _type_before := &""
var _sweep_for := []
var _sweep_text := ""
## กดค้างแล้วลากเพื่อวางของตกแต่งต่อเนื่อง
var _painting := false
var _painted_at := Vector2.INF
## ผังบ้านในกรอบที่ลากอยู่ (SimpleTown) และกรอบกับเมืองที่คิดไว้
var _homes_plan: HomePlan
var _homes_for := []
## กำลังลากแนวกำแพงจากจุดนี้ INF คือยังไม่ได้กด สั้นกว่านี้คือคลิกวางขนาดปกติ
var _wall_from := Vector2.INF
var _wall_flipped := false
const WALL_DRAG := 2.0


func is_free() -> bool:
	return pick_point.is_valid() and not on_grid


## กำแพงลากเป็นแนวได้ ไม่ขึ้นกับการจัดตามช่อง
func draws_wall() -> bool:
	return tool == Tool.BUILDING and building_type == BuildingTypes.RAMPART and pick_point.is_valid()


func _is_pulling_wall() -> bool:
	return _wall_from != Vector2.INF and _wall_from.distance_to(_point) >= WALL_DRAG


## หยิบเครื่องมือรื้อ กดอีกครั้งกลับไปวางทาง บ้าน หรือบ่อน้ำที่ถืออยู่ก่อนหน้า
func toggle_demolish() -> void:
	if tool == Tool.DEMOLISH:
		select_tool(_before_demolish, _type_before)
		return
	var is_known := _can_come_back()
	_before_demolish = tool if is_known else Tool.NONE
	_type_before = building_type if is_known else &""
	select_tool(Tool.DEMOLISH)


func _can_come_back() -> bool:
	return tool == Tool.ROAD or (tool == Tool.BUILDING and building_type in BuildingTypes.PLOTS and not is_moving())


## สลับไปมาระหว่างวางกับรื้อได้ไหม
func can_toggle_demolish() -> bool:
	return _can_come_back() or (tool == Tool.DEMOLISH and _before_demolish != Tool.NONE)


## แปลงบ้านและบ่อน้ำที่จะหายไปถ้าปล่อยเมาส์ตรงนี้
func doomed_plots() -> Array[Building]:
	return town.plots_in(_drag_rect()) if tool == Tool.DEMOLISH else [] as Array[Building]


## ลากคลุมของที่จะรื้อ บอกว่ามีอะไรบ้างและอาคารที่จะขาดทาง
func _demolish_hint() -> String:
	var wanted := [_drag_rect(), town.version]
	if wanted != _sweep_for:
		_sweep_for = wanted
		var roads: Dictionary[Vector2i, bool] = {}
		for cell in town.roads_in(_drag_rect()):
			roads[cell] = true
		var parts := PackedStringArray()
		var plots := doomed_plots()
		for type: StringName in BuildingTypes.PLOTS:
			var count := plots.filter(func(plot: Building) -> bool: return plot.type == type).size()
			if count:
				parts.append("%s %d %s" % [BuildingTypes.PLOTS[type], count, BuildingTypes.PLOT_UNITS[type]])
		if not roads.is_empty():
			parts.append("ทาง %d ช่อง" % roads.size())
		_sweep_text = ("คลิกหรือลากคลุม%sที่จะรื้อ" % ("ของ" if sim.simple and SimpleTown.has_plots else "ทาง")) if parts.is_empty() else "รื้อ" + " ".join(parts)
		# เมืองที่มีแค่แปลงบ้านไม่สนใจว่าติดทางไหม
		var lost := 0 if sim.simple else town.cut_off_without(roads)
		if lost:
			_sweep_text += "\nรื้อแล้วอาคาร %d หลังจะไม่ติดทาง" % lost
	return _sweep_text


func select_tool(new_tool: Tool, type: StringName = &"") -> void:
	if new_tool != Tool.DEMOLISH:
		_before_demolish = Tool.NONE
	_wall_from = Vector2.INF
	tool = new_tool
	building_type = type
	on_drop = Callable()
	is_ok_at = Callable()
	moving = null
	# เลือกของที่ยังสร้างไม่ได้ คนจะไปหาของที่ขาดมาให้
	if tool == Tool.BUILDING:
		sim.gather_for(town.price_of(type))
	elif tool == Tool.DECOR:
		sim.gather_for(Decor.cost_of(type))
	# ย่านบ้านที่กำลังโตเก็บของไว้ให้สิ่งที่กำลังจะวางก่อน
	town.quarter.reserve.clear()
	if tool == Tool.BUILDING:
		town.quarter.reserve.assign(town.price_of(type))
	_lift_brush()
	_land_cells.clear()
	_land_problem = Earthworks.Problem.OK
	_drag_start = NO_CELL
	_stroke.clear()
	_trail.clear()
	_painting = false
	turned = -1
	aim = NAN
	preview_changed.emit()
	tool_changed.emit()


## เลือกที่ใหม่ให้ของที่มีคนเสนอหรือไซต์ที่ยังไม่เริ่มสร้าง ตัวแบบตามเมาส์เหมือนตอนวางเอง
func start_move(type: StringName, drop: Callable, check: Callable) -> void:
	select_tool(Tool.BUILDING if BuildingTypes.SIZES.has(type) else Tool.DECOR, type)
	on_drop = drop
	is_ok_at = check
	preview_changed.emit()


## ย้ายแปลงของ SimpleTown วางแล้วเรียก done(ย้ายจริงไหม)
func start_move_plot(plot: Building, done: Callable) -> void:
	select_tool(Tool.BUILDING, plot.type)
	moving = plot
	on_drop = func(origin: Vector2i, to: int) -> void: done.call(sim.move_plot(plot, origin, to))
	is_ok_at = func(origin: Vector2i, to: int) -> Town.BuildError: return town.check_plot_move(plot, town.plan_move(plot, origin, to))
	preview_changed.emit()
	tool_changed.emit()


func is_moving() -> bool:
	return on_drop.is_valid()


## จุดกลางและมุมเอียงที่ตัวแบบอยู่ตอนนี้ แปลงที่กำลังย้ายเป็นมุมแปลงและทิศที่หมุนไว้
func _drop_spot() -> Array:
	if moving:
		return [_building_origin(), turned]
	if tool == Tool.BUILDING:
		var plan := planned_building()
		return [plan.middle(), plan.yaw()]
	return [decor_spot(), decor_yaw()]


func _problem() -> Town.BuildError:
	if is_moving():
		return is_ok_at.callv(_drop_spot())
	return sim.check_decor(building_type, _hover) if tool == Tool.DECOR else town.check_free(planned_building())


## เลือกทางตามลำดับใน ROADS
func select_road(index: int) -> void:
	road_choice = index
	if index in STONE_SIZES:
		road_choice = STONE_SIZES[0]
		road_size = maxi(STONE_SIZES.find(index) + 1, road_size)
	select_tool(Tool.ROAD)


## เหตุผลที่วางตรงที่ชี้อยู่ไม่ได้ ว่างเปล่าถ้าวางได้
func problem_text() -> String:
	match tool:
		Tool.BUILDING when is_on_last():
			return ""
		Tool.BUILDING:
			var error := _problem()
			if town.works and building_type in BuildingTypes.PLOTS and error in [Town.BuildError.CANT_AFFORD, Town.BuildError.NO_COINS]:
				return "ยังขาด %s" % town.works.lack_text(town.works.price_of(building_type))
			if error == Town.BuildError.CANT_AFFORD:
				var plan := planned_building()
				var cost := town.cost_of(plan, plan.level)
				var missing := town.stock.missing(cost)
				if cost.values().max() > town.stock.capacity:
					return "คลังเก็บได้ชนิดละ %d แต่ต้องใช้ %d สร้างคลังเพิ่มก่อน" % [town.stock.capacity, cost.values().max()]
				return "%s ขาด %s" % [ERROR_TEXT[error], Goods.describe(missing)]
			return ERROR_TEXT[error]
		Tool.DECOR:
			var error := _problem()
			if error == Town.BuildError.CANT_AFFORD:
				return "%s ขาด %s" % [ERROR_TEXT[error], Goods.describe(town.stock.missing(Decor.cost_of(building_type)))]
			return ERROR_TEXT[error]
		Tool.UPGRADE:
			var error := town.check_upgrade(_hover)
			if error == Town.UpgradeError.CANT_AFFORD:
				return "%s ขาด %s" % [UPGRADE_TEXT[error], Goods.describe(town.stock.missing(town.upgrade_cost_of(town.home_to_upgrade(_hover))))]
			return UPGRADE_TEXT[error]
		Tool.ROAD:
			var path := _road_cells()
			var error := town.check_path(path)
			if error == Town.BuildError.CANT_AFFORD:
				return "ข้ามน้ำต้องใช้ %s ขาด %s" % [Goods.describe(town.path_cost(path)), Goods.describe(town.stock.missing(town.path_cost(path)))]
			if error not in [Town.BuildError.OK, Town.BuildError.NO_SHORE] and planned_line() and not town.open_parts(planned_line()).is_empty():
				return "ช่วงสีแดงวางไม่ได้ จะเว้นไว้"
			return ERROR_TEXT[error]
		Tool.HOMES when frames_homes():
			if not is_erasing() and planned_homes().is_empty():
				return "ตรงนี้ไม่มีที่ว่างให้สร้างบ้าน"
		Tool.HOMES:
			if not is_erasing() and not _brush_cells().any(func(cell: Vector2i) -> bool: return town.quarter.has(cell) or town.quarter.can_paint(cell)):
				return "ระบายบ้านได้บนทุ่งหญ้าหรือป่า"
		Tool.WORKS:
			if not is_erasing() and not _brush_cells().any(func(cell: Vector2i) -> bool: return sim.works.has(cell) or sim.works.can_paint(cell)):
				return "ระบายย่านงานได้บนทุ่งหญ้าหรือป่าที่ไม่ใช่ย่านบ้าน"
		Tool.HUNT:
			if not is_erasing() and not _brush_cells().any(func(cell: Vector2i) -> bool: return sim.hunting.has(cell) or sim.hunting.can_paint(cell)):
				return "ระบายได้บนป่าที่สำรวจแล้ว ไม่ไกลกว่า %d ช่องจากกระท่อมพราน" % HuntingGrounds.REACH
		Tool.TREES:
			if is_erasing():
				if not _brush_cells().any(sim.groves.can_lift):
					return "ถอนได้เฉพาะต้นไม้ที่ปลูกเอง ป่าเดิมให้ชาวบ้านไปตัด"
			elif not _brush_cells().any(func(cell: Vector2i) -> bool: return sim.groves.can_plant(cell) or sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST):
				return "ปลูกต้นไม้ได้บนทุ่งหญ้าที่ว่าง"
		Tool.RAISE, Tool.LOWER, Tool.DIG, Tool.FILL, Tool.RESTORE:
			return _land_problem_text()
	return ""


func _land_problem_text() -> String:
	var work := LAND_WORKS[tool]
	var problem := _land_problem
	if problem == Earthworks.Problem.OK:
		problem = sim.check_land(land_cells(), work, land_base(), _hover)
	match problem:
		Earthworks.Problem.OK:
			return ""
		Earthworks.Problem.NOT_HERE:
			return NOT_HERE_TEXT[tool]
		Earthworks.Problem.CANT_AFFORD:
			var cost := Earthworks.cost_of(work, sim.able_land(land_cells(), work, land_base()).size())
			return "ทรัพยากรไม่พอ ขาด %s" % Goods.describe(town.stock.missing(cost))
	return LAND_TEXT[problem]


## ช่องที่พู่กันปรับที่ดินจะทำ ทั้งที่ลากผ่านแล้วและที่อยู่ใต้พู่กัน
func land_cells() -> Array[Vector2i]:
	if not _land_cells.is_empty():
		return _land_cells.keys()
	return _land_brush_cells()


func land_base() -> int:
	return _land_base if not _land_cells.is_empty() else Earthworks.base_of(town, _hover, _land_brush_cells(), LAND_WORKS[tool])


func _land_brush_cells(at := _hover) -> Array[Vector2i]:
	# พู่กันใหญ่เป็นวงกลม เนินและเกาะที่ได้จึงมน
	var box := Rect2i(at - Vector2i(land_brush, land_brush) / 2, Vector2i(land_brush, land_brush))
	var middle := Vector2(box.position) + Vector2(land_brush - 1, land_brush - 1) / 2.0
	return Town.cells_in(box.intersection(Rect2i(Vector2i.ZERO, sim.world.size))).filter(func(cell: Vector2i) -> bool:
		return middle.distance_to(cell) <= land_brush / 2.0 + 0.1)


## กลางวงของพู่กันปั้นที่ดิน หน่วยเป็นช่อง ตามเมาส์จริงไม่กระโดดตามช่อง
func brush_spot() -> Vector2:
	var middle := _point if pick_point.is_valid() else Vector2(_hover)
	return middle - (Vector2(0.5, 0.5) if land_brush % 2 == 0 else Vector2.ZERO)


## ย้อนหรือทำซ้ำการปั้นที่ดินครั้งล่าสุด
func step_land(is_redo: bool) -> void:
	if not _land_cells.is_empty():
		return
	var problem := sim.redo_land() if is_redo else sim.undo_land()
	_land_problem = problem if problem != Earthworks.Problem.NOT_HERE else Earthworks.Problem.OK
	preview_changed.emit()


func _land_hint() -> String:
	var lines := PackedStringArray([LAND_HINTS[tool]])
	var able := sim.able_land(land_cells(), LAND_WORKS[tool], land_base())
	if not able.is_empty():
		var cost := Earthworks.cost_of(LAND_WORKS[tool], able.size())
		var parts := PackedStringArray(["%d ช่อง" % able.size()])
		if not cost.is_empty():
			parts.append("ใช้ " + Goods.describe(cost))
		if sim.groundwork.enabled:
			parts.append("ค่าแรง %d เหรียญ" % sim.groundwork.wage(able.size()))
		lines.append(" ".join(parts))
	if not sim.groundwork.is_empty():
		lines.append("รอทำอีก %d ช่อง มีคนทำอยู่ %d คน" % [sim.groundwork.cells_left(), sim.groundwork.workers()])
	lines.append("พู่กันกว้าง %d ช่อง กด R เปลี่ยนขนาด  Ctrl+Z ยกเลิกแผนล่าสุด  Ctrl+Y ทำซ้ำ" % land_brush)
	return "\n".join(lines)


## กด Shift ค้างคือลบย่าน
func is_erasing() -> bool:
	return _erasing if _brushing or is_framing() else Input.is_key_pressed(KEY_SHIFT)


func is_brushing() -> bool:
	return _brushing


func _homes_hint() -> String:
	if sim.simple:
		return _frame_hint()
	var lines := PackedStringArray()
	var quarter := town.quarter
	if is_erasing():
		lines.append("ลากเพื่อลบย่านบ้าน บ้านที่เหลือจะเปลี่ยนตามที่ว่าง")
	elif quarter.is_empty():
		lines.append("กดค้างแล้วลากเพื่อเปิดที่ดินให้เช่า ชาวบ้านจะมากางเต็นท์ แล้วเก็บเงินสร้างบ้านเอง")
	if not quarter.is_empty() and quarter.plan:
		lines.append("ย่านบ้านมี %d หลัง อยู่ได้ %d คน" % [quarter.plan.lots.size(), quarter.places()])
		var needs := quarter.still_needs()
		if quarter.is_leased:
			var tents := town.buildings.values().filter(func(b: Building) -> bool: return b.is_tent).size()
			lines.append("ที่ว่างให้เช่า %d แปลง เต็นท์ %d หลัง" % [quarter.vacant().size(), tents])
		elif not needs.is_empty():
			lines.append("ยังต้องใช้ %s" % Goods.describe(needs))
	var trees := sim.clearing.cells().keys().filter(sim.clearing.is_tree).size()
	if trees > 0:
		lines.append("ชาวบ้านจะมาโค่นต้นไม้ให้อีก %d ต้น โล่งแล้วจึงสร้าง" % trees)
	if not is_erasing() and sim.water.is_dry(Rect2i(_hover, Vector2i.ONE)):
		lines.append(DRY_HINT)
	lines.append("พู่กัน %dx%d กด R เปลี่ยนขนาด, Shift ค้างเพื่อลบ" % [brush, brush])
	return "\n".join(lines)


## ลากกรอบบ้านทีเดียว แทนการระบายย่าน
func frames_homes() -> bool:
	return tool == Tool.HOMES and sim.simple != null


func is_framing() -> bool:
	return frames_homes() and _drag_start != NO_CELL


## กรอบบ้านที่ลากอยู่ กว้างไม่เกิน SimpleTown.MOST_ACROSS และไม่ออกนอกแผนที่
func homes_frame() -> Rect2i:
	var start := _hover if _drag_start == NO_CELL else _drag_start
	var most := Vector2i.ONE * (SimpleTown.MOST_ACROSS - 1)
	return Rect2i(start, (_hover - start).clamp(-most, most)).abs().grow_individual(0, 0, 1, 1).intersection(Rect2i(Vector2i.ZERO, sim.world.size))


func planned_homes() -> Array[HomePlan.Lot]:
	var wanted := [homes_frame(), town.version]
	if wanted != _homes_for:
		_homes_for = wanted
		_homes_plan = sim.simple.plan(homes_frame())
	return _homes_plan.lots


func _frame_hint() -> String:
	var frame := homes_frame()
	if is_erasing():
		var homes := town.homes_in(frame)
		return "จะเอาบ้านออก %d หลัง" % homes.size() if not homes.is_empty() else "ลากคลุมบ้านที่จะเอาออก"
	if not is_framing():
		return "กดค้างแล้วลากเป็นกรอบ บ้านจะขึ้นเต็มกรอบ\nกด Shift ค้างแล้วลาก เพื่อเอาบ้านออก"
	var lots := planned_homes()
	var text := "ได้บ้าน %d หลัง อยู่ได้ %d คน\nกรอบ %d x %d ช่อง" % [lots.size(), SimpleTown.people_in(lots), frame.size.x, frame.size.y]
	if maxi(frame.size.x, frame.size.y) >= SimpleTown.MOST_ACROSS:
		text += " ใหญ่สุดแล้ว"
	return text + "\nปล่อยเมาส์เพื่อสร้าง คลิกขวาเพื่อยกเลิก"


## กรอบ แปลงบ้านแต่ละหลัง และแถบหน้าบ้าน
func _frame_marks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var frame := homes_frame()
	if not frame.has_area():
		return result
	var is_out := is_erasing()
	if is_out:
		for home in town.homes_in(frame):
			result.append(_fill(home.footprint(), false))
	var lots: Array[HomePlan.Lot] = []
	if not is_out:
		lots = planned_homes()
	result.append(_outline(frame, BAD_COLOR if lots.is_empty() else LOT_COLOR))
	for lot in lots:
		result.append(_fill_lot(lot.rect, lot, FRAME_COLOR, true))
		result.append(_fill_lot(lot.rect, lot, LOT_COLOR, false))
		result.append(_door_mark(lot))
	# บ้านทับป่าได้ และบ้านที่จะเอาออกบังพื้นอยู่ จึงต้องเห็นทะลุ
	for mark in result:
		mark["on_trees"] = true
	return result


func _works_hint() -> String:
	var lines := PackedStringArray()
	var works := sim.works
	if is_erasing():
		lines.append("ลากเพื่อลบย่านงาน ร้านที่เปิดแล้วยังอยู่")
	elif works.cells().is_empty():
		lines.append("ระบายข้างถนน ชาวบ้านที่มีฝีมือจะมาเปิดร้านเอง วันละร้าน")
	if not works.cells().is_empty():
		var ideas := works.ideas()
		if ideas.is_empty():
			lines.append("ตอนนี้ยังไม่มีใครอยากเปิดร้านเพิ่ม")
		else:
			lines.append("%s อยากเปิด%s" % [ideas[0].who.name, BuildingTypes.NAMES[ideas[0].type]])
	lines.append("พู่กัน %dx%d กด R เปลี่ยนขนาด, Shift ค้างเพื่อลบ" % [brush, brush])
	return "\n".join(lines)


func _road_hint() -> String:
	var lines := PackedStringArray()
	var cost := town.path_cost(_road_cells())
	var in_the_way := _road_cells().filter(town.can_clear).size()
	if in_the_way > 0:
		lines.append("ต้นไม้และหิน %d ช่อง วางรอไว้ก่อน กดป้ายเพื่อจ้างคนมาตัด" % in_the_way)
	if sim.simple and not cost.is_empty():
		lines.append("ข้ามน้ำถึงอีกฝั่งเป็นสะพาน ไม่ถึงเป็นท่าเรือ")
	elif not cost.is_empty():
		lines.append("ข้ามน้ำใช้ %s ถึงอีกฝั่งเป็นสะพาน ไม่ถึงเป็นท่าเรือ" % Goods.describe(cost))
	elif road_width == 3 and not sim.simple and road_choice in STONE_SIZES:
		lines.append("ลานกว้างที่มีอาคารล้อมจะมีน้ำพุ แผงขายของ และม้านั่ง")
	elif not _stroke.is_empty():
		lines.append("ลากย้อนกลับเพื่อลบปลาย")
	if draws_lines():
		lines.append("ลากเป็นเส้นเหมือนวาดรูป กด Shift ค้างให้ตรง, Ctrl ค้างไม่ให้ปลายดูดเข้าทางเดิม")
	else:
		lines.append("ลากไปตามช่อง กด Shift ค้างให้ตรง")
	lines.append("ขนาด%s กด R เปลี่ยนขนาด" % SIZE_NAMES[road_size - 1])
	return "\n".join(lines)


func _turn_hint() -> String:
	return "กด R หมุนทีละนิด (Shift+R ย้อน)" if is_free() else "กด R เพื่อหมุน"


## ระหว่างลากเห็นว่าแต่ละกระท่อมได้สัตว์กี่ส่วน
func _hunt_hint() -> String:
	var lines := PackedStringArray(["ลากเพื่อลบเขตล่าสัตว์" if is_erasing() else "กดค้างแล้วลากบนป่าเพื่อกำหนดเขตล่าสัตว์"])
	var huts := sim.hunting.huts()
	if huts.is_empty():
		lines.append("ระบายแล้ว %d ช่อง ยังไม่มีกระท่อมพราน กระท่อมละ %d ช่องจึงได้เต็มที่" % [sim.hunting.cells().size(), Production.FULL_FOREST])
	else:
		lines.append("เขต %d ช่อง กระท่อมพราน%s" % [sim.hunting.cells().size(), " ".join(huts.map(func(hut: Building) -> String: return "ได้สัตว์ %d%%" % roundi(sim.hunting.efficiency(hut.footprint()) * 100.0)))])
	lines.append("พู่กัน %dx%d กด R เปลี่ยนขนาด, Shift ค้างเพื่อลบ" % [brush, brush])
	return "\n".join(lines)


## กรอบนี้ได้อะไร และที่เก็บยังว่างไหม
func _zone_hint() -> String:
	if tool == Tool.ZONE_CLEAR:
		var held := sim.zones.cells().filter(func(cell: Vector2i) -> bool: return _drag_rect().has_point(cell)).size()
		return "ยกเลิกพื้นที่ %d ช่อง" % held if held else "ลากคลุมพื้นที่ที่ไม่ให้เก็บแล้ว"
	var kind := ZONE_GOODS[tool]
	var what := "ต้นไม้" if kind == Goods.Kind.WOOD else "ก้อนหิน"
	var cells := sim.zone_cells(_drag_rect(), kind)
	if cells.is_empty():
		var is_far := not sim.zones.harvestable_in(_drag_rect(), kind).is_empty()
		return "ไกลจากศาลากลางเกินไป คนเดินไปไม่ไหว" if is_far else "กดค้างแล้วลากคลุม%s" % what
	var sum: int = cells.reduce(func(total: int, cell: Vector2i) -> int: return total + sim.world.remaining_at(cell), 0)
	var text := "%s %d ช่อง ได้%sราว %d" % [what, cells.size(), Goods.NAMES[kind], sum]
	var idle := sim.simple.works.crew.idle_text(kind)
	return text + ("\n" + idle if idle else "")


func hint_text() -> String:
	if moving:
		return _move_hint()
	if is_moving():
		return "คลิกเพื่อย้ายมาตรงนี้ กด Esc เพื่อไม่ย้าย\n" + _turn_hint()
	if tool == Tool.HOMES:
		return _homes_hint()
	if tool == Tool.WORKS:
		return _works_hint()
	if tool == Tool.HUNT:
		return _hunt_hint()
	if tool == Tool.TREES:
		return "%s\nพู่กัน %dx%d กด R เปลี่ยนขนาด, Shift ค้างเพื่อลบ" % ["ลากเพื่อถอนต้นไม้ที่ปลูกเอง" if is_erasing() else "กดค้างแล้วลากเพื่อปลูกต้นไม้", brush, brush]
	if tool == Tool.ROAD:
		return _road_hint()
	if tool == Tool.DEMOLISH:
		return _demolish_hint()
	if sim.simple and sim.simple.works and tool in [Tool.ZONE_WOOD, Tool.ZONE_STONE, Tool.ZONE_CLEAR]:
		return _zone_hint()
	if LAND_WORKS.has(tool):
		return _land_hint()
	if tool == Tool.UPGRADE and town.check_upgrade(_hover) == Town.UpgradeError.OK:
		var home := town.building_at(_hover)
		var next := town.home_to_upgrade(_hover).tier + 1
		var text := "คลิกเพื่อยกระดับเป็น%s ใช้ %s" % [BuildingTypes.TIER_NAMES[next], Goods.describe(town.upgrade_cost_of(town.home_to_upgrade(_hover)))]
		if home.is_merged():
			text += " (%d/4)" % town.block_of(home).filter(func(part: Building) -> bool: return part.tier >= next).size()
		return text
	if tool == Tool.FLAG_ATTACK:
		return "คลิกที่จะให้บุก คนจะไล่ตามผู้บุกรุกในกรอบ"
	if tool == Tool.FLAG_POST:
		return "คลิกย่านที่ให้ฮีโร่ลาดตระเวน (%d/%d) คลิกจุดเดิมเพื่อถอน" % [sim.heroes.posts.size(), Heroes.MAX_POSTS]
	if tool == Tool.FLAG_DEFEND:
		return "คลิกที่จะให้ป้องกัน คนจะยืนรอบจุดนั้นและสู้ในกรอบ"
	if tool == Tool.DECOR and building_type == Decor.WELL:
		return "%sบ้านที่จะเริ่มมีน้ำใช้ %d หลัง\n%s" % [_shift_text(), sim.water.homes_helped(_hover).size(), _turn_hint()]
	if tool == Tool.DECOR:
		return "%sบ้านที่จะได้ชื่นชม %d หลัง\nกดค้างแล้วลากเพื่อวางต่อ\n%s" % [_shift_text(), Surroundings.homes_near_decor(town, _hover), _turn_hint()]
	if tool != Tool.BUILDING:
		return ""
	if building_type in BuildingTypes.PLOTS:
		return _plot_hint()
	var lines := PackedStringArray([BuildingTypes.NAMES.get(building_type, "")])
	if building_type == BuildingTypes.RAMPART:
		return _wall_hint()
	if building_type == BuildingTypes.HUNTER:
		lines.append("สัตว์ป่าในระยะ %d%%" % roundi(sim.hunting.efficiency(_building_rect()) * 100.0))
	if building_type == BuildingTypes.FISHERY:
		lines.append("ปลาในน้ำรอบๆ %d%%" % roundi(Production.fishing_efficiency(town.world, _building_rect()) * 100.0))
	if building_type == BuildingTypes.MINE:
		lines.append("แร่ในระยะ %d%%" % roundi(Production.mining_efficiency(town.world, _building_rect()) * 100.0))
	if sim.virtues.enabled and Virtues.SUITS.has(building_type) and sim.virtues.factor(building_type, planned_building().cells()) <= 1.0:
		lines.append("ที่ธรรมดา ได้ผล 100%")
	if town.crops.enabled and building_type in Crops.GROWERS and not is_moving():
		lines.append(town.crops.text_of(building_type, sim.virtues.main_kind(Town.cells_in(_building_rect())), 0, sim.day()))
	var clearing := _clearing_text()
	if clearing:
		lines.append(clearing)
	var moved := town.homes_under(planned_building())
	if planned_shift():
		if _shift_text():
			lines.append(_shift_text().strip_edges())
	elif not moved.is_empty():
		lines.append("บ้าน %d หลังจะเปลี่ยนรูปตามที่ที่เหลือ" % moved.size())
	lines.append(_turn_hint())
	return "\n".join(lines)


## ตัวที่เพิ่งวางอยู่ใต้เมาส์พอดี ยังไม่ต้องบอกว่าวางไม่ได้
func is_on_last() -> bool:
	if tool != Tool.BUILDING or building_type not in BuildingTypes.PLOTS or moving:
		return false
	var under := town.building_at(_hover)
	return under != null and under.type == building_type and under.origin == _building_origin()


var _supply_key: Array = []
var _supply := 0


func _plot_hint() -> String:
	var lines := PackedStringArray([BuildingTypes.PLOTS[building_type]])
	if town.works:
		lines[0] += "  สร้าง %d วินาที" % ceili(PlotWorks.seconds_of(building_type, 0))
		if PlotCrew.MAKES.has(building_type):
			lines.append(_supply_text())
	lines.append_array(_gone_text())
	lines.append("คลิกเพื่อวาง กด R หมุน")
	return "\n".join(lines)


func _move_hint() -> String:
	var lines := PackedStringArray(["ย้าย%s" % town.name_of(moving)])
	if town.works and PlotCrew.MAKES.has(moving.type):
		lines.append(_supply_text())
	lines.append_array(_gone_text())
	lines.append("คลิกเพื่อย้ายมาตรงนี้ กด R หมุน\nคลิกขวาหรือ Esc เพื่อไม่ย้าย")
	return "\n".join(lines)


func _gone_text() -> PackedStringArray:
	var gone := planned_building().cells().filter(town.can_clear).size() if can_place() else 0
	return PackedStringArray([("มีต้นไม้และหิน %d ช่อง คนว่างจะมาตัดก่อนสร้าง" if town.works else "ต้นไม้และหิน %d ช่องตรงนี้จะหายไป") % gone] if gone > 0 else [])


## ต้นไม้หรือหินที่คนงานจะเดินไปถึงถ้าวางโรงตรงนี้ นับใหม่เมื่อเมาส์ย้ายช่อง
func _supply_text() -> String:
	var tier := moving.tier if moving else 0
	var key := [building_type, tier, _building_origin(), town.version]
	if _supply_key != key:
		_supply_key = key
		_supply = town.works.crew.supply(building_type, planned_building().middle(), tier)
	var thing := "ต้นไม้" if building_type == BuildingTypes.LUMBER_CAMP else "ก้อนหิน"
	return "มี%sในระยะ %d ช่อง" % [thing, _supply] if _supply else "แถวนี้ไม่มี%sให้คนงาน" % thing


## ช่องที่วางไม่ได้เป็นแผ่นแดง และกรอบบนต้นไม้ที่ต้องตัดก่อน ตัวบ้านเห็นเป็นของจริงแบบจาง (HomesteadModel)
func _plot_marks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if is_on_last():
		return result
	for cell in planned_building().cells():
		if moving and town.building_at(cell) == moving:
			continue
		if not sim.world.in_bounds(cell) or town.check_ground(cell, true) != Town.BuildError.OK:
			result.append(_fill(Rect2i(cell, Vector2i.ONE), false))
		elif town.can_clear(cell):
			result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": TREE_EDGE_COLOR, "filled": false, "on_trees": true})
	return result


## ที่ชี้อยู่ดีตรงไหน และควรเลี่ยงเพราะอะไร คิดจากของจริงรอบจุดนั้น ถ้าไม่มีอะไรพิเศษใช้คำแนะนำทั่วไปของอาคาร (Tips)
func verdict() -> Dictionary[StringName, PackedStringArray]:
	var good := PackedStringArray()
	var bad := PackedStringArray()
	if tool != Tool.BUILDING or not BuildingTypes.NAMES.has(building_type):
		return {}
	if building_type == BuildingTypes.RAMPART or not sim.world.in_bounds(_hover):
		return {&"good": [Tips.good_of(building_type)] as PackedStringArray, &"bad": bad}
	if sim.virtues.enabled and Virtues.SUITS.has(building_type) and sim.virtues.factor(building_type, planned_building().cells()) > 1.0:
		good.append(_land_text())
	if Surroundings.CHEER.has(building_type):
		var many := Surroundings.homes_cheered(town, building_type, _building_rect())
		if many:
			good.append("บ้าน %d หลังจะได้ชื่นชม" % many)
	var near := _noise_partners()
	if building_type == BuildingTypes.COTTAGE and not near.is_empty():
		bad.append("ใกล้%s คนในบ้านจะไม่ค่อยพอใจ" % BuildingTypes.NAMES[near[0].type])
	elif not near.is_empty():
		bad.append("รบกวนบ้านใกล้ๆ %d หลัง วางห่างกว่านี้หรือให้มีป่าคั่นจะดีกว่า" % near.size())
	var smoked := sim.pollution.homes_hit(building_type, _building_rect())
	if not smoked.is_empty():
		bad.append("ลมพัดไป%s บ้าน %d หลังจะโดนควันหรือกลิ่น" % [Pollution.WIND_NAMES[int(sim.season())], smoked.size()])
	if sim.pollution.would_spill(building_type, _building_rect()):
		bad.append("น้ำเสียจะไหลลงท้ายน้ำ คนที่ตักน้ำตรงนั้นป่วยง่าย")
	if building_type == BuildingTypes.COTTAGE and sim.water.is_dry(_building_rect()):
		bad.append(DRY_HINT)
	if not town.is_by_road(planned_building()):
		bad.append("ยังไม่ติดถนน ต้องมีถนนมาถึงจึงใช้งานได้")
	if good.is_empty():
		good.append(Tips.good_of(building_type))
	if bad.is_empty():
		bad.append(Tips.bad_of(building_type))
	return {&"good": good, &"bad": bad}


## ของที่ชาวบ้านต้องเก็บออกก่อนสร้างตรงที่ชี้
func _clearing_text() -> String:
	if not can_place():
		return ""
	var plan := planned_building()
	var parts := PackedStringArray()
	var cells := plan.cells()
	var trees := cells.filter(sim.clearing.is_tree).size()
	var rocks := cells.filter(func(cell: Vector2i) -> bool: return town.world.terrain_at(cell) == WorldMap.Terrain.ROCK).size()
	var roads := town.roads_under(plan).size()
	if trees:
		parts.append("ต้นไม้ %d ต้น" % trees)
	if rocks:
		parts.append("หิน %d ก้อน" % rocks)
	if roads:
		parts.append("ทางเดิน %d ช่อง" % roads)
	if parts.is_empty():
		return ""
	var text := "ชาวบ้านจะเก็บ%sออกก่อนแล้วจึงสร้าง" % " ".join(parts)
	var lost := town.cut_off_by(plan)
	return text + ("\nรื้อทางตรงนี้แล้ว อาคาร %d หลังจะไม่ติดถนน" % lost if lost else "")


## ที่ตรงนี้เหมาะกับอาคารที่เลือกแค่ไหน
func _land_text() -> String:
	var cells := planned_building().cells()
	var best: Array = Virtues.SUITS[building_type]
	var good := sim.virtues.factor(building_type, cells)
	if good > 1.0:
		var kind := sim.virtues.main_kind(cells)
		return "%s ได้ผล %d%%" % [Virtues.NAMES[kind] if kind in best else "คาบ%s" % Virtues.NAMES[best[0]], roundi(good * 100.0)]
	return "ที่ธรรมดา ได้ผล 100% ตรงที่ขึ้นสีได้มากกว่า"


## บ้านที่ต้องขยับถ้าวางตรงที่ชี้อยู่ null คือไม่มีบ้านต้องขยับหรือวางไม่ได้
func planned_shift() -> HomeShift:
	if not town.quarter.makes_room or not sim.world.in_bounds(_hover):
		return null
	var shift: HomeShift = null
	if tool == Tool.BUILDING and town.room_for(planned_building()) == Town.BuildError.OK:
		shift = town.room_for_building(planned_building())
	elif tool == Tool.DECOR and town.quarter.has(_hover) and town.check_decor(building_type, _hover) in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
		shift = town.room_for_decor(building_type, _hover)
	return shift if shift and shift.is_ok else null


func _shift_text() -> String:
	var shift := planned_shift()
	var parts := PackedStringArray()
	if shift and not shift.moves.is_empty():
		parts.append("บ้าน %d หลังจะขยับไปตรงบ้านสีฟ้า ทุกครอบครัวมีบ้านครบ" % shift.moves.size())
		var small := shift.moves.filter(func(move: HomeShift.Move) -> bool: return move.lot.area() < move.home.area()).size()
		if small:
			parts.append("ในนั้น %d หลังจะเล็กลง" % small)
	if shift and not shift.square.is_empty():
		parts.append("มีลานทางเดิน บ้านรอบๆ หันหน้าเข้าหา")
	return "\n".join(parts) + "\n" if not parts.is_empty() else ""


## ลาน หญ้าที่ย่านขยายไป และแปลงใหม่ของบ้านที่ขยับ แถบหนาคือหน้าบ้าน
func _shift_marks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var shift := planned_shift()
	if shift == null:
		return result
	for cell in shift.square:
		result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": SQUARE_COLOR, "filled": true})
	for cell in shift.added:
		result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": BRUSH_COLOR, "filled": true})
	for move in shift.moves:
		result.append(_fill_lot(move.home.footprint(), HomePlan.Lot.of(move.home), LEAVING_COLOR, false))
		result.append(_fill_lot(move.lot.rect, move.lot, MOVED_COLOR, true))
		result.append(_fill_lot(move.lot.rect, move.lot, MOVED_COLOR, false))
		result.append(_door_mark(move.lot))
	return result


func _door_mark(lot: HomePlan.Lot) -> Dictionary:
	var front := Plot.front_of(lot.yaw())
	var wide := Vector2(lot.front())
	return {"rect": lot.rect, "plot": {"corners": Plot.corners(lot.middle() + front * (wide.y / 2.0 - 0.14), Vector2(wide.x * 0.6, 0.2), lot.yaw())}, "color": DOOR_COLOR, "filled": true}


func _fill_lot(rect: Rect2i, lot: HomePlan.Lot, color: Color, is_filled: bool) -> Dictionary:
	return {"rect": rect, "plot": lot.outline(), "color": color, "filled": is_filled}


func _process(_delta: float) -> void:
	var is_moved := _aim_at_mouse()
	var cell: Vector2i = pick.call()
	if _painting and is_free():
		_paint_along()
	if is_moved and not _trail.is_empty():
		_trail_to(_point)
	if cell == _hover:
		if is_moved and tool in [Tool.BUILDING, Tool.DECOR, Tool.ROAD]:
			preview_changed.emit()
		return
	_hover = cell
	if not _stroke.is_empty():
		_draw_to(cell)
	_land_problem = Earthworks.Problem.OK
	if not _land_cells.is_empty():
		_land_to(cell)
	if _painting and not is_free():
		sim.place_decor(building_type, cell, turned)
	if _brushing:
		_brush_to(cell)
	preview_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	# กำลังลากกรอบบ้านอยู่ คลิกขวาหรือ Esc เลิกแค่กรอบนี้
	if is_framing() and (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT or event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE):
		_drag_start = NO_CELL
		_right_at = Vector2.INF
		preview_changed.emit()
		get_viewport().set_input_as_handled()
		return
	# คลิกขวาสั้นๆ วางเครื่องมือลง กดค้างแล้วลากยังหมุนกล้องได้
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right_at = event.position
			_right_since = Time.get_ticks_msec()
		elif event.position.distance_to(_right_at) < CLICK_REACH and Time.get_ticks_msec() - _right_since < CLICK_MSEC and tool != Tool.NONE:
			select_tool(Tool.NONE)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		select_tool(Tool.NONE)
	elif event is InputEventKey and event.pressed and event.ctrl_pressed and event.physical_keycode in [KEY_Z, KEY_Y] and LAND_WORKS.has(tool):
		step_land(event.physical_keycode == KEY_Y or event.shift_pressed)
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool == Tool.BUILDING and _is_pulling_wall():
		_wall_flipped = not _wall_flipped
		preview_changed.emit()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool in [Tool.BUILDING, Tool.DECOR] and (is_free() or draws_wall()):
		var now := planned_building().yaw() if tool == Tool.BUILDING else decor_yaw()
		var way := -1.0 if event.shift_pressed else 1.0
		# ลงมุมที่หาร 15 องศาลงตัวเสมอ จึงหมุนกลับมาตรงได้ ตามช่องหมุนทีละ 90 องศา
		var turn := TURN if is_free() else PI / 2.0
		aim = (floorf(now / turn * way + 0.01) + 1.0) * turn * way
		preview_changed.emit()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool in [Tool.BUILDING, Tool.DECOR]:
		# เริ่มหมุนต่อจากทิศที่เห็นอยู่
		turned = ((planned_building().facing if tool == Tool.BUILDING else town.planned_facing(_hover, turned)) + 1) % 4
		preview_changed.emit()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool in BRUSHES and not frames_homes():
		brush = brush % MAX_BRUSH + 1
		preview_changed.emit()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and LAND_WORKS.has(tool) and _land_cells.is_empty():
		land_brush = land_brush % MAX_LAND_BRUSH + 1
		preview_changed.emit()
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_R and tool == Tool.ROAD:
		road_size = road_size % MAX_ROAD_SIZE + 1
		preview_changed.emit()
		tool_changed.emit()
	elif event is InputEventKey and event.keycode in [KEY_SHIFT, KEY_CTRL] and (tool == Tool.ROAD or tool in BRUSHES):
		if not _stroke.is_empty():
			_draw_to(_hover)
		if not _trail.is_empty():
			_trail_to(_point)
		preview_changed.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_hover = pick.call()
		_aim_at_mouse(true)
		if event.pressed:
			_press()
		else:
			_release()
		preview_changed.emit()


func _press() -> void:
	if is_moving():
		if can_place():
			var drop := on_drop
			var spot := _drop_spot()
			select_tool(Tool.NONE)
			drop.callv(spot)
		return
	if draws_wall():
		_wall_from = _point
		_wall_flipped = false
		return
	match tool:
		Tool.ROAD:
			_stroke = [_hover]
			_trail = PackedVector2Array([_point]) if pick_point.is_valid() else PackedVector2Array()
		Tool.ZONE_WOOD, Tool.ZONE_STONE, Tool.ZONE_CLEAR, Tool.DEMOLISH:
			_drag_start = _hover
		Tool.BUILDING:
			if is_free():
				var plan := planned_building()
				sim.build_free(building_type, plan.middle(), plan.yaw())
			else:
				sim.build(building_type, _building_origin(), turned)
		Tool.HOMES when frames_homes():
			_erasing = Input.is_key_pressed(KEY_SHIFT)
			_drag_start = _hover
		Tool.HOMES, Tool.WORKS, Tool.TREES, Tool.HUNT:
			_erasing = Input.is_key_pressed(KEY_SHIFT)
			_brushing = true
			_brushed = _hover
			_brush_to(_hover)
		Tool.RAISE, Tool.LOWER, Tool.DIG, Tool.FILL, Tool.RESTORE:
			_land_base = Earthworks.base_of(town, _hover, _land_brush_cells(), LAND_WORKS[tool])
			_brushed = _hover
			_land_to(_hover)
		Tool.DECOR:
			_painting = true
			_painted_at = Vector2.INF
			if is_free():
				_paint_along()
			else:
				sim.place_decor(building_type, _hover, turned)
		Tool.UPGRADE:
			town.upgrade(_hover)
		Tool.FLAG_ATTACK, Tool.FLAG_DEFEND:
			if sim.battle.place_flag(FLAG_ORDERS[tool], _hover):
				select_tool(Tool.NONE)
		Tool.FLAG_POST:
			if sim.heroes.toggle_post(_hover):
				select_tool(Tool.NONE)


func _release() -> void:
	if _wall_from != Vector2.INF:
		var wall := planned_building()
		if wall and can_place():
			sim.build_free(building_type, wall.middle(), wall.yaw(), wall.extent.x)
		_wall_from = Vector2.INF
	if not _stroke.is_empty():
		var line := planned_line()
		if line and line.points.size() > 1:
			town.lay_open(line)
		elif line == null or not town.is_drawn(_hover):
			town.place_road(_road_cells(), ROADS[road_choice][1])
		_stroke.clear()
		_trail.clear()
	if not _land_cells.is_empty():
		# ทำตอนปล่อยเมาส์ครั้งเดียว ผู้เล่นเห็นรูปและราคาก่อน
		_land_problem = sim.work_land(land_cells(), LAND_WORKS[tool], _land_base)
		_land_cells.clear()
	if _drag_start != NO_CELL:
		match tool:
			Tool.HOMES:
				if _erasing:
					town.remove_homes(homes_frame())
				else:
					town.raise_homes(homes_frame())
			Tool.ZONE_WOOD, Tool.ZONE_STONE:
				sim.mark_zone(_drag_rect(), ZONE_GOODS[tool])
			Tool.ZONE_CLEAR:
				sim.zones.clear(_drag_rect())
			Tool.DEMOLISH:
				town.take_away(_drag_rect())
	_lift_brush()
	_drag_start = NO_CELL
	_painting = false


## คืน true ถ้าเมาส์ขยับพอให้ที่วางเปลี่ยน
func _aim_at_mouse(always := false) -> bool:
	if not pick_point.is_valid():
		return false
	var point: Vector2 = pick_point.call()
	if not always and point.distance_to(_point) < NUDGE:
		return false
	_point = point
	return true


## ของตกแต่งที่ลากวาง ห่างกันหนึ่งช่องตามเส้นที่ลาก รั้วหันตามแนวที่ลากต่อกัน
func _paint_along() -> void:
	if _painted_at != Vector2.INF and _point.distance_to(_painted_at) < 1.0:
		return
	var yaw := decor_yaw()
	var spot := decor_spot()
	if building_type in Decor.FENCES and _painted_at != Vector2.INF:
		var seg := _point - _painted_at
		if seg.length_squared() > 0.01:
			yaw = atan2(-seg.y, seg.x)
			# วางต่อจากท่อนเดิมให้ระยะห่างพอดีหนึ่งช่องไม่ขาดหรือซ้อน
			spot = _painted_at + seg.normalized()
	if sim.place_decor_free(building_type, spot, yaw):
		_painted_at = spot if building_type in Decor.FENCES else _point


## ของตกแต่งไม่ล้ำออกนอกช่องของตัวเอง
func decor_spot() -> Vector2:
	if not is_free():
		return Vector2(_hover)
	var cell := _point.round()
	return cell + (_point - cell).clampf(-0.4, 0.4)


func decor_yaw() -> float:
	if is_free():
		if not is_nan(aim):
			return aim
		if building_type in Decor.FENCES:
			if _painting and _painted_at != Vector2.INF and _point.distance_to(_painted_at) > 0.2:
				var seg := _point - _painted_at
				return atan2(-seg.y, seg.x)
			# ถัดจากรั้วเดิม ให้หันแนวต่อจากรั้วเดิม
			var spot := decor_spot()
			for cell in Town.cells_in(Rect2i(Vector2i(spot.round()), Vector2i.ONE).grow(1)):
				if town.decor_at(cell) == building_type:
					var diff := spot - town.decor_spot(cell)
					if diff.length_squared() > 0.16:
						return atan2(-diff.y, diff.x)
		var toward := Siting.toward_road(town, decor_spot())
		if not is_nan(toward):
			return toward
	return town.planned_facing(_hover, turned) * PI / 2.0


## ต่อแนวถนนไปถึงช่องที่ชี้ กด Shift ค้างเป็นแนวตรงจากจุดเริ่ม
func _draw_to(cell: Vector2i) -> void:
	if Input.is_key_pressed(KEY_SHIFT):
		_stroke = Town.road_path(_stroke[0], cell)
		return
	var met := _stroke.rfind(cell)
	if met >= maxi(_stroke.size() - TAKE_BACK, 0):
		_stroke.resize(met + 1)
	else:
		Town.freehand(_stroke, cell)


## ทางที่กำลังลากเป็นเส้นอิสระตามมือ ไม่ได้ตามช่อง
func draws_lines() -> bool:
	return tool == Tool.ROAD and is_free() and line_width > 0.0


## ต่อเส้นอิสระไปถึงจุดนี้ ลากย้อนตามเส้นเดิมคือลบปลาย กด Shift ค้างเป็นเส้นตรงจากจุดเริ่ม
func _trail_to(point: Vector2) -> void:
	if Input.is_key_pressed(KEY_SHIFT):
		_trail = PackedVector2Array([_trail[0], point])
		return
	_trail_on(point)


## ลบปลายเฉพาะตอนเมาส์ถอยทับเส้นเดิมจริงๆ โค้งแคบหรือวนมาใกล้เส้นเดิมยังเป็นเส้นตามมือ
func _trail_on(point: Vector2) -> void:
	var gone := 0.0
	var keep := -1
	var step := (point - _trail[-1]).normalized()
	for i in range(_trail.size() - 2, -1, -1):
		var back := _trail[i] - _trail[i + 1]
		gone += back.length()
		if gone > TAKE_BACK or step.dot(back.normalized()) < 0.7:
			break
		if point.distance_to(_trail[i]) < TRAIL_BACK:
			keep = i
	if keep >= 0:
		_trail.resize(keep + 1)
	elif point.distance_to(_trail[-1]) >= TRAIL_STEP:
		_trail.append(point)


## ทางที่จะได้จากเส้นที่ลากอยู่ คืน null ถ้าวางตามช่อง ยังไม่ได้ลากคือจุดเดียวใต้เมาส์
func planned_line() -> RoadLine:
	if not draws_lines():
		return null
	var wanted := [_trail.duplicate(), _point if _trail.is_empty() else _trail[-1], road_choice, road_size, town.version, _joins()]
	if wanted != _line_for:
		_line_for = wanted
		_line = town.fit_line(_trail if not _trail.is_empty() else PackedVector2Array([_point]), ROADS[road_choice][1], line_width, _joins())
	return _line


## ปลายเส้นดูดเข้าหาทางเดิมที่ใกล้มาก กด Ctrl ค้างไม่ให้ดูด
func _joins() -> bool:
	return not Input.is_key_pressed(KEY_CTRL)


## ระบายทุกช่องตั้งแต่จุดก่อนหน้า เมาส์ที่ลากเร็วจึงไม่ขาดตอน
func _brush_to(cell: Vector2i) -> void:
	var cells: Dictionary[Vector2i, bool] = {}
	var steps := maxi(maxi(absi(cell.x - _brushed.x), absi(cell.y - _brushed.y)), 1)
	for i in range(1, steps + 1):
		for spot in _brush_cells(Vector2i(Vector2(_brushed).lerp(Vector2(cell), i / float(steps)).round())):
			cells[spot] = true
	_brushed = cell
	if tool == Tool.WORKS:
		if _erasing:
			sim.works.erase(cells.keys())
		else:
			sim.works.paint(cells.keys())
	elif tool == Tool.HUNT:
		if _erasing:
			sim.hunting.erase(cells.keys())
		else:
			sim.hunting.paint(cells.keys())
	elif tool == Tool.TREES:
		if _erasing:
			sim.groves.lift(cells.keys())
		else:
			sim.groves.plant(cells.keys())
	elif _erasing:
		town.erase_homes(cells.keys())
	else:
		sim.paint_homes(cells.keys())


func _land_to(cell: Vector2i) -> void:
	var steps := maxi(maxi(absi(cell.x - _brushed.x), absi(cell.y - _brushed.y)), 1)
	for i in range(1, steps + 1):
		for spot in _land_brush_cells(Vector2i(Vector2(_brushed).lerp(Vector2(cell), i / float(steps)).round())):
			_land_cells[spot] = true
	_brushed = cell


## ยกพู่กันแล้วบ้านจึงเริ่มขึ้น
func _lift_brush() -> void:
	if not _brushing:
		return
	_brushing = false
	_brushed = NO_CELL
	if tool != Tool.HOMES:
		return
	sim.settle_homes()
	town.quarter.planned.emit()


func brush_rect(at := _hover) -> Rect2i:
	return Rect2i(at - Vector2i(brush, brush) / 2, Vector2i(brush, brush))


func _brush_cells(at := _hover) -> Array[Vector2i]:
	return Town.cells_in(brush_rect(at))


func _building_origin() -> Vector2i:
	var half := (moving.size if moving else BuildingTypes.SIZES[building_type]) / 2
	return _hover - Vector2i(half, half)


func _building_rect() -> Rect2i:
	return planned_building().footprint()


## ถนนกว้างข้ามช่องริมที่วางไม่ได้ แต่แนวกลางต้องวางได้ทุกช่อง
func _road_cells() -> Array[Vector2i]:
	var line := planned_line()
	if line:
		return line.cells()
	var path := _stroke
	if path.is_empty():
		path = [_hover]
	var cells: Dictionary[Vector2i, bool] = {}
	for cell in path:
		cells[cell] = true
	if road_width == 1:
		return cells.keys()
	for cell in path:
		for near in Town.cells_in(Rect2i(cell - Vector2i(road_width, road_width) / 2, Vector2i(road_width, road_width))):
			if town.check_road(near) == Town.BuildError.OK or town.is_water(near):
				cells[near] = true
	return cells.keys()


## ช่องที่ทางใหม่จะเปลี่ยนพื้นจริงและผิวทาง ภาพ 3D วาดเป็นทางจริงแบบจาง
func planned_road() -> Dictionary[Vector2i, int]:
	var plan: Dictionary[Vector2i, int] = {}
	if tool != Tool.ROAD or planned_line():
		return plan
	var cells := _road_cells()
	var is_ok := town.check_path(cells) == Town.BuildError.OK
	for cell in cells:
		if (is_ok or town.check_road(cell) == Town.BuildError.OK) and not _is_same_road(cell):
			plan[cell] = ROADS[road_choice][1]
	return plan


## ช่องนี้เป็นทางหรือรอเป็นทางหน้าตาแบบที่เลือกอยู่แล้ว วางซ้ำก็เหมือนเดิม
func _is_same_road(cell: Vector2i) -> bool:
	if town.waiting_roads().has(cell):
		return Streets.look_of(town.waiting_roads()[cell] as Streets.Way) == Streets.look_of(ROADS[road_choice][1])
	return town.has_road(cell) and (town.is_water(cell) or Streets.look_of(town.way_of(cell)) == Streets.look_of(ROADS[road_choice][1]))


func _drag_rect() -> Rect2i:
	var start := _hover if _drag_start == NO_CELL else _drag_start
	return Rect2i(start, _hover - start).abs().grow_individual(0, 0, 1, 1)


## สิ่งที่ต้องวาดบนพื้นตอนนี้ แต่ละชิ้นคือ {rect, color, filled}
func marks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if shows_air:
		result = _air_marks()
	match tool:
		Tool.NONE:
			var hut := town.building_at(_hover)
			if hut and hut.type == BuildingTypes.HUNTER and not town.is_hidden(_hover):
				result.append_array(_hunt_marks(hut))
		Tool.HOMES when frames_homes():
			result.append_array(_frame_marks())
		Tool.HOMES:
			var erasing := is_erasing()
			for cell in town.quarter.cells():
				result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": QUARTER_COLOR, "filled": true})
			for lot in town.quarter.waiting():
				result.append({"rect": lot.rect, "plot": lot.outline(), "color": LOT_COLOR, "filled": false})
			for cell in _brush_cells():
				if erasing or town.quarter.can_paint(cell):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": BAD_COLOR if erasing else BRUSH_COLOR, "filled": true})
		Tool.WORKS:
			var erasing := is_erasing()
			for cell in sim.works.cells():
				result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": WORKS_COLOR, "filled": true})
			for cell in _brush_cells():
				if erasing or sim.works.can_paint(cell):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": BAD_COLOR if erasing else WORKS_BRUSH_COLOR, "filled": true})
		Tool.HUNT:
			var erasing := is_erasing()
			for cell in sim.hunting.cells():
				result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_COLOR, "filled": true, "on_trees": true})
				result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_EDGE_COLOR, "filled": false, "on_trees": true})
			for cell in _brush_cells():
				if sim.hunting.has(cell) if erasing else sim.hunting.can_paint(cell):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": BAD_COLOR if erasing else HUNT_BRUSH_COLOR, "filled": true, "on_trees": true})
			for hut in sim.hunting.huts():
				result.append(_outline(hut.footprint(), OK_COLOR))
		Tool.TREES:
			var erasing := is_erasing()
			for cell in _brush_cells():
				if sim.groves.can_lift(cell) if erasing else sim.groves.can_plant(cell):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": BAD_COLOR if erasing else TREES_COLOR, "filled": true})
		Tool.RAISE, Tool.LOWER, Tool.DIG, Tool.FILL, Tool.RESTORE:
			if pick_point.is_valid():
				# ภาพ 3D วาดผืนและวงพู่กันเอง (SculptView)
				return result
			var base := land_base()
			var is_paid := sim.check_land(land_cells(), LAND_WORKS[tool], base, _hover) == Earthworks.Problem.OK
			for cell in land_cells():
				var is_able := Earthworks.check(town, cell, LAND_WORKS[tool], base) == Earthworks.Problem.OK
				result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": LAND_COLORS[tool] if is_able and is_paid else BAD_COLOR if is_able else FAINT_COLOR, "filled": true})
		Tool.ROAD:
			if planned_line():
				return _line_marks(planned_line(), town.check_path(_road_cells()) == Town.BuildError.OK)
			# ช่องที่วางได้เห็นเป็นทางจริงแบบจาง (planned_road) ที่นี่มีแต่ช่องที่วางไม่ได้ และกรอบบนต้นไม้ที่บังทาง
			var planned := planned_road()
			var under_trees := town.waiting_roads().duplicate()
			under_trees.merge(planned)
			for cell in under_trees:
				if town.can_clear(cell):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": TREE_EDGE_COLOR, "filled": false, "on_trees": true})
			for cell in _road_cells():
				if not planned.has(cell) and not _is_same_road(cell):
					result.append(_fill(Rect2i(cell, Vector2i.ONE), false))
		Tool.BUILDING when building_type in BuildingTypes.PLOTS:
			result.append_array(_plot_marks())
		Tool.BUILDING:
			if building_type == BuildingTypes.HUNTER:
				var grounds := sim.hunting.cells_of(_building_rect())
				for cell in grounds:
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_COLOR, "filled": true, "on_trees": true})
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_EDGE_COLOR, "filled": false, "on_trees": true})
				if grounds.is_empty():
					result.append(_outline(_building_rect().grow(Production.HUNT_RANGE), OK_COLOR))
			if building_type == BuildingTypes.FISHERY:
				result.append(_outline(_building_rect().grow(Production.FISH_RANGE), WATER_COLOR))
			if Surroundings.RANGES.has(building_type):
				result.append(_outline(_building_rect().grow(Surroundings.RANGES[building_type] - 1), NOISE_COLOR))
			if building_type == BuildingTypes.MINE:
				result.append(_outline(_building_rect().grow(Production.MINE_RANGE), OK_COLOR))
			if building_type == BuildingTypes.WATCHTOWER:
				result.append(_outline(_building_rect().grow(roundi(Battle.TOWER_REACH)), FLAG_COLORS[Tool.FLAG_DEFEND]))
			if building_type in [BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN, BuildingTypes.THEATER]:
				result.append(_outline(_building_rect().grow(Surroundings.CHEER_RANGES[building_type] - 1), OK_COLOR))
			if sim.pollution.enabled and (Pollution.SMOKE.has(building_type) or Pollution.SMELL.has(building_type)):
				var middle := Vector2(_building_rect().position) + Vector2(_building_rect().size - Vector2i.ONE) / 2.0
				if Pollution.SMOKE.has(building_type):
					for cell in Town.cells_in(_building_rect().grow(ceili(Pollution.SMOKE_REACH))):
						var level := sim.pollution.smoke_at(cell, middle, Pollution.SMOKE[building_type])
						if level >= Pollution.FELT and town.world.in_bounds(cell):
							result.append(_air_mark(cell, Pollution.Kind.SMOKE, level))
				for home in sim.pollution.homes_hit(building_type, _building_rect()):
					result.append({"rect": home.footprint().grow(1), "color": NOISE_COLOR, "filled": true})
			for other in _noise_partners():
				result.append({"rect": other.footprint().grow(1), "color": NOISE_COLOR, "filled": true})
			result.append_array(_shift_marks())
			result.append(_fill_building(planned_building(), can_place()))
			if building_type == BuildingTypes.RAMPART:
				result.append_array(_outward_marks(planned_building(), can_place()))
			if can_place():
				for cell in planned_building().cells().filter(town.needs_clearing):
					result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": CLEAR_COLOR, "filled": true, "on_trees": true})
		Tool.DECOR:
			var is_well := building_type == Decor.WELL
			result.append(_outline(Rect2i(_hover, Vector2i.ONE).grow(roundi(Water.WELL_REACH) if is_well else Decor.RANGE), OK_COLOR))
			if is_well:
				for home in sim.water.homes_helped(_hover):
					result.append({"rect": home.footprint().grow(1), "color": WATER_COLOR, "filled": true})
			result.append_array(_shift_marks())
			result.append(_fill(Rect2i(_hover, Vector2i.ONE), can_place()))
		Tool.UPGRADE:
			var home := town.building_at(_hover)
			if home and home.type == BuildingTypes.COTTAGE:
				result.append(_fill_building(home, town.check_upgrade(_hover) == Town.UpgradeError.OK, true))
		Tool.ZONE_WOOD, Tool.ZONE_STONE:
			var color: Color = ZONE_COLORS[ZONE_GOODS[tool]] if sim.simple else OK_COLOR
			result.append(_outline(_drag_rect(), color))
			for cell in sim.zone_cells(_drag_rect(), ZONE_GOODS[tool]):
				var mark := _fill(Rect2i(cell, Vector2i.ONE), true)
				if sim.simple:
					mark.color = Color(color, 0.5)
					# ใต้ต้นไม้มองไม่เห็นพื้น
					mark["on_trees"] = tool == Tool.ZONE_WOOD
				result.append(mark)
		Tool.FLAG_ATTACK, Tool.FLAG_DEFEND:
			var reach := roundi(Battle.ATTACK_RANGE if tool == Tool.FLAG_ATTACK else Battle.DEFEND_RANGE)
			result.append(_outline(Rect2i(_hover, Vector2i.ONE).grow(reach), FLAG_COLORS[tool]))
			result.append({"rect": Rect2i(_hover, Vector2i.ONE).grow(1), "color": FLAG_COLORS[tool], "filled": true})
		Tool.FLAG_POST:
			for post: Vector2i in sim.heroes.posts + [_hover]:
				result.append(_outline(Rect2i(post, Vector2i.ONE).grow(roundi(Heroes.POST_RANGE)), POST_COLOR))
			result.append({"rect": Rect2i(_hover, Vector2i.ONE), "color": POST_COLOR, "filled": true})
		Tool.DEMOLISH:
			result.append(_outline(_drag_rect(), BAD_COLOR))
			for cell in town.roads_in(_drag_rect()):
				var mark := _fill(Rect2i(cell, Vector2i.ONE), false)
				if town.can_clear(cell):
					# ทางที่รออยู่ใต้ต้นไม้ พื้นมองไม่เห็น
					mark["on_trees"] = true
				result.append(mark)
			for plot in doomed_plots():
				result.append(_fill(plot.footprint(), false))
		Tool.ZONE_CLEAR:
			result.append(_outline(_drag_rect(), BAD_COLOR))
	return result


## ควัน กลิ่น และน้ำเสียทั้งเมืองเป็นสีบนพื้น
func _air_marks() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var all := sim.pollution.map()
	for cell in all:
		for kind: Pollution.Kind in all[cell]:
			found.append(_air_mark(cell, kind, all[cell][kind]))
	return found


## ความเข้มมีสามขั้น ช่องขั้นเดียวกันจึงรวมเป็นผืนเดียว
func _air_mark(cell: Vector2i, kind: Pollution.Kind, level: float) -> Dictionary:
	return {"rect": Rect2i(cell, Vector2i.ONE), "color": Color(AIR_COLORS[kind], 0.26 + 0.14 * clampi(int(level * 3.0), 0, 2)), "filled": true}


## แถบตามเส้นที่ลาก ช่วงที่วางไม่ได้เป็นสีแดง
func _line_marks(line: RoadLine, is_ok: bool) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var was_good := true
	for i in line.points.size():
		var cell := Vector2i(line.points[i].round())
		var is_good := is_ok or town.is_water(cell) or town.check_road(cell) == Town.BuildError.OK
		if parts.is_empty() or is_good != was_good:
			var part := _fill(Rect2i(cell, Vector2i.ONE), is_good)
			part["line"] = {"points": PackedVector2Array() if i == 0 else PackedVector2Array([line.points[i - 1]]), "width": line.width, "starts": i == 0, "ends": false}
			parts.append(part)
		was_good = is_good
		parts[-1].line.points.append(line.points[i])
	parts[-1].line.ends = true
	return parts


## บ้านที่จะโดนรบกวน หรือถ้ากำลังวางบ้านคือโรงงานที่รบกวน
func _noise_partners() -> Array[Building]:
	if building_type == BuildingTypes.COTTAGE:
		return Surroundings.noise_near(town, _building_rect())
	return Surroundings.homes_near(town, building_type, _building_rect())


func hovered() -> Vector2i:
	return _hover


func can_place() -> bool:
	return _problem() == Town.BuildError.OK


## อาคารตัวอย่างที่เมาส์ชี้อยู่ คืน null ถ้าไม่ได้กำลังวางอาคาร
func planned_building() -> Building:
	if tool != Tool.BUILDING:
		return null
	if moving:
		return town.plan_move(moving, _building_origin(), turned)
	if draws_wall():
		var spot := [_wall_from, _point, _wall_flipped, null if is_nan(aim) else aim, town.version]
		if spot != _planned_for:
			_planned_for = spot
			if on_grid:
				_plan = Siting.wall_on_grid(town, _wall_from, _point, _wall_flipped) if _is_pulling_wall() else Siting.wall_on_grid_at(town, _point, aim)
			else:
				_plan = Siting.wall_between(town, _wall_from, _point, _wall_flipped) if _is_pulling_wall() else Siting.wall_at(town, _point, aim)
		return _plan
	if not is_free():
		return town.plan_building(building_type, _building_origin(), turned)
	# NAN ไม่เท่ากับตัวเอง ใส่ตรงๆ แล้วจะคิดใหม่ทุกครั้งที่ถาม
	var wanted := [building_type, _point, null if is_nan(aim) else aim, town.version]
	if wanted != _planned_for:
		_planned_for = wanted
		_plan = Siting.snug(town, building_type, _point) if is_nan(aim) else town.plan_free(building_type, _point, aim)
	return _plan


## ชี้กระท่อมพราน: ป่าที่ใช้ล่า และทางที่เดินไป
func _hunt_marks(hut: Building) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var woods := sim.hunting.woods_of(hut.footprint())
	for cell in woods:
		result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_COLOR, "filled": true, "on_trees": true})
		result.append({"rect": Rect2i(cell, Vector2i.ONE), "color": HUNT_EDGE_COLOR, "filled": false, "on_trees": true})
	result.append(_outline(hut.footprint(), OK_COLOR))
	# ไปถึงช่องที่ใกล้กลางเขตที่สุดซึ่งเดินถึงได้
	var middle := Vector2.ZERO
	for cell in woods:
		middle += Vector2(cell) / woods.size()
	woods.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a).distance_squared_to(middle) < Vector2(b).distance_squared_to(middle))
	for from in Town.adjacent_cells(hut):
		for cell: Vector2i in woods.slice(0, 6):
			var way := sim.pathfinder.find_path(from, cell)
			if way.is_empty():
				continue
			# จุดเรียงตามทางเดิน ลอยเหนือหญ้าและพุ่มใบ
			for i in way.size():
				var ahead := Vector2(way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)])
				var dot := {"rect": Rect2i(way[i], Vector2i.ONE), "color": HUNT_WAY_COLOR, "filled": true, "plot": {"corners": Plot.corners(Vector2(way[i]), Vector2(0.5, 0.2), atan2(-ahead.y, ahead.x))}}
				dot["on_trees"] = true
				result.append(dot)
			return result
	return result


## ลูกศรหน้าประตู ชี้ไปนอกเมือง
func _outward_marks(wall: Building, ok: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in 4:
		var mark := _fill(wall.footprint(), ok)
		mark["plot"] = {"corners": Plot.corners(Ramparts.place_of(wall, Vector2(0.0, 2.4 + i * 0.5)), Vector2([0.7, 2.4, 1.5, 0.6][i], 0.42), wall.yaw())}
		result.append(mark)
	return result


## กำแพงบอกความยาว ราคา และด้านนอก
func _wall_hint() -> String:
	var plan := planned_building()
	var lines := PackedStringArray(["ยาว %d ช่อง ใช้ %s" % [plan.extent.x, Goods.describe(town.cost_of(plan, plan.level))], "ลูกศรชี้ไปนอกเมือง ภัยส่วนใหญ่จะมาทางนี้"])
	var clearing := _clearing_text()
	if clearing:
		lines.append(clearing)
	lines.append("ปล่อยเมาส์เพื่อวาง, กด R สลับด้าน" if _is_pulling_wall() else "กดค้างแล้วลากเป็นแนว หรือคลิกวางขนาดปกติ, กด R หมุน")
	return "\n".join(lines)


func _outline(rect: Rect2i, color: Color) -> Dictionary:
	return {"rect": rect, "color": Color(color, 1.0), "filled": false}


func _fill_building(building: Building, ok: bool, with_block := false) -> Dictionary:
	var mark := _fill(building.block if with_block and building.is_merged() else building.footprint(), ok)
	if building.is_free:
		mark["plot"] = {"corners": Plot.corners(building.middle(), Vector2(building.front()), building.yaw())}
	return mark


func _fill(rect: Rect2i, ok: bool) -> Dictionary:
	return {"rect": rect, "color": OK_COLOR if ok else BAD_COLOR, "filled": true}
