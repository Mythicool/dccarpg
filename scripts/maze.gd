extends "res://scripts/world.gd"
const F=preload("res://scripts/floor.gd")
const PURPLE=Color("bd79ff")
const PINK=Color("ff477e")
const SEA=Color("59f9ff")
const SLIDERS=[475.,489.,503.]
const SITE=Vector2(525,93)
var shutters=[]
var strips=[]
var redoubt
var barrier
var cart
var trailer
var floor_light

func setup()->void:
	rng.seed=260027
	material.shader=STONE
	# Milled lanes, traced in purple through the cutaway.
	for i in range(32,35):
		var r:Rect2=F.ROOMS[i]
		_floor(r.position.x,r.position.y,r.size.x,r.size.y,Color("544b6e") if i!=34 else Color("7e7b74"))
		_batch("Circuit %s"%i)
	_wall(460,100,14,PI/2,true,"iron")
	_wall(460,86,50,0,true,"iron")
	_wall(510,100,50,PI,false)
	_wall(510,79,36,0,true,"iron")
	for z in [86,107]: _wall(510,z,7,PI/2,true,"iron")
	for z in [79,96]: _wall(546,z,11,-PI/2,false)
	_wall(546,107,36,PI,false)
	_wall(546,90,20,0,true)
	_wall(566,96,20,PI,false)
	_wall(566,90,6,-PI/2,false)
	_batch("Vault")
	for side in [-1,1]:
		space=_place(485,93+side*6.53)
		_box(Vector3.ZERO,Vector3(49,.078,.082),PINK,ENAMEL,1.7)
		for j in 16:
			var x:float=j*3.-22.5
			_bar(Vector3(x,.056,-.7*side),Vector3(x+.57,.056,0),.13,PURPLE)
			_box(Vector3(x,.24,.33*side),Vector3(2.5,.12,.069),SEA,ENAMEL,1.2)
			if j%3==0: _point(Vector3(x,1.36,-.92*side),PURPLE if side<0 else PINK,5.3,7.8)
	space=Transform3D.IDENTITY
	_batch("Filaments")
	for i in SLIDERS.size():
		var x=SLIDERS[i]
		_grate(x,93,PI/2,13.75)
		_batch("Rail")
		# Recessed steel sliding wall, translated by gameplay. The low side
		# faces the camera so the runners stay visible.
		for s in [-1,1]:
			var h:=2.95 if s==-1 else .86
			_box(Vector3(0,h*.5,0),Vector3(.81,h,11.),IRON,.58)
			for j in 11:
				var z=j-5.
				_box(Vector3(0,h*.48,z),Vector3(.89,h*.93,.92),Color("292743"),.61)
				_box(Vector3(0,h+.031,z),Vector3(.73,.061,.91),PINK,ENAMEL,.95)
				for side in [-1,1]: _box(Vector3(.471*side,h*.54,z),Vector3(.045,h*.76,.068),PURPLE,ENAMEL,1.4)
			_batch("Shifting wall")
			shutters.append(get_child(-1))
	space=_place(SITE.x,SITE.y)
	for s in [-1,1]:
		_box(Vector3(2.29*s,.05,0),Vector3(.1,.032,4.61),SEA,ENAMEL,1.)
		_box(Vector3(0,.05,2.29*s),Vector3(4.61,.032,.1),SEA,ENAMEL,1.)
		_box(Vector3(0,.046,10.4*s),Vector3(29.,.038,.112),PURPLE,ENAMEL,.72)
	for r in [6.,6.35,9.7]:
		_ring(r,r+.12,.047,80,.011,PURPLE,ENAMEL,.63)
	for i in 12:
		var v=_spoke(TAU*i/12.,11.,2.7)
		_point(v,SEA if i%3==1 else PURPLE,5.8,8.2)
		_drum(Vector3(v.x,.023,v.z),.39,.46,.07,8,BLACK,.7)
		_drum(Vector3(v.x,.08,v.z),.32,.25,.036,8,PURPLE,ENAMEL,1.3)
	space=Transform3D.IDENTITY
	_batch("Central floor")
	redoubt=load("res://scripts/speedbump.gd").new()
	add_child(redoubt)
	redoubt.position=F.world(SITE)
	redoubt.build()
	redoubt.set_stage(0)
	for i in 3:
		var piece=redoubt.make_strip()
		piece.position=Vector3(469.+14.*i,.06,93)
		add_child(piece)
		piece.hide()
		strips.append(piece)
	grocery_cart()
	build_ramp()
	floor_light=_point(F.world(SITE,3.),SEA,6.,9.)
	slide(0.,0.)

