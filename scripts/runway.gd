extends "res://scripts/level_two.gd"
## The old west door, a long sightline and fifteen nests around the final approach.
const Tow=preload("res://scripts/tow.gd")
const Rig=preload("res://scripts/gravity_rack.gd")
const Well=preload("res://scripts/sink.gd")
const MARINE=Color("16464b")
const WINE=Color("692e34")
const INK=Color("232235")
const BLUE=Color("59d8dc")
const HONEY=Color("ffb345")
# Keep the last nests intact for the cleanup when Meadow Lark arrives.
const BROKEN=12
var tow=Tow.new()
var rack=Rig.new()
var sink=Well.new()
var clutch=[]
var grubs=[]
var swarms=[]
var slick=[]
var bola
var fired:=false
var wait_swarm
var wait_bed
var east_gate

func setup_chase(e):
	rng.seed=40140
	material.shader=STONE
	add_child(tow)
	tow.setup()
	tow.rack.add_child(rack)
	rack.setup()
	rack.set_spent(e.spent())
	add_child(sink)
	sink.position=F.world(e.HOLE)
	sink.setup()
	for i in 22:
		var x=1120.+10.*i
		var n=8. if i==21 else 10.
		var tint=MARINE if i<8 else WINE if i<16 else INK
		tiles(Rect2(x,89.,n,12.))
		space=_place(x,89.)
		bay(n,tint,i)
		_batch("Hall %02d"%i)
	chamber()
	for i in 15:
		var mound=sink.mound()
		add_child(mound)
		mound.position=Vector3(1275.+4.2*i,.04,95.+(4.2 if i%2 else -4.2))
		mound.rotation.y=i*1.56
		clutch.append(mound)
	if e.ruptured:
		hatch()
		for i in range(4,BROKEN):
			if e.state>e.BREACH or e.g.p.x>clutch[i].position.x+4.: sink.rupture(clutch[i])
		sink.tick(5.)
	for i in 3:
		var at=e.BANDS[i]
		var group=preload("res://scripts/tide.gd").new()
		var many=group.build(self,4041+i)
		many.position=F.world(at)
		many.scale=Vector3(.64,.8,.54)
		swarms.append([group,many])
		var grub=preload("res://scripts/scavengers.gd").new()
		add_child(grub)
		grub.setup("grub",true)
		grub.position=F.world(at+Vector2(-2.,1.1 if i!=1 else -1.1))
		grub.rotation.y=-PI*.5
		grubs.append(grub)
		space=_place(at.x,at.y)
		for side in [-1.,1.]:
			_box(Vector3(0,.058,side*3.05),Vector3(8.,.025,.13),WINE)
			for j in 11:
				_box(Vector3((j-5)*.74,.08,side*3.05),Vector3(.32,.02,.12),HONEY,.18,.4)
		_batch("Swarm warning")
	wait_swarm=preload("res://scripts/tide.gd").new()
	wait_bed=wait_swarm.build(self,4040)
	wait_bed.position=Vector3(1054.,0.,95.)
	chain()
	oil_trail()

