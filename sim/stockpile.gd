class_name Stockpile
extends RefCounted
## ของในคลังรวมของเมือง ความจุคิดแยกแต่ละชนิด
## ถ้าความจุลดลงจนน้อยกว่าของที่มี ของเดิมไม่หาย แต่รับเพิ่มไม่ได้จนกว่าจะใช้ออกไป

signal changed

const START: Dictionary[int, int] = {
	Goods.Kind.WOOD: 90,
	Goods.Kind.STONE: 30,
	Goods.Kind.CROPS: 60,
}
const DEFAULT_LOW := 50
const DEFAULT_HIGH := 100
## ของก่อสร้างในเกมจริง เหลือต่ำกว่าส่วนนี้ของเป้าก็ออกไปหาต่อ ไม่รอจนเหลือครึ่ง
const TOP_UP := 0.8
## รับของล้นคลังได้เพิ่มอีก 35% ของความจุปกติ (ไม่ล้นไม่จำกัด) เพื่อให้คนยืนรอขายส่งของได้และเกิดกองล้นหน้าคลัง
const OVERFLOW_RATIO := 0.35
const MIN_OVERFLOW := 16

## เปิดรับของล้นคลังแบบจำกัดเพดานเมื่อชาวบ้านขนมาส่ง (ปิดใน Simulation.new() เพื่อไม่กระทบเทสต์เก่า เปิดอัตโนมัติใน Main)
var allow_overflow := false
## ไม่มีระบบของ สร้างอะไรก็ไม่ต้องใช้ของ (SimpleTown)
var is_endless := false
var capacity := 0:
	set(value):
		# เป้าหมายโตตามคลัง คลังใหม่จึงมีคนหาของมาเติมเอง
		if capacity > 0 and value > 0:
			for kind in _low:
				_low[kind] = roundi(_low[kind] * float(value) / capacity)
				_high[kind] = maxi(roundi(_high[kind] * float(value) / capacity), _low[kind] + 1)
		capacity = maxi(value, 0)
		_after_change()

## ชนิดที่เก็บได้ไม่เท่าชนิดอื่น (EconomyConfig.HALL_CAPS) ไม่มีในนี้ใช้ capacity
var _rooms: Dictionary[int, int] = {}
var _amounts: Dictionary[int, int] = {}
var _low: Dictionary[int, int] = {}
var _high: Dictionary[int, int] = {}
var _wanted: Dictionary[int, bool] = {}
## ของที่เจ้าเมืองปิดรับซื้อ ไม่มีใครออกไปหาจนกว่าจะเปิด
var _closed: Dictionary[int, bool] = {}
## ของที่เข้าและออกคลังวันนี้ กับเมื่อวาน ใช้บอกผู้เล่นว่าได้และใช้วันละเท่าไร
var _came: Dictionary[int, int] = {}
var _went: Dictionary[int, int] = {}
var _came_before: Dictionary[int, int] = {}
var _went_before: Dictionary[int, int] = {}
var _has_a_day := false


func _init(start_capacity: int, start: Dictionary[int, int] = START) -> void:
	for kind: int in Goods.Kind.values():
		_amounts[kind] = mini(start.get(kind, 0), start_capacity)
		_low[kind] = DEFAULT_LOW
		_high[kind] = DEFAULT_HIGH
		_wanted[kind] = true
	capacity = start_capacity


func amount(kind: Goods.Kind) -> int:
	return _amounts[kind]


func food() -> int:
	var total := 0
	for kind in Goods.FOODS:
		total += _amounts[kind]
	return total


func capacity_of(kind: Goods.Kind) -> int:
	return _rooms.get(kind, capacity)


## ตั้งที่เก็บแยกชนิด ชนิดที่ไม่มีในนี้เก็บได้เท่าที่มากที่สุด
func set_rooms(rooms: Dictionary[int, int]) -> void:
	if rooms == _rooms:
		return
	_rooms = rooms.duplicate()
	capacity = rooms.values().max()


func free_space(kind: Goods.Kind) -> int:
	return maxi(capacity_of(kind) - _amounts[kind], 0)


## เพดานรับของล้นคลังสูงสุด (รับเกินความจุปกติได้จำกัด ไม่ใช่รับไม่จำกัด)
func overflow_cap() -> int:
	if capacity <= 0:
		return 0
	return capacity + maxi(MIN_OVERFLOW, roundi(float(capacity) * OVERFLOW_RATIO))


