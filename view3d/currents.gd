class_name Currents
extends RefCounted
## ทิศน้ำไหลของน้ำทั้งแผนที่: จากน้ำตกลงมาตามแม่น้ำไปออกขอบแผนที่ หรือจากน้ำผืนใหญ่ออกทางน้ำเล็ก
## ช่วงกว้างและแขนงตันแทบไม่ไหล ทะเลกับบ่อที่ไม่มีทางเข้าออกเป็นน้ำนิ่ง ไม่มีผลกับเกมและไม่อยู่ในไฟล์บันทึก
## คิดแรงดันน้ำที่ต้นทางเป็น 1 ปลายทางเป็น 0 แล้วให้ทุกช่องเป็นค่าเฉลี่ยของช่องรอบๆ น้ำไหลจากมากไปน้อย

const PAD := GroundView.PAD
## เฉลี่ยกี่รอบ และเร่งให้นิ่งเร็วขึ้นเท่าไร
const ROUNDS := 160
const PUSH := 1.88
## ช่องหนึ่งมีน้ำผ่านกี่ส่วนของทั้งสายจึงเริ่มเห็นว่าไหล และไหลเต็มที่ แม่น้ำกว้างสี่ช่องคือ 0.25
const STILL := 0.07
const FULL := 0.20
## น้ำผืนใหญ่ที่เป็นต้นทางเองได้ ลึกจากฝั่งและห่างปากน้ำอย่างน้อยกี่ช่อง
const LAKE_DEEP := 3
const LAKE_FAR := 7
## ลายน้ำเลยขึ้นฝั่งกี่ช่อง ให้ขอบน้ำที่คดเคี้ยวมีลายครบ และจางหายนอกแผนที่
const BEYOND := 4
const FADE_OUT := 0.62
## ใต้น้ำตกน้ำแตกฟองไปไกลกี่ช่อง
const FROTH := 4
## ความไหลที่เห็นจางลงสู่น้ำนิ่งไปไกลกี่ช่อง ไม่ให้เห็นรอยตัด
const EASE := 16

## ทิศและความแรง 0 ถึง 1 ของช่องที่ไหล ช่องน้ำนิ่งไม่มี
var ways: Dictionary[Vector2i, Vector2] = {}
## ต่อช่อง r ระยะขวางสายน้ำ g ระยะตามสายน้ำจากต้นทาง หน่วยเป็นช่อง b ฟองใต้น้ำตก
var texture: ImageTexture
var _world: WorldMap
## แรงดันของช่องที่น้ำสายนั้นมีทางเข้าออก และน้ำที่ผ่านทั้งสาย
var _press: Dictionary[Vector2i, float] = {}
var _runs: Dictionary[Vector2i, Vector2] = {}
## (ขวาง, ตาม, แรง)
var _spots: Dictionary[Vector2i, Vector3] = {}
var _eased: Dictionary[Vector2i, float] = {}


## โลกใบใหญ่: แม่น้ำไหลตามกลางสายที่รู้ตั้งแต่ปั้นแผนที่ (WorldMap.rivers) แถวละสี่ค่าต่อช่อง (ขวาง, ตาม, แรง, ฟอง)
var _streams := PackedFloat32Array()
## ความกว้างที่ลายไหลครอบจากกลางสาย และไหลต่อออกไปในทะเลกี่ช่อง จางหายภายในกี่ช่อง
const STREAM := Vector2(3.6, 6.4)
const OUT_TO_SEA := 9


func _init(world: WorldMap) -> void:
	_world = world
	if world.is_vast():
		_follow_rivers()
		return
	var seen: Dictionary[Vector2i, bool] = {}
	for start in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		if world.is_water(start) and not seen.has(start):
			_solve(_body(start, seen))
	for cell in _runs:
		var run := _runs[cell]
		var power := smoothstep(STILL, FULL, run.length())
		if power > 0.0:
			ways[cell] = run.normalized() * power
	_unroll()
	_ease()
	texture = ImageTexture.create_from_image(_image())


