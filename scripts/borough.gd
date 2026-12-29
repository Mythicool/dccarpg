extends RefCounted
const F=preload("res://scripts/floor.gd")
const Maze=preload("res://scripts/maze.gd")
enum { RECAP, START, STRIP1, STRIP2, STRIP3, CART, BASE, WEDGE, SPIKES, BRACE, THRUST,
	SPLIT, WIN, GUIDE, CREW, RAMP, DOOR, ABOARD, PORT, TREATS, INTERVIEW, WRAP, END }
const TITLES=["Watch the third episode","Go through the drawbridge","Lay the first spike strip",
	"Lay the second spike strip","Lay the last spike strip","Stow Agatha’s cart",
	"Lay out the goblin tables","Bolt on the angled ramp","Fit the shuriken panels",
	"Take cover on the high side","Stab up through the lattice","Clear the scattered Tusklings",
	"Check on the other crawlers","Loot the last Tuskling","Return the cart and find the others",
	"Cross the open threshold","Push the door to Floor Two","Listen to the producer",
	"Find out where the room is","Check on Donut","Go on the air","Talk after the audience leaves",
	"Return to the dungeon"]
const POS={RECAP:Vector2(0,0),START:Vector2(195,96),STRIP1:Vector2(469,93),STRIP2:Vector2(483,93),
	STRIP3:Vector2(497,93),CART:Vector2(520,94),BASE:Vector2(525,93),WEDGE:Vector2(522.6,93),
	SPIKES:Vector2(525,95.5),BRACE:Vector2(527.6,93),THRUST:Vector2(527.6,93),
	WIN:Vector2(532,89),GUIDE:Vector2(536,97),CREW:Vector2(518,96),RAMP:Vector2(548,93),
	DOOR:Vector2(564,93),ABOARD:Vector2(588,95.6),PORT:Vector2(585,88.6),TREATS:Vector2(589,93.5),
	INTERVIEW:Vector2(594.5,93),WRAP:Vector2(589,93.6),END:Vector2(594.5,93)}
