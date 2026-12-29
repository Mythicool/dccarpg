extends SceneTree
var failures:=0
var count:=0
var saves={}
func _initialize(): call_deferred("run")

func check(label:String,value:bool):
	count+=1
	if not value: failures+=1
	print("PASS " if value else "FAIL ",label)

func game():
	var g=load("res://main.tscn").instantiate()
	g.SAVE=ProjectSettings.globalize_path("res://tools/temp/east-checkpoint.json")
	root.add_child(g)
	g.fx.quiet=true
	g.set_process(false)
	return g

func key(g,code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	g._input(event)

func run():
	seed(4022)
	for careful in [true,false]:
		await drive(careful)
	for n in saves:
		var g=game()
		g.clear_units()
		g.retry_data=JSON.parse_string(JSON.stringify(saves[n]))
		g.restore()
		g.started=true
		for i in 7: g._process(.03)
		var r=g.east
		var rider=n in [r.TURN,r.STOP,r.FUEL,r.WARNING]
		check("Restore %d"%n,g.stage==6 and g.hero.rig.padL.visible and g.F.region(g.p)>=0 and r.step==n and g.bike.visible==rider and g.riding==rider and g.safe==(n==r.FIND) and not g.raptor.visible)
		if n==r.END: check("Camp resume",g.paused=="ending" and r.tracked and r.rigged and r.topics==3)
		if n==r.RATS:
			check("Restored group",g.units.size()==4)
			g.hurt(900.)
			for i in 25: g._process(.05)
			check("East death has a checkpoint",g.paused=="lost" and g.retry_data.east.step==r.RATS)
		if n==r.TURN:
			var slow=r.sight()
			key(g,KEY_V)
			check("Throttle locked before training",not r.boost)
			g.click_move=g.goal()
			for i in 15: g._process(.04)
			check("Fog tightens at speed",r.sight()<slow-5.)
		if n==r.RETURN:
			check("Second fight cleared after restore",g.units.is_empty() and g.hero.rig.padL.visible)
		if n==r.WARNING:
			check("Refuel only once",g.coal==2995 and g.prompt()=="")
		g.queue_free()
		await process_frame
	check("All nine road checkpoints",saves.size()==9)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

# Both routes begin with real menu input. Never place the player, enemies or
# rewards in the simulation. The careful driver steers around each live vent.
func drive(careful:bool):
	var g=game()
	var r=g.east
	key(g,KEY_ESCAPE)
	key(g,KEY_N)
	check("Chapter select",g.stage==6 and g.cookie and g.opened==5 and g.safe and g.mod=="" and not g.raptor.visible)
	var last=-1
	var end=false
	var vents=0
	var marker=0
	var max_speed=0.
	var used_brake=false
	var min_hp=g.hp
	var pages=[]
	var combat=false
	var steps=[]
	var route=[Vector2(78,2.4),Vector2(84,2.4),Vector2(93,-2.4),Vector2(99,-2.4),Vector2(108,0)]
	var south=[Vector2(105.6,10),Vector2(105.6,16),Vector2(110.4,24),Vector2(110.4,30),Vector2(105.6,38),Vector2(105.6,44),Vector2(108,51)]
	var ride=[Vector2(121,53.6),Vector2(132,53.6),Vector2(138,58.4),Vector2(144,58.4)]
	var final=[Vector2(163,53.6),Vector2(174,53.6),Vector2(179,58.4),Vector2(185,58.4)]
	for tick in 3150:
		if g.dead>0: break
		if r.step!=last:
			print("STAGE ",r.step," t ",snapped(g.time,.01)," pos ",g.p," HP ",g.hp)
			steps.append(r.step)
			marker=0
			last=r.step
			if r.step==r.RATS and careful: key(g,KEY_3)
			if g.riding and r.pilot()==5 and not r.boost: key(g,KEY_V)
		if careful and g.retry_data.has("east") and not saves.has(g.retry_data.east.step):
			var state=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
			saves[int(state.east.step)]=state
		if g.paused!="":
			pages.append(g.paused)
			match g.paused:
				"evidence":
					key(g,KEY_2 if careful else KEY_3)
					check("Clue recorded",r.clue==(2 if careful else 3))
				"trap","paint": key(g,KEY_E if careful else KEY_V)
				"camp":
					if not r.topics:
						key(g,KEY_E)
						check("Plan needs both reports",g.paused=="camp")
					key(g,KEY_1 if r.topics==0 else KEY_2 if r.topics==1 else KEY_E)
				"ending":
					end=true
					break
				_: key(g,KEY_E)
			continue
		if g.prompt()!="" and not (r.step==r.WATCH and r.scouted):
			if not careful and r.step==r.WATCH:
				key(g,KEY_E)
				key(g,KEY_ESCAPE)
				check("Skip gate shot",r.pulse<.1)
			elif not careful: g.hud.click(Vector2(800,703))
			else: key(g,KEY_E)
			continue
		var dest=g.goal()
		if g.riding:
			max_speed=maxf(g.drive,max_speed)
			if not used_brake and r.step==r.TURN:
				key(g,KEY_SPACE)
				check("Brake set",r.brake)
				key(g,KEY_SPACE)
				used_brake=true
			if r.pilot()==5 and not r.boost: key(g,KEY_V)
			if g.engine_warning and g.engine_time<1.5:
				key(g,KEY_1 if g.engine_warning==1 else KEY_2)
				vents+=1
			if careful:
				var via={r.TURN:route,r.STOP:south,r.SIGN:ride,r.FUEL:final}.get(r.step,[])
				while marker<via.size() and g.p.distance_to(via[marker])<.65: marker+=1
				if marker<via.size(): dest=via[marker]
		else:
			var e=g.nearest(g.p,9.)
			if e!=null:
				if r.step==r.AMBUSH: combat=true
				g.aim_override=e.pos
				if careful and r.step==r.AMBUSH and g.cd[3]<=0 and e.pos.distance_to(g.p)<4.1:
					g.click_move=e.pos
					key(g,KEY_SPACE)
				elif tick%5==0:
					if not careful or r.step!=r.AMBUSH: key(g,KEY_C)
					if e.pos.distance_to(g.p)<2.35: key(g,KEY_F)
					elif not careful: key(g,KEY_1)
				if e.pos.distance_to(g.p)<1.45: dest=null
		if g.hp<85: key(g,KEY_Q)
		min_hp=minf(min_hp,g.hp)
		g.click_move=dest
		g._process(.04)
		if tick%16==0: await process_frame
		if tick%500==499: print("  ",g.p," goal ",dest," prompt ",g.prompt()," step ",r.step)
	print("TRIP careful=",careful," time=",snapped(g.time,.1)," hpMin=",min_hp," steam=",r.scalds," knees=",r.counter_hits," vents=",vents," speed=",max_speed," kills=",g.kills)
	check("Finished",end and g.dead<=0. and r.step==r.END and g.remaining<=144000. and g.raptor.visible==false)
	check("Lockdown and choices","freeze" in pages and "trap" in pages and "paint" in pages and r.rigged==careful and r.tracked==careful)
	check("Chapter ordering",r.RATS in steps and r.AMBUSH in steps and r.CAMP in steps and (r.GOATS in steps)==careful)
	check("Pilot throttle, coal and valves",max_speed>10 and g.coal==2995 and vents>=2 and r.pilot()==5)
	check("Steam lanes",r.scalds<=1 if careful else r.scalds>=4)
	check("Spear encounter",combat and r.wave==2 and (not careful or r.counter_hits>0))
	check("Watch and camp","watch" in pages and "residents" in pages and "protection" in pages and r.topics==3)
	check("Gameplay camera restored",g.cam.current and not r.gate_camera.current)
	g.queue_free()
	await process_frame