## จำนวนของชนิดนี้ที่ล้นเกินความจุปกติออกมาวางข้างคลัง
func overflow_amount(kind: Goods.Kind) -> int:
	return maxi(_amounts[kind] - capacity, 0)


## สัดส่วนความล้น 0.0 (ไม่ล้น) ถึง 1.0 (ล้นเต็มเพดานแล้ว)
func overflow_ratio(kind: Goods.Kind) -> float:
	var extra := overflow_cap() - capacity
	if extra <= 0:
		return 0.0
	return clampf(float(overflow_amount(kind)) / float(extra), 0.0, 1.0)


## ที่ว่างรวมส่วนรับล้นที่ยังพอรับเพิ่มได้
func overflow_free_space(kind: Goods.Kind) -> int:
	return maxi(overflow_cap() - _amounts[kind], 0)


func is_overflowing(kind: Goods.Kind) -> bool:
	return _amounts[kind] > capacity


## ชนิดของทุกอย่างที่กำลังล้นคลังอยู่ตอนนี้
func overflowing_kinds() -> Array[Goods.Kind]:
	var out: Array[Goods.Kind] = []
	for kind: int in Goods.Kind.values():
		if _amounts[kind] > capacity:
			out.append(kind as Goods.Kind)
	return out


## คืนจำนวนที่รับเข้าได้จริง (ไม่เกินความจุปกติ) ส่วนที่เกินผู้เรียกต้องจัดการเอง
func add(kind: Goods.Kind, count: int) -> int:
	assert(count >= 0)
	var accepted := mini(count, free_space(kind))
	_put_in(kind, accepted)
	_after_change()
	return accepted


## คืนของที่เพิ่งจ่ายไป ได้ครบแม้คลังเต็ม เพราะเป็นของที่เคยอยู่ในคลัง
func give_back(cost: Dictionary[int, int]) -> void:
	for kind in cost:
		_put_in(kind, cost[kind])
	_after_change()


## รับของเข้าคลังรวมส่วนล้นได้ไม่เกิน overflow_cap() (ใช้ตอนชาวบ้านขนของมาขาย/ส่งหน้าคลัง)
func add_with_overflow(kind: Goods.Kind, count: int) -> int:
	assert(count >= 0)
	var accepted := mini(count, overflow_free_space(kind))
	if accepted <= 0:
		return 0
	_put_in(kind, accepted)
	_after_change()
	return accepted


## คนที่ขนมาส่งหน้าคลัง: เมื่อ allow_overflow เปิดอยู่จะรับล้นได้จนถึงเพดานล้น (overflow_cap) แต่ไม่รับไม่จำกัด
func deliver(kind: Goods.Kind, count: int) -> int:
	if count <= 0:
		return 0
	if not allow_overflow:
		if free_space(kind) == 0:
			return 0
		_put_in(kind, count)
		_after_change()
		return count
	var room := overflow_free_space(kind)
	if room <= 0:
		return 0
	var accepted := mini(count, room)
	_put_in(kind, accepted)
	_after_change()
	return accepted


## ส่วนที่ยังขาด ว่างเปล่าถ้าของพอ
func missing(cost: Dictionary[int, int]) -> Dictionary[int, int]:
	if is_endless:
		return {}
	return lacks(cost)


## ส่วนที่ยังขาดจากของที่มีจริง แม้ในเมืองที่ทางเดินฟรี (PlotWorks)
func lacks(cost: Dictionary[int, int]) -> Dictionary[int, int]:
	var lacking: Dictionary[int, int] = {}
	for kind in cost:
		if _amounts[kind] < cost[kind]:
			lacking[kind] = cost[kind] - _amounts[kind]
	return lacking


## จ่ายครบทุกอย่างหรือไม่จ่ายเลย
func spend(cost: Dictionary[int, int]) -> bool:
	if not missing(cost).is_empty():
		return false
	if not is_endless:
		take_out(cost)
	return true


## เอาของออกจากคลังจริง ผู้เรียกตรวจแล้วว่าพอ
func take_out(cost: Dictionary[int, int]) -> void:
	for kind in cost:
		_amounts[kind] -= cost[kind]
		_went[kind] = _went.get(kind, 0) + cost[kind]
	_after_change()


## ตั้งของตั้งต้นใหม่ ชนิดที่ไม่มีในนี้เป็นศูนย์
func set_amounts(start: Dictionary[int, int]) -> void:
	for kind in _amounts:
		_amounts[kind] = start.get(kind, 0)
	_after_change()


