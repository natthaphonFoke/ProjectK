extends SceneTree
## ด่านตรวจงานของ Antigravity ก่อน commit และบน GitHub ใช้ได้ทั้ง Windows, Mac และ Linux
## godot --headless --path . --script res://tools/guard/check.gd
## เติม "-- quick" เพื่อข้ามชุดทดสอบเต็ม (ใช้ระหว่างปั้นเท่านั้น ห้ามใช้ก่อน commit)
## ออกด้วยรหัส 0 เมื่อผ่านทุกข้อ

const SAFE := "origin/claude/dreamy-dirac-umw27d"
const BRANCH := "antigravity/"
## แก้หรือเพิ่มได้เฉพาะในนี้ ไฟล์อื่น (กติกา ด่านตรวจ แบบของเกม project.godot) เจ้าของหรือ Claude แก้เท่านั้น
const ALLOWED: Array[String] = ["sim/", "view/", "view3d/", "assets/", "tools/blender/", "tools/shots/", "tools/ui/", "tests/run_tests.gd", "docs/ANTIGRAVITY_LOG.md"]
## ลบไฟล์ได้เฉพาะในนี้ ย้ายหรือเปลี่ยนชื่อนับเป็นลบ
const MAY_DELETE: Array[String] = ["tools/blender/trial/", "assets/models/trial/", "assets/incoming/"]
const PARTS := 16
const AT_ONCE := 4

var _bad := PackedStringArray()


func _init() -> void:
	var branch := OS.get_environment("GITHUB_REF_NAME")
	if branch == "":
		branch = _git(["rev-parse", "--abbrev-ref", "HEAD"])
	var base := _git(["merge-base", "HEAD", SAFE])
	if base == "":
		_bad.append("ไม่พบ %s ให้รัน git fetch origin ก่อน" % SAFE)
	else:
		_look_at_files(base, branch)
	_run(["--headless", "--path", _root(), "--import"])
	_play_a_moment()
	if "quick" in OS.get_cmdline_user_args():
		_test(["trial"])
		print("ข้ามชุดทดสอบเต็ม ยังห้าม commit")
	else:
		var parts: Array[String] = []
		for i in PARTS:
			parts.append("%d/%d" % [i, PARTS])
		_test(parts)
	for line in _bad:
		printerr("ไม่ผ่าน: " + line)
	print("ผ่านทุกข้อ" if _bad.is_empty() else "ไม่ผ่าน %d ข้อ ห้าม commit ให้แก้ก่อน" % _bad.size())
	quit(0 if _bad.is_empty() else 1)


## ทุกไฟล์ที่ต่างจากเกมชุดปลอดภัย รวมที่ยังไม่ commit เทสต์เดิมเพิ่มได้อย่างเดียว
func _look_at_files(base: String, branch: String) -> void:
	var changed := _git(["-c", "core.quotepath=off", "diff", "--no-renames", "--name-only", base]).split("\n", false)
	changed.append_array(_git(["-c", "core.quotepath=off", "ls-files", "--others", "--exclude-standard"]).split("\n", false))
	if not changed.is_empty() and not branch.begins_with(BRANCH):
		_bad.append("อยู่ branch %s ต้องทำบน branch ที่ขึ้นต้นด้วย %s" % [branch, BRANCH])
	for file in changed:
		if not ALLOWED.any(func(place: String) -> bool: return file.begins_with(place)):
			_bad.append("แตะไฟล์นอกใบงาน %s คืนด้วย git restore --source=%s --staged --worktree -- \"%s\" (ไฟล์ที่เพิ่มเองให้ย้ายออก)" % [file, base.left(8), file])
	for file in _git(["-c", "core.quotepath=off", "diff", "--no-renames", "--diff-filter=D", "--name-only", base]).split("\n", false):
		if not MAY_DELETE.any(func(place: String) -> bool: return file.begins_with(place)):
			_bad.append("ลบหรือย้ายไฟล์เดิม %s คืนด้วย git restore --source=%s --staged --worktree -- \"%s\"" % [file, base.left(8), file])
	for line in _git(["diff", "--no-renames", "--numstat", base, "--", "tests"]).split("\n", false):
		if line.get_slice("\t", 1) != "0":
			_bad.append("แก้หรือลบเทสต์เดิม %s บรรทัด เพิ่มเทสต์ใหม่ได้อย่างเดียว เทสต์เดิมที่ไม่ผ่านแปลว่าโค้ดใหม่ทำของเดิมพัง" % line.get_slice("\t", 1))


## เปิดหน้าแรกของเกมครู่หนึ่ง ต้องไม่มีสคริปต์พัง
func _play_a_moment() -> void:
	var said := _run(["--headless", "--path", _root(), "--quit-after", "120"])
	if said[0] != 0 or "SCRIPT ERROR" in said[1]:
		_bad.append("เปิดเกมแล้วมีข้อผิดพลาด\n" + _errors(said[1]))


## แบ่งรันพร้อมกันทีละไม่กี่ส่วน
func _test(parts: Array[String]) -> void:
	var results: Array = []
	results.resize(parts.size())
	var work := func(i: int) -> void:
		results[i] = _run(["--headless", "--path", _root(), "--script", "res://tests/run_tests.gd", "--", parts[i]])
	# งานด่วนเท่านั้นที่ได้หลายเธรดพร้อมกัน
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, parts.size(), AT_ONCE, true))
	var passed := 0
	for i in parts.size():
		if results[i][0] == 0 and not "SCRIPT ERROR" in results[i][1]:
			passed += 1
		else:
			_bad.append("ชุดทดสอบส่วน %s\n%s" % [parts[i], _errors(results[i][1])])
	print("ชุดทดสอบผ่าน %d จาก %d ส่วน" % [passed, parts.size()])


func _run(arguments: Array) -> Array:
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), PackedStringArray(arguments), output, true)
	return [code, "".join(output)]


func _git(arguments: Array) -> String:
	var output: Array = []
	var code := OS.execute("git", PackedStringArray(["-C", _root()] + arguments), output)
	return "".join(output).strip_edges() if code == 0 else ""


func _root() -> String:
	return ProjectSettings.globalize_path("res://")


func _errors(text: String) -> String:
	var lines := Array(text.split("\n", false)).filter(func(line: String) -> bool: return "FAIL" in line or "ERROR" in line or ".gd:" in line)
	return "\n".join(PackedStringArray(lines.slice(0, 8)))
