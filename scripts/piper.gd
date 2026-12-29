extends RefCounted
# Commit only completed actions. The active projectile, fuse and cutaway always
# replay from the last stable decision, never from a half-spent inventory.
const F=preload("res://scripts/floor.gd")
enum { HIDE, JUMP, CHARM, LURE, THROW, GUARD, LEAP, SPOILS, STOCK, KIT, LEAVE, BREAK,
	BIKE, MIX, SHARE, BRACE, RAISE, RIG, RUN, BLAST, WAKE, STILL, MAP, EAST, DESK, BOX, VISIT }
const AMBUSH=Vector2(908.5,93)
const LAND=Vector2(931.7,92)
const FIRE=[Vector2(912.5,93),Vector2(917.5,93)]
const DOOR=Vector2(930.5,82)
const CYCLE=Vector2(938,100.8)
const WALL=Vector2(927,93)
const FALL=Vector2(928.7,94.7)
const TABLE=Vector2(926,98.5)
const RUN_PATH=[FALL,Vector2(926.5,90),Vector2(926.8,85.6),DOOR]
const WATER=Vector2(1002,68)
const STABLE={HIDE:Vector2(923.5,93),GUARD:AMBUSH,SPOILS:Vector2(909,93),STOCK:Vector2(915,93),
	KIT:Vector2(933,100),LEAVE:Vector2(936,100),BIKE:Vector2(923,93),BRACE:Vector2(936.5,99.5),
	WAKE:TABLE,STILL:TABLE,MAP:Vector2(928,66),EAST:Vector2(936,71),DESK:Vector2(989,68),
	BOX:Vector2(997,66),VISIT:Vector2(1001,71)}
const TASKS=["Fall back to the west exit","Send Donut to the tub","Try to charm the room",
	"Lead the workers into the passage","Light both halves of the column","Keep Max between the exits",
	"Bring Max down","Search the two laminak","Strip the filling room","Examine the bicycle","Leave the boss alone",
	"Get away from the door","Reach the bicycle blender","Pedal until it turns pink","Share the smoothie",
	"Deploy a fortress brace","Raise a dead consultant","Rig the courier","Get behind the alchemy table",
	"Hold on to Donut","Recover your sight","Search the ruined still","Loot the neighborhood map",
	"Reach the tutorial guild","Ask about Damien","Open the boss reward","Check the puddle"]
const PAGES={
	"charm":["Plan Pied Piper","CH. 33    /    PUDDLE JUMPER    /    5 HOUR COOLDOWN",
		"Caroline and Max come straight over. Forty workers keep filling jugs.",
		"The charm only took on the two supervisors. Carl has the smoke signal ready.",
		"Donut tells them dingoes are attacking their people outside.",
		"Hold the west exit. Wait for each group to enter the fire zone."],
	"laminak":["Two sales pitches","LEVEL 11    /    AIMING 4    /    SLINGSHOT 3",
		"Fifty gold and more brochures. Neither carried a cure for the Taint.",
		"Carl packs both bodies for alchemy, wings and clothes included.",
		"They trusted Donut. Carl tries to remember who put them all down here.",
		"Max called for someone named Damien. Ask Mordecai about him."],
	"stockroom":["Leave the tub","80 EMPTY JUGS    /    60 FULL",
		"The feed line is still running. The vat is bolted to the tiles.",
		"Carl packs the banner and both tables. One is an alchemy workstation.",
		"Beyond them sits a bicycle with no rear wheel to carry it anywhere.",
		"Check the jars beside the pedals."],
	"recipe":["Immunity smoothie","REV-UP    /    RECIPE DISCOVERED",
		"Two boxes of glass jars, a lid with blades and a pedal drive.",
		"The recipe calls for moonshine and a dead laminak. Carl puts it away.",
		"One hobgoblin detonator left. There could be kids behind that door.",
		"Skip the boss room. Return to the passage."],
	"breach":["The door gives way","KRAKAREN CLONE    /    NEIGHBORHOOD BOSS    /    LEVEL 10",
		"Bars fall across the passage. A tentacle smashes through the filling room.",
		"Every clone they kill means two more from Krakaren Prime.",
		"Donut takes the consultants. Carl needs that bicycle after all.",
		"NEW ACHIEVEMENT    /    Wait, Bosses Can Leave Their Rooms?"],
	"drink":["Bottoms up","BUZZED    /    +3 CHARISMA    /    −1 DEXTERITY",
		"Carl takes a mouthful. Donut gets the rest.",
		"Shaky Cam. Truth Serum. The drink blocks new diseases and debuffs.",
		"It won’t cure the Taint he already has. A new tentacle starts to spray.",
		"Get a brace between you and the attack. Keep ten mana for Second Chance."],
	"waking":["Through the ringing","CH. 35    /    BUGABOO",
		"Donut dragged Carl clear. Her scroll brings back enough sight to cast Heal.",
		"The table broke his legs. His jacket is scorched. The cloak is fine.",
		"The brace is gone. The alchemy workstation hasn’t got a scratch.",
		"Recover the table. Follow the pipe through the broken doors."],
	"distillery":["The still","NEIGHBORHOOD BOSS    /    DEFEATED",
		"That little copper pot fed the whole room.",
		"Past the wrecked still lie the dead clone and dozens of consultants.",
		"The cage in the corner held Brindle Grubs. Even those are dead.",
		"Take the map before anything else smells the bodies."],
	"swarm":["Fifty red dots","NEIGHBORHOOD MAP    /    BRINDLE GRUBS",
		"At least fifty grubs are closing on the still from every direction.",
		"Fighting here would only give the survivors more to eat.",
		"There’s a tutorial guild at the far end of the east passage.",
		"Follow the green stripes."],
	"bugaboo":["Behind the counter","MORDECAI    /    BUGABOO",
		"Mordecai won’t contact Odette. He still thinks they should go back on her show.",
		"Damien oversees a city-sized district. Two steps up from Mordecai.",
		"Some mobs are natives. Others are AI creations or a writer’s hybrid.",
		"He won’t discuss the tattoo. Someone important is on the way."],
	"bigboi":["Dungeonpreneur","JUG O’ BOOM    /    DUNGEON CODEX",
		"Carl’s explosive skills reach seven. The dungeon recorded his invention.",
		"His boss reward is a pair of cursed BigBoi Boxers with Protective Shell.",
		"Then the system interrupts with a warning about attacking Admins.",
		"Something is stirring in the puddle."],
	"visitor":["An unexpected guest","BOOK ONE    /    CHAPTER 35 COMPLETE",
		"A kua-tin rises out of the water in front of Carl.",
		"Mordecai’s visitor has arrived. The warning suddenly makes sense.",
		"The guild is safe. The Floor Two clock keeps running.",
		"Checkpoint saved in the guild. Chapter 36 begins with the meeting."]}
