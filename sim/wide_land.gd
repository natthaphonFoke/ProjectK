class_name WideLand
extends RefCounted
## ปั้นโลกใบใหญ่ (WorldMap.is_vast): ทวีป ทะเล อ่าว และเกาะ มีแนวภูเขาหิมะ ที่ราบสูง เนินป่า ที่ราบ และที่ชุ่มน้ำต่อกันตามความสูง
## แม่น้ำหลายสายไหลจากภูเขาลงมาทีละชั้น มารวมกัน แล้วออกทะเล สุ่มใหม่ทุกหมายเลขแผนที่
## แผนที่ขนาดเดิมยังปั้นด้วย GreatLand กติกาของระดับ หน้าผา และทางลาดเหมือนกัน
## โลกมีหลายแสนช่อง ทุกอย่างจึงเป็น packed array และลายสุ่มสร้างเป็นภาพครั้งเดียว

## ความกว้างของทวีปหนึ่งราวกี่ช่อง และขอบคดแค่ไหน
const CONTINENT := 150.0
const COAST_WARP := 42.0
## ริมโลกแผ่นดินต่ำลงจนจมทะเล: ชิดขอบกี่ช่องเป็นทะเลเสมอ เริ่มต่ำลงห่างขอบกี่ช่อง และต่ำลงแค่ไหน ฝั่งจึงเว้าแหว่งตามเนินเอง
const RIM := Vector2(9.0, 78.0)
const RIM_DROP := 430.0
## ส่วนของโลกที่เป็นทะเล และส่วนของแผ่นดินที่สูงถึงแต่ละโซน นับจากต่ำสุด
const SEA := 0.40
const LOW_SHARE := 0.50
const FOREST_SHARE := 0.74
const PLATEAU_SHARE := 0.90
## ความชื้นเลื่อนเส้นแบ่งโซนได้กี่ส่วน เส้นจึงไม่เป็นวงซ้อนกัน
const DAMP_SHIFT := 0.13
## ที่ต่ำที่ชื้นกว่านี้เป็นที่ชุ่มน้ำ ที่ชื้นรองลงมาเป็นป่าบนที่ราบ
const WET := 0.66
const WOODED := 0.64
const TERRACE := 7
const SMALLEST_PIT := 46
const SMALLEST_PART := 22
const SMALLEST_POND := 7
## ภูเขาหนึ่งลูกต่อพื้นที่หิมะกี่ช่อง
const SNOW_PER_PEAK := 105
## ทางลาดเพิ่มหนึ่งแห่งต่อแผ่นดินกี่ช่อง
const RAMP_SHARE := 170
## แม่น้ำ: ต้นน้ำห่างกันกี่ช่อง สั้นสุดกี่ช่อง มากสุดกี่สายต่อโลกหนึ่งหมื่นช่อง ครึ่งความกว้างจากตีนเขาถึงปากน้ำ และโตเต็มที่ในกี่ช่อง
const SPRINGS_APART := 26.0
const SHORTEST_RIVER := 26
const RIVERS := 0.9
const RIVER := Vector2(0.9, 2.7)
const RIVER_GROWS := 130.0
## ราคาที่แม่น้ำเลี่ยง ยิ่งมากยิ่งคดเคี้ยว หน่วยเป็นส่วนสี่
const MEANDER := 74
const BRINK := 16
const MOST_PRICE := 128
## ที่ตั้งเมือง: ลานโล่งรัศมีกี่ช่อง รอบๆ ต้องราบ และห่างแม่น้ำหรือทะเลกี่ช่อง
const CLEARING := 10.5
const ROOM := 12
const OFF_WATER := Vector2(13.0, 24.0)

const GRASS := WorldMap.Terrain.GRASS
const WATER := WorldMap.Terrain.WATER
const CLIFF := WorldMap.Terrain.CLIFF
const SLOPE := WorldMap.Terrain.SLOPE
const PEAK := WorldMap.Terrain.PEAK

var _wide: int
var _high: int
var _all: int
var _seed: int
var _rng := RandomNumberGenerator.new()
var _terrain := PackedByteArray()
var _levels := PackedByteArray()
var _zones := PackedByteArray()
## 1 มีช่องข้างๆ ที่สูงกว่า 2 มีช่องข้างๆ ที่ต่ำกว่า
var _steps := PackedByteArray()
## ความสูงของภูเขาเป็นชั้น 0 คือไม่ใช่ภูเขา
var _peaks := PackedFloat32Array()
var _around := PackedInt32Array()
## กลางสายของแม่น้ำ จากต้นน้ำถึงปากน้ำ หน่วยเป็นช่อง
var _rivers: Array[PackedVector2Array] = []


