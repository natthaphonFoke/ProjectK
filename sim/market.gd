class_name Market
extends RefCounted
## ระบบตลาดดีมานด์-ซัพพลาย (Supply & Demand) ใช้กับทั้งสินค้า ค่าจ้างอาชีพ และค่าตอบแทนภารกิจ
## อ้างอิงหลักเศรษฐศาสตร์จุลภาคจริง:
## 1. Price Elasticity (ความยืดหยุ่นของราคา): ของจำเป็น (อาหาร/ไม้) ราคาพุ่งแรงเมื่อขาด ของฟุ่มเฟือยปรับนุ่มกว่า
## 2. 4-Quadrant Supply × Demand Pricing:
##    - ของน้อย + ความต้องการมาก -> ราคาแพงมาก (SCARCE_HOT)
##    - ของมาก + ความต้องการมาก -> ราคาสูง/แข็งแรง (BOOM_DEMAND)
##    - ของน้อย + ความต้องการน้อย -> ราคาถูก (LOW_INTEREST)
##    - ของมาก + ความต้องการน้อย -> ราคาตกหนัก/ล้นตลาด (GLUT)
## 3. Sell-Flood Pressure (แรงกดดันจากการแห่ขาย): คนเอาของชนิดเดียวกันมาขายติดๆ กัน ราคากลางจะค่อยๆ ตกและฟื้นเมื่อถูกใช้
## 4. Overflow Discount: คลังเต็มจนล้นยังรับซื้อได้จนถึงเพดานล้น แต่กดราคารับซื้อลงชัด
## 5. Cobweb Labor Market: อาชีพที่เปิดรับเยอะ+ของขาดแต่คนทำน้อย ค่าจ้างพุ่งดึงคนมาสมัคร; คนล้นอาชีพ ค่าจ้างลดลง

signal changed
signal sold_by_villager(villager: Villager, kind: Goods.Kind, amount: int, coins: int)

enum Quadrant { BALANCED, SCARCE_HOT, BOOM_DEMAND, LOW_INTEREST, GLUT }

const QUADRANT_NAMES: Dictionary[int, String] = {
	Quadrant.BALANCED: "สมดุล",
	Quadrant.SCARCE_HOT: "ของน้อย ต้องการสูง (แพงมาก)",
	Quadrant.BOOM_DEMAND: "ของมาก ต้องการสูง (ราคาดี)",
	Quadrant.LOW_INTEREST: "ของน้อย ต้องการต่ำ (ราคาถูก)",
	Quadrant.GLUT: "ของล้นตลาด (ราคาตก)",
}

## ความยืดหยุ่นราคา: ค่าสูง = ราคาแกว่งแรงเมื่อขาด (ของจำเป็นในชีวิตประจำวัน)
const ELASTICITY: Dictionary[int, float] = {
	Goods.Kind.WOOD: 1.20,
	Goods.Kind.STONE: 1.05,
	Goods.Kind.CROPS: 1.35,
	Goods.Kind.MEAT: 1.25,
	Goods.Kind.BREAD: 1.30,
	Goods.Kind.WOOL: 0.90,
	Goods.Kind.CLOTH: 1.00,
	Goods.Kind.ALE: 0.95,
	Goods.Kind.ORE: 1.00,
	Goods.Kind.TOOLS: 1.15,
	Goods.Kind.FISH: 1.20,
	Goods.Kind.FRUIT: 1.05,
	Goods.Kind.PELT: 0.80,
}