var g
var r:
	get: return g.second.road
var s:
	get: return g.second
var w:
	get: return r.world
var active:=false
var flight=preload("res://scripts/flight.gd").new()
var step:=HIDE
var age:=0.
var jump_cd:=0.
var immunity:=0.
var blasts:=0
var hits:=0
var danger:=0.
var warning
var mark=Vector2.ZERO
var sparks
var tracer
var target=Vector2.ZERO
var launch_at=Vector3.ZERO
var launched:=0.
var cursor
var buffer:=0.
var gate
var kit
var bench
var spare
var banner
var brace
var chest
var water
var pool=preload("res://scripts/pool.gd").new()
var body
var bomb
var courier=FALL
var mist:=false
var cover:=false
var burns=[]
var missile
var wave:=0
var ripples=[]
var full:=0
var material_count:=0
var gold:=0
var slams:=0
var misses:=0
var cast_count:=0
var armor:=0

func save()->Dictionary:
	assert(step in STABLE)
	var alive=[]
	for unit in g.units:
		if unit.dying<=0: alive.append([unit.pos.x,unit.pos.y,unit.hp])
	var snapshot={"step":step,"jump":jump_cd,"immunity":immunity,"full":full,"material":material_count,
		"gold":gold,"slams":slams,"misses":misses,"casts":cast_count,"armor":armor,"alive":alive,"wave":wave}
	if flight.active: snapshot.flight=flight.save()
	return snapshot

func make(kind:String,point:Vector2,yaw:=0.):
	var obj=preload("res://scripts/pedal.gd").new()
	w.add_child(obj)
	obj.setup(kind)
	obj.position=F.world(point,.02)
	obj.rotation.y=yaw
	return obj

