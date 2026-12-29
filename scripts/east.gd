extends RefCounted
# Chapters 20–22. The old workshop ride and the arena are independent of this trip.
const F=preload("res://scripts/floor.gd")
const Works=preload("res://scripts/east_works.gd")
enum { FIND, DOOR, RATS, BODY, LAUNCH, TURN, STOP, AMBUSH, RETURN,
	SIGN, GOATS, FUEL, WARNING, WATCH, CAMP, PLAN, END }
const START=Vector2(43,0)
const BIKE=Vector2(67,0)
const WC=Vector2(104,55.5)
const ARROW=Vector2(152,51)
const HERD=Vector2(155,55.6)
const TEE=Vector2(195,56)
const GATE=Vector2(195,96)
const TENTS=Vector2(191.8,94.6)
const SAVED=[FIND,RATS,TURN,STOP,RETURN,FUEL,WARNING,CAMP,END]
const TITLES=["Check the women’s restroom","Get out while they’re frozen","Clear the rats from the passage",
	"Check the fallen rat’s inventory","Deploy the Copper Chopper","Ride east to the bend",
	"Turn south for a restroom stop","Survive the spear ambush","Mount up and head east",
	"Read the fresh graffiti","Check the looted Chilly Goats","Refuel at the T-junction",
	"Read the warning on the ground","Watch the raised gate","Follow the voices to camp",
	"Make a plan with the staff","Meadow Lark  /  Plan agreed"]
var g
var step:=FIND
var works
var clue:=0
var rigged:=false
var tracked:=false
var corpse
var fallen:=Vector2.ZERO
var lockdown:=0.
var traveled:=0.
var brake:=false
var boost:=false
var scalds:=0
var counter_hits:=0
var wave:=0
var gap:=0.
var pulse:=0.
var scouted:=false
var topics:=0
var last_grate:=-1
var steam:=[]
const WATCH_TIME=2.65
var gate_camera:Camera3D

func begin(game):
	g=game
	g.clear_units()
	g.district.set_progress(3)
	g.stage=6
	g.safe=true
	g.paused=""
	g.started=true
	g.notices.clear()
	g.popups.clear()
	g.click_move=null
	g.mouse_down=false
	g.mod=""
	g.iron=0.
	g.volley=0.
	g.dash=0.
	g.shield=0.
	g.hero.set_pass(true)
	g.cat.set_pass(true)
	g.hero.set_pads(true)
	g.queue_log("CHAPTER 20    /    SAFE ROOM","The second recap is playing. Donut found someone in the restroom.")
	g.notice("PARTY CHAT    /    DONUT","CARL. THREE SKULLS. I THINK THAT’S THE MAN WHO KILLED REBECCA.",g.LILAC)
	g.checkpoint()

func save()->Dictionary:
	return {"step":step,"rigged":rigged,"tracked":tracked,"clue":clue,"meters":traveled,
		"iron":g.iron,"bottles":g.bottles,"scalds":scalds,"knees":counter_hits,"freeze":lockdown}

func restore(game,state:Dictionary):
	g=game
	g.district.set_progress(3)
	g.hero.set_pass(true)
	g.cat.set_pass(true)
	g.hero.set_pads(true)
	step=int(state.get("step",FIND))
	if not step in SAVED: step=FIND
	rigged=state.get("rigged",false)
	tracked=state.get("tracked",false)
	clue=int(state.get("clue",0))
	traveled=float(state.get("meters",0.))
	g.iron=float(state.get("iron",0.))
	g.bottles=int(state.get("bottles",3))
	scalds=int(state.get("scalds",0))
	counter_hits=int(state.get("knees",0))
	lockdown=float(state.get("freeze",0.))
	g.safe=step==FIND
	if step==FIND: g.p=F.GUIDE
	else: build()
	match step:
		RATS: start_rats()
		TURN: g.p=BIKE; mount()
		STOP: g.p=Vector2(108,50); mount()
		RETURN: g.p=Vector2(108,56)
		FUEL: g.p=Vector2(158,56); mount()
		WARNING: g.p=TEE; mount()
		CAMP,END:
			g.p=GATE if step==CAMP else TENTS
			scouted=true
			if step==END:
				topics=3
				g.paused="ending"
	var through={RATS:12,TURN:12,STOP:15,RETURN:15,FUEL:17,WARNING:19,CAMP:21,END:21}
	if through.has(step): g.discovered.append_array(range(12,through[step]+1))