static func form(world: WorldMap, map_seed: int) -> void:
	var land := WideLand.new()
	land._form(world.size, map_seed)
	world.take_land(land._terrain, land._levels, land._zones)
	world.rivers = land._rivers
	world.heart = land._pick_heart(world)


func _form(size: Vector2i, map_seed: int) -> void:
	_wide = size.x
	_high = size.y
	_all = _wide * _high
	_seed = map_seed
	_rng.seed = hash([map_seed, 0x3A7])
	_around = PackedInt32Array([1, -1, _wide, -_wide, _wide + 1, _wide - 1, -_wide + 1, -_wide - 1])
	for field: PackedByteArray in [_terrain, _levels, _zones, _steps]:
		field.resize(_all)
	_peaks.resize(_all)
	_lay_zones()
	_smooth_levels()
	_keep_terraces()
	_drop_slivers()
	_fill_pits()
	_cover_land()
	_raise_mountains()
	_close_pockets()
	_make_cliffs()
	_make_ramps()
	_dry_puddles()
	_make_rivers()
	for i in _all:
		if _zones[i] == Biomes.Kind.LAKE and _terrain[i] != WATER:
			_zones[i] = Biomes.Kind.PLAIN


## ลายสุ่มทั้งโลกเป็นไบต์ normal คือยืดให้เต็มช่วง ไม่งั้น 128 คือศูนย์
func _noise(shift: int, size: float, octaves := 3, warp := 0.0, normal := false) -> PackedByteArray:
	var noise := FastNoiseLite.new()
	noise.seed = _seed + shift
	noise.frequency = 1.0 / size
	noise.fractal_octaves = octaves
	if warp > 0.0:
		noise.domain_warp_enabled = true
		noise.domain_warp_amplitude = warp
		noise.domain_warp_frequency = 1.6 / size
		noise.domain_warp_fractal_octaves = 3
	return noise.get_image(_wide, _high, false, false, normal).get_data()


static func _byte(value: float) -> int:
	return clampi(roundi((value * 0.5 + 0.5) * 255.0), 0, 255) if absf(value) < 2.0 else 999 * signi(roundi(value))


## โซนและระดับมาจากความสูงผืนเดียวกัน จากทะเลขึ้นไปถึงหิมะ จึงต่อกันเป็นธรรมชาติ
func _lay_zones() -> void:
	var rise := _noise(0, CONTINENT, 4, COAST_WARP, true)
	var damp := _noise(1, 88.0, 3, 24.0, true)
	var bumps := _noise(2, 20.0)
	# ทะเลล้อมโลก: ใกล้ขอบต่ำลงจนจม
	var tall := PackedInt32Array()
	tall.resize(_all)
	var counts := PackedInt32Array()
	counts.resize(1024)
	var half := Vector2(_wide, _high) / 2.0
	for y in _high:
		var down := pow(absf(y / half.y - 1.0), 3.0)
		for x in _wide:
			var i := y * _wide + x
			var value := rise[i] * 3 + bumps[i] / 4 + 60
			var across := absf(x / half.x - 1.0)
			# มุมโลกมน แผ่นดินจึงไม่เป็นสี่เหลี่ยม
			var edge := half.x * (1.0 - pow(across * across * across + down, 1.0 / 3.0))
			if edge < RIM.y:
				var near := 1.0 - maxf(edge, 0.0) / RIM.y
				value = maxi(value - int(near * near * RIM_DROP), 0) if edge > RIM.x else 0
			tall[i] = value
			counts[value] += 1
	var sea := _share(counts, 0, int(_all * SEA))
	var land := _all - int(_all * SEA)
	var low := _share(counts, sea, int(land * LOW_SHARE))
	var middle := _share(counts, sea, int(land * FOREST_SHARE))
	var high := _share(counts, sea, int(land * PLATEAU_SHARE))
	var shift := (high - sea) * DAMP_SHIFT / 128.0
	var wet := int(WET * 255.0)
	var wooded := int(WOODED * 255.0)
	var hill := _byte(0.40)
	var dip := _byte(-0.34)
	for i in _all:
		var value := tall[i]
		if value < sea:
			_zones[i] = Biomes.Kind.LAKE
			continue
		var damp_here := damp[i]
		# เส้นของสีกับแนวผาไม่ทับกันพอดี
		var shade := value + int((damp_here - 128) * shift)
		var bump := bumps[i]
		if value < low:
			_levels[i] = 64 * int(bump > hill and value > sea + 30)
		elif value < middle:
			_levels[i] = 64 * (1 + int(bump > hill + 6) - int(bump < dip))
		else:
			_levels[i] = 64 * (2 + int(bump > hill and value < high))
		if shade >= high:
			_zones[i] = Biomes.Kind.SNOW
		elif shade >= middle:
			_zones[i] = Biomes.Kind.PLATEAU
		elif shade >= low:
			_zones[i] = Biomes.Kind.FOREST if damp_here > 84 else Biomes.Kind.PLAIN
		elif damp_here > wet and value < (sea + low * 2) / 3:
			_zones[i] = Biomes.Kind.WETLAND
		elif damp_here > wooded and bump > 118:
			_zones[i] = Biomes.Kind.FOREST
		else:
			_zones[i] = Biomes.Kind.PLAIN


