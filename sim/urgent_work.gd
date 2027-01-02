class_name UrgentWork
extends RefCounted
## งานเร่งด่วนที่ผู้เล่นจ้างเพิ่ม (T166): ตัดต้นไม้หรือหินที่ขวางทางที่ลากไว้หรืออยู่ใต้อาคารที่รอสร้าง คนว่างวิ่งมาทำก่อนงานอื่นทั้งหมด ทำได้แม้คลังเต็ม
## ค่าจ้างเก็บจากผู้เล่นตอนกด แล้วเข้ากระเป๋าคนที่ตัดช่องนั้นเสร็จ ช่องที่ไม่ต้องทำแล้วได้เงินคืน ใครไปทำอยู่ที่ PlotCrew

signal hired(count: int, copper: int)
## ผู้เล่นกดจ้างแต่เงินไม่พอ ขาดอีกเท่านี้
signal refused(lacking: int)
signal finished

## ช่องที่จ้างไว้ -> ทองแดงที่รอจ่ายให้คนทำ
var cells: Dictionary[Vector2i, int] = {}
var _sim: Simulation
var _treasury: Treasury


func _init(sim: Simulation, treasury: Treasury) -> void:
	_sim = sim
	_treasury = treasury


func has(cell: Vector2i) -> bool:
	return cells.has(cell)


## ช่องในกลุ่มนี้ที่ยังไม่ได้จ้าง
func unhired(group: Array[Vector2i]) -> Array[Vector2i]:
	return group.filter(func(cell: Vector2i) -> bool: return not cells.has(cell) and _sim.clearing.cells().has(cell))


func cost_of(group: Array[Vector2i]) -> int:
	return unhired(group).size() * EconomyConfig.URGENT_WAGE


## จ้างทั้งกลุ่มหรือไม่จ้างเลย คืน true ถ้าจ้างได้
func hire(group: Array[Vector2i]) -> bool:
	var wanted := unhired(group)
	if wanted.is_empty():
		return false
	var copper := cost_of(group)
	if not _treasury.spend(copper):
		refused.emit(copper - _treasury.total_copper)
		return false
	for cell in wanted:
		cells[cell] = EconomyConfig.URGENT_WAGE
	hired.emit(wanted.size(), copper)
	return true


## คนนี้ตัดช่องนี้หมดแล้ว
func pay(who: Villager, cell: Vector2i) -> void:
	if not cells.has(cell):
		return
	who.wallet_copper += cells[cell]
	cells.erase(cell)
	if cells.is_empty():
		finished.emit()


## ผู้เล่นรื้อทางหรือมีอะไรมาวางทับ ไม่ต้องทำแล้ว คืนเงิน
func drop_needless() -> void:
	for cell: Vector2i in cells.keys():
		if not _sim.clearing.cells().has(cell):
			_treasury.earn(cells[cell])
			cells.erase(cell)
