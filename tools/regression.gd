extends SceneTree
var failures=0
var count=0
func _initialize():
	call_deferred("run")

func test(label:String,condition:bool):
	count+=1
	if not condition:
		print("FAIL ",label)
		failures+=1
	else: print("PASS ",label)

func game():
	var g=load("res://main.tscn").instantiate()
	g.SAVE=ProjectSettings.globalize_path("res://tools/temp/test-checkpoint.json")
	g.auto_test=true
	g.fx.quiet=true
	root.add_child(g)
	g.set_process(false)
	return g

func key(g,code):
	var press=InputEventKey.new()
	press.pressed=true
	press.keycode=code
	g.auto_test=false
	g._input(press)
	g.auto_test=true

func click(g,point:Vector2):
	var ev=InputEventMouseButton.new()
	ev.pressed=true
	ev.position=point
	ev.button_index=MOUSE_BUTTON_LEFT
	g.auto_test=false
	g._input(ev)
	ev.pressed=false
	g._input(ev)
	g.auto_test=true

func run():
	seed(904)
	var g=game()
	if not g.hud: quit(1); return
	test("Chapter 15 clock and equipment",g.sleeve and g.level==7 and g.remaining==266400)
	key(g,KEY_I)
	var now=g.time
	g._process(.035)
	test("Inventory pauses time",g.paused=="bag" and g.time==now)
	key(g,KEY_C)
	test("Party log via keyboard",g.paused=="log")
	key(g,KEY_C)
	key(g,KEY_TAB)
	test("Back to play without aggro",g.paused=="" and not g.started)
	click(g,g.hud.slot_rect(5).get_center())
	test("Inventory icon does not move Carl",g.paused=="bag" and g.click_move==null)
	key(g,KEY_I)
	key(g,KEY_1)
	test("No dynamite before trade",g.shots.is_empty() and g.focus==100.)
	g.p=Vector2(-1.1,.25)
	g.d=g.p
	g.face=Vector2.UP
	g.melee()
	test("Acid destroys sleeve and reflects",not g.sleeve and g.hp==122 and g.kills==1)
	key(g,KEY_C)
	test("Volley hits up to three, locks cooldown",g.shots.size()==3 and g.volley>0)
	key(g,KEY_C)
	test("Volley cannot spam",g.shots.size()==3)
	g.p=g.BIKE_SPOT
	click(g,Vector2(800,705))
	test("Click interaction opens trade",g.paused=="trade")
	key(g,KEY_E)
	test("Trade checkpoint",g.stage==1 and g.bike.visible and g.retry_data.stage==1)
	var saves={1:g.retry_data.duplicate(true)}
	for i in g.WorkshopGoals.size():
		g.p=g.goal()
		key(g,KEY_E)
		if i==0: test("Stow and fuel",not g.bike.visible and g.coal==2997)
		if i==2:
			key(g,KEY_SPACE)
			test("No rolling with loaded cart",g.dash==0.)
	test("Blast levels party without damaging them",g.stage==2 and g.level==8 and g.hp==137. and g.knockdown>0)
	g.knockdown=0
	key(g,KEY_V)
	g.engine_tick(.7)
	key(g,KEY_2)
	test("Wrong valve shortens warning",g.engine_warning==1 and g.engine_time<=1.01)
	key(g,KEY_1)
	test("Pressure vent restores drive",g.vented==1 and g.drive>0.)
	g.engine_tick(.71)
	g.engine_tick(1.5)
	test("Ignoring heat stalls engine",g.stalled>0 and g.drive==0)
	g.p=g.district.START
	g.move_player(.01)
	test("Auto-stow and chapter clock",not g.riding and g.remaining==237600 and g.district.section==0)
	saves[2]=g.retry_data.duplicate(true)
	g.clear_units()
	g.p=Vector2(-19,0)
	g.cat_timer=100
	g.shield=0
	var bug=g.spawn("sticker",g.p+Vector2(.2,0))
	g.foes(.01)
	test("Sticker latches",bug.fuse>0)
	for i in 59: g.foes(.05)
	test("Warning before three seconds",g.hp==137 and bug.fuse<3.)
	g.foes(.05)
	test("Shirt prevents Take Down, not blast damage",g.hp==95 and g.knockdown==0 and bug.dying>0)
	g.shield=0
	key(g,KEY_3)
	key(g,KEY_3)
	g.hurt(42.)
	test("Iron Skin halves damage, avoids duplicate dosing",g.hp==74 and g.doses==3)
	g.shield=0
	bug=g.spawn("sticker",g.p)
	g.foes(.01)
	g.melee()
	test("Brawling crushes attached mob",bug.dying>0 and g.district.crushed==1 and g.blasts.is_empty())
	bug=g.spawn("sticker",g.p)
	g.foes(.01)
	g.cast(3)
	g.foes(.05)
	test("Roll leaves a live pouch",bug.dying>0 and g.blasts.size()==1 and g.blasts[0].left>2.9)
	g.dash=0
	g.shield=0
	bug=g.spawn("sticker",g.p)
	g.foes(.01)
	g.cast(2)
	test("Stomp detaches",bug.dying>0 and g.blasts.size()==2)
	g.shield=0
	bug=g.spawn("sticker",g.p)
	bug.climb=2.
	g.foes(.05)
	g.melee()
	test("Cannot punch a high wall or ceiling target",bug.hp==bug.maximum and bug.fuse==0.)
	for i in 32: g.foes(.05)
	test("Wall runner reaches floor",bug.climb==0 and bug.fuse>0)
	test("West gates resist skipping by dash",g.district.limit(Vector2(-49,0)).x>-27.)
	var approach=Vector2(-37,4.5)
	var opposite=Vector2(-37,-4.5)
	for i in 250:
		approach=g.F.walk(approach,approach.direction_to(g.F.route(approach,opposite))*.2,.34,true,false)
		if approach.distance_to(opposite)<.3: break
	test("Pathing around locked divider",approach.distance_to(opposite)<.3)
	g.clear_units()
	g.district.set_progress(3)
	g.p=g.F.GUIDE
	g.move_player(.01)
	g.shield=0
	g.hurt(200)
	test("Safe Room immunity",g.stage==3 and g.safe and g.hp==74)
	var xp=g.xp
	key(g,KEY_E)
	test("One cookie each",g.cookie and g.xp==xp+10 and g.stage==3)
	g.auto_test=false
	g.checkpoint()
	g.auto_test=true
	var data=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
	test("Save to project-local disk",typeof(data)==TYPE_DICTIONARY and int(data.stage)==3)
	saves[3]=data
	key(g,KEY_E)
	test("Both rewarded before optional arena",g.paused=="chapter" and g.stage==4 and g.xp==xp+10 and not g.raptor.visible and g.boxes==0 and g.maximum==175.)
	key(g,KEY_ESCAPE)
	key(g,KEY_I)
	key(g,KEY_V)
	test("Appraise unlocked in inventory",g.appraised)
	key(g,KEY_I)
	key(g,KEY_E)
	key(g,KEY_3)
	saves[4]=g.retry_data.duplicate(true)
	key(g,KEY_B)
	test("Bonus only by opt-in",g.mod=="Royal" and g.raptor.visible and g.boss!=null and g.units.size()==7 and not g.safe)
	g.arena=true
	g.damage(g.boss,5000.,g.GOLD,Vector2.ZERO)
	saves[5]=g.retry_data.duplicate(true)
	g.queue_free()
	await process_frame
	for stage in [1,2,3,4,5]:
		g=game()
		g.clear_units()
		g.retry_data=JSON.parse_string(JSON.stringify(saves[stage]))
		g.restore()
		g.started=true
		for i in 6: g._process(.02)
		test("Checkpoint %s"%stage,g.stage==stage and g.hp==g.maximum and g.p.distance_to(g.goal())>0 and g.raptor.visible==(stage==5) and g.cookie==(stage>=3))
		if stage==4: test("Resume on chapter choice",g.paused=="chapter" and g.appraised and g.mod=="Royal")
		if stage==2:
			g.hurt(1000)
			for i in 25: g._process(.05)
			test("Death and retry menu",g.paused=="lost")
		g.queue_free()
		await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)