func begin(game,data:Dictionary={}):
	g=game
	active=true
	step=int(data.get("step",HIDE))
	if step not in STABLE: step=HIDE
	jump_cd=float(data.get("jump",0.))
	immunity=float(data.get("immunity",0.))
	full=int(data.get("full",0))
	material_count=int(data.get("material",0))
	gold=int(data.get("gold",0))
	slams=int(data.get("slams",0))
	misses=int(data.get("misses",0))
	cast_count=int(data.get("casts",0))
	armor=int(data.get("armor",0))
	blasts=2 if step>=GUARD else 0
	hits=3 if step>LEAP else 0
	g.p=STABLE[step]
	g.tpos=g.p
	g.d=Vector2(920.,93.) if step==GUARD else g.p+Vector2(-.92,.43)
	g.face=Vector2.LEFT if step==HIDE else Vector2.RIGHT
	g.paused=""
	g.safe=F.region(g.p)==51
	g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
	g.notices.clear()
	g.discovered.clear()
	g.discovered.append_array(range(42,F.region(g.p)+1))
	gate=g.fx.portcullis(8.)
	gate.position=Vector3(920.1,0,93)
	gate.rotation.y=PI/2
	kit=make("bike",CYCLE)
	bench=make("table",Vector2(933,102))
	spare=make("table",Vector2(928,102))
	banner=make("banner",Vector2(936,83))
	brace=make("brace",WALL)
	if step<GUARD: w.shift(g.time)
	else: w.clear_crew()
	if step==GUARD: watch()
	if step in [BIKE,BRACE]: battle(data)
	if step>=WAKE: aftermath()
	decorate()
	if step==VISIT:
		if data.has("flight"): flight.begin(g,data.flight)
		else: g.panel("visitor")
	if data.is_empty():
		g.queue_log("PLAN PIED PIPER","Carl attracts fairies. Hide him by the far exit. Smoke is Donut’s signal to run.")
		g.checkpoint()

func decorate():
	var sealed=step>=BREAK and step<WAKE
	w.door.set_broken(step>=BREAK)
	gate.visible=sealed
	kit.visible=step<=KIT or step in [BIKE,MIX,SHARE]
	spare.visible=step<=STOCK
	banner.visible=spare.visible
	bench.visible=step<=STOCK or step in [RUN,BLAST,WAKE]
	brace.visible=step in [RAISE,RIG,RUN]
	w.tub.visible=step<WAKE
	for item in w.inventory: item.visible=step<=STOCK
	if step>=RUN:
		bench.set_cover(true)
		bench.rotation.x=-PI/2
		bench.position=F.world(TABLE,.72)
	if chest: chest.visible=step==BOX
	if water: water.visible=step==VISIT

func change(next:int):
	step=next
	age=0.
	g.click_move=null
	g.mouse_down=false
	g.attack_target=null
	decorate()
	if step in STABLE: g.checkpoint()

func task()->String: return flight.task() if flight.active else TASKS[step]
func chapter()->String:
	if flight.active: return flight.chapter()
	if step>=WAKE: return "CH. 35     BUGABOO"
	if step>=BIKE: return "CH. 34     KRAKAREN"
	return "CH. 33     PLAN PIED PIPER"

func hint()->String:
	if flight.active: return flight.hint()
	match step:
		HIDE: return "Carl draws aggro. Get out of sight."
		JUMP: return "C    Puddle Jumper   /   20 MP"
		CHARM: return "E    Check who responded"
		LURE: return "Wait for the gold ring"
		THROW: return "Jug in flight" if tracer else "1    Throw now    /    %d left"%(2-blasts)
		GUARD: return "F    Slingshot    •    %d / 3 hits"%hits if guarding() else "Back to the west exit!"
		LEAP: return "Donut has a clear line"
		SPOILS: return "Recover the drops in the passage"
		STOCK: return "Pack the tables by the south wall"
		KIT: return "Check the jars in the corner"
		LEAVE: return "Head west past the tub"
		BREAK: return "The exit is sealing"
		BIKE: return "Dodge red circles. Go southeast."
		MIX: return "Blending    /    %d%%"%mini(100,int(age*42.))
		SHARE: return "E    Drink before the spray"
		BRACE: return "Stay south of the tub"
		RAISE: return "C    Second Chance    /    10 MP" if s.mana>=10. else "Recovering mana    /    %d of 10"%int(s.mana)
		RIG: return "E    Fit the last detonator"
		RUN: return "Stand inside the gold ring"
		BLAST: return "Take cover!"
		WAKE: return "E    Heal with Donut"
		STILL: return "Go north through the breach"
		MAP: return "Find the brass survey table"
		EAST: return "Follow the green stripes east"
		DESK: return "Speak to the guild guide"
		BOX: return "Collect the neighborhood reward"
		_: return "E    Review the end of Chapter 35"

func goal()->Vector2:
	if flight.active: return flight.goal()
	match step:
		HIDE,JUMP: return AMBUSH
		CHARM: return LAND
		LURE,THROW: return FIRE[blasts]
		GUARD: return target if guarding() else AMBUSH
		LEAP,SPOILS: return Vector2(915,93)
		STOCK: return Vector2(933,101)
		KIT,BIKE,MIX,SHARE: return CYCLE
		LEAVE,BREAK: return Vector2(922,93)
		BRACE: return WALL
		RAISE,RIG: return FALL
		RUN,BLAST,WAKE: return TABLE
		STILL: return Vector2(927,66)
		MAP: return Vector2(936,70)
		EAST: return Vector2(989,68)
		DESK: return Vector2(997,66)
		BOX: return Vector2(1001,71)
		_: return WATER

