class_name HelpPanel
extends PanelContainer
## วิธีเล่นและปุ่มลัดทั้งหมดในหน้าเดียว เปิดด้วย F1

signal guide_requested
signal closed

const KEYS: Array[Array] = [
	["W A S D หรือลูกศร", "เลื่อนกล้อง"], ["Q E หรือลากเมาส์ขวา", "หมุนกล้อง"], ["ลูกกลิ้งเมาส์", "ซูม"], ["Home", "กลับกลางเมือง"],
	["Tab", "สร้าง หรือเลิกสร้าง"], ["กดศาลากลาง", "สั่งงานเมือง"], ["กดชาวบ้าน", "คุยกับคนนั้น"], ["เว้นวรรค", "หยุดหรือเดินเวลาต่อ"], ["1 ถึง 9", "หมวดก่อสร้าง และรื้อทาง"], ["< >", "เวลาช้าลง เร็วขึ้น"], ["R", "หันอาคารก่อนวาง"], ["Esc", "วางเครื่องมือ กลับไปชมเมือง"],
	["Z X", "จุดบุก จุดป้องกัน"], ["C", "ถอย ทุกคนหลบเข้าบ้าน"], ["V", "จุดเฝ้าย่าน เมื่อมีฮีโร่"], ["M", "แผนที่โลก"], ["J", "งานและเงิน"],
	["T", "แสงกลางวันตลอด"], ["F11", "เต็มจอ"], ["F1", "เปิดหรือปิดหน้านี้"],
]
## เมืองที่มีแค่บ้านกับทางเดิน (SimpleTown)
const SIMPLE_KEYS: Array[Array] = [
	["W A S D หรือลูกศร", "เลื่อนกล้อง"], ["Q E หรือลากเมาส์ขวา", "หมุนกล้อง"], ["ลูกกลิ้งเมาส์", "ซูม"], ["Home", "กลับกลางเมือง"],
	["Tab", "สร้าง หรือเลิกสร้าง"], ["R", "เปลี่ยนขนาดทาง"], ["Shift ค้างตอนลากทาง", "ลากเป็นเส้นตรง"], ["คลิกขวา หรือ Esc", "ยกเลิก"],
	["F11", "เต็มจอ"], ["F1", "เปิดหรือปิดหน้านี้"],
]
const SIMPLE_TIPS: Array[Array] = [
	[&"card_road_0", "ทางหรืออาคารทับต้นไม้ต้องตัดก่อน กดป้ายจ้างด่วนให้คนว่างรีบมาทำ ข้ามน้ำเป็นสะพาน"],
]
## เพิ่มเมื่อเปิด SimpleTown.has_plots
const PLOT_KEYS: Array[Array] = [["R ตอนวางบ้าน", "หมุนบ้าน"], ["9", "รื้อของที่วางผิด"], ["B", "รับซื้อไม้และหิน"], ["V", "รายชื่อชาวบ้าน"], ["เว้นวรรค", "หยุดหรือเดินเวลา"], ["< >", "เวลาช้าลง เร็วขึ้น"]]
const PLOT_TIPS: Array[Array] = [
	[&"card_zone_wood", "ลากพื้นที่ตัดไม้หรือขุดหิน มีใบสั่งซื้อแล้วคนว่างจึงไปเก็บมาส่ง"],
	[&"coin", "กดรับซื้อ (B) ออกใบสั่งซื้อ ของมาถึงใช้ได้เลย แล้วจ่ายเช็คภายใน 3 วัน"],
	[&"people", "กดชาวบ้าน (V) ดูกระเป๋าเงินและความถนัด ส่งของครบเที่ยวแล้วจึงรู้ว่าใครเก่งงานไหน"],
	[&"card_homestead", "วางอาคารแล้วจ่ายไม้ หิน และเงินทันที ต้องรอสร้างในนั่งร้าน คนว่างมาช่วยให้เสร็จเร็วขึ้น"],
	[&"coin_silver", "100 ทองแดงคือ 1 เงิน รายได้มาจากค่าเช่าบ้านและตลาด คลิกที่ตลาดเพื่อรับเงิน"],
	[&"card_lumber_camp", "โรงตัดไม้วางใกล้ป่า โรงหินวางใกล้ก้อนหิน มีคนทำงานตามใบสั่งซื้อโดยไม่ต้องลากพื้นที่"],
	[&"card_warehouse", "ของเต็มแล้วคนหยุดหา สร้างโกดังเพิ่มจะเก็บได้มากขึ้น"],
	[&"card_house1_lv2", "คลิกที่อาคารเพื่ออัปเกรด ย้ายฟรี หรือดูว่าใครอยู่ กำลังสร้างอยู่ก็ย้ายได้"],
	[&"card_demolish", "วางผิดกด 9 แล้วคลิกหรือลากคลุม ยังสร้างไม่เสร็จได้คืนครบ เสร็จแล้วได้คืนครึ่งหนึ่ง"],
]
## เพิ่มเมื่อเปิด SimpleTown.has_homes
const HOME_KEYS: Array[Array] = [["Shift ค้างตอนลากบ้าน", "เอาบ้านออก"]]
const HOME_TIPS: Array[Array] = [
	[&"card_homes", "ลากเป็นกรอบแล้วบ้านขึ้นเต็มกรอบทันที ข้างเมาส์บอกว่าได้กี่หลังและอยู่ได้กี่คน"],
	[&"people", "มีบ้านว่างแล้วคนจะเดินเข้ามาอยู่เองทีละคน"],
]
## ภาพและคำแนะนำ
const TIPS: Array[Array] = [
	[&"card_road_3", "อาคารต้องติดถนนที่ต่อถึงศาลากลาง และต้องมีคนมาสร้างให้เสร็จก่อน"],
	[&"wood", "ราคาสีแดงคือของยังไม่พอ แต่วางไว้ก่อนได้ ชาวบ้านจะไปหาของที่ขาดมาให้"],
	[&"card_homes", "ที่ดินให้เช่าผืนกว้างขึ้น บ้านจะใหญ่ขึ้นและต่อกันเป็นชุมชน เพื่อนบ้านจะมานั่งล้อมกองไฟด้วยกัน"],
	[&"water", "คนในบ้านหาบน้ำจากลำธาร แม่น้ำ หรือบ่อใกล้บ้าน บ้านไกลน้ำต้องขุดบ่อให้"],
	[&"tools", "โรงงานเสียงดัง ตั้งให้ห่างบ้านคนจะมีความสุขกว่า"],
	[&"people", "คนที่ล้มบาดเจ็บยังไม่ตาย ส่งคนไปหามกลับให้ทันเวลา"],
	[&"card_castle", "คนที่ชำนาญงานจนโดดเด่น หรือกล้าสู้และช่วยคนบ่อย จะกลายเป็นฮีโร่เอง"],
	[&"card_training_yard", "เห็นป้ายหน้าศัตรูนอกหมู่บ้าน กดที่ป้ายเพื่อจัดทีมไปไล่ก่อนที่มันจะบุก"],
	[&"coin", "บ้านงามและคฤหาสน์จ่ายภาษีทุกเย็น ถ้ามีเอลและผ้าให้พอ"],
]


