extends RefCounted
# One uninterrupted expedition from the changed signs to the training guild.
const F=preload("res://scripts/floor.gd")
const Works=preload("res://scripts/warrens.gd")
enum { FIRST, SECOND, REMAINS, PYGMIES, SOUTH, BASHERS, EAST, VIPERS, DOOR,
	GUARD, LOCKED, BAR, SWING, GRAB, FINISH, DOWN, GEAR, OFFICE, GUILD,
	REVIEW, REWARD, CLENCH, READY }
const TASKS=["Cover the arrow to the stairs","Hide the second sign","Search the torn clothing",
	"Clear the Pygmies","Follow the tracks south","Defeat the Bashers",
	"Follow the tracks east","Take down the Virtuosos","Check the glass doors",
	"Signal Donut at the counter","Break through the gym pack","Pick up the loaded barbell",
	"Strike at the source of the throws","Escape the choke hold","Finish the fight",
	"Get to Donut","Collect the gym equipment","Empty the office","Head to the training guild",
	"Go over the fight with Mordecai","Open the party’s boxes","Try the new bracer",
	"Prepare to return to Meadow Lark"]
const STARTS={FIRST:Vector2(242,56),REMAINS:Vector2(264,55),PYGMIES:Vector2(280,56),
	SOUTH:Vector2(299,60),EAST:Vector2(309,93),DOOR:Vector2(346,93),
	GEAR:Vector2(382,94),REVIEW:Vector2(420,100),CLENCH:Vector2(420,89),READY:Vector2(420,93)}
const GOALS={FIRST:Vector2(247,52.8),SECOND:Vector2(263,52.8),REMAINS:Vector2(275,55),
	SOUTH:Vector2(300,88),EAST:Vector2(329,93),DOOR:Vector2(360.6,93),
	GUARD:Vector2(366,91.5),BAR:Vector2(376,99),SWING:Vector2(383,89),
	GEAR:Vector2(380,86.9),OFFICE:Vector2(365,92.6),GUILD:Vector2(363.4,93),
	REVIEW:Vector2(420,87.4),REWARD:Vector2(425,94),CLENCH:Vector2(420,93),READY:Vector2(420,100)}
const REGIONS=["False Directions","The Lost Scouts","Pygmy Run","The South Cut","Basher Hall",
	"The Crossing","The Poison Gallery","Fitness, Weights, Gains","The Gym","Training Guild"]
const PAGES={
	"glass":["Fitness, Weights, Gains","NEIGHBORHOOD BOSS    /    GLASS DOORS",
		"Level four was the toughest thing in the area.",
		"Carl figures seven or eight for the boss. Good practice for the stairs.",
		"The angle rules out tossing a bomb in from the hall.",
		"Carl lights his next-to-last cigarette. They’ll have to go in together."],
	"rescue":["Still breathing","HEAL CRITTER    /    SCROLL CONSUMED",
		"Nothing happens. Donut is a crawler. Her leg is bent the wrong way.",
		"Carl tests two potions on himself. The poison warning flickers out.",
		"Her leg straightens. She starts making arrangements for Ferdinand.",
		"She already drank her own potion. She’s going to be fine."],
	"lesson":["A lesson in weak spots","TRAINING GUILD    /    PARTY LEVEL 9",
		"The llama had its throat. The Hoarder had the bugs in her mouth.",
		"Donut has 18 Strength against the Juicer’s 25. Her health is the risk.",
		"Her Dodge is at four. Carl’s bare hands can rival ordinary weapons.",
		"Which opening did Donut exploit?"],
	"boxes":["The Gold Brawler Box","DONUT    /    DEXTERITY BRACELET    •    12 HEAL SCROLLS",
		"Puddle Jumper takes 20 mana and ten seconds to cast. Five hours to recharge.",
		"Carl gets a Determine Value potion and 100 Bloodlust shuriken.",
		"He unwraps the chain on his right hand and slides on Grull’s bracer.",
		"Close a fist for two seconds to bring out the spikes."],
	"ready":["Six isn’t enough","BOOK ONE    /    CHAPTER 25",
		"Mordecai advises finding other stairs. He can’t give away the boss.",
		"Brandon and Chris know how to build things. We have the gym equipment.",
		"First, find a Safe Room for the third episode. Then get back to camp.",
		"Party level 9    •    Training complete    •    Checkpoint saved"]
}
var g
var works
var step:=FIRST
var wave:=0
var fog:=0.
var scrolls:=3
var mana:=36.
var rank:=4
var boss_hp:=960
var next_throw:=0.
var delay:=0.
var charge:=0.
var biting:=false
var leap:=0.
var sipping:=0.
var grazes:=0
var blocks:=0
var guessed:=0
var fast:=false
var hit_count:=0
var bottles_used:=0
var ring
var target={ "pos":Vector2(383,89),"climb":.25,"dying":0. }
var misses:=0