const STABLE=[RECAP,START,STRIP1,BASE,THRUST,SPLIT,WIN,RAMP,ABOARD,PORT,INTERVIEW,END]
const PAGES={
	"episode":["Episode three","SEBASTIAN’S SAFE ROOM    /    TACO BELL",
		"Donut has 41 Charisma. The show still finds plenty of time for other crawlers.",
		"Lucia Mar’s dogs make the cut. The death toll has reached 2,552,085.",
		"Back at camp, Brandon and Chris help turn tables and gym parts into a wedge.",
		"Six and a half hours to collapse. The crew is ready at the bridge."],
	"bump":["A seventh crawler","BOROUGH BOSS    /    LEVEL 15",
		"Agatha slipped in with her cart. The gate slammed behind her.",
		"A rolling mass of Tuskling nobles is coming through the shifting walls.",
		"Lay three spike strips. Get the cart out of the way. Assemble the Speedbump.",
		"Follow the gap in each sliding wall. Each strip buys four seconds."],
	"winner":["Winner!","BRANDON’S HAMMER    /    LEVEL 8 TUSKLING DOMINATRIX",
		"The music cuts out. Yolanda took a flying brace, but everyone’s alive.",
		"Carl and Donut hit ten. Imani is eleven. Chris and Brandon are eight.",
		"Yolanda is six. Agatha made level four without lifting a finger.",
		"The barrier is down. The last Tuskling has something for Carl."],
	"guide":["Borough Field Guide","PERSISTENT LOOT    /    NEARBY QUADRANTS",
		"The map was blank past the walls. Now it lists creatures in the dark.",
		"Axebeaks, levels two through five. The guide only reaches so far.",
		"Carl packs away a tuxedo jacket, jewelry, a ruby necklace and a Pig Harness.",
		"Check the edge of the minimap for the field guide’s report."],
	"staff":["The way down","MEADOW LARK    /    FIVE HOURS",
		"Agatha never took the tutorial. She has no inventory to put her cart in.",
		"Randall comes through with his walker. Yolanda heads him off.",
		"Carl returns the cart. By the time he finishes his last cigarette, Agatha is gone.",
		"Stay a party of two. Scout ahead for a Safe Room and look for Agatha."],
	"invite":["An invitation","DUNGEON CRAWLER AFTER HOURS",
		"The floor moves under Carl’s feet. Both status bars have disappeared.",
		"Lexis, an associate producer, says Odette wants to interview them.",
		"Donut can hardly contain herself. Carl starts looking for an exit.",
		"The crawl’s menus are offline. Check the bathroom porthole."],
	"show":["On the air","TITAN CONGLOMERATE    /    TAPED INTERVIEW",
		"The couch is real. The audience, the set and the host are projections.",
		"Odette asks about the Hoarder footage. Why didn’t Donut jump in right away?",
		"Carl remembers how fast it happened. Donut insists he had it under control.",
		"Pick the replay to look at before the cameras shut off."],
	"offair":["When the applause stops","BEHIND THE COSTUME",
		"Odette says she once trained Mordecai. She asks Carl to pass on a message.",
		"The loot is chosen. The treats were spiked. The show follows the money.",
		"She warns Donut against a race change. Her audience knows her as a cat.",
		"Race and class selection is still ahead. The party remains human and cat."],
	"return":["After the broadcast","BOOK ONE    /    CHAPTER 29",
		"The interview is over. Meadow Lark still needs somewhere safe to gather.",
		"Carl and Donut will have to find that room on the second floor.",
		"Their boxes from the borough fight are still sealed.",
		"Checkpoint saved aboard the trailer."]
}
var g
var maze
var step:=RECAP
var t:=0.
var left:=34.
var gap:=0
var brace:=0.
var hits:=0
var mana:=30.
var rest:=0.
var burst:=0.
var wave:=0
var charge:=0.
var fade:=0.
var replay:=0
var field:=false
var cart_taken:=false
var warning:=0.
const STUDIO=Vector3(650,0,93)
var set_piece
var set_camera:Camera3D
var on_air:=false
var airtime:=0.
var segment:=0
const SHOTS=[
	[["AFTER HOURS    /    ODETTE","The crowd is a projection. The blue couch under them is real."],
	["PRINCESS DONUT","GC, BWR, NW PRINCESS DONUT THE QUEEN ANNE CHONK."],
	["ODETTE    /    THE HOARDER","The clip stops with Carl in danger. Why did Donut wait?"],
	["CARL","There wasn’t time to think. I barely knew what was happening."],
	["PRINCESS DONUT","I HAD A PERFECT VIEW. I’D HAVE HELPED IF HE NEEDED IT."]],
	[["REPLAY    /    CARL","The editors cut together every time Carl lost patience with Donut."],
	["CARL","I didn’t realize I said it that often."],
	["PRINCESS DONUT","YOU DO, CARL. YOU ABSOLUTELY DO."]],
	[["REPLAY    /    THE QUEEN ANNE CHONK","The crowd cheers for Donut. She leans toward the lights."],
	["PRINCESS DONUT","IF THEY’RE GOING TO WATCH US, WE SHOULD GIVE THEM A SHOW."],
	["AFTER HOURS","The cameras stop. Donut waits for the very last cheer."]]]

func roll_camera():
	if not set_piece:
		set_piece=preload("res://scripts/studio.gd").new()
		g.add_child(set_piece)
		set_piece.position=STUDIO
		set_piece.build()
		set_camera=Camera3D.new()
		g.add_child(set_camera)
		set_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		set_camera.position=STUDIO+Vector3(4.4,4.7,12.)
		set_camera.look_at(STUDIO+Vector3(0,1.48,0))
	set_camera.make_current()
	airtime=0.
	segment=0
	on_air=true
	g.notices.clear()
	g.click_move=null
	g.mouse_down=false
	g.fx.sound("level",-10,.82)
	frame_shot()

func frame_shot():
	var who=SHOTS[replay][segment][0]
	var side=-.6 if who=="CARL" else .6 if who=="PRINCESS DONUT" else 0.
	set_camera.size=(7.4 if side==0 else 4.55)-.16*fmod(airtime,3.35)
	set_camera.h_offset=side*.45
	g.hero.position=STUDIO+Vector3(-.55,.696,.115)
	g.cat.position=STUDIO+Vector3(.72,.696,.115)
	g.hero.rotation=Vector3.ZERO
	g.cat.rotation=Vector3.ZERO
	g.hero.pose(g.time,0.,0.,0.,0.,0.)
	g.cat.pose(g.time,0.,0.,0.,0.,0.)
	g.hero.interview(g.time,who=="CARL")
	g.cat.interview(g.time,who=="PRINCESS DONUT")

