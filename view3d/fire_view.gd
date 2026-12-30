class_name FireView
extends Node3D
## เปลวไฟและควันบนอาคารที่ไหม้อยู่ แรงตามความร้อนใน Fires

const FLAMES := 70
const SMOKE := 30

## รับหมายเลขอาคาร คืนจุดบนสุดของหลังคา
var top_of: Callable
var _sim: Simulation
var _shown: Dictionary[int, Node3D] = {}
var _now := 0.0
static var _shape: ImageTexture


func setup(sim: Simulation) -> void:
	_sim = sim


func _process(delta: float) -> void:
	_now += delta
	var burning := _sim.fires.burning
	for id: int in _shown.keys():
		if not burning.has(id):
			_shown[id].queue_free()
			_shown.erase(id)
	for id in burning:
		if not _shown.has(id):
			_shown[id] = _create(_sim.town.buildings[id])
		_heat(_shown[id], burning[id])


func _create(building: Building) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	var ground := Grid3D.to_world(building.middle())
	holder.global_position = ground
	var top: float = maxf((top_of.call(building.id) as Vector3).y - ground.y, 2.0)
	var wide := building.size * Grid3D.CELL * 0.30
	# เปลวเลียหลังคาและลอดออกข้างกำแพง ไส้เหลือง แล้วควันดำลอยสูง
	for part: Array in [[&"flames", FLAMES, 0.85, Color("f0601c"), 1.25, 0.70], [&"core", FLAMES / 2, 0.6, Color("ffcf4a"), 0.75, 0.72], [&"smoke", SMOKE, 4.0, Color(0.16, 0.14, 0.15, 0.70), 2.4, 1.0]]:
		var puff := Puffs.create(part[1], part[2], part[3], part[4], null if part[0] == &"smoke" else _tongue())
		puff.name = part[0]
		puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		puff.emission_box_extents = Vector3(wide, top * 0.22, wide)
		puff.position.y = top * float(part[5])
		puff.initial_velocity_min = 1.6
		puff.initial_velocity_max = 2.8
		if part[0] == &"core":
			((puff.mesh as QuadMesh).material as StandardMaterial3D).render_priority = 1
		holder.add_child(puff)
		puff.emitting = true
	var glow := OmniLight3D.new()
	glow.name = &"glow"
	glow.light_color = Color("ff9a4a")
	glow.omni_range = 10.0
	glow.position.y = top + 0.8
	holder.add_child(glow)
	return holder


func _heat(holder: Node3D, heat: float) -> void:
	var size := lerpf(0.55, 1.5, clampf(heat, 0.0, 1.0))
	for name: String in ["flames", "core"]:
		var puff: CPUParticles3D = holder.get_node(name)
		puff.scale_amount_min = 0.5 * size
		puff.scale_amount_max = 1.2 * size
	(holder.get_node("glow") as OmniLight3D).light_energy = (1.0 + 2.2 * heat) * (0.85 + 0.15 * sin(_now * 13.0) * sin(_now * 7.1))


## เปลวหนึ่งลิ้น โคนกลมปลายแหลม ขอบนุ่มนิดเดียวให้เหมือนระบายด้วยพู่กัน
static func _tongue() -> ImageTexture:
	if _shape:
		return _shape
	var image := Image.create_empty(48, 48, false, Image.FORMAT_RGBA8)
	for y in 48:
		var up := 1.0 - y / 47.0
		var half := 0.36 * sqrt(1.0 - pow(1.0 - up / 0.36, 2.0)) if up < 0.36 else 0.36 * pow(1.0 - (up - 0.36) / 0.64, 1.15)
		for x in 48:
			var lean := 0.07 * sin(up * 5.0)
			image.set_pixel(x, y, Color(1, 1, 1, clampf((half - absf(x / 47.0 - 0.5 - lean)) / 0.07, 0.0, 1.0)))
	_shape = ImageTexture.create_from_image(image)
	return _shape
