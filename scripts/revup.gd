extends RefCounted
const F=preload("res://scripts/floor.gd")
const Market=preload("res://scripts/market.gd")
enum { DICE, VOLLEY, RAISE, PRACTICE, LEAFLET, NORTH, CONTACT, SICK, SOUTH, STAND, BURN, FIRE, SUPPLIES, LOOK, END }
const TASKS=["Scout the dice game","Clear the dice players","Raise a fallen slinger","Shoot the raised target",
	"Read the recruitment leaflet","Check the north gallery","Try a close strike","Inspect the infection",
	"Circle the shaft to the south","Stay back and use the sling","Try a Jug O’ Boom","Watch the fire",
	"Salvage the unburned stock","Scout the filling room","Review the ambush plan"]
const STABLE={DICE:Vector2(852,93),LEAFLET:Vector2(863,92),NORTH:Vector2(866,86),
	SOUTH:Vector2(883,83),SUPPLIES:Vector2(881,103),LOOK:Vector2(896,102),END:Vector2(923.5,93)}
const SPOTS={DICE:Vector2(859,93),LEAFLET:Vector2(865.5,86.8),NORTH:Vector2(877,83),
	SOUTH:Vector2(887,103),SUPPLIES:Vector2(894,105.2),LOOK:Vector2(923.5,93),END:Vector2(923.5,93)}
const PAGES={
	"consultants":["The dice game","UNVACCINATED CLURICHAUN    /    REV-UP CONSULTANT    /    LV 3",
		"Three sickly fairy folk. A pair of dice lies between them.",
		"Carl spots three slingshots. Donut already has the first head lined up.",
		"After the fight she can try the spell from the mailbox.",
		"C   Magic Missile    •    Space   Dodge the stones"],
	"leaflet":["The downline","REV-UP    /    TOILET-GRADE MOONSHINE",
		"Sell a jug. Recruit someone else to sell more. Collect a cut of their sales.",
		"Bea once filled the apartment with leggings on much the same promise.",
		"The name at the top of this particular pyramid is Krakaren.",
		"An hour of practice brings Slingshot and Second Chance to level 3."],
	"taint":["The Taint","FIVE MINUTES    /    ALL HEALING BLOCKED",
		"One close kill was enough. Armor didn’t keep it out.",
		"A potion won’t help. Carl decides to stick to the slingshot.",
		"Leaving the bodies here would draw more grubs.",
		"Take the lower gallery. Fire from a distance with F."],
	"salvage":["Every other room","JUG O’ BOOM    /    INCENDIARY DEVICE HANDLING 5",
		"The test worked. It also cost them everything the fire touched.",
		"From now on they’ll burn the remains in every other room.",
		"Donut’s practice pays off. Second Chance reaches level 4.",
		"Keep two jugs in reserve. The last passage leads to the filling room."],
	"guards":["The filling room","CHAPTER 32    /    TWO LAMINAK    /    LEVEL 6",
		"Two winged supervisors watch the crew at the tub. A closed door lies beyond.",
		"The room is worth looting. Carl wants to keep the fight out of it.",
		"Donut can jump inside. Carl will cover the way back.",
		"Checkpoint saved on the approach. The ambush is next."]}
var g
var raid=preload("res://scripts/piper.gd").new()
var s:
	get: return g.second
var world
var step:=DICE
var taint:=0.
var raised
var remains=[]
var stones=[]
var count:=0
var hits:=0
var target
var blaze
var burning
var fire:=0.
var spent:=0
var struck:=0
var supplies
var blocked_for:=0.

func save():
	var state={"step":step,"taint":taint,"hp":g.hp,"count":count,"hits":hits,"spent":spent,"struck":struck}
	if raid.active: state.raid=raid.save()
	return state