## ค่าที่มีช่องต่ำกว่าอยู่ count ช่อง นับจากค่า from
static func _share(counts: PackedInt32Array, from: int, count: int) -> int:
	var sum := 0
	for value in range(from, counts.size()):
		sum += counts[value]
		if sum >= count:
			return value
	return counts.size() - 1


## ย่อแล้วขยายภาพของระดับให้ขอบเนินมน
func _smooth_levels() -> void:
	var image := Image.create_from_data(_wide, _high, false, Image.FORMAT_L8, _levels)
	image.resize(_wide / 3, _high / 3, Image.INTERPOLATE_TRILINEAR)
	image.resize(_wide, _high, Image.INTERPOLATE_CUBIC)
	image.convert(Image.FORMAT_L8)
	_levels = image.get_data()
	for i in _all:
		_levels[i] = mini((_levels[i] + 32) / 64, 3) if _zones[i] != Biomes.Kind.LAKE else 0


## ที่สูงสองชั้นไม่อยู่ชิดที่ต่ำ มีชั้นกลางคั่นให้เดินขึ้นได้
func _keep_terraces() -> void:
	for level: int in [2, 3]:
		var far := PackedByteArray()
		far.resize(_all)
		for i in _all:
			far[i] = 0 if _levels[i] <= level - 2 else 99
		_walk_out(far)
		for i in _all:
			if _levels[i] >= level and far[i] < TERRACE * 2:
				_levels[i] = level - 1


## ระยะถึงช่องที่เป็นศูนย์ใกล้ที่สุด หน่วยครึ่งช่อง
func _walk_out(far: PackedByteArray) -> void:
	for i in range(_wide + 1, _all):
		var least := far[i]
		if least > 0:
			far[i] = mini(mini(least, mini(far[i - 1], far[i - _wide]) + 2), mini(far[i - _wide - 1], far[i - _wide + 1]) + 3)
	for i in range(_all - _wide - 2, -1, -1):
		var least := far[i]
		if least > 0:
			far[i] = mini(mini(least, mini(far[i + 1], far[i + _wide]) + 2), mini(far[i + _wide + 1], far[i + _wide - 1]) + 3)


## เนินแคบกว่าสามช่องหายไป: หดเข้าหนึ่งช่องแล้วขยายกลับ
func _drop_slivers() -> void:
	for level in range(1, 4):
		var core := PackedByteArray()
		core.resize(_all)
		for i in range(_wide + 1, _all - _wide - 1):
			core[i] = int(_levels[i] >= level and _levels[i - 1] >= level and _levels[i + 1] >= level and _levels[i - _wide] >= level and _levels[i + _wide] >= level
				and _levels[i - _wide - 1] >= level and _levels[i - _wide + 1] >= level and _levels[i + _wide - 1] >= level and _levels[i + _wide + 1] >= level)
		for i in range(_wide + 1, _all - _wide - 1):
			if _levels[i] >= level and core[i] == 0 and core[i - 1] + core[i + 1] + core[i - _wide] + core[i + _wide] + core[i - _wide - 1] + core[i - _wide + 1] + core[i + _wide - 1] + core[i + _wide + 1] == 0:
				_levels[i] = level - 1


