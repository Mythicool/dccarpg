extends Node3D
const F = preload("res://scripts/floor.gd")
const Actor = preload("res://scripts/actors.gd")
const World = preload("res://scripts/world.gd")
const Bike = preload("res://scripts/chopper.gd")
const FX = preload("res://scripts/fx.gd")
const HUD = preload("res://scripts/hud.gd")
const LILAC = Color("ed95ff")
const GREEN = Color("81f5ae")
const GOLD = Color("ffce79")
const RED = Color("ff6147")
const BIKE_SPOT = Vector2(15.1,0)
var SAVE = OS.get_executable_path().get_base_dir().path_join("first_floor_v11.json") if OS.has_feature("template") else ProjectSettings.globalize_path("res://build/first_floor_v11.json")
var east=preload("res://scripts/east.gd").new()
var training=preload("res://scripts/training.gd").new()
var borough=preload("res://scripts/borough.gd").new()
var second=preload("res://scripts/second.gd").new()
const STATS = {
	"slinger":[46.,2.0,1.32,12,.36,"Rev-Up Consultant",3],
	"grub":[25.,1.38,1.,0,.28,"Brindle Grub",2],
	"fat_grub":[86.,2.5,1.47,9,.45,"Cow-Tailed Brindle Grub",3],
	"dingo":[242.,4.6,1.62,27,.47,"Danger Dingo",5],
	"jelly":[53.,1.3,2.3,14,.54,"Mind Horror",4],
	"knight":[65.,1.55,1.,0,.43,"Tuskling Knight",4],
	"courtier":[76.,1.85,1.,0,.44,"Tuskling Courtesan",5],
	"pygmy":[46.,5.9,1.24,10,.36,"Troglodyte Pygmy",2],
	"basher":[114.,3.7,1.65,22,.53,"Troglodyte Basher",3],
	"virtuoso":[92.,3.35,1.38,15,.45,"Troglodyte Virtuoso",4],
	"slime":[68.,2.45,1.56,18,.55,"Green Slime",2],
	"rat":[48., 3.0, 1.17, 8, .46, "Rat", 2],
	"thug":[78., 4.3, 1.55, 19, .37, "Scat Thug", 3],
	"goblin":[84., 2.55, 1.65, 13, .5, "Goblin", 3],
	"sticker":[34., 5.75, .75, 26, .34, "Rot Sticker", 2],
	"brute":[200., 2.6, 2.1, 21, .65, "Borough Guard", 5],
	"boss":[2700., 3.3, 3.22, 42, 1.06, "The Pork Commissioner", 11]
}
const ABILITY_TIMES = [.42,3.4,5.5,1.55,4.,0.]
var hero
var cat
var raptor
var bike
var cam := Camera3D.new()
var fx := FX.new()
var hud
var gate
var cache
var light
var goal_light
var sign_ring
var cursor_ring
var time := 0.0
var remaining := 266400.0
var paused := ""
var started := false
var tpos := Vector2(0,3.9)
var p := Vector2(0,3.9)
var d := Vector2(1.28,3.62)
var m := Vector2.ZERO
var face := Vector2(.88,.48).normalized()
var dash_vec := Vector2.ZERO
var dash := 0.
var pace := 0.
var swing := 0.
var slash_time := 0.
var stagger := 0.
var shield := 0.
var punch := 0
var cart_scene
var task := 0
var cart_progress:=0.
var knockdown:=0.
var sleeve:=true
var coal:=0
var district=preload("res://scripts/district.gd").new()
var volley:=0.
var iron:=0.
var doses:=5
var cookie:=false
var appraised:=false
var drive:=0.
var engine_warning:=0
var engine_time:=0.
var next_valve:=1
var vented:=0
var stalled:=0.
var route_seen:=false
const COAL=Vector2(22.35,-2.48)
const RETREAT=Vector2(8.75,0)
const WorkshopGoals=[COAL,F.CACHE,CART_START,DOOR,RETREAT]
const CART_START=Vector2(17.5,-3.3)
const DOOR=Vector2(22.2,0)
var shake := 0.
var focus := 100.
var hp := 140.
var maximum := 140.
var bottles := 3
var xp := 0
var level := 7
var kills := 0
var boxes := 0
var opened := 0
var scrap := 0
var torches := 0
var dead := 0.
var cat_timer := .4
var raptor_timer := 0.
var step_time := 0.
var stage := 0
var fire_time := 0.
var next_flare := 0.
var riding := false
var arena := false
var safe := false
var cd := [0.,0.,0.,0.,0.,0.]
var units := []
var shots := []
var popups := []
var blasts := []
var notices := []
var boss = null
var enemy = null
var click_move = null
var attack_target = null
var mouse_down := false
var logbook := []
var last_zone := 0
var discovered := [0,1,2,3,5]
var auto_test := false
var muted := false
var camera_size := 13.4
var aim_override = null
var retry_data={}
var mod := ""

func _ready():
	var environment=World.new()
	add_child(environment)
	environment.setup()
	add_child(fx)
	add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=camera_size
	cam.far=100
	cam.current=true
	cam.position=F.world(p)+Vector3(8,16,13)
	cam.look_at(F.world(p))
	hero=make("carl_early",p,.7)
	cat=make("donut_early",d,.56)
	hero.rotation.y=atan2(face.x,face.y)
	cat.rotation.y=.55
	raptor=make("mongo",p,.51)
	raptor.hide()
	bike=Bike.new()
	add_child(bike)
	bike.setup()
	bike.position=F.world(BIKE_SPOT)
	bike.rotation.y=-PI*.5
	bike.hide()
	fx.shadow(bike,1.25)
	cache=fx.chest(F.CACHE)
	cart_scene=load("res://scripts/cart.gd").new()
	add_child(cart_scene)
	cart_scene.setup()
	gate=fx.portcullis()
	district.setup(self)
	sign_ring=fx.ring(F.CACHE,1.12,GOLD,.09,true)
	cursor_ring=fx.ring(p,.55,RED,.08)
	light=fx.point(F.world(p,2.6),Color("ffe0b1"),1.25,5.45)
	goal_light=fx.point(F.world(F.CACHE,1.5),GOLD,.64,4.6)
	fx.ring(F.GUIDE,1.2,GREEN,.07,true)
	fx.point(F.world(F.GUIDE,1.5),GREEN,1.8,4.0)
	cam.position=F.world(p,.52)+Vector3(8,16,13)
	var layer=CanvasLayer.new()
	add_child(layer)
	hud=HUD.new()
	hud.g=self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var loaded=false
	if not OS.get_cmdline_user_args().has("--fresh") and FileAccess.file_exists(SAVE):
		var value=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
		if valid_save(value):
			retry_data=value
			restore()
			loaded=true
			if OS.get_cmdline_user_args().has("--check-restore"):
				print("RESTORED stage=",stage," panel=",paused," level=",level)
	if not loaded:
		if OS.has_feature("template") and not OS.get_cmdline_user_args().has("--fresh"):
			fresh()
			panel("start")
		else: fresh()
	pose_all(0.)

func valid_save(value)->bool:
	if not value is Dictionary or not value.has_all(["level","xp","opened","boxes","kills","torches","scrap","mod","remaining","log"]): return false
	# Check both the integer checkpoint and JSON's floating-point representation.
	var saved_stage=value.get("stage",0)
	if typeof(saved_stage) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(saved_stage): return false
	if saved_stage<1 or saved_stage>9 or int(saved_stage)!=saved_stage: return false
	var sections={6:"east",7:"training",8:"borough",9:"second"}
	var section=sections.get(int(value.stage),"")
	if section=="second" and value.get(section) is Dictionary:
		var road=value.second.get("road",{})
		if not road is Dictionary or not road.get("raid",{}) is Dictionary: return false
		var raid=road.get("raid",{})
		if raid.has("flight"):
			if not second.road.raid.flight.valid_state(raid.flight): return false
			if raid.get("step")!=second.road.raid.VISIT or raid.get("armor")!=1: return false
	return (section=="" or value.get(section) is Dictionary) and value.log is Array

func make(kind:String,pos:Vector2,radius:float):
	var obj
	match kind:
		"sticker": obj=preload("res://scripts/sticker.gd").new()
		"slime": obj=preload("res://scripts/slime.gd").new()
		"rat","thug": obj=preload("res://scripts/sewer_rat.gd").new() if stage>=6 else Actor.new()
		"pygmy","basher","virtuoso": obj=load("res://scripts/trog.gd").new()
		"knight","courtier": obj=preload("res://scripts/nobles.gd").new()
		"grub","fat_grub","dingo": obj=preload("res://scripts/scavengers.gd").new()
		"jelly": obj=preload("res://scripts/jelly.gd").new()
		"slinger": obj=preload("res://scripts/slinger.gd").new()
		_: obj=Actor.new()
	add_child(obj)
	if kind=="slinger": obj.setup()
	elif kind=="fat_grub": obj.setup("grub",true)
	else: obj.setup(kind)
	obj.position=F.world(pos)
	fx.shadow(obj,radius)
	return obj