func build(game):
	g=game
	g.clear_units()
	g.district.set_progress(3)
	g.stage=7
	g.riding=false
	g.bike.hide()
	g.safe=false
	g.paused=""
	g.notices.clear()
	g.popups.clear()
	g.click_move=null
	g.mouse_down=false
	g.mod=""
	g.iron=0.
	g.volley=0.
	g.dash=0.
	g.shield=0.
	g.swing=0.
	g.slash_time=0.
	g.hero.set_pass(true)
	g.cat.set_pass(true)
	g.hero.set_pads(true)
	if g.east.works: g.east.works.hide()
	works=Works.new()
	g.add_child(works)
	works.setup()
	ring=g.fx.ring(target.pos,1.68,g.RED,.25,true)
	ring.hide()

func place(at:Vector2):
	g.p=at
	g.tpos=at
	g.face=Vector2.RIGHT
	g.d=at+Vector2(-1,.36)
	g.cam.position=F.world(at,.52)+Vector3(8,16,13)
	g.click_move=null
	g.attack_target=null
	g.mouse_down=false
	g.dash=0.
	g.pace=0.

func begin(game):
	build(game)
	g.started=true
	place(STARTS[FIRST])
	g.remaining=minf(144000.,g.remaining)
	g.notice("CHAPTER 23    /    OUT OF SIGHT","A bright arrow points straight to the residents. Frank could follow it too.")
	vermin()
	g.checkpoint()

func vermin():
	for i in 3:
		var rat=g.make("rat",Vector2(273.+i*1.5,55.+i%2),.66)
		rat.scale=Vector3.ONE*1.27
		works.rats.append(rat)

func save()->Dictionary:
	return {"step":step,"rank":rank,"mana":mana,"scrolls":scrolls,"bottles":g.bottles,
		"blocks":blocks,"grazes":grazes,"power":fast,"guessed":guessed,"hit_count":hit_count}

func restore(game,state:Dictionary):
	build(game)
	step=int(state.get("step",FIRST))
	if not STARTS.has(step): step=FIRST
	rank=int(state.get("rank",4))
	mana=float(state.get("mana",36.))
	scrolls=int(state.get("scrolls",3))
	g.bottles=int(state.get("bottles",3))
	blocks=int(state.get("blocks",0))
	grazes=int(state.get("grazes",0))
	fast=bool(state.get("power",false))
	guessed=int(state.get("guessed",0))
	hit_count=int(state.get("hit_count",0))
	place(STARTS[step])
	if step>=REMAINS:
		works.mark(0)
		works.mark(1)
	if step<=REMAINS: vermin()
	if step==PYGMIES: swarm()
	if step>=GEAR:
		works.rack.damage_state(1.)
		works.gym.set_barbell(false)
		works.gym.set_open(true)
		boss_hp=0
	if step>=REVIEW:
		works.guild()
		g.safe=true
	if step>=CLENCH: g.hero.set_gauntlet(true,false)
	if step==READY: g.panel("ready")
	g.discovered.append_array(range(22,F.region(g.p)+1))

