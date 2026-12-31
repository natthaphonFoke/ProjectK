class_name NoticeTopics
extends RefCounted
## ต่อแผ่นเดิมของแต่ละเรื่องเข้ากับแถววงกลม และบอกว่าวงของเรื่องนั้นต้องแสดงอะไร

const NEWS_COLOR := Color("d0791a")


## panels: counsel initiative story duel requests trade applicant trips away news
static func build(dock: NoticeDock, room: Node, sim: Simulation, panels: Dictionary[StringName, Control]) -> void:
	var sheets: Array[Array] = [
		[&"chief", [panels.counsel, panels.initiative], "", null, Kit.LINE_AMBER, _chief.bind(sim), [Attention.Topic.COUNSEL, Attention.Topic.URGENT, Attention.Topic.PROPOSAL]],
		[&"letters", [panels.story, panels.duel], "", null, Kit.LINE_BROWN, _letter.bind(sim), [Attention.Topic.STORY, Attention.Topic.DUEL]],
		[&"trade", [panels.trade], "", null, Kit.LINE_AMBER, _trade.bind(sim), [Attention.Topic.TRADE]],
		[&"requests", [panels.requests], "เมืองข้างเคียงขอของ", Kit.glyph(&"letter"), Kit.LINE_BROWN, _request.bind(sim), []],
		[&"people", [panels.applicant], "คนใหม่", Kit.glyph(&"welcome"), Kit.LINE_GREEN, _guest.bind(sim), [Attention.Topic.GUEST]],
		[&"away", [panels.trips, panels.away], "คนที่ออกไปข้างนอก", Kit.glyph(&"compass"), Kit.LINE_SLATE, _away.bind(sim, panels.trips), []],
		[&"news", [panels.news], "ข่าวของเมือง", Kit.glyph(&"star"), NEWS_COLOR, _news.bind(sim), []]]
	for made in sheets:
		var inside: Array[Control] = []
		inside.assign(made[1])
		var sheet := NoticeSheet.new()
		room.add_child(sheet)
		room.move_child(sheet, room.get_node("StoryPanel").get_index() if room.has_node("StoryPanel") else -1)
		sheet.setup(made[0], inside, made[2], made[3], made[4])
		var topics: Array[Attention.Topic] = []
		topics.assign(made[6])
		dock.add(sheet, made[5], topics)


static func _chief(sim: Simulation) -> Dictionary:
	var card := sim.counsel.top()
	if card.is_empty():
		var item := sim.initiatives.pending
		var by := sim.battle.villager(int(item.get("who", 0)))
		return {"who": by, "picture": Kit.glyph(&"people"), "color": Kit.LINE_BROWN, "count": 1, "left": float(item.get("time_left", 0.0)) / Initiatives.PATIENCE,
			"line": str(item.get("title", "ข้อเสนอชาวบ้าน")), "key": "ask %s %s" % [item.get("title", ""), item.get("cell", "")]}
	var most := Counsel.WISH_SECONDS
	var line := ""
	match card.kind as Counsel.Kind:
		Counsel.Kind.TRADE:
			most = Trade.STAY_SECONDS
			line = "คุยกับพ่อค้าจาก%sแล้ว" % Region.NAMES[card.place]
		Counsel.Kind.URGENT:
			most = Counsel.URGENT_SECONDS
			line = "ขอสร้าง%s" % BuildingTypes.NAMES[card.target]
		Counsel.Kind.WISH:
			line = "ชาวบ้านขอขึ้นค่าจ้าง" if card.goods == -1 else "ชาวบ้านอยากได้%s" % Goods.NAMES[card.goods]
		Counsel.Kind.FIGHT:
			most = Counsel.FIGHT_SECONDS
			var pack := sim.packs.find(card.target)
			line = "%sพักอยู่ใกล้หมู่บ้าน" % Foe.many(pack.kind, pack.count) if pack else "มีฝูงอยู่ใกล้หมู่บ้าน"
		Counsel.Kind.CARAVAN:
			line = "ชวนส่งคาราวานไป%s" % Region.NAMES[card.target]
		Counsel.Kind.JOB:
			line = "ชาวบ้านขอ%sไว้ทำงาน" % BuildingTypes.NAMES[card.target]
		Counsel.Kind.CARE:
			line = "%s ขอสร้าง%s" % [card.what, BuildingTypes.NAMES[card.target]]
		Counsel.Kind.STORE:
			line = "%sใกล้เต็มคลัง ขอสร้างคลังเพิ่ม" % Goods.NAMES[card.goods]
		Counsel.Kind.ROAD:
			line = "ขอทางไป%sที่ยังไม่ติดถนน" % BuildingTypes.NAMES[card.place]
		Counsel.Kind.PAVE:
			line = "ขอปู%sเส้นที่เดินไปทำงาน" % Streets.WAY_NAMES[card.way]
	var left: float = sim.trade.time_left if card.kind == Counsel.Kind.TRADE else float(card.get("time_left", most))
	return {"who": sim.elder.head(), "picture": Kit.glyph(&"people"), "color": Kit.LINE_AMBER, "count": sim.counsel.cards.filter(func(one: Dictionary) -> bool: return not one.get("is_waiting", false)).size(),
		"left": left / most, "urgent": card.kind in [Counsel.Kind.URGENT, Counsel.Kind.FIGHT], "line": line, "key": "card %s %s %d" % [card.kind, line, sim.day()]}