func fresh():
	hero.set_sleeve(true)
	spawn("slime",Vector2(-1.1,-.25))
	for a in [Vector2(15.6,-2.3),Vector2(17.4,1.8),Vector2(19.9,-2.2)]:
		spawn("goblin",a,true)
	queue_log("GOBLIN PASS","The tattoo on Carl’s arm turns hostile goblin dots white.")
	queue_log("LEVEL 7","Donut has 37 Charisma. Carl’s Damage Reflect punishes contact.")

func reflect_slime(e):
	if sleeve:
		sleeve=false
		hero.set_sleeve(false)
		boxes+=1
		notice("IT BURNS, DUNNIT?    /    DAMAGE REFLECT","Acid ate your right glove and sleeve. Get clear of the slimes.",GREEN,2.9)
		notice("PARTY CHAT    /    DONUT","CARL. I CAN TYPE.  [ C ]  CALL FOR MAGIC MISSILES.",LILAC,3.6)
		for at in [Vector2(-4,-4),Vector2(.5,-5.35),Vector2(4.8,-2.6),Vector2(5.3,3.6)]:
			spawn("slime",at)
	hurt(18)
	fx.wave(p,1.8,GREEN)
	damage(e,e.hp,GREEN,Vector2.ZERO)

func spawn(kind:String,pos:Vector2,friend:=false):
	var s=STATS[kind]
	var obj=make(kind,pos,s[4]*1.28)
	var e={"obj":obj,"pos":pos,"origin":pos,"type":kind,"hp":s[0],"maximum":s[0],"friend":friend,
		"wind":0.,"duration":0.,"chill":0. if kind=="sticker" else randf_range(.12,.68),"flash":0.,"dying":0.,"force":Vector2.ZERO,"pace":0.,
		"aim":Vector2.ZERO,"attack":0.,"alert":false,"stun":0.,"sick":0.,"dot":0.,"next":0,"warning":null,"fuse":0.,"climb":0.,"ceiling":false,"speed":5.75}
	obj.rotation.y=randf_range(-1.4,1.4)
	units.append(e)
	if kind=="boss": boss=e
	return e

func queue_log(a:String,b:String):
	logbook.push_front([a,b])
	if logbook.size()>18: logbook.pop_back()

func notice(a:String,b:String,c:=GOLD,seconds:=3.6):
	queue_log(a,b)
	notices.append([a,b,c,seconds,seconds])
	if notices.size()>3: notices.pop_front()

func popup(at:Vector2,msg:String,color:Color=Color.WHITE,h:=1.65):
	popups.append([F.world(at,h)+Vector3(randf_range(-.18,.18),0,0),msg,color,.88])

func checkpoint():
	retry_data={"level":level,"xp":xp,"stage":stage,"opened":opened,"boxes":boxes,"kills":kills,"torches":torches,"scrap":scrap,"mod":mod,"remaining":remaining,"log":logbook.duplicate(true)}
	retry_data.merge({"doses":doses,"coal":coal,"cookie":cookie,"appraised":appraised,"route_seen":route_seen})
	if stage==6: retry_data.east=east.save()
	if stage==7: retry_data.training=training.save()
	if stage==8: retry_data.borough=borough.save()
	if stage==9: retry_data.second=second.save()
	if auto_test or (OS.get_cmdline_user_args().has("--fresh") and not SAVE.contains("tools/temp/")): return
	var file=FileAccess.open(SAVE,FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(retry_data))

func restore():
	var state=retry_data
	level=int(state.level)
	xp=int(state.xp)
	stage=int(state.stage)
	opened=int(state.opened)
	boxes=int(state.boxes)
	kills=int(state.kills)
	torches=int(state.torches)
	scrap=int(state.scrap)
	mod=str(state.mod)
	remaining=float(state.remaining)
	logbook=state.log.duplicate(true)
	doses=int(state.get("doses",5))
	coal=int(state.get("coal",0))
	cookie=state.get("cookie",false)
	appraised=state.get("appraised",false)
	route_seen=state.get("route_seen",false)
	sleeve=false
	hero.set_sleeve(false)
	maximum=140+maxi(0,level-7)*15+(20 if stage>=4 else 0)
	hp=maximum
	match stage:
		1:
			p=BIKE_SPOT
			bike.show()
		2:
			p=district.START
			district.set_progress(0)
		3,4:
			p=F.GUIDE+Vector2(2.8,0)
			safe=true
			district.set_progress(3)
		5:
			p=Vector2(0,-22)
			district.set_progress(3)
		6: east.restore(self,state.get("east",{}))
		7: training.restore(self,state.get("training",{}))
		8: borough.restore(self,state.get("borough",{}))
		9: second.restore(self,state.get("second",{}))
	if not second.road.raid.active: d=p+Vector2(1.15,.18)
	tpos=p
	if stage>=2:
		cache.hide()
		cart_scene.cart.hide()
		cart_scene.open_door()
	discovered.append(4)
	if stage>=3: discovered.append_array([7,8,9,10,11])
	if stage==4:
		hero.set_pass(true)
		cat.set_pass(true)
		paused="chapter"
	if stage==5:
		open_arena()
		discovered.append(6)
		for leftover in units: leftover.obj.queue_free()
		units.clear()
		boss=null
		m=d+Vector2(1,0)
		portal()
	cam.position=F.world(p,.52)+Vector3(8,16,13)
	notice("CHECKPOINT","Party restored at the last checkpoint.",GREEN,2.35)

func restart(clean:bool):
	if auto_test: return
	if (clean or retry_data.is_empty()) and not OS.get_cmdline_user_args().has("--fresh"):
		if FileAccess.file_exists(SAVE): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	get_tree().reload_current_scene()

func goal() -> Vector2:
	match stage:
		9: return second.goal()
		8: return borough.goal()
		7: return training.goal()
		6: return east.goal()
		0:
			if sleeve:
				for e in units:
					if e.type=="slime": return e.pos
			return BIKE_SPOT
		1: return WorkshopGoals[task]
		2: return district.goal()
		3: return F.GUIDE
		4: return F.GUIDE if not raptor.visible else F.GATE if not arena else boss.pos
		_: return F.EXIT

func objective() -> String:
	if second.road.raid.active: return second.road.raid.task()
	match stage:
		9: return second.road.TASKS[second.road.step] if second.step==second.SCOUT else second.TASKS[second.step]
		8: return borough.TITLES[borough.step]
		7: return training.objective()
		6: return east.TITLES[east.step]
		0: return "Face the green slime" if sleeve else "Reach the goblin workshop"
		1: return ["Stow the chopper and collect coal","Search the engineers’ cache","Load the four barrels","Push the cart to the east door","Retreat down the passage"][task]
		2: return "Escape the workshop" if district.section<0 else district.objective()
		3: return "Open your boxes" if cookie else "Try the Experience Cookies"
		4: return "Review your chapter rewards" if not raptor.visible else "Defeat the Borough Boss" if arena else "Enter the Borough Boss chamber"
		_: return "Descend to the Second Floor"

func prompt() -> String:
	if dead>0 or knockdown>0: return ""
	if stage==9: return second.prompt()
	if stage==8: return borough.prompt()
	if stage==7: return training.prompt()
	if stage==6: return east.prompt()
	if p.distance_to(F.GUIDE)<2.6 and stage>=3:
		if stage==4 and not raptor.visible: return "Continue to Chapter 20 or review rewards"
		if stage==3: return "Open the party’s boxes" if cookie else "Eat Experience Cookies"
		return "Rest  /  Open loot boxes"
	if stage==0 and not sleeve and p.distance_to(BIKE_SPOT)<2.2: return "Trade for the Copper Chopper"
	if stage==1 and p.distance_to(goal())<1.4:
		return ["Stow chopper and take coal","Loot the workshop","Rig the cart  /  Hide the triggers","Signal Donut to open the door","Trigger the magical detonator"][task]
	if stage==5 and p.distance_to(F.EXIT)<2.8: return "Take the stairwell"
	return ""

