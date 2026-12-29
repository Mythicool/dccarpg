extends RefCounted
const F=preload("res://scripts/floor.gd")
const Works=preload("res://scripts/level_two.gd")
enum { TRACE, FEED, CLEAR, ROAD, PACK, PELTS, APPROACH, HORRORS, FIND, POST,
	LOOT, BOOK, ARRIVAL, SCREEN, RULES, END, SCOUT }
var road=preload("res://scripts/revup.gd").new()
const TASKS=["Inspect the dead Brindle Grub","Cut off the feeding grubs","Destroy the remaining bodies",
	"Scout ahead for a Safe Room","Keep the dingoes away from Donut","Loot both pelts",
	"Find the source of the headache","Clear the Mind Horrors","Reach the shelter",
	"Examine the black mailbox","Open the borough rewards","Have Donut check the mail",
	"Help the residents into the shelter","Watch the collapse recap","Listen to the announcement",
	"Scout the route to Floor Three"]
const NAMES=["Floor Two","The Scavengers","The White Passage","Psionic Quarter","Orange Corridor","Storm Shelter",
	"Dice Players","North Gallery","Outer Ring","South Gallery","Supply Passage","Filling Room",
	"Broken Doors","The Still","East Passage","Tutorial Guild","Spillway","Train Yard",
	"Kobold Boundary","The Threshold","Big Shot Chicken",
	"The Main Hall","The Grub Run","Pupa Mounds","The Stairwell",
	"Kobold Quarter","Industrial Kitchen","Production Trailer"]
const SPOTS={TRACE:Vector2(710,92),ROAD:Vector2(745,93),APPROACH:Vector2(761,93),FIND:Vector2(798,93),
	POST:Vector2(807.5,86.9),LOOT:Vector2(814.75,93.84),BOOK:Vector2(807.5,86.9),
	ARRIVAL:Vector2(804.9,93.6),SCREEN:Vector2(810,85.45),RULES:Vector2(810,85.45),END:Vector2(799,93)}
const STABLE={TRACE:Vector2(702,93),ROAD:Vector2(722,93),APPROACH:Vector2(749,93),
	FIND:Vector2(768,93),POST:Vector2(798,93),BOOK:Vector2(814,93),ARRIVAL:Vector2(808,87),
	SCREEN:Vector2(805,93),END:Vector2(810,86)}
const PAGES={
	"trace":["A familiar name","BRINDLE GRUB    /    LEVEL 2",
		"Agatha killed this one. She beat them to the second floor.",
		"Carl finds a vial of hemolymph. Others are already coming to feed.",
		"Grubs grow when they eat the dead. That includes other grubs.",
		"Press 2 to stomp bodies or E to destroy one. More grubs can still arrive."],
	"reject":["No mail for Carl","SAFE ROOM    /    NO FOOD SERVICE",
		"A mailbox with a red flag stands under the screens. Carl can’t open it.",
		"The signs are in French. There are showers and about fifty dusty cots.",
		"No vending machines. But everyone from the camp should fit.",
		"Take the unopened rewards to the table."],
	"loot2":["The borough rewards","SILVER MECHANIC’S BOX    /    GOO-INATOR 3000",
		"The gadget needs a workbench. The Cheat Code Potion has a time limit.",
		"Carl drinks it. His Pugilism jumps to ten and stays there.",
		"The Platinum Shoe Box holds an Enchanted Pedicure Kit of the Sylph.",
		"More gold and Desperado Club drink tickets. Donut has mail."],
	"mail":["Second Chance","DUNGEON BOOK OF THE FLOOR CLUB",
		"The mailbox opens for Donut. Her membership brings a spellbook each floor.",
		"She reads the tome before checking what it does. Necromancy.",
		"It briefly raises a dead monster of a lower level to fight for her.",
		"Donut hates the idea. Then Carl mentions the possibilities with dingoes."],
	"collapse":["The first floor falls","1,292,526 CRAWLERS REMAIN",
		"Six more people came from the Waffle House. Twenty-four stayed to sing.",
		"Elle asks for Divorce Court. It reminds her of Barry.",
		"About seven hundred thousand crawlers disappear when the first floor closes.",
		"The new clock reads six days. They were expecting ten."],
	"recap":["A missing face","MEADOW LARK    /    THE BROADCAST",
		"Le Mouvement has lost nearly half its fighters. Lucia Mar’s dogs get airtime.",
		"The borough fight flashes by. The recap leaves out Agatha’s picture.",
		"Chris remembers her at the fight. He thinks the editors cut her out.",
		"Brandon plans to send his people down early. Carl offers to scout."],
	"patrons":["The new rules","FLOOR TWO    /    SIX DAYS",
		"Three patrons per crawler, auctioned each floor. Bids shape Benefactor Boxes.",
		"Use the bathrooms. A violation outside can summon a level 93 Rage Elemental.",
		"The counters go live. Donut gets her first view and her first follower.",
		"The party needs a clear route to the next stairwell."],
	"forward":["The next stairwell","BOOK ONE    /    CHAPTER 31",
		"The residents can rest here while Carl and Donut check the road.",
		"The Floor Three stairs are on the map. The way there is still unknown.",
		"Donut knows Second Chance. Carl’s Pugilism is at ten.",
		"Checkpoint saved in the storm shelter."] }