## ช่องที่ in_part เป็น 1 และติดกัน แยกเป็นผืน ใช้แล้ว in_part เป็น 0 ทั้งหมด
func _parts(in_part: PackedByteArray) -> Array[PackedInt32Array]:
	# ขอบโลกเป็นทะเลเสมอ ไม่นับช่องริมสุดจึงไม่ต้องเช็คว่าหลุดโลก
	for x in _wide:
		in_part[x] = 0
		in_part[_all - 1 - x] = 0
	for y in _high:
		in_part[y * _wide] = 0
		in_part[y * _wide + _wide - 1] = 0
	var parts: Array[PackedInt32Array] = []
	var first := in_part.find(1)
	while first >= 0:
		var part := PackedInt32Array([first])
		in_part[first] = 0
		var head := 0
		while head < part.size():
			var at := part[head]
			head += 1
			if in_part[at + 1]:
				in_part[at + 1] = 0
				part.append(at + 1)
			if in_part[at - 1]:
				in_part[at - 1] = 0
				part.append(at - 1)
			if in_part[at + _wide]:
				in_part[at + _wide] = 0
				part.append(at + _wide)
			if in_part[at - _wide]:
				in_part[at - _wide] = 0
				part.append(at - _wide)
		parts.append(part)
		first = in_part.find(1, first)
	return parts


## แอ่งเล็กที่มีแต่หน้าผาดูเป็นรู
func _fill_pits() -> void:
	for level in 3:
		var low := PackedByteArray()
		low.resize(_all)
		for i in _all:
			low[i] = int(_levels[i] <= level)
		for pit in _parts(low):
			if pit.size() < SMALLEST_PIT:
				for i in pit:
					if _zones[i] != Biomes.Kind.LAKE:
						_levels[i] = level + 1


## ป่า หิน และบึงของแต่ละโซน ตามตารางเดียวกับ GreatLand
func _cover_land() -> void:
	var height := _noise(3, 20.0)
	var growth := _noise(4, 13.5)
	var pools := _noise(5, 11.8)
	var covers: Array[Vector3i] = []
	for zone: Biomes.Kind in [Biomes.Kind.WETLAND, Biomes.Kind.PLAIN, Biomes.Kind.FOREST, Biomes.Kind.PLATEAU, Biomes.Kind.SNOW, Biomes.Kind.LAKE]:
		var cover := GreatLand.COVER[zone]
		covers.append(Vector3i(_byte(cover.x), _byte(cover.y), _byte(cover.z)))
	for i in _all:
		var zone := _zones[i]
		if zone == Biomes.Kind.LAKE:
			_terrain[i] = WATER
			continue
		var cover := covers[zone]
		if (pools[i] if zone == Biomes.Kind.WETLAND else height[i]) < cover.x and _levels[i] == 0:
			_terrain[i] = WATER
		elif height[i] > cover.y:
			_terrain[i] = WorldMap.Terrain.ROCK
		elif growth[i] > cover.z:
			_terrain[i] = WorldMap.Terrain.FOREST