func hunting()->bool:
	return step in [PYGMIES,BASHERS,VIPERS,LOCKED]

func resting()->bool:
	return step>=REVIEW or step in [DOWN,GEAR,OFFICE,GUILD]

func in_gym()->bool:
	return step>=GUARD and step<=DOWN

func zoom()->float:
	return -2.6 if fog>0 else (1.2 if in_gym() else 0.)

func chapter()->String:
	if step<GUARD: return "CH. 23     TROGLODYTES"
	if step<GEAR: return "CH. 24     THE JUICER"
	return "CH. 25     LOOT & LESSONS"

func objective()->String:
	return TASKS[step]

func hint()->String:
	match step:
		FIRST,SECOND: return "E   Paint over the directions"
		REMAINS: return "Level 3 rats have picked the bones clean"
		PYGMIES: return "C   Call for a six-mana missile"
		SOUTH,BASHERS: return "2   Stun the pack    •    C   Fire    •    3   Power"
		EAST,VIPERS: return "Cloak blocks tongue poison. Watch the teeth."
		DOOR: return "No line of fire through the glass"
		GUARD: return "C   Three mana will do"
		LOCKED: return "3   Fog    •    Roll clear of the falling plates"
		BAR: return "E   Take the bar    •    Space   Dodge"
		SWING: return "F   Swing inside the broken red circle"
		GRAB: return "C   Call Donut now!"
		FINISH: return "F   Jab and stomp"
		DOWN: return "Inventory locked    /    %.1f s"%delay if delay>0 else "E   Try the Heal Critter scroll"
		GEAR,OFFICE: return "The inventory sorts like items together"
		REVIEW: return "Take the fight notes to the desk"
		REWARD: return "Donut opens her boxes first"
		CLENCH: return "E   Test the right bracer at the circle"
		READY: return "F   Test the gauntlet    /    E   Review the plan"
	return "Follow the gold marker"

func goal()->Vector2:
	if hunting():
		var best=null
		for e in g.units:
			if e.dying<=0 and (best==null or e.pos.distance_to(g.p)<best.pos.distance_to(g.p)): best=e
		if best!=null: return best.pos
	if step==DOWN: return g.d
	return GOALS.get(step,g.p)

func prompt()->String:
	if hunting() or g.p.distance_to(goal())>2.08: return ""
	match step:
		FIRST,SECOND: return "Spray over the sign"
		REMAINS: return "Check the scouts’ belongings"
		DOOR: return "Inspect the gym entrance"
		BAR: return "Lift the barbell"
		DOWN: return "Use Heal Critter" if delay<=0 else ""
		GEAR: return "Stow weights, benches and tools"
		OFFICE: return "Take the laptop and filing cabinet"
		GUILD: return "Leave for the training guild"
		REVIEW: return "Review the battle notes"
		REWARD: return "Unseal the rewards"
		CLENCH: return "Clench your fist" if charge<=0 else ""
		READY: return "Review the plan"
	return ""

