extends RefCounted
const F=preload("res://scripts/floor.gd")
const World=preload("res://scripts/boundary.gd")
const Story=preload("res://scripts/outreach.gd")
enum { MEET, DOOR, SPILL, CALL, CLEAR, LINK, ESCORT, TAIL, ALARM, PANIC, SPRINT,
	CAST, HOLD, FLIP, RESCUE, CARRY, RETURN, SEAL, REST, TV, BOXES, NOTICE, WINDOW, WAVE,
	MAP, PREP, END }
const DOORWAY=Vector2(988.8,68)
const STAND=Vector2(1057,95.7)
const ELLE=Vector2(1054,97.5)
const GAP=Vector2(1064.3,95)
const SCREEN=Vector2(1075,92)
const TOOLS=Vector2(1081,97)
const TASKS=["Listen to Zev","Open the guild door","Examine the swarm","Redirect Meadow Lark",
	"Cut a path through the grubs","Meet the train","Clear a lane for the train","Check the last car",
	"Listen to Zev","Signal Donut for fog","Run beside the train","Cast Protective Shell",
	"Cover the evacuation","Reverse Gravity","Help Mrs. McGibbons","Carry her through the gap",
	"Throw a lit jug outside","Seal the door","Check the survivors","Watch the recap",
	"Open the platinum boxes","Hear the announcement","Check the sudden silence",
	"Watch the corridor","Inspect the stairwell map","Lay out the weights","Review the escape plan"]
# Save only committed transactions. In-flight attacks, the sprint and the flip
# rewind together with their costs. A cast is committed on landing.
const STABLE=[MEET,DOOR,SPILL,CALL,CLEAR,LINK,ESCORT,TAIL,ALARM,PANIC,RESCUE,CARRY,RETURN,
	SEAL,REST,TV,BOXES,NOTICE,WINDOW,MAP,PREP,END]
const PAGES={SPILL:"janitors",LINK:"wheels",TAIL:"lastcar",ALARM:"penalty",REST:"grief",
	TV:"broadcast",BOXES:"scratch",NOTICE:"edict",MAP:"mapread",END:"workshop"}
const ACT={DOOR:"Open the door",SPILL:"Ask about the grubs",CALL:"Message Brandon",LINK:"Inspect the train",
	TAIL:"Speak to Mrs. McGibbons",ALARM:"Check the wall",PANIC:"Signal for fog",CAST:"Cast Protective Shell",
	RESCUE:"Heal and give her a potion",CARRY:"Pass her inside",RETURN:"Light a jug and throw",SEAL:"Shut the door",
	REST:"Check on Brandon",TV:"Watch the episode",BOXES:"Open the boxes",NOTICE:"Listen to Borant",
	WINDOW:"Look through the gap",MAP:"Read the map",PREP:"Clear the floor",END:"Review the plan"}
var g
var a:
	get: return g.second.road.raid
var world
const Escape=preload("res://scripts/escape.gd")
var escape=Escape.new()
var active:=false
var step:=MEET
var age:=0.
var line:=0
var cleared:=0
var density:=1.
var pressure:=0.
var nose:=985.
var front:=1003.
var anchor=STAND
var shell:=0.
var cooldown:=0.
var pulse:=0.
var fog:=0.
var cast_buffer:=0.
var clock:=0.
var carried:=false
var inventory={}
var warning
var impact:=0.
var flare
var flying:=0.
var origin:=Vector2.ZERO
var target:=Vector2.ZERO
var throws:=0
var stomps:=0
var hits:=0
var loud:=false

