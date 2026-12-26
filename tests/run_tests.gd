extends SceneTree
## godot --headless --path . --script res://tests/run_tests.gd
## รันทุกเมธอด test_* แล้วออกด้วยรหัส 1 ถ้ามีข้อใดไม่ผ่าน

var _failures := 0
var _checks := 0


func _init() -> void:
	var count := 0
	for method in get_method_list():
		if method.name.begins_with("test_"):
			count += 1
			call(method.name)
	print("%d tests, %d checks, %d failures" % [count, _checks, _failures])
	quit(1 if _failures > 0 or _checks == 0 else 0)


func check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func test_iso_round_trip() -> void:
	for y in range(-3, 20):
		for x in range(-3, 20):
			var cell := Vector2i(x, y)
			var center := Iso.cell_to_world(cell)
			check(Iso.world_to_cell(center) == cell, "center of %s" % cell)
			# จุดใกล้มุมทั้งสี่ต้องยังอยู่ในช่องเดิม
			for corner: Vector2 in [Vector2(30, 0), Vector2(-30, 0), Vector2(0, 14), Vector2(0, -14)]:
				check(Iso.world_to_cell(center + corner) == cell, "corner %s of %s" % [corner, cell])


func test_map_is_deterministic() -> void:
	var a := WorldMap.new(Vector2i(64, 64), 5)
	var b := WorldMap.new(Vector2i(64, 64), 5)
	var c := WorldMap.new(Vector2i(64, 64), 6)
	var differs := false
	var same := true
	for y in 64:
		for x in 64:
			var cell := Vector2i(x, y)
			same = same and a.terrain_at(cell) == b.terrain_at(cell)
			differs = differs or a.terrain_at(cell) != c.terrain_at(cell)
	check(same, "same seed gives same map")
	check(differs, "different seed gives different map")


func test_default_map_has_resources_and_clearing() -> void:
	var map := WorldMap.new(Vector2i(64, 64), 1)
	var counts := {}
	for y in 64:
		for x in 64:
			var terrain := map.terrain_at(Vector2i(x, y))
			counts[terrain] = counts.get(terrain, 0) + 1
	for terrain: int in WorldMap.Terrain.values():
		check(counts.get(terrain, 0) >= 50, "terrain %d has enough cells: %d" % [terrain, counts.get(terrain, 0)])
	for y in range(28, 36):
		for x in range(28, 36):
			check(map.terrain_at(Vector2i(x, y)) == WorldMap.Terrain.GRASS, "clearing at %d,%d" % [x, y])


func test_out_of_bounds() -> void:
	var map := WorldMap.new(Vector2i(8, 6), 1)
	check(map.in_bounds(Vector2i(7, 5)), "last cell is inside")
	check(not map.in_bounds(Vector2i(8, 5)), "x limit")
	check(not map.in_bounds(Vector2i(-1, 0)), "negative")
	check(map.terrain_at(Vector2i(-1, 0)) == WorldMap.Terrain.WATER, "outside is water")