func build():
	if works: return
	works=Works.new()
	g.add_child(works)
	works.setup()
	var mist_mesh:QuadMesh=g.bike.exhausts[0].mesh.duplicate()
	mist_mesh.material=mist_mesh.material.duplicate()
	mist_mesh.material.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	for pos in Works.LEAKS:
		var ring=g.fx.ring(pos,1.,Color("ff3214"),.16)
		var horizontal=pos.y>4. and pos.y<48.
		ring.scale=Vector3(2.52,1,.73) if horizontal else Vector3(.73,1,2.52)
		ring.position.y=.116
		# Share the soft steam material with the working boiler.
		var plume:CPUParticles3D=g.bike.exhausts[0].duplicate()
		plume.mesh=mist_mesh
		plume.emitting=false
		plume.local_coords=true
		plume.preprocess=.8
		plume.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
		plume.emission_box_extents=Vector3(2.23,.02,.08) if horizontal else Vector3(.08,.02,2.23)
		plume.amount=26
		plume.lifetime=.77
		plume.initial_velocity_min=1.22
		plume.initial_velocity_max=2.4
		plume.scale_amount_max=1.18
		plume.position=F.world(pos,.12)
		works.add_child(plume)
		steam.append(plume)
	gate_camera=Camera3D.new()
	works.add_child(gate_camera)
	gate_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	gate_camera.size=11.2
	gate_camera.position=Vector3(199,7.7,91.6)
	gate_camera.look_at(Vector3(195,1.7,106.6))

func goal()->Vector2:
	match step:
		FIND: return Vector2(-80.4,-2.15)
		DOOR: return Vector2(-73.46,0)
		RATS,AMBUSH:
			var best:Variant=null
			for e in g.units:
				if e.dying<=0 and (best==null or e.pos.distance_to(g.p)<best.pos.distance_to(g.p)): best=e
			return best.pos if best!=null else g.p
		BODY: return fallen
		LAUNCH: return BIKE
		TURN: return Vector2(108,0)
		STOP: return WC if g.p.y>48. else Vector2(108,53)
		RETURN: return Vector2(111,56)
		SIGN: return ARROW
		GOATS: return HERD
		FUEL: return TEE
		WARNING: return Vector2(195,72)
		WATCH: return GATE
		_: return TENTS

func prompt()->String:
	if pulse>0: return ""
	if g.p.distance_to(goal())>2.25: return ""
	match step:
		FIND:return "Check crawler information"
		DOOR:return "Leave the Safe Room"
		BODY:return "Inspect corpse inventory"
		LAUNCH:return "Load coal and start the chopper"
		STOP:
			if g.p.distance_to(WC)<=2.25: return "Park and check the restroom"
		RETURN:return "Ride east"
		SIGN:return "Read the paint"
		GOATS:return "Inspect kill records"
		FUEL:return "Feed the boiler one coal"
		WARNING:return "Stow chopper and read the warning"
		WATCH:return "Watch for movement"
		CAMP,PLAN:return "Speak to the night watch"
		END:return "Review the plan"
	return ""