static func valid_state(data)->bool:
	if not data is Dictionary or not data.has_all(["step","x","z","cleared","inventory","anchor","cooldown","shell"]): return false
	for key in ["step","x","z","cleared","cooldown","shell"]:
		if typeof(data[key]) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(data[key]): return false
	var stage=int(data.step)
	if stage not in STABLE or data.step!=stage or data.cleared!=int(data.cleared): return false
	if data.cleared<0 or data.cleared>5 or data.cooldown<0 or data.shell<0 or data.shell>20: return false
	if stage==CLEAR and data.cleared>=3: return false
	if stage==ESCORT and data.cleared<3: return false
	if stage==PANIC and data.cooldown>0: return false
	if not data.anchor is Array or data.anchor.size()!=2: return false
	for v in data.anchor:
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v): return false
	var items=data.inventory
	if not items is Dictionary: return false
	for key in ["empties","fog","reserve","tickets","weights"]:
		if typeof(items.get(key)) not in [TYPE_INT,TYPE_FLOAT] or items[key]<0 or items[key]!=int(items[key]): return false
	if items.fog!=int(stage<=PANIC) or items.tickets!=(2 if stage>BOXES else 0): return false
	if data.has("escape"):
		return stage==END and data.cleared==5 and Escape.valid(data.escape,Vector2(data.x,data.z),items.weights)
	return F.region(Vector2(data.x,data.z)) in [50,51,52,53,54,55,56]

func save()->Dictionary:
	assert(step in STABLE)
	var state={"step":step,"x":g.p.x,"z":g.p.y,"cleared":cleared,"nose":nose,
		"cooldown":cooldown,"shell":shell,"inventory":inventory.duplicate(true),
		"throws":throws,"stomps":stomps,"hits":hits,"anchor":[anchor.x,anchor.y],"focus":g.focus}
	if escape.active:
		state.escape=escape.save()
		if escape.state>=escape.RADIO:
			state.x=escape.landing.x
			state.z=escape.landing.y
	return state

func begin(game,data:Dictionary={}):
	g=game
	active=true
	world=World.new()
	g.add_child(world)
	world.setup()
	step=int(data.get("step",MEET))
	cleared=int(data.get("cleared",0))
	nose=float(data.get("nose",985.))
	cooldown=float(data.get("cooldown",0.))
	shell=float(data.get("shell",0.))
	throws=int(data.get("throws",0))
	stomps=int(data.get("stomps",0))
	hits=int(data.get("hits",0))
	g.focus=float(data.get("focus",g.focus))
	if data.has("anchor"): anchor=Vector2(data.anchor[0],data.anchor[1])
	# The raid owns shared balances. New fields represent items that had no
	# counter before v9. Keep one rescue dose available on depleted imports.
	inventory={"empties":80,"fog":1,"tickets":0,"reserve":0,"weights":0}
	if data.has("inventory"):
		for key in inventory: inventory[key]=int(data.inventory.get(key,inventory[key]))
	else:
		inventory.reserve=1 if g.bottles<=0 else 0
	g.p=Vector2(data.get("x",1001.),data.get("z",69.4))
	g.d=g.p+Vector2(-.87,.48)
	g.tpos=g.p
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.face=Vector2.LEFT if step<=CLEAR else Vector2.RIGHT
	g.paused=""
	g.started=true
	g.safe=F.region(g.p) in [51,56]
	g.notices.clear()
	g.popups.clear()
	g.click_move=null
	g.mouse_down=false
	g.attack_target=null
	g.dash=0.
	for i in range(52,F.region(g.p)+1):
		if not i in g.discovered: g.discovered.append(i)
	carried=step==CARRY
	if step>=RESCUE: front=anchor.x-4.1 if step<=CARRY else 1059. if step==RETURN else 1054.
	if step>=REST: front=1061.8
	a.water.visible=talking()
	world.draw_at(self)
	if data.has("escape"): escape.begin(self,data.escape)
	elif step==END: g.panel("workshop")
	if data.is_empty(): g.checkpoint()

func change(next:int):
	step=next
	age=0.
	g.mouse_down=false
	g.click_move=null
	g.attack_target=null
	g.slash_time=0.
	g.dash=0.
	# A late rescue must not replace the last recoverable save with an
	# impossible dash. Both the heal and the dose rewind in this case.
	if step in STABLE and (step!=CARRY or shell>=4.): g.checkpoint()
	world.draw_at(self)

