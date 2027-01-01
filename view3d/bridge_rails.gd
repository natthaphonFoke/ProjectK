class_name BridgeRails
extends RefCounted
## ราวไม้สองข้างสะพานที่วางตามช่อง ต่อเนื่องทั้งสะพานและเลยถึงแผ่นไม้บนฝั่ง เว้นตรงที่ทางอื่นมาต่อ

## ราวอยู่ห่างกลางช่องเท่านี้ (ช่อง) และเลยขอบน้ำไปบนฝั่งอีกเท่านี้
const OUT := 0.475
const ON_BANK := 0.30
## มือจับสูงครึ่งตัวคน
const HIGH := 0.44
const POST_EVERY := 0.92
const DARK := Color(1.0, 0.98, 0.95)
const SANK := 0.30

## เจ้าของเลือก LOG (1 ม.ค.) อีกสองแบบเก็บไว้
enum Style { RAILS, CROSSED, LOG }
static var style := Style.LOG


## ช่วงของราว หน่วยเป็นช่อง ปลายไหนอยู่บนฝั่งหรือจบตรงนั้นมีเสาใหญ่
class Run:
	var from: Vector2
	var to: Vector2
	var is_first := false
	var is_last := false
	var floor := 0.0


## สะพานขึ้นฝั่งได้อย่างน้อยสองทาง ปลายตันเป็นท่าเรือ ไม่มีราว
static func is_crossing(part: Array[Vector2i], has_road: Callable, is_water: Callable) -> bool:
	var ends: Dictionary[Vector2i, bool] = {}
	for cell in part:
		for step in Town.NEIGHBORS:
			if has_road.call(cell + step) and not is_water.call(cell + step):
				ends[cell + step] = true
	return ends.size() > 1


## cells คือช่องน้ำที่มีทาง has_road(ช่อง) กับ is_water(ช่อง) ใช้ดูว่าอะไรอยู่ข้างๆ floor_at(ช่อง) คือความสูงของพื้นไม้
static func runs_of(cells: Array[Vector2i], has_road: Callable, is_water: Callable, floor_at: Callable) -> Array[Run]:
	var found: Array[Run] = []
	for cell in cells:
		for side: Vector2i in Town.NEIGHBORS:
			if has_road.call(cell + side):
				continue
			var along := Vector2i(absi(side.y), absi(side.x))
			# เริ่มที่ช่องแรกของด้านที่ตรงกัน แล้วเดินไปจนสุด
			if _goes_on(cell - along, side, has_road, is_water):
				continue
			var last := cell
			while _goes_on(last + along, side, has_road, is_water):
				last += along
			var run := Run.new()
			var start := _reach(cell, -along, side, has_road, is_water)
			var stop := _reach(last, along, side, has_road, is_water)
			run.from = Vector2(cell) + Vector2(side) * OUT - Vector2(along) * start
			run.to = Vector2(last) + Vector2(side) * OUT + Vector2(along) * stop
			run.is_first = has_road.call(cell - along) and not is_water.call(cell - along)
			run.is_last = has_road.call(last + along) and not is_water.call(last + along)
			run.floor = floor_at.call(cell)
			found.append(run)
	return found


static func _goes_on(cell: Vector2i, side: Vector2i, has_road: Callable, is_water: Callable) -> bool:
	return has_road.call(cell) and is_water.call(cell) and not has_road.call(cell + side)


## ราวยาวจากกลางช่องไปทาง step เท่าไร
static func _reach(cell: Vector2i, step: Vector2i, side: Vector2i, has_road: Callable, is_water: Callable) -> float:
	if not has_road.call(cell + step):
		return OUT
	if is_water.call(cell + step):
		# มุมใน ชนกับราวของช่องที่เลี้ยวไป
		return 1.0 - OUT
	return 0.5 if has_road.call(cell + step + side) else 0.5 + ON_BANK


static func build(runs: Array[Run]) -> ArrayMesh:
	var work := Carpentry.new()
	for run in runs:
		work.rng.seed = hash(run.from)
		_raise(work, run)
	return null if work.is_empty() else work.mesh()


static func _raise(work: Carpentry, run: Run) -> void:
	var rng := work.rng
	var a := Vector3(run.from.x * Grid3D.CELL, run.floor, run.from.y * Grid3D.CELL)
	var b := Vector3(run.to.x * Grid3D.CELL, run.floor, run.to.y * Grid3D.CELL)
	var way := (b - a).normalized()
	var count := maxi(1, roundi(a.distance_to(b) / POST_EVERY))
	var heads: Array[Vector3] = []
	var feet: Array[Vector3] = []
	var thick := 0.062 if style == Style.LOG else 0.050
	for i in count + 1:
		var foot := a.lerp(b, float(i) / count)
		var is_end := i == 0 and run.is_first or i == count and run.is_last
		var head := foot + Vector3.UP * (HIGH + rng.randf_range(-0.012, 0.012))
		feet.append(foot)
		heads.append(head)
		var wide := thick * (1.28 if is_end else 1.0)
		var top := head + Vector3.UP * (0.10 if is_end else 0.025)
		work.pole(foot - Vector3.UP * SANK, top, wide, Carpentry.Tone.TIMBER, rng.randf_range(0.94, 1.06), DARK)
		if is_end:
			# หัวเสามีฝาไม้ทับ
			work.pole(top - Vector3.UP * 0.01, top + Vector3.UP * 0.035, wide * 1.28, Carpentry.Tone.PLANK, 1.02, DARK)
	for i in count:
		var from := heads[i]
		var to := heads[i + 1]
		match style:
			Style.RAILS:
				_bar(work, from, to, way, 0.034, 0.0)
				_bar(work, feet[i].lerp(from, 0.50), feet[i + 1].lerp(to, 0.50), way, 0.024, 0.0)
			Style.CROSSED:
				_bar(work, from, to, way, 0.034, 0.0)
				_bar(work, feet[i].lerp(from, 0.14), feet[i + 1].lerp(to, 0.14), way, 0.022, 0.0)
				_bar(work, feet[i].lerp(from, 0.16), feet[i + 1].lerp(to, 0.92), way, 0.020, 0.0)
				_bar(work, feet[i].lerp(from, 0.92), feet[i + 1].lerp(to, 0.16), way, 0.020, 0.0)
			Style.LOG:
				_bar(work, from, to, way, 0.056, 0.03)
				for k in 3:
					var part := (k + 1.0) / 4.0
					var foot := feet[i].lerp(feet[i + 1], part)
					work.pole(foot - Vector3.UP * 0.02, foot + Vector3.UP * (HIGH - 0.03), 0.021, Carpentry.Tone.PLANK, rng.randf_range(0.92, 1.04), DARK)


## ท่อนขวาง ยื่นเลยเสาเล็กน้อย
static func _bar(work: Carpentry, from: Vector3, to: Vector3, way: Vector3, thick: float, past: float) -> void:
	work.pole(from - way * past, to + way * past, thick, Carpentry.Tone.PLANK, work.rng.randf_range(0.94, 1.05), DARK)
