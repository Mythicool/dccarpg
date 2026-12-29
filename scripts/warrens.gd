extends "res://scripts/world.gd"
# Chapters 23–25. The three practice floors get distinct light and tracks.
const F=preload("res://scripts/floor.gd")
const PAINT=Color("8ffddc")
var signs=[]
var gym
var rack
var held
var weights=[]
var rats=[]
var assembled=false

func setup() -> void:
	rng.seed=235077
	material.shader=STONE
	for i in range(22,30):
		var r:Rect2=F.ROOMS[i]
		_floor(r.position.x,r.position.y,r.size.x,r.size.y,
			[Color("72776c"),Color("68665a"),Color("886449"),Color("695c55"),
			Color("776870"),Color("485e54"),Color("42685f"),Color("5c646c")][i-22])
		_batch("Paving %d"%i)
	_wall(240,61,10,PI/2,true)
	_wall(240,51,28,0,true,"rot")
	_wall(268,61,28,PI,false)
	_board(247,51,"STAIRS   ◀")
	_board(263,51,"CAMP   ◀")
	_braziers(241.4,52,.9)
	_braziers(256,60,.85)
	_batch("Directions")
	_wall(268,49,14,0,true,"rot")
	_wall(282,63,14,PI,false)
	for z in [51,63]: _wall(268,z,2,PI/2,true)
	for z in [49,61]: _wall(282,z,2,-PI/2,false)
	_point(Vector3(276,3,54),Color("90bff1"),5.,8.8)
	for i in 4:
		var p=Vector2(273+rng.randf_range(-2,4),55+rng.randf_range(-3,4))
		_remains(p.x,p.y,rng.randf_range(-PI,PI))
		for j in 9:
			space=_place(p.x+rng.randf_range(-1,1),p.y+rng.randf_range(-1,1),rng.randf_range(-.7,.7))
			_box(Vector3(0,.031,0),Vector3(rng.randf_range(.08,.46),.017,.079),[MILK,TEAL,CLOTH][i%3],LINEN)
	space=Transform3D.IDENTITY
	_braziers(280,50,.84)
	_batch("Rags and bone")
	_wall(282,47,22,0,true,"green")
	_wall(304,47,18,-PI/2,false)
	for z in [49,65]: _wall(282,z,2,PI/2,true)
	_wall(296,65,14,PI,false)
	_pit(293,56,Color("ffa353"),1)
	_wall(296,85,20,PI/2,true,"iron")
	_wall(304,65,20,-PI/2,false)
	for z in [66,76,84]: _grate(300,z,0,7.88)
	_braziers(297,71,.88)
	_braziers(303,79,.85)
	_batch("South descent")
	_wall(292,101,16,PI/2,true,"iron")
	_wall(292,85,4,0,true,"iron")
	_wall(304,85,8,0,true,"iron")
	_wall(312,101,20,PI,false)
	for z in [85,97]: _wall(312,z,4,-PI/2,false)
	_pit(302,93,Color("f68679"),2)
	_wall(312,89,14,0,true,"rot")
	_wall(326,97,14,PI,false)
	_braziers(318,96,.82)
	_wall(326,84,22,0,true,"rot")
	for z in [89,102]: _wall(326,z,5,PI/2,true,"rot")
	_wall(348,102,22,PI,false)
	for z in [84,96]: _wall(348,z,6,-PI/2,false)
	_pit(337,93,PAINT,3)
	_wall(348,90,14,0,true,"iron")
	_wall(362,96,14,PI,false)
	_grate(350,93,PI/2,5.86)
	_point(Vector3(355,2.3,91),Color("c8efff"),4.,7.)
	_batch("Glass approach")
	build_gym()

func _board(x:float,z:float,s:String):
	space=_place(x,z)
	_box(Vector3(0,1.77,.66),Vector3(5.65,1.67,.12),IRON,.5)
	_box(Vector3(0,1.77,.74),Vector3(5.54,1.55,.065),Color("163539"),ENAMEL)
	for h in [1.12,2.42]: _box(Vector3(0,h,.79),Vector3(5.31,.04,.042),PAINT,ENAMEL,.49)
	var original=_print_panel(s,Vector3(0,1.8,.82),.71,PAINT)
	_point(Vector3(0,2.7,2.2),PAINT,3.7,6.)
	_batch("Signboard")
	space=_place(x,z)
	for i in 11:
		var t:=Vector3(-2.22+i*.437,1.48+rng.randf_range(-.19,.09),.83)
		_bar(t,t+Vector3(.58,rng.randf_range(.56,.86),0),.26,BLACK)
		_bar(t,t+Vector3(0,-rng.randf_range(.06,.42),0),.044,BLACK)
	var paint=_print_panel("DEAD   END",Vector3(0,1.8,1.05),.65,Color("ff9647"))
	paint.rotation.z=.067
	_batch("Paint")
	signs.append([original,paint,get_child(-1)])
	mark(signs.size()-1,false)

func mark(i:int,covered:=true):
	signs[i][0].visible=not covered
	signs[i][1].visible=covered
	signs[i][2].visible=covered