func begin(game,parent,state:Dictionary={}):
	g=game
	assert(parent==g.second)
	s.step=s.SCOUT
	if is_instance_valid(s.works): s.works.hide()
	s.first_closed=true
	s.mana=minf(26.,s.mana)
	step=int(state.get("step",DICE))
	if step not in STABLE: step=DICE
	count=int(state.get("count",0))
	hits=int(state.get("hits",0))
	spent=int(state.get("spent",0))
	struck=int(state.get("struck",0))
	taint=float(state.get("taint",0.))
	g.hp=float(state.get("hp",g.hp))
	g.paused=""
	g.safe=false
	g.started=true
	g.p=STABLE[step]
	g.tpos=g.p
	g.d=g.p+Vector2(1,.45)
	g.face=Vector2.RIGHT
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.notices.clear()
	g.click_move=null
	g.swing=0.
	g.slash_time=0.
	g.mouse_down=false
	g.discovered.clear()
	g.discovered.append_array(range(42,F.region(g.p)+1))
	world=Market.new()
	g.add_child(world)
	world.setup()
	world.slate.visible=step==DICE
	world.stock.visible=step<=LEAFLET
	supplies=world.prop("stash",894,105.2,-.62)
	supplies.visible=step<=SUPPLIES
	if step>=LOOK and not state.has("raid"): world.shift(g.time)
	g.hero.set_sling(false)
	if state.is_empty():
		g.queue_log("OVERNIGHT","About 69 billion views and 635 million followers for Carl. Donut has roughly twice his favorites.")
		g.notice("CHAPTER 32    /    THE CLURICHAUNS","Scout the stairwell route before Meadow Lark sets out.")
		g.checkpoint()
	elif step==END:
		if state.has("raid"): raid.begin(g,state.raid)
		else: g.panel("guards")

func hint()->String:
	if raid.active: return raid.hint()
	match step:
		DICE: return "Look for dice on the white tiles"
		VOLLEY: return "C   Missile    •    Space   Dodge"
		RAISE: return "C   Second Chance    /    10 MP"
		PRACTICE: return "F   Slingshot    •    %d of 3 hits"%hits
		LEAFLET: return "Check the open crate"
		NORTH: return "Follow the green stripe"
		CONTACT: return "F   Strike the lone consultant"
		SICK: return "E   Examine the debuff"
		SOUTH: return "Follow the orange stripe"
		STAND: return "F   Slingshot    •    C   Missile"
		BURN: return "1   Throw at the remains"
		FIRE: return "Burning    /    %d seconds"%ceili(fire)
		SUPPLIES: return "Look by the south wall"
		_: return "Keep quiet near the tub"

func hunting()->bool: return raid.busy() if raid.active else step in [VOLLEY,CONTACT,STAND]
func sling()->bool: return raid.sling() if raid.active else step in [PRACTICE,STAND]

func goal()->Vector2:
	if raid.active: return raid.goal()
	if hunting():
		var e=g.nearest(g.p,60.)
		if e!=null: return e.pos
		for unit in g.units:
			if unit.dying<=0: return unit.pos
	if step==PRACTICE and raised!=null: return raised.pos
	if step==RAISE and not remains.is_empty(): return remains.front().pos
	if step in [BURN,FIRE] and not remains.is_empty(): return pile()
	return SPOTS.get(step,g.p)

func prompt()->String:
	if raid.active: return raid.prompt()
	if step==SICK: return "Read the Taint warning"
	if g.p.distance_to(goal())>2.: return ""
	return {DICE:"Examine the dice players",LEAFLET:"Read the Rev-Up leaflet",SUPPLIES:"Recover the spare jugs",
		LOOK:"Count the guards",END:"Review the ambush"}.get(step,"")

func interact():
	if raid.active:
		raid.interact()
		return
	var page={DICE:"consultants",LEAFLET:"leaflet",SICK:"taint",SUPPLIES:"salvage",LOOK:"guards",END:"guards"}.get(step,"")
	if step==LOOK:
		step=END
		g.checkpoint()
	if page!="": g.panel(page)