func interact():
	match step:
		FIRST,SECOND:
			works.mark(step)
			g.fx.burst(F.world(goal(),1.7),g.FX.ICE,18)
			g.fx.sound("dash",-6,.67)
			step+=1
			if step==REMAINS:
				g.notice("MEADOW LARK    /    ROUTE HIDDEN","The scouts went this way. Look for what the rats left behind.")
				g.checkpoint()
		REMAINS:
			g.queue_log("THE SCOUTS","Shredded clothes and bones. No pants. No shoes. The rats are up to level three.")
			step=PYGMIES
			swarm()
			g.notices.clear()
			g.notice("TROGLODYTE PYGMIES    /    LEVEL 2","They’re fast. Get between the club carriers and Donut. Press C for a missile.",g.RED)
			g.checkpoint()
		DOOR: g.panel("glass")
		BAR:
			step=SWING
			works.gym.set_barbell(false)
			works.held.show()
			ring.show()
			g.notice("STRENGTH    /    9","Walk into the broken red ring. Hold F to swing the loaded bar.")
		DOWN: g.panel("rescue")
		GEAR:
			g.queue_log("GYM EQUIPMENT","Free weights, benches, metal frames and tools sorted into the inventory.")
			g.scrap+=6
			step=OFFICE
		OFFICE:
			g.notice("FILING CABINET","There’s a bottle of Black Label in the drawer. The whole thing fits.",g.GOLD)
			step=GUILD
			works.gym.set_open(true)
		GUILD:
			works.guild()
			place(STARTS[REVIEW])
			step=REVIEW
			g.safe=true
			g.hp=g.maximum
			g.remaining=minf(g.remaining,118800.)
			g.notice("TRAINING GUILD","Mordecai has the fight notes. Donut wants to know what he thought of the bite.")
			g.checkpoint()
		REVIEW: g.panel("lesson")
		REWARD: g.panel("boxes")
		CLENCH: charge=.001
		READY: g.panel("ready")

func panel_action(page:String,which:int):
	g.paused=""
	if which<0: return
	match page:
		"ready": g.borough.begin(g)
		"glass":
			step=GUARD
			works.gym.set_open(true)
			place(Vector2(363.6,93))
			g.cat_timer=1.05
			g.volley=0.
			mana=36.
			fast=true
			g.spawn("pygmy",GOALS[GUARD])
			g.notices.clear()
			g.notice("PARTY CHAT    /    DONUT","THE ONE AT THE COUNTER, CARL? I CAN GET HIM FOR THREE.",g.LILAC)
		"rescue":
			step=GEAR
			g.level=9
			g.maximum=190
			g.hp=minf(190.,g.hp+50.)
			g.xp=0
			g.boxes+=3
			g.safe=true
			g.fx.sound("level")
			g.queue_log("DONUT    /    RECOVERED","Low Constitution means a long delay between potions. Heal Critter didn’t work.")
			g.notice("BOTH CRAWLERS    /    LEVEL 9","Donut drank her potion when Carl wasn’t looking. Time to loot.")
			g.checkpoint()
		"lesson":
			if which==0:
				g.panel("lesson")
				return
			guessed=which
			step=REWARD
			g.queue_log("MORDECAI","Low Intelligence shortens the fog. Six crawlers are too few for a borough boss.")
			g.notice("BOSS WEAKNESSES","Right. Donut found the neck vein." if which==2 else "Check the notes. Donut bit through the exposed vein in his neck.",g.GREEN)
		"boxes":
			step=CLENCH
			g.opened+=g.boxes
			g.boxes=0
			g.hero.set_gauntlet(true,false)
			g.queue_log("PUDDLE JUMPER","20 mana. Line of sight. Ten seconds to cast, five hours to recharge.")
			g.queue_log("BRONZE BOSS BOX","100 Enchanted Shuriken of Bloodlust. Damage compounds by 8% on the same mob type.")
			g.queue_log("GOLD BRAWLER BOX","War Gauntlet of the Exalted Grull. +1 DEX, +2 Iron Punch, +1 Powerful Strike. 2% stun.")
			g.notice("RIGHT HAND    /    GRULL","Test the bracer in the circle. A closed fist brings out the steel.")
			g.checkpoint()