func _pit(x:float,z:float,col:Color,count:int):
	space=_place(x,z)
	for r in [3.52,3.8,6.1]:
		_ring(r,r+.08,.03,48,.012,col,.36,.23)
	for j in count:
		var t=Vector3((j-(count-1)*.5)*.77,.039,0)
		_bar(t+Vector3(-.42,0,1.19),t+Vector3(.42,0,-1.19),.11,col)
	for k in 10:
		var angle=rng.randf_range(-PI,PI)
		var base=space
		space*=_place(cos(angle)*5.2,sin(angle)*5.2,-angle)
		for j in 3:
			var toe=Vector3(.4,.023,(j-1)*.126)
			_bar(toe,toe+Vector3(.39,0,(j-1)*.069),.041,BLACK)
		space=base
	_point(Vector3(0,3,0),col,3.3,9.)
	space=Transform3D.IDENTITY
	for k in [-1,1]:
		_braziers(x+k*7.,z-6.9,.88)
		_point(Vector3(x+k*6,1.7,z+6),col,4.8,8.3)
	_batch("Claw marks %d"%count)

func build_gym():
	# Oak strips. The gym kit sits inside this shell.
	_box(Vector3(375,-.155,93),Vector3(26,.266,20),BLACK)
	for j in 64:
		var x=362.
		while x<388.:
			var length=minf(388.-x,rng.randf_range(1.35,4.1))
			var a=Vector3(x,.005,83+j*.3125)
			var v=Vector3.RIGHT*(length-.009)
			var w=Vector3.BACK*.305
			_quad(a,a+w,a+v+w,a+v,_jitter(Color("ae8055"),.13),VINYL)
			x+=length
	_wall(362,83,26,0,true,"iron")
	_wall(388,103,26,PI,false)
	_wall(388,83,20,-PI/2,false)
	for z in [90.5,103.]: _wall(362,z,7.5,PI/2,true,"iron")
	_batch("Parquet")
	gym=load("res://scripts/gym.gd").new()
	add_child(gym)
	gym.position=Vector3(362,0,93)
	gym.build()
	rack=preload("res://scripts/impact_rack.gd").new()
	add_child(rack)
	rack.position=Vector3(383,0,89)
	rack.build()
	held=gym.make_barbell()
	add_child(held)
	held.hide()

func throw_weight(target:Vector2):
	var weight=Node3D.new()
	add_child(weight)
	# Tumbling iron plate with inset rim and a glowing hub.
	var mesh=CylinderMesh.new()
	mesh.top_radius=.54
	mesh.bottom_radius=.54
	mesh.height=.2
	mesh.radial_segments=16
	var rim=TorusMesh.new()
	rim.inner_radius=.79
	rim.outer_radius=1.06
	rim.rings=18
	rim.ring_segments=6
	var iron=StandardMaterial3D.new()
	iron.albedo_color=IRON
	iron.metallic=.69
	var fire=StandardMaterial3D.new()
	fire.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color=EMBER
	for h in [0.,-.102,.102]:
		var part=MeshInstance3D.new()
		part.mesh=mesh if h==0 else rim
		part.material_override=iron if h==0 else fire
		part.position.y=h
		weight.add_child(part)
	weight.position=F.world(target,7.)+Vector3(9.,0,-5.)
	weights.append([weight,target,weight.position])

func guild():
	if assembled: return
	assembled=true
	_floor(410,83,20,20,Color("886a4f"))
	_wall(410,83,20,0,true,"iron")
	_wall(410,103,20,PI/2,true,"iron")
	_wall(430,83,20,-PI/2,false)
	_wall(430,103,20,PI,false)
	space=_place(420,93)
	_box(Vector3(0,.021,0),Vector3(12,.027,14),Color("6a2533"),LINEN)
	for s in [-1,1]:
		_box(Vector3(5.73*s,.043,0),Vector3(.064,.012,13.54),BRASS,.59)
		_box(Vector3(0,.043,6.71*s),Vector3(11.5,.012,.067),BRASS,.59)
	for r in [3.4,3.72]: _ring(r,r+.112,.054,56,.01,OLD_GOLD,.6,.14)
	_print_panel("TRAINING   GUILD",Vector3(0,2.42,-9.31),.63,CHALK)
	for s in [-1,1]:
		space=_place(420+6*s,83.85)
		for j in 5:
			_box(Vector3(0,j*.61+.22,0),Vector3(5.2,.07,.82),WOOD)
			for i in 24:
				var h=rng.randf_range(.28,.54)
				_box(Vector3((i-11.5)*.207,j*.61+.26+h*.5,0),Vector3(.19,h,.62),[CLOTH,OAK,TEAL,WOOD][rng.randi_range(0,3)],LINEN)
		_braziers(420+4*s,88,.98)
		_braziers(420+7*s,99,.85)
		_table(420+6*s,94,-PI/2,4.2)
		for i in 5:
			_drum(Vector3(i*.67-1.34,.914,0),.23,.21,.13,9,OLD_GOLD,.65)
	_table(420,86,0,5.4)
	for j in 6:
		_box(Vector3(-1.7,.931+j*.087,0),Vector3(.69,.083,.44),[TEAL,CLOTH,WOOD][j%3],LINEN)
	for i in 3:
		_box(Vector3(i*.76-.52,.923,0),Vector3(.62,.035,.63),CHALK,LINEN)
	_point(Vector3(0,2.7,1.6),MINT,4.,7.)
	space=Transform3D.IDENTITY
	_point(Vector3(420,3,94),BRASS,5.,9.)
	_batch("Training guild")
