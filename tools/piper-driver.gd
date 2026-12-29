extends RefCounted
# Calls only the live movement, interact and combat routes.
static func drive(g,t:int,delay:=4,evade:=false):
	var a=g.second.road.raid
	if g.paused!="":
		g.menu_action(0)
		return
	if g.prompt()!="":
		g.interaction()
		return
	g.click_move=g.goal()
	match a.step:
		a.JUMP,a.RAISE:
			g.click_move=null
			if t%delay==0: g.command_donut()
		a.LURE,a.THROW:
			g.click_move=null
			if t%delay==0: g.cast(1)
		a.GUARD:
			g.click_move=null if a.guarding() else a.AMBUSH
			if t%delay==0: g.cast(0)
		a.LEAP,a.BREAK,a.MIX,a.BLAST:
			g.click_move=null
		a.BIKE,a.BRACE:
			if t%delay==0: g.command_donut()
		a.RUN: g.click_move=a.TABLE
	if evade and a.warning and a.danger<.24 and g.p.distance_to(a.mark)<1.6 and a.step!=a.RUN:
		g.cast(3)
	if a.step>=a.SPOILS and a.step<a.BREAK and g.hp<g.maximum: g.cast(4)
	g._process(.04)
