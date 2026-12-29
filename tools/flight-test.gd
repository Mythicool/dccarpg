extends "res://tools/training-test.gd"
const Driver=preload("res://tools/flight-driver.gd")
func run():
	visual=DisplayServer.get_name()!="headless"
	seed(363738)
	await route(true)
	if not visual and failures==0:
		await route(false)
		await restore_all()
	check("Chapters 36–39",saves.size()==26)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func route(burn):
	g=game()
	g.panel("start")
	if visual: await capture("Departure")
	key(KEY_J)
	var a=g.second.road.raid
	var f=a.flight
	check("Visitor shortcut",g.paused=="visitor" and g.level==11 and a.full==58)
	key(KEY_E)
	var seen=-1
	var last_key=""
	var t0=0
	var baseline=g.opened
	for t in 4500:
		if f.step!=seen:
			seen=f.step
			t0=t
			print("  STEP ",seen," ",f.task()," ",g.p," time=",snapped(g.time,.1)," hp=",g.hp," cleared=",f.cleared)
		var stamp=str(f.step,"/",f.cleared)
		if f.step in f.STABLE and stamp!=last_key:
			saves[stamp]=g.retry_data.duplicate(true)
			last_key=stamp
			check("Committed "+stamp,g.retry_data.second.road.raid.flight.step==f.step and g.F.legal(g.p,.3,false,false))
		if g.dead>0. or t-t0>600:
			print("STALLED ",f.task()," p=",g.p," goal=",g.goal()," nav=",g.F.route(g.p,g.goal())," prompt=",g.prompt()," front=",f.front," panel=",g.paused," nose=",f.nose)
			break
		if visual:
			if f.talking() and f.line==1:
				for i in 18: g._process(.04)
				await capture("Outreach")
			if f.step==f.CLEAR and f.cleared==0 and f.age>.05: await capture("Spill")
			if f.step==f.ESCORT and f.cleared==4 and f.age>1.: await capture("Train")
			if f.step==f.SPRINT and f.impact>.25: await capture("RunEast")
			if f.step==f.HOLD and f.age>2.39: await capture("Dome")
			if f.step==f.FLIP and f.age>.85: await capture("Gravity")
			if f.step==f.RESCUE: await capture("Rescue")
			if f.step==f.TV and g.p.x>1073.: await capture("Diner")
			if f.step==f.WAVE and f.age>1.4: await capture("Pounding")
			if g.paused=="scratch": await capture("Tickets")
		if g.paused=="workshop":
			if visual:
				await capture("Tools")
				key(KEY_E)
				key(KEY_I)
				await capture("Ledger")
			break
		Driver.drive(g,t,burn,4 if burn else 9)
		if t%50==0: await process_frame
	check("Reached work area",f.step==f.END and g.safe and f.inventory.weights==1)
	check("Rescue ledger",g.bottles==1 and f.inventory.fog==0 and a.gold==50 and a.material_count==1 and a.full==(54 if burn else 57))
	check("Both platinum boxes exactly once",f.inventory.tickets==2 and g.opened==baseline+2)
	check("Clock and cooldown",f.cooldown>104400 and f.cooldown<=108000 and g.remaining<=417600. and g.remaining>417000.)
	print("SUMMARY burn=",burn," time=",g.time," hits=",f.hits," stomps=",f.stomps," throws=",f.throws," saved=",saves.size())
	g.queue_free()
	await process_frame

func restore_all():
	for stamp in saves:
		g=game()
		g.SAVE=ProjectSettings.globalize_path("res://tools/temp/flight-replay-checks.json")
		g.clear_units()
		g.retry_data=JSON.parse_string(JSON.stringify(saves[stamp]))
		check("Valid save "+stamp,g.valid_save(g.retry_data))
		g.restore()
		var a=g.second.road.raid
		var f=a.flight
		var old=saves[stamp].second.road.raid.flight
		check("Restore "+stamp,f.active and f.step==old.step and f.cleared==old.cleared and g.p.distance_to(Vector2(old.x,old.z))<.01 and g.hp==saves[stamp].second.road.hp and a.full==saves[stamp].second.road.raid.full and g.bottles==saves[stamp].second.bottles and f.inventory==old.inventory and is_equal_approx(f.cooldown,old.cooldown) and is_equal_approx(f.shell,old.shell))
		if f.step==f.PANIC:
			key(KEY_C)
			for t in 120: g._process(.04)
			check("Idle chase is lethal",g.paused=="lost" and g.retry_data.second.road.raid.flight.inventory.fog==1)
		elif f.step==f.RESCUE:
			var charged=f.cooldown
			key(KEY_2)
			key(KEY_Q)
			key(KEY_Q)
			check("One shot and last potion held",f.cooldown==charged and g.bottles>=1)
			for t in 380: g._process(.04)
			check("Cannot wait forever after the flip",g.dead>0 and g.retry_data.second.road.raid.flight.shell>10.)
		elif f.step==f.CARRY:
			check("Rescue paid once",g.bottles==1 and f.carried)
			for t in 100:
				if f.step==f.RETURN: break
				Driver.drive(g,t)
			check("Door still reachable",f.step==f.RETURN and g.bottles==1)
		elif f.step==f.SEAL:
			var before=a.full
			key(KEY_1)
			# Eight meters of approach at 1.54 m/s, then the one-second loss transition.
			for t in 165: g._process(.04)
			check("Cannot double throw or idle at the door",a.full==before and g.paused=="lost")
		elif f.step==f.BOXES:
			key(KEY_E)
			key(KEY_ESCAPE)
			check("Scratch panel dismiss",g.paused=="" and f.inventory.tickets==0 and g.opened==saves[stamp].opened)
		elif f.step==f.END:
			var invalid=g.retry_data.duplicate(true)
			invalid.second.road.raid.flight.inventory.erase("tickets")
			check("Partial ledger rejected",not g.valid_save(invalid))
			key(KEY_E)
			g.p=f.TOOLS
			key(KEY_E)
			key(KEY_E)
			check("No repeated award",g.opened==saves[stamp].opened and f.inventory.tickets==2 and f.step==f.END)
		g.queue_free()
		await process_frame
	var release=JSON.parse_string(FileAccess.get_file_as_string("res://tools/temp/flight-test-checks.json"))
	var final_step=preload("res://scripts/flight.gd").END
	check("Release probe uses the workshop",release.second.road.raid.flight.step==final_step and release.second.road.raid.flight.inventory.tickets==2)