var g
var works
var step:=TRACE
var bodies=[]
var bred:=0
var cleaned:=0
var fed:=0
var incoming:=0
var pulse:=0.
var headache:=0.
var mana:=36.
var wave:=0
var first_closed:=false
var idle:=0.
var charge:=0.
var pelt:=0
var psionic_hits:=0

func common(game,market:=false):
	g=game
	g.clear_units()
	g.district.set_progress(3)
	if g.east.works: g.east.works.hide()
	if g.training.works: g.training.works.hide()
	if g.borough.maze: g.borough.maze.hide()
	if g.borough.set_piece: g.borough.set_piece.hide()
	g.cam.make_current()
	g.cam.v_offset=0
	g.stage=9
	g.paused=""
	g.safe=false
	g.bike.hide()
	g.riding=false
	g.notices.clear()
	g.popups.clear()
	g.click_move=null
	g.mouse_down=false
	g.iron=0.
	g.volley=0.
	g.shield=0.
	g.swing=0.
	g.slash_time=0.
	g.dash=0.
	g.mod=""
	g.hero.set_pass(true)
	g.hero.set_pads(true)
	g.hero.set_gauntlet(true,false)
	g.cat.set_pass(true)
	if not market:
		works=Works.new()
		g.add_child(works)
		works.setup()
	g.sign_ring.queue_free()
	g.sign_ring=g.fx.ring(SPOTS[TRACE],1.12,g.GOLD,.08,true)
	g.cursor_ring.queue_free()
	g.cursor_ring=g.fx.ring(SPOTS[TRACE],.55,g.RED,.12)

func place():
	g.p=STABLE[step]
	g.tpos=g.p
	g.d=g.p+Vector2(-1,.4)
	g.face=Vector2.RIGHT
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.safe=step>=POST
	if step==TRACE:
		works.sample=g.make("grub",SPOTS[TRACE],.51)
		works.sample.pose(0.,0.,0.,0.,0.,.66)
	g.discovered.clear()
	g.discovered.append_array(range(36,F.region(g.p)+1))
	works.shelter.set_mail(step>=ARRIVAL)
	g.pose_all(0.)

func begin(game):
	common(game)
	place()
	g.started=true
	g.remaining=7200.
	g.notice("FLOOR TWO    /    FIRST FLOOR COLLAPSE IN TWO HOURS","White floors. Orange lichen. Donut spots a stairwell on the map.")
	g.queue_log("STAIRS    /    FLOOR THREE","The stairwell is marked. First, find somewhere for the residents to stay.")
	g.checkpoint()

func save()->Dictionary:
	if step==SCOUT:
		return {"step":step,"closed":true,"pelt":pelt,"mana":mana,"bottles":g.bottles,"road":road.save()}
	return {"step":step,"closed":first_closed,"fed":fed,"cleaned":cleaned,"pelt":pelt,"mana":mana,
		"bottles":g.bottles,"psionic":psionic_hits}

func restore(game,state:Dictionary):
	if state.get("step")==SCOUT and state.get("road") is Dictionary:
		common(game,true)
		mana=float(state.get("mana",26.))
		pelt=int(state.get("pelt",2))
		g.bottles=int(state.get("bottles",3))
		road.begin(g,self,state.road)
		return
	common(game)
	step=int(state.get("step",TRACE))
	if step not in STABLE: step=TRACE
	first_closed=state.get("closed",false)
	fed=int(state.get("fed",0))
	pelt=int(state.get("pelt",0))
	mana=float(state.get("mana",36.))
	cleaned=int(state.get("cleaned",0))
	psionic_hits=int(state.get("psionic",0))
	g.bottles=int(state.get("bottles",3))
	place()
	if step==END: g.panel("forward")

