extends SceneTree
# Only drive player actions. No teleports, changes to combat stats or forced spawns.
const FarewellDriver=preload("res://tools/farewell-driver.gd")
var g
var failures:=0

func _initialize():
	call_deferred("run")

func run():
	if "--from-23" in OS.get_cmdline_user_args():
		await simulate("camp",1,false,232335)
		print("RESULT ",failures," failed Chapter 23 scenarios")
		quit(1 if failures else 0)
		return
	await simulate("expert",-1,false,48392)
	await simulate("regular",1,true,7626)
	await simulate("novice",-1,false,1257)
	await simulate("passive",1,false,7323)
	print("RESULT ",failures," failed scenarios")
	quit(1 if failures else 0)

func simulate(style:String,lane:int,bike:bool,number:int):
	seed(number)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	g.auto_test=style!="camp"
	g.started=true
	g.fx.quiet=true
	var phase=""
	var trade_done=false
	var bombs=0
	var volleys=0
	var reached=false
	var reached_story=false
	var split=0.
	var visits=[]
	var lowest=140.
	var min_hp=999.
	var reacted=0.
	var did_ride=false
	var lost=false
	var logs=0
	if style=="camp":
		g.panel("start")
		var event=InputEventKey.new()
		event.keycode=KEY_E
		event.pressed=true
		g._input(event)
		g.auto_test=true
		if g.stage!=7 or g.level!=8 or g.kills!=0: failures+=1
	for t in 18000:
		var state=str(g.stage)+"/"+str(g.district.section)
		if state!=phase:
			print(style," phase ",state," time ",snapped(g.time,.1)," hp ",g.hp," p ",g.p," kills ",g.kills)
			phase=state
			visits.append(state)
		if g.dead>0:
			lost=true
			break
		if g.paused=="trade":
			g.menu_action(0)
			trade_done=true
		if g.paused=="chapter":
			reached_story=g.cookie and g.level==8 and g.retry_data.get("stage")==4 and g.opened>0
			split=g.time
			if style=="regular":
				g.menu_action(0)
				if g.stage!=6 or not g.hero.rig.padL.visible or g.mod!="" or g.raptor.visible: failures+=1
				continue
			if style!="expert": break
			g.menu_action(2)
			g.menu_action(6)
		if g.stage==6:
			var road=g.east
			if g.paused=="ending":
				reached=road.step==road.END and road.tracked and road.rigged and g.retry_data.east.step==road.END
				if not reached: break
				reached=false
				g.menu_action(0)
				if g.stage!=7 or g.coal!=2995 or g.level!=8 or g.kills<11: failures+=1
				continue
			if g.paused!="":
				match g.paused:
					"evidence": g.menu_action(2)
					"camp": g.menu_action(1 if road.topics==0 else 2 if road.topics==1 else 0)
					_: g.menu_action(0)
				continue
			if g.prompt()!="":
				g.interaction()
				continue
			g.click_move=g.goal()
			if t%8==0:
				if g.hp<95: g.cast(4)
				if g.riding:
					if g.engine_warning and g.engine_time<1.2: g.cast(g.engine_warning)
				elif road.step in [road.RATS,road.AMBUSH]:
					g.drink_iron()
					g.command_donut()
					var target=g.nearest(g.p,6.)
					if target!=null:
						g.aim_override=target.pos
						if target.pos.distance_to(g.p)<2.2: g.cast(0)
						else: g.cast(1)
			g._process(.04)
			if t%12==0: await process_frame
			continue
		if g.stage==7:
			var r=g.training
			if g.paused=="ready":
				reached=g.level==9 and r.step==r.READY and g.opened>=8 and g.kills>=(32 if style=="camp" else 44) and not g.raptor.visible
				if not reached: break
				reached=false
				g.menu_action(0)
				if g.stage!=8 or g.paused!="episode": failures+=1
				continue
			if g.paused!="":
				g.menu_action(2 if g.paused=="lesson" else 0)
				continue
			if g.prompt()!="":
				g.interaction()
				continue
			g.click_move=g.goal()
			if t%7==0:
				if g.hp<96: g.cast(4)
				g.command_donut()
				if r.step==r.LOCKED and g.p.x>367: r.special()
				if r.step in [r.SWING,r.FINISH] and g.p.distance_to(g.goal())<2: g.cast(0)
				if r.hunting():
					var target=g.nearest(g.p,8.)
					if target!=null:
						g.aim_override=target.pos
						if target.pos.distance_to(g.p)<3.: g.cast(2)
						if target.pos.distance_to(g.p)<2.3: g.cast(0)
						elif not r.in_gym(): g.cast(1)
			g._process(.04)
			if t%15==0: await process_frame
			continue
		if g.stage==8:
			var b=g.borough
			if g.paused=="return":
				reached=b.field and g.level==10 and g.kills>=(42 if style=="camp" else 100) and g.opened>=8 and b.replay==1 and g.retry_data.borough.step==b.END
				if not reached: break
				reached=false
				g.menu_action(0)
				if g.stage!=9 or g.level!=10 or g.boxes!=1: failures+=1
				continue
			if g.paused!="":
				g.menu_action(1 if g.paused=="show" else 0)
				continue
			if g.prompt()!="":
				g.interaction()
				continue
			g.click_move=g.goal()
			if b.step==b.THRUST:
				g.cast(0)
				g.command_donut()
			elif b.step==b.SPLIT:
				var distance=g.p.distance_to(g.goal())
				if distance<1.6: g.click_move=null
				if t%6==0:
					g.command_donut()
					if distance<3.6: g.cast(2)
					if distance<2.32: g.cast(0)
			if g.hp<91: g.cast(4)
			g._process(.04)
			if t%15==0: await process_frame
			continue
		if g.stage==9:
			var s=g.second
			if g.paused=="forward":
				reached=g.level==10 and g.kills>=(62 if style=="camp" else 120) and g.opened>=12 and s.first_closed and g.retry_data.second.step==s.END
				if not reached: break
				reached=false
				g.menu_action(0)
				continue
			if s.step==s.SCOUT:
				var market=s.road
				if market.raid.active:
					var a=market.raid
					if a.flight.active:
						var f=a.flight
						if f.escape.active:
							var e=f.escape
							if e.next.active:
								if g.paused=="cold_open":
									reached=FarewellDriver.complete(g)
									print("    Chapter 41   ",style,"   HP ",g.hp,"  clocks ",g.remaining," / ",a.jump_cd," / ",f.cooldown,"  loot ",e.next.loot,"  tickets ",f.inventory.tickets)
									break
								FarewellDriver.drive(g,t,style=="camp",5 if style=="camp" else 8)
								if t%15==0: await process_frame
								continue
							if g.paused=="stairs_clear":
								reached=g.level==11 and e.state==e.END and e.achievement_count==2 and f.inventory.tickets==2 and a.gold==50 and a.material_count==1 and g.retry_data.second.road.raid.flight.escape.state==e.END
								print("    Chapter 40   ",style,"   jugs ",a.full,"  HP ",g.hp,"  clocks ",g.remaining," / ",f.cooldown," contact ",e.hits)
								if not reached: break
								reached=false
								g.menu_action(0)
								if not e.next.active: break
								continue
							preload("res://tools/escape-driver.gd").drive(g,t,style=="camp")
							if t%15==0: await process_frame
							continue
						if g.paused=="workshop":
							reached=g.level==11 and f.step==f.END and f.inventory.tickets==2 and a.gold==50 and a.material_count==1 and g.retry_data.second.road.raid.flight.step==f.END
							print("    Chapter 39   ",style,"   jugs ",a.full,"  HP ",g.hp,"  clocks ",g.remaining," / ",f.cooldown)
							if not reached: break
							reached=false
						preload("res://tools/flight-driver.gd").drive(g,t,style=="camp")
						if t%15==0: await process_frame
						continue
					if g.paused=="visitor":
						if not (g.level==11 and a.armor==1 and a.full==58 and g.kills>=(112 if style=="camp" else 170) and a.step==a.VISIT and g.retry_data.second.road.raid.step==a.VISIT): break
						g.menu_action(0)
						continue
					preload("res://tools/piper-driver.gd").drive(g,t,4,style=="camp")
					if t%15==0: await process_frame
					continue
				if g.paused=="guards":
					if g.kills<(70 if style=="camp" else 128) or market.hits!=3 or market.spent!=1 or g.retry_data.second.road.step!=market.END: break
					g.menu_action(0)
					continue
				if g.paused!="":
					g.menu_action(0)
					continue
				if g.prompt()!="":
					g.interaction()
					continue
				g.click_move=g.goal()
				match market.step:
					market.VOLLEY,market.RAISE:
						g.click_move=null
						if t%6==0: g.command_donut()
					market.PRACTICE,market.STAND:
						g.click_move=null
						if t%5==0: g.cast(0)
					market.CONTACT:
						if g.p.distance_to(g.goal())<1.7:
							g.click_move=null
							g.cast(0)
					market.BURN,market.FIRE:
						g.click_move=null
						g.cast(1)
				g._process(.04)
				if t%15==0: await process_frame
				continue
			if g.paused!="":
				g.menu_action(0)
				continue
			if g.prompt()!="":
				g.interaction()
				continue
			g.click_move=g.goal()
			if s.hunting():
				var enemy=g.nearest(g.p,9.)
				if enemy!=null:
					var dist=g.p.distance_to(enemy.pos)
					if dist<1.47: g.click_move=null
					if t%5==0:
						g.command_donut()
						if dist<3.9 and s.step!=s.PACK: g.cast(2)
						if dist<2.25 and s.step!=s.PACK: g.cast(0)
			if g.hp<95: g.cast(4)
			g._process(.04)
			if t%15==0: await process_frame
			continue
		if g.paused=="won":
			reached=true
			break
		if g.prompt()!="" and not g.prompt().begins_with("Rest"):
			g.interaction()
		if g.paused!="": continue
		var dest=g.goal()
		if g.stage==4 and not g.arena: dest=Vector2(0,-18)
		if g.stage==2 and g.district.section==-1 and bike:
			if not g.riding: g.toggle_bike()
			if g.riding:
				did_ride=true
				if g.engine_warning!=0 and g.engine_time<.93: g.cast(g.engine_warning)
		if g.stage==2 and g.district.section==1 and not g.district.active: dest=Vector2(-32,lane*4.5)
		var hunt=g.stage==2 and g.district.active
		if hunt: min_hp=minf(min_hp,g.hp)
		lowest=minf(g.hp,lowest)
		var nearby=g.nearest(g.p,9.)
		var novice=style=="novice"
		var idle=style=="passive"
		reacted-=.04
		if reacted<=0:
			reacted=.04 if style=="expert" else (.72 if novice else .29)
			if not idle and g.hp<(.34 if novice else .56)*g.maximum: g.cast(4)
			if hunt and not novice and not idle: g.drink_iron()
			if nearby!=null and not g.riding and not g.safe:
				g.aim_override=nearby.pos
				if not idle and not novice:
					g.command_donut()
					if g.volley>=6.49: volleys+=1
				if (hunt and not idle and not novice) or g.stage>=4:
					if nearby.pos.distance_to(g.p)>1.3:
						g.cast(1)
						if g.cd[1]>=3.39: bombs+=1
					if nearby.pos.distance_to(g.p)<3.55 and not g.district.nearest_latch(): g.cast(2)
				if not idle or g.stage==0:
					if nearby.pos.distance_to(g.p)<2.35: g.cast(0)
					if style=="expert" and hunt and g.district.nearest_latch()!=null and g.district.enemies.size()>3: g.cast(3)
		if hunt and (idle or (nearby!=null and nearby.pos.distance_to(g.p)<1.85)): g.click_move=null
		elif g.stage==4 and g.arena and nearby!=null and nearby.pos.distance_to(g.p)<2.35: g.click_move=null
		else: g.click_move=dest
		g._process(.04)
		if t%12==0: await process_frame
		if t%300==0 and t>0:
			logs+=1
			print("  ",t," p=",g.p," dest=",dest," task=",g.task," mob=",g.district.enemies.size()," hp=",g.hp)
	var ok=trade_done and "2/0" in visits
	if style=="camp": ok=reached and not lost and g.stage==9
	if style=="expert": ok=ok and reached and reached_story and bombs>0 and volleys>0 and split>32.
	if style=="regular": ok=ok and reached_story and did_ride and g.vented>0 and g.district.lane==lane and reached
	if style=="novice": ok=ok and (reached_story or lost)
	if style=="passive": ok=ok and lost and not reached_story
	print("PASS " if ok else "FAIL ",style," story=",snapped(split,.1)," total=",snapped(g.time,.1)," floorHP=",lowest," huntHP=",min_hp," kills=",g.kills," crush=",g.district.crushed," shed=",g.district.shed," blast=",g.district.detonated," bombs=",bombs," volley=",volleys," vent=",g.vented," lane=",g.district.lane," death=",lost," won=",reached)
	if not ok: failures+=1
	g.queue_free()
	await process_frame