func talking()->bool: return active and step==MEET
func locked()->bool: return escape.locked() if escape.active else step in [MEET,HOLD,FLIP,WAVE]
func busy()->bool: return escape.busy() if escape.active else step in [MEET,HOLD,FLIP,WAVE]
func chapter()->String:
	if escape.next.active: return "CH. 41     GOODBYE, MEADOW LARK"
	if escape.active: return "CH. 40     THE BOMB CHICKEN"
	if step<=SPILL: return "CH. 36     ZEV THE AGENT"
	if step<=ALARM: return "CH. 37     THE GRUB SWARM"
	if step<=REST: return "CH. 38     RAGE ELEMENTAL"
	return "CH. 39     TRAPPED!"

func task()->String: return escape.task() if escape.active else TASKS[step]
func hint()->String:
	if escape.active: return escape.hint()
	match step:
		DOOR: return "The map changed color. Go west."
		SPILL: return "The guild is still safe."
		CALL: return "C    Open the party channel"
		CLEAR,ESCORT:
			if cleared==5: return "Keep pace with the front platform."
			return "F    Crush     2    Stomp     1    Burn"
		LINK: return "Follow the service strip east."
		TAIL: return "Follow the side of the train west."
		ALARM: return "Something’s wrong with Jack."
		PANIC: return "C    Use Confusing Fog"
		SPRINT: return "Space    Roll out of the violet marks."
		CAST: return "2    Raise the barrier by the door!"
		HOLD: return "Chris and Imani are unloading."
		FLIP: return "The spell reaches under the shell."
		RESCUE: return "E    Give her a healing potion"
		CARRY: return "Head for the narrow opening."
		RETURN: return "1    Strike from the doorway"
		SEAL: return "E    Shut it before the next charge!"
		REST: return "The pounding hasn’t stopped."
		TV: return "Follow the sound of the screens."
		BOXES: return "Two awards for each of you."
		NOTICE: return "Borant is on the air."
		WINDOW: return "Back to the west door."
		WAVE: return "Those kills won’t count."
		MAP: return "Look for movement near the stairs."
		PREP: return "Unpack the weights by the booths."
		_: return "I    View the inventory ledger"

func advance(skip:=false):
	if not talking(): return
	line+=1
	g.fx.sound("click",-16)
	if not skip and line<Story.MEETING.size(): return
	a.water.hide()
	g.queue_log("ZEV    /    PR","Outreach is mandatory. Odette gets first refusal. A round table in about forty hours.")
	g.queue_log("THE BLOOM","Mordecai says the government wants the season cut short. Zev fears for her family.")
	g.fx.wave(a.WATER,1.7,g.LILAC)
	change(DOOR)

func goal()->Vector2:
	if escape.active: return escape.goal()
	match step:
		MEET: return a.WATER
		DOOR,SPILL,CALL: return DOORWAY
		CLEAR,ESCORT:
			if cleared>=5: return Vector2(1020,97.)
			return World.BEDS[cleared]
		LINK: return Vector2(985,96.8)
		TAIL,ALARM,PANIC: return Vector2(nose-16.,96.72)
		SPRINT,CAST,HOLD,FLIP: return STAND
		RESCUE: return ELLE
		CARRY,RETURN,SEAL: return GAP
		REST: return Vector2(1068,95)
		TV,BOXES,NOTICE: return SCREEN
		WINDOW,WAVE,MAP: return Vector2(1065,95)
		_: return TOOLS

func prompt()->String:
	if escape.active: return escape.prompt()
	if not ACT.has(step) or g.p.distance_to(goal())>1.92: return ""
	return ACT[step]