## เมืองรับซื้อเป็นสัดส่วนเท่านี้ของราคากลาง รายได้ของคนงานจึงใกล้เคียงค่าจ้างเดิม และเมืองมีกำไรเมื่อขายต่อ
## สูงกว่านี้เงินเมืองหมดก่อนจ่ายค่าจ้างตอนเย็น (วัดด้วยผู้เล่นจำลอง 9 วัน)
const BUY_SHARE := 0.18
const MIN_BUY := 0.05
const MIN_MULT := 0.35
const MAX_MULT := 2.60
## ส่วนลดราคารับซื้อเมื่อของเริ่มล้นคลัง (ยังรับจนถึงเพดานล้น แต่จ่ายถูกลง)
const OVERFLOW_BUY_PENALTY := 0.60
## แรงกดดันจากการแห่ขายของชนิดเดียวกันติดๆ กัน (ค่อยๆ คลายลงตามเวลา)
const FLOOD_PER_UNIT := 0.032
const FLOOD_DECAY_PER_SEC := 0.008
const MAX_FLOOD := 1.40
## แรงดึงจากการใช้ของ/ขายออกจริง
const OUTFLOW_PER_UNIT := 0.025
const OUTFLOW_DECAY_PER_SEC := 0.009
const MAX_OUTFLOW := 1.20
## ช่วงตัวคูณค่าจ้างตามดีมานด์-ซัพพลายแรงงาน
const MIN_JOB_MULT := 0.65
const MAX_JOB_MULT := 1.85
## ช่วงตัวคูณค่าจ้างภารกิจ/สำรวจ
const MIN_QUEST_MULT := 0.60
const MAX_QUEST_MULT := 2.10
const UPDATE_TICKS := 10

## ปิดใน Simulation.new() เพื่อไม่กระทบเทสต์เดิม เปิดอัตโนมัติใน Main ตอนเล่นจริง
## เมื่อเปิด ชาวบ้านที่ขนของมาส่งคลังจะขายรับเหรียญตามราคาตลาด ณ ตอนนั้นทันที
var spot_pay_enabled := false
## ยอดซื้อของจากชาวบ้านวันนี้ (รีเซ็ตทุกวันเพื่อสรุปบัญชี)
var daily_purchases := 0
var daily_units_bought := 0

var _sim: Simulation
var _flood: Dictionary[int, float] = {}
var _outflow: Dictionary[int, float] = {}
var _recent_sales: Array[Dictionary] = []
## เศษเหรียญที่ปัดค้างไว้ของแต่ละคน
var _change: Dictionary[int, float] = {}


func _init(sim: Simulation) -> void:
	_sim = sim
	for kind: int in Goods.Kind.values():
		_flood[kind] = 0.0
		_outflow[kind] = 0.0


func tick(now: int, delta: float) -> void:
	var dt := delta * float(UPDATE_TICKS)
	if now % UPDATE_TICKS != 0:
		return
	var moved := false
	for kind: int in Goods.Kind.values():
		var f: float = _flood[kind]
		if f > 0.0001:
			_flood[kind] = maxf(0.0, f - FLOOD_DECAY_PER_SEC * dt)
			moved = true
		var o: float = _outflow[kind]
		if o > 0.0001:
			_outflow[kind] = maxf(0.0, o - OUTFLOW_DECAY_PER_SEC * dt)
			moved = true
	if moved:
		changed.emit()


## ราคากลางอ้างอิงต่อ 1 หน่วย (อิง Trade.PRICES / Trade.LOT)
static func base_unit_price(kind: Goods.Kind) -> float:
	return float(Trade.PRICES[kind]) / float(Trade.LOT)


## ดัชนีซัพพลาย (Supply Index): 0.05 (ขาดแคลนมาก) -> 1.0 (ปกติ) -> 2.5+ (ล้นคลัง/คนแห่ขาย)
func supply_of(kind: Goods.Kind) -> float:
	var stock := _sim.town.stock
	var cap := float(maxi(stock.capacity, 1))
	var fill := float(stock.amount(kind)) / cap
	var overflow := stock.overflow_ratio(kind)
	var flood: float = _flood.get(kind, 0.0)
	return clampf(0.08 + fill * 1.15 + overflow * 0.85 + flood * 0.75, 0.05, 3.0)


