class_name Drift
extends Node3D
## ของที่ลอยในอากาศตามฤดู: กลีบดอกไม้ ใบไม้ร่วง และหิมะ

const PETALS := 46
const LEAVES := 60
const FLAKES := 420
const SNOW_HEIGHT := 11.0

var _petals := Petals.create(PETALS, 7.0, [Color("f7b3c2"), Color("fdf1e2"), Color("f4d06a"), Color("e8a0cf")])
var _leaves := Petals.create(LEAVES, 7.0, [Color("d9a441"), Color("d9793f"), Color("c4533f"), Color("b98a4a")])
var _snow := Petals.create(FLAKES, 6.0, [Color("ffffff"), Color("eef4fb"), Color("e2ecf6"), Color("ffffff")])


func _init() -> void:
	top_level = true
	for things: CPUParticles3D in [_petals, _leaves, _snow]:
		things.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		things.preprocess = 6.0
		add_child(things)
	_snow.mesh = _flake(_snow.mesh.material)
	_snow.direction = Vector3.DOWN + Look.WIND * 0.35
	_snow.spread = 12.0
	_snow.initial_velocity_min = 1.4
	_snow.initial_velocity_max = 2.3
	_snow.gravity = Vector3(0.12, 0.0, 0.05)


func follow(focus: Vector3, distance: float) -> void:
	position = focus
	var reach := clampf(distance * 0.55, 14.0, 34.0)
	for things: CPUParticles3D in [_petals, _leaves]:
		things.position.y = 2.5
		things.emission_box_extents = Vector3(18, 2.5, 18)
	_snow.position.y = SNOW_HEIGHT
	_snow.emission_box_extents = Vector3(reach, 2.0, reach)
	_petals.emitting = Look.season.z < 0.35 and Look.season.w < 0.3
	_leaves.emitting = Look.season.z >= 0.35 and Look.season.w < 0.5
	_snow.emitting = Look.season.w > 0.4


## ก้อนกลมเล็กจึงเห็นเหมือนกันทุกด้าน
static func _flake(material: Material) -> SphereMesh:
	var ball := SphereMesh.new()
	ball.radius = 0.045
	ball.height = 0.09
	ball.radial_segments = 10
	ball.rings = 5
	ball.material = material
	return ball
