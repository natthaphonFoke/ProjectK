extends SceneTree
# แผนที่มีเนิน: VW = "x,y,dist,pitch,yaw,hour;" x,y เป็นช่อง หรือชื่อจุด: fall top river ramp stairs peak pond beach rocks
var m; var n:=0; var kept:Building; var WAIT:=int(OS.get_environment("WAIT")); var D:=int(OS.get_environment("DAY")) if OS.get_environment("DAY") else 3
func _init()->void: go()
func fr(k:int)->void:
	for i in k: await process_frame
func shot(c:Vector2,d:float,p:float,y:float,h:=10.0,day:=D)->void:
	var cam=m._world.camera; cam.focus=Vector3(c.x*2,0,c.y*2); cam.distance=d; cam.pitch=p; cam.yaw=y; cam.snap(); root.warp_mouse(Vector2(1,1)); if WAIT:
		m.sim.ticks=Raids.tick_of(D,h)-60; m._world._wayfarers._is_first=true; m._world._wayfarers._stop=0; m._world._wayfarers._guests.map(func(g): g.node.hide()); m._speed_bar._select(1); await fr(WAIT)
	if not WAIT: m.sim.ticks=Raids.tick_of(day,h); await fr(25)
	if kept:
		if OS.get_environment("FARM")=="site": kept.labor_left=kept.labor_total()*.45
		kept.on_road=true; kept.connected=true; m._world._buildings[kept.id].refresh(); await fr(5)
	await snap()
func snap()->void:
	RenderingServer.render_loop_enabled=true; await fr(1 if OS.get_environment("LIVE") else 3); root.get_texture().get_image().save_png(OS.get_environment("OUT")+"/%d.png"%n); n+=1; RenderingServer.render_loop_enabled=false