## ดัชนีดีมานด์ (Demand Index): คำนวณจากความต้องการจริงของเมือง ณ ตอนนี้
## - ประชากร + อาหารคงคลัง + ฤดูหนาว (ฟืน/อาหาร)
## - สิ่งก่อสร้าง/อัปเกรดที่กำลังรอวัสดุ
## - โรงงานแปรรูปที่ต้องใช้วัตถุดิบต้นน้ำ (เช่น โรงอบต้องการพืชผล โรงทอต้องการขนแกะ โรงตีเหล็กต้องการแร่)
## - คำขอส่งออกของเมืองเพื่อนบ้าน (Requests)
## - อัตราการใช้ของจริงช่วงที่ผ่านมา (_outflow)
func demand_of(kind: Goods.Kind) -> float:
	var pop := float(maxi(_sim.residents().size(), 1))
	var stock := _sim.town.stock
	var d := 0.20
	# 1. ความต้องการอาหารตามประชากร + ฤดูหนาว
	if kind in Goods.FOODS:
		var meals_left := float(stock.food()) / maxf(pop * float(Needs.MEAL), 1.0)
		d += 0.55 + clampf((3.0 - meals_left) * 0.35, 0.0, 1.15)
		if _sim.season() == Seasons.Kind.WINTER:
			d += 0.30
		if kind == Goods.Kind.BREAD:
			d += 0.15
	# 2. ไม้สำหรับฟืนฤดูหนาว + งานก่อสร้าง
	if kind == Goods.Kind.WOOD:
		d += 0.45 + (0.45 if _sim.season() == Seasons.Kind.WINTER else 0.0)
	if kind == Goods.Kind.STONE:
		d += 0.35
	# 3. วัสดุสำหรับอาคารที่กำลังก่อสร้างอยู่จริง
	for b: Building in _sim.town.buildings.values():
		if not b.is_done():
			var cost := BuildingLevels.raise_cost(b.type, b.level, b.level + 1) if b.is_rising else BuildingLevels.cost(b.type, b.level)
			if cost.has(kind):
				d += 0.42
	# 4. โรงงานแปรรูปที่ต้องการวัตถุดิบต้นน้ำ
	for b: Building in _sim.town.buildings.values():
		if b.is_open() and b.connected and Crafts.RECIPES.has(b.type):
			var recipe: Dictionary = Crafts.RECIPES[b.type]
			if int(recipe.uses) == int(kind):
				d += 0.50
	# 5. สินค้าปลายน้ำสำหรับบ้านงาม/โรงเตี๊ยม/ยุคเมือง
	if kind == Goods.Kind.ALE and _sim.town.count_of(BuildingTypes.TAVERN) > 0:
		d += 0.35 + minf(pop * 0.02, 0.45)
	if kind == Goods.Kind.CLOTH and (_sim.town.count_of(BuildingTypes.TAVERN) > 0 or _sim.town.era >= 1):
		d += 0.35 + minf(pop * 0.018, 0.40)
	if kind == Goods.Kind.TOOLS and (_sim.town.era >= 1 or _sim.town.count_of(BuildingTypes.SMITHY) > 0):
		d += 0.45
	# 6. คำขอจากเมืองเพื่อนบ้านที่เปิดค้างอยู่
	for req: Dictionary in _sim.requests.open:
		if int(req.kind) == int(kind):
			d += 0.70
	# 7. เป้าคลังที่ผู้เล่นตั้งขอไว้ + แรงซื้อ/ใช้จริงล่าสุด
	if stock.wants(kind) and stock.amount(kind) < stock.low_target(kind):
		d += 0.25
	d += float(_outflow.get(kind, 0.0)) * 0.55
	return clampf(d, 0.15, 2.8)


## คำนวณตัวคูณราคาตลาดจาก (Demand, Supply) ตามกฎ 4 จตุภาค:
## 1) ของน้อย + ต้องการมาก -> แพงมาก (~1.7x - 2.6x)
## 2) ของมาก + ต้องการมาก -> แพง/ราคาแข็งแรง (~1.15x - 1.65x)
## 3) ของน้อย + ต้องการน้อย -> ถูก (~0.45x - 0.75x)
## 4) ของมาก + ต้องการน้อย -> ถูกมาก/ล้นตลาด (~0.35x - 0.55x)
static func multiplier_from(demand: float, supply: float, elasticity := 1.0) -> float:
	var d := clampf(demand, 0.15, 2.8)
	var s := clampf(supply, 0.05, 3.0)
	# แรงดึงจากความต้องการ (ดีมานด์ต่ำกดราคาลงแม้วัตถุดิบจะน้อย!)
	var demand_pull := 0.32 + 0.68 * d
	# แรงจากความหายาก/ความล้น (ลดอิทธิพลความหายากลงเมื่อดีมานด์ต่ำ เพื่อไม่ให้ของไร้คนใช้แพงขึ้นเอง)
	var raw_scarcity := 1.05 / (0.38 + 0.67 * s)
	var demand_gate := clampf((d - 0.15) / 0.85, 0.20, 1.0)
	var scarcity := lerpf(1.0, raw_scarcity, demand_gate)
	# แรงหนุนตลาดบูม: แม้ของเยอะแต่ความต้องการสูงมาก ราคายังแพงได้
	var boom_lift := maxf(0.0, d - 1.05) * 0.36
	var raw := demand_pull * scarcity + boom_lift
	# ปรับด้วยความยืดหยุ่นของสินค้าแต่ละชนิด
	var shaped := 1.0 + (raw - 1.0) * clampf(elasticity, 0.7, 1.4)
	return clampf(shaped, MIN_MULT, MAX_MULT)