func interaction():
	if paused!="" or dead>0: return
	var farewell=second.road.raid.flight.escape.next
	if farewell.active and farewell.locked(): return
	if prompt()=="":
		notice("OUT OF REACH","Move closer to the gold marker.",GOLD,1.45)
		return
	fx.sound("open")
	mouse_down=false
	click_move=null
	attack_target=null
	if stage==9:
		second.interact()
		return
	if stage==8:
		borough.interact()
		return
	if stage==7:
		training.interact()
		return
	if stage==6:
		east.interact()
		return
	if p.distance_to(F.GUIDE)<2.6:
		hp=maximum
		focus=100.
		bottles=3
		if stage==4 and not raptor.visible:
			paused="chapter"
			return
		if stage==3 and not cookie:
			cookie=true
			xp+=10
			fx.sound("level")
			popup(p,"+10 XP",GOLD)
			notice("ONE EACH    /    +10 XP","Donut gets 9.8 and shares 0.2. Your cookie splits the other way.")
			checkpoint()
			return
		if stage==3:
			stage=4
			notices.clear()
			opened+=boxes
			boxes=0
			maximum+=20
			hp=maximum
			mod="Impact"
			hero.set_pass(true)
			cat.set_pass(true)
			queue_log("BRONZE ASSHOLE’S BOX","Desperado Pass tattoos. Carl’s is on his neck, Donut’s is on her back.")
			queue_log("GOLD ASSHOLE’S BOX","Five vials of Weeping Wound weapon oil for each of you.")
			queue_log("SKILLS","IED 3. The Demolitions Workshop requires a Sapper’s Table.")
			queue_log("SILVER BEGUILER BOX","Donut’s Minion Army tome needs 50 mana. Her crupper adds 2 Dexterity.")
			queue_log("GOLD LOOTER BOX","Determine Value 1. Carl’s second Constitution ring brings him to 12 CON.")
			paused="chapter"
		else:
			opened+=boxes
			scrap+=boxes*2
			boxes=0
			paused="loot"
		checkpoint()
	elif stage==0:
		panel("trade")
	elif stage==1:
		match task:
			0:
				coal=2997
				bike.hide()
				notice("3  ×  999 COAL","Donut blames the llamas. The goblins leave their workshop to fight.")
				clear_units()
			1:
				cache.hide()
				scrap+=5
				notice("WORKSHOP LOOT","Metal scraps, Hobgoblin Pus and three magical triggers.",GOLD,2.5)
			2:
				cart_scene.set_loaded()
				dash=0
				notice("BARREL CART","One test, one decoy. Walk the loaded cart to the chamber.",GOLD,2.2)
			3:
				cart_scene.open_door()
				cart_progress=1.35
				fx.sound("boss",-15,.72)
				notices.clear()
				notice("PARTY CHAT    /    DONUT","HE WAS READING A BOOK. CARL, I SAW BABIES IN THERE.",LILAC,3.)
			4:
				aftermath()
				return
		task+=1
	elif stage==5: paused="won"

func clear_units():
	for e in units:
		if is_instance_valid(e.warning): e.warning.queue_free()
		e.obj.queue_free()
	units.clear()
	attack_target=null
	enemy=null
	clear_projectiles()

func clear_projectiles():
	for b in blasts: b.obj.queue_free()
	blasts.clear()
	for s in shots:
		s.obj.queue_free()
		if is_instance_valid(s.ring): s.ring.queue_free()
	shots.clear()

func trade():
	stage=1
	clear_projectiles()
	bike.show()
	for e in units:
		if not e.friend:
			if is_instance_valid(e.warning): e.warning.queue_free()
			e.obj.queue_free()
	units=units.filter(func(e): return e.friend)
	attack_target=null
	enemy=null
	paused=""
	fx.sound("level")
	notices.clear()
	notice("GOBLIN COPPER CHOPPER","Rory gives you the bag of explosives. Take fuel from the coal bin.")
	checkpoint()

func aftermath():
	stage=2
	level=8
	xp=0
	maximum+=15
	hp=minf(maximum,hp+15)
	boxes+=2
	fire_time=0
	blast(Vector2(23,0),4.5)
	fx.sound("boom",-4,.73)
	fx.wave(p,5.1,GOLD,.64)
	shake=.47
	knockdown=.54
	notices.clear()
	queue_log("PARTY CHAT    /    DONUT","THE BOILER WENT. THERE’S TOO MUCH FIRE TO GO BACK FOR THE MAP.")
	notice("NEIGHBORHOOD BOSS    /    BOTH LEVEL 8","The blast took down the chieftain. White dots are coming back.",GOLD,2.6)

func begin_hunt():
	if riding: toggle_bike()
	remaining=minf(remaining,237600.)
	for b in blasts: b.obj.queue_free()
	blasts.clear()
	district.set_progress(0)
	boxes+=2
	notices.clear()
	queue_log("YOU MONSTER!    /    BRONZE ASSHOLE’S BOX","The chieftain’s chamber was also a nursery.")
	queue_log("WAR CRIMINAL    /    GOLD ASSHOLE’S BOX","More than twenty noncombatants died in the blast.")
	notice("CHAPTER 19    /    ROT STICKERS","Listen for chittering. Press 3 for Iron Skin and C to call Donut.",RED,3.5)
	checkpoint()

func start_bonus():
	paused=""
	safe=false
	iron=0.
	p=Vector2(0,-4.8)
	d=p+Vector2(1.15,.18)
	tpos=p
	cam.position=F.world(p,.52)+Vector3(8,16,13)
	notices.clear()
	notice("BONUS    /    ORIGINAL ENCOUNTER","Mongo joins you for the arena. Your later gear is equipped.",GOLD,3.)
	open_arena()

# Optional jump for a new v3 run. Start with one cookie, one set of rewards
# and a representative supply loadout. No imported kills or fabricated combat XP.
func previous()->String:
	var stairs=SAVE.get_base_dir().path_join("first_floor_v10.json")
	if FileAccess.file_exists(stairs): return stairs
	var diner=SAVE.get_base_dir().path_join("first_floor_v9.json")
	if FileAccess.file_exists(diner): return diner
	var guild=SAVE.get_base_dir().path_join("first_floor_v8.json")
	if FileAccess.file_exists(guild): return guild
	var market=SAVE.get_base_dir().path_join("first_floor_v7.json")
	if FileAccess.file_exists(market): return market
	var latest=SAVE.get_base_dir().path_join("first_floor_v6.json")
	if FileAccess.file_exists(latest): return latest
	var last=SAVE.get_base_dir().path_join("first_floor_v5.json")
	return last if FileAccess.file_exists(last) else SAVE.get_base_dir().path_join("first_floor_v4.json")

func resume_previous(path:=previous()):
	if not FileAccess.file_exists(path): return
	var data=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not valid_save(data):
		paused=""
		notice("CHECKPOINT UNAVAILABLE","The older file could not be read. It was left unchanged.",RED)
		return
	paused=""
	clear_units()
	retry_data=data
	restore()
	checkpoint()