func interact():
	if escape.active:
		escape.interact()
		return
	if prompt()=="": return
	if step in PAGES:
		g.panel(PAGES[step])
		return
	match step:
		DOOR:
			g.fx.sound("boom",-11,.71)
			g.shake=.16
			change(SPILL)
		CALL,PANIC: signal_party()
		CAST: action(2)
		RESCUE:
			if inventory.reserve>0: inventory.reserve-=1
			else: g.bottles-=1
			g.hp=g.maximum
			g.fx.wave(ELLE,1.75,g.GREEN)
			g.fx.sound("gulp")
			g.popup(g.p,"HEAL",g.GREEN)
			carried=true
			change(CARRY)
		CARRY:
			carried=false
			g.queue_log("MRS. MCGIBBONS","A healing potion and a hand through the doorway. Chris takes her from Carl.")
			change(RETURN)
		RETURN: action(1)
		SEAL:
			g.fx.sound("boom",-5,.69)
			g.shake=.19
			g.p=GAP
			g.d=GAP+Vector2(.66,.21)
			g.safe=true
			front=1061.8
			# Anchor the restaurant clock to the observed broadcast, never add time.
			var elapsed=maxf(0.,g.remaining-417600.)
			a.skip_time(elapsed)
			cooldown=maxf(0.,cooldown-elapsed)
			shell=0.
			change(REST)
		WINDOW:
			g.fx.sound("boss")
			change(WAVE)
		PREP:
			inventory.weights=1
			g.queue_log("PUPA STAGE","Fifteen pupae by the stairs. Less than ten hours left. Free weights laid out.")
			change(END)
			g.panel("workshop")

func panel_action(page:String,which:int):
	g.paused=""
	if escape.active:
		if which<0: return
		if escape.next.active: escape.next.advance(page)
		elif page=="stairs_clear" and escape.state==escape.END: escape.next.begin(escape)
		return
	if which<0 or PAGES.get(step,"")!=page: return
	match step:
		SPILL: change(CALL)
		LINK:
			# Compress the unplayed travel before the chase, while Shell is unused.
			a.skip_time(maxf(0.,g.remaining-417900.))
			g.queue_log("MEADOW LARK","39 residents aboard. Yolanda is level nine. Brandon earned another star.")
			change(ESCORT)
		TAIL: change(ALARM)
		ALARM:
			g.fx.sound("boss")
			g.queue_log("JACK","The wall smokes despite Yolanda’s arrow. Randall falls. The penalty is level 93.")
			change(PANIC)
		REST:
			g.queue_log("YOLANDA","She died covering the train. The residents remember their nurse.")
			change(TV)
		TV: change(BOXES)
		BOXES:
			g.opened+=2
			inventory.tickets=2
			g.fx.sound("level")
			g.queue_log("PLATINUM","Carl • Fireball or Custard?     Donut • Dungeon Gold Rush. Both tickets unscratched.")
			change(NOTICE)
		NOTICE:
			g.queue_log("RULE CHANGE","All safe rooms close one hour before floor collapse.")
			change(WINDOW)
		MAP: change(PREP)
		END: escape.begin(self)

func signal_party():
	if escape.active:
		escape.signal_party()
		return
	if step==CALL:
		g.queue_log("BRANDON","Rerouted Meadow Lark to the stairwell. Corpses feed more scavengers.")
		change(CLEAR)
	elif step==PANIC and inventory.fog==1:
		inventory.fog=0
		fog=3.3
		front=g.p.x-8.
		g.fx.sound("dash",-7,.6)
		g.fx.wave(g.d,5.,g.LILAC,.68,.4)
		change(SPRINT)

func route(pos:Vector2,dest:Vector2)->Vector2:
	if escape.active: return escape.route(pos,dest)
	if step==CARRY and dest.x>=1061.:
		if pos.x<1060.4: return Vector2(1060.58,95.87)
		return GAP
	# Round the back of the last car before turning alongside it. The train
	# occupies the north lane and may move between planning and arrival.
	if step==LINK and pos.y<96.3 and pos.x<966. and dest.x>=966.: return Vector2(963,97.)
	if step>=LINK and step<=CARRY and pos.y>=90.:
		var tail=nose-19.6
		var head=nose+.75
		var side=-1. if pos.y<93.82 else 1.
		if absf(dest.y-93.82)<2.08 and dest.x>=tail and dest.x<=head: dest.y=93.82+side*2.5
		if (dest.y-93.82)*side<0. and maxf(dest.x,pos.x)>=tail and minf(dest.x,pos.x)<=head:
			var end=tail if pos.x<nose-9.5 or head>1060.5 else head
			# Once the convoy departs, the west boundary can cut off the tail.
			if step==ESCORT and (tail<970. or dest.x>=head): end=head
			return Vector2(end,93.82+side*(2.5 if absf(pos.x-end)>.22 else -2.5))
	return F.route(pos,dest) if F.region(dest)>=0 else dest