func prompt()->String:
	if flight.active: return flight.prompt()
	if step==CHARM: return "Check the charm"
	if g.p.distance_to(goal())>2.1: return ""
	return {SPOILS:"Loot the laminak",STOCK:"Pack the stock",KIT:"Examine the blender",LEAVE:"Leave quietly",
		BIKE:"Pedal the blender",SHARE:"Share the smoothie",BRACE:"Set the brace",
		RIG:"Arm the courier",WAKE:"Cast Heal",STILL:"Search the still",MAP:"Take the map",
		DESK:"Ask Mordecai",BOX:"Open the box",VISIT:"Review the meeting"}.get(step,"")

func interact():
	if flight.active:
		flight.interact()
		return
	match step:
		BIKE:
			cancel_warning()
			g.p=CYCLE+Vector2(-.43,.38)
			g.dash=0.
			g.swing=0.
			g.hero.set_sling(false)
			change(MIX)
		BRACE:
			if not mist: spray()
			change(RAISE)
			g.fx.sound("open")
		RIG:
			bomb=w.prop("jug",FALL.x,FALL.y)
			bomb.set_lit(true)
			g.fx.box(bomb,Vector3(.27,.27,0),Vector3(.15,.56,.19),g.fx.mat(Color("aa2215")))
			full-=1
			change(RUN)
		_:
			var page={CHARM:"charm",SPOILS:"laminak",STOCK:"stockroom",KIT:"recipe",LEAVE:"breach",BREAK:"breach",
				SHARE:"drink",WAKE:"waking",STILL:"distillery",MAP:"swarm",DESK:"bugaboo",BOX:"bigboi",VISIT:"visitor"}.get(step,"")
			if step==LEAVE:
				g.blast(DOOR,5.)
				g.fx.sound("boss")
				change(BREAK)
			elif page!="": g.panel(page)

func panel_action(page:String,which:int):
	g.paused=""
	if which<0:
		if page=="breach": age=0.
		return
	match page:
		"visitor":
			if not flight.active: flight.begin(g)
		"charm": change(LURE)
		"laminak":
			gold=50
			material_count=2
			g.queue_log("CAROLINE & MAX","25 gold each. Both carried brochures. No potion to protect against the Taint.")
			change(STOCK)
		"stockroom":
			full=60
			g.queue_log("FILLING ROOM","80 empties, 60 full jugs, two tables and a banner. Left the bolted vat.")
			change(KIT)
		"recipe":
			g.queue_log("REV-UP IMMUNITY SMOOTHIE","Pedal one laminak and moonshine together. Prevents new disease. Causes Buzzed.")
			change(LEAVE)
		"breach":
			r.taint=300.
			battle()
			g.notice("THE TAINT    /    5 MIN","More consultants. Get to the bicycle while Donut holds them off.",g.RED)
			change(BIKE)
		"drink":
			material_count-=1
			full-=1
			immunity=120.
			# Second wave arrives as the pair finish the drink.
			wave=2
			for point in [Vector2(924,93.8),Vector2(930,96.)]: r.spawn(point,1.5)
			kit.pedal(0.)
			g.queue_log("BUZZED","Both drank. +3 CHA, −1 DEX. Shaky Cam and Truth Serum. Existing Taint still active.")
			change(BRACE)
		"waking":
			g.hp=g.maximum
			g.fx.wave(g.p,2.,g.GREEN)
			g.queue_log("SCROLL OF HEAL","The Taint ran out before Donut could heal Carl. His own spell finished the job.")
			change(STILL)
		"distillery": change(MAP)
		"swarm":
			g.queue_log("NEIGHBORHOOD MAP","50+ Brindle Grubs. East to the tutorial guild.")
			change(EAST)
		"bugaboo":
			g.queue_log("DAMIEN","Location manager for a district the size of a city. Mordecai reports to one of his staff.")
			change(BOX)
		"bigboi":
			g.boxes=maxi(0,g.boxes-1)
			g.opened+=1
			armor=1
			g.queue_log("DUNGEONPRENEUR","Explosives 7. BigBoi Boxers • Cursed • Protective Shell.")
			g.fx.wave(WATER,2.,g.LILAC)
			change(VISIT)
			g.panel("visitor")

