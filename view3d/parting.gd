class_name Parting
extends Node3D
## ภาพตอนรื้อ: บ้านกับบ่อน้ำยุบลงพร้อมฝุ่นและเศษไม้ ต้นไม้ในแปลงหดตาม สะพานจมลงน้ำ ทางแคบลงจนหญ้าคลุม (GroundView.let_go)
## ในเมืองของหายไปแล้วตั้งแต่ปล่อยเมาส์ วางของใหม่ตรงนั้นได้ทันทีไม่ต้องรอ

## ของหนึ่งชิ้นใช้เวลาหายกี่วินาที ต้นไม้ดอกไม้ป่าขึ้นแทนหลังจากนั้น
const SECONDS := 0.9
## ฝุ่นบนทางไม่เกินกี่จุดต่อครั้ง กันเครื่องช้าตอนลากคลุมกว้าง
const MOST_PUFFS := 24
const DUST := Color(0.86, 0.78, 0.64, 0.62)
const SPLINTER := Color(0.50, 0.33, 0.19)


## บ้านหรือบ่อน้ำหนึ่งแปลง view เล่นจบแล้วหายไปเอง
func take_plot(view: BuildingView3D) -> void:
	var building := view.building
	view.leave(_grove(building, view))
	var wide := building.size * Grid3D.CELL / 2.0
	_puff(view.position, 26, wide * 1.7, 1.25, wide * 0.6)
	_splinters(view.position, 5 if building.type == BuildingTypes.VILLAGE_WELL else 12, wide * 0.5)


## แปลงที่ย้ายไป เหลือแค่ฝุ่นตรงที่เดิม
func lift_plot(building: Building) -> void:
	_puff(Grid3D.to_world(building.middle()), 26, building.size * Grid3D.CELL * 0.85, 1.25, building.size * Grid3D.CELL * 0.3)


## ทางที่เพิ่งรื้อ ช่องและผิวทาง shape คือแนวทางก่อนรื้อ
func take_roads(town: Town, roads: Dictionary[Vector2i, int], shape: RoadShape) -> void:
	var every := ceili(roads.size() / float(MOST_PUFFS))
	var bridges: Dictionary[Vector2i, int] = {}
	var i := 0
	for cell in roads:
		if town.is_water(cell):
			bridges[cell] = roads[cell]
		elif i % every == 0:
			_puff(Grid3D.stand(Vector2(cell)), 6, 1.5, 0.7, 0.5)
		i += 1
	if bridges.is_empty():
		return
	var deck := RoadGhost.new(town)
	add_child(deck)
	deck.show_plan(bridges, shape)
	var sink := create_tween()
	sink.tween_property(deck, "position:y", -2.2, SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sink.tween_callback(deck.queue_free)


## ต้นไม้ในแปลง ตัวจริงใน NatureView หายไปพร้อมแปลง
func _grove(building: Building, view: BuildingView3D) -> Node3D:
	var grove := Node3D.new()
	view.add_child(grove)
	for tree in HomesteadModel.trees_of(building) if building.type == BuildingTypes.HOMESTEAD else []:
		# หดลงที่โคนของตัวเอง
		var stem := Node3D.new()
		stem.position = Grid3D.to_world(tree[1]) - view.position
		grove.add_child(stem)
		Look.scatter(stem, tree[0], [Transform3D(tree[2], Vector3.ZERO)] as Array[Transform3D], [tree[3]] as Array[Color], Look.leaf())
	return grove


func _puff(at: Vector3, amount: int, speed: float, size: float, wide: float) -> void:
	var clouds := Puffs.create(amount, 1.1, DUST, size, null)
	clouds.direction = Vector3.UP
	clouds.spread = 80.0
	clouds.flatness = 0.6
	clouds.initial_velocity_min = speed * 0.35
	clouds.initial_velocity_max = speed
	clouds.damping_min = 2.0
	clouds.damping_max = 3.5
	_blow(clouds, at + Vector3.UP * 0.25, wide)


func _splinters(at: Vector3, amount: int, wide: float) -> void:
	var bits := CPUParticles3D.new()
	var plank := BoxMesh.new()
	plank.size = Vector3(0.34, 0.05, 0.09)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = SPLINTER
	paint.roughness = 1.0
	plank.material = paint
	bits.mesh = plank
	bits.amount = amount
	bits.lifetime = 0.9
	bits.direction = Vector3.UP
	bits.spread = 42.0
	bits.initial_velocity_min = 2.4
	bits.initial_velocity_max = 5.2
	bits.gravity = Vector3(0, -11.0, 0)
	bits.angular_velocity_min = -400.0
	bits.angular_velocity_max = 400.0
	bits.particle_flag_rotate_y = true
	bits.scale_amount_min = 0.6
	bits.scale_amount_max = 1.3
	_blow(bits, at + Vector3.UP * 0.4, wide)


## ฝุ่นกับเศษไม้ที่ไม่หายไปเอง ให้ Warmup เตรียมภาพไว้ก่อนรื้อครั้งแรก
func show_sample() -> void:
	_puff(Vector3.ZERO, 2, 0.1, 1.0, 0.1)
	_splinters(Vector3.ZERO, 2, 0.1)
	for made: CPUParticles3D in get_children():
		made.one_shot = false
		made.finished.disconnect(made.queue_free)


func _blow(made: CPUParticles3D, at: Vector3, wide: float) -> void:
	made.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	made.emission_box_extents = Vector3(wide, 0.1, wide)
	made.one_shot = true
	made.explosiveness = 0.85
	made.position = at
	add_child(made)
	made.emitting = true
	made.finished.connect(made.queue_free)