func limit(pos:Vector2,old:Vector2)->Vector2:
	if step<=DOOR:
		pos.x=minf(pos.x,[250.,266.,280.,303.5,304.,311.,327.,347.5,361.35][step])
		if step==PYGMIES: pos.y=minf(pos.y,64.4)
		if step in [SOUTH,BASHERS]: pos.y=maxf(pos.y,53.)
		if step==BASHERS: pos.y=maxf(pos.y,85.6)
		if step>=EAST: pos.x=maxf(pos.x,294.)
		if step==VIPERS: pos.x=maxf(pos.x,326.6)
	elif step<=GUILD:
		if step in [GRAB,FINISH]: return old
		pos.x=clampf(pos.x,363.3,386.1)
		pos.y=clampf(pos.y,86.4,100.65)
		if pos.x<366.3: pos.y=clampf(pos.y,92.45,96.5)
		if step==GUARD: pos.x=minf(364.,pos.x)
	else:
		pos.x=clampf(pos.x,415.,425.)
		pos.y=clampf(pos.y,87.3,102.)
		if step==CLENCH and charge>0: return old
	return pos

func swarm():
	wave+=1
	var center:Vector2={PYGMIES:Vector2(293,56),BASHERS:Vector2(302,93),VIPERS:Vector2(337,93),LOCKED:Vector2(375,93)}[step]
	var group=[]
	match step:
		PYGMIES: group=["pygmy","pygmy","pygmy","pygmy"] if wave==1 else ["pygmy","pygmy","pygmy"]
		BASHERS: group=["basher","basher","pygmy","basher"] if wave==1 else ["basher","pygmy","basher"]
		VIPERS: group=["virtuoso","basher","virtuoso"] if wave==1 else ["virtuoso","virtuoso","basher","pygmy"]
		LOCKED: group=["basher","basher","basher","basher","basher","basher","virtuoso","virtuoso","virtuoso"]
	for i in group.size():
		var offset=Vector2.from_angle((i+.2*wave)*TAU/group.size())*Vector2(5.6,5.4)
		if step==LOCKED:
			offset=Vector2((i%3-1)*3+(2.5 if i>5 else -2.),(floorf(i/3.)-1)*3.5)
		var e=g.spawn(group[i],center+offset)
		e.alert=true
		e.chill=.35+i*.13
	g.fx.sound("boss",-12,1.3)

func fight(e,dt):
	var stat=g.STATS[e.type]
	var obj=e.obj
	for field in ["chill","stun","flash","attack"]: e[field]=maxf(0.,e[field]-dt)
	e.pace=0.
	var dist:float=e.pos.distance_to(g.p)
	var dir:Vector2=e.pos.direction_to(g.p)
	var lash=e.type=="virtuoso" and (dist>=2. or e.next%2==0)
	if step==GUARD: g.turn(obj,dir,dt)
	elif e.wind>0:
		e.wind-=dt
		if e.wind<=0:
			e.warning.queue_free()
			e.warning=null
			e.attack=.28
			e.chill=.93
			var poison=bool(e.get("tongue",false))
			if poison:
				g.fx.sound("slash",-8,1.5)
				var hit=Geometry2D.get_closest_point_to_segment(g.p,e.pos,e.aim)
				if hit.distance_to(g.p)<.76:
					blocks+=1
					if blocks<=2: g.popup(g.p,"CLOAK   /   RESIST",g.GREEN,2.4)
					g.fx.wave(g.p,.82,g.GREEN)
			else:
				g.fx.arc(e.pos,e.pos.direction_to(e.aim),stat[2],g.RED,1.9,.68)
				if e.aim.distance_to(g.p)<stat[2] and e.stun==0.: g.hurt(stat[3])
	elif e.stun<=0. and fog<=0:
		g.turn(obj,dir,dt)
		if dist<(4.57 if lash else stat[2]+.44) and e.chill<=0. and F.clear_line(e.pos,g.p,.1):
			e.tongue=lash
			e.duration=.64 if lash else .55 if e.type=="basher" else .4
			e.wind=e.duration
			e.next+=1
			e.aim=e.pos+dir*minf(dist,4.57 if lash else .72)
			if e.type=="virtuoso": obj.reach=0.
			if lash:
				obj.reach=maxf(1.,dist)
				e.warning=g.fx.ring((e.pos+e.aim)*.5,1.,g.GREEN,.28)
				e.warning.scale=Vector3(.61,1,dist*.5+.27)
				e.warning.rotation.y=atan2(dir.x,dir.y)
			else: e.warning=g.fx.ring(e.aim,stat[2],g.RED,.19)
		elif dist>1.26:
			var move:Vector2=e.pos.direction_to(F.route(e.pos,g.p))
			for other in g.units:
				if other==e or other.dying>0: continue
				var diff:Vector2=e.pos-other.pos
				if diff.length_squared()<1.8: move+=diff.normalized()*(1.32-diff.length())*1.2
			e.pos=F.walk(e.pos,move.limit_length()*stat[1]*dt,stat[4],false,false)
			e.pace=1.
	if e.force.length()>.05:
		e.pos=F.walk(e.pos,e.force*dt,stat[4],false,false)
		e.force=e.force.move_toward(Vector2.ZERO,dt*28.)
	if step==LOCKED: e.pos=limit(e.pos,e.pos)
	obj.position=F.world(e.pos)
	var anim=(1.-e.wind/e.duration)*.49 if e.wind>0 else 1.-e.attack/.56 if e.attack>0 else 0.
	obj.pose(g.time,e.pace,anim,e.flash*5,0.,0.)