func skip_time(seconds:float):
	g.remaining=maxf(0.,g.remaining-seconds)
	r.taint=maxf(0.,r.taint-seconds)
	jump_cd=maxf(0.,jump_cd-seconds)
	immunity=maxf(0.,immunity-seconds)
	s.mana=minf(26.,s.mana+seconds*.65)

func locked()->bool: return flight.locked() if flight.active else step in [MIX,SHARE,BREAK,BLAST,WAKE]

func limit(p:Vector2)->Vector2:
	if flight.active: return flight.limit(p)
	if step>=WAKE and p.x>=958. and p.x<=968.: p.y=minf(p.y,70.57)
	if step<=GUARD:
		p.x=clampf(p.x,906.8,924.65 if step==HIDE else 910.)
		if step!=HIDE: p.y=clampf(p.y,89.45,96.55)
	if step>=LEAP and step<BREAK: p.x=maxf(p.x,907.4)
	if step>=BREAK and step<WAKE: p.x=maxf(p.x,920.5)
	if step<WAKE:
		p.y=maxf(p.y,82.52)
		var offset=p-Vector2(931,89)
		if offset.length()<2.48: p=Vector2(931,89)+offset.normalized()*2.48
	elif step<=MAP: p.x=minf(p.x,944.)
	if step>=DESK:
		p.x=maxf(p.x,987.4)
		if absf(p.x-997)<3. and p.y<65.22: p.y=65.22
	return p

func guarding()->bool: return g.p.distance_to(AMBUSH)<2.2 and g.d.distance_to(Vector2(920,93))<1.5
func busy()->bool: return flight.busy() if flight.active else step in [JUMP,CHARM,LURE,THROW,LEAP,MIX,BREAK,BLAST] or (step==GUARD and guarding())
func sling()->bool: return step==GUARD or (step in [BIKE,BRACE,RAISE] and not g.units.is_empty())
func blocked(i:int)->bool:
	if flight.active: return flight.blocked(i)
	if i==4: return r.taint>0 or step in [MIX,SHARE,BLAST,WAKE]
	if i==3: return step in [MIX,SHARE,BLAST,WAKE]
	if i==2: return true
	if i==1: return step not in [LURE,THROW]
	if i==0: return not sling()
	return false

func click(v:Vector2)->bool:
	if flight.active: return flight.click(v)
	if step in [THROW,LURE] and v.distance_to(goal())<3.4:
		g.cast(1)
		return true
	if step==GUARD and v.distance_to(target)<4.:
		g.cast(0)
		return true
	return false

func action(i:int)->bool:
	if flight.active: return flight.action(i)
	if blocked(i): return true
	if i==1:
		buffer=.17
		return true
	if i!=0: return false
	if step==GUARD and not guarding():
		g.popup(g.p,"COVER THE EXIT",g.RED)
		return true
	if tracer or g.slash_time>0.: return true
	if step!=GUARD:
		var aim=g.attack_target
		if aim!=null and aim.dying<=0 and g.p.distance_to(aim.pos)<=12. and F.clear_line(g.p,aim.pos,.12):
			r.target=aim
		else: r.target=g.nearest(g.p,12.)
		if not r.target: return true
	var dest=target if step==GUARD else r.target.pos
	g.hero.set_sling(true)
	g.face=g.p.direction_to(dest)
	g.swing=.39
	g.cd[0]=.45
	g.slash_time=.145
	g.fx.sound("slash",-12,1.5)
	return true

func strike()->bool:
	if step==GUARD:
		tracer=g.fx.geo(w,g.fx.ball,g.fx.mat(Color("4d3430")),g.hero.sling_tip())
		launch_at=tracer.position
		launched=0.
	elif r.target!=null:
		if r.target.dying<=0: r.launch(g.p,r.target.pos,"shot",r.target)
		r.target=null
	return true

func command(manual:bool):
	if step==JUMP and manual and jump_cd<=0. and s.mana>=20.:
		s.mana-=20.
		jump_cd=18000.
		g.fx.burst(F.world(g.d,.4),g.LILAC,18)
		g.d=LAND
		g.fx.sound("bolt")
		g.fx.wave(g.d,2.6,g.LILAC)
		for signum in [-1.,1.]:
			g.fx.wave(g.d+Vector2(signum*1.27,-.75),1.25,g.LILAC,.82,.26)
		g.popup(g.d,"2 CHARMED    /    40 RESISTED",g.LILAC,2.26)
		change(CHARM)
	elif step==RAISE and manual:
		if g.p.distance_to(FALL)>6.:
			g.popup(g.p,"MOVE CLOSER",g.GOLD)
		elif s.mana>=10:
			s.mana-=10.
			r.count+=1
			body.set_raised(true)
			g.fx.wave(FALL,1.65,g.LILAC)
			g.fx.sound("bolt")
			change(RIG)
		else: g.popup(g.p,"NEED 10 MP",g.LILAC)
	elif step in [BIKE,MIX,SHARE,BRACE] and s.mana>=(13. if wave==2 else 3.) and g.cat_timer<=0.:
		var unit=g.nearest(g.d,14.)
		if not unit: return
		s.mana-=3.
		cast_count+=1
		g.cat_timer=.96
		g.shoot(g.d,unit.pos,unit,false,false,3)
		g.fx.sound("bolt",-9,1.15)

