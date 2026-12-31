class_name Monument
extends RefCounted
## แผ่นจารึกของรูปปั้นฮีโร่ประจำหมู่บ้าน เล่าจากเรื่องที่เมืองผ่านมาจริง (Chronicle, Sagas) ไม่เก็บอะไรเพิ่มในไฟล์บันทึก


static func lines(sim: Simulation) -> PackedStringArray:
	var found := PackedStringArray()
	var hero := hero_of(sim)
	found.append("สลักเพื่อเชิดชู%s %s เลเวล %d" % [hero.name, Heroes.NAMES[hero.hero], Heroes.level_of(hero)] if hero else "แท่นนี้รอฮีโร่คนแรกของเรา")
	found.append("%sของเรายืนมาแล้ว %d วัน" % [sim.eras.stage_name(), sim.day()])
	var entry := greatest_battle(sim.chronicle)
	if not entry.is_empty():
		found.append("%s %s ล้มได้ %d" % [Chronicle.day_name(entry.tick), Sagas.title(entry.story), entry.story.beaten])
	var fallen := sim.chronicle.entries.filter(func(past: Dictionary) -> bool: return past.kind == Chronicle.Kind.KILLED).size()
	if fallen > 0:
		found.append("ระลึกถึงคนของเรา %d คนที่จากไปในการสู้" % fallen)
	return found


## ฮีโร่ในเมืองที่เก่งที่สุด เท่ากันเอาคนที่มาก่อน null ถ้ายังไม่มีฮีโร่
static func hero_of(sim: Simulation) -> Villager:
	var best: Villager = null
	for who in sim.residents():
		if Heroes.is_hero(who) and (best == null or who.valor > best.valor or who.valor == best.valor and who.id < best.id):
			best = who
	return best


## ศึกที่ชนะและล้มศัตรูได้มากที่สุด ว่างถ้ายังไม่มี การดวลมีเรื่องคนละแบบจึงไม่นับ
static func greatest_battle(chronicle: Chronicle) -> Dictionary:
	var best := {}
	for entry in chronicle.entries:
		if entry.has("story") and entry.kind != Chronicle.Kind.DUEL and entry.story.won and entry.story.beaten > 0 and (best.is_empty() or entry.story.beaten > best.story.beaten):
			best = entry
	return best
