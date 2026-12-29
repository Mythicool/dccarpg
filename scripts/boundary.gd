extends "res://scripts/level_two.gd"

const Diner=preload("res://scripts/diner.gd")
const TIDE=preload("res://scripts/tide.gd")
const CAR=preload("res://scripts/convoy.gd")
const SEA=Color("156265")
const SUN=Color("ffbc41")
const PLUM=Color("602e44")
const HALL=Vector2(1075,95)
const BEDS=[Vector2(986,68),Vector2(974,68),Vector2(963,81),Vector2(995,95),Vector2(1010,95)]
var train=CAR.new()
var diner=Diner.new()
var cars
var chair
var shelter_room
var rolling
var surge
var glass
var ward
var threshold
var gate
var carpets=[]
var nodes=[]
var last_clock:=-1

func setup()->void:
	material.shader=STONE
	rng.seed=363738
	for i in range(52,57):
		tiles(F.ROOMS[i])
		_batch("Service tiles %02d"%i)
	# Banks of ceramic service hatches and a narrow, unmarked fire door.
	blocks(959,100,29,PI/2,true)
	blocks(967,71,19,-PI/2,false)
	blocks(967,90,94,0,true)
	blocks(1061,100,102,PI,false)
	blocks(1061,90,4,-PI/2,false)
	blocks(1061,96,4,-PI/2,false)
	blocks(1061,94,2,0,true)
	blocks(1063,96,2,PI,false)
	blocks(1063,94,7,PI/2,true)
	blocks(1063,103,7,PI/2,true)
	blocks(1063,87,24,0,true)
	blocks(1087,87,16,-PI/2,false)
	blocks(1087,103,24,PI,false)
	for i in 2: lane(963,76+9*i,-PI/2,9.,3.34,SEA)
	for i in 10:
		lane(964+10*i,95.,0.,10.,4.3,SEA if i<4 else PLUM)
		space=_place(964+10*i,90.24)
		if i>0:
			var ink=SEA if i<4 else PLUM
			for s in [-1.,1.]:
				_box(Vector3(3.77*s,1.78,.14),Vector3(.35,3.52,.49),ink,.49)
				for j in 5:
					_box(Vector3(3.77*s,.29+j*.32,.404),Vector3(.335,.138,.06),SUN if j%2==0 else IRON)
			_box(Vector3(0,1.66,.15),Vector3(5.77,2.54,.28),ink,.31)
			for j in 18:
				_box(Vector3(j*.282-2.4,1.4,.31),Vector3(.18,1.47,.052),IRON,.56)
			_box(Vector3(0,2.41,.35),Vector3(5.28,.49,.035),IRON)
			var title="SERVICE    /    %02d"%i if i<4 else "KOBOLD    /    %02d"%i
			_print_panel(title,Vector3(0,2.42,.385),.34,SUN)
			for j in [-1,1]:
				_bar(Vector3(j*2.22,.46,.39),Vector3(j*2.22,2.24,.39),.1,BRASS)
		_batch("Bay %02d"%i)
	space=_place(963,68)
	_ring(1.7,1.8,.036,56,0.,SEA)
	_ring(1.43,1.52,.037,56,0.,SUN)
	for side in [-1,1]:
		_bar(Vector3(.02,.055,1.),Vector3(side*.9,.055,0.),.078,SEA)
	_box(Vector3(0,.05,-.11),Vector3(.12,.04,2.15),SEA)
	_batch("Turn south")
	space=_place(1061,95,-PI/2)
	for s in [-1,1]:
		_box(Vector3(1.08*s,1.42,0),Vector3(.18,2.84,.45),IRON,.62)
		for j in 8:
			_box(Vector3(1.08*s,.22+.35*j,.245),Vector3(.17,.14,.04),SUN,.25,.44)
	_point(Vector3(0,2.2,1.25),MINT,3.,5.)
	_batch("False wall")
	threshold=shutter(1062.5,95,1.96)
	gate=shutter(987,68,5.92)
	shelter_room=diner.build(self)
	shelter_room.position=F.world(HALL)
	cars=train.build(self)
	chair=preload("res://scripts/rescue_chair.gd").new().build(self)
	for i in BEDS.size()+1:
		var carpet=TIDE.new()
		var root=carpet.build(self,8204+i)
		root.position=F.world(BEDS[i] if i<BEDS.size() else Vector2(1054,95))
		root.rotation.y=[PI,PI,-PI/2,0.,0.,0.][i]
		if i<=1: root.scale.z=.8
		nodes.append(root)
		carpets.append(carpet)
	glass=load("res://scripts/barrier.gd").new()
	ward=glass.build(self)
	surge=load("res://scripts/backdraft.gd").new()
	rolling=surge.build(self)
	space=Transform3D.IDENTITY