func special():
	if g.paused!="" or g.dead>0: return
	if step in [LOCKED,BAR,SWING]:
		if scrolls<=0 or fog>0: return
		scrolls-=1
		fog=3.5
		g.fx.wave(g.p,8.,g.FX.ICE,.83,.27)
		g.fx.sound("dash",-4,.53)
		g.popup(g.p,"CONFUSING FOG",g.FX.ICE,2.38)
		for e in g.units:
			if e.wind<=0 or e.dying>0: continue
			e.wind=0.
			if is_instance_valid(e.warning): e.warning.queue_free()
			e.warning=null
	elif step<=DOOR and rank==5:
		fast=not fast
		g.popup(g.d,"3 MANA" if fast else "6 MANA",g.LILAC,1.35)
		g.fx.sound("click")

func missile(manual:bool):
	if step==GRAB:
		biting=true
		g.volley=.4
		return
	if step in [DOWN,FINISH] or sipping>0: return
	var prey=g.nearest(g.d,10. if manual else 7.8)
	var power=3 if fast and rank==5 else 6
	if step in [LOCKED,BAR,SWING] and boss_hp>320 and (prey==null or not manual):
		prey=target
		power=6
	if prey==null: return
	if mana<power:
		if step in [LOCKED,BAR,SWING]:
			sipping=1.6
			bottles_used+=1
			g.popup(g.d,"MANA POTION",g.LILAC,1.68)
			g.fx.sound("gulp")
		return
	mana-=power
	g.cat_timer=1.2 if power==6 else .89
	g.volley=.84 if manual else .46
	g.shoot(g.d,prey.pos,prey,false,false,power)
	g.fx.sound("bolt",-8 if manual else -15,1.23)

func impact(s):
	if s.target==target:
		boss_hp=maxi(320,boss_hp-108)
		g.fx.burst(F.world(target.pos,1.13),g.LILAC,12)
		g.popup(target.pos,"MISSILE",g.LILAC)
		return
	if s.target.dying>0: return
	g.damage(s.target,s.power*16.,g.LILAC,Vector2.ZERO)
	if rank==4:
		rank=5
		fast=true
		g.notices.clear()
		g.notice("MAGIC MISSILE    /    LEVEL 5","Donut can vary the cost from three to six mana. Press 3 to switch power.",g.LILAC)
		g.fx.sound("level")

