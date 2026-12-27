extends SceneTree
## วัดเวลาคิดของเมืองใหญ่: godot --headless --path . --script res://tools/speed.gd -- <ไฟล์เมือง> [seed] [วัน]
## ถ้ายังไม่มีไฟล์ ผู้เล่นจำลองจะสร้างเมืองให้ก่อนแล้วเก็บไว้ ใช้ไฟล์เดิมเทียบก่อนและหลังแก้โค้ดได้
## บรรทัดสุดท้ายคือรหัสของสถานะเมือง ถ้าเปลี่ยนแปลว่าผลจำลองไม่เหมือนเดิม

const TICKS := 6000


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0]
	if not FileAccess.file_exists(path):
		_make_town(path, int(args[1]), int(args[2]))
	var sim := Simulation.from_data(FileAccess.open(path, FileAccess.READ).get_var())
	print("คน %d อาคาร %d วันที่ %d" % [sim.residents().size(), sim.town.buildings.size(), sim.day()])
	var times: Array[int] = []
	var by_hour: Dictionary[int, int] = {}
	for i in TICKS:
		var before := Time.get_ticks_usec()
		sim.tick()
		times.append(Time.get_ticks_usec() - before)
		by_hour[int(sim.hour())] = by_hour.get(int(sim.hour()), 0) + times[-1]
	var total := 0
	for time in times:
		total += time
	times.sort()
	print("ต่อ tick เฉลี่ย %.2f ms  p95 %.2f  p99 %.2f  มากสุด %.1f  กลาง %.2f" % [total / 1000.0 / TICKS, times[TICKS * 95 / 100] / 1000.0, times[TICKS * 99 / 100] / 1000.0, times[-1] / 1000.0, times[TICKS / 2] / 1000.0])
	var line := PackedStringArray()
	for hour in by_hour:
		line.append("%02d:%.1f" % [hour, by_hour[hour] / 1000.0 / (TICKS / 24.0)])
	print("รายชั่วโมง ", " ".join(line))
	print("รหัส ", hash(var_to_bytes(sim.to_data())))
	quit()


func _make_town(path: String, map_seed: int, days: int) -> void:
	var sim := Simulation.new(Vector2i(64, 64), map_seed, true)
	var player := AutoPlayer.new(sim)
	while sim.day() < days or sim.hour() < 6.0:
		player.tick()
	FileAccess.open(path, FileAccess.WRITE).store_var(sim.to_data())