func limit(pos:Vector2)->Vector2:
	if escape.active: return escape.limit(pos)
	if step<CLEAR:
		pos.x=maxf(pos.x,987.46)
		if absf(pos.x-997.)<3.: pos.y=maxf(pos.y,65.22)
	elif step<=LINK:
		if pos.y<90.: pos.x=maxf(pos.x,959.45)
		if pos.y<79.: pos.x=minf(pos.x,990.)
		if step==CLEAR:
			if cleared<2:
				pos.x=maxf(pos.x,World.BEDS[cleared].x-1.8+3.5*density)
			else: pos.y=minf(pos.y,82.8-3.5*density)
		else: pos.x=minf(pos.x,988.)
	elif step<REST:
		pos.y=clampf(pos.y,90.42,99.58)
		pos.x=maxf(pos.x,970.)
		if step==ESCORT:
			pos.x=minf(pos.x,1021. if cleared==5 else World.BEDS[cleared].x+1.8-3.5*density)
		elif step<=PANIC: pos.x=clampf(pos.x,999.,1023.)
		elif step==CAST:
			# Keep the player at the marked choke point even with a held key.
			pos=STAND+(pos-STAND).limit_length(1.86)
		elif step<=RESCUE: pos.x=minf(pos.x,1060.52)
		elif step>=RETURN: pos.x=clampf(pos.x,1063.48,1066.)
		if step>=CARRY and pos.x>1060.5: pos.y=clampf(pos.y,94.45,95.55)
	else:
		pos.x=maxf(pos.x,1063.4)
		for rect in World.Diner.BLOCKS:
			var obstacle=rect.grow(.32)
			obstacle.position+=World.HALL
			if obstacle.has_point(pos):
				if not obstacle.has_point(Vector2(g.p.x,pos.y)): pos.x=g.p.x
				else: pos.y=g.p.y
	if step>=LINK and step<=CARRY and pos.x>nose-19.3 and pos.x<nose+.36 and absf(pos.y-93.82)<2.01:
		pos.y=91.81 if g.p.y<93.82 else 95.83
	return pos

func blocked(slot:int)->bool:
	if escape.active: return escape.blocked(slot)
	match slot:
		0: return step not in [CLEAR,ESCORT] or cleared>=5
		1: return (step!=RETURN and (step not in [CLEAR,ESCORT] or cleared>=5 or a.full<=1)) or flying>0.
		2: return (step not in [CLEAR,ESCORT] or cleared>=5) and step not in [SPRINT,CAST]
		3: return locked() or step==CARRY
		4: return locked() or (step<=RESCUE and g.bottles<=1 and inventory.reserve==0)
	return false

func click(pos:Vector2)->bool:
	if escape.active: return escape.click(pos)
	if step in [CLEAR,ESCORT] and cleared<5 and pos.distance_to(goal())<2.8 and g.p.distance_to(goal())<3.1:
		g.cast(0)
		return true
	if step in [PANIC,CAST,RESCUE,CARRY,RETURN,SEAL] and prompt()!="" and pos.distance_to(goal())<1.9:
		interact()
		return true
	return false