func _follow_rivers() -> void:
	var wide := _world.size.x
	_streams.resize(wide * _world.size.y * 4)
	var ranks := PackedFloat32Array()
	ranks.resize(wide * _world.size.y)
	for river in _world.rivers:
		if river.size() < 4:
			continue
		var line := river.duplicate()
		var on := (line[-1] - line[maxi(line.size() - 7, 0)]).normalized()
		for k in OUT_TO_SEA:
			line.append(line[-1] + on)
		for turn in 3:
			line = Brooks._soften(line)
		line = Brooks.even(line, 1.0)
		var count := line.size()
		var reach := ceili(STREAM.y)
		# ฟองใต้น้ำตก
		var froth := PackedFloat32Array()
		froth.resize(count)
		var high := _world.level_at(Vector2i(line[0].round()))
		for k in count:
			var level := _world.level_at(Vector2i(line[k].round()))
			if level < high or k == 0:
				for near in range(maxi(k - 1, 0), mini(k + FROTH, count)):
					froth[near] = maxf(froth[near], 0.5 if near < k else 1.0 - float(near - k) / FROTH)
			high = mini(high, level)
		for k in count:
			var way := (line[mini(k + 1, count - 1)] - line[maxi(k - 1, 0)]).normalized()
			var fade := smoothstep(0.0, OUT_TO_SEA, count - 1 - k)
			var middle := Vector2i(line[k].round())
			for y in range(maxi(middle.y - reach, 0), mini(middle.y + reach + 1, _world.size.y)):
				for x in range(maxi(middle.x - reach, 0), mini(middle.x + reach + 1, wide)):
					var off := Vector2(x, y) - line[k]
					var far := off.length()
					var power := fade * (1.0 - smoothstep(STREAM.x, STREAM.y, far))
					# ช่องที่สองสายแย่งกันใช้สายที่ใกล้และแรงกว่า
					var rank := power + 2.0 / (1.0 + far) * (0.2 + fade)
					var i := y * wide + x
					if power <= 0.0 or ranks[i] >= rank:
						continue
					ranks[i] = rank
					_streams[i * 4] = off.dot(Vector2(-way.y, way.x))
					_streams[i * 4 + 1] = k + off.dot(way)
					_streams[i * 4 + 2] = power
					_streams[i * 4 + 3] = froth[k]
	var size := _world.size + Vector2i(PAD, PAD) * 2
	var values := PackedFloat32Array()
	values.resize(size.x * size.y * 3)
	for i in ranks.size():
		if ranks[i] > 0.0:
			var at := ((i / wide + PAD) * size.x + i % wide + PAD) * 3
			values[at] = _streams[i * 4]
			values[at + 1] = _streams[i * 4 + 1]
			values[at + 2] = _streams[i * 4 + 3]
	texture = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBF, values.to_byte_array()))


## ความไหลที่เห็นของช่องที่ i ในโลกใบใหญ่
func seen_wide(i: int) -> float:
	return _streams[i * 4 + 2]


func strength_at(cell: Vector2i) -> float:
	if _world.is_vast():
		return _streams[(cell.y * _world.size.x + cell.x) * 4 + 2] if _world.in_bounds(cell) else 0.0
	return _spots[cell].z if _spots.has(cell) else 0.0


## ความไหลที่เห็นบนผิวน้ำ เบาลงทีละช่องจนกลืนกับน้ำนิ่ง
func seen_at(cell: Vector2i) -> float:
	if _world.is_vast():
		return strength_at(cell)
	return _eased.get(cell, 0.0)


func _ease() -> void:
	for cell in _spots:
		_eased[cell] = _spots[cell].z
	for turn in EASE:
		var next: Dictionary[Vector2i, float] = {}
		for cell in _eased:
			var sum := 0.0
			var count := 0
			for near in Neighborhoods.around(cell):
				if _eased.has(near):
					sum += _eased[near]
					count += 1
			next[cell] = maxf(sum / count, _spots[cell].z * 0.55)
		_eased = next


## ช่องนอกแผนที่ที่แม่น้ำไหลผ่านออกทะเล บานออกเล็กน้อย
func mouths() -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for cell in ways:
		for step in Town.NEIGHBORS:
			if _world.in_bounds(cell + step) or ways[cell].length() < 0.15:
				continue
			for far in range(1, PAD + 1):
				for side in range(-1 if far > 1 else 0, 2 if far > 1 else 1):
					found[cell + step * far + Vector2i(step.y, step.x) * side] = true
	return found


