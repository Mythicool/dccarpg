extends "res://scripts/level_two.gd"
# Two galleries run around an inaccessible central shaft. Low cutaway parapets
# keep the southern edge of each gallery visible from the isometric camera.
var prop_script=preload("res://scripts/bottling.gd")
var stock
var slate
var tub
var door
var inventory=[]
var crew=[]
const Slinger=preload("res://scripts/slinger.gd")
# Each route starts in the passage and goes back out to a workstation.
# The top two rows wind around the west end of the rows of jugs. The
# middle two curl behind the vat. The bottom row leaves the tables clear.
const AISLES=[
	[Vector2(910,90.5),Vector2(920.9,90.5),Vector2(921.74,89.67),Vector2(921.74,82.7)],
	[Vector2(910,91.75),Vector2(922.3,91.75),Vector2(923.58,89.55),Vector2(928.36,89.55)],
	[Vector2(910,93),Vector2(932.5,93),Vector2(934.3,91.3),Vector2(934.3,85.5)],
	[Vector2(910,94.25),Vector2(933.7,94.25),Vector2(935.9,92.11),Vector2(935.9,85.5)],
	[Vector2(910,95.5),Vector2(926,95.5),Vector2(932,97.4),Vector2(939,97.4)]]
const STATIONS=[
	[11.55,12.55,13.55,14.55,15.55,16.55,17.55,18.55],
	[12.32,13.31,14.33,15.33,16.33,17.33,18.33,19.33],
	[15.4,16.84,18.65,20.43,22.32,24.8,26.71,28.57],
	[16.12,18.07,20.1,22.2,24.43,26.6,28.82,31.7],
	[16.5,18.11,19.76,21.47,23.2,24.72,26.4,28.06]]

class Worker:
	var actor:Slinger
	var lane:Curve2D
	var station:float
	var target:float
	var phase:float
	var delay:float
	var gaze:float
	var offset:Vector2
	var desk_offset:Vector2
	var carrying:bool

var _first_blast:=-1.
func prop(what:String,x:float,z:float,yaw:=0.):
	var model=prop_script.new()
	add_child(model)
	model.position=Vector3(x,.028,z)
	model.rotation.y=yaw
	model.setup(what)
	return model

func setup()->void:
	rng.seed=3207
	material.shader=STONE
	for i in range(42,48):
		tiles(F.ROOMS[i])
		_batch("Market floor %d"%i)
	blocks(850,103,20,PI/2,true)
	blocks(850,83,20,0,true)
	blocks(870,103,20,PI,false)
	blocks(870,83,5,PI/2,true)
	blocks(870,108,5,PI/2,true)
	blocks(870,78,37,0,true)
	blocks(907,108,37,PI,false)
	blocks(892,88,22,PI,false)
	blocks(870,98,22,0,true)
	blocks(870,88,10,-PI/2,false)
	blocks(892,98,10,PI/2,true)
	blocks(907,78,11,-PI/2,false)
	blocks(907,97,11,-PI/2,false)
	blocks(907,89,13,0,true)
	blocks(920,97,13,PI,false)
	blocks(920,89,7,PI/2,true)
	blocks(920,104,7,PI/2,false)
	blocks(920,82,7.5,0,true)
	blocks(933.5,82,7.5,0,true)
	blocks(941,104,21,PI,false)
	blocks(941,82,22,-PI/2,false)
	for z in [83.,103.]:
		space=_place(881,z)
		var color=Color("207d77") if z==83. else Color("b54f29")
		for s in [-1.,1.]:
			_box(Vector3(0,.031,3.45*s),Vector3(22,.02,.19),color,ENAMEL)
			for x in range(-10,11,2):
				_box(Vector3(x,.038,3.1*s),Vector3(1.58,.016,.085),COBALT,ENAMEL)
		_ring(2.35,2.53,.036,48,.02,color,ENAMEL)
		for n in 8:
			var angle=n*PI/4
			_bar(_spoke(angle,2.58,.05),_spoke(angle,2.91,.05),.1,color)
		_point(Vector3(0,4,1),Color("fff4db"),2.2,8.)
		_batch("Inspection lane")
	# Walkway on the right of the shaft leads to a closed pair of gates.
	for x in [855.,865.,899.,913.,924.,933.]:
		space=_place(x,93)
		_point(Vector3(0,4,0),Color("ffedcd"),2.45,8.6)
		for s in [-1,1]:
			_box(Vector3(0,.029,s*2.65),Vector3(6,.018,.12),COBALT,ENAMEL)
		_batch("Lane")
	space=Transform3D.IDENTITY
	slate=prop("dice",864,92.7,.23)
	stock=prop("stash",865.5,86.8,-.48)
	tub=prop("vat",931,89,-.54)
	door=prop("door",930.5,82)
	for v in [Vector2(875,79.5),Vector2(890,79.4),Vector2(875,106.8),Vector2(898,79.4),Vector2(925,84.5),Vector2(938,86.5),Vector2(939,93)]:
		var crate=prop("stash",v.x,v.y,rng.randf_range(-.6,.6))
		if v.x>=920.: inventory.append(crate)
	for i in 8:
		inventory.append(prop("jug",925.+i%4*1.12,91.+floori(i/4.)*.86,i*1.7))
	_point(Vector3(929,2.8,86),TANGERINE,3.,7.)
	_point(Vector3(925,3.7,94),MINT,2.4,7.)

