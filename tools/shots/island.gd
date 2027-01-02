extends SceneTree
# ฉากเกาะริมน้ำ: VW="x,y,dist,pitch,yaw,hour;…" พิกัดเป็นช่องของฉาก (บวก O เอง)
const O:=Vector2i(6,34)
var m; var n:=0
const MAP:=[
"..........................TTTT",
"......................TTTTTTTT",
"...................ggTTTTTTTTT",
".....TTgg.......gggggTTTTTTTTT",
"...TTggggg.....ggggggTTTTTTTTT",
"...Tgggggggggg....ggggTTTTTTTT",
"...gggggggggggg....ggggTTTTTTT",
"....gggggggggggg.....gggTTTTTT",
"......ggggggggggg.......gTTTTT",
"..........gggggggggg......TTTT",
"............ggggggggg........T",
"...............ggggg..........",
"..............................",
".gTTg.........................",
"gTggggg.......ggggT...........",
"gggggggg.....ggggggg..........",
".ggggggg.....gggggggg.........",
"...gggg......gggggggg.........",
"..............ggggggg.........",
"................gTg...........",
"..............................",
"..............................",
"..............................",
"..............................",
"..............................",
"..............................",
"..............................",
]
func _init()->void: go()
func fr(k:int)->void:
	for i in k: await process_frame
func shot(c:Vector2,d:float,p:float,y:float,h:=10.0)->void:
	var cam=m._world.camera; cam.focus=Vector3(c.x*2,0,c.y*2); cam.distance=d; cam.pitch=p; cam.yaw=y; cam.snap(); root.warp_mouse(Vector2(1,1))
	m.sim.ticks=Raids.tick_of(3,h); await fr(25)
	RenderingServer.render_loop_enabled=true; await fr(1 if OS.get_environment("LIVE") else 3); root.get_texture().get_image().save_png(OS.get_environment("OUT")+"/%d.png"%n); n+=1; RenderingServer.render_loop_enabled=false
func cells(x:int,y:int,w:int,h:int)->Array[Vector2i]: return Town.cells_in(Rect2i(O.x+x,O.y+y,w,h))
func pts(a:Array)->PackedVector2Array:
	var r:=PackedVector2Array()
	for q in a: r.append(Vector2(q[0],q[1])+Vector2(O))
	return r