## แนวภูเขาบนผืนหิมะ ลูกใหญ่สลับเล็ก มีช่องเขาระหว่างกัน
func _raise_mountains() -> void:
	var ridge := _noise(6, 30.0, 2)
	var rough := _noise(7, 9.0, 2)
	# ชั้นสองล้วนรอบๆ สองช่อง ตีนเขาจึงมีที่ราบคั่นก่อนถึงผา
	var far := PackedByteArray()
	far.resize(_all)
	var places := PackedInt32Array()
	for i in _all:
		far[i] = 99 if _levels[i] == 2 else 0
		if _levels[i] == 2 and _zones[i] == Biomes.Kind.SNOW and ridge[i] > 104:
			places.append(i)
	_walk_out(far)
	var most := places.size() / SNOW_PER_PEAK
	var made := PackedVector2Array()
	for tries in most * 14:
		if made.size() >= most:
			break
		var at := Vector2(_spot(places[_rng.randi() % places.size()]))
		var is_near := false
		for other in made:
			is_near = is_near or other.distance_squared_to(at) < GreatLand.PEAKS_APART * GreatLand.PEAKS_APART
		if is_near:
			continue
		made.append(at)
		var size := _rng.randf_range(GreatLand.PEAK_SIZES.x, GreatLand.PEAK_SIZES.y)
		var lean := _rng.randf() * TAU
		var much := lerpf(GreatLand.PEAK_RISE.x, GreatLand.PEAK_RISE.y, inverse_lerp(GreatLand.PEAK_SIZES.x, GreatLand.PEAK_SIZES.y, size)) * _rng.randf_range(0.85, 1.1)
		var sides := PackedVector3Array()
		for k in Land.SHOULDERS.size():
			var side := at + Vector2.from_angle(lean + k * 2.3) * Land.SHOULDERS[k].x * size / Land.MOUNTAIN
			sides.append(Vector3(side.x, side.y, Land.SHOULDERS[k].y * size / Land.MOUNTAIN))
		var reach := ceili(size) + 3
		for y in range(maxi(int(at.y) - reach, 1), mini(int(at.y) + reach, _high - 2) + 1):
			for x in range(maxi(int(at.x) - reach, 1), mini(int(at.x) + reach, _wide - 2) + 1):
				var i := y * _wide + x
				if far[i] < 6:
					continue
				var off := Vector2(x, y).distance_to(at) + (rough[i] - 128) / 32.0
				if off >= size:
					continue
				var rise := pow(1.0 - maxf(off, 0.0) / size, 1.5)
				for k in sides.size():
					rise = maxf(rise, pow(maxf(0.0, 1.0 - Vector2(x, y).distance_to(Vector2(sides[k].x, sides[k].y)) / sides[k].z), 1.3) * Land.SHOULDERS[k].z)
				_peaks[i] = maxf(_peaks[i], 2.8 + Land.SUMMIT * rise * much)


## ที่ราบแคบๆ ที่ภูเขาล้อมจนเดินไปไม่ถึงกลายเป็นไหล่เขา
func _close_pockets() -> void:
	var open := PackedByteArray()
	open.resize(_all)
	for i in _all:
		open[i] = int(_peaks[i] == 0.0)
	for part in _parts(open):
		if part.size() < 400:
			for i in part:
				_peaks[i] = _levels[i] + 0.8


## ช่องที่ติดช่องสูงกว่า (1) หรือต่ำกว่า (2)
func _mark_steps() -> void:
	_steps.fill(0)
	for i in range(_wide + 1, _all - _wide - 1):
		var here := _levels[i]
		for k: int in [1, _wide, _wide + 1, _wide - 1]:
			var there := _levels[i + k]
			if there != here:
				_steps[i] |= 1 if there > here else 2
				_steps[i + k] |= 2 if there > here else 1


## ที่ที่ต่างกันเกินหนึ่งชั้นหลังปรับเนิน ช่องล่างสูงขึ้นมาเหลือชั้นเดียว
func _ease_drops() -> void:
	var queue := PackedInt32Array()
	for i in range(_wide + 1, _all - _wide - 1):
		for near in _around:
			if _levels[i + near] < _levels[i] - 1:
				queue.append(i)
				break
	while not queue.is_empty():
		var i := queue[-1]
		queue.resize(queue.size() - 1)
		for near in _around:
			if _levels[i + near] < _levels[i] - 1:
				_levels[i + near] = _levels[i] - 1
				queue.append(i + near)


## ช่องล่างที่ติดช่องที่สูงกว่าเป็นหน้าผา เนินเล็กเกินไปหรือขึ้นไม่ได้ถูกปรับให้ราบ
func _make_cliffs() -> void:
	for tries in 6:
		var is_done := true
		_mark_steps()
		for level in range(3, 0, -1):
			for part in _flats(level):
				if part.size() < SMALLEST_PART or _ramps_of(part, level, true).is_empty():
					is_done = false
					for i in part:
						_levels[i] = level - 1
						_peaks[i] = 0.0
		_ease_drops()
		if is_done:
			break
	_mark_steps()
	for i in _all:
		if _peaks[i] > 0.0:
			_terrain[i] = PEAK
		elif _steps[i] & 1:
			_terrain[i] = CLIFF
		elif _levels[i] > 0 and _terrain[i] == WATER:
			_terrain[i] = GRASS
	_fill_clefts()


