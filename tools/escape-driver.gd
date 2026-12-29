extends RefCounted
static func drive(g,t:int,steer:=true,interval:=5):
	var e=g.second.road.raid.flight.escape
	if g.paused!="":
		g.menu_action(0)
		return
	if not e.mounted() and not e.locked(): g.click_move=g.goal()
	if t%interval==0:
		if steer and e.mounted():
			var y=95.
			for band in e.BANDS:
				if band.x>=g.p.x and band.x-g.p.x<17.:
					y=97.6 if band.y<95. else 92.4
			e.click(Vector2(g.p.x+7.,y))
		if g.prompt()!="" and e.state not in [e.LURE,e.RADIO]: g.interaction()
		elif e.state in [e.SPARK,e.LURE,e.RADIO]: g.command_donut()
		elif e.state in [e.UNO,e.TRIGGER,e.JAR,e.SHRED,e.CAST]: g.cast(1)
		elif e.state in [e.BOLA,e.OIL]: g.cast(2)
		elif e.state==e.BREACH: g.cast(0)
		elif e.state==e.BAIL: g.cast(3)
	g._process(.04)