func hint()->String:
	match step:
		FIND: return "No violence in the Safe Room"
		DOOR,RATS,BODY,LAUNCH: return "NAUGHTY    /    %d s left on the freeze"%ceili(lockdown) if lockdown>0 else "The freeze has expired. Keep moving."
		AMBUSH: return "Space    Roll into a spear carrier to spike it"
		RETURN: return "The next junction is east"
		SIGN: return "Fresh paint on the north wall"
		GOATS: return "A second set of tracks crosses the first"
		FUEL: return "The boiler is running low"
		WARNING: return "Stow the bike before the maze"
		WATCH: return "Look through the gate. Stay on this side."
		CAMP,PLAN,END: return "The stairs are inside the maze"
		_: return "Steer around the steaming grates"

func panel_action(page:String,which:int):
	if which<0 and page not in ["freeze","warning","watch","residents","protection"]:
		g.paused=""
		return
	match page:
		"evidence":
			if which==0: return
			clue=which
			g.panel("freeze")
			g.queue_log("9.8 XP","Frank’s cookie was split. Someone else in his party is alive.")
			g.queue_log("NAUGHTY","Frank Q and Maggie My fired first. Both are frozen. We leave them alive.")
		"freeze":
			g.paused=""
			step=DOOR
			lockdown=100.
			g.notices.clear()
			g.fx.wave(g.p,3.6,g.FX.ICE)
			g.fx.sound("bolt")
			g.notice("NAUGHTY    /    FIRST STRIKE","Two guns frozen. Go for the exit while the penalty holds.",g.FX.ICE,2.4)
		"trap":
			rigged=which==0
			g.paused=""
			step=LAUNCH
			g.notices.clear()
			if rigged:
				g.fx.sound("open")
				g.fx.ring(fallen,.85,g.RED,.12,true)
				g.popup(fallen,"UNSTABLE",g.RED)
				g.notice("EXPLOSIVES HANDLING    /    5","Smoke bomb and dynamite stored. Their fuses are still live.")
			else:
				g.notice("ALTERNATE ROUTE    /    NO TRAP","Leave the inventory empty. Get past the pack at the bend.")
				for i in 4: g.spawn("rat",Vector2(60+i*.9,-2.1+i*1.32))
		"paint":
			g.paused=""
			tracked=which==0
			step=GOATS if tracked else FUEL
			g.notices.clear()
			if tracked:
				dismount()
				g.notice("LEVEL 4    /    CHILLY GOATS","Check who killed them before following the arrow.")
			else: g.queue_log("ALTERNATE ROUTE","You passed up a chance to inspect the bodies.")
		"warning":
			g.paused=""
			step=WATCH
			g.queue_log("BOROUGH BOSS","Something guards the only stairs in this maze. Stay outside the gate.")
		"watch":
			g.paused=""
			step=CAMP
			g.remaining=minf(g.remaining,144000.)
			g.queue_log("CHAPTER 22    /    MEADOW LARK","Voices behind the tents. Four staff have stayed to protect the residents.")
			g.checkpoint()
		"camp":
			if which in [1,2]:
				topics|=which
				g.panel("residents" if which==1 else "protection")
			elif topics==3 and which==0:
				step=END
				g.panel("ending")
				g.queue_log("THE PLAN","Train, watch episode three, then come back for the residents.")
				g.checkpoint()
				g.fx.sound("level")
		"residents","protection": g.panel("camp")
		"ending":
			if which==1: g.get_tree().quit()
			elif which==0: g.training.begin(g)
			else: g.paused=""