func hunting()->bool: return road.hunting() if step==SCOUT else step in [FEED,PACK,HORRORS]

func hint()->String:
	if step==SCOUT: return road.hint()
	match step:
		TRACE: return "Check the kill record"
		FEED,CLEAR: return "2   Stomp remains    •    E   Clear one"
		ROAD: return "Listen for movement past the bend"
		PACK: return "C   Call a full-power Magic Missile"
		PELTS: return "%d of 2 pelts    •    First gold coins"%pelt
		APPROACH,HORRORS: return "Headache    /    Get close and strike quickly"
		FIND: return "Look for a door on the east wall"
		POST,BOOK: return "Near the television screens"
		LOOT: return "Check the time-limited potion"
		ARRIVAL: return "Find the empty wheelchair"
		SCREEN,RULES: return "Face the screens on the back wall"
		_: return "Brandon wants the residents downstairs early"

func nearby(point:Vector2,limit:float):
	var best=null
	for b in bodies:
		var distance=b.pos.distance_to(point)
		if distance<limit:
			best=b
			limit=distance
	return best

func goal()->Vector2:
	if step==SCOUT: return road.goal()
	if hunting():
		var target=g.nearest(g.p,80.)
		if target!=null: return target.pos
	if step in [CLEAR,PELTS]:
		var b=nearby(g.p,80.)
		if b!=null: return b.pos
	return SPOTS.get(step,g.p)

func prompt()->String:
	if step==SCOUT: return road.prompt()
	if step in [FEED,CLEAR] and nearby(g.p,1.84)!=null: return "Destroy the remains"
	if hunting() or g.p.distance_to(goal())>2.05: return ""
	return {TRACE:"Read the kill record",PELTS:"Collect pelt and gold",POST:"Try the mailbox",
		LOOT:"Open the boxes and drink the potion",BOOK:"Let Donut open her mail",
		ARRIVAL:"Help the residents settle in",SCREEN:"Watch the recap",RULES:"Hear the new rules",END:"Review the scouting plan"}.get(step,"")

func interact():
	if step==SCOUT:
		road.interact()
		return
	if step in [FEED,CLEAR]:
		var b=nearby(g.p,1.84)
		if b!=null: consume(b,true)
	elif step==PELTS:
		var b=nearby(g.p,2.1)
		if b!=null:
			consume(b,true)
			pelt+=1
			g.popup(g.p,"PELT   +   GOLD",g.GOLD,2.3)
			if pelt==2:
				step=APPROACH
				g.queue_log("FIRST GOLD","Donut strips both dingoes. Two pelts, and the party’s first gold coins.")
				g.checkpoint()
	else:
		var page={TRACE:"trace",POST:"reject",LOOT:"loot2",BOOK:"mail",ARRIVAL:"collapse",
			SCREEN:"recap",RULES:"patrons",END:"forward"}.get(step,"")
		if page!="": g.panel(page)

func panel_action(page:String,which:int):
	g.paused=""
	if which<0: return
	match page:
		"forward": road.begin(g,self)
		"trace":
			works.sample.queue_free()
			step=FEED
			g.queue_log("GRUB HEMOLYMPH","One vial. Agatha’s kill record means she made it here first.")
			g.notices.clear()
			g.notice("BRINDLE GRUBS    /    LEVEL 2","Stomp the remains before a grub feeds. Killing scavengers attracts more.",g.RED)
			for v in [Vector2(714,93),Vector2(719,90),Vector2(722,95),Vector2(726,91)]: g.spawn("grub",v).alert=true
		"reject": step=LOOT
		"loot2":
			step=BOOK
			g.opened+=g.boxes
			g.boxes=0
			g.queue_log("PUGILISM    /    10","The Cheat Code Potion was time-limited. Its effect is permanent.")
			g.fx.sound("level")
			g.checkpoint()
		"mail":
			step=ARRIVAL
			works.shelter.set_mail(true)
			g.queue_log("SECOND CHANCE","Donut can reanimate a lower-level monster for a short time.")
			g.checkpoint()
		"collapse":
			step=SCREEN
			g.shake=.42
			if not first_closed: collapse()
			g.checkpoint()
		"recap": step=RULES
		"patrons":
			step=END
			g.queue_log("PATRON AUCTION","Three patrons per crawler. Donut has her first follower.")
			g.checkpoint()
			g.panel("forward")

