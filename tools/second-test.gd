extends "res://tools/training-test.gd"
func run():
	seed(3031)
	visual=DisplayServer.get_name()!="headless"
	await trip(true)
	if not visual:
		await trip(false)
		for n in saves:
			g=game()
			g.clear_units()
			g.retry_data=JSON.parse_string(JSON.stringify(saves[n]))
			g.restore()
			var s=g.second
			for i in 3: g._process(.03)
			check("Restore step %d"%n,g.stage==9 and s.step==n and g.hero.rig.bracer.visible and g.F.region(g.p)>=36 and g.safe==(n>=s.POST))
			if n==s.END: check("Clock retained",s.first_closed and g.remaining>518300 and g.paused=="forward")
			if n==s.TRACE:
				g.started=true
				g.remaining=.02
				g._process(.04)
				check("On Floor Two when Floor One expires",s.first_closed and g.dead==0 and g.remaining>518300.)
			g.queue_free()
			await process_frame
		check("Nine Floor Two checkpoints",saves.size()==9)
	else: check("Captured all key beats",shots.size()>=12)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func trip(quick:bool):
	g=game()
	key(KEY_ESCAPE)
	key(KEY_L)
	var s=g.second
	check("Second floor shortcut",g.stage==9 and g.level==10 and g.boxes==1 and g.coal==2995 and g.remaining==7200.)
	var prev=-1
	var visited=[]
	var finished=false
	var minhp=g.hp
	var wait=0.
	for i in 4500:
		if g.dead>0: break
		if s.step!=prev:
			prev=s.step
			visited.append(prev)
			print("STEP ",prev," t ",snapped(g.time,.1)," hp ",g.hp," pos ",g.p," kills ",g.kills," fed ",s.fed)
			if s.step==s.BOOK: check("Opened boxes once",g.opened==12 and g.boxes==0)
			if s.step==s.SCREEN: check("New timer",g.remaining==518400.)
		if quick and g.retry_data.has("second") and not saves.has(g.retry_data.second.step):
			var copy=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
			saves[int(copy.second.step)]=copy
		if g.paused!="":
			if visual: await capture("Two-"+g.paused)
			if g.paused=="forward":
				finished=true
				break
			key(KEY_E)
			continue
		if visual:
			if s.step==s.TRACE and g.prompt()!="": await capture("SecondFloor")
			if s.step==s.FEED and g.kills>1: await capture("Grubs")
			if s.step==s.PACK and g.p.x>744.3: await capture("Dingoes")
			if s.step==s.HORRORS and g.p.x>763: await capture("MindHorrors")
			if s.step==s.POST and g.p.x>803: await capture("Shelter")
			if s.step==s.ARRIVAL and g.p.y<89: await capture("Mailbox")
			if s.step==s.RULES: await capture("NewClock")
		if g.prompt()!="" and (s.step!=s.FEED or quick):
			key(KEY_E)
			continue
		var dest=g.goal()
		if s.hunting():
			var enemy=g.nearest(g.p,9.)
			if s.step==s.FEED and not quick and g.kills>0 and wait<4.:
				wait+=.04
				dest=null
			elif enemy!=null:
				var dist=g.p.distance_to(enemy.pos)
				if i%5==0:
					key(KEY_C)
					if s.step==s.FEED and quick and dist<3.9: key(KEY_2)
					if dist<2.25 and s.step!=s.PACK: key(KEY_F)
					if s.step==s.HORRORS and dist<3.5: key(KEY_2)
				if dist<1.47: dest=null
		if g.hp<95: key(KEY_Q)
		minhp=minf(minhp,g.hp)
		g.click_move=dest
		g._process(.04)
		if i%16==0: await process_frame
		if i%400==399: print("TRAVEL ",g.p," -> ",dest," enemies ",g.units.size()," step ",s.step," mana ",s.mana)
	print("SECOND ",quick," t ",g.time," HP ",minhp," fed ",s.fed," cleared ",s.cleaned," pulses ",s.psionic_hits," visited ",visited)
	check("Chapter 31 reached",finished and g.dead==0 and g.level==10)
	check("Two pelts and 8 jellies",s.pelt==2 and g.kills==20 and s.wave==2)
	check("Grubs still spawn",s.bred==6 and s.cleaned+s.fed==12 and s.bodies.is_empty())
	check("Cleanup changes growth",s.fed==0 if quick else s.fed>0)
	g.queue_free()
	await process_frame