func interact():
	match step:
		FIND: g.panel("evidence")
		DOOR:
			build()
			start_rats()
			g.tpos=g.p
			g.d=g.p+Vector2(-1,.45)
			g.cam.position=F.world(g.p,.52)+Vector3(8,16,13)
			g.notices.clear()
			g.notice("PARTY CHAT    /    DONUT","RATS AHEAD.   [ C ]   CALL FOR A VOLLEY.   [ 3 ]   IRON SKIN.",g.LILAC)
			g.checkpoint()
		BODY: g.panel("trap")
		LAUNCH:
			g.clear_units()
			g.coal=maxi(0,g.coal-1)
			g.remaining=minf(g.remaining,169200.)
			g.iron=0.
			step=TURN
			mount()
			g.queue_log("BORANT    /    DAILY UPDATE","Feral Rabies can be cured. Blender Fiends have been removed.")
			g.queue_log("BITCHMEAT!    /    NO REWARD","The Safe Room stopped a crawler attack. No crawler kills reported.")
			if rigged: g.queue_log("RAT INVENTORY","No message about Frank or Maggie. The trap’s outcome is unknown.")
			g.checkpoint()
		STOP:
			dismount()
			g.notices.clear()
			step=AMBUSH
			g.notice("SCAT THUGS    /    LEVEL 3","Needle spears! Dodge across their strike or roll into them knees first.",g.RED)
			wave=1
			ambush()
		RETURN:
			step=SIGN
			mount()
		SIGN:g.panel("paint")
		GOATS:
			g.queue_log("KILL RECORDS","At least fifteen different crawlers. A lot of people went this way.")
			step=FUEL
			mount()
			g.popup(g.p,"15+ CRAWLERS",g.GREEN,2.4)
			g.checkpoint()
		FUEL:
			g.coal=maxi(0,g.coal-1)
			g.fx.sound("open")
			g.popup(g.p,"−1 COAL",g.GOLD,2.5)
			step=WARNING
			g.checkpoint()
		WARNING:
			dismount()
			g.panel("warning")
		WATCH:
			if not scouted:
				scouted=true
				pulse=WATCH_TIME
				g.dash=0.
				gate_camera.make_current()
				g.fx.sound("boss",-3,.57)
			elif pulse<=0: g.panel("watch")
		CAMP,PLAN:
			step=PLAN
			g.panel("camp")
		END:g.panel("ending")

func start_rats():
	step=RATS
	g.safe=false
	g.p=START
	g.face=Vector2.RIGHT
	g.dash=0.
	for pos in [Vector2(49,-1.6),Vector2(50,.6),Vector2(51,2),Vector2(54,-.5)]:
		g.spawn("rat",pos)

func mount():
	g.riding=true
	g.face=Vector2.RIGHT if step!=STOP and step!=WARNING else Vector2.DOWN
	g.bike.show()
	g.bike.position=F.world(g.p)
	g.bike.rotation.y=atan2(g.face.x,g.face.y)
	g.drive=0.
	g.dash=0.
	g.stalled=0.
	g.engine_warning=0
	g.engine_time=2.8
	g.next_valve=1
	g.fx.sound("boss",-12,1.1)
	g.clear_projectiles()

func dismount():
	g.riding=false
	g.bike.hide()
	g.drive=0.
	brake=false
	boost=false
	g.d=g.p+Vector2(.4,.5)
	g.engine_warning=0
	g.stalled=0.

func ambush():
	var points=[Vector2(102,50),Vector2(110,49),Vector2(103,62)] if wave==1 else [
		Vector2(114,51),Vector2(114,61),Vector2(101,59),Vector2(106,49)]
	for point in points:
		var e=g.spawn("thug",point)
		e.alert=true
		e.chill=.5+g.units.size()*.21
	g.fx.sound("boss",-9,1.6)

func pilot()->int:
	return mini(5,1+int(traveled/15.))

func throttle():
	if pilot()<5:
		g.popup(g.p,"NEEDS PILOT 5",g.GOLD,2.5)
		return
	boost=not boost
	brake=false
	g.fx.sound("click")

func speed(dt:float,moving:bool)->float:
	if moving or g.engine_warning or g.stalled>0.: g.engine_tick(dt)
	var limit=4. if brake else (12.8 if boost and pilot()==5 else 8.35)
	g.drive=move_toward(g.drive,limit if moving and g.stalled<=0. else 0.,dt*18.)
	return g.drive

func sight()->float:
	return clampf(20.-g.drive*1.12,5.6,20.)