func companion(dt)->bool:
	if step in [LOCKED,BAR,SWING] and boss_hp>320 and g.cat_timer<=0 and g.started: missile(false)
	if step not in [GRAB,FINISH,DOWN]: return false
	if step==GRAB:
		var dest:Vector2=g.p+Vector2(.25,-.42)
		if biting:
			leap=minf(1.,leap+dt*1.75)
			g.d=g.d.move_toward(dest,dt*9.)
			if leap>=1. and g.d.distance_to(dest)<.12:
				step=FINISH
				g.volley=0.
				g.fx.burst(F.world(dest,1.42),g.RED,11)
				g.fx.sound("hurt")
				g.popup(g.p,"NECK VEIN",g.GOLD,2.4)
				g.queue_log("THE BITE","Donut’s teeth opened a vein. His grip broke. He knocked her into the wall.")
	elif step==FINISH:
		g.d=g.d.move_toward(Vector2(384,99.9),dt*17.)
	else: g.d=Vector2(384,99.9)
	g.cat.pose(g.time,0.,0.,0.,0.,0.)
	return true

func blocked(slot:int)->bool:
	if slot==5:
		if step==DOWN and delay>0:
			g.popup(g.p,"LOCKED",g.RED)
			return true
		return false
	if step in [GUARD,GRAB,DOWN]: return true
	if step==FINISH: return slot!=0
	if in_gym() and slot==1:
		g.popup(g.p,"NO CLEAR THROW",g.RED)
		return true
	return false

func strike()->bool:
	if step==FINISH:
		step=DOWN
		g.safe=true
		g.kills+=1
		g.dash=0.
		g.shake=.36
		boss_hp=0
		delay=10.
		g.d=Vector2(384,99.9)
		works.gym.set_lockdown(false)
		g.fx.sound("boom")
		g.fx.wave(g.p,2.8,g.GOLD)
		g.notice("WINNER    /    INVENTORY LOCKED","Donut’s hurt. Get over to her. Ten seconds before you can open the inventory.",g.RED,5.)
		return true
	if step!=SWING: return false
	g.fx.arc(g.p,g.face,3.24,g.GOLD,4.6)
	if g.p.distance_to(target.pos)>2.45: return true
	g.shake=.16
	hit_count+=1
	boss_hp=maxi(15,boss_hp-79)
	g.fx.burst(F.world(target.pos,1.23),g.GOLD,15)
	g.fx.sound("hit",-6,.68)
	works.rack.damage_state(clampf(1.-float(boss_hp-15)/305.,0.,1.))
	if boss_hp<=15:
		step=GRAB
		works.rack.damage_state(1.)
		g.notices.clear()
		g.clear_projectiles()
		for w in works.weights: w[0].queue_free()
		works.weights.clear()
		works.held.hide()
		ring.hide()
		g.volley=0.
		g.dash=0.
		g.fx.sound("boss",-8,.65)
		g.notice("CHOKE HOLD    /    CARL CAN’T MOVE","Press C to call Donut. She’s close enough to jump.",g.RED,6.)
	return true

func volley_of_weights(dt):
	next_throw-=dt
	if next_throw<=0:
		next_throw=2.25 if step==LOCKED else 1.7
		var at:Vector2=g.p
		if fog>0: at+=Vector2.from_angle(g.time)*3.2
		at=limit(at,g.p)
		g.trap(at,2.24,1.18,29.)
		works.throw_weight(at)
		g.fx.sound("slash",-7,.67)
	for w in works.weights.duplicate():
		var node=w[0]
		var at=w[1]
		var t:float=node.get_meta("t",0.)+dt/1.18
		node.set_meta("t",t)
		node.position=w[2].lerp(F.world(at,.2),t)+Vector3.UP*sin(PI*t)*1.5
		node.rotation=Vector3(t*11.,t*9.,t*3.)
		g.fx.burst(node.position,g.GOLD,2,.37)
		if t>=1.:
			if g.p.distance_to(at)<2.24 and g.shield<=0: grazes+=1
			works.weights.erase(w)
			node.queue_free()

