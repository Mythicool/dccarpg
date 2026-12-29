extends "res://tools/training-test.gd"
const Driver=preload("res://tools/escape-driver.gd")
var fixture:String
var source_bytes:PackedByteArray
var scratch:String

func run():
	visual=DisplayServer.get_name()!="headless"
	seed(4031)
	scratch=ProjectSettings.globalize_path("res://tools/temp/ch40-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(scratch)
	fixture=scratch.path_join("first_floor_v9.json")
	source_bytes=FileAccess.get_file_as_bytes("res://tools/temp/flight-test-checks.json")
	var file=FileAccess.open(fixture,FileAccess.WRITE)
	file.store_buffer(source_bytes)
	file.close()
	await route(true)
	if not visual and failures==0:
		await route(false)
		await replays()
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func route(steer:bool):
	g=game()
	if steer: g.SAVE=scratch.path_join("first_floor_v11.json")
	g.panel("start")
	if visual: await capture("Start40")
	key(KEY_R if steer else KEY_K)
	var a=g.second.road.raid
	var f=a.flight
	var e=f.escape
	check("Open workshop",g.paused=="workshop" and f.step==f.END and not e.active)
	if steer: check("R prefers v9 and keeps source intact",g.previous()==fixture and FileAccess.get_file_as_bytes(fixture)==source_bytes)
	var original=[g.kills,g.xp,g.opened,a.gold,a.material_count,f.inventory.tickets]
	var before=a.full
	key(KEY_ESCAPE)
	check("Dismiss the panel",g.paused=="" and not e.active)
	g.p=f.TOOLS
	key(KEY_E)
	key(KEY_E)
	check("Begin once",e.active and e.state==e.TEST and f.inventory.weights==1)
	var prev=-1
	var start=-1
	for t in 2700:
		if e.state!=prev:
			print("STEP ",e.state," ",e.task()," pos ",g.p," time ",snapped(g.time,.01)," hp ",g.hp," mana ",g.second.mana)
			prev=e.state
			start=t
			if e.state in e.STABLE:
				var state=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
				if steer: saves[e.state]=state
				check("Valid checkpoint "+e.task(),g.valid_save(state) and state.second.road.raid.flight.escape.state==e.state)
			if e.state==e.CAST: check("Jump spends 20 MP once",is_equal_approx(e.delay,9.96) and g.second.mana<6.1 and a.jump_cd>17999.)
			if e.state==e.FALL: check("Ten seconds, 500 feet",absf(e.jump_origin.distance_to(g.p)-152.4)<.01 and absf(a.jump_cd-17990.)<.06)
		if g.dead>0. or t-start>520:
			print("STALL ",e.task()," p ",g.p," goal ",g.goal()," prompt ",g.prompt()," age ",e.age," safe ",g.safe," paused ",g.paused)
			break
		if visual:
			if e.state==e.WATCH and e.age>88.4: await capture("DoorTest")
			if e.state==e.READY and g.p.x<1072.: await capture("BombChicken")
			if e.state==e.TRIGGER and e.age>.51: await capture("BabyUno")
			if e.state==e.GRAVITY and e.age>.97: await capture("Reversal")
			if e.state==e.BROOD and g.p.x>1210. and g.p.x<1214.: await capture("GrubRun")
			if e.ruptured and e.state==e.BROOD and g.p.x>1288.: await capture("Hatch")
			if e.state==e.BAIL and g.p.x>=1339.: await capture("Bail")
			if e.state==e.CRASH and e.age>.67: await capture("EmptyChopper")
			if e.state==e.FUSE and e.age>7.8: await capture("StairTrap")
			if e.state==e.FALL and e.age>.98: await capture("Dissolve")
		if g.paused=="stairs_clear":
			if visual: await capture("Clear")
			break
		Driver.drive(g,t,steer,5 if steer else 9)
		if t%60==0: await process_frame
	if visual: check("All twelve key moments captured",shots.size()==12)
	check("Remaining pupae for the cleanup",e.road.clutch.filter(func(m): return m.sleeping.visible).size()==3)
	check("Sent all-clear",g.paused=="stairs_clear" and e.state==e.END and not e.visible_threat())
	check("Two achievements and zero kill or XP",e.achievement_count==2 and original==[g.kills,g.xp,g.opened,a.gold,a.material_count,f.inventory.tickets])
	check("One jug spent, weights installed",a.full==before-1 and f.inventory.weights==0)
	check("Lost bike, ruptured nests, chain and oil",not e.road.tow.visible and e.oil and e.ruptured and e.chain)
	check("Steering changes contacts",e.hits==(0 if steer else 3))
	check("Previous build remains unchanged",FileAccess.get_file_as_bytes(fixture)==source_bytes)
	print("SUMMARY steer=",steer," hits=",e.hits," hp=",g.hp," t=",g.time," saves=",saves.size())
	g.queue_free()
	await process_frame

func replays():
	for n in saves:
		g=game()
		g.SAVE=scratch.path_join("replay.json")
		g.clear_units()
		g.retry_data=saves[n].duplicate(true)
		g.restore()
		var f=g.second.road.raid.flight
		var e=f.escape
		g.pose_all(0.)
		check("Restore "+e.task(),e.state==n and g.p==Vector2(saves[n].second.road.raid.flight.x,saves[n].second.road.raid.flight.z) and f.inventory.tickets==2)
		check("Rig visible "+e.task(),e.road.tow.visible==(n in [e.READY,e.UNO,e.BREACH]))
		if n==e.TEST:
			g.click_move=Vector2(1081.7,99.6)
			for t in 22: g._process(.04)
			check("Booth collision stops a walk",g.p.y<98.)
			for t in 130:
				g.click_move=g.goal()
				if g.prompt()!="": break
				g._process(.04)
			key(KEY_E)
			var left=g.remaining
			for t in 1799: g._process(.05)
			check("No early return",e.state==e.WATCH and f.world.threshold.visible and e.visible_threat())
			for t in 3: g._process(.05)
			check("Full test uses ninety seconds",e.state==e.BUILD and absf(left-g.remaining-90.)<.16)
		if n==e.READY:
			var before=f.a.full
			f.a.jump_cd=150.
			g.click_move=g.goal()
			for t in 110:
				if g.prompt()!="": break
				g._process(.04)
			var clock=g.remaining
			key(KEY_E)
			check("Wait out imported cooldown before opening",e.state==e.READY and f.a.jump_cd==0 and g.remaining<clock-145. and f.a.full==before)
		if n==e.UNO:
			var original=g.p
			key(KEY_I)
			g._process(.04)
			check("Inventory freezes mounted state",g.paused=="bag" and g.p==original)
			key(KEY_I)
			key(KEY_SPACE)
			key(KEY_2)
			key(KEY_C)
			check("No shortcuts around the launcher",e.state==e.UNO and not e.oil and not e.chain and not e.ruptured)
		if n in [e.UNO,e.BREACH,e.LURE]:
			for t in 320:
				g._process(.05)
				if g.paused=="lost": break
			check("Passive failure rewinds "+e.task(),g.paused=="lost" and g.retry_data.second.road.raid.flight.escape.state==n)
		if n==e.RADIO:
			g.click_move=g.p+Vector2(-5.,-4.)
			for t in 36: g._process(.04)
			check("Walked after landing",g.p.distance_to(e.landing)>4.)
			key(KEY_C)
			check("In-memory landing checkpoint also validates",g.valid_save(g.retry_data))
			check("Signal away from landing keeps a valid save",g.valid_save(JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))) and g.paused=="stairs_clear" and g.retry_data.second.road.raid.flight.x==e.landing.x)
		if n==e.END:
			key(KEY_E)
			check("Continue from the landing without repeating rewards",e.next.active and e.next.state==0 and e.achievement_count==2 and g.kills==saves[n].kills)
		g.queue_free()
		await process_frame
	check("All stable stages",saves.size()==8)
	g=game()
	g.SAVE=scratch.path_join("late.json")
	g.clear_units()
	g.retry_data=saves[preload("res://scripts/escape.gd").LURE].duplicate(true)
	g.restore()
	var e=g.second.road.raid.flight.escape
	g.click_move=g.goal()
	for t in 30:
		if g.prompt()!="": break
		g._process(.04)
	var mana=g.second.mana
	key(KEY_C)
	key(KEY_C)
	check("Cannot spend jump mana twice",e.state==e.CAST and g.second.mana==mana-20. and e.delay==10.)
	for t in 220: g._process(.04)
	check("Missed fuse rewinds mana and cooldown",g.paused=="lost" and g.retry_data.second.mana>=20. and g.retry_data.second.road.raid.jump==0.)
	g.queue_free()
	await process_frame
