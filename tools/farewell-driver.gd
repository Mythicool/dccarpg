extends RefCounted

# Use the player controls for both approaches. The melee route reacts to a
# wind-up between decisions so a slow input interval cannot skip the roll.
static func drive(g,t:int,ranged:=true,interval:=5):
	var c=g.second.road.raid.flight.escape.next
	if g.paused!="":
		g.menu_action(0)
		return
	if not c.locked(): g.click_move=g.goal()
	if t%interval==0 and g.prompt()!="":
		g.interaction()
	elif c.fighting() and not c.locked():
		if not ranged and c.wind>0. and c.wind<.25:
			g.cast(3)
		elif t%interval==0:
			if g.hp<.45*g.maximum: g.cast(4)
			if ranged and g.p.distance_to(g.goal())<=10.: g.command_donut()
			if c.fighting() and g.p.distance_to(g.goal())<=2.45: g.cast(0)
	g._process(.04)

static func complete(g)->bool:
	var f=g.second.road.raid.flight
	var e=f.escape
	var c=e.next
	if g.paused!="cold_open" or not c.active or c.state!=c.END: return false
	if g.level!=11 or e.achievement_count!=2 or f.inventory.tickets!=2: return false
	var saved=g.retry_data.second.road.raid.flight
	if saved.escape.get("farewell",{}).get("state")!=c.END: return false
	if g.retry_data.level!=11 or saved.inventory.tickets!=2 or saved.escape.achievements!=2: return false
	var expected={"toast":2,"triggers":10,"spike":1,"alarm":1,"tool":1,"table":1}
	for item in expected:
		if c.loot.get(item)!=expected[item]: return false
	return true
