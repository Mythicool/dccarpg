extends "res://scripts/world.gd"
# An old steam main runs beside the service road. Coordinates are shared with
# floor.gd. Batch by bend to limit shadow draws and lights per GL surface.
const F=preload("res://scripts/floor.gd")
const LEAKS=[Vector2(81,-1.34),Vector2(96,1.34),Vector2(109.34,13),
	Vector2(106.66,27),Vector2(109.34,41),Vector2(129,1.34+56),
	Vector2(141,54.66),Vector2(171,57.34),Vector2(182,54.66)]
const COPPER=Color("b97243")
const TURQUOISE=Color("62fff9")
const RUST=Color("703b23")
const SOAP=Color("9ecfc6")

func setup()->void:
	rng.seed=2287355
	material.shader=STONE
	for i in range(12,22):
		var r:Rect2=F.ROOMS[i]
		_floor(r.position.x,r.position.y,r.size.x,r.size.y,
			Color("556568") if i<16 else Color("69757d") if i<19 else Color("75665b"))
		_batch("Paving %d"%i)
	_wall(40,4,8,PI/2,true)
	_grate(41,0,PI/2,7.9)
	_run(40,-4,30,0,"RETURN   /   04")
	_wall(70,4,30,PI,false)
	_braziers(46,-3.2,.78)
	_braziers(62,3.24,.78)
	_batch("Rat run")
	_run(70,-4,42,0,"EAST   /   05")
	_wall(104,4,34,PI,false)
	_wall(112,-4,8,-PI/2,false)
	_turn_mark(108,0,PI*.5)
	_batch("Steam main")
	_run(104,48,44,PI/2,"SOUTH   /   06")
	_wall(112,4,44,-PI/2,false)
	_batch("Condensers")
	_wall(100,48,4,0,true)
	_wall(112,48,4,0,true)
	_wall(100,64,16,PI/2,true)
	_wall(116,48,4,-PI/2,false)
	_wall(116,60,4,-PI/2,false)
	_wall(116,64,16,PI,false)
	_grate(108,48,0,7.9)
	_prop("rest",101.25,55.5,PI/2)
	_point(Vector3(103.4,2.35,55.6),SOAP,4.,6.4)
	_braziers(114.7,62.8,.86)
	_braziers(114.7,49.2,.8)
	_turn_mark(108,56,0.)
	_batch("Wash station")
	_run(116,52,30,0,"EAST   /   07")
	_wall(146,60,30,PI,false)
	_cross(146,true)
	_prop("graffiti",152,49.4)
	_point(Vector3(152,2.9,51),TURQUOISE,4.8,6.)
	for row in [[150,58.5,.4],[155,54.,-1.1],[157,59.,1.95],[153.8,61.7,2.6],[159,51.,.15]]:
		_prop("goat",row[0],row[1],row[2])
	_batch("Frost junction")
	_run(160,52,28,0,"EAST   /   08")
	_wall(188,60,28,PI,false)
	_cross(188,false)
	_turn_mark(195,56,PI*.5)
	_coal_bin_at(190,50)
	_batch("Last turn")
	_wall(191,83,19,PI/2,true,"iron")
	_wall(199,64,19,-PI/2,false)
	_grate(195,65,0,7.95)
	_braziers(191.8,70,.82)
	_braziers(198.3,78,.82)
	space=_place(195,73)
	for side in [-1,1]:
		_box(Vector3(0,.039,1.1*side),Vector3(6.5,.03,.08),EMBER,ENAMEL,.4)
	var warning=_print_panel("BOSS    /    STOP",Vector3(0,.074,0),.82,Color("ff9569"))
	warning.rotate_x(-PI/2)
	space=Transform3D.IDENTITY
	_wall(185,83,6,0,true)
	_wall(199,83,6,0,true)
	_wall(185,99,16,PI/2,true)
	_wall(205,83,16,-PI/2,false)
	_braziers(187,85)
	_point(Vector3(195,3.1,86),Color("88add9"),3.3,7.)
	_batch("The warning")
	var bridge=preload("res://scripts/drawbridge.gd").new()
	add_child(bridge)
	bridge.position=Vector3(195,0,99)
	bridge.setup()
	for at in LEAKS:
		var yaw=0. if at.y>4 and at.y<48 else PI/2
		_grate(at.x,at.y,yaw,4.85)
		space=_place(at.x,at.y,yaw)
		for side in [-1,1]:
			for j in 12:
				_box(Vector3((j-5.5)*.39,.046,.47*side),Vector3(.32,.045,.15),EMBER if j%2==0 else BLACK,.4,.35 if j%2==0 else 0.)
		_batch("Steam grate")