## ได้มาวันละเท่าไร นับจากเมื่อวาน วันแรกนับเท่าที่ผ่านมาของวันนี้
func made_a_day(kind: Goods.Kind) -> int:
	return (_came_before if _has_a_day else _came).get(kind, 0)


func used_a_day(kind: Goods.Kind) -> int:
	return (_went_before if _has_a_day else _went).get(kind, 0)


func start_day() -> void:
	_came_before = _came
	_went_before = _went
	_came = {}
	_went = {}
	_has_a_day = true


func _put_in(kind: Goods.Kind, count: int) -> void:
	_amounts[kind] += count
	_came[kind] = _came.get(kind, 0) + count


func low_target(kind: Goods.Kind) -> int:
	return _low[kind]


func high_target(kind: Goods.Kind) -> int:
	return _high[kind]


## เป้าสูงจะมากกว่าเป้าต่ำเสมออย่างน้อย 1
func set_targets(kind: Goods.Kind, low: int, high: int) -> void:
	_low[kind] = maxi(low, 0)
	_high[kind] = maxi(high, _low[kind] + 1)
	request(kind)


## หาของพวกนี้มาเติมเร็วขึ้น เป้าที่ผู้เล่นตั้งเองแล้วไม่แตะ
func keep_topped_up(kinds: Array[Goods.Kind]) -> void:
	for kind in kinds:
		if absf(_low[kind] * 2.0 - _high[kind]) <= 1.0 and _high[kind] > 2:
			set_targets(kind, roundi(_high[kind] * TOP_UP), _high[kind])


## ผู้เล่นเพิ่งสั่งหาของชนิดนี้ ให้เริ่มเลยโดยไม่ต้องรอต่ำกว่าเป้าต่ำ เว้นแต่ถึงเป้าสูงแล้ว
func request(kind: Goods.Kind) -> void:
	_wanted[kind] = true
	_after_change()


## จำนวนที่คนงานควรหยุดหา ไม่เกินความจุ
func stop_amount(kind: Goods.Kind) -> int:
	return mini(_high[kind], capacity_of(kind))


## ควรหาของชนิดนี้เพิ่มหรือไม่ ถึงเป้าสูงแล้วหยุด และเริ่มใหม่เมื่อต่ำกว่าเป้าต่ำ
## ระหว่างสองเป้าจะคงคำตอบเดิม คนงานจึงไม่สลับงานไปมา
func wants(kind: Goods.Kind) -> bool:
	return _wanted[kind] and not _closed.has(kind)


func is_buying(kind: Goods.Kind) -> bool:
	return not _closed.has(kind)


func set_buying(kind: Goods.Kind, on: bool) -> void:
	if on:
		_closed.erase(kind)
	else:
		_closed[kind] = true
	changed.emit()


func to_data() -> Dictionary:
	return {
		"amounts": _amounts.duplicate(), "low": _low.duplicate(),
		"high": _high.duplicate(), "wanted": _wanted.duplicate(),
		"allow_overflow": allow_overflow, "closed": _closed.duplicate(),
		"flow": [_came.duplicate(), _went.duplicate(), _came_before.duplicate(), _went_before.duplicate(), _has_a_day],
	}


## ต้องเรียกหลังตั้งความจุแล้ว เพราะความจุมีผลกับ _wanted
func load_data(data: Dictionary) -> void:
	# ไฟล์เก่าไม่มีของชนิดใหม่ ใช้ค่าเริ่มต้นของชนิดนั้น
	_amounts.merge(data.amounts, true)
	_low.merge(data.low, true)
	_high.merge(data.high, true)
	_wanted.merge(data.wanted, true)
	allow_overflow = data.get("allow_overflow", false)
	_closed.assign(data.get("closed", {}))
	var flow: Array = data.get("flow", [{}, {}, {}, {}, false])
	_came.assign(flow[0])
	_went.assign(flow[1])
	_came_before.assign(flow[2])
	_went_before.assign(flow[3])
	_has_a_day = flow[4]
	changed.emit()


func _after_change() -> void:
	for kind in _amounts:
		if _amounts[kind] >= stop_amount(kind):
			_wanted[kind] = false
		elif _amounts[kind] < mini(_low[kind], capacity):
			_wanted[kind] = true
	changed.emit()
