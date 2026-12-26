class_name HelpPanel
extends PanelContainer
## วิธีเล่นและปุ่มลัดทั้งหมดในหน้าเดียว เปิดด้วย F1

signal guide_requested

const KEYS: Array[Array] = [
	["W A S D หรือลูกศร", "เลื่อนกล้อง"], ["Q E หรือลากเมาส์ขวา", "หมุนกล้อง"], ["ลูกกลิ้งเมาส์", "ซูม"], ["Home", "กลับกลางเมือง"],
	["เว้นวรรค", "หยุดหรือเดินเวลาต่อ"], ["1 2 3", "ความเร็ว 1x 2x 4x"], ["R", "หันอาคารก่อนวาง"], ["Esc", "ยกเลิกเครื่องมือ"],
	["Z X", "ธงบุก ธงป้องกัน"], ["C", "ถอยและเก็บธง"], ["V", "ธงเฝ้าย่าน เมื่อมีฮีโร่"], ["M", "แผนที่โลก"],
	["T", "แสงกลางวันตลอด"], ["F5", "บันทึก"], ["F11", "เต็มจอ"], ["F1", "เปิดหรือปิดหน้านี้"],
]
const TIPS: Array[String] = [
	"อาคารต้องติดถนนที่ต่อถึงศาลากลาง และต้องมีคนมาสร้างให้เสร็จก่อน",
	"เลือกอาคารที่ของยังไม่พอไว้ได้ ชาวบ้านจะไปหาของที่ขาดมาให้",
	"วางบ้าน 4 หลังติดกันเป็นสี่เหลี่ยม จะรวมเป็นบ้านใหญ่หลังเดียว และคนข้างบ้านจะมานั่งล้อมกองไฟด้วยกัน",
	"โรงงานเสียงดัง ตั้งให้ห่างบ้านคนจะมีความสุขกว่า",
	"คนที่ล้มบาดเจ็บยังไม่ตาย ส่งคนไปหามกลับให้ทันเวลา",
	"ใครสู้เก่งหรือช่วยคนบ่อย จะกลายเป็นฮีโร่ของเมืองเอง",
	"บ้านงามและคฤหาสน์จ่ายภาษีทุกเย็น ถ้ามีเอลและผ้าให้พอ",
]


func setup() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var title := _label(top, "วิธีเล่น", 22)
	title.add_theme_color_override(&"font_color", Color("ffe08a"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(top, "สอนทีละขั้น", func() -> void:
		hide()
		guide_requested.emit())
	_button(top, "ปิด (F1)", hide)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override(&"h_separation", 16)
	column.add_child(grid)
	for pair in KEYS:
		_label(grid, pair[0], 14).add_theme_color_override(&"font_color", Color("ffd98a"))
		_label(grid, pair[1], 14)
	column.add_child(HSeparator.new())
	for tip in TIPS:
		_label(column, "- " + tip, 14)


func _label(parent: Control, text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", font_size)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
