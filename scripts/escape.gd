extends RefCounted
## Chapter 40. Checkpoint only between transactions, never while a fuse is live.
const F=preload("res://scripts/floor.gd")
const Road=preload("res://scripts/runway.gd")
enum { TEST, WATCH, BUILD, READY, OPEN, UNO, TRIGGER, JAR, GRAVITY, BOLA, BROOD,
	SHRED, SPARK, BREACH, OIL, BAIL, CRASH, LURE, CAST, FUSE, FALL, RADIO, END }
const STABLE=[TEST,BUILD,READY,UNO,BREACH,LURE,RADIO,END]
const TASKS=["Test Imani’s idea","Time its return","Finish the launcher","Bring the bike to the door",
	"Get clear of the restaurant","Release Baby Uno","Fire the detonator","Drop a Boom Jar Baby",
	"Reverse Gravity!","Slow the elemental","Reach the pupa mounds","Release the shredder",
	"Ignite the shredder","Boiler breach!","Slick the approach","Jump off the bike","Let the bike go",
	"Line up Puddle Jumper","Set the last bomb","Hold your ground","Watch the stairwell",
	"Send the all-clear","The way is open"]
const DOOR=Vector2(1065.,95.)
const HOLE=Vector2(1356.,95.)
const RIM=Vector2(1351.35,95.)
const START=Vector2(1137.,95.)
const RANGE_M=152.4
const DELAY=10.
const RETURN_TIME=Road.RETURN_SECONDS
const BANDS=[Vector2(1166.,92.5),Vector2(1217.,97.5),Vector2(1267.,92.5)]
const Farewell=preload("res://scripts/farewell.gd")
var next=Farewell.new()
var flight_ref:WeakRef
var f:
	get: return flight_ref.get_ref()
var g
var road
var active:=false
var state:=TEST
var age:=0.
var heat:=0.
var turn:=0.
var speed:=0.
var gap:=14.
var delay:=0.
var hits:=0
var chain:=false
var oil:=false
var ruptured:=false
var steer_to:=95.
var landing:=Vector2.ZERO
var achievement_count:=0
var jump_origin:=Vector2.ZERO
var surge:=Vector2(1061.8,95.)
var ball
var launch:=Vector3.ZERO
var remote:=Vector2.ZERO
var viewers:=false
var bail_from:=Vector2.ZERO
var missile:=0.