func grocery_cart():
	var wire=Color("bec6bc")
	for side in [-1,1]:
		for x in [-.5,.5]:
			_box(Vector3(x,.103,side*.32),Vector3(.178,.19,.106),BLACK)
			_bar(Vector3(x,.18,side*.32),Vector3(x,.42,side*.32),.055,wire,.71)
		_bar(Vector3(-.45,.41,side*.32),Vector3(-.72,1.22,side*.32),.065,wire,.72)
		for h in 6:
			var y=.48+h*.113
			_bar(Vector3(-.56,y,.32*side),Vector3(.6,y,.32*side),.021,wire,.64)
		for i in 12:
			var x=-.56+i*.105
			_bar(Vector3(x,.47,.32*side),Vector3(x,1.05,.32*side),.022,wire,.67)
	for h in 6:
		for x in [-.56,.6]:
			_bar(Vector3(x,.48+h*.113,-.32),Vector3(x,.48+h*.113,.32),.025,wire,.72)
	_bar(Vector3(-.71,1.22,-.35),Vector3(-.71,1.22,.35),.09,CLOTH)
	_box(Vector3(0,.52,0),Vector3(1.11,.07,.63),STEEL,.58)
	for i in 9:
		_drum(Vector3(rng.randf_range(-.4,.42),.55,rng.randf_range(-.21,.18)),.16,.10,rng.randf_range(.29,.66),7,[CHALK,TEAL,CLOTH][i%3])
	_batch("Uninvited")
	cart=get_child(-1)
	cart.position=Vector3(520,0,94)

func build_ramp():
	space=_place(546,93)
	for side in [-1,1]:
		_box(Vector3(0,1.9,side*2.88),Vector3(.86,3.8,.48),OLD_GOLD,.72)
		_box(Vector3(.52,1.85,side*2.8),Vector3(.16,3.7,.17),SEA,ENAMEL,1.1)
		for i in 10:
			_box(Vector3(i*1.98+.91,.043,side*2.35),Vector3(1.71,.027,.112),SEA,ENAMEL,.71)
		_point(Vector3(11,2.,2.31*side),SEA,4.1,6.)
	_box(Vector3(0,3.74,0),Vector3(.91,.44,6.2),IRON,.68)
	for i in 15:
		_box(Vector3(i*1.22+.9,.032,0),Vector3(.055,.018,4.4),STEEL,.61)
	space=_place(565.5,93,-PI/2)
	_box(Vector3(0,1.76,0),Vector3(4.56,3.57,.64),IRON,.63)
	for s in [-1,1]:
		_box(Vector3(1.1*s,1.67,.35),Vector3(2.11,3.18,.086),Color("437371"),.53)
		_box(Vector3(.14*s,1.57,.44),Vector3(.081,2.8,.08),SEA,ENAMEL,.9)
	_print_panel("FLOOR   02",Vector3(0,3.21,.5),.46,MILK)
	_point(Vector3(0,3.,1.92),SEA,5.,6.)
	_batch("Stairwell ramp")
	for i in 18:
		_box(Vector3(0,1.77,i*.3-2.55),Vector3(.081,3.6,.055),PINK,ENAMEL,1.38)
	for i in 10:
		_box(Vector3(0,.2+i*.35,0),Vector3(.071,.042,5.62),Color("ff112e"),ENAMEL,1.19)
	_batch("Force field")
	barrier=get_child(-1)
	barrier.position=Vector3(546,0,93)

func shift(i:int,t:float)->float:
	return sin(t*.87+i*1.7)*3.65

func slide(t:float,open:float):
	for i in SLIDERS.size():
		for j in 2:
			var s=-1 if j==0 else 1
			shutters[2*i+j].position=Vector3(SLIDERS[i],0,93+shift(i,t)+s*(7.35+open*11.))
			shutters[2*i+j].visible=open<.99
	floor_light.light_energy=3.4+1.6*sin(t*4.)

func boarding():
	if trailer: return
	trailer=load("res://scripts/trailer.gd").new()
	trailer.position=Vector3(588,0,93)
	add_child(trailer)
	trailer.build()
