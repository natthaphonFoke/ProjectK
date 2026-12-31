class_name CareSteps
extends HBoxContainer
## สายยา 3 ขั้นเป็นภาพเล็กเรียงกัน ขั้นที่มีแล้วสีเต็ม ขั้นที่กำลังขอมีกรอบเหลือง

const STEPS: Array[StringName] = [BuildingTypes.INFIRMARY, BuildingTypes.HERBALIST, BuildingTypes.POTION_SHOP]


func _init(town: Town, asked := &"") -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", 6)
	for type in STEPS:
		if type != STEPS[0]:
			var arrow := Kit.label("›", 22, Kit.SOFT)
			arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			add_child(arrow)
		var is_here := town.has_any(type)
		var cell := Kit.cell(false)
		if type == asked:
			var frame := StyleBoxFlat.new()
			frame.bg_color = Color(Kit.LINE_AMBER, 0.16)
			frame.border_color = Kit.LINE_AMBER
			frame.set_border_width_all(2)
			frame.set_corner_radius_all(8)
			frame.set_content_margin_all(4)
			cell.add_theme_stylebox_override(&"panel", frame)
		add_child(cell)
		var box := VBoxContainer.new()
		box.add_theme_constant_override(&"separation", 0)
		cell.add_child(box)
		var picture := Kit.image(Kit.picture(StringName("card_" + type)), 52.0)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.modulate = Color.WHITE if is_here or type == asked else Color(1, 1, 1, 0.4)
		box.add_child(picture)
		var name := Kit.label(BuildingTypes.NAMES[type], 12, Kit.INK if is_here or type == asked else Kit.SOFT)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		var state := Kit.label("มีแล้ว" if is_here else "ขอสร้าง" if type == asked else "ขั้นต่อไป", 11, Kit.GOOD if is_here else Kit.WARN if type == asked else Kit.SOFT)
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(state)