func fallen(e):
	g.fx.burst(F.world(e.pos,.45),g.LILAC,6)

func companion(dt)->bool:
	if step in [RUN,BLAST]:
		var to=TABLE+Vector2(-1.15,.32)
		var speed=clampf(g.d.distance_to(to)/.4,0.,1.)
		g.turn(g.cat,to-g.d if speed>.25 else Vector2.UP,dt)
		g.d=g.d.move_toward(to,dt*6.3)
		g.cat.pose(g.time,speed,0.,0.,0.,0.)
		return true
	if step==HIDE or step>SPOILS: return false
	var old=g.d
	var to=g.p
	match step:
		CHARM: to=LAND
		LURE: to=LAND.lerp(Vector2(920,93),smoothstep(0.,.88,age/4.))
		THROW,GUARD: to=Vector2(920,93)
		LEAP:
			var u=clampf((age/1.04-.14)/.7,0.,1.)
			to=Vector2(920,93).lerp(Vector2(915,93),u)
		SPOILS: to=Vector2(915,93)
		_: return false
	g.d=to
	g.turn(g.cat,Vector2.LEFT if step in [LURE,THROW,GUARD,LEAP] else LAND-g.p,dt)
	g.cat.pose(g.time,minf(1.,old.distance_to(to)/maxf(dt*5.,.001)),0.,0.,0.,0.)
	return true

func pose():
	if flight.active:
		flight.pose()
		return
	if step==LEAP or (step==CHARM and age<.61):
		var p=age/1.04 if step==LEAP else .48+.52*age/.61
		var u=clampf((p-.14)/.7,0.,1.)
		var peak=2.64 if step==LEAP else 1.65
		g.cat.position=F.world(g.d,4.*peak*u*(1.-u))
		g.cat.donut_leap(p,peak)
	elif step==MIX:
		kit.mount(g.hero,age)
	elif step==WAKE: g.hero.pose(g.time,0.,0.,0.,0.,.95)
	if step==RUN: g.sign_ring.scale=Vector3.ONE*1.82
	else: g.sign_ring.scale=Vector3.ONE

func bias()->Vector2:
	if flight.active: return flight.bias()
	if step==CHARM: return LAND-g.p
	if step==LURE: return g.d-g.p+Vector2(-2,0)
	if step in [THROW,GUARD,LEAP]: return Vector2(914,93)-g.p
	if step==BREAK: return Vector2(927,87)-g.p
	if step==RUN: return Vector2(0,-2.65)
	if step==BLAST: return Vector2(0,-4.2)
	if immunity>0: return Vector2(sin(g.time*4.)*.052,cos(g.time*2.)*.07)
	return Vector2.ZERO

func throw_jug():
	var point=FIRE[blasts]
	tracer=w.prop("jug",g.p.x,g.p.y)
	tracer.set_lit(true)
	launch_at=F.world(g.p,1.13)
	launched=0.
	g.face=g.p.direction_to(point)
	g.swing=.39
	g.fx.sound("slash")
	r.spent+=1
	buffer=0.
	cursor.queue_free()
	cursor=null

func crowd_tick(dt):
	if step<=CHARM:
		w.shift(g.time)
		if step==HIDE and g.p.distance_to(AMBUSH)<1.4:
			# The preparations run down the first Taint before the ambush.
			skip_time(r.taint)
			g.queue_log("SMOKE SIGNAL","The first Taint expires as Carl sets up the ambush.")
			change(JUMP)
		return
	w.pursuit(g.time,clampf(age/4.,0.,1.) if step==LURE else 1.,blasts)
	if step==LURE and age>=4.: change(THROW)
	if step==THROW:
		if not tracer:
			if not cursor:
				cursor=g.fx.ring(FIRE[blasts],2.57,g.GOLD,.29,true)
				g.fx.sound("click")
			cursor.scale=Vector3.ONE*(1.+sin(g.time*8.)*.067)
			if buffer>0.: throw_jug()
			elif age>3.2:
				g.hurt(10.)
				age=1.5
		else:
			launched+=dt
			var u=minf(1.,launched/.61)
			var pt=FIRE[blasts]
			tracer.position=launch_at.lerp(F.world(pt,.16),u)+Vector3.UP*sin(u*PI)*2.65
			tracer.rotate_x(dt*6.)
			if u>=1.:
				tracer.queue_free()
				tracer=null
				g.blast(pt,3.1)
				var fire=preload("res://scripts/world.gd").new()
				w.add_child(fire)
				burns.append(fire)
				for n in 8: fire._torch(F.world(pt+Vector2.from_angle(n*2.4)*1.6),1.13,2. if n==0 else 0.)
				blasts+=1
				g.kills+=20
				age=0.
				w.pursuit(g.time,1.,blasts)
				if blasts==2:
					w.clear_crew()
					g.kills+=1
					g.notice("CAROLINE    /    DOWN","Donut stopped the spell. Max is overhead. Guard the west exit and fire.",g.LILAC)
					watch()
					change(GUARD)
	buffer=maxf(0.,buffer-dt)