func tick(dt):
	if g.dead>0: return
	if step<=REMAINS:
		for rat in works.rats:
			var flee:bool=rat.position.distance_to(F.world(g.p))<5.
			if flee:
				rat.position.z=minf(62.1,rat.position.z+dt*4.4)
				if rat.position.z>62.: rat.hide()
			rat.pose(g.time,1. if flee else 0.,0.,0.,0.,0.)
	elif not works.rats.is_empty():
		for rat in works.rats: rat.queue_free()
		works.rats.clear()
	if step<GUARD: mana=minf(36.,mana+dt*1.8)
	if sipping>0:
		sipping=maxf(0.,sipping-dt)
		if sipping<=0: mana=36.
	if step==SOUTH and g.p.y>=85.8:
		step=BASHERS
		g.notices.clear()
		g.notice("BASHERS    /    LEVEL 3","Hand-sized clubs have given way to heavier blows. Stomp to stun the pack.")
		swarm()
	if step==EAST and g.p.x>=326.8:
		step=VIPERS
		g.notices.clear()
		g.notice("VIRTUOSOS    /    LEVEL 4","Let Carl take the tongue strike. His nightgaunt cloak resists the poison.",g.GREEN)
		swarm()
	if hunting() and g.units.is_empty():
		if wave==1 and step!=LOCKED: swarm()
		else:
			wave=0
			step+=1
			if step!=BAR:
				rank=5
				mana=36.
				g.remaining=maxf(1.,g.remaining-3600.)
				if step==SOUTH: g.notice("PARTY CHAT    /    DONUT","I HAVE EIGHTEEN STRENGTH. YOU HAVE NINE. I STILL PREFER MAGIC.",g.LILAC)
				if step==DOOR:
					g.hp=g.maximum
					g.notice("NEIGHBORHOOD BOSS","No more tracks. There’s light through a pair of glass doors.")
				g.checkpoint()
			else:
				g.notices.clear()
				g.notice("SIX BASHERS    /    THREE VIRTUOSOS","Donut has been working on the boss. Get the loaded bar off the floor.")
	if step==GUARD and g.units.is_empty():
		step=LOCKED
		works.gym.set_open(false)
		works.gym.set_lockdown(true)
		g.notices.clear()
		g.notice("LEVEL 9    /    NEIGHBORHOOD BOSS","The doors seal. Press 3 for Confusing Fog. Don’t stand under a flaming weight.",g.RED,4.2)
		swarm()
		next_throw=2.2
	if step in [LOCKED,BAR,SWING]:
		volley_of_weights(dt)
		fog=maxf(0.,fog-dt)
	elif step==GRAB:
		fog=0.
		if not biting:
			delay+=dt
			if delay>.85:
				delay=0.
				g.hurt(8)
	elif step==DOWN: delay=maxf(0.,delay-dt)
	if step==CLENCH and charge>0:
		g.hero.set_gauntlet(true,false,true)
		charge+=dt
		if charge>=2.:
			step=READY
			charge=0.
			g.hero.set_gauntlet(true,true)
			g.fx.sound("open")
			g.fx.wave(g.p,1.82,g.GOLD)
			g.notice("GRULL    /    +3 STRENGTH","Steel folds over Carl’s right fist. It retracts when his hand opens.")
			g.checkpoint()
			delay=2.8
	elif step==READY:
		delay=maxf(0.,delay-dt)
		charge=charge+dt if (Input.is_physical_key_pressed(KEY_F) or g.mouse_down) else 0.
		g.hero.set_gauntlet(true,delay>0 or charge>=2.,charge>0.)

func pose(_dt):
	if works.held.visible:
		g.hero.hold_bar(1.-g.swing/.39 if g.swing>0 else 0.)
		works.held.global_transform=g.hero.bar_grip()
	if step==GRAB and biting:
		g.cat.bite(leap)
	if step==DOWN or (step==FINISH and g.d.y>99.): g.cat.injured()