func limit(pos:Vector2)->Vector2:
	if step==SCOUT: return road.limit(pos)
	if step<=TRACE: pos.x=minf(pos.x,713.)
	elif step<=CLEAR: pos.x=minf(pos.x,739.6)
	elif step<=PELTS: pos.x=minf(pos.x,757.5)
	elif step<=HORRORS: pos.x=minf(pos.x,777.7)
	if step>=POST: pos.x=maxf(pos.x,796.6)
	if pos.x>793. and pos.x<798.: pos.y=clampf(pos.y,91.15,94.85)
	if pos.x>=796:
		pos.x=minf(pos.x,823.)
		if absf(pos.x-810.)>3.67: pos.y=clampf(pos.y,91.76,94.3)
		else: pos.y=clampf(pos.y,85.18,96.34)
	return pos

func fallen(e):
	if step==SCOUT:
		road.fallen(e)
		return
	if e.type=="jelly": return
	var corpse=g.make(e.type,e.pos,.48)
	corpse.pose(g.time,0.,0.,0.,0.,.57)
	corpse.rotation.y=e.obj.rotation.y
	var ring=g.fx.ring(e.pos,.79,g.GOLD,.075,true)
	bodies.append({"obj":corpse,"pos":e.pos,"ring":ring,"age":0.})
	if step==FEED and bred+incoming<6: incoming+=1
	if e.type in ["grub","fat_grub"]: g.fx.burst(F.world(e.pos,.31),Color("fffeed"),11)

func consume(b,crushed:bool):
	if not b in bodies: return
	if crushed:
		cleaned+=1
		g.fx.burst(F.world(b.pos,.22),Color("fff6d3"),9)
		g.fx.sound("hit",-14,.62)
	b.ring.queue_free()
	b.obj.queue_free()
	bodies.erase(b)

func stomp():
	if step not in [FEED,CLEAR]: return
	for b in bodies.duplicate():
		if b.pos.distance_to(g.p)<4.2: consume(b,true)

func grow(e,b):
	consume(b,false)
	fed+=1
	e.obj.queue_free()
	e.type="fat_grub"
	e.obj=g.make(e.type,e.pos,.71)
	e.maximum=86.
	e.hp=e.maximum
	e.chill=.5
	g.popup(e.pos,"LEVEL 3",g.RED)
	if fed==1: g.notice("COW-TAILED GRUB","It found a body. Clear the next one with E or stomp with 2.",g.RED,2.5)

func shoot(manual:=false):
	if g.safe or g.dead>0 or g.paused!="" or g.volley>0: return
	if step==SCOUT:
		road.command(manual)
		return
	var target=g.nearest(g.d,10. if manual else 8.)
	if target==null: return
	var cost=6. if target.type=="dingo" else 3.
	if mana<cost: return
	mana-=cost
	g.shoot(g.d,target.pos,target,false,false,int(cost))
	g.fx.sound("bolt",-10,1.3)
	g.cat_timer=1.13
	g.volley=.59

func fight(e,dt):
	if step==SCOUT:
		road.fight(e,dt)
		return
	var stats=g.STATS[e.type]
	for k in ["flash","stun","chill","attack"]: e[k]=maxf(0.,e[k]-dt)
	var dest:Vector2=g.p
	var dist=e.pos.distance_to(g.p)
	var mind=e.type=="jelly"
	var dog=e.type=="dingo"
	var small=e.type=="grub"
	e.pace=0.
	if small:
		var body=nearby(e.pos,15.)
		if body!=null:
			dest=body.pos
			if e.pos.distance_to(dest)<.76 and body.age>.88 and e.stun<=0:
				grow(e,body)
				return
	if e.wind>0:
		e.wind-=dt
		if e.wind<=0:
			e.warning.queue_free()
			e.warning=null
			e.attack=.29
			e.chill=1.65 if mind else 1.1
			if e.stun<=0.:
				if dog:
					e.pos=F.walk(e.pos,e.aim-e.pos,.48,false,false)
					g.fx.sound("slash",-8,1.3)
				if mind: g.fx.wave(e.aim,stats[2],g.LILAC)
				else: g.fx.arc(e.pos,e.pos.direction_to(g.p),stats[2],g.RED,1.91)
				if e.aim.distance_to(g.p)<stats[2] and g.shield<=0.:
					g.hurt(stats[3])
					if mind: psionic_hits+=1
	elif e.stun<=0:
		var dir=e.pos.direction_to(dest)
		g.turn(e.obj,dir,dt)
		if not small and e.chill<=0 and dist<(9. if mind else 5.3 if dog else 1.75):
			e.aim=g.p
			e.duration=1.27 if mind else .67
			e.wind=e.duration
			e.warning=g.fx.ring(g.p,stats[2],g.LILAC if mind else g.RED,.17)
			if mind: g.fx.sound("bolt",-15,.52)
		elif e.pos.distance_to(dest)>(3.4 if mind else .28 if small else 1.1):
			for other in g.units:
				if other==e or other.dying>0: continue
				var delta=e.pos-other.pos
				if delta.length_squared()<1.: dir+=delta.normalized()*.71
			e.pos=F.walk(e.pos,dir.limit_length()*stats[1]*dt,stats[4],false,false)
			e.pace=1.
	if e.force.length()>.1:
		e.pos=F.walk(e.pos,e.force*dt,.42,false,false)
		e.force=e.force.move_toward(Vector2.ZERO,dt*26.)
	e.pos=limit(e.pos)
	e.obj.position=F.world(e.pos)
	var a=(1.-e.wind/e.duration)*.5 if e.wind>0 else 1.-e.attack/.58 if e.attack>0 else 0.
	e.obj.pose(g.time,e.pace,a,e.flash*5.,0.,0.)