func setup() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	column.add_child(Kit.header("วิธีเล่น", closed.emit, "ปิด (F1)", Kit.glyph(&"help"), Kit.LINE_AMBER))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 4)
	column.add_child(grid)
	var with_homes := SimpleTown.has_homes
	for pair in SIMPLE_KEYS + (PLOT_KEYS if SimpleTown.has_plots else []) + (HOME_KEYS if with_homes else []) if SimpleTown.is_chosen else KEYS:
		var cap := PanelContainer.new()
		cap.theme_type_variation = &"NotePanel"
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		var key := Kit.label(pair[0], 13, Kit.TITLE)
		cap.add_child(key)
		grid.add_child(cap)
		grid.add_child(Kit.label(pair[1], 14))
	column.add_child(Kit.divider(220.0, true))
	for tip in SIMPLE_TIPS + (PLOT_TIPS if SimpleTown.has_plots else []) + (HOME_TIPS if with_homes else []) if SimpleTown.is_chosen else TIPS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		column.add_child(row)
		row.add_child(Kit.image(Kit.picture(tip[0]), 26.0))
		row.add_child(Kit.label(tip[1], 14))
	if SimpleTown.is_chosen:
		return
	var again := Kit.button("สอนทีละขั้นอีกครั้ง", Kit.glyph(&"next"), func() -> void:
		closed.emit()
		guide_requested.emit())
	again.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(again)