## น้ำที่ต่อกันในระดับเดียวกัน
func _body(start: Vector2i, seen: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	var body: Array[Vector2i] = [start]
	seen[start] = true
	var head := 0
	while head < body.size():
		for step in Town.NEIGHBORS:
			var next := body[head] + step
			if _world.is_water(next) and not seen.has(next) and _world.level_at(next) == _world.level_at(start):
				seen[next] = true
				body.append(next)
		head += 1
	return body


## ห่างจากช่องเหล่านี้กี่ก้าวเมื่อไปตามน้ำผืนเดียวกัน
static func _steps_from(starts: Array[Vector2i], body: Dictionary[Vector2i, int]) -> Dictionary[Vector2i, int]:
	var steps: Dictionary[Vector2i, int] = {}
	for cell in starts:
		steps[cell] = 0
	var queue := starts.duplicate()
	var head := 0
	while head < queue.size():
		var cell: Vector2i = queue[head]
		head += 1
		for step in Town.NEIGHBORS:
			if body.has(cell + step) and not steps.has(cell + step):
				steps[cell + step] = steps[cell] + 1
				queue.append(cell + step)
	return steps


func _solve(cells: Array[Vector2i]) -> void:
	var level := _world.level_at(cells[0])
	var body: Dictionary[Vector2i, int] = {}
	for i in cells.size():
		body[cells[i]] = i
	var tops: Array[Vector2i] = []
	var lips: Array[Vector2i] = []
	var mouths: Array[Vector2i] = []
	var banks: Array[Vector2i] = []
	for cell in cells:
		for step in Town.NEIGHBORS:
			var next := cell + step
			if not _world.in_bounds(next):
				mouths.append(cell)
			elif not _world.is_water(next):
				banks.append(cell)
			elif _world.level_at(next) > level:
				tops.append(cell)
			elif _world.level_at(next) < level:
				lips.append(cell)
	if tops.is_empty() and lips.is_empty() and mouths.is_empty():
		return
	var ends := lips if not lips.is_empty() else mouths
	# กลางผืนที่กว้างที่สุด เป็นต้นทางเมื่อไม่มีน้ำตกลงมา หรือเป็นปลายทางเมื่อไม่มีทางออก
	var deep := _steps_from(banks, body)
	var middle := cells[0]
	for cell in cells:
		if deep.get(cell, 0) > deep.get(middle, 0):
			middle = cell
	var held := -1
	var is_spring := tops.is_empty()
	if is_spring:
		if lips.is_empty() and (deep.get(middle, 0) < LAKE_DEEP or _steps_from(ends, body).get(middle, 0) < LAKE_FAR):
			return
		held = body[middle]
	elif ends.is_empty():
		held = body[middle]
	if tops.is_empty():
		tops.append(middle)
	if ends.is_empty():
		ends.append(middle)
	var from := _steps_from(tops, body)
	var to := _steps_from(ends, body)
	# ช่องรอบๆ ของแต่ละช่อง -1 ฝั่ง -2 น้ำเข้า -3 น้ำออก
	var around := PackedInt32Array()
	var press := PackedFloat64Array()
	for cell in cells:
		press.append((to[cell] + 0.5) / float(from[cell] + to[cell] + 1))
		for step in Town.NEIGHBORS:
			var next := cell + step
			if body.has(next):
				around.append(body[next])
			elif not _world.in_bounds(next):
				around.append(-3 if lips.is_empty() else -1)
			elif not _world.is_water(next):
				around.append(-1)
			else:
				around.append(-2 if _world.level_at(next) > level else -3)
	if held >= 0:
		press[held] = 1.0 if is_spring else 0.0
	for turn in ROUNDS:
		for i in cells.size():
			if i == held:
				continue
			var sum := 0.0
			var count := 0
			for k in range(i * 4, i * 4 + 4):
				var next := around[k]
				if next == -1:
					continue
				count += 1
				if next >= 0:
					sum += press[next]
				elif next == -2:
					sum += 1.0
			press[i] += (sum / count - press[i]) * PUSH if count > 0 else 0.0
	# น้ำที่ผ่านแต่ละด้านของช่อง เทียบกับทั้งสาย
	var all := 0.0
	for i in cells.size():
		for k in 4:
			var next := around[i * 4 + k]
			if next == -2:
				all += 1.0 - press[i]
			elif i == held and next >= 0 and is_spring:
				all += 1.0 - press[next]
	if all <= 0.0:
		return
	for i in cells.size():
		var run := Vector2.ZERO
		for k in 4:
			var next := around[i * 4 + k]
			if next != -1:
				run += Vector2(Town.NEIGHBORS[k]) * (press[i] - (press[next] if next >= 0 else 1.0 if next == -2 else 0.0))
		_runs[cells[i]] = run * 0.5 / all
		_press[cells[i]] = press[i]


## คลี่สายน้ำเป็นแถบตรง ลายที่วาดบนแถบนี้จึงโค้งตามแม่น้ำเองและต่อกันตลอดสาย
func _unroll() -> void:
	var heads: Dictionary[Vector2i, Vector2] = {}
	for cell in _runs:
		var sum := Vector2.ZERO
		for near in Neighborhoods.around(cell):
			if _runs.has(near):
				sum += _runs[near] * (2.0 if near == cell else 1.0)
		heads[cell] = sum.normalized() if sum.length() > 0.0001 else Vector2.RIGHT
	var order := _runs.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var high := _world.level_at(a) - _world.level_at(b)
		return high > 0 if high != 0 else _press[a] > _press[b] if _press[a] != _press[b] else a < b)
	# แขนงตันรอให้ช่องข้างๆ รู้ค่าก่อน เริ่มนับใหม่เฉพาะน้ำคนละสาย
	var waiting := order.duplicate()
	while not waiting.is_empty():
		var left: Array = []
		for cell: Vector2i in waiting:
			if Neighborhoods.around(cell).any(func(near: Vector2i) -> bool: return _spots.has(near)):
				_spots[cell] = _next_to(cell, heads, 0.0)
			else:
				left.append(cell)
		if left.size() == waiting.size():
			_spots[left.pop_front()] = Vector3.ZERO
		waiting = left
	for turn in 12:
		for cell: Vector2i in order:
			_spots[cell] = _next_to(cell, heads, 0.0)
	for cell: Vector2i in order:
		_spots[cell].z = ways[cell].length() if ways.has(cell) else 0.0
	# เลยขึ้นฝั่งและออกนอกแผนที่
	var edge: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in order:
		edge[cell] = true
	for ring in BEYOND:
		var wider: Dictionary[Vector2i, bool] = {}
		for cell in edge:
			for near in Neighborhoods.around(cell):
				if not _spots.has(near) and not _world.is_water(near):
					wider[near] = true
		var found: Dictionary[Vector2i, Vector3] = {}
		for cell in wider:
			var way := Vector2.ZERO
			var power := 0.0
			var is_sea := not _world.in_bounds(cell)
			for near in Neighborhoods.around(cell):
				if _spots.has(near):
					way += heads[near]
					# ทะเลข้างแม่น้ำที่มีฝั่งคั่นยังนิ่ง ไหลออกทะเลเฉพาะตรงปากน้ำ
					if not is_sea or _world.is_water(near) or not _world.in_bounds(near):
						power = maxf(power, _spots[near].z)
			heads[cell] = way.normalized() if way.length() > 0.0001 else Vector2.RIGHT
			found[cell] = _next_to(cell, heads, power * (1.0 if not is_sea else FADE_OUT if ring < BEYOND - 1 else 0.0))
		_spots.merge(found)
		edge = wider


