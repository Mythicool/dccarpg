extends RefCounted
# Follow the same exits and use the same abilities as the keyboard and mouse.
static func drive(g,t:int,burn:=true,delay:=5):
	var f=g.second.road.raid.flight
	if g.paused!="":
		g.menu_action(0)
		return
	if f.talking():
		f.advance()
		return
	g.click_move=g.goal()
	if t%delay==0:
		if f.step in [f.CALL,f.PANIC]: g.command_donut()
		elif f.step==f.CAST: g.cast(2)
		elif f.step==f.RETURN: g.cast(1)
		elif g.prompt()!="": g.interaction()
		elif f.step in [f.CLEAR,f.ESCORT] and f.cleared<5 and g.p.distance_to(g.goal())<3.12:
			if burn and f.cleared%2==0: g.cast(1)
			elif g.focus>=25 and g.cd[2]<=0: g.cast(2)
			else: g.cast(0)
	if f.step==f.SPRINT and burn and f.impact>0. and f.impact<.24: g.cast(3)
	g._process(.04)
