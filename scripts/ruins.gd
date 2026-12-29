extends "res://scripts/level_two.gd"
# The only route to the east passage is through the broken double doors.
const COPPER=Color("b66940")
const SOOT=Color("312832")

func setup()->void:
	rng.seed=3501
	material.shader=STONE
	for n in [48,49,50]:
		tiles(F.ROOMS[n])
		_batch("Still floor %d"%n)
	blocks(917,78,20,PI/2,true)
	blocks(917,58,28,0,true)
	blocks(927,78,10,PI,false)
	blocks(945,78,11,PI,false)
	blocks(945,58,7,-PI/2,false)
	blocks(945,71,7,-PI/2,false)
	blocks(927,82,4,PI/2,true)
	blocks(934,78,4,-PI/2,false)
	blocks(945,65,42,0,true)
	blocks(987,71,20,PI,false)
	blocks(959,71,14,PI,false)
	for x in range(947,987,6):
		space=_place(x,68)
		for z in [-2.32,2.32]:
			_box(Vector3(0,.034,z),Vector3(5.92,.03,.16),TEAL,ENAMEL)
			for signum in [-1,1]:
				_bar(Vector3(.5,.048,z),Vector3(-.08,.048,z+.4*signum),.084,MINT)
		_point(Vector3(0,3.8,0),MINT,2.,6.)
		_batch("Guild trail")
	# Blast scar fans out from the feed pipes. Keep its debris close to floor height.
	space=_place(931,69)
	for i in 130:
		var a=rng.randf_range(0.,TAU)
		var rad=rng.randf_range(.5,9.)
		var v=_spoke(a,rad,.027+randf()*.009)
		_drum(v,randf_range(.2,1.68),randf_range(.15,1.15),.003,9,_jitter(SOOT,.32))
		if i%4==0: _torch(v,.44,0.)
	for i in 100:
		var v=_spoke(i*2.4,rng.randf_range(2.,9.),.09)
		_box(v,Vector3(.18+randf()*.36,.09+randf()*.16,.21),_jitter(STONE_BLUE,.44))
	_point(Vector3(0,3.3,0),EMBER,5.,9.)
	_point(Vector3(5,3,4),MINT,2.5,8.)
	_batch("Scorched ceramic")
	# A surprisingly small copper still and a collapsed retaining cage.
	space=_place(926,65,-.37)
	for x in [-1.1,1.1]:
		var v=Vector3(x,0,0)
		_drum(v,1.,.95,.27,18,IRON,.52)
		_drum(v+Vector3.UP*.26,.92,.86,1.18,24,COPPER,.56)
		_drum(v+Vector3.UP*1.44,.86,.26,.62,24,COPPER,.53)
		_drum(v+Vector3.UP*2.06,.22,.22,.77,14,BRASS,.6)
		for y in [.43,1.36]:
			_drum(v+Vector3.UP*y,.95,.95,.12,24,IRON,.6)
			for i in 16:
				_box(v+_spoke(i*PI/8.,.95,y+.065),Vector3.ONE*.078,BRASS,.7)
	_bar(Vector3(-1.1,2.74,0),Vector3(1.1,2.74,0),.21,COPPER)
	var prev=Vector3(1.1,2.74,0)
	for n in 81:
		var v=Vector3(3,2.4-n*.026,0)+_spoke(n*.39,.56)
		_bar(prev,v,.108,COPPER)
		prev=v
	_point(Vector3(-1,3,2),Color("ffb357"),3.4,7.)
	_batch("Reflux")
	space=_place(938,62,.36)
	_box(Vector3(0,.14,0),Vector3(4,.24,2.1),IRON,.68)
	for x in range(-6,7):
		for side in [-1,1]:
			_bar(Vector3(x*.31,.2,side),Vector3(x*.31+.4,1.64,side),.082,STEEL)
	for z in [-1,1]: _box(Vector3(.4,1.64,z),Vector3(4,.11,.12),IRON)
	_point(Vector3(0,2.5,1.5),MINT,2.75,6.)
	_batch("Twisted cage")
	space=_place(936,70,.45)
	_box(Vector3(0,.31,0),Vector3(2.8,.54,1.72),WOOD)
	_box(Vector3(0,.6,0),Vector3(2.9,.12,1.81),BRASS,.4)
	_box(Vector3(0,.68,0),Vector3(2.5,.04,1.51),CHALK)
	for n in 9:
		_box(Vector3(n*.24-1.,.71,.2*cos(n)),Vector3(.19,.026,.55),TEAL)
	_point(Vector3(0,2,0),MINT,2.,5.)
	_batch("Survey table")
	space=Transform3D.IDENTITY
	var guild=load("res://scripts/archive.gd").new()
	add_child(guild)
	guild.position=Vector3(997,0,68)
	guild.build()