func chapter_select(chapter:=20):
	# Import only a completed camp, and never change the older release's file.
	if chapter==23 and not OS.get_cmdline_user_args().has("--fresh") and not auto_test:
		var old_save=SAVE.get_base_dir().path_join("first_floor_v3.json")
		if FileAccess.file_exists(old_save):
			var state=JSON.parse_string(FileAccess.get_file_as_string(old_save))
			if valid_save(state) and state.get("stage")==6 and state.east.get("step")==east.END:
				clear_units()
				retry_data=state
				restore()
				training.begin(self)
				return
	clear_units()
	cache.hide()
	cart_scene.cart.hide()
	cart_scene.open_door()
	sleeve=false
	hero.set_sleeve(false)
	level=8
	maximum=175
	hp=maximum
	remaining=237600.
	cookie=true
	xp=10
	opened=5
	boxes=0
	doses=3
	coal=2997
	scrap=5
	logbook.clear()
	queue_log("CHAPTER SELECT    /    20","After the workshop. Donut wears Fae scales. Both have the Desperado Pass.")
	queue_log("EXPERIENCE COOKIES","Each cookie gave the eater 9.8 XP. The other party member received 0.2.")
	p=F.GUIDE
	d=p+Vector2(1,0)
	tpos=p
	cam.position=F.world(p,.52)+Vector3(8,16,13)
	if chapter in [30,32,33,36,40,41]:
		coal-=2
		level=10
		hp=205.
		maximum=205.
		opened=8
		scrap+=6
		xp=0
		boxes=1
		logbook.clear()
		queue_log("CHAPTER SELECT    /    30","After Hours is over. Find a Safe Room for Meadow Lark.")
		if chapter>=32:
			opened=12
			boxes=0
			remaining=518400.
			logbook.clear()
			queue_log("CHAPTER SELECT    /    32","The shelter is safe. Carl has Pugilism 10. Donut learned Second Chance.")
			second.common(self,true)
			second.pelt=2
			if chapter==41:
				level=11
				maximum=220.
				hp=maximum
				opened=15
				bottles=1
				remaining=410175.
				second.mana=14.
				logbook.clear()
				queue_log("CHAPTER SELECT    /    41","Brandon has the signal. Two achievements pending, both tickets unscratched.")
				second.road.begin(self,second,{"step":second.road.END,"count":5,"hits":3,"spent":3,
					"raid":{"step":second.road.raid.VISIT,"full":53,"material":1,"gold":50,"armor":1,"jump":17988.,
					"flight":{"step":second.road.raid.flight.END,"x":1198.95,"z":95.,"cleared":5,"cooldown":100297.,
					"shell":0.,"anchor":[1057.,95.7],"inventory":{"empties":80,"tickets":2,"reserve":0,"weights":0,"fog":0},
					"escape":{"state":second.road.raid.flight.escape.END,"hits":0,"gap":21.,"heat":.91,"achievements":2}}}})
				checkpoint()
			elif chapter==40:
				level=11
				maximum=220.
				hp=maximum
				opened=15
				boxes=0
				bottles=1
				remaining=417588.
				second.mana=26.
				logbook.clear()
				queue_log("CHAPTER SELECT    /    40","The survivors are in Big Shot Chicken. Both scratch tickets are unplayed.")
				second.road.begin(self,second,{"step":second.road.END,"count":5,"hits":3,"spent":3,
					"raid":{"step":second.road.raid.VISIT,"full":54,"material":1,"gold":50,"armor":1,
					"flight":{"step":second.road.raid.flight.END,"x":1081.,"z":97.,"cleared":5,"cooldown":107710.,
					"shell":0.,"anchor":[1057.,95.7],"inventory":{"empties":80,"tickets":2,"reserve":0,"weights":1,"fog":0}}}})
				checkpoint()
			elif chapter==36:
				level=11
				maximum=220
				hp=maximum
				opened=13
				bottles=2
				remaining=514128.
				second.mana=26.
				logbook.clear()
				queue_log("CHAPTER SELECT    /    36","At the guild. Explosives 7. BigBoi Boxers equipped. Protective Shell ready.")
				second.road.begin(self,second,{"step":second.road.END,"count":5,"hits":3,"spent":3,
					"raid":{"step":second.road.raid.VISIT,"jump":17661.,"full":58,"material":1,"gold":50,"armor":1}})
				checkpoint()
			elif chapter==33:
				logbook.clear()
				queue_log("CHAPTER SELECT    /    33","The crew is at the tub. The sling is ready. Two Jug O’ Booms remain.")
				second.road.begin(self,second,{"step":second.road.END,"count":3,"hits":3,"spent":1,"taint":206.})
				checkpoint()
			else: second.road.begin(self,second)
		else: second.begin(self)
	elif chapter==26:
		coal-=2
		level=9
		hp=190.
		maximum=190.
		opened=8
		scrap+=6
		xp=0
		logbook.clear()
		queue_log("CHAPTER SELECT    /    26","The crew has the gym equipment. Carl has Grull’s bracer. Donut knows Puddle Jumper.")
		borough.begin(self)
	elif chapter==23:
		coal-=2
		remaining=144000.
		logbook.clear()
		queue_log("CHAPTER SELECT    /    23","The crew will meet us back at Meadow Lark after episode three.")
		training.begin(self)
	else: east.begin(self)

func open_arena():
	hero.queue_free()
	cat.queue_free()
	hero=make("hero",p,.7)
	cat=make("donut",d,.56)
	clear_units()
	gate.hide()
	raptor.show()
	m=p+Vector2(-.4,1.2)
	spawn("boss",Vector2(0,-22))
	for a in [Vector2(3,-9),Vector2(-2,-10.6),Vector2(2.1,-11.5),Vector2(-3,-9)]:
		spawn("rat",a)
	for a in [Vector2(-4,-21),Vector2(4,-22)]:
		spawn("brute",a)
	sign_ring.hide()
	bike.hide()

func portal():
	fx.point(F.world(F.EXIT,1.4),GOLD,7.,6.)
	fx.ring(F.EXIT,1.45,GOLD,.18,true)
	sign_ring.show()

func input_direction() -> Vector2:
	var h=float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	var v=float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))-float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
	return (F.RIGHT*h+F.UP*v).normalized()

func ground() -> Vector2:
	if aim_override!=null: return aim_override
	var mouse=get_viewport().get_mouse_position()
	var o=cam.project_ray_origin(mouse)
	var ray=cam.project_ray_normal(mouse)
	var hit=o-ray*o.y/ray.y
	return Vector2(hit.x,hit.z)

func hovered():
	var point=get_viewport().get_mouse_position()
	var best=null
	var dist=73.
	for e in units:
		if e.friend or e.dying>0: continue
		var a=screen(e.pos,.22+e.climb)
		var b=screen(e.pos,e.climb+{"boss":3.65,"brute":1.85,"rat":.75,"slime":.82,"sticker":.46}.get(e.type,1.45))
		var z=Geometry2D.get_closest_point_to_segment(point,a,b).distance_to(point)/maxf(.68,STATS[e.type][4]*1.35)
		if z<dist:
			dist=z
			best=e
	return best

func screen(pos:Vector2,height:=0.) -> Vector2:
	return cam.unproject_position(F.world(pos,height))

func _input(ev:InputEvent):
	if not hud or auto_test: return
	var flight=second.road.raid.flight
	if flight.talking():
		if ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.keycode in [KEY_ENTER,KEY_SPACE,KEY_E,KEY_ESCAPE]: flight.advance(ev.keycode==KEY_ESCAPE)
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT: flight.advance()
		return
	if stage==8 and borough.on_air:
		if ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.keycode==KEY_ESCAPE: borough.cut()
			if ev.keycode in [KEY_ENTER,KEY_E,KEY_SPACE]: borough.airtime=(borough.segment+1)*3.35
		if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
			borough.airtime=(borough.segment+1)*3.35
		return
	if stage==6 and east.pulse>0:
		if ev is InputEventKey and ev.pressed and ev.keycode in [KEY_ESCAPE,KEY_E]: east.pulse=.001
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.keycode:
			KEY_F11:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
				return
			KEY_M:
				muted=not muted
				AudioServer.set_bus_mute(0,muted)
				return
		if paused!="":
			if ev.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_E]: menu_action(0)
			elif ev.keycode==KEY_B and paused=="chapter": menu_action(6)
			elif ev.keycode==KEY_N and paused in ["pause","start"] and stage==0: menu_action(4)
			elif ev.keycode==KEY_T and paused in ["pause","start"] and stage==0: menu_action(5)
			elif ev.keycode==KEY_G and paused in ["pause","start"] and stage==0: menu_action(7)
			elif ev.keycode==KEY_L and paused in ["pause","start"] and stage==0: menu_action(9)
			elif ev.keycode==KEY_U and paused in ["pause","start"] and stage==0: menu_action(10)
			elif ev.keycode==KEY_P and paused in ["pause","start"] and stage==0: menu_action(11)
			elif ev.keycode==KEY_K and paused in ["pause","start"] and stage==0: menu_action(13)
			elif ev.keycode==KEY_H and paused in ["pause","start"] and stage==0: menu_action(14)
			elif ev.keycode==KEY_J and paused in ["pause","start"] and stage==0: menu_action(12)
			elif ev.keycode==KEY_R and paused=="start" and FileAccess.file_exists(previous()): menu_action(8)
			elif ev.keycode in [KEY_1,KEY_2] and paused=="show": menu_action(ev.keycode-KEY_1+1)
			elif ev.keycode in [KEY_1,KEY_2,KEY_3] and paused=="lesson": menu_action(ev.keycode-KEY_1+1)
			elif ev.keycode in [KEY_1,KEY_2,KEY_3] and paused in ["evidence","camp"]: menu_action(ev.keycode-KEY_1+1)
			elif ev.keycode==KEY_V and paused in ["trap","paint"]: menu_action(1)
			elif ev.keycode==KEY_C and paused in ["bag","log"]: menu_action(1 if paused=="bag" else 0)
			elif ev.keycode==KEY_V and paused=="bag" and stage>=4: menu_action(2)
			elif ev.keycode==KEY_LEFT and paused=="log": menu_action(2)
			elif ev.keycode==KEY_RIGHT and paused=="log": menu_action(3)
			elif ev.keycode in [KEY_ESCAPE,KEY_I,KEY_TAB,KEY_F1]: menu_action(-1)
			elif ev.keycode in [KEY_1,KEY_2,KEY_3] and paused in ["loot","chapter"]: choose(ev.keycode-KEY_1)
			return
		if dead>0: return
		if ev.keycode in [KEY_E,KEY_F,KEY_SPACE,KEY_1,KEY_2,KEY_R,KEY_V,KEY_C,KEY_3,KEY_4,KEY_Q]: started=true
		match ev.keycode:
			KEY_ESCAPE: panel("pause")
			KEY_TAB,KEY_I: panel("bag")
			KEY_F1: panel("help")
			KEY_E: interaction()
			KEY_C: command_donut()
			KEY_3:
				if stage==7: training.special()
				else: drink_iron()
			KEY_V:
				if riding and stage==6: east.throttle()
				else: toggle_bike()
			KEY_Q,KEY_4: cast(4)
			KEY_1: cast(1)
			KEY_2,KEY_R: cast(2)
			KEY_SPACE: cast(3)
			KEY_F: cast(0)
	elif ev is InputEventMouseButton:
		if ev.button_index==MOUSE_BUTTON_LEFT and not ev.pressed:
			mouse_down=false
		if not ev.pressed: return
		if ev.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			camera_size=clampf(camera_size+(-.85 if ev.button_index==MOUSE_BUTTON_WHEEL_UP else .85),8.,19.)
			return
		if dead>0 and paused=="": return
		if ev.button_index==MOUSE_BUTTON_LEFT:
			if hud.click(ev.position): return
			if paused!="" or dead>0: return
			started=true
			mouse_down=true
			attack_target=hovered()
			if attack_target!=null:
				click_move=null
				if p.distance_to(attack_target.pos)<2.55: cast(0)
			elif second.road.raid.active and second.road.raid.click(ground()):
				mouse_down=false
			elif stage==9 and second.step==second.SCOUT and second.road.step==second.road.PRACTICE and ground().distance_to(goal())<2.:
				mouse_down=false
				cast(0)
			elif Input.is_key_pressed(KEY_SHIFT): cast(0)
			elif prompt()!="" and ground().distance_to(goal())<2.65: interaction()
			else:
				click_move=ground()
				if F.region(click_move)>=0: fx.wave(click_move,.42,GOLD,.35,.03)
		elif ev.button_index==MOUSE_BUTTON_RIGHT and paused=="" and dead<=0:
			started=true
			cast(1)

