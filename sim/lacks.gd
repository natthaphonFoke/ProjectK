class_name Lacks
extends RefCounted
## สิ่งที่บ้านและอาคารแต่ละหลังขาดอยู่ตอนนี้ หลังละเรื่องเดียวคือเรื่องที่ด่วนที่สุด
## ฝั่งแสดงผลขึ้นเป็นไอคอนเหนือหลังคา เพิ่มเรื่องใหม่ได้ที่นี่ที่เดียว

enum Kind { UNFINISHED, NO_ROAD, HUNGRY, COLD, NO_TREAT, FEW_TREES, FEW_ROCKS, NOISY, NO_WATER, SMOKY, FOUL_WATER }

## เริ่มเตือนว่าไม้จะไม่พอก่อไฟตั้งแต่ชั่วโมงนี้ ก่อนหน้านั้นยังหาทัน
const WARN_HOUR := 13.0
## ป่าหรือหินรอบอาคารเหลือไม่ถึงส่วนนี้ถือว่าน้อย
const POOR := 0.5
## เสียงรบกวนตั้งแต่ระดับนี้ถือว่ามาก
const LOUD := 0.5


## แต่ละหลังที่ขาดอะไรคือ {kind: Kind, goods: ของที่ขาด หรือ -1}
static func survey(sim: Simulation) -> Dictionary[int, Dictionary]:
	var town := sim.town
	var found: Dictionary[int, Dictionary] = {}
	var hungry: Dictionary[int, bool] = {}
	var lived_in: Dictionary[int, bool] = {}
	for villager in sim.villagers:
		lived_in[villager.home] = true
		if villager.hunger >= 1.0:
			hungry[villager.home] = true
	var cold := _cold_homes(sim)
	# ย่านที่เพิ่งระบายไว้มีหลายหลังที่ยังไม่ติดถนน บอกหลังเดียวพอ
	var has_told := false
	var dry: Array[Building] = []
	var foul: Array[Building] = []
	for id in town.buildings:
		var building := town.buildings[id]
		if not building.is_done():
			found[id] = _lack(Kind.UNFINISHED)
		elif not building.on_road:
			if not building.in_quarter or not has_told:
				found[id] = _lack(Kind.NO_ROAD)
			has_told = has_told or building.in_quarter
		elif building.type == BuildingTypes.COTTAGE:
			if hungry.has(id):
				found[id] = _lack(Kind.HUNGRY)
			elif cold.has(id):
				found[id] = _lack(Kind.COLD, Goods.Kind.WOOD)
			elif sim.water.is_short(id):
				# บ่อเดียวแก้ได้ทั้งละแวก
				if dry.all(func(other: Building) -> bool: return other.middle().distance_to(building.middle()) > Water.TELL_APART):
					dry.append(building)
					found[id] = _lack(Kind.NO_WATER)
			elif building.tier > 0 and lived_in.has(id) and not town.stock.missing(Taxes.uses_of(building)).is_empty():
				found[id] = _lack(Kind.NO_TREAT, town.stock.missing(Taxes.uses_of(building)).keys()[0])
			elif lived_in.has(id) and sim.surroundings.level_of(id) >= LOUD:
				found[id] = _lack(Kind.NOISY)
			elif lived_in.has(id) and sim.pollution.level_of(id, Pollution.Kind.WATER) > 0.0:
				if foul.all(func(other: Building) -> bool: return other.middle().distance_to(building.middle()) > Water.TELL_APART):
					foul.append(building)
					found[id] = _lack(Kind.FOUL_WATER)
			elif lived_in.has(id) and sim.pollution.level_of(id, Pollution.Kind.SMOKE) >= LOUD:
				found[id] = _lack(Kind.SMOKY)
		elif building.efficiency < POOR and BuildingTypes.PRODUCES.has(building.type):
			found[id] = _lack(Kind.FEW_ROCKS if building.type == BuildingTypes.MINE else Kind.FEW_TREES)
	return found


## บ้านที่คืนนี้จะไม่ได้ไม้ก่อไฟ แจกตามลำดับเดียวกับ Hearth.light_all
static func _cold_homes(sim: Simulation) -> Dictionary[int, bool]:
	var cold: Dictionary[int, bool] = {}
	var hour := sim.hour()
	if hour < WARN_HOUR or hour >= Hearth.LIGHT_HOUR:
		return cold
	var left := sim.town.stock.amount(Goods.Kind.WOOD)
	var needs := sim.hearth.logs_by_home()
	for home in needs:
		if left >= needs[home]:
			left -= needs[home]
		else:
			cold[home] = true
	return cold


static func _lack(kind: Kind, goods := -1) -> Dictionary:
	return {"kind": kind, "goods": goods}
