class_name SaveFile
extends RefCounted
## อ่านและเขียนไฟล์บันทึก: เครื่องหมาย รุ่น ลายนิ้วมือ SHA-256 แล้วตามด้วยข้อมูล
## เขียนลงไฟล์ชั่วคราวก่อนแล้วค่อยสลับ และเก็บฉบับก่อนหน้าไว้เป็น .bak
## ถ้าเครื่องดับกลางคันจึงยังมีฉบับที่ใช้ได้เสมอ

enum Status { OK, FROM_BACKUP, MISSING, DAMAGED, OTHER_VERSION }

const MAGIC := 0x4b4a5250
## เพิ่มเมื่อรูปแบบข้อมูลเปลี่ยน enum ใน sim/ ถูกบันทึกเป็นตัวเลข ค่าใหม่จึงต้องต่อท้ายเท่านั้น
const VERSION := 1
const HASH_SIZE := 32
## บน Windows โปรแกรมกันไวรัสอาจล็อกไฟล์ชั่วครู่ จึงลองสลับชื่อซ้ำได้ราว 1 วินาที
const RENAME_TRIES := 20
const RENAME_WAIT_MS := 50
const HEADER_SIZE := 8 + HASH_SIZE


class Result:
	var status: Status
	var data: Dictionary


static func write(path: String, data: Dictionary) -> Error:
	return write_bytes(path, var_to_bytes(data))


## เหมือน write() แต่แปลงข้อมูลมาแล้ว เรียกในเธรดได้ เมืองจึงเดินต่อระหว่างเขียนไฟล์
static func write_bytes(path: String, body: PackedByteArray) -> Error:
	var error := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if error != OK:
		return error
	var temporary := path + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_32(MAGIC)
	file.store_32(VERSION)
	file.store_buffer(_hash(body))
	file.store_buffer(body)
	error = file.get_error()
	file.close()
	if error != OK:
		return error
	# ดิสก์เต็มอาจไม่แจ้งตอนเขียน จึงอ่านกลับมาตรวจก่อนทับของเดิม
	if _read_one(temporary).status != Status.OK:
		return ERR_FILE_CORRUPT
	# ไม่ให้ไฟล์ที่เสียไปทับฉบับสำรองที่ยังดี
	if _read_one(path).status == Status.OK:
		error = _rename(path, path + ".bak")
		if error != OK:
			return error
	return _rename(temporary, path)


static func _rename(from: String, to: String) -> Error:
	var error := DirAccess.rename_absolute(from, to)
	for i in RENAME_TRIES:
		if error == OK:
			break
		OS.delay_msec(RENAME_WAIT_MS)
		error = DirAccess.rename_absolute(from, to)
	return error


## ถ้าไฟล์หลักใช้ไม่ได้จะลองฉบับสำรอง
static func read(path: String) -> Result:
	var result := _read_one(path)
	if result.status in [Status.MISSING, Status.DAMAGED]:
		var backup := _read_one(path + ".bak")
		if backup.status == Status.OK:
			backup.status = Status.FROM_BACKUP
			return backup
	return result


static func _read_one(path: String) -> Result:
	var result := Result.new()
	result.status = Status.MISSING
	if not FileAccess.file_exists(path):
		return result
	result.status = Status.DAMAGED
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.size() <= HEADER_SIZE or bytes.decode_u32(0) != MAGIC:
		return result
	if bytes.decode_u32(4) != VERSION:
		result.status = Status.OTHER_VERSION
		return result
	var body := bytes.slice(HEADER_SIZE)
	if _hash(body) != bytes.slice(8, HEADER_SIZE):
		return result
	result.data = bytes_to_var(body)
	result.status = Status.OK
	return result


static func _hash(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(bytes)
	return context.finish()