var log_page:=0

func panel(name:String):
	if name=="bag" and second.road.raid.flight.active: appraised=false
	if stage==7 and name=="bag" and training.blocked(5): return
	if stage==8 and name=="bag" and borough.blocked(5): return
	if name=="log": log_page=0
	paused=name
	mouse_down=false
	click_move=null
	attack_target=null
	fx.sound("click")

func choose(i:int):
	if i<0 or i>2: return
	mod=["Impact","Shrapnel","Royal"][i]
	fx.sound("click")
	if stage>=3: checkpoint()

func menu_action(which:int):
	fx.sound("click")
	var flight=second.road.raid.flight
	if flight.active and paused in flight.Story.PAGES:
		flight.panel_action(paused,which)
		return
	if which in [12,13,14] and paused in ["start","pause"] and stage==0:
		chapter_select([36,40,41][which-12])
		return
	if second.road.raid.active and paused in second.road.raid.PAGES:
		second.road.raid.panel_action(paused,which)
		return
	match paused:
		"start":
			if which in [0,5]: chapter_select(23)
			elif which==4: chapter_select(20)
			elif which==7: chapter_select(26)
			elif which==8: resume_previous()
			elif which==9: chapter_select(30)
			elif which==10: chapter_select(32)
			elif which==11: chapter_select(33)
			else: paused=""
		"trade":
			if which==0: trade()
			else: paused=""
		"won":
			if which==0: restart(true)
			else: paused=""
		"lost":
			restart(which==1)
		"pause":
			if which==1: panel("help")
			elif which==2: restart(true)
			elif which==3: get_tree().quit()
			elif which==4 and stage==0: chapter_select()
			elif which==5 and stage==0: chapter_select(23)
			elif which==7 and stage==0: chapter_select(26)
			elif which==9 and stage==0: chapter_select(30)
			elif which==10 and stage==0: chapter_select(32)
			elif which==11 and stage==0: chapter_select(33)
			else: paused=""
		"bag":
			if which==1: panel("log")
			elif which==2 and stage>=4:
				appraised=not appraised
				if (safe and stage<6) or stage==5: checkpoint()
			else: paused=""
		"log":
			if which==2: log_page=maxi(0,log_page-1)
			elif which==3: log_page=mini(maxi(0,ceili(logbook.size()/5.)-1),log_page+1)
			else: panel("bag")
		"chapter","loot":
			if which in [1,2,3]: choose(which-1)
			elif paused=="chapter":
				if which==4: get_tree().quit()
				elif which==0: east.begin(self)
				elif which==6: start_bonus()
				else:
					paused=""
					notice("CHAPTER 19 COMPLETE","I   Inspect new equipment.  E   Story or original arena.",GREEN)
			else: paused=""
		"evidence","freeze","trap","paint","warning","watch","camp","residents","protection","ending":
			east.panel_action(paused,which)
		"glass","rescue","lesson","boxes","ready":
			training.panel_action(paused,which)
		"episode","bump","winner","guide","staff","invite","show","offair","return":
			borough.panel_action(paused,which)
		"trace","reject","loot2","mail","collapse","recap","patrons","forward":
			second.panel_action(paused,which)
		"consultants","leaflet","taint","salvage","guards": second.road.panel_action(paused,which)
		_: paused=""

func nearest(src:Vector2,reach:float):
	var result=null
	for e in units:
		if e.dying>0 or e.friend: continue
		if e.origin.y<=-14. and not arena and stage<5: continue
		if e.origin.y>-14. and arena: continue
		var distance=src.distance_to(e.pos)
		if distance<reach and F.clear_line(src,e.pos,.12):
			reach=distance
			result=e
	return result

func drink_iron():
	if paused!="" or (stage!=2 and not (stage==6 and not safe and not riding)) or doses<2 or iron>0 or dead>0: return
	doses-=2
	iron=300.
	fx.sound("gulp")
	fx.wave(p,1.45,FX.ICE)
	popup(p,"IRON SKIN",FX.ICE,2.5)
	queue_log("IRON SKIN","Both crawlers drink a potion. Physical armor doubled for five minutes.")

func command_donut():
	if second.road.raid.flight.active and paused=="" and dead<=0:
		second.road.raid.flight.signal_party()
		return
	if paused!="" or dead>0 or riding or safe or volley>0 or sleeve: return
	if stage==9:
		second.shoot(true)
		return
	if stage==8 and borough.step!=borough.SPLIT:
		borough.volley()
		return
	if stage==7:
		training.missile(true)
		return
	var targets=[]
	for e in units:
		if e.friend or e.dying>0 or d.distance_to(e.pos)>9 or not F.clear_line(d,e.pos,.1): continue
		if e.origin.y<=-14 and not arena: continue
		targets.append(e)
	if targets.is_empty():
		popup(d,"NO TARGET",LILAC)
		return
	targets.sort_custom(func(a,b): return (a.pos.distance_to(p)-a.fuse*4.-a.climb)<(b.pos.distance_to(p)-b.fuse*4.-b.climb))
	volley=6.5
	cat_timer=1.25
	for i in mini(targets.size(),3):
		shoot(d,targets[i].pos,targets[i],false,true)
	fx.sound("bolt",-7,1.3)
	fx.wave(d,1.13,LILAC)
	popup(d,"VOLLEY",LILAC)

func toggle_bike():
	if paused!="" or dead>0 or stage!=2 or district.section>=0 or knockdown>0: return
	riding=not riding
	drive=0.
	stalled=0.
	engine_time=.62
	engine_warning=0
	dash=0.
	attack_target=null
	bike.visible=riding
	if riding:
		route_seen=true
		face=Vector2.LEFT
		bike.rotation.y=-PI*.5
		bike.position=F.world(p)
		fx.sound("boss",-11,1.15)
		notices.clear()
		queue_log("CHOPPER    /    OPTIONAL REMIX","Low rattle means pressure. High whistle means heat. Vent with 1 or 2.")
	else:
		d=p

func vent(which:int):
	if not riding or engine_warning==0: return
	if which!=engine_warning:
		engine_time=maxf(.1,engine_time-.38)
		fx.sound("hit",-9,.52)
		popup(p,"WRONG VALVE",RED,2.6)
		return
	bike.vent("pressure" if which==1 else "heat")
	vented+=1
	engine_warning=0
	engine_time=3.1 if stage==6 else .63
	drive=10.
	fx.burst(F.world(p,1.16),FX.ICE,14)
	fx.sound("dash")
	popup(p,"VENTED",GREEN,2.48)

func engine_tick(dt):
	stalled=maxf(0.,stalled-dt)
	if stalled>0: return
	engine_time-=dt
	if engine_time>0: return
	if engine_warning==0:
		engine_warning=next_valve
		next_valve=3-next_valve
		engine_time=2.05 if stage==6 else 1.38
		fx.sound("boss" if engine_warning==1 else "bolt",-6,.67 if engine_warning==1 else 1.85)
	else:
		stalled=1.25
		drive=0.
		engine_warning=0
		engine_time=3.1 if stage==6 else .6
		fx.sound("boom",-9)
		fx.burst(F.world(p,1.1),GOLD)
		popup(p,"STALLED",RED,2.55)