func go()->void:
	RenderingServer.render_loop_enabled=false
	var big:=OS.get_environment("BIGSHOT")!=""; DisplayServer.window_set_size(Vector2i(1920,1080) if big else Vector2i(1280,720)); root.scaling_3d_scale=1.5 if big else 1.0
	var M=load("res://view/main.gd"); M.shows_title=false; SimpleTown.is_chosen=false
	var sm:=Simulation.new(Vector2i(64,64),int(OS.get_environment("SEED")) if OS.get_environment("SEED") else 3,true)
	M._next_data={"sim":sm.to_data(),"info":{"town_id":"1"}}
	if OS.get_environment("OLDT"): M._next_data=SaveFile.read(OS.get_environment("OLDT")).data
	m=load("res://view3d/main.tscn").instantiate(); root.add_child(m); await fr(3); m._save_menu.hide(); m._guide.hide(); m.get_node("UI").visible=OS.get_environment("UI")!=""
	var s:Simulation=m.sim; var t:=s.town; var w:=s.world; t.stock.capacity=9000
	for k in [0,1]: t.stock.add(k,8000)
	m._speed_bar._select(1); IdleFade.wait=INF
	var c:=w.size/2; var at:={}
	var falls:=Town.cells_in(Rect2i(Vector2i.ZERO,w.size)).filter(func(q): return w.is_fall(q))
	var big_:=0
	for q in falls:
		for st in Town.NEIGHBORS:
			if t.is_water(q+st) and w.level_at(q+st)<w.level_at(q):
				var dl:=w.level_at(q)-w.level_at(q+st)
				if dl>big_: big_=dl; at["top"]=Vector2(q+st); at["toward"]=st
				if dl==1: at["fall"]=Vector2(q+st)
	var peak:=0
	for q in Town.cells_in(Rect2i(Vector2i.ZERO,w.size)):
		if w.terrain_at(q)==WorldMap.Terrain.PEAK and w.level_at(q)>peak: peak=w.level_at(q); at["peak"]=Vector2(q)
	if falls.is_empty() or OS.get_environment('OLDT'):
		await plain_shots(c); quit(); return
	var st_cells:=Town.cells_in(Rect2i(Vector2i.ZERO,w.size)).filter(func(q): return w.terrain_at(q)==4 and w.uphill(q)!=Vector2i.ZERO)
	st_cells.sort_custom(func(a,b): return (a-c).length()<(b-c).length())
	var sc:Vector2i=st_cells[0]; var up:=w.uphill(sc); at["stairs"]=Vector2(sc)
	print("done stairs ",t.place_road([sc-up*2,sc-up,sc,sc+up,sc+up*2] as Array[Vector2i])," ",t.path_cost([sc] as Array[Vector2i]))
	for q in Town.cells_in(Rect2i(Vector2i.ZERO,w.size)):
		if w.terrain_at(q)==5 and (not at.has("ramp") or (Vector2(q-c)).length()<(at["ramp"]-Vector2(c)).length()): at["ramp"]=Vector2(q)
	if t.road_cells().filter(t.is_water).size(): at["river"]=Vector2(t.road_cells().filter(t.is_water)[0])
	# ปกติบ้านในฉากถ่ายขึ้นเองทันที ใส่ LEASE=1 เพื่อดูระบบเช่าที่ (Leases) จริง
	s.leases.enabled=OS.get_environment("LEASE")!=""
	if OS.get_environment("HOMES"):
		for q in [sc+up*2,Vector2i(at["ramp"]),Vector2i(at["fall"])]:
			s.paint_homes(Town.cells_in(Rect2i(q-Vector2i(4,4),Vector2i(9,9))).filter(func(x): return w.terrain_at(x)==0))
		for i in 60:
			t.grow_homes()
			for h in t.sites().duplicate(): t.finish(h)
	t._after_change(); await fr(60)
	print("done ",at)
	var so=m._world._ground.soils
	for b in so.brooks:
		if BrooksView.fall_of(b)>=0: at["bfall"]=b.points[BrooksView.fall_of(b)]; break
	for k in so.knolls:
		if k.radius>2.6 and not at.has("knoll") and t.check_building(&"storehouse",Vector2i(k.middle.round()))==0: at["knoll"]=k.middle
	if OS.get_environment("FARM"):
		# ไร่ที่สร้างเสร็จในที่โล่งใกล้เมืองที่สุด ดูทุ่งข้าวรอบไร่
		var lands:=Town.cells_in(Rect2i(Vector2i(6,6),w.size-Vector2i(12,12))); lands.sort_custom(func(a,b): return (a-c).length()<(b-c).length())
		var open:=lands.filter(func(q): return (q-c).length()>9 and t.check_building(&"farm",q)==0 and Town.cells_in(Rect2i(q-Vector2i(4,4),Vector2i(9,9))).filter(func(o): return t.check_cell(o)==0).size()>62)
		var farm:=t.place_building(&"farm",open[0]); if OS.get_environment("FARM")!="site": t.finish(farm); farm.ready=Production.MAX_READY*.8
		else: farm.labor_left=farm.labor_total()*.4
		at["farm"]=farm.middle()
		# ต่อถนนจากไร่ไปถนนที่ใกล้ที่สุด อาคารที่ไม่ติดถนนเป็นสีหม่น
		var came:={}; var edge:Array[Vector2i]=[]
		for q in Town.cells_in(farm.footprint().grow(1)):
			if t.check_cell(q)==0: came[q]=q; edge.append(q)
		while not edge.is_empty():
			var q:Vector2i=edge.pop_front(); var near:=Town.NEIGHBORS.filter(func(st): return t.has_road(q+st))
			if near.size():
				var way:Array[Vector2i]=[q]
				while came[way[-1]]!=way[-1]: way.append(came[way[-1]])
				print("done road ",t.place_road(way)," ",way.size()); break
			for st in Town.NEIGHBORS:
				if not came.has(q+st) and t.check_cell(q+st)==0: came[q+st]=q; edge.append(q+st)
		t._after_change(); await fr(30); kept=farm
		print("done farm ",at["farm"])
	if OS.get_environment("ACT"):
		var kc:=Vector2i(at["knoll"].round())
		print("done place ",t.place_building(&"storehouse",kc)!=null," ",kc)
		for r in [4,5,6,7,8]:
			var cells:Array[Vector2i]=[]
			for q in Town.cells_in(Rect2i(c+Vector2i(r,-3),Vector2i(3,3))): cells.append(q)
			var ok=s.work_land(cells,2,w.level_at(cells[0]))
			if ok==0: at["pond"]=Vector2(cells[4]); print("done pond ",cells[4]); break
		await fr(30)
	if OS.get_environment("MARKS"):
		var mk:Array[Dictionary]=[]
		for q in [[18,22],[19,22],[20,22],[20,23],[19,23],[21,24],[19,24],[20,24],[21,25],[24,26]]: mk.append({"rect":Rect2i(q[0],q[1],1,1),"color":Color(.9,.8,.3,.3),"filled":true}); mk.append({"rect":Rect2i(q[0],q[1],1,1),"color":Color(.9,.8,.3,.8),"filled":false})
		mk.append({"rect":Rect2i(23,21,3,2),"color":Color(.3,.6,1,.35),"filled":true}); mk.append({"rect":Rect2i(23,21,3,2),"color":Color(.3,.6,1,1),"filled":false})
		m._world._zones.show_marks(mk)
	if OS.get_environment("WILD"):
		t.era=1; s.raids.next_tick=1<<40; s.stories.enabled=false; s.trade.next_tick=1<<40
		if OS.get_environment("PLAZA"):
			t.place_road(Town.cells_in(Rect2i(c.x-3,c.y+2,8,8)).filter(func(q): return t.check_cell(q)==0) as Array[Vector2i])
			s.paint_homes(Town.cells_in(Rect2i(c.x-8,c.y-1,18,16)).filter(func(x): return w.terrain_at(x)==0 and not t.has_road(x)))
			for i in 60:
				t.grow_homes()
				for h in t.sites().duplicate(): t.finish(h)
		t._after_change(); await fr(30)
		var wl=m._world._wildlife
		if t.ruins().size(): 
			for i in t.ruins().size(): at["ruin%d"%i]=Vector2(t.ruins()[i])
		at["deer"]=Vector2(wl._beasts[0].place.x,wl._beasts[0].place.z)/2; at["fox"]=Vector2(wl._beasts[6].place.x,wl._beasts[6].place.z)/2
		at["sight"]=Vector2(m._world._wayfarers._sight()); 
		if t.yards.size(): at["fire"]=Vector2(t.yards[0].cell)
		print("done wild ",at)
	var everywhere:=Town.cells_in(Rect2i(Vector2i(2,2),w.size-Vector2i(4,4))); everywhere.sort_custom(func(a,b): return (a-c).length()<(b-c).length())
	var ponds:=Shores.ponds_of(w)
	for q in everywhere:
		if not at.has("pond") and ponds.has(q) and Neighborhoods.around(q).all(func(e): return ponds.has(e)): at["pond"]=Vector2(q)
		if not at.has("beach") and so.sand_at(q)>0.6 and Neighborhoods.around(q).any(func(e): return t.is_water(e) and w.level_at(e)==0): at["beach"]=Vector2(q)
		if not at.has("rocks") and w.terrain_at(q)==WorldMap.Terrain.ROCK: at["rocks"]=Vector2(q)
	if OS.get_environment("LIVE"): await load("res://tools/shots/live.gd").serve(self,take.bind(at))
	else: await take(OS.get_environment("VW"),at)
	quit()