## ตัวคูณราคากลางปัจจุบันของสินค้าชนิดนี้
func price_multiplier(kind: Goods.Kind) -> float:
	return multiplier_from(demand_of(kind), supply_of(kind), ELASTICITY.get(kind, 1.0))


## จตุภาคของตลาดปัจจุบันสำหรับแสดงให้ผู้เล่นเข้าใจง่าย
func quadrant_of(kind: Goods.Kind) -> Quadrant:
	var d := demand_of(kind)
	var s := supply_of(kind)
	var high_d := d >= 1.15
	var low_d := d <= 0.65
	var low_s := s <= 0.55
	var high_s := s >= 1.10 or _sim.town.stock.is_overflowing(kind)
	if low_s and high_d:
		return Quadrant.SCARCE_HOT
	if high_s and high_d:
		return Quadrant.BOOM_DEMAND
	if low_s and low_d:
		return Quadrant.LOW_INTEREST
	if high_s and low_d:
		return Quadrant.GLUT
	if _sim.town.stock.is_overflowing(kind):
		return Quadrant.GLUT
	return Quadrant.BALANCED


## ราคารับซื้อต่อ 1 หน่วยเมื่อชาวบ้านนำของมาขายให้เมือง (ลดลงเพิ่มอีกถ้าคลังล้นอยู่)
func buy_unit_price(kind: Goods.Kind) -> float:
	var mult := price_multiplier(kind)
	if _sim.town.stock.is_overflowing(kind):
		mult *= lerpf(0.82, OVERFLOW_BUY_PENALTY, _sim.town.stock.overflow_ratio(kind))
	return maxf(MIN_BUY, base_unit_price(kind) * BUY_SHARE * _policy() * mult)


## ระดับค่าจ้างที่ผู้เล่นตั้งมีผลกับราคารับซื้อด้วย
func _policy() -> float:
	return Wages.RATE[_sim.wages.wage] / Wages.RATE[Wages.Level.FAIR]


## ขายของส่วนนี้เท่ากับทำงานกี่รอบ
static func labor_in(kind: Goods.Kind, count: int) -> float:
	for recipe: Dictionary in Crafts.RECIPES.values():
		if recipe.makes == kind:
			return Crafts.LABOR * count / float(recipe.yield)
	return count / float(WorkSystem.LOAD)


## ราคารับซื้อทั้งรอบ (count หน่วย) เป็นจำนวนเหรียญเต็ม
func buy_lot_price(kind: Goods.Kind, count: int) -> int:
	if count <= 0:
		return 0
	return maxi(1, roundi(buy_unit_price(kind) * float(count)))


## ราคากลางต่อ Lot (10 หน่วย) สำหรับพ่อค้า/คำขอเพื่อนบ้าน
func lot_price(kind: Goods.Kind) -> int:
	return maxi(1, roundi(float(Trade.PRICES[kind]) * price_multiplier(kind)))


## ราคาขายปลีกต่อ 1 หน่วยให้ชาวบ้านซื้อจากร้านเมือง
func retail_unit_price(kind: Goods.Kind) -> int:
	return maxi(1, ceili(base_unit_price(kind) * Wages.SHOP_PRICE * price_multiplier(kind)))


