extends "res://tools/training-test.gd"
const Driver=preload("res://tools/piper-driver.gd")
func run():
	seed(333435)
	visual=DisplayServer.get_name()!="headless"
	await attempt(false)
	if not visual and failures==0:
		await attempt(true)
		for idx in saves:
			g=game()
			# Replaying a panel may now start Chapter 36. Preserve the visitor
			# snapshot used as the previous version's input by flight-input.gd.
			g.SAVE=ProjectSettings.globalize_path("res://tools/temp/raid-replay-checks.json")
			g.clear_units()
			var data=saves[idx]
			g.retry_data=JSON.parse_string(JSON.stringify(data))
			g.restore()
			var a=g.second.road.raid
			check("Restore raid %d"%idx,a.active and a.step==idx and g.F.region(g.p)>=46 and g.hp==data.second.road.hp and g.level==data.level and a.full==data.second.road.raid.full and a.gold==data.second.road.raid.gold and g.second.mana==data.second.mana)
			if idx==a.GUARD: check("Two exits on reload",a.guarding() and a.w.crew.is_empty() and a.r.spent==3)
			if idx==a.BIKE:
				check("Craft ready",a.full==60 and a.material_count==2 and a.gate.visible and a.kit.visible and g.units.size()==3)
			if idx==a.BRACE:
				check("Only surviving consultants",g.units.size()==data.second.road.raid.alive.size() and a.wave==2)
				check("Potion effects",a.immunity>0. and a.r.taint>0 and a.full==59 and a.material_count==1)
				var old=g.bottles
				key(KEY_Q)
				check("No healing from immunity",g.bottles==old)
				for t in 300:
					if a.step==a.RUN or g.dead>0: break
					Driver.drive(g,t)
				check("Restart into courier",a.step==a.RUN and a.full==58)
				g.click_move=a.WALL+Vector2(2,-2)
				for t in 140:
					g._process(.04)
					if g.dead>0: break
				check("No cover is fatal",g.dead>0. and g.retry_data.second.road.raid.full==59)
			if idx==a.WAKE: check("No second blast",g.hp==1 and a.bench.visible and not a.gate.visible and a.full==58)
			if idx==a.VISIT:
				check("Guild persisted",g.safe and g.paused=="visitor" and not a.chest.visible and a.water.visible)
				var opened=g.opened
				key(KEY_E)
				key(KEY_E)
				check("No repeated reward",g.opened==opened and a.armor==1)
			g.queue_free()
			await process_frame
		check("All stable saves",saves.size()==preload("res://scripts/piper.gd").STABLE.size())
		var visitor=JSON.parse_string(FileAccess.get_file_as_string("res://tools/temp/piper-test-checks.json"))
		check("Visitor fixture ends before outreach",visitor.second.road.raid.step==preload("res://scripts/piper.gd").VISIT and not visitor.second.road.raid.has("flight"))
	if visual: check("Views",shots.size()>=18)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func attempt(imported):
	g=game()
	if imported:
		var path=ProjectSettings.globalize_path("res://tools/temp/revup-test-checks.json")
		var original=FileAccess.get_file_as_bytes(path)
		g.resume_previous(path)
		check("v7 untouched",FileAccess.get_file_as_bytes(path)==original and g.hp==169. and g.second.road.taint>200.)
	else:
		g.panel("start")
		key(KEY_P)
	check("Lookout",g.paused=="guards" and g.level==10)
	key(KEY_E)
	var a=g.second.road.raid
	var last=-1
	var done=false
	var initial=g.kills
	var minimum=g.hp
	for t in 3000:
		if g.dead>0.: break
		if a.step!=last:
			last=a.step
			print("STATE ",last," ",a.task()," ",g.p," hp ",g.hp," t ",snapped(g.time,.1)," mana ",snapped(g.second.mana,.1))
			if last==a.CHARM:
				check("Jump cost and cooldown",g.second.mana<6.1 and a.jump_cd>17999. and a.w.crew.size()==40)
				key(KEY_C)
				check("No repeat cast",g.second.mana>=6.)
			if last==a.GUARD: check("Two lit jugs",a.blasts==2 and a.r.spent==3 and a.w.crew.is_empty() and g.level==10)
			if last==a.SPOILS: check("Level after leap",g.level==11 and g.kills==initial+42 and a.hits==3)
			if last==a.LEAVE: check("Loot counts",a.gold==50 and a.material_count==2 and a.full==60 and not a.bench.visible)
			if last in [a.MIX,a.WAKE]:
				var original=g.p
				g.click_move=g.p+Vector2.LEFT*4.
				g._process(.04)
				check("Hold position %d"%last,g.p==original)
				g.click_move=null
			if last==a.RAISE: check("Spray blocked",a.mist and a.immunity>0 and a.r.taint>0.)
			if last==a.WAKE: check("Behind the table",a.cover and g.hp==1 and g.units.is_empty() and a.r.stones.is_empty() and a.full==58)
			if last in a.STABLE and not saves.has(last):
				saves[last]=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
		if g.paused!="":
			if visual: await capture("Raid-"+g.paused)
			if g.paused=="visitor":
				done=true
				break
		elif visual:
			if a.step==a.CHARM and a.age<.5:
				g._process(.04)
				continue
			if a.step==a.LURE and a.age>1.65: await capture("Pursuit")
			if a.step==a.THROW and a.blasts==1 and a.tracer: await capture("Fireline")
			if a.step==a.LEAP and a.age>.42: await capture("Catch")
			if a.step==a.BREAK and a.age>.72: await capture("Sundered")
			if a.step==a.STOCK and g.p.x>928: await capture("Workshop")
			if a.step==a.BIKE and a.warning: await capture("Impact")
			if a.step==a.MIX and a.age>.7: await capture("Pedal")
			if a.step==a.RUN and a.age>1.1: await capture("Courier")
			if a.step==a.MAP: await capture("Still")
			if a.step==a.EAST and g.p.x<939: await capture("Convergence")
			if a.step==a.DESK and g.p.x>995: await capture("Guild")
			if a.step==a.LEAVE:
				key(KEY_I)
				await capture("RaidGear")
				key(KEY_I)
		minimum=minf(minimum,g.hp) if a.step<a.RUN else minimum
		Driver.drive(g,t,7 if imported else 3,imported)
		if t%20==0: await process_frame
		if t%400==399: print("PATH ",g.p," to ",g.goal()," via ",g.F.route(g.p,g.goal()))
	print("RAID imported=",imported," end=",done," t=",g.time," hp=",g.hp," low=",minimum," slams=",a.slams," avoided=",a.misses," casts=",a.cast_count," gain=",g.kills-initial)
	check("Journey complete",done and g.level==11 and a.step==a.VISIT and a.armor==1 and a.full==58 and a.material_count==1 and a.cast_count>0)
	g.queue_free()
	await process_frame