func cut():
	on_air=false
	g.cam.make_current()
	g.hero.rotation.y=atan2(g.face.x,g.face.y)
	g.cat.pose(g.time,0.,0.,0.,0.,0.)
	g.pose_all(0.)
	if replay==0: g.panel("show")
	else:
		step=WRAP
		g.notice("OFF AIR","The audience disappears. Odette wants a word before they go.",g.LILAC)

func common(game):
	g=game
	g.clear_units()
	g.district.set_progress(3)
	g.stage=8
	g.paused=""
	g.notices.clear()
	g.popups.clear()
	g.click_move=null
	g.mouse_down=false
	g.mod=""
	g.sleeve=false
	g.hero.set_sleeve(false)
	g.hero.set_pass(true)
	g.cat.set_pass(true)
	g.hero.set_pads(true)
	g.hero.set_gauntlet(true,false)
	g.iron=0.
	g.volley=0.
	g.dash=0.
	g.shield=0.
	g.swing=0.
	g.slash_time=0.
	g.riding=false
	g.bike.hide()
	g.safe=true
	if g.training.works: g.training.works.hide()
	if not g.east.works:
		g.east.g=g
		g.east.build()
	g.east.works.show()

func begin(game):
	common(game)
	g.started=true
	g.remaining=minf(g.remaining,23400.)
	g.hp=g.maximum
	g.bottles=3
	put(Vector2(192,94.6))
	g.panel("episode")
	g.checkpoint()

func put(point:Vector2):
	g.p=point
	g.d=point+Vector2(-1.,.6)
	g.tpos=point
	g.face=Vector2.RIGHT
	g.click_move=null
	g.mouse_down=false
	g.dash=0.
	g.attack_target=null
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.cam.make_current()
	g.safe=resting()
	g.pose_all(0.)

func build():
	if maze: return
	maze=Maze.new()
	g.add_child(maze)
	maze.setup()

func save()->Dictionary:
	return {"step":step,"time":left,"mana":mana,"field":field,
		"bottles":g.bottles,"cart":cart_taken,"hits":hits,"replay":replay}

func restore(game,state:Dictionary):
	common(game)
	step=int(state.get("step",RECAP))
	if step not in STABLE: step=RECAP
	left=float(state.get("time",34.))
	mana=float(state.get("mana",30.))
	g.bottles=int(state.get("bottles",3))
	field=bool(state.get("field",false))
	cart_taken=bool(state.get("cart",false))
	hits=int(state.get("hits",0))
	replay=int(state.get("replay",0))
	if step<=START:
		put(Vector2(192,94.6))
		if step==RECAP: g.panel("episode")
		return
	build()
	if step>=BASE:
		gap=3
		for item in maze.strips: item.show()
		maze.cart.hide()
		if step==BASE: left=maxf(18.,left)
	if step>=THRUST: maze.redoubt.set_stage(3)
	if step>=SPLIT:
		maze.redoubt.set_stage(4)
		maze.slide(0.,1.)
		burst=1.
	if step>=WIN: maze.barrier.hide()
	match step:
		STRIP1: put(Vector2(462,93))
		BASE: put(Vector2(521,94))
		THRUST: put(POS[THRUST])
		SPLIT:
			put(POS[THRUST])
			nobles()
		WIN: put(Vector2(527,93))
		RAMP: put(Vector2(520,96))
		_:
			maze.boarding()
			put(POS[ABOARD])
			if step==ABOARD: g.panel("invite")
			if step==END: g.panel("return")
	g.discovered.append_array(range(32,F.region(g.p)+1))

func trailer()->bool: return step>=ABOARD
func resting()->bool: return step<=START or step>=WIN
func racing()->bool: return step>=STRIP1 and step<=BRACE
func chapter()->String:
	if step<WIN: return "CH. 26     THE BALL OF SWINE"
	if step<=ABOARD: return "CH. 27     THE RAMP"
	if step<=INTERVIEW: return "CH. 28     AFTER HOURS"
	return "CH. 29     OFF THE AIR"

func hint()->String:
	if racing():
		if gap<step-STRIP1 and gap<3: return "Follow the moving gap    /    Space to roll"
		return "E   Assemble the fort before impact" if step>=BASE else "E   Set the spikes and keep moving"
	match step:
		START: return "Meet the others at the bridge"
		THRUST: return "Hold F to stab    •    C   Magic Missile"
		SPLIT: return "F   Brawl    •    2   Stomp    •    C   Donut"
		GUIDE: return "Brandon made the final kill"
		CREW: return "Look for the others near the broken fort"
		RAMP: return "The red barrier has dropped"
		DOOR: return "Wait to open the boxes"
		_: return "Follow the gold marker"