func action(slot:int)->bool:
	if escape.active: return escape.action(slot)
	if blocked(slot): return true
	if slot>=3: return false
	if slot==2 and step in [SPRINT,CAST]:
		if step==SPRINT:
			cast_buffer=.4
			if g.p.distance_to(STAND)>4.: g.popup(g.p,"REACH THE DOOR",g.GOLD)
		elif cooldown<=0. and g.p.distance_to(STAND)<2.1:
			cooldown=108000.
			shell=20.
			anchor=g.p
			g.fx.sound("level",-6,.67)
			g.fx.wave(anchor,4.,g.GREEN)
			g.queue_log("PROTECTIVE SHELL","20 seconds. Thirty hours to recharge. The first charge bounces off.")
			change(HOLD)
		return true
	if step==RETURN:
		if slot==1 and g.p.distance_to(GAP)<1.96 and a.full>=1: launch(Vector2(1059,95))
		return true
	var dist=g.p.distance_to(goal())
	if flying>0.: return true
	if dist>[3.3,9.,4.5][slot]:
		g.popup(g.p,"MOVE CLOSER",g.GOLD)
		g.cd[slot]=.28
		return true
	g.face=g.p.direction_to(goal())
	if slot==1: launch(goal())
	elif slot==2:
		if g.focus<25.: return true
		g.focus-=25.
		g.cd[2]=1.1
		g.swing=.32
		g.fx.wave(g.p,4.5,g.GREEN)
		g.shake=.14
		g.fx.sound("boom",-9,1.2)
		stomps+=1
		crush(.72)
	else:
		g.cd[0]=.29
		g.swing=.36
		g.fx.arc(g.p,g.face,2.25,g.GOLD,2.25,.41)
		g.fx.sound("hit",-10,1.3)
		crush(.28)
	return true

func launch(dest:Vector2):
	origin=g.p
	target=dest
	g.face=g.p.direction_to(target)
	flying=.64
	flare=a.w.prop("jug",g.p.x,g.p.y)
	flare.set_lit(true)
	g.fx.sound("slash")
	a.full-=1
	throws+=1
	g.cd[1]=.79
	g.swing=.34

func crush(fraction:float):
	density=maxf(0.,density-fraction)
	pressure=1.3
	g.fx.burst(F.world(goal(),.3),Color("deac72"),8)
	if density>.01: return
	g.fx.sound("dash",-9,.8)
	g.kills+=1
	cleared+=1
	density=1.
	if cleared==3: change(LINK)
	else: change(step)

func fail():
	g.safe=false
	g.shield=0.
	g.hurt(g.maximum*3.)

func chase(dt):
	clock+=dt
	cast_buffer=maxf(0.,cast_buffer-dt)
	fog=maxf(0.,fog-dt)
	nose=minf(1060.,nose+dt*5.2)
	front+=dt*(2.7 if fog>0. else 4.25)
	if not loud and fog<=1.86:
		loud=true
		g.fx.sound("boss")
		g.notice("THE FOG TEARS OPEN","Yolanda is still shooting. Keep running.",g.RED,2.)
	if g.p.x-front<.38:
		fail()
		return
	if step==CAST:
		if cast_buffer>0. and g.p.distance_to(STAND)<2.1: action(2)
		elif age>=4.8: fail()
		return
	if impact<=0. and clock>1.85 and g.p.x<1050.:
		clock=0.
		impact=.89
		target=Vector2(minf(g.p.x+3.5,1053.),g.p.y)
		warning=g.fx.ring(target,2.15,g.LILAC,.39,true)
		g.fx.sound("bolt",-9,.65)
	if impact>0:
		impact-=dt
		if impact<=0.:
			warning.queue_free()
			warning=null
			g.fx.wave(target,2.15,g.LILAC,.37,.52)
			g.fx.burst(F.world(target,.5),g.LILAC)
			if g.p.distance_to(target)<2.15 and g.shield<=0.:
				g.hurt(32.)
				hits+=1
			if g.dead>0.: return
	if g.p.distance_to(STAND)<2.:
		if warning: warning.queue_free()
		warning=null
		impact=0.
		nose=1060.
		front=minf(front,1050.)
		change(CAST)