## ผาที่ข้างบนเป็นภูเขาล้วนไม่ใช่ผา เป็นซอกแคบของภูเขา ถมเป็นภูเขา
func _fill_clefts() -> void:
	for tries in 12:
		var is_done := true
		for i in range(_wide + 1, _all - _wide - 1):
			if _terrain[i] != CLIFF:
				continue
			var is_cleft := true
			for near in _around:
				if _levels[i + near] > _levels[i] and _terrain[i + near] != PEAK:
					is_cleft = false
					break
			if is_cleft:
				_terrain[i] = PEAK
				_peaks[i] = _levels[i] + 0.8
				is_done = false
		if is_done:
			return


## ที่ราบระดับนี้ที่เดินต่อกันได้ แยกเป็นผืน
func _flats(level: int) -> Array[PackedInt32Array]:
	var flat := PackedByteArray()
	flat.resize(_all)
	for i in _all:
		flat[i] = int(_levels[i] == level and _steps[i] & 1 == 0 and _peaks[i] == 0.0)
	return _parts(flat)


func _is_flat(i: int, level: int) -> bool:
	return _levels[i] == level and _steps[i] & 1 == 0 and _peaks[i] == 0.0 and _terrain[i] != WATER


## ที่ที่ทำทางลาดกว้างสองช่องยาวสองช่องขึ้นผืนนี้ได้ แต่ละที่คือ [ช่องบน, ช่องบนข้างๆ, ทิศขึ้น] one คือเอาที่แรกที่เจอพอ
func _ramps_of(part: PackedInt32Array, level: int, one := false) -> Array[PackedInt32Array]:
	var found: Array[PackedInt32Array] = []
	for top in part:
		if _steps[top] & 2 == 0:
			continue
		for up: int in [1, -1, _wide, -_wide]:
			if _levels[top - up] != level - 1:
				continue
			var side := 1 if absi(up) == _wide else _wide
			var is_fit := true
			for lane: int in [0, side]:
				var edge := top - up + lane
				is_fit = is_fit and _is_flat(top + lane, level) and _levels[edge] == level - 1 and _steps[edge] & 1 == 1 and _terrain[edge] != WATER and _peaks[edge] == 0.0 \
					and _is_flat(edge - up, level - 1) and _is_flat(edge - up * 2, level - 1)
			if is_fit:
				found.append(PackedInt32Array([top - up, top - up + side, up]))
				if one:
					return found
	return found


func _make_ramps() -> void:
	for level in range(1, 4):
		for part in _flats(level):
			var places := _ramps_of(part, level)
			var most := 3 + part.size() / RAMP_SHARE
			var made := PackedVector2Array()
			# เริ่มจากที่สุ่ม ทางลาดจึงกระจายรอบเนิน
			var from := _rng.randi() % maxi(places.size(), 1)
			for k in places.size():
				if made.size() >= most:
					break
				var place := places[(from + k * 7) % places.size()]
				var at := Vector2(_spot(place[0]))
				var is_near := false
				for other in made:
					is_near = is_near or other.distance_squared_to(at) < Land.SECOND_RAMP * Land.SECOND_RAMP
				if is_near:
					continue
				made.append(at)
				for i: int in [place[0], place[1], place[0] - place[2], place[1] - place[2]]:
					_terrain[i] = SLOPE


## แอ่งน้ำเล็กจิ๋วดูเป็นหลุม ไม่ใช่สระ
func _dry_puddles() -> void:
	var wet := PackedByteArray()
	wet.resize(_all)
	for i in _all:
		wet[i] = int(_terrain[i] == WATER)
	for pond in _parts(wet):
		if pond.size() < SMALLEST_POND:
			for i in pond:
				_terrain[i] = GRASS


# ===== แม่น้ำ

