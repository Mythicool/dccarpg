extends RefCounted
## Chapter 41. Parent x/z remain the jump destination. Local x/z belong to
## the last completed transaction, including a fresh start for each patrol.
const F=preload("res://scripts/floor.gd")
const Quarter=preload("res://scripts/quarter.gd")
enum {FIRST,ASH,MEET,BARRY,LEAVE,ROUND,EAST,LANCE,PACK,BENEFITS,SEARCH,TOAST,
	SHARE,SHOWER,MUKTA,BRUSH,SILVER,GOLD,TRANSIT,TRAILER,END}
const PAGES={MEET:"residents41",BARRY:"barry",BENEFITS:"benefits",MUKTA:"override41",
	SILVER:"mechanic41",GOLD:"sapper41",END:"cold_open"}
const TASKS=["Return to the nests","Burn the next clutch","Meet Meadow Lark",
	"Stay with Mrs. McGibbons","See them off","Skirt the stairwell","Find the patrol road",
	"Break the first charge","Clear the second patrol","Check Donut’s menu",
	"Reach the safe room","Try the toaster","Take Carl’s serving","Check the shower",
	"Answer the admin","Brush Donut’s coat","Open the silver box","Open both gold boxes",
	"Report to Mukta","Find the speaker","Waiting in the wings"]
const SPOTS=[Vector2(1325.4,92.1),Vector2(1329.6,97.9),Vector2(1341.5,95.),
	Vector2(1349.,95.),Vector2(1349.,95.),Vector2(1350.,88.5),Vector2(1362.,88.5),
	Vector2(1383.,94.),Vector2(1399.,97.),Vector2.ZERO,Vector2(1411.6,95.),
	Vector2(1417.,92.2),Vector2(1417.,92.2),Vector2(1413.,92.2),Vector2(1419.,95.),
	Vector2(1424.,95.),Vector2(1422.,92.2),Vector2(1422.,92.2),Vector2(1419.,96.),
	Vector2(1459.,92.2),Vector2(1459.,92.2)]
const PROMPTS=["Burn the pupae","Burn another patch","Count the carts","Listen to Mrs. McGibbons",
	"","","","","","Compare both menus","Enter the kitchen","Take Donut’s toast",
	"Give Carl’s slice to Donut","Inspect the wet floor","Hear Mukta out","Find the brush",
	"Check Grease Monkey!","Review the trap award","Leave with Mukta","Listen to Mexx-55","Review the booking"]
var owner:WeakRef
var e:
	get: return owner.get_ref()
var g
var world
var active:=false
var state:=FIRST
var age:=0.
var burning:=0.
var grooming:=0.
var transit:=0.
var loot={}
var enemy:=Vector2.ZERO
var heading:=Vector2.LEFT
var target:=Vector2.ZERO
var running:=false
var mounted:=true
var health:=72
var wind:=0.
var leaping:=0.
var rest:=0.
var attacks:=0
var strike:=0.
var missile:=0.
var auto_aim:=false

static func inventory(n:int)->Dictionary:
	return {"toast":int(n>TOAST)+int(n>SHARE),"tool":int(n>SILVER),"table":int(n>GOLD),
		"triggers":10*int(n>GOLD),"spike":int(n>GOLD),"alarm":int(n>GOLD)}