## ชาวบ้านนำของมาส่ง/ขายให้คลังเมือง -> กดราคาด้วยแรงแห่ขาย และจ่ายเงินสดถ้าเปิดระบบจ่ายหน้าคลัง
func record_delivery(villager: Villager, kind: Goods.Kind, delivered: int) -> int:
	if delivered <= 0:
		return 0
	# หักภาษีเหมือนค่าจ้าง
	var worth := buy_unit_price(kind) * delivered * (1.0 - Wages.TAX[_sim.wages.tax])
	_flood[kind] = minf(MAX_FLOOD, float(_flood.get(kind, 0.0)) + float(delivered) * FLOOD_PER_UNIT)
	var paid := 0
	if spot_pay_enabled and villager != null:
		var owed := worth + float(_change.get(villager.id, 0.0))
		# เมืองเงินไม่พอ งานนี้ไปรับเป็นค่าจ้างตอนเย็นแทน
		if roundi(owed) <= maxi(_sim.trade.coins, 0):
			paid = roundi(owed)
			_change[villager.id] = owed - paid
			villager.sold += labor_in(kind, delivered)
		if paid > 0:
			_sim.trade.earn(-paid)
			villager.purse += paid
			daily_purchases += paid
			daily_units_bought += delivered
			_recent_sales.push_front({
				"day": _sim.day(),
				"seller": villager.name,
				"kind": kind,
				"amount": delivered,
				"coins": paid,
				"overflow": _sim.town.stock.is_overflowing(kind),
			})
			if _recent_sales.size() > 12:
				_recent_sales.resize(12)
			sold_by_villager.emit(villager, kind, delivered, paid)
	changed.emit()
	return paid


## บันทึกการใช้ของ/ส่งออก (เพิ่มแรงดีมานด์ให้ราคาค่อยๆ ฟื้นตัว)
func record_outflow(kind: Goods.Kind, amount: int) -> void:
	if amount <= 0:
		return
	_outflow[kind] = minf(MAX_OUTFLOW, float(_outflow.get(kind, 0.0)) + float(amount) * OUTFLOW_PER_UNIT)
	_flood[kind] = maxf(0.0, float(_flood.get(kind, 0.0)) - float(amount) * FLOOD_PER_UNIT * 0.4)
	changed.emit()


# =============================================================================
# ดีมานด์-ซัพพลายของอาชีพและค่าจ้าง (Cobweb Labor Market)
# =============================================================================

## ความต้องการแรงงานของอาชีพนี้ (อิงตำแหน่งว่าง + ความต้องการสินค้าของอาชีพนั้น)
func job_demand(trade: Goods.Kind) -> float:
	var posts := _sim.jobs.posts()
	var slots := float(posts.get(trade, 0))
	if slots <= 0.0:
		return 0.15
	var filled := float(_sim.jobs.workers_of(trade).size())
	var vacancy := maxf(0.0, slots - filled) / slots
	var good_d := demand_of(trade)
	return clampf(0.35 + vacancy * 1.10 + good_d * 0.55, 0.15, 2.6)


## ซัพพลายแรงงานของอาชีพนี้ (คนทำอยู่แล้ว + คนว่างที่พร้อมสมัคร)
func labor_supply(trade: Goods.Kind) -> float:
	var posts := _sim.jobs.posts()
	var slots := float(maxi(posts.get(trade, 0), 1))
	var filled := float(_sim.jobs.workers_of(trade).size())
	var idle_pool := 0.0
	for v in _sim.villagers:
		if v.trade == -1 and not Heroes.is_hero(v) and v.health >= 0.5:
			var skill := Skills.FOR_GOODS[trade]
			idle_pool += 0.65 if v.gift == skill else 0.35
	return clampf(0.15 + (filled + idle_pool) / slots, 0.15, 2.8)


## ตัวคูณค่าจ้างตามตลาดแรงงาน: ขาดคนทำ+ของเป็นที่ต้องการ = ค่าจ้างพุ่ง; คนล้น = ค่าจ้างลด
func job_wage_multiplier(trade: Goods.Kind) -> float:
	var d := job_demand(trade)
	var s := labor_supply(trade)
	var mult := multiplier_from(d, s, 0.80)
	return clampf(mult, MIN_JOB_MULT, MAX_JOB_MULT)


## สถานะตลาดแรงงานของอาชีพนั้น (อ่านง่ายสำหรับหน้าต่างงานและเงิน)
func job_market_label(trade: Goods.Kind) -> String:
	var m := job_wage_multiplier(trade)
	if m >= 1.35:
		return "ขาดคนหนัก (+%d%%)" % roundi((m - 1.0) * 100.0)
	if m >= 1.12:
		return "ต้องการคน (+%d%%)" % roundi((m - 1.0) * 100.0)
	if m <= 0.82:
		return "คนล้น (%d%%)" % roundi((m - 1.0) * 100.0)
	return "สมดุล"