## คิดย้อนจากทะเลขึ้นไปครั้งเดียว ทุกช่องจึงรู้ว่าน้ำไหลไปช่องไหนต่อ สายที่มาเจอกันรวมเป็นสายเดียว
func _flow_down() -> PackedInt32Array:
	var wander := _noise(8, 8.3, 2)
	var next := PackedInt32Array()
	next.resize(_all)
	next.fill(-1)
	var cost := PackedInt32Array()
	cost.resize(_all)
	cost.fill(1 << 30)
	var rings: Array[PackedInt32Array] = []
	rings.resize(MOST_PRICE)
	for i in range(_wide * 2, _all - _wide * 2):
		if _zones[i] == Biomes.Kind.LAKE and _terrain[i] == WATER and (_terrain[i + 1] != WATER or _terrain[i - 1] != WATER or _terrain[i + _wide] != WATER or _terrain[i - _wide] != WATER):
			cost[i] = 0
			rings[0].append(i)
	var left := rings[0].size()
	var now := 0
	while left > 0:
		var ring := rings[now % MOST_PRICE]
		rings[now % MOST_PRICE] = PackedInt32Array()
		for to in ring:
			left -= 1
			if cost[to] != now:
				continue
			for step: int in [1, -1, _wide, -_wide]:
				var from := to - step
				if cost[from] <= now or not _can_flow(from, to, step):
					continue
				var price := 3 if _terrain[from] == WATER else mini(4 + absi(wander[from] - 128) * MEANDER / 64 + (BRINK if _steps[from] & 2 else 0), MOST_PRICE - 1)
				if now + price < cost[from]:
					cost[from] = now + price
					next[from] = to
					rings[(now + price) % MOST_PRICE].append(from)
					left += 1
		now += 1
	return next


## ไหลบนที่ราบระดับเดียวกัน หรือตกหน้าผาตรงๆ ลงไปหนึ่งชั้น ไม่ขวางหัวหรือตีนทางลาด
func _can_flow(from: int, to: int, step: int) -> bool:
	var here := _terrain[from]
	if here == PEAK or here == SLOPE or _zones[from] == Biomes.Kind.LAKE and here == WATER:
		return false
	var there := _terrain[to]
	var low := _levels[to]
	if low > _levels[from]:
		return false
	for k in _around:
		if _terrain[from + k] == SLOPE:
			return false
	if here == CLIFF:
		return there != CLIFF and low == _levels[from]
	if there == CLIFF:
		var side := _wide if absi(step) == 1 else 1
		return low == _levels[from] - 1 and _levels[to + step] == low and _terrain[to + step] != CLIFF and _levels[from + side] == _levels[from] and _levels[from - side] == _levels[from] \
			and _terrain[to + side] == CLIFF and _terrain[to - side] == CLIFF
	return low == _levels[from]


## ต้นน้ำตกจากภูเขาลงแอ่งที่ตีนเขา แล้วไหลตามทางลงจนถึงทะเล
func _make_rivers() -> void:
	var next := _flow_down()
	var springs: Array[PackedInt32Array] = []
	for i in range(_wide * 4, _all - _wide * 4):
		if _peaks[i] == 0.0:
			continue
		for step: int in [1, -1, _wide, -_wide]:
			var pool := i + step
			var side := _wide if absi(step) == 1 else 1
			if next[pool] >= 0 and _terrain[pool] <= WorldMap.Terrain.ROCK and _peaks[i - step] > 0.0 and _peaks[i - step * 2] > 0.0 and _peaks[i + side] > 0.0 and _peaks[i - side] > 0.0 \
					and _peaks[i - step + side] > 0.0 and _peaks[i - step - side] > 0.0 and _peaks[i - step * 2 + side] > 0.0 and _peaks[i - step * 2 - side] > 0.0 \
					and _is_wettable(pool + side) and _is_wettable(pool - side):
				springs.append(PackedInt32Array([pool, -step]))
	var made := PackedVector2Array()
	var most := ceili(RIVERS * _all / 10000.0)
	for tries in most * 12:
		if made.size() >= most or springs.is_empty():
			break
		var spring := springs[_rng.randi() % springs.size()]
		var start := spring[0]
		var at := Vector2(_spot(start))
		var is_near := false
		for other in made:
			is_near = is_near or other.distance_squared_to(at) < SPRINGS_APART * SPRINGS_APART
		if is_near or _terrain[start] == WATER:
			continue
		var way := PackedInt32Array([start])
		while next[way[-1]] >= 0 and way.size() < _wide * 4:
			way.append(next[way[-1]])
		if way.size() < SHORTEST_RIVER:
			continue
		made.append(at)
		_dig(way, spring[1])


