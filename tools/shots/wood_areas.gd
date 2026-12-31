# หมู่บ้านลองจัดละแวก: วางบ้านกับอาคารเป็นหมวดรอบศาลากลาง
const P := {
"lake":[["home_pier",25.6,26.4,.1],["home_keel",25.0,29.4,.25],["home_net",24.9,32.3,.1],["fishery",25.3,35.2,.2]],
"crag":[["home_cave",27.6,22.7,.1],["home_ledge",30.6,22.9,.0],["home_keep",33.4,22.6,-.05],["quarry",28.6,25.6,.1]],
"field":[["home_round",32.4,26.0,.05],["home_long",35.4,25.6,-.1],["home_stack",38.4,27.0,-.1],["farm",35.4,28.6,.0],["home_round",40.6,29.3,-.2]],
"woods":[["home_log",38.5,33.2,-.1],["home_tent",41.4,33.6,-.2],["woodcutter",38.7,36.2,0.],["home_slope",41.7,36.6,-.15],["herbalist",44.2,35.0,-.2]],
"street":[["town_hall",31.9,31.0,0.],["home_loft",28.7,33.4,.05],["tavern",28.6,29.6,.05],["home_barn",31.0,35.0,0.],["tailor",33.6,35.1,-.05],["home_wing",35.2,32.6,-.05],["home_loft",30.2,38.1,.0],["storehouse",33.,38.4,0.]]}
func go(m):
	for g in m._world.get_children():
		if g is CloudFog3D or g is BuildingView3D or g is PropsView or g is CourtsView or g is VillagerView3D or g is YardView3D or g is FlagView: g.visible=false
		if g is NeedMarks or g is NameTags or g is ClearingMarks or g is PlanMarks: g.visible=false
	for style in P:
		for q in P[style]:
			var kind:=StringName("l2_"+q[0]); var n:=MeshInstance3D.new(); n.mesh=BuildingModels.themed(kind); var col=BuildingModels._trial_colors[kind]; n.material_override=BuildingModels._paint(col[0],col[1])
			n.position=Grid3D.to_world(Vector2(q[1],q[2])); n.rotation.y=q[3]; m._world.add_child(n)