func panel_action(page:String,which:int):
	g.paused=""
	if which<0: return
	match page:
		"consultants":
			step=VOLLEY
			g.cat_timer=.25
			for v in [Vector2(864,91.2),Vector2(866,93.3),Vector2(863.6,94.6)]: spawn(v,.93)
		"leaflet":
			step=NORTH
			world.stock.hide()
			g.remaining=maxf(0.,g.remaining-3600.)
			s.mana=26.
			g.notice("SLINGSHOT 3    /    SECOND CHANCE 3","An hour on the outer ring. Donut can keep a target moving for three minutes.",g.LILAC)
			g.checkpoint()
		"taint":
			step=SOUTH
			clear_bodies()
			g.checkpoint()
		"salvage":
			supplies.hide()
			step=LOOK
			g.notice("TWO JUGS SAVED","The corridor turns east. Stay back until you know who’s guarding it.")
			g.checkpoint()
		"guards":
			step=END
			raid.begin(g)

func spawn(at:Vector2,delay:float):
	var e=g.spawn("slinger",at)
	e.alert=true
	e.chill=delay
	e.obj.rotation.y=atan2(g.p.x-at.x,g.p.y-at.y)

func limit(pos:Vector2)->Vector2:
	if raid.active: return raid.limit(pos)
	if step<=LEAFLET: pos.x=minf(pos.x,869.4)
	if step in [NORTH,CONTACT,SICK]: pos.y=minf(pos.y,96.)
	if step<LOOK: pos.x=minf(pos.x,906.5)
	if step in [SOUTH,STAND,BURN,FIRE,SUPPLIES]: pos.x=maxf(pos.x,870.6)
	pos.x=minf(pos.x,924.65)
	return pos

func blocked(i:int)->bool:
	if raid.active: return raid.blocked(i)
	if i==4: return taint>0
	if i==1: return step!=BURN
	if i==2: return true
	if i==0: return step!=CONTACT and not sling()
	return false

func action(slot:int)->bool:
	if slot==4 and taint>0:
		if blocked_for<=0:
			g.popup(g.p,"HEALING BLOCKED",g.RED,2.1)
			blocked_for=1.2
		return true
	if raid.active: return raid.action(slot)
	if blocked(slot): return true
	if slot==1:
		var dest=pile()
		if g.p.distance_to(dest)>10. or not F.clear_line(g.p,dest):
			g.popup(g.p,"MOVE CLOSER",g.GOLD)
			return true
		g.face=g.p.direction_to(dest)
		g.swing=.39
		step=FIRE
		fire=75.
		spent+=1
		blaze=world.prop("jug",g.p.x,g.p.y)
		blaze.set_lit(true)
		launch(g.p,dest,"fire",null,blaze)
		return true
	if slot==0 and sling():
		if step==PRACTICE and (target!=null or not stones.is_empty()): return true
		target=raised if step==PRACTICE else g.nearest(g.p,12.)
		if target==null or g.p.distance_to(target.pos)>12. or not F.clear_line(g.p,target.pos,.1):
			g.popup(g.p,"MOVE INTO RANGE",g.GOLD)
			return true
		g.hero.set_sling(true)
		g.face=g.p.direction_to(target.pos)
		g.swing=.39
		g.cd[0]=.42
		g.slash_time=.145
		g.fx.sound("slash",-12,1.5)
		return true
	return false

func strike()->bool:
	if raid.active: return raid.strike()
	if target==null: return false
	if target.dying<=0: launch(g.p,target.pos,"shot",target)
	target=null
	return true

func command(manual:bool):
	if raid.active:
		raid.command(manual)
		return
	if step==RAISE and manual:
		var b=remains.front()
		if g.p.distance_to(b.pos)>10. or not F.clear_line(g.p,b.pos):
			g.popup(g.p,"GET CLOSER",g.GOLD)
			return
		if s.mana<10:
			g.popup(g.p,"NEED 10 MP",g.LILAC)
			return
		s.mana-=10
		raised=b
		raised.age=0.
		raised.obj.set_raised(true)
		raised.ring.hide()
		count+=1
		g.fx.wave(b.pos,1.48,g.LILAC)
		g.fx.sound("bolt",-9,.71)
		g.popup(b.pos,"SECOND CHANCE",g.LILAC)
		step=PRACTICE
		return
	if step not in [VOLLEY,STAND]: return
	var e=g.nearest(g.d,12. if manual else 11.)
	if e==null or s.mana<3: return
	s.mana-=3
	g.shoot(g.d,e.pos,e,false,false,3)
	g.fx.sound("bolt",-9,1.15)
	g.cat_timer=1.13
	g.volley=.59

