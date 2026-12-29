extends "res://tools/training-test.gd"
func click(point:Vector2):
	var e=InputEventMouseButton.new()
	e.position=point
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func click_chapter(action:int):
	for button in g.hud.buttons:
		if button[1]==action:
			click(button[0].get_center())
			return
	check("Missing chapter control %d"%action,false)

func run():
	visual=DisplayServer.get_name()!="headless"
	seed(1232)
	g=game()
	g.panel("start")
	if visual: await capture("Chapters")
	key(KEY_E)
	check("Primary action opens Chapter 23",g.stage==7 and g.level==8)
	g.queue_free()
	await process_frame
	g=game()
	g.panel("start")
	if visual:
		await capture("FreshMenu")
		click_chapter(10)
	else: key(KEY_U)
	check("Chapter 32 control",g.stage==9 and g.second.step==g.second.SCOUT and g.second.road.step==g.second.road.DICE)
	key(KEY_F1)
	check("Scouting help",g.paused=="help")
	if visual: await capture("SlingHelp")
	key(KEY_ESCAPE)
	key(KEY_I)
	check("Scouting bag",g.paused=="bag")
	key(KEY_I)
	check("Returns to the same objective",g.paused=="" and g.second.road.step==g.second.road.DICE)
	g.queue_free()
	await process_frame
	g=game()
	g.panel("start")
	if visual:
		await capture("ChapterSelect")
		click_chapter(12)
	else: key(KEY_J)
	check("Chapter 36 button opens visitor",g.paused=="visitor" and g.second.road.raid.armor==1)
	g.queue_free()
	await process_frame
	g=game()
	g.panel("start")
	if visual:
		await capture("FortyMenu")
		click_chapter(13)
	else: key(KEY_K)
	var f=g.second.road.raid.flight
	check("Chapter 40 starts at the workshop",g.paused=="workshop" and f.inventory.weights==1 and f.inventory.tickets==2)
	key(KEY_E)
	check("Workshop hands control to the door test",g.paused=="" and f.escape.active and g.goal()==f.escape.DOOR)
	g.queue_free()
	await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)
