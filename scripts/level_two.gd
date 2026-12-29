extends "res://scripts/world.gd"
const F=preload("res://scripts/floor.gd")
const PEARL=Color("c4c5c3")
const TANGERINE=Color("fa973c")
const COBALT=Color("224054")
var shelter
var sample
var beacon

func setup()->void:
	rng.seed=3031
	material.shader=STONE
	for i in range(36,41):
		var r:Rect2=F.ROOMS[i]
		tiles(r)
		_batch("Ivory ceramic %d"%i)
	blocks(700,98,10,PI/2,true)
	blocks(700,88,20,0,true)
	blocks(720,98,20,PI,false)
	for left in [720.,758.]:
		blocks(left,84,20,0,true)
		blocks(left+20,102,20,PI,false)
		for z in [88.,102.]: blocks(left,z,4,PI/2,true)
		for z in [84.,98.]: blocks(left+20,z,4,-PI/2,false)
		space=_place(left+10,93)
		for k in [3.8,4.15]: _ring(k,k+.087,.033,48,.016,COBALT,ENAMEL)
		for k in 12:
			var r=TAU*k/12.
			_bar(_spoke(r,4.3,.05),_spoke(r,4.58,.05),.09,TANGERINE)
		space=Transform3D.IDENTITY
		_batch("Crossing")
	for left in [740.,778.]:
		blocks(left,88,18,0,true)
		blocks(left+18,98,18,PI,false)
	for z in [88,95.5]: blocks(796,z,2.5,-PI/2,false)
	for i in 10:
		space=_place(704.+i*9.7,93.)
		_point(Vector3(0,4,0),Color("eeffff") if i%2==0 else Color("ffd9b0"),2.8,8.2)
		for s in [-1,1]:
			_box(Vector3(0,.036,s*3.87),Vector3(4.4,.023,.072),COBALT,ENAMEL)
			_box(Vector3(-2.55,.036,s*3.87),Vector3(.4,.025,.1),TANGERINE,ENAMEL)
	_batch("Guide marks")
	shelter=load("res://scripts/shelter.gd").new()
	shelter.position=Vector3(810,0,93)
	add_child(shelter)
	shelter.build()
	shelter.set_mail(false)
	beacon=_point(Vector3(794,2.5,93),MINT,5.,5.5)

func tiles(area:Rect2):
	var mid=area.get_center()
	_box(Vector3(mid.x,-.183,mid.y),Vector3(area.size.x,.3,area.size.y),COBALT)
	for x in int(area.size.x):
		for z in int(area.size.y):
			var a=Vector3(area.position.x+x+.007,.01,area.position.y+z+.007)
			var b=Vector3(.987,0,0)
			var c=Vector3(0,0,.987)
			_quad(a,a+c,a+c+b,a+b,_jitter(PEARL,.05),VINYL)
			if rng.randf()<.055:
				for i in 7:
					var p=a+Vector3(rng.randf(),.012,rng.randf())
					_drum(p,.052,.035,.005,6,Color("86745b"))

func blocks(x:float,z:float,w:float,yaw:float,high:bool):
	space=_place(x,z,yaw)
	var height=3.49 if high else .63
	_box(Vector3(.5*w,height*.5-.56,-.36),Vector3(w,height+1.,.64),Color("4d5252"))
	for row in (9 if high else 2):
		var y=row*.39+.19
		var off=0.
		while off<w-.01:
			var span=minf(w-off,.5 if off==0. and row%2 else 1.)
			_box(Vector3(off+span*.5,y,-.22),Vector3(span-.021,.367,.47),_jitter(Color("9c9f9e"),.13))
			off+=span
	_box(Vector3(w*.5,height+.07,-.28),Vector3(w,.125,.72),COBALT,.3)
	for j in range(1,int(w),3):
		_box(Vector3(j,.35,.04),Vector3(.28,.71,.23),COBALT,.38)
		if not high: continue
		_box(Vector3(j,2.91,.13),Vector3(1.67,.43,.29),COBALT,.36)
		_box(Vector3(j,2.9,.29),Vector3(1.48,.23,.05),MILK,ENAMEL,.82)
		var base=Vector3(j,2.35,.06)
		for k in 52:
			var v=base+Vector3(rng.randfn(.0,.46),-absf(rng.randfn(.0,.67)),rng.randf_range(0,.04))
			if v.x<.15 or v.x>w-.15 or v.y<.04: continue
			var radius=rng.randf_range(.031,.142)
			_box(v,Vector3(radius*1.7,radius,.12),_jitter(TANGERINE,.24),LINEN,.31)
		_point(base+Vector3(0,.18,.98),TANGERINE,3.,6.)
	_batch("Reinforced block")