func swarm():
	wave+=1
	for i in 4:
		var angle=TAU*(i*.25+.13*wave)
		var e=g.spawn("jelly",Vector2(768,93)+Vector2.from_angle(angle)*Vector2(6.,5.4))
		e.chill=i*.47+.42
		e.alert=true

func tick(dt):
	if g.dead>0: return
	if step==SCOUT:
		road.tick(dt)
		return
	if not first_closed and g.remaining<1.:
		collapse()
	var gripping=(Input.is_physical_key_pressed(KEY_F) or g.swing>0 or g.mouse_down) and not g.safe
	charge=charge+dt if gripping else 0.
	g.hero.set_gauntlet(true,charge>=2.,gripping)
	if step!=PACK: mana=minf(36.,mana+dt*1.67)
	for b in bodies: b.age+=dt
	if step==FEED:
		idle-=dt
		if incoming>0 and idle<=0:
			idle=.47
			incoming-=1
			bred+=1
			var at:Vector2=g.p+Vector2(3.+bred%3,3.5*(-1 if bred%2 else 1))
			at=at.clamp(Vector2(708,89),Vector2(737,97))
			g.spawn("grub",at).alert=true
		if g.units.is_empty() and incoming==0: step=CLEAR
	if step==CLEAR and bodies.is_empty():
		step=ROAD
		g.notices.clear()
		g.notice("THE PATH IS CLEAR","No bodies left for the grubs. A pair of heavy paws scrapes the tile.")
		g.checkpoint()
	if step==ROAD and g.p.x>743.:
		step=PACK
		mana=36.
		g.cat_timer=.16
		g.volley=0.
		for s in [-1,1]:
			var dog=g.spawn("dingo",Vector2(751,93+2.5*s))
			dog.alert=true
			dog.chill=1. if s<0 else .34
		g.notices.clear()
		g.notice("DANGER DINGOES    /    LEVEL 5","Donut is using full-power missiles. Dodge the lunges and press C.",g.LILAC)
	if step==PACK and g.units.is_empty(): step=PELTS
	if step==APPROACH and g.p.x>754. and headache==0.:
		g.notices.clear()
		g.notice("PSIONIC PRESSURE","Carl’s head is pounding. Donut can’t feel a thing.",g.LILAC)
		headache=.13
		pulse=1.
	if step==APPROACH and g.p.x>758.:
		step=HORRORS
		swarm()
	if step==HORRORS and g.units.is_empty():
		if wave==1: swarm()
		else:
			step=FIND
			headache=0.
			g.notice("SAFE ROOM    /    EAST","There’s a bank of screens at the end of the corridor.",g.GREEN)
			g.checkpoint()
	if headache>0:
		pulse-=dt
		headache=move_toward(headache,.68,dt*.37)
		if pulse<=0:
			pulse=2.9
			g.hurt(5)
			g.fx.wave(g.p,.66,g.LILAC,.34)
	if step==FIND and g.p.x>796.7:
		step=POST
		g.safe=true
		g.hp=g.maximum
		g.bottles=3
		g.boxes+=3
		g.notices.clear()
		g.notice("STORM SHELTER","Cots, televisions and a mailbox. The first floor is still counting down.",g.GREEN)
		g.checkpoint()

func collapse():
	first_closed=true
	g.remaining=518400.
	g.fx.sound("boom",-8,.48)
	g.notice("FLOOR ONE    /    COLLAPSED","1,292,526 crawlers remain. Six days on the new floor clock.",g.RED)
