extends "res://tools/training-test.gd"
func run():
	seed(3207)
	visual=DisplayServer.get_name()!="headless"
	await drive_ring(false)
	if not visual:
		await drive_ring(true)
		for idx in saves:
			g=game()
			g.clear_units()
			g.retry_data=JSON.parse_string(JSON.stringify(saves[idx]))
			g.restore()
			var r=g.second.road
			check("Restored market %d"%idx,r.step==idx and g.stage==9 and g.second.step==g.second.SCOUT and not g.safe and F_region(g.p))
			if r.step==r.SOUTH: check("Taint begins at five minutes",r.taint>299.9 and r.taint<=300.)
			if r.step==r.SUPPLIES:
				check("Damage and Taint persist",r.taint>190. and g.hp==saves[idx].second.road.hp and g.hp<g.maximum)
				var h=g.hp
				var drinks=g.bottles
				key(KEY_Q)
				check("Potion locked on reload",g.hp==h and g.bottles==drinks)
				r.taint=.03
				g._process(.04)
				key(KEY_Q)
				check("First frame after expiry",r.taint==0. and g.hp>h and g.bottles==drinks-1)
			if r.step==r.END: check("Plan restored",g.paused=="guards" and r.hits==3 and r.spent==1)
			g.queue_free()
			await process_frame
		check("Seven stable checkpoints",saves.size()==7)
	else: check("All market views",shots.size()>=13)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func F_region(p): return g.F.region(p)>=42

func drive_ring(imported:bool):
	g=game()
	if imported:
		var old=ProjectSettings.globalize_path("res://tools/temp/second-test-checks.json")
		var data=FileAccess.get_file_as_bytes(old)
		g.resume_previous(old)
		check("Read previous shelter",g.paused=="forward" and g.level==10 and g.kills==20)
		key(KEY_E)
		check("Original unchanged",FileAccess.get_file_as_bytes(old)==data)
	else:
		key(KEY_ESCAPE)
		key(KEY_U)
	var r=g.second.road
	check("Entry",g.stage==9 and g.second.step==g.second.SCOUT and g.level==10 and g.opened==12 and g.second.mana==26.)
	var last=-1
	var wait=0.
	var left=g.remaining
	var done=false
	for t in 2100:
		if g.dead>0: break
		if last!=r.step:
			last=r.step
			print("STATE ",last," ",g.p," t ",snapped(g.time,.1)," hp ",g.hp," shots ",r.hits," mana ",g.second.mana)
		if g.retry_data.has("second") and g.retry_data.second.has("road"):
			var current=int(g.retry_data.second.road.step)
			if not saves.has(current):
				saves[current]=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
		if g.paused!="":
			if visual: await capture("Ring-"+g.paused)
			if g.paused=="guards":
				done=r.step==r.END
				if done: saves[r.END]=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
				break
			key(KEY_E)
			continue
		if visual:
			if r.step==r.DICE and g.p.x>=857: await capture("Dice")
			if r.step==r.VOLLEY and g.time>2.4: await capture("Consultants")
			if r.step==r.PRACTICE and g.swing>.23 and g.swing<.32: await capture("TrainingSling")
			if r.step==r.CONTACT: await capture("North")
			if r.step==r.SOUTH and g.p.x>892: await capture("Sickness")
			if r.step==r.STAND and g.swing>.23: await capture("Volley")
			if r.step==r.FIRE and r.fire<63: await capture("TestBurn")
			if r.step==r.LOOK and g.p.x>=921.5: await capture("FillingRoom")
		if g.prompt()!="":
			key(KEY_E)
			continue
		g.click_move=g.goal()
		match r.step:
			r.VOLLEY:
				g.click_move=null
				if not imported: key(KEY_C)
			r.RAISE:
				g.click_move=null
				key(KEY_C)
			r.PRACTICE,r.STAND:
				g.click_move=null
				if r.step==r.PRACTICE and imported and wait<20.6: wait+=.04
				else: key(KEY_F)
			r.CONTACT:
				if g.p.distance_to(g.goal())<1.68:
					g.click_move=null
					key(KEY_F)
			r.BURN,r.FIRE:
				g.click_move=null
				key(KEY_1)
		if r.taint>0 and t%40==0:
			var old=g.bottles
			key(KEY_Q)
			if g.bottles!=old: failures+=1
		g._process(.04)
		if t%17==0: await process_frame
		if t%250==249: print("TRAVEL ",g.p," dest ",g.goal()," step ",r.step," next ",g.F.route(g.p,g.goal()))
	print("RING ",imported," done ",done," t ",g.time," hp ",g.hp," reanimated ",r.count," hits ",r.hits," taint ",r.taint," remaining ",g.remaining)
	check("Guards reached",done and g.level==10 and g.kills==(28 if imported else 8))
	check("Filling crew out of combat",r.world.crew.size()==40 and g.units.is_empty())
	check("Practice and timeout",r.hits==3 and r.count==(4 if imported else 3))
	check("One jug and clean floor",r.spent==1 and r.remains.is_empty() and r.stones.is_empty())
	check("Accelerated time and healing block",left-g.remaining>3675 and r.taint>130 and r.taint<225)
	g.queue_free()
	await process_frame