func goal()->Vector2:
	if step==SPLIT:
		var nearest=null
		for e in g.units:
			if e.dying<=0 and (nearest==null or g.p.distance_to(e.pos)<g.p.distance_to(nearest.pos)): nearest=e
		return nearest.pos if nearest!=null else g.p
	if racing() and gap<3 and gap<step-STRIP1:
		return Vector2(Maze.SLIDERS[gap]+1.25,93+maze.shift(gap,t+.25))
	return POS.get(step,g.p)

func prompt()->String:
	if on_air: return ""
	if step==SPLIT or step==THRUST or g.p.distance_to(goal())>2.: return ""
	if racing() and gap<3 and gap<step-STRIP1: return ""
	match step:
		START: return "Enter the borough boss chamber"
		STRIP1,STRIP2,STRIP3: return "Lay a Bloodlust spike strip"
		CART: return "Put the shopping cart in inventory"
		BASE: return "Lock the table frames together"
		WEDGE: return "Bolt the weight racks onto the slope"
		SPIKES: return "Attach the studded roof"
		BRACE: return "Brace for impact"
		WIN: return "Check the results"
		GUIDE: return "Take the Borough Field Guide"
		CREW: return "Return the cart"
		DOOR: return "Push the door"
		PORT: return "Look through the porthole"
		TREATS: return "Check the cat treats"
		INTERVIEW: return "Take the couch"
		WRAP: return "Listen to Odette"
		END: return "Review the plan"
	return ""

func interact():
	match step:
		START: g.panel("bump")
		STRIP1,STRIP2,STRIP3:
			maze.strips[step-STRIP1].show()
			step+=1
			left+=4.
			g.popup(g.p,"+4 s",g.GREEN)
			g.fx.sound("open",-8,.77)
		CART:
			cart_taken=true
			maze.cart.hide()
			g.notice("SEVEN CRAWLERS","There’s no room for the center support with Agatha inside.",g.RED)
			step=BASE
			g.checkpoint()
		BASE,WEDGE,SPIKES:
			maze.redoubt.set_stage(step-BASE+1)
			step+=1
			g.fx.burst(F.world(Maze.SITE,.65),g.GOLD,14)
			g.fx.sound("hit",-3,.73)
		BRACE:
			step=THRUST
			put(POS[THRUST])
			g.notices.clear()
			g.notice("PINNED AGAINST THE CEILING","Stab upward with F. Call Donut with C before the supports buckle.",g.RED,3.7)
			g.fx.sound("boom",-1,.52)
			g.shake=.62
			g.fx.burst(F.world(Maze.SITE,1.36),g.GOLD,60,2.)
			g.checkpoint()
		WIN: g.panel("winner")
		GUIDE: g.panel("guide")
		CREW: g.panel("staff")
		DOOR:
			step=ABOARD
			maze.boarding()
			put(POS[ABOARD])
			fade=1.
			g.notices.clear()
			g.fx.sound("bolt",-5,.54)
			g.checkpoint()
		PORT:
			step=TREATS
			g.notice("SEA AND STARS","A sealed porthole. A litter tray. The room rolls like a boat.",g.FX.ICE,4.)
		TREATS:
			step=INTERVIEW
			g.notices.clear()
			g.notice("PARTY    /    DONUT","I’VE DONE CAT SHOWS ALL MY LIFE, CARL. LET ME DO THE TALKING.",g.LILAC)
			g.checkpoint()
		INTERVIEW: roll_camera()
		WRAP: g.panel("offair")
		END: g.panel("return")