static func valid(d,landing:Vector2)->bool:
	if not d is Dictionary or not d.has_all(["state","x","z","loot"]): return false
	for k in ["state","x","z"]:
		if typeof(d[k]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(d[k]): return false
	var n=int(d.state)
	if n!=d.state or n<0 or n>END or n==LEAVE or not d.loot is Dictionary: return false
	var kit=inventory(n)
	if kit.size()!=d.loot.size(): return false
	for k in kit:
		if d.loot.get(k)!=kit[k]: return false
	var p=Vector2(d.x,d.z)
	if not F.legal(p,.32,false,false): return false
	if n==FIRST: return p.distance_to(landing)<.1
	if n==PACK: return p.x>=1361. and p.x<=1392. and F.region(p) in [60,61]
	if n in [BENEFITS,SEARCH]: return p.x>=1374.4 and p.x<1409.9 and F.region(p)==61
	if n==TRAILER: return p.distance_to(Quarter.TRAILER+Vector2(-4.,1.))<.1
	if n==ROUND: return p.distance_to(SPOTS[BARRY])<1.95
	# The other checkpoints are written at the previous interaction.
	return p.distance_to(SPOTS[n-1])<1.95

func save()->Dictionary:
	return {"state":state,"x":g.p.x,"z":g.p.y,"loot":loot.duplicate()}

func begin(parent,data:Dictionary={}):
	owner=weakref(parent)
	g=parent.g
	active=true
	state=int(data.get("state",FIRST))
	g.p=Vector2(data.get("x",e.landing.x),data.get("z",e.landing.y))
	g.d=g.p+Vector2(-.86,.38)
	g.tpos=g.p
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.paused=""
	g.safe=state>=TOAST
	g.notices.clear()
	g.popups.clear()
	world=Quarter.new()
	g.add_child(world)
	world.setup_route(self)
	for i in range(61,F.region(g.p)+1):
		if i not in g.discovered: g.discovered.append(i)
	if data.is_empty():
		g.queue_log("MEADOW LARK","The radio goes quiet. Double back along the main hall. Some of the pupae are still alive.")
		g.notice("GOODBYE, MEADOW LARK","Back to the stairs. Follow the gold marker or press E to run ahead.",g.GOLD)
	change(state,data.is_empty())
	if state==END: g.panel("cold_open")

func change(n:int,write:=true):
	state=n
	age=0.
	loot=inventory(n)
	g.click_move=null
	g.mouse_down=false
	g.attack_target=null
	auto_aim=false
	g.dash=0.
	g.swing=0.
	g.slash_time=0.
	strike=0.
	missile=0.
	wind=0.
	leaping=0.
	if fighting():
		enemy=SPOTS[n]
		mounted=true
		health=72
		rest=.15
		heading=Vector2.LEFT
		running=false
		attacks=0
	elif n==BENEFITS: g.queue_log("DANGER DINGO","Donut’s looking at her menu. She wants Carl to check his.")
	if n>=TOAST: g.safe=true
	world.draw_at(self)
	if write and n!=LEAVE and g.remaining>0.: g.checkpoint()

func fighting()->bool: return state in [LANCE,PACK]
func locked()->bool: return state==LEAVE or burning>0. or grooming>0. or transit>0.
func busy()->bool: return locked() or (fighting() and g.p.distance_to(enemy)<8.) or state in [BENEFITS,END]
func wide()->bool: return state in [MEET,BARRY,LEAVE] or fighting()
func task()->String: return TASKS[state]
func hint()->String:
	if burning>0.: return "Scorching the cells…"
	if grooming>0.: return "A quiet moment before the show"
	if transit>0.: return "Transferring to the trailer…"
	match state:
		FIRST: return "E   Run ahead    /    Or walk east" if g.p.x<1310. else "Two patches within reach"
		ASH: return "Cross to the other side"
		MEET: return "Brandon, Imani and Chris arrive"
		BARRY: return "Walk between the two rows"
		LEAVE: return "36 residents    /    Floor Three"
		ROUND,EAST: return "Stay on Two    •    Take the lit rim"
		LANCE,PACK: return "Space   Roll out of the circle" if wind>0. else "F   Punch     C   Magic Missile"
		BENEFITS: return "E    Check for a new tab"
		SEARCH: return "Through the green doorway"
		TOAST,SHARE: return "One serving per crawler"
		SHOWER: return "Someone else was here"
		MUKTA: return "Zev hasn’t called"
		BRUSH: return "Look by the bench"
		SILVER,GOLD: return "Review the two bomb awards"
		TRANSIT: return "Both scratch tickets stay sealed"
		TRAILER: return "Follow the voice"
		_: return "I    Review the ledger"

func goal()->Vector2:
	if fighting(): return enemy
	if state in [BENEFITS,END]: return g.p
	return SPOTS[state]

func prompt()->String:
	if locked() or fighting() or state in [ROUND,EAST]: return ""
	if state==FIRST and g.p.x<1310.: return "Run the clear stretch"
	if state==MEET and age<3.: return ""
	if state!=END and g.p.distance_to(goal())>1.82: return ""
	return PROMPTS[state]

func relocate(p:Vector2):
	g.p=p
	g.d=p+Vector2(-.9,.38)
	g.tpos=p
	g.cam.position=F.world(p,.52)+Vector3(8,16,13)
	g.click_move=null

func interact():
	if prompt()=="": return
	if state in PAGES:
		g.panel(PAGES[state])
		return
	match state:
		FIRST,ASH:
			if state==FIRST and g.p.x<1310.:
				e.elapse(g.p.distance_to(Vector2(1317.,95.))/4.97)
				relocate(Vector2(1317.,95.))
				g.notices.clear()
				return
			burning=1.65
			g.fx.sound("boom",-12,1.3)
			g.notices.clear()
			g.face=g.p.direction_to(nest())
		SEARCH:
			g.queue_log("SAFE ROOM","An industrial kitchen. No staff. One machine is still hot.")
			change(TOAST)
		TOAST:
			g.notices.clear()
			g.notice("MANA TOAST","A burnt triangle that restores mana. Donut saves hers.",g.LILAC)
			change(SHARE)
		SHARE:
			g.queue_log("MANA TOAST","Carl hands his serving to Donut. She stores both slices for later.")
			g.popup(g.d,"MANA TOAST  ×2",g.LILAC)
			change(SHOWER)
		SHOWER:
			g.queue_log("THE SHOWER","The shower is empty. Water still runs between the tiles.")
			g.notices.clear()
			g.notice("INCOMING CALL","A different administrator is on the line.",g.GOLD)
			change(MUKTA)
		BRUSH:
			g.notices.clear()
			g.notice("THE BRUSH","Carl eases a knot out of Donut’s coat. He remembers Bea doing this.",g.LILAC,2.6)
			grooming=2.65
		TRANSIT:
			g.queue_log("LEVEL 11","Still eleven. Mukta interrupts the inventory check and moves them both.")
			transit=1.3
			g.fx.sound("dash")
			g.fx.wave(g.p,3.,g.LILAC,1.2,.37)

func advance(page:String):
	if PAGES.get(state,"")!=page: return
	match state:
		MEET:
			g.queue_log("MEADOW LARK","Brandon, Chris and Imani brought the 36 remaining residents to the stairs.")
			change(BARRY)
		BARRY:
			g.queue_log("MRS. MCGIBBONS","She thought he was Barry. The carts leave for the third floor without the Royal Court.")
			change(LEAVE)
		BENEFITS:
			g.queue_log("RACIAL BENEFITS","Donut glimpsed the tab. Carl couldn’t find it. A bonus against canines is only a theory.")
			change(SEARCH)
		MUKTA:
			g.notices.clear()
			g.queue_log("MUKTA","Zev’s booking is off. Mukta insists they take the higher-paying appearance.")
			change(BRUSH)
		SILVER:
			g.opened+=1
			g.queue_log("GREASE MONKEY!","Silver Mechanic’s Box • Gorgon Marital Aid. Adjust rigidity at a workbench.")
			g.fx.sound("level")
			change(GOLD)
		GOLD:
			g.opened+=2
			g.queue_log("YOU CALL THAT A TRAP?","Gold Sapper’s Boxes • Table + 10 Proximity Triggers for Carl. Spike and Alarm Modules for Donut.")
			g.fx.sound("level")
			change(TRANSIT)
		END: pass

func nest()->Vector2:
	var at=e.road.clutch[12+state].position
	return Vector2(at.x,at.z)

func route(pos:Vector2,dest:Vector2)->Vector2:
	if state in [MEET,BARRY] and dest.x>1338.8 and pos.x<=1338.81 and absf(pos.y-95.)>.48: return Vector2(1338.,95.)
	if state in [LANCE,PACK,SEARCH]:
		if pos.x<1375. and dest.x>1375. and not F.clear_line(pos,dest,.47): return Vector2(1372.,95.)
		if dest.x>1410. and pos.x<1410. and absf(pos.y-95.)>1.3: return Vector2(1408.,95.)
	return dest

func limit(pos:Vector2)->Vector2:
	if state<=ASH:
		pos.x=clampf(pos.x,e.landing.x-6.,1337.)
	elif state in [MEET,BARRY,LEAVE]:
		pos.x=clampf(pos.x,1325.,1351.)
		if pos.x>1338.8:
			if absf(g.p.y-95.)>.68: pos.x=1338.8
			else: pos.y=clampf(pos.y,94.41,95.59)
	elif state in [ROUND,EAST]:
		pos.x=clampf(pos.x,1344.,1350.9 if state==ROUND else 1373.)
		if state==EAST: pos.y=minf(pos.y,90.27)
		pos.y=maxf(pos.y,87.2)
	elif state in [LANCE,PACK,BENEFITS,SEARCH]:
		var west=1361. if state==LANCE or (state==PACK and g.p.x<1374.5) else 1374.5
		pos.x=clampf(pos.x,west,1392. if state==LANCE else 1409.35 if state!=SEARCH else 1414.)
		if pos.x>=1409.5 and absf(pos.y-95.)>1.5:
			if g.p.x<1409.5: pos.x=1409.45
			else: pos.y=clampf(pos.y,93.51,96.49)
	else:
		var center=Quarter.KITCHEN if state<TRAILER else Quarter.TRAILER
		pos.x=clampf(pos.x,center.x-7.05,center.x+5.64)
		pos.y=clampf(pos.y,center.y-3.18,center.y+4.35)
	return pos

func blocked(slot:int)->bool:
	if slot>=5: return false
	if locked(): return true
	if slot==4: return state>=TRAILER
	# Health potions follow the campaign rules until the transfer.
	if slot==3: return state>=TOAST
	return slot!=0 or not fighting()

func click(pos:Vector2)->bool:
	if locked(): return true
	if fighting() and pos.distance_to(enemy)<2.:
		auto_aim=true
		g.click_move=enemy
		if g.p.distance_to(enemy)<2.45: g.cast(0)
		return true
	if prompt()!="" and pos.distance_to(goal())<2.45:
		interact()
		return true
	auto_aim=false
	return false

func action(slot:int)->bool:
	if blocked(slot): return true
	if slot in [3,4]: return false
	if g.dash>0.: return true
	g.face=g.p.direction_to(enemy)
	g.swing=.39
	g.punch=(g.punch+1)%3
	g.cd[0]=.44
	strike=.12
	g.fx.sound("slash")
	return true

func signal_party():
	if not fighting() or missile>0. or g.cat_timer>0.: return
	if g.second.mana<3. or g.d.distance_to(enemy)>11. or not F.clear_line(g.d,enemy,.08):
		g.popup(g.d,"NEED 3 MP" if g.second.mana<3. else "MOVE CLOSER",g.LILAC)
		return
	g.second.mana-=3.
	g.cat_timer=1.05
	missile=.29
	g.fx.sound("bolt")

func anticipation()->float: return .96 if mounted else .68

func hit(damage:int,tint:Color):
	health=maxi(0,health-damage)
	g.popup(enemy,str(damage),tint,2.2)
	g.fx.burst(F.world(enemy,1.),tint,9,1.1)
	if health>0: return
	g.kills+=1
	g.fx.sound("boom",-16.,1.35)
	g.fx.wave(enemy,1.38,Color("bc905d"),.36,.13)
	if mounted:
		mounted=false
		health=60
		wind=0.
		leaping=0.
		rest=.47
		g.fx.burst(F.world(enemy,1.55),g.GOLD,17,1.6)
		g.popup(enemy,"UNSEATED",g.GOLD,2.85)
	else:
		change(PACK if state==LANCE else BENEFITS)

func patrol(dt:float):
	running=false
	if auto_aim:
		if g.input_direction()!=Vector2.ZERO: auto_aim=false
		elif g.p.distance_to(enemy)<2.22:
			g.click_move=null
			g.cast(0)
		else: g.click_move=enemy
	if strike>0.:
		strike=maxf(0.,strike-dt)
		if strike==0.:
			g.fx.arc(g.p,g.face,2.45,g.GOLD,3.)
			if g.p.distance_to(enemy)<2.65: hit(33 if g.punch==0 else 25,g.GOLD)
			if not fighting() or age==0.: return
	if missile>0.:
		missile=maxf(0.,missile-dt)
		g.fx.burst(F.world(g.d.lerp(enemy,1.-missile/.29),.91),g.LILAC,5,.25)
		if missile==0.:
			hit(29,g.LILAC)
			if not fighting() or age==0.: return
	rest=maxf(0.,rest-dt)
	if wind>0.:
		wind=maxf(0.,wind-dt)
		if wind==0.: leaping=.28
	elif leaping>0.:
		var u=minf(1.,dt/leaping)
		enemy=enemy.lerp(target,u)
		leaping=maxf(0.,leaping-dt)
		running=true
		if leaping==0.:
			g.fx.wave(target,1.75,g.RED,.26,.15)
			g.fx.sound("slash",-8,.75)
			if g.p.distance_to(target)<=1.75: g.hurt(27. if mounted else 18.)
			rest=.97 if mounted else .69
	elif rest<=0. and g.p.distance_to(enemy)<12.5 and F.clear_line(enemy,g.p,.48):
		heading=enemy.direction_to(g.p)
		if g.p.distance_to(enemy)>(5.9 if mounted else 3.2):
			enemy=enemy.move_toward(g.p,dt*(4.4 if mounted else 5.2))
			running=true
		else:
			target=g.p
			wind=anticipation()
			attacks+=1
			g.fx.sound("click",-6,.61)

func tick(dt:float):
	age+=dt
	e.road.sink.tick(dt)
	if fighting(): patrol(dt)
	elif burning>0.:
		burning=maxf(0.,burning-dt)
		var spot=nest()
		g.fx.burst(F.world(spot+Vector2.from_angle(g.time*9.)*.56,.42),Color("ff822c"),6,1.26)
		if burning==0.:
			e.elapse(1800.)
			if state==ASH:
				g.queue_log("ONE HOUR","Two patches burned. There are still pupae out by the stairs. The carts have arrived.")
				g.notice("ONE HOUR LATER","We can’t get them all. Clear the lane for Meadow Lark.",g.GOLD)
			else: g.notice("HALF AN HOUR","Cross over to the next clutch of pupae.",g.GOLD)
			change(state+1)
	elif state==LEAVE and age>=4.8: change(ROUND)
	elif state in [ROUND,EAST] and g.p.distance_to(goal())<.91: change(state+1)
	elif grooming>0.:
		grooming=maxf(0.,grooming-dt)
		g.face=g.p.direction_to(g.d)
		if grooming==0.: change(SILVER)
	elif transit>0.:
		transit=maxf(0.,transit-dt)
		if transit==0.:
			g.notices.clear()
			relocate(Quarter.TRAILER+Vector2(-4.,1.))
			g.fx.wave(g.p,2.7,g.LILAC)
			g.notice("RENTAL TRAILER","The deck is freezing. A voice comes over the speaker.",g.LILAC)
			change(TRAILER)
	elif state==TRAILER and g.p.distance_to(goal())<1.82:
		g.notices.clear()
		g.queue_log("MEXX-55","Senegal Production Systems, Unlimited leases the trailer. The Maestro hosts Death Watch Extreme Dungeon Mayhem.")
		change(END)
		g.panel("cold_open")
	world.draw_at(self)

func pose():
	if busy():
		g.sign_ring.hide()
		g.goal_light.hide()
	if fighting() and missile>0.: g.turn(g.cat,enemy-g.d,.1)

func bias()->Vector2:
	if state in [MEET,BARRY,LEAVE]: return Vector2(2.1,0.)
	if fighting(): return (enemy-g.p).limit_length(6.)*.41
	if state in [TOAST,SHARE,SILVER,GOLD,END]: return Vector2(0.,-1.1)
	return Vector2.ZERO