func bay(span:float,tint:Color,i:int):
	var x=span*.5
	var light=BLUE if i<8 else HONEY if i<16 else Color("d593ff")
	_box(Vector3(x,1.4,-.28),Vector3(span,3.25,.56),IRON,.42)
	_box(Vector3(x,.18,12.18),Vector3(span,.62,.37),tint,.46)
	for j in 4:
		var w=span/4.
		var dx=(.5+j)*w
		_box(Vector3(dx,1.52,.04),Vector3(w-.048,2.79,.115),_jitter(tint,.21),.32)
		for h in [.48,2.33]:
			for s in 4:
				_box(Vector3(dx,h+s*.105,.126),Vector3(w*.66,.053,.068),IRON,.46)
		_box(Vector3(dx,.055,11.6),Vector3(w-.2,.2,.18),STEEL,.46)
		for s in [-1.,1.]:
			_bar(Vector3(dx-.39,.057,6.+s*.52),Vector3(dx+.17,.057,6.),.064,Color("6d7e7e"))
	for k in [0.,span-.24]:
		_box(Vector3(k+.12,1.69,.2),Vector3(.24,3.4,.34),STEEL,.68)
		for j in 6: _box(Vector3(k+.12,.27+j*.38,.38),Vector3(.19,.15,.032),HONEY,.26)
	for z in [.92,11.08]:
		_box(Vector3(x,.036,z),Vector3(span,.023,.9),tint,ENAMEL)
		for d in [-.44,.44]: _box(Vector3(x,.052,z+d),Vector3(span,.025,.086),light,.27,.16)
		for k in 15:
			_box(Vector3((k+.5)*span/15.,.049,z),Vector3(.22,.022,.53),IRON,.43)
	_box(Vector3(x,1.64,.18),Vector3(4.45,.83,.17),INK,.51)
	_print_panel("03     ▼     %03d m"%roundi(236.-10.*i-x),Vector3(x,1.65,.276),.41,light)
	_box(Vector3(x,3.05,.21),Vector3(4.64,.12,.32),light,.18,.88)
	_point(Vector3(x,2.86,1.27),light,3.6,7.3)

func chamber():
	# Separate floor slabs leave the dark shaft open under the model.
	for r in [Rect2(1338,82,14,26),Rect2(1360,82,14,26),Rect2(1352,82,8,9),Rect2(1352,99,8,9)]:
		tiles(r)
		_batch("Landing")
	space=_place(1356.,95.)
	for side in [-1.,1.]:
		_box(Vector3(3.55*side,-.14,0.),Vector3(.9,.3,8.),IRON)
		_box(Vector3(0.,-.14,3.55*side),Vector3(6.2,.3,.9),IRON)
		for i in 12:
			_box(Vector3(.66*i-3.6,.023,side*3.69),Vector3(.55,.032,.38),BRASS if i%2 else BLACK)
	_ring(4.3,4.5,.041,72,.019,INK)
	_ring(4.51,4.56,.048,72,.0,BRASS)
	for i in 32:
		var a=i*TAU/32
		_bar(_spoke(a,4.68,.074),_spoke(a,5.3 if i%4==0 else 4.94,.074),.066,WINE)
	_batch("Descent marks")
	blocks(1338.,82.,36.,0.,true)
	blocks(1374.,108.,36.,PI,false)
	blocks(1374.,82.,8.,-PI*.5,false)
	blocks(1374.,90.,10.,-PI*.5,false)
	east_gate=get_child(-1)
	blocks(1374.,100.,8.,-PI*.5,false)
	for z in [89.,108.]: blocks(1338.,z,7.,PI*.5,true)
	for side in [-1.,1.]:
		for i in 3:
			space=_place(1342.+i*12.5,95.+side*9.25)
			_drum(Vector3.ZERO,1.2,.75,.55,8,IRON,.57)
			_drum(Vector3.UP*.55,.68,.5,2.3,8,MARINE,.5)
			for h in [.55,2.21,2.78]: _drum(Vector3.UP*h,.86,.81,.13,8,BRASS,.61)
			_drum(Vector3.UP*2.95,.48,.42,.7,8,BLUE,.19,.8)
			_point(Vector3.UP*3.4,BLUE,4.,8.)
	_batch("Six lanterns")

func chain():
	for i in 12:
		var v=Vector3((i-5.5)*.16,0,0)
		_box(v,Vector3(.19,.084,.065) if i%2 else Vector3(.19,.054,.11),BRASS if i%2 else STEEL,.68)
	for s in [-1.,1.]:
		_drum(Vector3(s,-.16,0),.15,.23,.17,8,INK,.35)
		_drum(Vector3(s,.01,0),.23,.14,.18,8,BRASS,.43)
	_batch("Bola")
	bola=get_child(-1)

func oil_trail():
	for i in 17:
		var x=1334.+i
		space=_place(x,95.+sin(i*.66)*.28)
		for j in 9:
			var p=Vector3(rng.randf_range(-.52,.52),.064+rng.randf_range(0.,.009),rng.randfn(0.,1.05))
			var radius=rng.randf_range(.24,1.18)
			_drum(p,radius,radius,.008,12,INK.lerp(Color("17505b"),rng.randf()*.44),.51)
			_bar(p+Vector3(-radius*.6,.021,0),p+Vector3(radius*.06,.022,.11),.025,Color("756d96"),.65)
		_batch("Goblin oil")
		slick.append(get_child(-1))

