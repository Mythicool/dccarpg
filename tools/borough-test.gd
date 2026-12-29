extends "res://tools/training-test.gd"

func run():
	seed(26891)
	visual=DisplayServer.get_name()!="headless"
	await simulation()
	if visual:
		check("Captured borough and trailer",shots.size()>=15)
	else:
		for n in saves:
			g=game()
			g.clear_units()
			g.retry_data=JSON.parse_string(JSON.stringify(saves[n]))
			g.restore()
			var b=g.borough
			for i in 4: g._process(.03)
			check("Restore step %s"%n,g.stage==8 and b.step==n and g.hero.rig.bracer.visible and g.F.region(g.p)>=21 and g.cam.current)
			if n==b.STRIP1:
				g.started=true
				for i in 740: g._process(.05)
				check("Failed race has a retry",g.paused=="lost" and b.left==0.)
			if n==b.SPLIT: check("10 stunned combatants",g.units.size()==10 and not g.safe)
			if n==b.THRUST: check("No premature swarm",g.units.is_empty() and b.cart_taken)
			if n==b.RAMP: check("No locked forcefield",b.field and not b.maze.barrier.visible and not b.cart_taken)
			if n==b.END: check("Off air",b.replay==2 and g.paused=="return" and g.boxes==1)
			g.queue_free()
			await process_frame
		check("Twelve borough checkpoints",saves.size()==12)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func simulation():
	g=game()
	key(KEY_ESCAPE)
	key(KEY_G)
	var b=g.borough
	check("Guild to Meadow Lark",g.paused=="episode" and b.step==b.RECAP and g.level==9 and g.raptor.visible==false)
	var prev=-1
	var visited=[]
	var finished=false
	var t0=0.
	for i in 6000:
		if g.dead>0: break
		if prev!=b.step:
			prev=b.step
			visited.append(prev)
			print("STEP ",prev," t ",snapped(g.time,.1)," hp ",g.hp," pos ",g.p," kills ",g.kills)
			if b.step==b.BASE: check("Strips down",b.gap==3 and b.maze.strips[2].visible and not b.maze.cart.visible)
			if b.step==b.SPLIT: check("Burst needs a final strike",b.hits>=20 and b.maze.barrier.visible)
			if b.step==b.WIN: check("Three packs defeated",b.wave==3 and g.kills==30 and g.level==10 and not b.maze.barrier.visible)
			if b.step==b.PORT:
				t0=g.remaining
				key(KEY_I)
				check("Cannot access inventory",g.paused=="")
		if g.retry_data.has("borough") and not saves.has(g.retry_data.borough.step):
			var copy=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
			saves[int(copy.borough.step)]=copy
		if g.paused!="":
			if visual: await capture("Borough-"+g.paused)
			if g.paused=="return":
				finished=true
				break
			if g.paused=="show": key(KEY_2)
			else: key(KEY_E)
			continue
		if visual:
			if b.on_air and b.replay==0 and b.segment==0: await capture("Studio")
			if b.on_air and b.replay==0 and b.segment==1: await capture("DonutOnAir")
			if b.on_air and b.replay==0 and b.segment==3: await capture("CarlOnAir")
			if b.step==b.START: await capture("ReturnCamp")
			if b.step==b.STRIP2 and g.p.x>469: await capture("Shutters")
			if b.step==b.CART and g.p.x>515: await capture("GroceryCart")
			if b.step==b.WEDGE: await capture("Supports")
			if b.step==b.BRACE: await capture("Roof")
			if b.step==b.THRUST and b.hits>=5 and g.swing>.19 and g.swing<.3: await capture("Thrust")
			if b.step==b.SPLIT and b.burst>=.9: await capture("Nobles")
			if b.step==b.CREW: await capture("FieldGuide")
			if b.step==b.DOOR and g.p.x>558: await capture("StairDoor")
			if b.step==b.PORT and g.p.y<90: await capture("Porthole")
			if b.step==b.TREATS and g.prompt()!="": await capture("BlueRoom")
		if g.prompt()!="":
			key(KEY_E)
			continue
		var dest=g.goal()
		if b.on_air:
			dest=null
			if not visual:
				if b.replay==0: key(KEY_E)
				else: key(KEY_ESCAPE)
		if b.step==b.THRUST:
			if i%6==0: key(KEY_C)
			key(KEY_F)
			dest=null
		if b.step==b.SPLIT:
			if g.p.distance_to(dest)<1.6: dest=null
			if i%4==0:
				key(KEY_C)
				if g.p.distance_to(g.goal())<3.6: key(KEY_2)
				if g.p.distance_to(g.goal())<2.32: key(KEY_F)
		if b.step==b.ABOARD: dest=null
		if g.hp<88: key(KEY_Q)
		g.click_move=dest
		g._process(.04)
		if i%16==0: await process_frame
		if i%400==399: print("TRAVEL ",g.p," -> ",dest," foes ",g.units.size()," step ",b.step," gap ",b.gap)
	check("All story beats",finished and visited.size()==23 and g.level==10 and b.replay==2)
	check("Camera handed back",g.cam.current and b.set_camera!=null and not b.set_camera.current)
	check("Field guide, stairwell, frozen clock",b.field and g.remaining==t0 and g.remaining<18000.)
	print("BOROUGH time=",snapped(g.time,.1)," left=",snapped(b.left,.1)," hp=",g.hp," hits=",b.hits," kills=",g.kills," pages=",visited)
	g.queue_free()
	await process_frame