func shutter(x,z,width):
	var door=Node3D.new()
	add_child(door)
	door.position=Vector3(x,0,z)
	# Separate pivot so the shutter can retract without changing collision.
	space=Transform3D.IDENTITY
	for j in 12:
		_box(Vector3(0,.124+j*.24,0),Vector3(.23,.23,width),_jitter(COBALT,.15),.52)
	for s in [-1.,1.]:
		_box(Vector3(s*.137,.37,0),Vector3(.06,.18,width),SUN,.34)
		_box(Vector3(s*.142,.61,0),Vector3(.06,.15,width),MINT,.22,.44)
	_batch("Shutter")
	get_child(-1).reparent(door,false)
	return door

func lane(x,z,angle,length,offset,ink):
	space=_place(x,z,angle)
	for s in [-1.,1.]:
		_box(Vector3(0,.026,s*offset),Vector3(length,.025,.44),ink,ENAMEL)
		_box(Vector3(0,.028,s*(offset-.36)),Vector3(length,.025,.073),SUN)
		_box(Vector3(0,.019,s*(offset-.98)),Vector3(length,.024,.17),IRON,.56)
		for j in 17:
			_box(Vector3(j*.5-4.,.038,s*(offset-.98)),Vector3(.18,.016,.16),STEEL,.5)
		for j in 3:
			for k in [-1,1]:
				_bar(Vector3(j*2.5-2.26,.052,s*offset),Vector3(j*2.5-2.55,.052,s*offset+k*.154),.043,MILK)
	_point(Vector3(0,3.,0),Color("ffdd96") if ink==PLUM else MINT,2.46,7.)

func draw_at(f):
	var step=f.step
	var t=f.g.time
	var pos=f.g.p
	gate.visible=step<=f.DOOR
	threshold.visible=step<f.CAST or step>=f.REST
	shelter_room.visible=step>=f.CARRY
	cars.visible=step>=f.LINK and step<f.REST
	if cars.visible:
		cars.position=Vector3(f.nose,0,93.82)
		train.animate(f.nose-985.,t)
	chair.visible=step in [f.HOLD,f.FLIP,f.RESCUE,f.CARRY]
	if chair.visible:
		chair.position=F.world(f.ELLE+Vector2(-.85,.27),.014)
		chair.rotation.y=-.55
		if step==f.FLIP:
			chair.position.y+=f.lift()*.77
			chair.rotation.z=.16*f.lift()
	for i in nodes.size():
		var frac=0.
		if i==BEDS.size():
			if step==f.WAVE: frac=1.-smoothstep(.5,4.,f.age)
		elif step>=f.CALL and step<=f.ESCORT and i>=f.cleared:
			frac=f.density if i==f.cleared else 1.
		var show=frac>0. and pos.distance_squared_to(Vector2(nodes[i].position.x,nodes[i].position.z))<600.
		nodes[i].visible=show
		if show: carpets[i].animate(t,frac)
	ward.visible=f.shell>0 and step<f.REST
	if ward.visible:
		ward.position=F.world(f.anchor)
		glass.animate(20.-f.shell,f.pulse)
	rolling.visible=step>=f.PANIC
	if rolling.visible:
		rolling.position=Vector3(f.front,0,95)
		surge.animate(t,.5+.5*f.pulse)
	if step>=f.REST:
		diner.set_weights(f.inventory.weights>0)
		var clock=ceili(f.g.remaining/3600.)
		if last_clock!=clock:
			diner.set_clock(f.g.remaining)
			last_clock=clock