func hatch():
	fired=true
	for i in 4: sink.rupture(clutch[i])

func draw_at(e,dt:float):
	var old=e.f.world
	var t=e.g.time
	var pos=e.g.p
	var s=e.state
	old.threshold.visible=not (s in [e.OPEN,e.WATCH] and e.age<.48)
	old.diner.set_weights(e.f.inventory.weights>0)
	old.diner.set_clock(e.g.remaining)
	wait_bed.visible=s==e.WATCH
	if wait_bed.visible: wait_swarm.animate(t,1.-smoothstep(RETURN_SECONDS-2.,RETURN_SECONDS-.4,e.age))
	tow.visible=s>=e.READY and not e.lost_bike()
	if tow.visible:
		var yaw=PI*.5
		if s<=e.OPEN:
			tow.position=Vector3(1067.7-(2.9*e.age if s==e.OPEN else 0.),0.,94.1)
			yaw=-PI*.5
		elif s==e.CRASH:
			var u=minf(e.age/1.3,1.)
			var roll=e.bail_from.lerp(e.HOLE+Vector2(2.8,0.),u)
			var fall=clampf((roll.x-1353.)/5.8,0.,1.)
			tow.position=F.world(roll,-6.*fall*fall)
			tow.rotation.x=1.29*smoothstep(.0,1.,fall)
		else:
			tow.position=F.world(pos)
			yaw+=e.turn*.18
		tow.rotation.y=yaw
		tow.tick(dt,e.speed,e.heat,e.turn)
		rack.tick(dt)
	bola.visible=s==e.BROOD and e.chain and not fired and e.age<1.6
	if bola.visible:
		bola.position=F.world(pos-Vector2(5.+e.age*11.,0.),.44+1.44*sin(e.age*PI/1.6))
		bola.rotation.y=t*16.
	for i in slick.size(): slick[i].visible=e.oil and (s>=e.CRASH or pos.x>1334.+i)
	for i in grubs.size():
		var band=e.BANDS[i]
		var vis=s>=e.UNO and s<e.LURE and pos.x-band.x<12. and absf(pos.x-band.x)<26.
		grubs[i].visible=vis
		swarms[i][1].visible=vis
		if vis:
			var left=1.-smoothstep(7.,12.,pos.x-band.x)
			grubs[i].pose(t,.56,.4+.4*sin(t*4.),0.,0.,1.-left)
			swarms[i][0].animate(t,left)
	if fired and s<e.LURE:
		for i in range(4,BROKEN):
			if pos.x>clutch[i].position.x+4.: sink.rupture(clutch[i])
	sink.tick(dt)
	pressure(e)

const RETURN_SECONDS=90.
func pressure(e):
	var front=e.f.world.rolling
	front.visible=e.visible_threat()
	if not front.visible: return
	var x=1061.8
	var y=95.
	var size=1.
	if e.state==e.WATCH:
		x-=maxf(0.,RETURN_SECONDS-e.age)*4.3
	elif e.mounted():
		x=e.g.p.x-e.gap
		y=95.+sin(e.g.time*1.2)*.83
		if e.ruptured: x=minf(x,1320.)
	elif e.state in [e.CRASH,e.LURE]: x=1320.+e.age*.47
	elif e.state in [e.CAST,e.FUSE]:
		x=1323.+(1.-pow(e.delay/10.,.68))*30.6
	elif e.state==e.FALL:
		x=1353.6+minf(3.2,e.age*3.3)
		size=1.-smoothstep(.4,1.4,e.age)
	e.surge=Vector2(x,y)
	front.position=F.world(e.surge,-(1.-size)*3.)
	front.scale=Vector3.ONE*maxf(.02,size)
	e.f.world.surge.animate(e.g.time,.8+.2*sin(e.g.time*4.))