func panel_action(page:String,which:int):
	g.paused=""
	if which<0 and page not in ["episode","invite"]: return
	match page:
		"episode":
			step=START
			g.queue_log("THE SPEEDBUMP","Brandon and Chris work maintenance. The modular fort uses tables and gym equipment.")
			g.queue_log("THE PLAN","The wider front is a wedge. At speed, the tunnel ceiling becomes the trap.")
			g.notice("MEADOW LARK    /    THE RETURN","Brandon, Chris, Imani and Yolanda are at the bridge. Go in together.")
			g.checkpoint()
		"bump":
			step=STRIP1
			build()
			put(Vector2(462,93))
			g.notices.clear()
			g.notice("RACE TO THE FLAT SECTION","Each strip slows the pursuit. Stay with the gap as the walls shift.",g.RED,3.)
			g.checkpoint()
		"winner":
			step=GUIDE
			g.queue_log("SEVEN SURVIVORS","Brandon took out the last enemy. Agatha never attacked. She’s level four.")
		"guide":
			field=true
			step=CREW
			g.queue_log("BOROUGH FIELD GUIDE","Reveals monster types in nearby unexplored map quadrants. Axebeaks, levels 2–5.")
		"staff":
			cart_taken=false
			step=RAMP
			g.remaining=minf(g.remaining,18000.)
			g.queue_log("STAIRS","Scout ahead for a Safe Room and look for Agatha. Keep the party together.")
			g.checkpoint()
		"invite":
			step=PORT
			fade=0.
			g.checkpoint()
		"show":
			if which not in [1,2]:
				g.panel("show")
				return
			replay=which
			roll_camera()
		"offair":
			step=END
			g.panel("return")
			g.checkpoint()
		"return": g.second.begin(g)

func limit(pos:Vector2,old:Vector2)->Vector2:
	if on_air: return old
	if step<=START:
		pos.y=clampf(pos.y,85.,97.)
		pos.x=clampf(pos.x,191.,199.)
	elif racing():
		if step<=STRIP3: pos.x=minf(pos.x,POS[step].x+2.)
		if gap>0: pos.x=maxf(pos.x,Maze.SLIDERS[gap-1]+.88)
		if gap<3:
			var x:float=Maze.SLIDERS[gap]
			var center=93.+maze.shift(gap,t)
			if absf(pos.x-x)<.85 and absf(pos.y-center)>1.46:
				if old.x<x-.81: pos.x=x-.86
				else: pos.y=clampf(pos.y,center-1.46,center+1.46)
			if pos.x>x+.85: gap+=1
		if step>=CART: pos.x=minf(530.,pos.x)
		if step>=BASE:
			pos.x=maxf(pos.x,516.)
			pos.y=clampf(pos.y,87.,99.)
	elif step==THRUST: return old
	elif step<ABOARD:
		if step<RAMP: pos.x=clampf(pos.x,511.,545.35)
		elif pos.x>545.: pos.y=clampf(pos.y,90.65,95.35)
		if step>=RAMP: pos.x=clampf(pos.x,512.,564.56)
	else:
		pos.x=clampf(pos.x,581.,594.75)
		pos.y=clampf(pos.y,88.32,97.95)
		if pos.x<586.8:
			if pos.y<91.65: pos.x=clampf(pos.x,584.39,585.62)
		elif pos.x<590.64: pos.y=maxf(pos.y,93.29)
		else: pos.y=maxf(pos.y,89.4)
	return pos

func blocked(slot:int)->bool:
	if slot==5:
		if trailer():
			g.notices.clear()
			g.notice("CRAWLER MENUS OFFLINE","No inventory. No status bars. The couch is real.",g.FX.ICE,2.)
		return trailer()
	if step==THRUST: return slot not in [0,4]
	if step==SPLIT: return slot==1
	if trailer(): return true
	return slot not in [3,4]

func strike()->bool:
	if step!=THRUST: return false
	hits+=1
	g.fx.arc(g.p,Vector2.LEFT,1.86,g.GOLD,1.8,1.8)
	g.fx.burst(g.hero.spear_tip(),g.GOLD,13)
	g.fx.sound("hit",-8,.86)
	g.shake=.1
	if hits>=20:
		step=SPLIT
		maze.redoubt.set_stage(4)
		g.notices.clear()
		g.fx.sound("boom",-3,.68)
		g.fx.burst(F.world(Maze.SITE,1.4),g.RED,50,1.6)
		g.shake=.6
		g.clear_projectiles()
		g.queue_log("YOLANDA","One of the braces hit her. Imani and the maintenance crew are still fighting.")
		g.notice("THE FORMATION BROKE","The walls are retracting. They’re unarmed and dazed. The stairs are still red.",g.RED,4.)
		nobles()
		g.checkpoint()
	return true

