class_name ShopLedger
extends RefCounted
## เงินที่ชาวบ้านจ่ายตามร้าน (T167) ร้านของเมืองรับทั้งเหรียญและเช็คเมือง รายได้รออยู่ที่ร้านแยกสองช่องจนผู้เล่นกดรับ
## รับเงินแล้วได้ครบทั้งสองช่องทันที ยอดเช็คที่ผู้เล่นค้างจ่ายไม่ลดลง (ChequeManager) การค้ากับข้างนอกรับเหรียญเท่านั้น
## shop_id คือหมายเลขอาคารเป็นตัวหนังสือ

signal changed
signal sold(shop_id: String, villager_id: int, by_coin: int, by_cheque: int)
signal collected(shop_id: String, copper: int)


class Till:
	var pending_coin_copper := 0
	var pending_cheque_copper := 0

	func total() -> int:
		return pending_coin_copper + pending_cheque_copper


var _sim: Simulation
var _treasury: Treasury
var _cheques: ChequeManager
var _tills: Dictionary[String, Till] = {}


func _init(sim: Simulation, treasury: Treasury, cheques: ChequeManager) -> void:
	_sim = sim
	_treasury = treasury
	_cheques = cheques


## ร้านที่ยังไม่เคยขายได้ช่องว่าง
func till_of(shop_id: String) -> Till:
	return _tills.get(shop_id, Till.new())


func shop_ids() -> Array[String]:
	return _tills.keys()


func total_pending() -> int:
	return _tills.values().reduce(func(sum: int, till: Till) -> int: return sum + till.total(), 0)


## เงินที่คนนี้ใช้ได้ที่ร้านของเมือง
func means_of(villager: Villager) -> int:
	return villager.wallet_copper + _cheques.get_total_cheque_copper(villager.id)


## จ่ายครบหรือไม่จ่ายเลย ร้านของเมืองใช้เช็คก่อนแล้วค่อยใช้เหรียญ คืน {success, paid_by_coin, paid_by_cheque}
func pay_shop_or_trade(villager_id: int, amount_copper: int, is_player_owned_trade: bool, shop_id := "") -> Dictionary:
	var who: Villager = null
	for villager in _sim.villagers:
		if villager.id == villager_id:
			who = villager
	if who == null or amount_copper <= 0 or is_player_owned_trade and shop_id.is_empty() \
			or (means_of(who) if is_player_owned_trade else who.wallet_copper) < amount_copper:
		return {"success": false, "paid_by_coin": 0, "paid_by_cheque": 0}
	var by_cheque := _cheques.spend(villager_id, amount_copper) if is_player_owned_trade else 0
	var by_coin := amount_copper - by_cheque
	who.wallet_copper -= by_coin
	if is_player_owned_trade:
		var till := till_of(shop_id)
		till.pending_coin_copper += by_coin
		till.pending_cheque_copper += by_cheque
		_tills[shop_id] = till
		sold.emit(shop_id, villager_id, by_coin, by_cheque)
		changed.emit()
	return {"success": true, "paid_by_coin": by_coin, "paid_by_cheque": by_cheque}


## รับรายได้ทั้งสองช่องเข้าเงินเมือง คืนยอดที่ได้
func collect_shop_revenue(shop_id: String) -> int:
	var copper := till_of(shop_id).total()
	if copper > 0:
		_tills.erase(shop_id)
		_treasury.earn(copper)
		collected.emit(shop_id, copper)
		changed.emit()
	return copper


func collect_all_shop_revenues() -> int:
	return _tills.keys().reduce(func(sum: int, shop_id: String) -> int: return sum + collect_shop_revenue(shop_id), 0)


## ร้านที่รื้อไปแล้ว เงินที่ค้างอยู่เข้าเมือง
func close_lost_shops() -> void:
	for shop_id: String in _tills.keys():
		if not _sim.town.buildings.has(shop_id.to_int()):
			collect_shop_revenue(shop_id)


func to_data() -> Dictionary:
	var data := {}
	for shop_id in _tills:
		data[shop_id] = [_tills[shop_id].pending_coin_copper, _tills[shop_id].pending_cheque_copper]
	return data


func load_data(data: Dictionary) -> void:
	_tills.clear()
	for shop_id: String in data:
		var till := Till.new()
		till.pending_coin_copper = data[shop_id][0]
		till.pending_cheque_copper = data[shop_id][1]
		_tills[shop_id] = till
	changed.emit()