func cast(slot:int):
	if paused!="" or dead>0 or knockdown>0: return
	if stage==7 and training.blocked(slot): return
	if stage==8 and borough.blocked(slot): return
	if slot==5:
		panel("bag")
		return
	if riding and slot in [1,2]:
		vent(slot)
		return
	if riding and stage==6:
		if slot==3: east.brake=not east.brake
		if slot==0: east.throttle()
		if slot<4: return
	started=true
	if cd[slot]>0: return
	if stage==9 and second.step==second.SCOUT and second.road.action(slot): return
	if slot==4:
		if bottles<1 or hp>=maximum: return
		bottles-=1
		hp=minf(maximum,hp+maximum*.5)
		popup(p,"+ HP",GREEN)
		fx.wave(p,1.26,GREEN)
		fx.burst(F.world(p,.65),GREEN)
		fx.sound("gulp")
	elif slot==3:
		if riding or (stage==1 and task==3): return
		dash_vec=input_direction()
		if dash_vec==Vector2.ZERO: dash_vec=face if click_move==null else p.direction_to(click_move)
		dash=.275
		shield=.355
		fx.wave(p,1.2,FX.ICE)
		fx.sound("dash")
	elif riding or safe or dash>0: return
	elif slot==0:
		var auto=nearest(p,2.55)
		if attack_target!=null and attack_target.dying<=0: auto=attack_target
		var aim=ground() if auto==null or Input.is_key_pressed(KEY_SHIFT) else auto.pos
		if stage==7 and training.step==training.SWING: aim=training.target.pos
		if p.distance_to(aim)>.01: face=p.direction_to(aim)
		punch=(punch+1)%3
		swing=.39
		slash_time=.145
		fx.sound("slash",-9,1.16 if punch else .86)
	elif slot==1:
		if stage==0 or focus<25: return
		focus-=25
		var aim:Vector2=ground()
		if enemy!=null and enemy.dying<=0: aim=enemy.pos
		var end=p+(aim-p).limit_length(10.)
		end=F.walk(p,end-p,.16,stage<4,arena)
		if p.distance_to(end)>.01: face=p.direction_to(end)
		shoot(p,end,null,true)
		fx.sound("slash",-9,.68)
	elif slot==2:
		if sleeve or focus<35: return
		focus-=35
		shield=.26
		swing=.35
		fx.sound("boom",-8,1.35)
		shake=.2
		fx.wave(p,4.35,FX.ICE,.51,.24)
		fx.arc(p,face,3.65,FX.ICE,TAU)
		fx.burst(F.world(p,.65),FX.ICE,22)
		if stage==9: second.stomp()
		for e in units:
			if e.pos.distance_to(p)<4.2 and not e.friend and e.dying==0:
				if e.climb>0 or not F.clear_line(p,e.pos,.08): continue
				if e.type=="sticker" and e.fuse>0: district.drop(e)
				else: damage(e,19. if e.type=="sticker" else 45.+level*2,FX.ICE,p.direction_to(e.pos)*9.)
				if e.type!="boss": e.stun=.8
	cd[slot]=15. if stage==7 and slot==4 and training.in_gym() else ABILITY_TIMES[slot]

func melee():
	if stage==9 and second.step==second.SCOUT and second.road.strike(): return
	if stage==8 and borough.strike(): return
	if stage==7 and training.strike(): return
	var finisher=punch==0
	fx.arc(p,face,2.35 if finisher else 1.96,Color("fff0ad") if finisher else Color("f9deba"),3.55 if finisher else 2.72)
	var attached=district.nearest_latch()
	if attached!=null:
		district.crushed+=1
		attached.fuse=0.
		damage(attached,attached.hp,GOLD,Vector2.ZERO)
		popup(p,"CRUSH",GOLD,2.33)
		focus=minf(100,focus+9)
		return
	for e in units.duplicate():
		if e.friend or e.dying>0 or e.climb>.65: continue
		var v=e.pos-p
		if v.length()>2.03+STATS[e.type][4] or (v.length()>.92 and face.dot(v.normalized())<(-.3 if finisher else .02)): continue
		if not F.clear_line(p,e.pos,.08): continue
		if e.type=="slime":
			reflect_slime(e)
			return
		var steel=stage>=8 and hero.rig.gauntlet.visible
		if steel and randf()<.02: e.stun=1.2
		damage(e,(21.+(level-6)*3+opened*2+(9 if steel else 0))*(1.87 if finisher else 1.)*(1.28 if mod=="Impact" else 1.),GOLD if finisher else Color.WHITE,v.normalized()*(6. if finisher else 1.8))
		focus=minf(100,focus+9)
		shake=maxf(shake,.11 if finisher else .045)

func damage(e,amount:float,color:Color,kick:Vector2):
	if e.dying>0 or e.friend: return
	if (e.origin.y<=-14. and not arena and stage<5) or (e.origin.y>-14. and arena): return
	e.hp=maxf(e.hp-amount,0.)
	e.flash=.155
	e.alert=true
	e.force=kick*(.12 if e.type=="boss" else 1.)
	var elev:float={"rat":.6,"brute":1.32,"boss":2.28,"slime":.44,"sticker":.28}.get(e.type,1.)+e.climb
	popup(e.pos,str(roundi(amount)),color,elev+.44)
	fx.burst(F.world(e.pos,elev),color,5,.7)
	fx.sound("hit",-12,.8 if amount>35 else 1.14)
	if e.hp>0: return
	e.dying=.001
	e.fuse=0.
	if e.warning: e.warning.queue_free()
	e.warning=null
	if attack_target==e: attack_target=null
	kills+=1
	if stage==9:
		second.fallen(e)
		xp=mini(319,xp+(2 if e.type=="grub" else 10))
	elif stage in [7,8]:
		xp=mini(319,xp+4+STATS[e.type][6])
	elif stage==6:
		if east.step==east.RATS: east.fallen=e.pos
		xp+=8 if e.type=="thug" else 3
	else: xp+=(50 if e.type=="rat" else 110) if stage>=4 else (4 if e.type=="sticker" else 15)
	if xp>=320:
		xp-=320
		level+=1
		maximum+=15
		hp=minf(maximum,hp+50)
		fx.sound("level")
		notice("LEVEL %d"%level,"+15 maximum health. Brawling damage increased.")
		fx.wave(p,2.7,GOLD)
	if e.type=="brute":
		scrap+=1
		if bottles<3: bottles+=1
		popup(e.pos,"+1 part",GOLD,2.25)
	if e.type=="boss":
		stage=5
		arena=false
		boxes+=1
		fx.sound("level")
		fx.burst(F.world(e.pos,1.6),GOLD,56,2.)
		portal()
		notice("SILVER BOSS BOX","The way down is clear. The stairwell is open.")
		checkpoint()

func hurt(value:float):
	if shield>0 or safe or dead>0: return
	if iron>0: value=ceilf(value*.5)
	shield=.22
	stagger=.22
	shake=.18
	hp=maxf(0,hp-value)
	popup(p,"−%d"%int(value),RED,2.13)
	fx.sound("hurt",-8)
	if hp<=0:
		dead=.001
		mouse_down=false

func shoot(src:Vector2,end:Vector2,target,bomb:bool,royal:=false,power:=0):
	var node=fx.missile(src,bomb)
	var tele=fx.ring(end,2.85,GOLD,.06,true) if bomb else null
	shots.append({"start":src,"dest":end,"target":target,"power":power,"royal":royal,"time":0.,"total":.54 if bomb else .25,"bomb":bomb,"obj":node,"ring":tele})

func blast(at:Vector2,radius:float):
	fx.burst(F.world(at,.4),Color("ff8116"),39,1.52)
	fx.wave(at,radius,Color("ff8d27"),.4,.38)
	fx.wave(at,radius*.75,Color("ffe99c"),.29,.23)
	if p.distance_to(at)<10:
		fx.sound("boom",-6)
		shake=.24