func launch(src:Vector2,dest:Vector2,kind:String,unit=null,obj=null):
	if obj==null:
		var mesh=SphereMesh.new()
		mesh.radius=.092
		mesh.height=.184
		obj=g.fx.geo(world,mesh,g.fx.mat(Color("513023")),F.world(src,1.1))
	var start:Vector3=g.hero.sling_tip() if kind=="shot" else F.world(src,.93)
	stones.append({"from":start,"to":F.world(dest,.73 if kind=="shot" else .16),"kind":kind,
		"unit":unit,"obj":obj,"age":0.,"duration":.61 if kind=="fire" else .16+.019*src.distance_to(dest)})

func travel(dt):
	for stone in stones.duplicate():
		stone.age+=dt
		var t=clampf(stone.age/stone.duration,0.,1.)
		stone.obj.position=stone.from.lerp(stone.to,t)+Vector3.UP*sin(PI*t)*(2.6 if stone.kind=="fire" else .34)
		stone.obj.rotate_x(dt*5.)
		if t<1.: continue
		stone.obj.queue_free()
		stones.erase(stone)
		var dest=Vector2(stone.to.x,stone.to.z)
		match stone.kind:
			"fire":
				g.blast(dest,3.9)
				burning=preload("res://scripts/world.gd").new()
				world.add_child(burning)
				burning.rng.seed=3209
				for b in remains:
					b.ring.hide()
					burning._torch(F.world(b.pos,.18),1.65,4.6,4.4)
					burning._torch(F.world(b.pos+Vector2(.4,-.24),.07),1.14,0.)
					burning._torch(F.world(b.pos-Vector2(.28,.18),.08),.85,0.)
				g.notices.clear()
				g.notice("JUG O’ BOOM    /    75 SECONDS","Time advances while the fire burns. Check what the flames leave behind.",g.GOLD)
			"hostile":
				g.fx.burst(F.world(dest,.12),Color("9d645b"),5)
				if g.p.distance_to(dest)<1.32 and g.shield<=0:
					struck+=1
					g.hurt(12)
			"shot":
				if stone.unit==raised and raised!=null:
					hits+=1
					g.popup(raised.pos,"SLINGSHOT +1",g.GOLD,1.6)
					g.fx.sound("hit",-10)
					g.fx.burst(F.world(raised.pos,.76),g.LILAC,8)
					raised.obj.queue_free()
					raised.ring.queue_free()
					remains.erase(raised)
					raised=null
					step=LEAFLET if remains.is_empty() else RAISE
					if step==LEAFLET:
						world.slate.hide()
						g.hero.set_sling(false)
						g.checkpoint()
				elif stone.unit.has("type") and stone.unit.dying<=0: g.damage(stone.unit,52,g.GOLD,Vector2.ZERO)

func fight(e,dt):
	for k in ["flash","stun","chill","attack"]: e[k]=maxf(0.,e[k]-dt)
	var dist=e.pos.distance_to(g.p)
	g.turn(e.obj,g.p-e.pos,dt)
	if e.wind>0:
		e.wind-=dt
		if e.wind<=0:
			e.warning.queue_free()
			e.warning=null
			e.attack=.29
			e.chill=1.4
			launch(e.pos,e.aim,"hostile")
			g.fx.sound("slash",-15,1.22)
	elif e.chill<=0 and dist<=11. and F.clear_line(e.pos,g.p,.15):
		e.aim=g.p
		e.duration=.91
		e.wind=e.duration
		e.warning=g.fx.ring(g.p,1.32,g.RED,.18)
	var a=(1.-e.wind/e.duration)*.5 if e.wind>0 else 1.-e.attack/.58 if e.attack>0 else 0.
	e.obj.pose(g.time,0.,a,e.flash*5.,0.,0.)

