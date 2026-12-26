class_name BuildingModels
extends RefCounted
## โมเดลของอาคารแต่ละชนิด ปรับขนาดให้พอดีที่ดินเอง

const FOLDER := "res://assets/models/%s.glb"
const MODELS: Dictionary[StringName, String] = {
	BuildingTypes.TOWN_HALL: "town_hall",
	BuildingTypes.STOREHOUSE: "storehouse",
	BuildingTypes.WOODCUTTER: "woodcutter_lodge",
	BuildingTypes.QUARRY: "stonecutter",
	BuildingTypes.FARM: "farm_barn",
	BuildingTypes.HUNTER: "hunter_lodge",
}
const COTTAGES: Array[String] = ["stone_cottage", "forest_cottage", "harbour_house", "townhouse", "house_arcade", "house_old"]
## บ้านใหญ่จากบ้าน 4 หลัง
const BLOCK := "house_merged"
## สัดส่วนของที่ดินที่ตัวบ้านกินพื้นที่
const FILL := 0.95
## โรงนาของไร่อยู่มุมหลังซ้าย ที่เหลือเป็นแปลงข้าว
const FARM_BARN_SIZE := 3.3

static var _glow := 0.0
static var _materials: Dictionary[BaseMaterial3D, bool] = {}


## หน้าบ้านหันไปทาง +Z จุดศูนย์กลางอยู่กลางที่ดิน
static func create(building: Building) -> Node3D:
	var lot := building.size * Grid3D.CELL * FILL
	var file := MODELS.get(building.type, "") as String
	if building.type == BuildingTypes.COTTAGE:
		file = BLOCK if building.is_merged() else COTTAGES[building.variant]
		if building.is_merged():
			lot *= 2.0
	if building.type == BuildingTypes.FARM:
		lot = FARM_BARN_SIZE
	var scene: Node3D = (load(FOLDER % file) as PackedScene).instantiate()
	var bounds := AABB()
	for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		bounds = bounds.merge(mesh.get_aabb()) if bounds.has_volume() else mesh.get_aabb()
		var material: BaseMaterial3D = mesh.mesh.surface_get_material(0)
		_materials[material] = true
		material.emission_energy_multiplier = _glow
	var scale := minf(lot / bounds.size.x, lot / bounds.size.z)
	var middle := bounds.get_center()
	scene.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale), Vector3(-middle.x, 0, -middle.z) * scale)
	var holder := Node3D.new()
	holder.add_child(scene)
	if building.type == BuildingTypes.FARM:
		var corner := (building.size * Grid3D.CELL - FARM_BARN_SIZE) / 2.0 - 0.15
		scene.position += Vector3(-corner, 0, -corner)
	return holder


static func meshes(model: Node3D) -> Array[Node]:
	return model.find_children("*", "MeshInstance3D", true, false)


## แสงจากหน้าต่าง 0 คือกลางวัน
static func set_glow(energy: float) -> void:
	_glow = energy
	for material in _materials:
		material.emission_energy_multiplier = energy