func projectiles(dt):
	for s in shots:
		s.time+=dt
		var a=minf(1,s.time/s.total)
		if s.target!=null: s.dest=s.target.pos
		var v=s.start.lerp(s.dest,a)
		s.obj.position=F.world(v,(1.-a)+sin(a*PI)*2.24 if s.bomb else .69+sin(a*PI)*.51)
		if not s.bomb: s.obj.position.y+=s.target.climb*a
		s.obj.rotation.x=a*10.
		fx.burst(s.obj.position,GOLD if s.bomb else LILAC,1,.2)
		if a<1: continue
		s.obj.queue_free()
		if s.bomb:
			s.ring.queue_free()
			blast(s.dest,2.85)
			for e in units:
				if e.climb<1.2 and e.pos.distance_to(s.dest)<3.05 and F.clear_line(s.dest,e.pos,.05): damage(e,(74+level*3+scrap)*(1.38 if mod=="Shrapnel" else 1.),GOLD,s.dest.direction_to(e.pos)*6)
		elif s.power>0:
			if stage==9:
				if s.target.dying<=0: damage(s.target,s.power*16.,LILAC,Vector2.ZERO)
			else: training.impact(s)
		elif s.target.dying<=0:
			var effect=1.45 if mod=="Royal" else 1.
			if s.royal:
				fx.wave(s.dest,1.42,LILAC,.3)
				for e in units:
					if e!=s.target and e.pos.distance_to(s.dest)<1.42 and absf(e.climb-s.target.climb)<1.25:
						damage(e,18.*effect,LILAC,Vector2.ZERO)
			damage(s.target,(42. if s.royal else 13.+level)*effect,LILAC,Vector2.ZERO)
			if randf()<.15: s.target.sick=3.
	shots=shots.filter(func(s): return s.time<s.total)
	for b in blasts:
		b.left-=dt
		if b.left<=0:
			b.obj.queue_free()
			blast(b.pos,b.radius)
			if b.pos.distance_to(p)<b.radius: hurt(b.dmg)
			if b.pouch:
				for e in units:
					if e.type=="sticker" and e.climb<1. and e.fuse==0 and e.pos.distance_to(b.pos)<b.radius:
						damage(e,36.,GOLD,Vector2.ZERO)
		else: b.obj.scale=Vector3.ONE*(1.+sin(time*24.)*.025)
	blasts=blasts.filter(func(b): return b.left>0)

func trap(pos:Vector2,radius:float,wait:float,dmg:float,pouch:=false):
	blasts.append({"pouch":pouch,"pos":pos,"radius":radius,"left":wait,"dmg":dmg,"obj":fx.ring(pos,radius,RED,.27)})

func allies(dt):
	if second.road.raid.active and second.road.raid.companion(dt): return
	if stage==7 and training.companion(dt): return
	var dest=p-F.RIGHT*1.46-F.UP*.14
	if not F.legal(dest,.22,false,false): dest=p
	if d.distance_to(dest)>5: dest=F.route(d,p)
	var old=d
	d=F.walk(d,(dest-d).limit_length(dt*7.6),.2,false,false)
	if d.distance_to(p)>6.: d=p
	cat_timer=maxf(0,cat_timer-dt)
	var target=nearest(d,11. if stage==9 and second.step==second.SCOUT else 7.6) if not safe and started and not sleeve else null
	if target!=null and cat_timer==0 and not riding:
		if stage==9: second.shoot(false)
		elif stage==7: training.missile(false)
		else:
			cat_timer=1.05
			shoot(d,target.pos,target,false)
			fx.sound("bolt",-15,1.16)
	if target!=null: turn(cat,target.pos-d,dt)
	elif d.distance_to(old)>.004: turn(cat,d-old,dt)
	elif not started: turn(cat,Vector2(.62,.9),dt)
	cat.pose(time,minf(1.,d.distance_to(old)/maxf(.0001,dt*5.)),clampf((cat_timer-.68)/.37,0,1),0.,0.,0.)
	if not raptor.visible: return
	raptor_timer=maxf(0,raptor_timer-dt)
	var prey=nearest(m,6.8) if not safe else null
	var to=p+F.RIGHT*1.28-F.UP*.69 if prey==null else prey.pos
	var v=to-m
	if prey!=null and v.length()<1.3:
		if raptor_timer<=0:
			damage(prey,23,LILAC,v.normalized())
			raptor_timer=.78
	elif v.length()>.15:
		m=F.walk(m,v.limit_length(7.9*dt),.21,false,false)
	if m.distance_to(p)>8: m=p
	turn(raptor,v,dt)
	raptor.position=F.world(m)
	raptor.pose(time,minf(v.length(),1.),clampf((raptor_timer-.4)/.38,0,1),0.,0.,0.)

func foes(dt:float):
	for e in units:
		var obj=e.obj
		var kind=e.type
		var stat=STATS[kind]
		var big=kind=="boss"
		if e.dying>0:
			e.dying+=dt*1.42
			obj.pose(time,0,0,0,0,minf(1,e.dying))
			if e.dying>=1.: obj.queue_free()
			continue
		if e.friend:
			turn(obj,p-e.pos,dt)
			obj.pose(time,0,0,0,0,0)
			continue
		if e.type=="sticker":
			district.animate(e,dt)
			continue
		if stage==7:
			training.fight(e,dt)
			continue
		if stage==8:
			borough.fight(e,dt)
			continue
		if stage==9:
			second.fight(e,dt)
			continue
		var dist:float=p.distance_to(e.pos)
		var vector:Vector2=e.pos.direction_to(p)
		var room_boss=e.origin.y<=-14
		e.chill=maxf(0,e.chill-dt)
		e.flash=maxf(0,e.flash-dt)
		e.stun=maxf(0,e.stun-dt)
		e.attack=maxf(0,e.attack-dt)
		if e.sick>0:
			e.sick-=dt
			e.dot-=dt
			if e.dot<=0:
				e.dot=.85
				damage(e,6.,GREEN,Vector2.ZERO)
				if e.dying>0: continue
		if not started or safe or (room_boss and not arena and stage!=5) or (not room_boss and arena):
			e.alert=false
		elif dist<7.9 or arena: e.alert=true
		e.pace=0.
		if e.wind>0:
			e.wind-=dt
			if e.wind<=0:
				e.warning.queue_free()
				e.warning=null
				e.attack=.28
				e.chill=.83 if not big else .61
				var radius=stat[2]
				if big:
					blast(e.aim,radius)
					if e.hp<e.maximum*.55:
						for i in 4: trap(e.aim+Vector2.RIGHT.rotated(i*PI*.5+time)*4.,1.65,.84,22.)
				if kind=="thug":
					e.pos=F.walk(e.pos,e.aim-e.pos,stat[4],false,false)
					fx.sound("slash",-11,1.34)
				if e.aim.distance_to(p)<radius and e.dying==0:
					if kind=="slime" and shield<=0:
						reflect_slime(e)
						continue
					hurt(stat[3])
				if kind=="slime": fx.wave(e.aim,radius,GREEN,.4,.38)
				if not big: fx.arc(e.pos,e.pos.direction_to(e.aim),radius,RED,1.95,.66)
		elif e.alert and e.stun<=0:
			turn(obj,vector,dt)
			if big and e.chill==0 and (dist>4.5 or e.next%3==2):
				for i in 3: trap(p+Vector2.RIGHT.rotated(time)*2.6*(i-1),1.67,.95+i*.16,26.)
				e.chill=1.45
				e.attack=.27
				e.next+=1
			elif dist<(4.6 if kind=="thug" else stat[2]+.47) and e.chill<=0:
				e.duration=.76 if big and e.hp<e.maximum*.5 else (.94 if big else (.64 if kind=="brute" else .41))
				if kind=="slime": e.duration=.85
				e.wind=e.duration
				e.aim=e.pos+vector*minf(dist,.86 if not big else 1.3)
				if kind=="thug":
					e.wind=.72
					e.duration=e.wind
					e.aim=p
				e.warning=fx.ring(e.aim,stat[2],GREEN if kind=="slime" else Color("fc1e11") if kind=="thug" else RED,.15 if kind=="thug" else .21)
				e.next+=1
				if big: fx.sound("boss",-10)
			elif dist>stat[2]*.76:
				var toward:Vector2=p if room_boss else F.route(e.pos,p)
				var dir:Vector2=e.pos.direction_to(toward)
				for other in units:
					if other==e or other.dying>0: continue
					var diff:Vector2=e.pos-other.pos
					if diff.length_squared()<1.3:
						dir+=diff.normalized()*(1.15-diff.length())*1.4
				e.pos=F.walk(e.pos,dir.limit_length()*stat[1]*dt,stat[4],not room_boss,room_boss)
				e.pace=1.
		if e.force.length()>.05:
			e.pos=F.walk(e.pos,e.force*dt,stat[4],not room_boss,room_boss)
			e.force=e.force.move_toward(Vector2.ZERO,dt*28.)
		obj.position=F.world(e.pos)
		var anim=0.
		if e.wind>0: anim=(1.-e.wind/e.duration)*.49
		elif e.attack>0: anim=1.-e.attack/.56
		obj.pose(time,e.pace,anim,e.flash*5,0,0)
	units=units.filter(func(e): return e.dying<1.)

func turn(obj,dir:Vector2,dt):
	if dir.length_squared()<.0001: return
	obj.rotation.y=lerp_angle(obj.rotation.y,atan2(dir.x,dir.y),1.-exp(-22.*dt))