func limit(pos:Vector2)->Vector2:
	if step<=DOOR: pos.x=minf(pos.x,-73.38)
	elif step<=BODY: pos.x=minf(pos.x,56.7)
	elif step==LAUNCH: pos.x=minf(pos.x,69.35)
	elif step==TURN: pos.y=minf(pos.y,3.)
	elif step==STOP: pos.x=minf(pos.x,115.2)
	elif step in [AMBUSH,RETURN]:
		pos.x=clampf(pos.x,103.,115.25)
		pos.y=maxf(48.65,pos.y)
	elif step in [SIGN,GOATS]: pos.x=minf(159.45,pos.x)
	elif step==FUEL: pos.y=minf(pos.y,63.)
	elif step==WARNING: pos.y=minf(pos.y,75.)
	if pos.y>=93.: pos.x=clampf(pos.x,191.,199.)
	if pos.y>48. and pos.y<63. and pos.x<103.: pos.x=103.
	return pos

func tick(dt:float,distance:float):
	if step>=DOOR and step<=LAUNCH: lockdown=maxf(0.,lockdown-dt)
	if g.riding:
		var old=pilot()
		traveled+=distance
		if pilot()>old: g.popup(g.p,"PILOT  %d"%pilot(),g.GREEN,2.8)
		if old<5 and pilot()==5: g.queue_log("CHOPPER PILOT    /    5","The throttle now increases speed. The map narrows as you accelerate.")
		if step==TURN and g.p.x>=105.:
			step=STOP
			g.popup(g.p,"SOUTH",g.GOLD,2.75)
		if step==STOP and g.p.y>=48. and g.retry_data.get("east",{}).get("step")!=STOP:
			g.checkpoint()
	if step==RATS and g.units.is_empty():
		step=BODY
		corpse=g.make("rat",fallen,.52)
		corpse.pose(g.time,0.,0.,0.,0.,1.)
		g.notices.clear()
		g.notice("UNLOOTED    /    RAT","Carl can put things into a corpse’s inventory, too.")
	if step==AMBUSH:
		for e in g.units:
			if e.dying<=0 and g.dash>0 and e.pos.distance_to(g.p)<1.45:
				g.damage(e,e.hp,g.GOLD,Vector2.ZERO)
				g.popup(g.p,"SPIKED",g.GOLD,2.2)
				counter_hits+=1
		if cleared():
			gap+=dt
			if gap>.63:
				gap=0.
				if wave==1:
					wave=2
					ambush()
				else:
					step=RETURN
					g.notice("FOG OF WAR","The faster we ride, the less I can see on the map.",g.LILAC)
					g.checkpoint()
	if step==WATCH and pulse>0:
		pulse=maxf(0.,pulse-dt)
		var shock:=pow(sin(PI*pulse/WATCH_TIME),4.)
		gate_camera.h_offset=sin(pulse*39.)*.155*shock
		gate_camera.v_offset=sin(pulse*55.)*.083*shock
		gate_camera.size=10.6+.75*pulse
		if shock>.23: g.fx.burst(Vector3(195.+(pulse-1.3)*6.,1.2,106.),g.GOLD,4)
		if pulse==0:
			g.cam.make_current()
			g.panel("watch")
	if step>=TURN and step<=WARNING:
		leaks()

func cleared()->bool:
	for e in g.units:
		if e.dying<=0: return false
	return true

func leaks():
	var contact:=-1
	for i in Works.LEAKS.size():
		var at:Vector2=Works.LEAKS[i]
		var diff:Vector2=(g.p-at).abs()
		steam[i].emitting=diff.length_squared()<225.
		if diff.length_squared()>10.: continue
		var vertical=at.y>4. and at.y<48.
		if (diff.y if vertical else diff.x)<.72 and (diff.x if vertical else diff.y)<2.5:
			contact=i
			if i!=last_grate:
				g.hurt(18)
				g.drive*=.45
				g.fx.burst(F.world(g.p,.6),g.FX.ICE,15)
				g.popup(g.p,"STEAM",g.RED,2.72)
				scalds+=1
	last_grate=contact
