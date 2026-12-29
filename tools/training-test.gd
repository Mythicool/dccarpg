extends SceneTree
var saves={}
var count:=0
var failures:=0
var shots={}
var visual:=false
var g
func _initialize(): call_deferred("run")

func check(label:String,result:bool):
	count+=1
	if not result: failures+=1
	print("PASS " if result else "FAIL ",label)

func game():
	var scene=load("res://main.tscn").instantiate()
	var label=get_script().resource_path.get_file().get_basename()
	scene.SAVE=ProjectSettings.globalize_path("res://tools/temp/%s-%s.json"%[label,"shots" if visual else "checks"])
	root.add_child(scene)
	scene.fx.quiet=true
	scene.set_process(false)
	return scene

func key(code):
	var ev=InputEventKey.new()
	ev.keycode=code
	ev.pressed=true
	g._input(ev)

func capture(label):
	if not visual or shots.has(label): return
	shots[label]=1
	g.hud.queue_redraw()
	for n in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://build/"+label+".png")
	check("Capture "+label,root.get_texture().get_image().save_png(path)==OK)

func run():
	seed(232425)
	visual=DisplayServer.get_name()!="headless"
	await drive(true)
	if visual:
		check("Key moments captured",shots.size()>=13)
	else:
		await drive(false)
		for n in saves:
			g=game()
			g.clear_units()
			g.retry_data=JSON.parse_string(JSON.stringify(saves[n]))
			g.restore()
			var r=g.training
			for i in 3: g._process(.03)
			check("Restore %d"%n,g.stage==7 and r.step==n and g.hero.rig.padL.visible and g.hero.rig.bracer.visible==(n>=r.CLENCH) and g.F.region(g.p)>=22 and g.raptor.visible==false and g.riding==false)
			if n==r.PYGMIES:
				check("Recreate pack",g.units.size()==4 and g.level==8)
				g.started=true
				g.hurt(900.)
				for i in 24: g._process(.05)
				check("Retry from the pack",g.paused=="lost" and g.retry_data.training.step==n)
			if n==r.GEAR: check("Post-gym restore",g.level==9 and g.boxes==3 and r.boss_hp==0)
			if n==r.READY: check("Guild checkpoint",g.paused=="ready" and g.level==9 and g.boxes==0 and g.opened==8)
			g.queue_free()
			await process_frame
		check("Ten stable checkpoints",saves.size()==10)
		if saves.has(22):
			var snapshot=ProjectSettings.globalize_path("res://tools/temp/migration-source.json")
			var stored=JSON.stringify(saves[22])
			var stream=FileAccess.open(snapshot,FileAccess.WRITE)
			stream.store_string(stored)
			stream.close()
			g=game()
			g.resume_previous(snapshot)
			check("Import v4 guild checkpoint",g.level==9 and g.kills==32 and g.paused=="ready")
			key(KEY_E)
			check("Import enters Chapter 26",g.stage==8 and g.paused=="episode" and g.coal==2995)
			check("Original v4 file unchanged",FileAccess.get_file_as_string(snapshot)==stored)
			g.queue_free()
			await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func drive(careful:bool):
	g=game()
	var r=g.training
	if careful: g.panel("start")
	else: key(KEY_ESCAPE)
	if visual: await capture("ChapterSelect")
	key(KEY_E if careful else KEY_T)
	check("Chapter 23 shortcut",g.stage==7 and g.level==8 and g.kills==0 and g.coal==2995 and g.p==r.STARTS[r.FIRST])
	var prev=-1
	var visited=[]
	var minhp=g.hp
	var finished=false
	var fogs=0
	var closed=false
	var exit_timer=0.
	var shots_seen=0
	var told=false
	for i in 5700:
		if g.dead>0: break
		if prev!=r.step:
			prev=r.step
			visited.append(prev)
			print("STEP ",prev," t ",snapped(g.time,.1)," hp ",g.hp," pos ",g.p," kills ",g.kills)
			if prev==r.PYGMIES: check("Sign changes",not r.works.signs[0][0].visible and r.works.signs[1][1].visible)
			if prev==r.SWING: check("Bar equipped",r.works.held.visible)
			if prev==r.DOWN:
				key(KEY_I)
				check("10 second inventory lock",g.paused=="" and r.delay>9.8)
				g.hud.click(Vector2(74,92))
				check("Mouse inventory lock",g.paused=="")
				exit_timer=g.time
			if prev==r.GEAR:
				check("Rescue window",g.time-exit_timer>=9.95 and g.level==9)
			if prev==r.READY:
				check("Fist engaged after 2s",g.hero.rig.gauntlet.visible)
		if careful and not saves.has(g.retry_data.training.step):
			var copy=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
			saves[int(copy.training.step)]=copy
		if g.paused!="":
			if visual: await capture("Story-"+g.paused)
			if g.paused=="ready":
				finished=true
				break
			if g.paused=="glass" and not closed:
				key(KEY_ESCAPE)
				check("Can leave glass panel",g.paused=="" and r.step==r.DOOR)
				closed=true
			elif g.paused=="lesson":
				key(KEY_E)
				check("Review waits for answer",g.paused=="lesson")
				key(KEY_2 if careful else KEY_1)
			else: key(KEY_E)
			continue
		if visual:
			if r.step==r.FIRST and g.prompt()!="": await capture("Signs")
			if r.step==r.SECOND and g.p.x>248: await capture("Covered")
			if r.step==r.REMAINS and g.p.x>270: await capture("Scouts")
			if r.step==r.PYGMIES and g.p.x>284: await capture("Pygmies")
			if r.step==r.BASHERS and g.p.y>88: await capture("Bashers")
			if r.step==r.VIPERS and g.p.x>330: await capture("Virtuosos")
			if r.step==r.DOOR and g.p.x>356: await capture("Glass")
			if r.step==r.GUARD: await capture("Counter")
			if r.step==r.LOCKED and g.p.x>368 and r.fog<=0: await capture("Pack")
			if r.step==r.LOCKED and r.fog>0 and g.p.x>369: await capture("Fog")
			if r.step==r.BAR and g.prompt()!="": await capture("Barbell")
			if r.step==r.SWING and r.hit_count>=1: await capture("Swing")
			if r.step==r.DOWN and r.delay<5: await capture("DonutDown")
			if r.step==r.CLENCH and r.charge>1.5: await capture("Bracer")
			if r.step==r.READY: await capture("Gauntlet")
		if g.prompt()!="":
			if not careful: g.hud.click(Vector2(800,702))
			else: key(KEY_E)
			continue
		var dest=g.goal()
		if r.step==r.GUARD or r.step==r.GRAB: key(KEY_C)
		elif r.step in [r.SWING,r.FINISH]:
			if dest.distance_to(g.p)<1.88:
				key(KEY_F)
				dest=null
		elif r.hunting() and i%5==0:
			if r.step==r.LOCKED and careful and r.fog<=0 and r.scrolls>0 and g.p.x>367.:
				key(KEY_3)
				fogs+=1
			var target=g.nearest(g.p,9.)
			if target!=null:
				g.aim_override=target.pos
				var dist=g.p.distance_to(target.pos)
				if careful and not r.in_gym() and r.rank==5 and r.fast: key(KEY_3)
				if i%10==0: key(KEY_C)
				if dist<3.45: key(KEY_2)
				if dist<2.35: key(KEY_F)
				elif not r.in_gym() and careful: key(KEY_1)
		if g.hp<103: key(KEY_Q)
		if careful and r.in_gym() and g.blasts.size()>0 and g.blasts[0].left<.3 and g.cd[3]<=0 and r.step!=r.SWING:
			key(KEY_SPACE)
			shots_seen+=1
		if r.step==r.READY and not told:
			key(KEY_I)
			if visual: await capture("Gear25")
			key(KEY_I)
			told=true
		minhp=minf(minhp,g.hp)
		g.click_move=dest
		g._process(.04)
		if i%16==0: await process_frame
		if i%500==499: print("TRAVEL ",g.p," -> ",dest," foes ",g.units.size()," boss ",r.boss_hp," state ",r.step)
	print("TRAINING careful=",careful," t=",snapped(g.time,.1)," hpMin=",minhp," fog=",fogs," avoid=",shots_seen," resists=",r.blocks," hits=",r.hit_count," grazes=",r.grazes," kills=",g.kills)
	check("Complete expedition",finished and g.dead==0 and visited.size()==23 and g.kills==32)
	check("Supplies and boss",g.level==9 and r.rank==5 and r.boss_hp==0 and r.hit_count>=4 and g.opened==8)
	check("Scroll usage",r.scrolls==3-fogs and (not careful or fogs>=1))
	check("Rights and wrongs",r.guessed==(2 if careful else 1))
	g.queue_free()
	await process_frame