func move_player(dt:float):
	if stage==6 and east.pulse>0:
		east.tick(dt,0.)
		return
	if knockdown>0:
		knockdown=maxf(0.,knockdown-dt)
		pace=0
		return
	var vec=input_direction()
	if vec.length()>0:
		click_move=null
		attack_target=null
		started=true
	elif mouse_down and attack_target==null and not Input.is_key_pressed(KEY_SHIFT): click_move=ground()
	if attack_target!=null:
		if attack_target.dying>0: attack_target=null
		elif p.distance_to(attack_target.pos)>(11.5 if stage==9 and second.step==second.SCOUT and second.road.sling() else 1.83) or (stage==9 and not F.clear_line(p,attack_target.pos,.1)): vec=p.direction_to(F.route(p,attack_target.pos))
		else:
			cast(0)
			if not mouse_down: attack_target=null
	elif click_move!=null:
		if p.distance_to(click_move)<.22: click_move=null
		elif second.road.raid.flight.active: vec=p.direction_to(second.road.raid.flight.route(p,click_move))
		else: vec=p.direction_to(F.route(p,click_move) if F.region(click_move)>=0 else click_move)
	if not riding and (Input.is_physical_key_pressed(KEY_F) or (mouse_down and Input.is_key_pressed(KEY_SHIFT))): cast(0)
	var old=p
	if dash>0:
		dash=maxf(0,dash-dt)
		p=F.walk(p,dash_vec*dt*14.,.36,stage<4,arena)
		fx.burst(F.world(p,.27),FX.ICE,1,.28)
	else:
		if vec!=Vector2.ZERO and swing<.165: face=vec
		var speed=2.18 if stage==1 and task==3 else (2.9 if swing>.125 else 4.97)
		if riding and stage==6:
			speed=east.speed(dt,vec!=Vector2.ZERO)
		elif riding:
			engine_tick(dt)
			drive=move_toward(drive,7.8 if vec!=Vector2.ZERO and stalled==0. else 0.,dt*13.)
			speed=drive
		p=F.walk(p,vec*dt*speed,.45 if riding else .34,stage<4,arena)
	p=district.limit(p)
	if stage==6: p=east.limit(p)
	if stage==7: p=training.limit(p,old)
	if stage==8: p=borough.limit(p,old)
	if stage==9:
		var candidate=p
		if second.road.raid.flight.active: p=old
		p=old if second.road.raid.active and second.road.raid.locked() else second.limit(candidate)
	if stage==2: p.x=minf(10.,p.x)
	if (stage==4 and not raptor.visible) or stage==3: p.x=minf(-73.38,p.x)
	p.y=maxf(p.y,-26.1)
	pace=minf(1.,p.distance_to(old)/maxf(.0001,dt*4.45))
	step_time-=dt
	if pace>.55 and step_time<=0:
		step_time=.28
		fx.sound("step",-20,.64 if riding else 1.05)
	if stage==2 and p.x<=-12.15 and district.section==-1: begin_hunt()
	if stage==6: east.tick(dt,p.distance_to(old))
	if stage==7: training.tick(dt)
	if stage==8: borough.tick(dt)
	if stage==9: second.tick(dt)
	var zone=F.region(p)
	if not zone in discovered: discovered.append(zone)
	safe=zone==2 or (stage==7 and training.resting()) or (stage==8 and borough.resting()) or (stage==9 and second.step>=second.POST and second.step<second.SCOUT)
	if second.road.raid.active and zone in [51,56,62,63]: safe=true
	if safe and last_zone!=2 and stage<6:
		if stage==2 and district.section==3:
			stage=3
			riding=false
			bike.hide()
			d=p
			checkpoint()
		notice("SAFE ROOM","The floor timer is still running.",GREEN,2.1)
	if zone==6 and not arena and stage==4 and p.y<=-14.5:
		arena=true
		fx.sound("boss")
		gate.show()
	last_zone=zone
	if stage==5: gate.hide()

func pose_all(dt):
	if riding:
		bike.position=F.world(p)
		turn(bike,face,dt)
		hero.rotation.y=bike.rotation.y
		cat.rotation.y=bike.rotation.y
		cat.position=bike.to_global(Vector3(1.1,.67,0))
		hero.position=bike.position
		hero.pose(time,0,0,0,0,0)
		hero.ride()
	else:
		hero.position=F.world(p)
		cat.position=F.world(d)
		turn(hero,face,dt)
		var anim=1.-swing/.39 if swing>0 else 0.
		hero.pose(time,pace,anim,stagger*3.8,1.-dash/.275 if dash>0 else 0.,minf(1,dead))
		if knockdown>0: hero.pose(time,0.,0.,.1,0.,sin(PI*knockdown/.54)*.72)
	light.position=F.world(p,2.88)+Vector3(.85,0,1.2)
	sign_ring.visible=not arena and not (stage==2 and district.active)
	if stage==6 and east.step in [east.RATS,east.AMBUSH]: sign_ring.hide()
	if stage==7:
		training.pose(dt)
		if training.hunting(): sign_ring.hide()
	if stage==8:
		borough.pose()
		if borough.step in [borough.SPLIT,borough.THRUST] or borough.trailer(): sign_ring.hide()
	sign_ring.position=F.world(goal(),.106)
	sign_ring.rotation.y=time*.55
	goal_light.position=F.world(goal(),2.55)
	goal_light.visible=not arena and not (stage==6 and east.step in [east.RATS,east.AMBUSH])
	if stage==7 and training.hunting(): goal_light.hide()
	if stage==8 and (borough.step in [borough.SPLIT,borough.THRUST] or borough.trailer()): goal_light.hide()
	if stage==9 and (second.hunting() or second.step in [second.CLEAR,second.PELTS]):
		sign_ring.hide()
		goal_light.hide()
	if second.road.raid.active: second.road.raid.pose()
	if stage==7 and training.step in [training.SWING,training.GRAB,training.FINISH]:
		sign_ring.hide()
		goal_light.hide()
	cursor_ring.visible=enemy!=null and not riding
	if cursor_ring.visible:
		cursor_ring.position=F.world(enemy.pos,.102)
		cursor_ring.scale=Vector3.ONE*STATS[enemy.type][4]*2.35

func _process(delta):
	if not hud: return
	var dt=minf(delta,.05)
	hud.queue_redraw()
	if paused!="": return
	time+=dt
	enemy=hovered()
	for f in popups: f[3]-=dt
	popups=popups.filter(func(f): return f[3]>0)
	if notices.size()>0:
		notices[0][3]-=dt
		if notices[0][3]<=0: notices.pop_front()
	if dead>0:
		dead+=dt
		if dead>=1: paused="lost"
	elif started or input_direction()!=Vector2.ZERO:
		started=true
		if not (stage==8 and borough.trailer()): remaining=maxf(0,remaining-dt)
		if remaining<=0 and (stage!=9 or second.first_closed): dead=.001
		for i in cd.size(): cd[i]=maxf(0,cd[i]-dt)
		swing=maxf(0,swing-dt)
		shield=maxf(0,shield-dt)
		stagger=maxf(0,stagger-dt)
		focus=minf(100,focus+dt*6.8)
		volley=maxf(0,volley-dt)
		iron=maxf(0,iron-dt)
		move_player(dt)
		if stage==2: district.tick(dt)
		if stage==1 and task==3:
			var target=F.world(p+Vector2(.95,0))
			var q=cart_scene.cart
			q.position=q.position.move_toward(target,dt*3.7)
		if cart_progress>0:
			cart_progress=maxf(0,cart_progress-dt)
			cart_scene.cart.position=cart_scene.cart.position.lerp(Vector3(25,0,0),1.-exp(-dt*3.5))
			if cart_progress<=0: cart_scene.cart.hide()
		if slash_time>0:
			slash_time-=dt
			if slash_time<=0: melee()
		if stage==2 and district.section<0:
			fire_time+=dt
			next_flare-=dt
			if next_flare<=0:
				next_flare=.74
				var x=maxf(-8.8,8.-fire_time*4.2)
				if x>-8.8:
					trap(Vector2(x,cos(fire_time*4.)*1.35),1.65,.9,18.)
	allies(dt)
	projectiles(dt)
	foes(dt)
	fx.tick(dt)
	pose_all(dt)
	tpos=tpos.lerp(p,1.-exp(-dt*9.5))
	shake=move_toward(shake,0.,dt*1.28)
	var escape=second.road.raid.flight.escape
	var framing=maxf(17.8,camera_size) if escape.active and escape.wide() else camera_size
	cam.size=lerpf(cam.size,framing+(1.4 if arena else training.zoom() if stage==7 else 0.),1.-exp(-dt*6.))
	var bias=Vector2(0,-clampf(p.y+1.,0.,1.65)) if F.region(p)==0 else Vector2.ZERO
	if stage==6 and p.y>85.: bias.y=clampf((p.y-85.)*.29,0.,3.2)
	if stage==6 and riding: bias=face*minf(1.8,drive*.18)
	if second.road.raid.active:
		bias=second.road.raid.bias()
	elif stage==9 and second.step==second.SCOUT and p.x>915.:
		bias=Vector2(5.8,-3.95)*smoothstep(915.,922.,p.x)
	cam.position=F.world(tpos+bias+Vector2.from_angle(randf()*TAU)*shake,.43)+Vector3(8,16,13)
