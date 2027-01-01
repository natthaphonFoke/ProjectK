class_name SoftGrass
extends RefCounted
## หญ้านุ่มหนึ่งช่อง ใบโค้งปลายลู่ แตกออกจากกลางกอ ใช้แทนชื่อ p_grass ใน painted.glb (ตัวเดิมยังอยู่ในไฟล์)
## UV.y ความสูงในใบ UV2.x เลขสุ่มของใบ สีและลมอยู่ใน painted/grass.gdshader

## ชื่อ: [กี่กอ, กี่ใบต่อกอ, เตี้ยสุด, สูงสุด, กว้างครึ่งใบ]
const KINDS: Dictionary[StringName, Array] = {
	&"p_grass": [52, 4, 0.34, 0.58, 0.027],
	&"p_grass_tall": [52, 4, 0.48, 0.84, 0.029],
	&"far_p_grass": [32, 2, 0.34, 0.56, 0.062],
	&"far_p_grass_tall": [32, 2, 0.48, 0.80, 0.064],
}
## ใบสูงเท่านี้เอนออกจากกอแค่ไหน
const FAN := Vector2(0.02, 0.20)
## ความสูง ระยะที่เอน และความกว้างของใบ จากโคนถึงปลาย
const SPINE: Array[Vector3] = [Vector3(-0.08, 0.0, 0.80), Vector3(0.58, 0.32, 0.92), Vector3(1.0, 1.0, 0.0)]


static func build(kind: StringName) -> ArrayMesh:
	var plan := KINDS[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := ceili(sqrt(float(plan[0])))
	for i in int(plan[0]):
		var middle := Vector3((i % side + rng.randf()) / side, 0.0, (floori(float(i) / side) + rng.randf()) * 1.0 / ceili(float(plan[0]) / side)) * 2.0 - Vector3(1.0, 0.0, 1.0)
		var turn := rng.randf() * TAU
		for k in int(plan[1]):
			var way := Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * k / int(plan[1]) + rng.randf_range(-0.8, 0.8))
			_blade(tool, middle + way * rng.randf_range(0.03, 0.17), way, rng.randf_range(plan[2], plan[3]), float(plan[4]) * rng.randf_range(0.8, 1.2), rng)
	tool.index()
	return tool.commit()


static func _blade(tool: SurfaceTool, foot: Vector3, way: Vector3, tall: float, half: float, rng: RandomNumberGenerator) -> void:
	var out := rng.randf_range(FAN.x, FAN.y) * tall / 0.5
	# หน้าใบบิดไปมา มองจากทางไหนก็เห็นเต็มใบบ้าง
	var flat := way.cross(Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.9, 0.9)) * half
	var mark := rng.randf()
	var corners: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(2, 0)]
	for corner in corners:
		var part := SPINE[corner.x]
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2(0.0, maxf(part.x, 0.0)))
		tool.set_uv2(Vector2(mark, 0.0))
		tool.add_vertex(foot + Vector3.UP * part.x * tall + way * part.y * out + flat * part.z * corner.y)
