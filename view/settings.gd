class_name Settings
extends RefCounted
## ค่าที่ผู้เล่นตั้งไว้ จำข้ามการเปิดเกมและใช้ร่วมกันทุกเมือง

const FILE := "user://settings.cfg"


static func read(section: String, key: String, default: Variant) -> Variant:
	var file := ConfigFile.new()
	file.load(FILE)
	return file.get_value(section, key, default)


static func write(section: String, key: String, value: Variant) -> void:
	var file := ConfigFile.new()
	file.load(FILE)
	file.set_value(section, key, value)
	file.save(FILE)
