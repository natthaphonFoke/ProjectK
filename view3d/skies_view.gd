class_name SkiesView
extends Node3D
## คืนฝนดาวตก: เส้นแสงวาบผ่านเหนือเมืองแล้วจางก่อนถึงพื้น กล้องมองลงเสมอจึงให้ดาวตกผ่านหน้ากล้อง ไม่ใช่บนฟ้า

const STREAKS := 18
const SECONDS := Vector2(0.55, 1.15)
const PAUSE := Vector2(0.2, 2.8)
const LENGTH := 7.5
const WIDTH := 0.16
const COLORS: Array[Color] = [Color("dff2ff"), Color("9fd4ff"), Color("fff0c8")]


class Streak:
	var node: MeshInstance3D
	var material: StandardMaterial3D
	var from := Vector3.ZERO
	var way := Vector3.DOWN
	var speed := 1.0
	var life := 1.0
	var age := 0.0
	var color := Color.WHITE


var _sim: Simulation
var _streaks: Array[Streak] = []
var _rng := RandomNumberGenerator.new()


func _init(sim: Simulation) -> void:
	_sim = sim
	_rng.seed = 77
	var tail := _tail()
	for i in STREAKS:
		var streak := Streak.new()
		streak.material = StandardMaterial3D.new()
		streak.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		streak.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		streak.material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		streak.material.cull_mode = BaseMaterial3D.CULL_DISABLED
		streak.material.disable_fog = true
		streak.material.vertex_color_use_as_albedo = true
		streak.node = MeshInstance3D.new()
		streak.node.mesh = tail
		streak.node.material_override = streak.material
		streak.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streak.node.hide()
		add_child(streak.node)
		streak.life = 0.0
		streak.age = -_rng.randf_range(0.0, PAUSE.y)
		_streaks.append(streak)
	hide()


## คืน 0 ถึง 1 ว่าฟ้าคืนนี้สว่างกว่าคืนปกติแค่ไหน
func show_at(camera: Camera3D, distance: float, delta: float) -> float:
	visible = _sim.skies.is_falling()
	if not visible:
		return 0.0
	for streak in _streaks:
		streak.age += delta
		if streak.age >= streak.life:
			_restart(streak, camera, distance)
		streak.node.visible = streak.age >= 0.0
		if not streak.node.visible:
			continue
		var part := streak.age / streak.life
		var at := streak.from + streak.way * streak.speed * streak.age
		# แผ่นบางหันหน้าหากล้องเสมอ
		var side := streak.way.cross(camera.global_position - at).normalized()
		var size := clampf(distance / 46.0, 0.4, 2.2)
		streak.node.global_transform = Transform3D(side * size, -streak.way * size * smoothstep(0.0, 0.25, part), side.cross(-streak.way), at)
		streak.material.albedo_color = streak.color * (smoothstep(0.0, 0.12, part) * (1.0 - smoothstep(0.55, 1.0, part)))
	return 1.0


## วิ่งเฉียงลงผ่านหน้าจอ ลอยอยู่ระหว่างกล้องกับหลังคา ไม่ว่ากล้องจะใกล้ไกลหรือก้มแค่ไหน
func _restart(streak: Streak, camera: Camera3D, distance: float) -> void:
	var screen := camera.get_viewport().get_visible_rect().size
	var spot := Vector2(_rng.randf_range(0.22, 1.12), _rng.randf_range(-0.12, 0.50))
	var goal := spot + Vector2(-0.36, 0.40) * _rng.randf_range(0.8, 1.2)
	var depth := distance * _rng.randf_range(0.50, 0.66)
	streak.from = camera.project_position(spot * screen, depth)
	streak.way = camera.project_position(goal * screen, depth * 1.08) - streak.from
	streak.life = _rng.randf_range(SECONDS.x, SECONDS.y)
	streak.speed = streak.way.length() / streak.life
	streak.way = streak.way.normalized()
	streak.age = -_rng.randf_range(PAUSE.x, PAUSE.y)
	streak.color = COLORS[_rng.randi() % COLORS.size()] * _rng.randf_range(0.6, 1.0)


## หัวสว่างอยู่ที่จุดกำเนิด หางเรียวไปทาง +Y
static func _tail() -> ArrayMesh:
	var points := PackedVector3Array([Vector3(-WIDTH * 0.5, 0, 0), Vector3(WIDTH * 0.5, 0, 0), Vector3(0, -WIDTH, 0), Vector3(0, LENGTH, 0), Vector3(0, LENGTH * 0.3, 0)])
	var colors := PackedColorArray([Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.75)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([2, 0, 1, 0, 4, 1, 0, 3, 4, 4, 3, 1])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