func _prop(kind:String,x:float,z:float,yaw:=.0):
	var item=preload("res://scripts/roadside.gd").new()
	add_child(item)
	item.transform=_place(x,z,yaw)
	item.setup(kind)

func _run(x:float,z:float,length:float,yaw:float,legend:String):
	_wall(x,z,length,yaw,true)
	space=_place(x,z,yaw)
	for h in [1.52,2.24]:
		_box(Vector3(length*.5,h,.4),Vector3(length,.28,.32),COPPER,.7)
		_box(Vector3(length*.5,h+.123,.56),Vector3(length,.047,.05),BRASS,.55)
	for k in range(1,int(length),3):
		for h in [1.52,2.24]:
			_box(Vector3(k,h,.4),Vector3(.14,.47,.55),IRON,.64)
			_box(Vector3(k,h,.69),Vector3(.073,.11,.062),BRASS,.73)
		_box(Vector3(k,.032,.83),Vector3(2.8,.024,.066),TURQUOISE,.5,.32)
		_box(Vector3(k,.032,7.18),Vector3(2.8,.024,.066),COPPER,.56,.32)
	for n in range(4,int(length),9):
		_box(Vector3(n,2.88,.42),Vector3(2.88,.26,.18),BLACK,.68)
		_box(Vector3(n,2.89,.529),Vector3(2.65,.14,.09),TURQUOISE,ENAMEL,1.52)
		_point(Vector3(n,2.53,1.35),TURQUOISE,3.6,6.6)
		_point(Vector3(n+3.,1.52,7.02),Color("ff8949"),2.5,5.8)
	var pos=Vector3(length*.5,1.79,.83)
	_box(pos,Vector3(4.7,1.24,.17),COPPER,.67)
	_box(pos+Vector3(0,0,.1),Vector3(4.54,1.06,.09),Color("142c32"),ENAMEL)
	_print_panel(legend,pos+Vector3(0,0,.16),.49,SOAP)
	space=Transform3D.IDENTITY
	_batch(legend)

func _turn_mark(x:float,z:float,angle:float):
	space=_place(x,z,-angle)
	_ring(2.3,2.43,.046,32,.014,OLD_GOLD,.6,.23)
	for j in [-1,1]:
		for k in [-1,1]:
			_bar(Vector3(j*.63-.51,.078,k*1.08),Vector3(j*.63+.46,.078,0),.135,BRASS,.32)
	space=Transform3D.IDENTITY

func _cross(x:float,east:bool):
	_wall(x,48,14,0,true)
	for z in [52,64]:
		_wall(x,z,4,PI/2,true)
		if east: _wall(x+14,z-4,4,-PI/2,false)
	if east: _wall(x+14,64,14,PI,false)
	else:
		_wall(x+14,48,16,-PI/2,false)
		for at in [x+3,x+14]: _wall(at,64,3,PI,false)
	_braziers(x+.92,62.9,.77)
	_braziers(x+13.,49.1,.77)

func _coal_bin_at(x:float,z:float):
	space=_place(x,z)
	_box(Vector3(0,.36,0),Vector3(2.2,.73,1.4),WOOD)
	for h in [.15,.7]:
		_box(Vector3(0,h,0),Vector3(2.26,.11,1.46),STEEL,.6)
	for i in 30:
		_drum(Vector3(rng.randf_range(-.92,.92),.72,rng.randf_range(-.51,.51)),.21,.125,rng.randf_range(.18,.42),5,BLACK,.45)
	space=Transform3D.IDENTITY