func tick(dt):
	age+=dt
	pulse=maxf(0.,pulse-2.4*dt)
	shell=maxf(0.,shell-dt)
	cooldown=maxf(0.,cooldown-dt)
	if escape.active:
		escape.tick(dt)
		return
	if step==MEET:
		g.face=g.p.direction_to(a.WATER)
		return
	if flying>0.:
		flying=maxf(0.,flying-dt)
		var u=1.-flying/.64
		flare.position=F.world(origin.lerp(target,u),1.2*(1.-u)+7.5*u*(1.-u))
		flare.rotation.z=-u*TAU
		if flying<=0.:
			flare.queue_free()
			flare=null
			g.shake=.24
			g.fx.sound("boom")
			g.fx.wave(target,3.75,Color("ff8a46"),.47,.34)
			for i in 9:
				g.fx.burst(F.world(target+Vector2.from_angle(i*2.4)*(i*.26),.43),Color("ff9b45"),6,1.24)
			if step==RETURN:
				front=1054.
				g.popup(target,"−24%",g.GOLD)
				change(SEAL)
			else: crush(1.)
	match step:
		CLEAR,ESCORT:
			pressure-=dt
			if pressure<=0.: density=minf(1.,density+dt*.13)
			if step==ESCORT:
				var stop=World.BEDS[cleared].x-2.7 if cleared<5 else 1021.
				nose=maxf(nose,move_toward(nose,minf(stop,g.p.x+.6),dt*4.4))
				if nose>=1019.9:
					g.queue_log("THE BOUNDARY","Level three grubs now. The kobold quadrant is just beyond the wall.")
					change(TAIL)
		SPRINT,CAST: chase(dt)
		HOLD:
			front=move_toward(front,anchor.x-4.,dt*18.)
			if age>.85 and int((age-.85)/1.52)!=floori((age-dt-.85)/1.52):
				front=anchor.x-4.95
				pulse=1.
				g.fx.sound("boom",-7,.73)
				g.shake=.19
				g.fx.wave(anchor+Vector2.LEFT*3.88,1.6,g.LILAC)
			if age>=5.8:
				g.fx.sound("dash",-5,.57)
				g.fx.wave(anchor,5.,g.LILAC,.87,.48)
				change(FLIP)
		FLIP:
			if age>=2.05:
				g.hp=maxf(1.,g.hp-74.)
				g.shake=.24
				g.fx.sound("hurt")
				g.popup(ELLE,"MRS. McGIBBONS",g.GOLD,1.2)
				change(RESCUE)
		RESCUE,CARRY:
			if shell<=0.:
				front+=dt*5.
				if front>=g.p.x and g.p.x<1063.: fail()
		RETURN:
			front=move_toward(front,1059.,dt*4.)
		SEAL:
			front+=dt*1.54
			if front>1062.: fail()
		WAVE:
			front=1061.8-7.4*sin(PI*clampf(age/5.,0.,1.))
			if age>=5.:
				front=1061.8
				pulse=1.
				g.shake=.18
				g.fx.sound("boom",-6,.7)
				change(MAP)
		_:
			if step>=REST and fmod(age,4.)<dt:
				pulse=1.
				g.fx.sound("boom",-14,.49)
				g.shake=.07
	world.draw_at(self)

func lift()->float:
	return 4.25*clampf(pow(age/.76,2.) if age<.76 else 1.-pow(maxf(age-1.07,0.)/.98,2.),0.,1.)

func pose():
	if escape.active:
		escape.pose()
		return
	g.sign_ring.scale=Vector3.ONE
	if step==FLIP:
		# Rise under constant acceleration, hit the top of the bounded field,
		# then fall under normal gravity. Keep the camera on the rescue zone.
		var y=lift()
		g.hero.position.y=y
		g.cat.position.y=y
		g.hero.pose(g.time,0.,0.,0.,0.,.57*y/4.25)
		g.cat.donut_leap(age/2.05,4.25)
	if step==MEET or step==WAVE:
		g.sign_ring.hide()
		g.goal_light.hide()

func bias()->Vector2:
	if escape.active: return escape.bias()
	if step==MEET: return a.WATER-g.p
	if step==WAVE: return Vector2(-6.1,0.)
	if step in [SPRINT,CAST]: return Vector2(1.35,0.)
	if step in [HOLD,FLIP,RESCUE,RETURN,SEAL]: return Vector2(-2.,-1.)
	if step in [TAIL,ALARM,PANIC]: return Vector2(1.,-1.4)
	return Vector2.ZERO