func watch():
	target=Vector2(915,93)
	cursor=g.fx.ring(target,1.,g.RED,.19)
	sparks=g.fx.missile(target,false)
	danger=.82
	g.d=Vector2(920,93)

func chase(dt):
	target=Vector2(915+2.25*sin(age*1.84),93+1.75*sin(age*2.8))
	cursor.position=F.world(target,.08)
	sparks.position=F.world(target,3.72+.46*sin(age*2.2))
	if age>1.2: clear_fire()
	if not guarding():
		hits=0
		cursor.material_override.set_shader_parameter("tint",g.RED)
	danger-=dt
	if danger<=.52 and not warning:
		telegraph(g.p,1.65)
		missile=g.fx.missile(g.p,false)
	if missile:
		missile.position=sparks.position.lerp(F.world(mark,.55),clampf(1.-danger/.52,0.,1.))
		g.fx.burst(missile.position,g.LILAC,1,.17)
	if danger<=0:
		impact(48.,1.65)
		danger=2.6
		if g.dead>0: return
	if tracer:
		launched+=dt
		var t=minf(1.,launched/.31)
		tracer.position=launch_at.lerp(sparks.position,t)+Vector3.UP*.32*sin(PI*t)
		if t>=1.:
			tracer.queue_free()
			tracer=null
			if not guarding(): return
			hits+=1
			g.fx.burst(sparks.position,g.GOLD,10)
			g.fx.sound("hit")
			if hits==3:
				cancel_warning()
				cursor.queue_free()
				sparks.queue_free()
				clear_fire()
				g.hero.set_sling(false)
				change(LEAP)

func clear_fire():
	for fire in burns: fire.queue_free()
	burns.clear()

func telegraph(point:Vector2,radius:float):
	mark=point
	warning=g.fx.ring(mark,radius,g.RED,.32)
	g.fx.sound("bolt",-11,.65)

func cancel_warning():
	if warning: warning.queue_free()
	warning=null
	if missile: missile.queue_free()
	missile=null
	for ring in ripples: ring.queue_free()
	ripples.clear()

func impact(damage:float,radius:float):
	cancel_warning()
	g.fx.wave(mark,radius,g.RED,.27,.34)
	g.fx.burst(F.world(mark,.17),Color("ab5544"),16)
	if g.p.distance_to(mark)<radius and g.shield<=0.:
		g.hurt(damage)
		slams+=1
	else: misses+=1

func battle(data:Dictionary={}):
	danger=2.55
	wave=int(data.get("wave",1))
	if data.has("alive"):
		for unit in data.alive:
			r.spawn(Vector2(unit[0],unit[1]),1.7)
			g.units.back().hp=unit[2]
	else:
		for v in [Vector2(924,89),Vector2(928,97),Vector2(934,96)]:
			r.spawn(v,1.8+randf())
	body=g.make("slinger",FALL,.46)
	body.pose(0.,0.,0.,0.,0.,1.)

func spray():
	mist=true
	g.fx.sound("dash",-7,.57)
	for i in 16:
		var pos=g.p+Vector2.from_angle(i*2.4)*(1.+(i%5)*.51)
		g.fx.burst(F.world(pos,.54),Color("b4ed3d"),5,.81)
	if immunity>0:
		g.popup(g.p,"MEASLES BLOCKED",g.GREEN)
		g.fx.wave(g.p,3.64,g.GREEN)
	else:
		g.hurt(32.)
		g.popup(g.p,"VIGOROUS MEASLES",g.RED)