static func _letter(sim: Simulation) -> Dictionary:
	var story := sim.stories.pending
	if not story.is_empty():
		return {"picture": Kit.glyph(&"letter"), "color": Kit.LINE_BROWN, "count": 1, "left": float(story.time_left) / Stories.PATIENCE,
			"line": Stories.TITLES[story.kind], "key": "story %d %d" % [story.kind, sim.day()]}
	var rival := sim.duels.guest
	if rival == null:
		return {}
	var is_asked := sim.duels.state == Duels.State.ASKING
	return {"who": rival.who, "color": Kit.LINE_RED, "count": 1, "left": sim.duels.time_left / Duels.PATIENCE if is_asked else -1.0,
		"line": "%s มาท้าดวล" % rival.who.name if is_asked else "ดวลกับ %s" % rival.who.name, "key": "duel %d %d" % [rival.place, sim.day()]}


static func _trade(sim: Simulation) -> Dictionary:
	return {"picture": Kit.picture(Kit.PLACES[sim.trade.place]), "color": Color("fbf3dc"), "left": sim.trade.time_left / Trade.STAY_SECONDS,
		"line": "พ่อค้าจาก%s" % Region.NAMES[sim.trade.place], "key": "trade %d" % sim.day()}


static func _request(sim: Simulation) -> Dictionary:
	var open := sim.requests.open
	var least := INF
	for request in open:
		least = minf(least, Requests.hours_left(request, sim.ticks))
	var last: Dictionary = open[-1]
	return {"picture": Kit.picture(Kit.GOODS[last.kind]), "color": Color("fbf3dc"), "count": open.size(), "left": least / (Requests.DAYS.y * 24.0),
		"line": "%sขอ%s %d ให้ %d เหรียญ" % [Region.NAMES[last.place], Goods.NAMES[last.kind], last.amount, last.coins], "key": "request %d %d %d %d" % [last.place, last.kind, last.amount, last.coins]}


static func _guest(sim: Simulation) -> Dictionary:
	var person := sim.migration.applicant
	var count := sim.migration.newcomers.size()
	if person and not sim.migration.auto_accept:
		return {"picture": Kit.glyph(&"welcome"), "color": Kit.LINE_GREEN, "count": count + 1, "left": person.patience / Migration.PATIENCE,
			"line": "%s ขอย้ายเข้ามาอยู่" % person.name, "key": "guest %s %d" % [person.name, sim.day()]}
	return {"picture": Kit.glyph(&"welcome"), "color": Kit.LINE_GREEN, "count": count, "line": "คนใหม่ %d คน" % count}


static func _away(sim: Simulation, cards: TripCards) -> Dictionary:
	var groups := AwayPanel.groups(sim)
	var left := -1.0
	for group in groups:
		if group.left >= 0.0:
			left = group.left if left < 0.0 else minf(left, group.left)
	var told := {"picture": Kit.glyph(&"compass"), "color": Kit.LINE_SLATE, "count": groups.size() + cards.count(), "left": maxf(left, NoticeDock.LATE) if left >= 0.0 else -1.0, "line": "มี %d กลุ่มอยู่ข้างนอก" % groups.size()}
	if groups.is_empty() and not sim.postings.open.is_empty():
		told.line = "ประกาศหาคน %d ใบ" % sim.postings.open.size()
	for trip in sim.expeditions.trips:
		if trip.state in [Trip.State.FIGHTING, Trip.State.STRANDED]:
			var is_lost := trip.state == Trip.State.STRANDED
			told.merge({"picture": Kit.glyph(&"swords"), "color": Kit.LINE_RED, "urgent": is_lost, "line": "%s%s" % [WorldMapPanel.trip_name(trip), " ล้มหมดแล้ว" if is_lost else " กำลังสู้"], "key": "trip %d %d" % [trip.id, trip.state]}, true)
	for report in cards.reports():
		told.merge({"picture": Kit.glyph(&"swords"), "color": Kit.LINE_AMBER if report.won else Kit.LINE_RED,
			"line": "%s%s" % ["ชนะ" if report.won else "สู้ไม่ไหว ", Foe.NAMES[report.foe_kind]], "key": "report %d" % report.get_or_add("shown", sim.ticks)}, true)
	for mission in sim.fog.lost_missions():
		told.merge({"urgent": true, "color": Kit.LINE_RED, "line": "คณะ%sขาดการติดต่อ" % mission.dir_name, "key": "lost %d" % int(mission.id)}, true)
	return told


static func _news(sim: Simulation) -> Dictionary:
	return {"picture": Kit.glyph(&"star"), "color": NEWS_COLOR, "count": sim.news.unread, "line": "ข่าวของเมือง"}