func go()->void:
	RenderingServer.render_loop_enabled=false
	var big:=OS.get_environment("BIGSHOT")!=""; DisplayServer.window_set_size(Vector2i(1920,1080) if big else Vector2i(1280,720)); root.scaling_3d_scale=1.5 if big else 1.0
	var M=load("res://view/main.gd"); M.shows_title=false; SimpleTown.is_chosen=false
	var sm:=Simulation.new(Vector2i(64,64),3,true)
	var w:=sm.world
	for y in range(O.y-6,64):
		for x in range(0,46):
			var q:=Vector2i(x,y); var r:=q-O
			if Vector2(q-Vector2i(32,32)).length()<7: continue
			w.set_level(q,0)
			var ch:String="." if r.y<0 or r.y>=MAP.size() or r.x<0 or r.x>=MAP[0].length() else MAP[r.y][r.x]
			if r.x>=MAP[0].length() or r.y<0: ch="T" if (x*7+y*13)%5<3 and r.x>20 else ("g" if r.x>20 else ".")
			if r.y>=12 and r.x>=28: ch="."
			w.set_terrain(q,{"." :3,"g":0,"T":1}[ch])
	for q in Town.cells_in(Rect2i(0,O.y-9,64,64-O.y+9)):
		if w.is_plain(q) and w.level_at(q)>0:
			for e in Neighborhoods.around(q):
				if w.in_bounds(e) and w.is_water(e) and w.level_at(e)<w.level_at(q): w.set_level(q,w.level_at(e)); w.set_terrain(q,WorldMap.Terrain.CLIFF); break
	for q in [[17.8,4.6],[20.0,3.2],[22.4,1.6],[24.6,0.8],[26.0,0.4],[21.2,2.4],[23.5,1.2]]:
		for c in Town.cells_in(Rect2i(Vector2i(Vector2(q[0],q[1]).round())+O,Vector2i.ONE).grow(1)): w.set_terrain(c,WorldMap.Terrain.GRASS)
	# ลำธารอยู่ในตัวเกมแล้ว ปรับแผนที่เสร็จต้องหาใหม่
	sm.town.brooks.find(w)
	M._next_data={"sim":sm.to_data(),"info":{"town_id":"1"}}
	m=load("res://view3d/main.tscn").instantiate(); root.add_child(m); await fr(3); m._town_menu.hide(); m._guide.hide(); m.get_node("UI").hide()
	var s:Simulation=m.sim; s.leases.enabled=false; var t:=s.town; t.stock.capacity=9000; s.fog.set_enabled(false) # ฉากนี้สร้างเองนอกเมือง หมอกจะห้ามวาง
	for k in [0,1]: t.stock.add(k,8000)
	s.raids.next_tick=1<<40; s.stories.enabled=false; s.trade.next_tick=1<<40
	m._speed_bar._select(1); IdleFade.wait=INF
	var homes:Array[Vector2i]=[]
	for b in [[5,4,2,2],[9,6,2,2],[12,7,2,3],[14,8,2,2],[1,14,2,2],[5,15,2,2],[14,15,2,2],[17,15,3,2]]:
		homes.append_array(cells(b[0],b[1],b[2],b[3]))
	s.paint_homes(homes)
	for i in 40:
		t.grow_homes()
		for h in t.sites().duplicate(): t.finish(h)
	for l in [[[6.0,15.2],[7.2,14.0],[9.2,12.6],[11.2,11.0],[12.6,9.2]],[[6.6,15.8],[8.4,15.4],[10.6,15.4],[12.4,16.0],[13.6,16.4]],[[16.8,10.1],[17.0,8.4],[16.3,6.4],[16.5,4.6],[17.8,4.6]],[[17.8,4.6],[20.0,3.2],[22.4,1.6],[24.6,0.8],[26.0,0.4]],[[5.6,6.0],[8.4,7.4],[11.0,8.9],[12.6,9.2],[14.2,10.4],[17.2,10.0]],[[13.6,16.4],[15.4,17.4],[17.4,17.6],[18.8,16.4]],[[2.9,15.2],[5.2,14.4],[6.2,15.2]],[[15.4,17.4],[14.8,19.2],[13.2,20.8],[11.4,21.6]]]:
		if t.has_method("draw_road"): var pl:=t.plan_line(pts(l),3,0.8); print("done line ",t.check_path(pl.cells())," ",t.lay_line(pl))
		else:
			var path:Array[Vector2i]=[Vector2i(Vector2(l[0][0],l[0][1]).round())+O]
			for q in l: Town.freehand(path,Vector2i(Vector2(q[0],q[1]).round())+O)
			print("done road ",t.place_road(path)," ",t.check_path(path))
	t._after_change(); await fr(30)
	# รอบเกาะเป็นน้ำเค็ม ขุดบ่อให้ครบทุกบ้าน
	for i in 6:
		var best:=Town.NOWHERE; var most:=0
		for c in cells(0,0,30,20):
			var k:=s.water.homes_helped(c).size()
			if k>most and t.check_cell(c)==Town.BuildError.OK: most=k; best=c
		if most==0 or not s.place_decor(Decor.WELL,best): break
	print("done unjoined ",t.buildings.values().filter(func(b): return not b.on_road).map(func(b): return b.origin-O)," hall ",t.buildings.values().filter(func(b): return b.type==BuildingTypes.TOWN_HALL).map(func(b): return [b.origin-O,b.footprint().size]))
	var spots:=[]
	for l in [[0,.12],[0,.3],[0,.5],[0,.62],[1,.2],[1,.5],[1,.55],[1,.8],[3,.1],[3,.3],[3,.62],[3,.85],[4,.3],[4,.7],[-1,.3],[-1,.62],[-1,.8],[2,.5],[2,.55],[5,.5]]:
		if t.lines.is_empty(): break
		var ps:PackedVector2Array=t.lines[l[0]].points; var at:=ps[int(l[1]*(ps.size()-1))]; spots.append([at.x-O.x+.12*(spots.size()%3-1),at.y-O.y+.1*(spots.size()%2)])
	while s.villagers.size()<spots.size(): s._add_villager(s.villagers[s.villagers.size()%8].name,{},[] as Array[int],O); s.villagers[-1].home=s.villagers[0].home
	s.stories.enabled=false
	# เลิกทางเดินเดิมก่อนย้ายที่ ไม่อย่างนั้นเดินตัดข้ามน้ำไปหาทางเก่า
	for i in spots.size(): s.villagers[i].drop_task(); s.villagers[i].position=Vector2(spots[i][0],spots[i][1])+Vector2(O); s.villagers[i].previous_position=s.villagers[i].position
	await fr(40)
	for e in m.find_children("*","Sprite3D",true,false): if e is Emote: e.hide()
	if OS.get_environment("PROBE")!="":
		var g:GroundView=m.find_children("*","MeshInstance3D",true,false).filter(func(n): return n is GroundView)[0] if not m.find_children("*","MeshInstance3D",true,false).filter(func(n): return n is GroundView).is_empty() else m.find_children("*","Node3D",true,false).filter(func(n): return n is GroundView)[0]
		for y in range(13,20):
			var line:="done "
			for x in range(0,22):
				var c:=Vector2i(x,y)+O; var h:=Grid3D.height_at(Vector2(c)); line+="%s%2d%2d%4.1f|"%["~" if w.is_water(c) else ("R" if t.has_road(c) else "g"),int(g.soils.sand_at(c)*9),int(g.soils.earth_at(c)*9),h]
			print(line)
	if OS.get_environment("LIVE"): await load("res://tools/shots/live.gd").serve(self,take)
	else: await take(OS.get_environment("VW"))
	quit()

func take(views:String)->void:
	n=0
	for v in views.split(";"):
		var a:=v.split(","); await shot(Vector2(float(a[0]),float(a[1]))+Vector2(O),float(a[2]),float(a[3]),float(a[4]),float(a[5]))
