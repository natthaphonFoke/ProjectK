class_name Nearby
extends RefCounted
## โลกใบใหญ่ (WorldMap.is_vast): ของละเอียดในฉากมีเฉพาะผืนที่อยู่รอบกล้อง ผืนที่ใกล้มาก่อน ผืนที่ไกลออกไปถูกเก็บ
## ผืนหนึ่งคิดในเธรด (think คืนข้อมูลล้วนๆ) แล้วขึ้นฉากทีละขั้นไม่เกินเวลาที่กำหนดต่อเฟรม (steps) จึงไม่กระตุก

## ผืนหนึ่งกว้างกี่ช่อง มีของละเอียดถึงกี่ช่องจากที่กล้องมอง และเก็บเมื่อไกลเกินนั้นไปอีกกี่ช่อง
const REGION := 16
const REACH := 68.0
const SLACK := 20.0
## ต้องมีครบก่อนเริ่มเล่น
const FIRST_REACH := 40.0
## เวลาที่ใช้ต่อเฟรม (ไมโครวินาที) และคิดล่วงหน้ากี่ผืน
const TIME := 2600
const AHEAD := 3

## think(ผืน, กรอบช่อง) -> ข้อมูล เรียกในเธรด
var think := Callable()
## ขั้นตอนขึ้นฉาก แต่ละขั้นคือ step(ผืน, กรอบช่อง, ข้อมูล)
var steps: Array[Callable] = []
## drop(ผืน, กรอบช่อง)
var drop := Callable()

var _size: Vector2i
var _here := Vector2i.MAX
## ผืนที่มีของครบแล้ว
var _shown: Dictionary[Vector2i, bool] = {}
var _waiting: Array[Vector2i] = []
## ผืนที่กำลังคิด -> หมายเลขงาน ข้อมูลอยู่ใน _thoughts เมื่อเสร็จ
var _tasks: Dictionary[Vector2i, int] = {}
var _thoughts: Dictionary[Vector2i, Array] = {}
## ผืนที่กำลังขึ้นฉาก และทำถึงขั้นไหน
var _raising := Vector2i.MAX
var _step := 0


func _init(map_size: Vector2i) -> void:
	_size = map_size


static func region_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / REGION).floor())


static func area_of(region: Vector2i) -> Rect2i:
	return Rect2i(region * REGION, Vector2i.ONE * REGION)


func has(region: Vector2i) -> bool:
	return _shown.has(region)


## ผืนที่ขึ้นแล้วหรือกำลังขึ้น
func regions() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	found.assign(_shown.keys())
	if _raising != Vector2i.MAX:
		found.append(_raising)
	return found


func is_busy() -> bool:
	return not _waiting.is_empty() or not _tasks.is_empty() or _raising != Vector2i.MAX


static func _gap(region: Vector2i, cell: Vector2i) -> float:
	return (Vector2(region) * REGION + Vector2.ONE * (REGION / 2.0 - 0.5)).distance_to(cell)


## กล้องมองช่องนี้อยู่
func follow(cell: Vector2i, reach := REACH) -> void:
	var here := region_of(cell)
	if here == _here:
		return
	_here = here
	for region: Vector2i in _shown.keys():
		if _gap(region, cell) > REACH + SLACK:
			_shown.erase(region)
			drop.call(region, area_of(region))
	_waiting.clear()
	var far := ceili(reach / REGION) + 1
	for y in range(maxi(here.y - far, 0), mini(here.y + far + 1, ceili(_size.y / float(REGION)))):
		for x in range(maxi(here.x - far, 0), mini(here.x + far + 1, ceili(_size.x / float(REGION)))):
			var region := Vector2i(x, y)
			if _gap(region, cell) <= reach and not _shown.has(region) and not _tasks.has(region) and region != _raising:
				_waiting.append(region)
	_waiting.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return _gap(a, cell) < _gap(b, cell))


## เรียกทุกเฟรม ทำไม่เกินเวลาที่ให้ อย่างน้อยหนึ่งขั้น
func carry_on(time := TIME) -> void:
	var from := Time.get_ticks_usec()
	while _tasks.size() < AHEAD and not _waiting.is_empty():
		_start(_waiting.pop_front())
	while Time.get_ticks_usec() - from < time:
		if _raising == Vector2i.MAX and not _pick():
			return
		_raise()


func _start(region: Vector2i) -> void:
	var box: Array = [null]
	_thoughts[region] = box
	_tasks[region] = WorkerThreadPool.add_task(func() -> void: box[0] = think.call(region, area_of(region)))


## หยิบผืนที่คิดเสร็จแล้วมาขึ้นฉาก
func _pick() -> bool:
	for region in _tasks:
		if WorkerThreadPool.is_task_completed(_tasks[region]):
			WorkerThreadPool.wait_for_task_completion(_tasks[region])
			_tasks.erase(region)
			_raising = region
			_step = 0
			return true
	return false


func _raise() -> void:
	steps[_step].call(_raising, area_of(_raising), _thoughts[_raising][0])
	_step += 1
	if _step >= steps.size():
		_thoughts.erase(_raising)
		_shown[_raising] = true
		_raising = Vector2i.MAX


## ก่อนที่แผนที่หรือเมืองจะเปลี่ยน ให้งานในเธรดเสร็จก่อน จะได้ไม่อ่านของที่กำลังถูกแก้
func settle() -> void:
	for region in _tasks:
		WorkerThreadPool.wait_for_task_completion(_tasks[region])
	var done := _tasks.keys()
	_tasks.clear()
	# ผืนที่หยิบมาแล้วแต่ยังไม่ได้ขึ้นฉากก็คิดใหม่ด้วย
	if _raising != Vector2i.MAX and _step == 0:
		done.append(_raising)
		_raising = Vector2i.MAX
	# ที่คิดไว้ก่อนเปลี่ยนใช้ไม่ได้แล้ว คิดใหม่
	for region: Vector2i in done:
		_thoughts.erase(region)
		_waiting.push_front(region)


## ให้รอบกล้องมีของครบก่อนเริ่มเล่น
func fill(cell: Vector2i, reach := FIRST_REACH) -> void:
	_here = Vector2i.MAX
	follow(cell, reach)
	var first := _waiting.duplicate()
	_waiting.clear()
	var thoughts: Array = []
	thoughts.resize(first.size())
	WideFields.each(first.size(), func(i: int) -> void: thoughts[i] = think.call(first[i], area_of(first[i])))
	for i in first.size():
		for step in steps:
			step.call(first[i], area_of(first[i]), thoughts[i])
		_shown[first[i]] = true
	# รอบนอกตามมาทีหลัง
	_here = Vector2i.MAX
	follow(cell)