func siege(dt):
	if step==MIX:
		if age>=2.4:
			g.hero.rotation.y=0.
			change(SHARE)
		return
	if step==SHARE: return
	if step==BRACE and not mist and age>1.75: spray()
	danger-=dt
	if danger<1.16 and not warning:
		telegraph(g.p,2.18)
		# Approaching tremors mark the line from the breach to the impact.
		for n in 8:
			var pos=DOOR.lerp(mark,(n+1)*.106)
			var ring=g.fx.ring(pos,.55+n*.085,Color("ce4930"),.38,true)
			ring.hide()
			ripples.append(ring)
	for n in ripples.size():
		var progress=clampf((1.16-danger)*1.24-.11*n,0.,1.)
		ripples[n].visible=progress>0. and progress<.66
		ripples[n].scale=Vector3.ONE*(.32+progress)
	if danger<=0:
		impact(24.,2.18)
		if g.dead>0: return
		g.shake=.24
		g.fx.sound("boom",-11,.72)
		for enemy in g.units:
			if enemy.dying<=0. and enemy.pos.distance_to(mark)<2.18:
				g.damage(enemy,80.,g.RED,Vector2.ZERO)
				g.kills-=1
		danger=2.96
	if step in [RAISE,RIG]:
		body.pose(g.time,.04 if step==RIG else 0.,0.,0.,0.,1. if step==RAISE else 0.)
	if step!=RUN: return
	var distance=clampf(age/4.2,0.,1.)*3.
	var i=mini(2,floori(distance))
	courier=RUN_PATH[i].lerp(RUN_PATH[i+1],distance-i)
	body.position=F.world(courier)
	g.turn(body,RUN_PATH[i+1]-RUN_PATH[i],dt)
	body.pose(g.time,1.,0.,0.,0.,0.)
	bomb.position=F.world(courier+Vector2(0,.28),.32)
	if age>=4.2:
		cover=g.p.distance_to(TABLE)<=2.05
		g.blast(DOOR,8.)
		g.fx.wave(DOOR,23.,Color("ff9a40"),.93,.58)
		for point in [WALL,Vector2(931,89),TABLE]:
			g.fx.burst(F.world(point,.6),Color("ff973e"),32,1.82)
		g.fx.sound("boom",-4,.7)
		g.shake=.8
		body.queue_free()
		bomb.queue_free()
		for stone in r.stones: stone.obj.queue_free()
		r.stones.clear()
		r.target=null
		g.clear_units()
		cancel_warning()
		if not cover:
			g.shield=0.
			g.hurt(g.maximum*3)
			return
		g.hp=1.
		g.dash=0.
		g.kills+=1
		g.boxes+=1
		change(BLAST)

func aftermath():
	var area=preload("res://scripts/ruins.gd").new()
	g.add_child(area)
	area.setup()
	chest=g.fx.chest(Vector2(1001,71))
	water=pool.build(area)
	water.position=F.world(WATER)
	for n in 25:
		var pt=Vector2(931,86)+Vector2.from_angle(n*2.4)*(.6+n*.21)
		if n%3==0: area._torch(F.world(pt,.18),.75,0.)

func tick(dt):
	age+=dt
	jump_cd=maxf(0.,jump_cd-dt)
	immunity=maxf(0.,immunity-dt)
	r.taint=maxf(0.,r.taint-dt)
	r.blocked_for=maxf(0.,r.blocked_for-dt)
	s.mana=minf(26.,s.mana+dt*.65)
	if g.swing<=0: g.hero.set_sling(false)
	r.travel(dt)
	if g.dead>0.: return
	if flight.active:
		if flight.talking(): pool.animate(g.time)
		flight.tick(dt)
		return
	if step<=THROW: crowd_tick(dt)
	elif step==GUARD: chase(dt)
	elif step==LEAP and age>=1.04:
		g.kills+=1
		g.level=11
		g.xp=0
		g.maximum=220
		g.fx.sound("level")
		g.fx.wave(g.p,2.1,g.GOLD)
		g.notices.clear()
		g.notice("BOTH LEVEL 11","Max is down. Aiming rises to 4. Slingshot stays at 3.",g.GOLD)
		change(SPOILS)
	elif step==BREAK and age>=1.34: g.panel("breach")
	elif step>=BIKE and step<=RUN: siege(dt)
	elif step==BLAST and age>=1.42:
		bench.recover(1.2)
		aftermath()
		immunity=0.
		skip_time(r.taint)
		g.p=TABLE
		change(WAKE)
	elif step==BLAST:
		bench.recover(age)
		var pressure=DOOR.lerp(TABLE,minf(1.,age*1.45))
		g.fx.burst(F.world(pressure,.63),Color("ffb132"),6,1.64)
	elif step==EAST and g.p.x>=988.:
		change(DESK)
	elif step==VISIT:
		pool.animate(g.time)
