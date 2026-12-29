extends "res://tools/training-test.gd"
## Exercise the HUD hit targets and the ground input path without a physical cursor.
func press(point:Vector2,world:Vector2):
	g.aim_override=world
	for down in [true,false]:
		var ev=InputEventMouseButton.new()
		ev.button_index=MOUSE_BUTTON_LEFT
		ev.position=point
		ev.pressed=down
		g._input(ev)
	g.aim_override=null

func run():
	g=game()
	g.panel("start")
	key(KEY_H)
	key(KEY_E)
	var c=g.second.road.raid.flight.escape.next
	var center=Vector2(800.,450.)
	press(center,c.goal())
	check("Mouse run ahead",c.active and g.p.x>1316. and c.state==c.FIRST)
	press(center,c.goal())
	for i in 70: g._process(.04)
	check("Mouse walk reaches nest",g.prompt()!="" and g.p.x>=1324.)
	press(center,c.goal())
	check("Mouse begins one burn",c.locked() and c.burning>0.)
	press(center,c.goal())
	for i in 50: g._process(.04)
	check("Second press does not skip a clutch",c.state==c.ASH and c.burning==0.)
	for i in 420:
		if c.state==c.LANCE: break
		if g.paused!="": g.menu_action(0)
		elif not c.locked():
			if g.prompt()!="": g.interaction()
			else: g.click_move=g.goal()
		g._process(.04)
	check("Reached the patrol",c.state==c.LANCE)
	var base=g.kills
	if c.fighting():
		press(center,c.enemy)
		check("Click follows moving enemy",c.auto_aim)
		for i in 260:
			g._process(.04)
			if g.d.distance_to(c.enemy)<9.: break
		var mana=g.second.mana
		press(Vector2(132,791),g.p)
		check("HUD missile consumes 3 MP",is_equal_approx(mana-g.second.mana,3.) and c.missile>0.)
		for i in 350:
			g._process(.04)
			if c.state!=c.LANCE: break
		check("Click pursues through dismount",c.state==c.PACK and g.kills==base+2 and not c.auto_aim)
		press(g.hud.slot_rect(5).get_center(),g.p)
		check("Open the ledger through its button",g.paused=="bag")
		key(KEY_I)
		press(center,c.enemy)
		press(center,g.p+Vector2.UP)
		check("Free ground click cancels pursuit",not c.auto_aim)
		check("Mouse saves validate",g.valid_save(g.retry_data))
	g.queue_free()
	await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)
