class_name WideFields
extends RefCounted
## คำนวณค่าต่อช่องของโลกใบใหญ่ (WorldMap.is_vast) แบ่งเป็นแถบแล้วทำพร้อมกันหลายแกนของเครื่อง
## แถบหนึ่งเขียนเฉพาะแถวของตัวเอง จึงไม่ชนกัน

## แถบหนึ่งสูงกี่ช่อง
const BAND := 32
## ระยะทางรู้แค่ไม่เกินเท่านี้ช่อง ไกลกว่านั้นได้ค่านี้
const MOST := 12


## เรียก job(หมายเลข) ครบทุกหมายเลขแล้วจึงกลับมา
static func each(count: int, job: Callable) -> void:
	if count > 0:
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(job, count, -1, true))


## สำเนาที่ไม่ใช้เนื้อที่ร่วมกับต้นฉบับแล้วจริงๆ ต้องใช้ตัวนี้ก่อนให้หลายแกนเขียนพร้อมกัน
## duplicate() เฉยๆ ยังใช้ที่เดียวกันจนกว่าจะเขียนครั้งแรก หลายแกนเขียนครั้งแรกพร้อมกันแล้วเกมพัง
static func own(values: Variant) -> Variant:
	var made: Variant = values.duplicate()
	if not made.is_empty():
		made[0] = made[0]
	return made


static func bands(high: int, band := BAND) -> int:
	return ceili(high / float(band))


## เรียก job(แถวแรก, แถวสุดท้าย+1) ทีละแถบ
static func rows(high: int, job: Callable, band := BAND) -> void:
	each(bands(high, band), func(i: int) -> void: job.call(i * band, mini((i + 1) * band, high)))


## ชนิดและระดับของช่องรวมเป็นเลขเดียว (WorldMap.codes) ตารางบอกว่าเลขไหนนับ
static func table(counts: Callable) -> PackedByteArray:
	var made := PackedByteArray()
	made.resize(256)
	for code in 256:
		made[code] = int(counts.call(code & 7, code >> 3))
	return made


## ระยะถึงช่องที่ตารางนับซึ่งใกล้ที่สุด เหมือน Brooks.measure แต่รู้ไม่เกิน MOST
static func far_from(codes: PackedByteArray, is_source: PackedByteArray, size: Vector2i) -> PackedFloat32Array:
	const DIAGONAL := 1.414
	var wide := size.x
	var parts: Array[PackedFloat32Array] = []
	parts.resize(bands(size.y, BAND * 2))
	each(parts.size(), func(part: int) -> void:
		var first := part * BAND * 2
		var from := maxi(first - MOST, 0)
		var to := mini(first + BAND * 2 + MOST, size.y)
		var far := PackedFloat32Array()
		far.resize((to - from) * wide)
		var shift := from * wide
		for i in far.size():
			far[i] = 0.0 if is_source[codes[i + shift]] else float(MOST)
		for i in range(wide + 1, far.size()):
			var best := far[i]
			if best > 0.0:
				far[i] = minf(minf(best, minf(far[i - 1], far[i - wide]) + 1.0), minf(far[i - wide - 1], far[i - wide + 1]) + DIAGONAL)
		for i in range(far.size() - wide - 2, -1, -1):
			var best := far[i]
			if best > 0.0:
				far[i] = minf(minf(best, minf(far[i + 1], far[i + wide]) + 1.0), minf(far[i + wide + 1], far[i + wide - 1]) + DIAGONAL)
		parts[part] = far.slice((first - from) * wide, (mini(first + BAND * 2, size.y) - from) * wide))
	var all := PackedFloat32Array()
	for part in parts:
		all.append_array(part)
	return all
