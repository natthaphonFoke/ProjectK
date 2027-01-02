class_name YardMarks
extends RefCounted
## รอยบนลานดินของแต่ละแปลง คิดจากของที่ตั้งอยู่ในโมเดลเอง ฝุ่นหินจึงกองรอบปั้นจั่นและกองหิน ขี้เลื่อยกองรอบม้าเลื่อย
## r ฝุ่นและเศษหิน g ขี้เลื่อยและเปลือกไม้ b ลึกเข้ามาจากขอบแปลงแค่ไหน (1 ตั้งแต่ครึ่งช่อง) a แนวล้อรถเข็น ค่าแบบเดียวกับ r ของ RoadPaint
## ภาพครอบเฉพาะกรอบที่มีแปลง ground.gdshader วาดรายละเอียดจากภาพนี้

const DOTS := 6
## ฝุ่นฟุ้งออกจากของแต่ละชิ้นไกลเท่าไร (หน่วยของฉาก)
const REACH := 1.15
## ค่าที่กลางแนวล้อ เท่ากับกลางทางดิน (GroundView.DIRT_WAY) รอยล้อจึงต่อกับถนน
const MIDDLE := 0.76
## ชิ้นในไฟล์ที่ทำให้เกิดฝุ่นหินและขี้เลื่อย และมากแค่ไหน
const DUSTY: Dictionary[String, float] = {"crane": 0.55, "boulders": 0.55, "pile": 0.75, "bench_block": 1.0, "bench_slab": 0.9, "stump": 0.8, "wagon": 0.35}
const CHIPPY: Dictionary[String, float] = {"sawhorse": 1.0, "stump": 1.0, "timber": 0.75, "boards": 0.7, "log_rack": 0.7, "firewood": 0.6}
const STONE_WORKS: Array[StringName] = [BuildingTypes.STONE_YARD, BuildingTypes.ORE_MINE]
## แนวที่รถเข็นเข้าออก จากปากทางเข้าถึงเกวียน เลี่ยงของในแปลง (หน่วยของฉาก นับจากกลางแปลง)
const TRACKS: Dictionary[String, Array] = {
	"stone_yard_wide": [Vector2(0.0, 4.6), Vector2(0.15, 3.0), Vector2(0.20, 1.4), Vector2(0.15, -0.2), Vector2(0.60, -1.4)],
	"stone_yard_2": [Vector2(0.0, 4.6), Vector2(0.15, 3.0), Vector2(0.25, 1.4), Vector2(0.45, 0.0), Vector2(1.2, -1.5)],
	"lumber_camp_wide": [Vector2(0.0, 4.6), Vector2(0.55, 3.0), Vector2(0.85, 1.4), Vector2(1.3, 0.2), Vector2(2.3, -0.5)],
}

var texture: ImageTexture
## มุมซ้ายบนและขนาดของภาพ หน่วยเป็นช่อง
var area := Rect2i(0, 0, 1, 1)
## รอยของแต่ละแปลง คีย์คือ [ไฟล์ กลางแปลง มุม สร้างเสร็จหรือยัง] แปลงที่ไม่เปลี่ยนไม่ต้องคิดใหม่
var _tiles: Dictionary[Array, Image] = {}


func _init() -> void:
	texture = ImageTexture.create_from_image(Image.create_empty(DOTS, DOTS, false, Image.FORMAT_RGBA8))


## คืนจริงเมื่อภาพเปลี่ยน
func refresh(town: Town) -> bool:
	var plots: Array[Building] = []
	var now: Dictionary[Array, Image] = {}
	for building: Building in town.buildings.values():
		if building.type in BuildingTypes.PLOTS:
			plots.append(building)
			var key := [HomesteadModel.file_of(building), building.middle(), building.yaw(), building.is_done()]
			now[key] = _tiles[key] if _tiles.has(key) else tile_of(building)
	if now.size() == _tiles.size() and now.keys().all(func(key: Array) -> bool: return _tiles.has(key)):
		return false
	_tiles = now
	area = Rect2i(0, 0, 1, 1)
	for i in plots.size():
		area = _box_of(plots[i]) if i == 0 else area.merge(_box_of(plots[i]))
	var size := area.size * DOTS
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var tiles := now.values()
	for i in plots.size():
		var tile: Image = tiles[i]
		image.blit_rect(tile, Rect2i(Vector2i.ZERO, tile.get_size()), (_box_of(plots[i]).position - area.position) * DOTS)
	texture = ImageTexture.create_from_image(image)
	return true


static func _box_of(plot: Building) -> Rect2i:
	var box := Rect2i(plot.cells()[0], Vector2i.ONE)
	for cell in plot.cells():
		box = box.merge(Rect2i(cell, Vector2i.ONE))
	return box


## รอยในกรอบของแปลงนี้แปลงเดียว
static func tile_of(plot: Building) -> Image:
	var file := HomesteadModel.file_of(plot)
	var is_stone := plot.type in STONE_WORKS
	var is_wood := plot.type == BuildingTypes.LUMBER_CAMP
	# [กรอบในแปลง, ความแรง]
	var sources: Array[Array] = []
	if plot.is_done() and (is_stone or is_wood):
		var names := DUSTY if is_stone else CHIPPY
		for part: HomesteadModel.Part in HomesteadModel.parts_of(file):
			for start in names:
				if part.mesh and part.name.begins_with(start):
					var box := Transform3D(Basis.from_scale(part.scale), part.at) * part.mesh.get_aabb()
					sources.append([Rect2(box.position.x, box.position.z, box.size.x, box.size.z), names[start]])
	var track := PackedVector2Array(TRACKS.get(file, []) if plot.is_done() else [])
	var half := Vector2(plot.footprint().size) * Grid3D.CELL / 2.0
	var box := _box_of(plot)
	var image := Image.create_empty(box.size.x * DOTS, box.size.y * DOTS, false, Image.FORMAT_RGBA8)
	for y in image.get_height():
		for x in image.get_width():
			var spot := Vector2(x + 0.5, y + 0.5) / DOTS + Vector2(box.position) - Vector2.ONE * 0.5
			# จุดเดียวกันในพิกัดของโมเดล
			var at := ((spot - plot.middle()) * Grid3D.CELL).rotated(plot.yaw())
			var inside := minf(half.x - absf(at.x), half.y - absf(at.y)) / Grid3D.CELL
			var dust := 0.0
			for source in sources:
				var rect: Rect2 = source[0]
				var off := (at - at.clamp(rect.position, rect.end)).length()
				var near: float = clampf(1.0 - off / REACH, 0.0, 1.0) * float(source[1])
				dust = 1.0 - (1.0 - dust) * (1.0 - near)
			dust *= clampf(inside * 4.0, 0.0, 1.0)
			var wheel := 0.0
			for i in track.size() - 1:
				var far := at.distance_to(Geometry2D.get_closest_point_to_segment(at, track[i], track[i + 1])) / Grid3D.CELL
				wheel = maxf(wheel, MIDDLE - far)
			image.set_pixel(x, y, Color(dust if is_stone else 0.0, dust if is_wood else 0.0, clampf(inside * 2.0, 0.0, 1.0), wheel))
	return image