## ต่อจากช่องข้างๆ ที่รู้แล้ว เฉลี่ยกันให้เรียบ
func _next_to(cell: Vector2i, heads: Dictionary[Vector2i, Vector2], power: float) -> Vector3:
	var sum := Vector2.ZERO
	var count := 0
	for near in Neighborhoods.around(cell):
		if near == cell or not _spots.has(near):
			continue
		var way := (heads[cell] + heads[near]).normalized()
		var gap := Vector2(cell - near)
		sum += Vector2(_spots[near].x, _spots[near].y) + Vector2(gap.dot(Vector2(-way.y, way.x)), gap.dot(way))
		count += 1
	if count == 0:
		return Vector3(0.0, 0.0, power)
	return Vector3(sum.x / count, sum.y / count, power)


## 1 ตรงที่น้ำตกลงมา จางลงตามน้ำ และหน่อยหนึ่งก่อนถึงปากน้ำตก
func _froth() -> Dictionary[Vector2i, float]:
	var froth: Dictionary[Vector2i, float] = {}
	for cell in _runs:
		for step in Town.NEIGHBORS:
			if _world.is_water(cell + step) and _world.level_at(cell + step) != _world.level_at(cell):
				froth[cell] = maxf(froth.get(cell, 0.0), 1.0 if _world.level_at(cell + step) > _world.level_at(cell) else 0.5)
	for turn in FROTH - 1:
		var wider: Dictionary[Vector2i, float] = {}
		for cell in froth:
			for step in Town.NEIGHBORS:
				if not froth.has(cell + step) and _runs.has(cell + step) and _world.level_at(cell + step) == _world.level_at(cell):
					wider[cell + step] = maxf(wider.get(cell + step, 0.0), froth[cell] * (1.0 - 1.0 / (FROTH - turn)))
		froth.merge(wider)
	return froth


func _image() -> Image:
	var froth := _froth()
	var size := _world.size + Vector2i(PAD, PAD) * 2
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBF)
	for cell in _spots:
		var at := cell + Vector2i(PAD, PAD)
		if Rect2i(Vector2i.ZERO, size).has_point(at):
			image.set_pixelv(at, Color(_spots[cell].x, _spots[cell].y, froth.get(cell, 0.0)))
	return image