# =============================================================================
# ดีมานด์-ซัพพลายของภารกิจและคณะสำรวจ (Quest & Scout Bounty Market)
# =============================================================================

## ตัวคูณค่าจ้างภารกิจสำรวจตามความเสี่ยง/พื้นที่ที่ยังไม่เปิด (Demand) เทียบจำนวนคนกล้าที่ว่างอยู่ (Supply)
func scout_bounty_quote(dir_idx: int) -> Dictionary:
	var unexplored := 1.0 - _sim.fog.explored_ratio(dir_idx)
	# ความต้องการสำรวจสูงเมื่อพื้นที่ยังไม่เปิด + มีทรัพยากรขาดแคลน
	var scarcity_need := 0.0
	for k: Goods.Kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.CROPS]:
		if _sim.town.stock.amount(k) < _sim.town.stock.low_target(k):
			scarcity_need += 0.25
	var q_demand := clampf(0.45 + unexplored * 1.15 + scarcity_need, 0.25, 2.5)
	# ซัพพลายผู้สมัคร: นับคนที่สุขภาพดี ว่างจากภารกิจ และมีแนวโน้มกล้าออกสำรวจ
	var all_cands := _sim.fog.candidates(FogOfWar.DEFAULT_BOUNTY + 6)
	var available := 0.0
	for c: Dictionary in all_cands:
		if c.busy:
			continue
		if c.is_hero or int(c.ask_coins) <= FogOfWar.BASE_ASK:
			available += 1.0
		elif int(c.ask_coins) <= FogOfWar.BASE_ASK + 4:
			available += 0.55
		else:
			available += 0.20
	var q_supply := clampf(0.15 + available / 3.5, 0.15, 2.6)
	var mult := clampf(multiplier_from(q_demand, q_supply, 0.85), MIN_QUEST_MULT, MAX_QUEST_MULT)
	var recommended := maxi(4, roundi(float(FogOfWar.DEFAULT_BOUNTY) * mult))
	var tag := "ค่าจ้างสมดุล"
	if mult >= 1.35:
		tag = "ขาดคนกล้า ค่าจ้างพุ่ง!"
	elif mult >= 1.12:
		tag = "งานเสี่ยง ต้องการคนเพิ่ม"
	elif mult <= 0.80:
		tag = "อาสาสมัครเยอะ ค่าจ้างถูกลง"
	return {
		"demand": q_demand,
		"supply": q_supply,
		"multiplier": mult,
		"recommended": recommended,
		"tag": tag,
	}


## ตัวคูณรางวัลคำขอเพื่อนบ้าน (Requests): ของขาด/ดีมานด์สูง -> เมืองเพื่อนบ้านยอมจ่ายแพงขึ้น
func request_reward_multiplier(kind: Goods.Kind) -> float:
	return clampf(price_multiplier(kind), 0.65, 2.00)


func recent_sales() -> Array[Dictionary]:
	return _recent_sales


func start_day() -> void:
	daily_purchases = 0
	daily_units_bought = 0


func to_data() -> Dictionary:
	return {
		"spot_pay_enabled": spot_pay_enabled,
		"daily_purchases": daily_purchases,
		"daily_units_bought": daily_units_bought,
		"flood": _flood.duplicate(),
		"outflow": _outflow.duplicate(),
		"change": _change.duplicate(),
	}


func load_data(data: Dictionary) -> void:
	if data.is_empty():
		return
	spot_pay_enabled = data.get("spot_pay_enabled", false)
	daily_purchases = data.get("daily_purchases", 0)
	daily_units_bought = data.get("daily_units_bought", 0)
	_change.assign(data.get("change", {}))
	var saved_flood: Dictionary = data.get("flood", {})
	var saved_outflow: Dictionary = data.get("outflow", {})
	for kind: int in Goods.Kind.values():
		_flood[kind] = float(saved_flood[kind]) if saved_flood.has(kind) else (float(saved_flood[str(kind)]) if not saved_flood.is_typed() and saved_flood.has(str(kind)) else 0.0)
		_outflow[kind] = float(saved_outflow[kind]) if saved_outflow.has(kind) else (float(saved_outflow[str(kind)]) if not saved_outflow.is_typed() and saved_outflow.has(str(kind)) else 0.0)