func take(views:String,at:Dictionary)->void:
	n=0
	for v in views.split(";"):
		# UI=1 เห็นหน้าจอเมนูด้วย: "!คำสั่ง" สั่งอะไรก็ได้ของ main.gd แล้วถ่ายที่มุมเดิม เช่น !_build.select_tool(16) "@x,y" เลื่อนเมาส์ไปจุดนั้นบนจอแล้วถ่าย
		# "?ไฟล์.gd" รันสคริปต์ที่มี func go(main) ในฉากที่เปิดอยู่ ใช้ตรวจอะไรที่ต้องอ่านจากฉากจริง
		if v.begins_with("?"): await load(v.substr(1)).new().go(m); continue
		if v.begins_with("!") or v.begins_with("@"):
			if v[0]=="@": root.warp_mouse(Vector2(float(v.substr(1).split(",")[0]),float(v.split(",")[1])))
			else:
				var x:=Expression.new()
				if x.parse(v.substr(1).trim_suffix("~"),["at","tree"])!=OK: print("SCRIPT ",x.get_error_text())
				x.execute([at,self],m)
				if x.has_execute_failed(): print("SCRIPT ",x.get_error_text())
			if v.ends_with("~"): continue
			await fr(25); await snap(); continue
		var p:=v.split(","); var o:=Vector2.ZERO; var k:=1
		if at.has(p[0]): o=at[p[0]]
		else: o=Vector2(float(p[0]),float(p[1])); k=2
		await shot(o,float(p[k]),float(p[k+1]),float(p[k+2]),float(p[k+3]) if p.size()>k+3 else 10.0,int(p[k+4]) if p.size()>k+4 else D)

func plain_shots(_c)->void:
	for v in OS.get_environment("VW").split(";"):
		var a:=v.split(","); await shot(Vector2(float(a[0]),float(a[1])),float(a[2]),float(a[3]),float(a[4]),float(a[5]))