func _open_shift() -> void:
	# Local random stream keeps checkpoint staging independent of level props.
	var roll:=RandomNumberGenerator.new()
	roll.seed=3301
	var paths:Array[Curve2D]=[]
	for route in AISLES:
		var path:=Curve2D.new()
		for point in route.size():
			var bend:=Vector2.ZERO
			if point>0 and point<route.size()-1:
				var incoming:Vector2=route[point-1].direction_to(route[point])
				bend=(incoming+route[point].direction_to(route[point+1])).normalized()*.47
			path.add_point(route[point],-bend,bend)
		paths.append(path)
	for i in 40:
		var row:=i%5
		var rank:=floori(i/5.)
		var w:=Worker.new()
		w.lane=paths[row]
		w.station=STATIONS[row][rank]
		w.target=2.5+5.*floori(rank/4.)+(rank%4-1.5)*1.17
		w.phase=roll.randf_range(0.,TAU)
		w.delay=.018*rank+roll.randf_range(.0,.031)
		w.offset=Vector2(roll.randf_range(-.13,.13),roll.randf_range(-.16,.16))
		w.offset.x+=[-.36,.11,.43,-.32,.14][row]
		if row==0:
			w.desk_offset=Vector2(.31 if rank%2 else -.31,w.offset.y*.31)
		elif row==1:
			w.desk_offset=Vector2(w.offset.y*.3,.075*sin(i*3.))
		else:
			w.desk_offset=Vector2(w.offset.y*1.41,.19*sin(i*2.))
		var work_pos:=w.lane.sample_baked(w.station)
		var look_at_job:=Vector2(931,89) if i%3 else Vector2(925,91)
		if row==0: look_at_job=Vector2(925,84.5) if i%2 else Vector2(924,89)
		if work_pos.x>933.: look_at_job=Vector2(939,93) if i%2 else Vector2(931,89)
		var dir:=work_pos.direction_to(look_at_job)
		w.gaze=atan2(dir.x,dir.y)
		w.carrying=i%3!=1
		w.actor=Slinger.new()
		add_child(w.actor)
		w.actor.setup(w.carrying)
		w.actor.set_livery(sin(i*3.714))
		w.actor.scale=Vector3.ONE*roll.randf_range(.93,1.08)
		crew.append(w)

func shift(t:float) -> void:
	pursuit(t,0.,0)

func pursuit(t:float,progress:float,blasts:int) -> void:
	if crew.is_empty():
		if blasts>=2: return
		_open_shift()
	if blasts==0: _first_blast=-1.
	elif _first_blast<0.: _first_blast=t
	for i in crew.size():
		var w:Worker=crew[i]
		var actor:=w.actor
		actor.visible=i>=20*blasts
		if not actor.visible: continue
		var phase:=t*1.83+w.phase
		var lift:=smoothstep(-.35,.92,sin(phase))
		var alert:=smoothstep(w.delay,w.delay+.081,progress)
		var u:=clampf((progress-w.delay-.036)/(.963-w.delay),0.,1.)
		var run:=alert*(1.-smoothstep(.914,1.,u))
		var rest:=1.-alert
		var station:=w.station+cos(phase)*(.059 if i%5<2 else .16)*rest
		var distance:=lerpf(station,w.target,lerpf(u,smoothstep(0.,1.,u),.42))
		var p:=w.lane.sample_baked(distance)+w.desk_offset*rest+w.offset*smoothstep(.28,1.,u)
		var dir:=w.lane.sample_baked(distance+.19).direction_to(w.lane.sample_baked(distance-.19))
		var flinch:=0.
		if blasts==1:
			var age:=t-_first_blast-(w.target-5.5)*.046
			flinch=smoothstep(0.,.1,age)*(1.-smoothstep(.11,.58,age))
			p.x+=.21*flinch
		actor.position=F.world(p,.012)
		var watch:=atan2(dir.x,dir.y)+(.29*sin(phase)-(i%5-2)*.18)*(1.-run)+flinch*.53
		actor.rotation.y=lerp_angle(w.gaze+.35*sin(phase*.68),watch,alert)
		var gait:=run+.18*rest*absf(sin(phase))
		var inspect:=lift*(rest+.45*alert*(1.-run)) if w.carrying else .125*flinch
		actor.pose(t,gait,inspect,.26*flinch,(1.-run)*(1.-lift)*.45+flinch*.78,0.)

func clear_crew() -> void:
	for w in crew:
		w.actor.hide()
		w.actor.queue_free()
	crew.clear()
	_first_blast=-1.