static func valid(data,p:Vector2,weights:int)->bool:
	if not data is Dictionary or not data.has_all(["state","hits","gap","heat","achievements"]): return false
	for key in ["state","hits","gap","heat","achievements"]:
		if typeof(data[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(data[key]): return false
	var n=int(data.state)
	if data.has("farewell") and (n!=END or not Farewell.valid(data.farewell,p)): return false
	if n not in STABLE or data.state!=n or data.hits<0 or data.hits>3 or data.hits!=int(data.hits): return false
	if data.gap<0 or data.gap>32 or data.heat<0 or data.heat>1: return false
	if data.achievements!=(2 if n>=RADIO else 0) or weights!=int(n<READY): return false
	if n<=READY: return F.region(p)==56
	if n==UNO: return p.distance_to(START)<.1 and data.gap>=12.
	if n==BREACH: return absf(p.x-1314.)<.5 and absf(p.y-95.)<=3.6 and data.heat<.85
	if n==LURE: return p.distance_to(RIM)<4.2 and p.distance_to(HOLE)>=4.
	return p.x>1196. and p.x<1202. and absf(p.y-95.)<=3.

func save()->Dictionary:
	assert(state in STABLE)
	var out={"state":state,"hits":hits,"gap":gap,"heat":heat,"achievements":achievement_count}
	if next.active: out.farewell=next.save()
	return out

func begin(owner,data:Dictionary={}):
	flight_ref=weakref(owner)
	g=owner.g
	active=true
	state=int(data.get("state",TEST))
	hits=int(data.get("hits",0))
	heat=float(data.get("heat",0.))
	gap=float(data.get("gap",14.))
	achievement_count=int(data.get("achievements",0))
	chain=state>=BREACH
	ruptured=chain
	viewers=chain
	oil=state>=LURE
	steer_to=g.p.y
	road=Road.new()
	g.add_child(road)
	road.setup_chase(self)
	if state==UNO: speed=8.
	if state==BREACH: speed=3.
	if state>=UNO:
		g.face=Vector2.RIGHT
		g.safe=false
		g.d=g.p+Vector2(-1.,.45)
		if state>=RADIO: landing=g.p
		for i in range(57,61 if state>=LURE else F.region(g.p)+1):
			if not i in g.discovered: g.discovered.append(i)
	if data.has("farewell"): next.begin(self,data.farewell)
	elif state==END: g.panel("stairs_clear")
	if data.is_empty():
		g.queue_log("IMANI","Opening the door might get an attacker expelled for violating the safe zone. Try a quick test.")
		g.notice("BIG SHOT CHICKEN","Test the west door before finishing the launcher.",g.GOLD)
		g.checkpoint()
	road.draw_at(self,0.)

func change(n:int):
	state=n
	age=0.
	g.click_move=null
	g.mouse_down=false
	g.dash=0.
	g.swing=0.
	g.attack_target=null
	if state in STABLE and g.remaining>0.: g.checkpoint()

func task()->String:
	if next.active: return next.task()
	if state==BROOD and ruptured: return "Get past the hornets"
	if state==JAR and g.p.x<1160.: return "Pass the first swarm"
	if state==BOLA and g.p.x<1190.: return "Wait for it to close in"
	return TASKS[state]
func locked()->bool:
	if next.active: return next.locked()
	return state==WATCH or state in [CAST,FUSE,FALL] or (state>=OPEN and state<=CRASH)
func busy()->bool: return next.busy() if next.active else locked() or state>=RADIO
func wide()->bool: return next.wide() if next.active else state>=UNO and state<=FALL
func mounted()->bool: return state>=UNO and state<=BAIL
func lost_bike()->bool: return state>=LURE or (state==CRASH and age>=1.3)
func visible_threat()->bool:
	return state<RADIO and (state!=WATCH or age>RETURN_TIME-6.) and (state!=OPEN or age<.23) and (state!=FALL or age<1.35)
func spent()->int:
	return 3 if state>=SPARK else 2 if state>=GRAVITY else 1 if state>=TRIGGER else 0

func hint()->String:
	if next.active: return next.hint()
	match state:
		TEST: return "West door   •   Open it briefly"
		WATCH: return "Watch the main hall on the left"
		BUILD: return "Take the weights to the bench"
		READY: return "Go west   •   Sidecar removed"
		OPEN: return "Donut has the release lever"
		UNO: return "1    Release the first bomb"
		TRIGGER: return "Wait for it to roll clear" if age<.7 else "1    Trigger Baby Uno"
		JAR: return "W / S    Steer past the grubs" if g.p.x<1160. else "1    Send a fire jar down the ramp"
		GRAVITY: return "The bomb is coming back!"
		BOLA: return "Keep clear of the marked lanes" if g.p.x<1190. else "2    Throw the chain bola"
		BROOD: return "They’re distracting it!" if ruptured else "Avoid the striped lanes"
		SHRED: return "1    Drop a Shredder Baby"
		SPARK: return "Wait for the fuse to clear" if age<.48 else "C    Magic Missile on the fuse"
		BREACH: return "F    Push the engine harder"
		OIL: return "2    Pour goblin oil"
		BAIL: return "Hold on until the chamber" if g.p.x<1339. else "Space    Bail out together"
		CRASH: return "The empty chopper goes over"
		LURE: return "C    Jump when you reach the rim"
		CAST: return "1    Place the last bomb"
		FUSE: return "Puddle Jumper is counting down"
		FALL: return "Mobs can’t descend"
		RADIO: return "C    Contact Brandon"
		_: return "I    Check the ledger"

func goal()->Vector2:
	if next.active: return next.goal()
	match state:
		TEST,WATCH,READY,OPEN: return DOOR
		BUILD: return f.TOOLS
		RADIO,END: return landing
		LURE,CAST,FUSE,CRASH: return RIM
		_: return HOLE

func prompt()->String:
	if next.active: return next.prompt()
	if state==READY and f.a.jump_cd>0. and g.p.distance_to(DOOR)<=1.92: return "Wait for Puddle Jumper"
	if state==WATCH and age>=1.1 and age<RETURN_TIME-6.: return "Wait for the return"
	if state==RADIO: return "Radio Brandon"
	if state==END: return "Review the all-clear"
	if g.p.distance_to(goal())>1.92: return ""
	match state:
		TEST: return "Crack the door"
		BUILD: return "Build with Brandon"
		READY: return "Eject it and ride"
		LURE: return "Start Puddle Jumper"
	return ""

func elapse(seconds:float):
	f.a.skip_time(seconds)
	f.cooldown=maxf(0.,f.cooldown-seconds)

func eject():
	g.fx.sound("dash",-4,.65)
	g.fx.wave(Vector2(1061.6,95.),3.9,g.LILAC,.72,.35)
	g.shake=.16

func interact():
	if next.active:
		next.interact()
		return
	if prompt()=="": return
	match state:
		TEST:
			eject()
			change(WATCH)
		WATCH:
			elapse(RETURN_TIME-6.-age)
			age=RETURN_TIME-6.
		BUILD:
			# Represent the hours of work once, before committing the new rig.
			elapse(minf(7200.,maxf(0.,g.remaining-3800.)))
			f.inventory.weights=0
			if f.a.full>0: f.a.full-=1
			g.fx.sound("level")
			g.queue_log("MOTHER OF ALL BOMBS","Carl paints the name. Brandon prefers Bomb Chicken. The weights are fitted and the sidecar is off.")
			g.queue_log("SAFE ROOM","The dynamite looks inert inside, but the timer keeps running. The last heavy bomb stays in Carl’s inventory.")
			g.notice("BOMB CHICKEN","Brandon’s name sticks. Donut likes it too.",g.GOLD)
			change(READY)
		READY:
			if f.a.jump_cd>0.:
				if g.remaining-f.a.jump_cd<3800.:
					g.notice("COOLDOWN","Too little time left to wait for Puddle Jumper.",g.RED)
					return
				elapse(f.a.jump_cd)
				return
			if g.remaining<=3700.:
				g.notice("SAFE ROOMS CLOSED","The escape window has passed.",g.RED)
				return
			eject()
			change(OPEN)
		LURE,RADIO: signal_party()
		END: g.panel("stairs_clear")

func signal_party():
	if next.active:
		next.signal_party()
		return
	if state==SPARK and age>=.48 and missile<=0. and g.second.mana>=3.:
		g.second.mana-=3.
		g.fx.sound("bolt")
		missile=.24
		g.fx.wave(g.d,1.15,g.LILAC,.22)
	elif state==LURE and g.p.distance_to(RIM)<=1.92:
		if f.a.jump_cd>0. or g.second.mana<20.:
			g.popup(g.p,"SPELL NOT READY",g.RED)
			return
		jump_origin=g.p
		landing=g.p-Vector2.RIGHT*RANGE_M
		if not F.clear_line(g.p,landing,.15): return
		g.second.mana-=20.
		f.a.jump_cd=18000.
		delay=DELAY
		g.fx.sound("bolt")
		g.fx.wave(g.p,2.2,g.LILAC)
		change(CAST)
	elif state==RADIO:
		g.queue_log("BRANDON","Bring the survivors now. The stairwell is clear for the moment.")
		change(END)
		g.panel("stairs_clear")

func route(pos:Vector2,dest:Vector2)->Vector2:
	if next.active: return next.route(pos,dest)
	if state>=LURE: return dest
	if state>=UNO: return pos
	# Pass the edge of the low booth on the centre aisle.
	if dest.x>1079. and pos.y>=98.: return Vector2(pos.x,96.)
	return dest

func limit(pos:Vector2)->Vector2:
	if next.active: return next.limit(pos)
	if state<=READY:
		pos.x=maxf(pos.x,1063.4)
		for rect in f.World.Diner.BLOCKS:
			var obstacle=rect.grow(.32)
			obstacle.position+=f.World.HALL
			if obstacle.has_point(pos):
				if not obstacle.has_point(Vector2(g.p.x,pos.y)): pos.x=g.p.x
				else: pos.y=g.p.y
		return pos
	if state==LURE:
		pos.x=clampf(pos.x,1345.,1351.95)
		pos.y=clampf(pos.y,91.,99.)
	if state>=RADIO:
		pos.x=clampf(pos.x,landing.x-7.,landing.x+7.)
	return pos

func blocked(slot:int)->bool:
	if next.active: return next.blocked(slot)
	match slot:
		0: return state!=BREACH
		1: return state not in [UNO,TRIGGER,JAR,SHRED,CAST] or (state==TRIGGER and age<.7) or (state==JAR and g.p.x<1160.)
		2: return state not in [BOLA,OIL] or (state==BOLA and g.p.x<1190.)
		3: return state!=BAIL or g.p.x<1339.
		4: return state in [WATCH,OPEN,CRASH,CAST,FUSE,FALL]
	return false

func click(pos:Vector2)->bool:
	if next.active: return next.click(pos)
	if mounted():
		steer_to=clampf(pos.y,91.6,98.4)
		return true
	if state in [TEST,WATCH,BUILD,READY,LURE,RADIO,END] and pos.distance_to(goal())<2. and prompt()!="":
		interact()
		return true
	return false

func release(kind:String):
	g.fx.sound("slash")
	road.rack.fire(kind)
	launch=road.rack.muzzle.global_position
	remote=Vector2(launch.x,launch.z)
	ball=road.rack.payload(kind)
	road.add_child(ball)
	ball.visible=false

func boom(at:Vector2):
	if is_instance_valid(ball): ball.queue_free()
	ball=null
	g.shake=.24
	g.fx.sound("boom")
	g.fx.wave(at,3.8,Color("ff962c"),.56,.41)
	for i in 10:
		g.fx.burst(F.world(at+Vector2.from_angle(2.4*i)*(.25*i),.46),Color("ff8831"),7,1.33)

func action(slot:int)->bool:
	if next.active: return next.action(slot)
	if blocked(slot): return true
	if slot==4: return false
	match state:
		UNO:
			release("uno")
			change(TRIGGER)
		TRIGGER:
			boom(remote)
			gap=minf(16.5,gap+5.)
			g.queue_log("BABY UNO","Carl fires the remote detonator. Donut has the next jar ready.")
			change(JAR)
		JAR:
			release("jar")
			change(GRAVITY)
		BOLA:
			g.fx.sound("slash")
			chain=true
			gap=minf(15.,gap+5.)
			change(BROOD)
		SHRED:
			release("shredder")
			change(SPARK)
		BREACH:
			g.fx.sound("dash",-5,.65)
			speed=10.
			change(OIL)
		OIL:
			oil=true
			g.fx.sound("gulp")
			change(BAIL)
		BAIL:
			bail_from=g.p
			g.fx.sound("dash")
			change(CRASH)
		CAST:
			ball=road.rack.payload("last")
			road.add_child(ball)
			ball.position=F.world(RIM,.25)
			ball.rotation.y=PI*.5
			g.fx.sound("open")
			change(FUSE)
	return true

func die(msg:String):
	g.notices.clear()
	g.notice("ESCAPE FAILED",msg,g.RED)
	f.fail()

func ride(dt:float):
	var old=g.p.x
	var axis=float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	if axis!=0.: steer_to=clampf(g.p.y-axis*.96,91.6,98.4)
	if g.click_move!=null:
		steer_to=clampf(g.click_move.y,91.6,98.4)
		g.click_move=null
	if state>=OIL: steer_to=95.
	turn=move_toward(turn,clampf((g.p.y-steer_to)*1.2,-1.,1.),dt*6.)
	g.p.y=clampf(g.p.y-turn*dt*5.6,91.6,98.4)
	g.p.x+=speed*dt
	g.face=Vector2.RIGHT
	g.pace=0.
	if not viewers and g.p.x>=1160.:
		viewers=true
		g.notice("PRINCESS DONUT","One trillion viewers, and they’re watching us run.",g.LILAC,2.5)
	for b in BANDS:
		if old<b.x and g.p.x>=b.x and absf(g.p.y-b.y)<3.05:
			g.hurt(21.)
			hits+=1
			gap-=1.
			if g.dead>0: return
	if state<BREACH:
		speed=8.
		heat=clampf((g.p.x-START.x)/228.,0.,.78)
		gap-=dt*(1.1 if not chain else .43)
		if gap<3. or (g.p.x>=1268. and not chain):
			die("Keep releasing payloads. Throw the chain before the mounds.")
			return
		if state==BROOD and g.p.x>=1282. and not ruptured: change(SHRED)
		if g.p.x>=1314.:
			if not ruptured:
				die("Burst the pupa mounds with the shredder and Magic Missile.")
				return
			gap=21.
			heat=.78
			speed=3.
			g.fx.sound("boss")
			g.notice("BOILER BREACH","The hornets bought a few seconds. Open the throttle!",g.RED,2.5)
			change(BREACH)
	elif state==BREACH:
		speed=3.
		heat+=dt*.048
		if heat>=1.: die("Push through the breach with F.")
	elif state in [OIL,BAIL]:
		heat=minf(1.,heat+dt*.043)
		if g.p.x>=1337.:
			speed=3.2
			if state==OIL and g.p.x>1341.: die("Lay an oil slick before the lip.")
			if state==BAIL and g.p.x>=1351.: die("Jump off before the chopper goes over.")
		if state==BAIL and g.p.x<1339.: speed=10.

func tick(dt:float):
	if next.active:
		next.tick(dt)
		return
	age+=dt
	if mounted():
		ride(dt)
		if g.dead>0.: return
		if state in [TRIGGER,GRAVITY,SPARK]:
			var t=maxf(0.,age-.16)
			if not ball.visible and age>=.16: launch=road.rack.muzzle.global_position
			ball.visible=age>=.16
			var rise=0.
			remote=Vector2(launch.x-minf(3.,t*4.),launch.z)
			if state==GRAVITY:
				var u=smoothstep(.28,1.55,age)
				remote=remote.lerp(g.p+Vector2(-2.,.25),u)
				rise=4.*sin(PI*u)
			elif state==SPARK:
				remote=remote.lerp(Vector2(1280.,91.75),smoothstep(0.,.38,t))
			ball.position=F.world(remote,.25+maxf(0.,launch.y-.25-t*3.9)+rise)
			ball.rotation=Vector3(-4.07-t*9.,PI*.5,0.)
			if state==SPARK and missile>0.:
				missile=maxf(0.,missile-dt)
				var to=F.world(remote,.35)
				var src=road.rack.perch.global_position+Vector3.UP*.55
				g.fx.burst(src.lerp(to,1.-missile/.24),g.LILAC,4,.26)
				if missile<=0.:
					g.fx.wave(remote,3.7,g.LILAC,.47,.36)
					boom(remote)
					ruptured=true
					road.hatch()
					g.queue_log("SHREDDER","Donut ignites the unlit bomb. Half-formed hornets break loose. The elemental turns on them.")
					change(BROOD)
			if state==GRAVITY and age>=1.55:
				boom(remote)
				g.hurt(24.)
				g.notice("REVERSE GRAVITY","The jar bursts over the trailer. Throw the chain!",g.RED,2.2)
				change(BOLA)
	elif state==WATCH and age>=RETURN_TIME:
		g.fx.sound("boom",-5,.64)
		g.shake=.3
		g.queue_log("DOOR TEST","Back through the main hall in 90 seconds. Other runs took 75 to 120. It kills moving grubs and ignores the pupae.")
		g.notice("THE POUNDING STARTS AGAIN","Back to the weights. Brandon is ready.",g.GOLD)
		change(BUILD)
	elif state==OPEN and age>=1.25:
		# Cut over the clear stretch. Time spent riding still counts against both clocks.
		elapse(75.-age)
		g.queue_log("MAIN HALL","The first stretch is clear. Seventy-five seconds later the elemental is back.")
		g.p=START
		steer_to=START.y
		g.d=START+Vector2.LEFT
		g.tpos=g.p
		g.safe=false
		g.notices.clear()
		speed=8.
		change(UNO)
	elif state==CRASH:
		g.p=bail_from.lerp(Vector2(1347.8,96.65),smoothstep(0.,.69,age))
		g.d=g.p+Vector2(-.65,.47)
		if age>=1.3 and age-dt<1.3: boom(HOLE)
		if age>=2.:
			g.queue_log("COPPER CHOPPER","Both riders clear the bike. The empty chopper and its trailer explode in the shaft.")
			change(LURE)
	elif state==LURE and age>=7.:
		die("Go to the rim and signal Donut before the charge.")
	elif state in [CAST,FUSE]:
		delay=maxf(0.,delay-dt)
		if state==CAST and delay<3.:
			die("Place the last bomb while Donut is casting.")
			return
		if state==FUSE:
			ball.position=F.world(RIM.lerp(HOLE,1.-smoothstep(.05,2.2,delay)),.25)
			ball.rotation.x-=dt*7.*(1.-smoothstep(.05,2.2,delay))
		if delay<=0.:
			g.fx.wave(g.p,2.7,g.LILAC)
			g.fx.sound("dash")
			g.p=landing
			g.d=landing+Vector2(-.8,.2)
			change(FALL)
	elif state==FALL:
		if age>=.19 and age-dt<.19: boom(HOLE)
		if age>=.88 and age-dt<.88: road.sink.consume()
		if age>=2.2:
			g.tpos=landing
			g.fx.wave(g.p,2.8,g.LILAC)
			achievement_count=2
			g.queue_log("PUDDLE JUMPER","Both crawlers land 500 feet back along the hall. The stairwell rule removes the elemental. No kill. No XP.")
			g.notice("TWO ACHIEVEMENTS","The marker is gone. Tell Brandon to move now.",g.GREEN)
			change(RADIO)
	road.draw_at(self,dt)

func pose():
	if next.active:
		next.pose()
		return
	if mounted():
		g.hero.global_transform=road.tow.rider.global_transform
		g.hero.pose(g.time,0.,0.,0.,0.,0.)
		g.hero.ride()
		g.cat.global_transform=road.rack.perch.global_transform
		g.cat.rotate_y(PI)
		g.d=Vector2(g.cat.position.x,g.cat.position.z)
	elif state==CRASH:
		g.hero.position.y=1.45*sin(PI*minf(1.,age/.69))
		g.cat.position.y=1.90*sin(PI*minf(1.,age/.78))
	if busy():
		g.sign_ring.hide()
		g.goal_light.hide()

func bias()->Vector2:
	if next.active: return next.bias()
	if state in [WATCH,OPEN]: return Vector2(-5.,0.)
	if state==READY: return Vector2(2.,0.)
	if state==FALL: return HOLE-g.tpos+Vector2(-2.,0.)
	if state>=CRASH and state<=FUSE: return Vector2(1.,0.)
	if mounted():
		if state>=BREACH: return Vector2(2.,0.)
		return Vector2(-3.8,-1.9) if state in [UNO,TRIGGER,GRAVITY,SHRED,SPARK] else Vector2(-2.5,-1.2)
	return Vector2.ZERO
