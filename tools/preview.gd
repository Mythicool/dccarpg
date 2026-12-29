extends SceneTree
var g
var failed=false
func _initialize():
	call_deferred("run")

func capture(filename:String):
	g.hud.queue_redraw()
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var path=ProjectSettings.globalize_path("res://build/"+filename+".png")
	var code=root.get_texture().get_image().save_png(path)
	print("RENDER ",path," ",code)
	if code!=OK: failed=true

func place(pos:Vector2,zoom:=13.4):
	g.p=pos
	g.tpos=pos
	g.d=g.p+Vector2(-1.2,.5)
	g.face=Vector2(.65,.83).normalized()
	g.camera_size=zoom
	g.cam.size=zoom
	g.notices.clear()
	g.popups.clear()
	g.shake=0.
	g._process(.016)

func run():
	seed(92758)
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.auto_test=true
	g.set_process(false)
	g.fx.quiet=true
	if not g.hero: quit(1); return
	for i in 17: g._process(.033)
	await capture("FirstFloor")
	g.panel("bag")
	await capture("Inventory")
	g.panel("help")
	await capture("Controls")
	g.paused=""
	g.started=true
	g.reflect_slime(g.units[0])
	place(Vector2(1.2,1.24),10.)
	for i in 16: g._process(.033)
	await capture("Slimes")
	g.trade()
	place(Vector2(17.3,1.45))
	await capture("Workshop")
	for station in g.WorkshopGoals:
		place(station)
		g.interaction()
	for i in 20: g._process(.033)
	g.toggle_bike()
	place(Vector2(1.,0),10.)
	g.face=Vector2.LEFT
	for i in 23: g._process(.033)
	await capture("CopperChopper")
	place(Vector2(-14,0))
	place(Vector2(-19.5,-2.85),13.)
	for i in 19: g._process(.033)
	await capture("Swarm")
	g.drink_iron()
	for i in 160:
		g._process(.033)
		var rider=g.district.nearest_latch()
		if rider!=null and rider.fuse>1.1: break
	if not g.district.nearest_latch(): failed=true
	await capture("Latch")
	g.clear_units()
	g.district.enemies.clear()
	g.district.active=false
	g.district.pack=0
	g.district.set_progress(1)
	place(Vector2(-23,0))
	await capture("Fork")
	g.district.set_progress(3)
	place(Vector2(-77,0))
	await capture("SafeRoom")
	g.interaction()
	g.interaction()
	await capture("Chapter")
	g.menu_action(5)
	place(Vector2(-77,0),8.)
	for i in 7: g._process(.033)
	await capture("Rewards")
	g.panel("bag")
	g.menu_action(2)
	await capture("Appraisal")
	g.panel("log")
	await capture("Log")
	g.paused=""
	g.interaction()
	g.menu_action(6)
	place(Vector2(0,-17.2))
	g.shield=60.
	g.cast(2)
	for i in 4: g._process(.033)
	await capture("Arena")
	quit(1 if failed else 0)