func volley():
	if step==THRUST:
		if rest>0: return
		if mana<6:
			rest=1.75
			g.popup(g.d,"MANA POTION",g.LILAC)
			g.fx.sound("gulp")
			return
		mana-=6.
		hits=mini(19,hits+2)
		g.volley=1.1
		g.fx.sound("bolt")
		g.fx.wave(Maze.SITE,2.45,g.LILAC)
		g.fx.burst(F.world(Maze.SITE,2.83),g.LILAC,24)
		g.popup(g.d,"MISSILE",g.LILAC)

func nobles():
	wave+=1
	var center=Vector2(526.,93.)
	for i in 10:
		var angle=TAU*i/10.+wave*.33
		var p:Vector2=center+Vector2.from_angle(angle)*(4.+wave*1.34)
		var e=g.spawn("knight" if (i+wave)%2==0 else "courtier",p)
		e.alert=true
		e.pace=.65
		e.next=i
		e.stun=.4+i*.084
		g.fx.burst(F.world(p,.57),Maze.PURPLE,8)

func fight(e,dt):
	# Unarmed and confused. No attack AI, health drain or false weapon tells.
	e.flash=maxf(0.,e.flash-dt)
	e.stun=maxf(0.,e.stun-dt)
	var run:Vector2=Vector2.from_angle(e.next*1.6+sin(t+e.next)*2.5)
	var speed=1.25 if e.stun<=0. else 0.
	var pt:Vector2=e.pos+(run*speed+e.force)*dt
	e.force=e.force.move_toward(Vector2.ZERO,dt*22.)
	e.pos=pt.clamp(Vector2(512,81),Vector2(543,105))
	e.obj.position=F.world(e.pos)
	g.turn(e.obj,run,dt*.24)
	e.obj.pose(g.time,speed*.48,0.,e.flash*5.,0.,0.)

func tick(dt):
	if g.dead>0: return
	t+=dt
	if on_air:
		airtime+=dt
		var line=floori(airtime/3.35)
		if line>=SHOTS[replay].size(): cut()
		else: segment=line
		return
	if maze: maze.slide(t,burst)
	if racing():
		left=maxf(0.,left-dt)
		warning-=dt
		if warning<=0.:
			warning=clampf(left*.056,.38,2.3)
			g.fx.sound("boss",-12,.48)
			g.shake=maxf(g.shake,.07+.19*(1.-left/46.))
		if left<=0:
			g.shield=0.
			g.hurt(999)
	elif step==THRUST:
		brace+=dt
		if rest>0:
			rest=maxf(0.,rest-dt)
			if rest==0: mana=30.
		elif mana<=0. and g.volley<=0: volley()
		if brace>1.48:
			brace=0.
			g.fx.sound("boom",-11,.69)
			g.fx.burst(F.world(Maze.SITE,1.4),Maze.PINK,22)
			g.hurt(12.)
		g.face=Vector2.LEFT
	elif step==SPLIT:
		burst=minf(1.,burst+dt*.69)
		var holding=Input.is_physical_key_pressed(KEY_F) or g.mouse_down or g.swing>0
		charge=charge+dt if holding else 0.
		g.hero.set_gauntlet(true,charge>=2.,holding)
		if g.units.is_empty():
			if wave<3: nobles()
			else:
				step=WIN
				maze.barrier.hide()
				g.hero.set_gauntlet(true,false)
				g.safe=true
				g.clear_projectiles()
				g.level=10
				g.maximum=205
				g.hp=minf(g.maximum,g.hp+50)
				g.xp=0
				g.boxes+=1
				g.notices.clear()
				g.fx.sound("level")
				g.notice("WINNER    /    PARTY LEVEL 10","Brandon’s hammer comes down. The red forcefield blinks out.",g.GREEN)
				g.checkpoint()
	elif step==RAMP and g.p.x>=547.:
		step=DOOR
		g.notice("THE STAIRWELL","The steps flatten into a long ramp. There’s a familiar door at the bottom.")
	elif step==ABOARD and fade>0:
		fade=maxf(0.,fade-dt)
		if fade<=0: g.panel("invite")
	if trailer() and maze and maze.trailer:
		maze.trailer.set_treats(step<=TREATS)

func pose():
	if on_air:
		frame_shot()
		return
	if step==THRUST:
		g.hero.rotation.y=-PI*.5
		g.hero.thrust_spear(1.-g.swing/.39 if g.swing>0 else 0.)
	# A slight movement of the horizon in the floating trailer.
	g.cam.v_offset=sin(t*.91)*.085 if trailer() else 0.