func fallen(e):
	if raid.active:
		raid.fallen(e)
		return
	var obj=g.make("slinger",e.pos,.46)
	obj.pose(g.time,0.,0.,0.,0.,1.)
	obj.rotation.y=e.obj.rotation.y
	remains.append({"obj":obj,"pos":e.pos,"ring":g.fx.ring(e.pos,.76,g.LILAC,.07,true),"dying":0.,"age":0.})
	if step==CONTACT:
		taint=300.
		g.popup(g.p,"THE TAINT",g.RED,2.25)
		g.notice("THE TAINT    /    5 MIN","No healing. Use ranged attacks on the next group.",g.RED)
		step=SICK

func clear_bodies():
	for b in remains:
		b.obj.queue_free()
		b.ring.queue_free()
	remains.clear()

func pile()->Vector2:
	var v=Vector2.ZERO
	for b in remains: v+=b.pos
	return v/maxi(remains.size(),1)

func tick(dt):
	if g.dead>0: return
	if raid.active:
		raid.tick(dt)
		return
	if step>=LOOK and g.p.x>906.: world.shift(g.time)
	# Skip uneventful waiting, but deduct every skipped second from both clocks.
	var accelerated=minf(fire,dt*15.) if step==FIRE and fire>0 and not is_instance_valid(blaze) else 0.
	g.remaining=maxf(0.,g.remaining-accelerated)
	taint=maxf(0.,taint-dt-accelerated)
	blocked_for=maxf(0.,blocked_for-dt)
	s.mana=minf(26.,s.mana+(dt+accelerated)*1.85)
	g.hero.set_gauntlet(true,false,false)
	if g.swing<=0: g.hero.set_sling(false)
	travel(dt)
	if step==VOLLEY and g.units.is_empty():
		step=RAISE
		g.notice("LOOT    /    SLINGSHOT","C raises one fallen target. Fire the sling with F. Repeat for all three.",g.LILAC)
	if step==PRACTICE and raised!=null:
		raised.age+=dt
		g.turn(raised.obj,g.p-raised.pos,dt)
		raised.obj.pose(g.time,.35,0.,0.,0.,0.)
		raised.obj.position=F.world(raised.pos+Vector2(.37*sin(raised.age*2.),.0))
		if raised.age>20. and target==null and stones.is_empty():
			raised.obj.set_raised(false)
			raised.obj.position=F.world(raised.pos)
			raised.obj.pose(g.time,0.,0.,0.,0.,1.)
			raised.ring.show()
			raised=null
			step=RAISE
	if step==NORTH and g.p.distance_to(SPOTS[NORTH])<2.:
		step=CONTACT
		spawn(Vector2(881,83),.4)
	if step==SOUTH and g.p.distance_to(SPOTS[SOUTH])<2.:
		step=STAND
		for i in 4: spawn(Vector2(880+2*(i%2),101.3+3.4*floori(i/2.)),i*.28+.14)
	if step==STAND and g.units.is_empty():
		step=BURN
		g.hero.set_sling(false)
		g.notice("INCENDIARY DEVICE HANDLING    /    5","Test a jug on the fallen group with 1. Stay clear of the flames.")
	if step==FIRE and accelerated>0:
		var before=fire
		fire=maxf(0.,fire-dt-accelerated)
		if floori(before/4.)!=floori(fire/4.):
			for b in remains: g.fx.burst(F.world(b.pos,.27),Color("ff8030"),10,1.1)
			if g.p.distance_to(pile())<3.3: g.hurt(4)
		if fire<=0:
			burning.queue_free()
			clear_bodies()
			step=SUPPLIES
			g.checkpoint()