func _dig(way: PackedInt32Array, inward: int) -> void:
	var start := way[0]
	var top := _levels[start] + Land.SPRING
	for k: int in [1, 2]:
		var spout := start + inward * k
		_terrain[spout] = WATER
		_peaks[spout] = top
		for near in _around:
			if _peaks[spout + near] > 0.0:
				_peaks[spout + near] = maxf(_peaks[spout + near], top + int(k == 2))
	# ท่อนที่ยังไม่ใช่แม่น้ำ ถึงตรงที่ไปรวมกับสายอื่น
	var line := PackedVector2Array()
	var fresh := way.size()
	for k in way.size():
		line.append(Vector2(_spot(way[k])))
		if k > 0 and fresh == way.size() and _terrain[way[k]] == WATER:
			fresh = k
	line.resize(mini(fresh + 8, way.size()))
	_rivers.append(line)
	for near in _around:
		if _is_plain(start + near):
			_terrain[start + near] = WATER
	var low := 0
	while low < way.size() and _levels[way[low]] > 0:
		low += 1
	for k in way.size():
		if _terrain[way[k]] != WATER:
			_terrain[way[k]] = WATER
		if k <= low:
			continue
		# กว้างขึ้นเรื่อยๆ จนถึงปากน้ำ สายที่มีสายอื่นมารวมกว้างกว่า
		var reach := lerpf(RIVER.x, RIVER.y, minf((k - low) / RIVER_GROWS, 1.0)) + sin(k * 0.19 + start) * 0.35
		for y in range(-3, 4):
			for x in range(-3, 4):
				if x * x + y * y <= reach * reach and _is_plain(way[k] + y * _wide + x):
					_terrain[way[k] + y * _wide + x] = WATER


## ที่ราบที่ไม่ติดหน้าผาหรือทางลาด ขยายน้ำไปได้
func _is_plain(i: int) -> bool:
	if _terrain[i] > WorldMap.Terrain.ROCK or _steps[i] != 0:
		return false
	for near in _around:
		if _terrain[i + near] >= SLOPE:
			return false
	return true


## ข้างน้ำตกต้องเป็นน้ำหรือภูเขา ไม่ใช่ที่ต่ำแห้งใต้สายน้ำ
func _is_wettable(i: int) -> bool:
	return _terrain[i] == WATER or _peaks[i] > 0.0 or _is_plain(i)


func _spot(i: int) -> Vector2i:
	return Vector2i(i % _wide, i / _wide)


# ===== ที่ตั้งเมือง

## ที่ราบกว้างบนแผ่นดินผืนใหญ่ที่สุด ใกล้น้ำพอให้เห็น ไม่ไกลกลางโลก แล้วเปิดลานโล่งตรงนั้น
func _pick_heart(world: WorldMap) -> Vector2i:
	for i in _all:
		if _peaks[i] > 0.0:
			_levels[i] = clampi(roundi(_peaks[i]), 3, 14)
	world.take_land(_terrain, _levels, _zones)
	var land := PackedByteArray()
	land.resize(_all)
	var far := PackedByteArray()
	far.resize(_all)
	# ที่ว่างรอบช่อง จนถึงผา ทางลาด หรือที่สูง
	var room := PackedByteArray()
	room.resize(_all)
	for i in _all:
		land[i] = int(_terrain[i] != WATER)
		far[i] = 99 if land[i] else 0
		room[i] = 99 if _levels[i] == 0 and _terrain[i] < CLIFF else 0
	_walk_out(far)
	_walk_out(room)
	var biggest := PackedInt32Array()
	for part in _parts(land):
		if part.size() > biggest.size():
			biggest = part
	var middle := Vector2(_wide, _high) / 2.0
	var best := INF
	var found := _spot(biggest[biggest.size() / 2])
	for k in range(0, biggest.size(), 7):
		var i := biggest[k]
		if room[i] < ROOM * 2 or _zones[i] != Biomes.Kind.PLAIN:
			continue
		var away := far[i] / 2.0
		var miss := maxf(OFF_WATER.x - away, 0.0) * 6.0 + maxf(away - OFF_WATER.y, 0.0) + Vector2(_spot(i)).distance_to(middle) * 0.12 + hash([_seed, i]) % 100 * 0.05
		if miss < best:
			best = miss
			found = _spot(i)
	for y in range(-11, 12):
		for x in range(-11, 12):
			var cell := found + Vector2i(x, y)
			if Vector2(x, y).length() < CLEARING and world.is_plain(cell):
				world.set_terrain(cell, GRASS)
				world.set_zone(cell, Biomes.Kind.PLAIN)
	return found
