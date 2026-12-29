extends RefCounted
## Six timber carts. Local +X is forward. The chapter owns the two progress
## values, so a restored farewell never depends on the previous frame.
const Geo=preload("res://scripts/world.gd")
const SIDES=[-1.,1.]
const RADIUS=.44
const RAIL=[Color("bf4334"),Color("3688b6"),Color("e39d3d"),Color("41936a"),Color("985485"),Color("596980")]
const SKIN=[Color("f6be93"),Color("a75e42"),Color("e6a070"),Color("83533c"),Color("edb38b"),Color("cc865e"),Color("f5cfad")]
const HAIR=[Color("e5d8bc"),Color("797170"),Color("c6c7c2"),Color("4b3730"),Color("ddb893"),Color("aaa499"),Color("514744")]
const HEMP=Color("563c2d")
const ASH=Color("dca664")
const LINING=Color("f4d8a1")
const INK=Color("241e27")
var carts:Array[Geo]=[]
var passengers:Array[MeshInstance3D]=[]
var axles:Array[MeshInstance3D]=[]
var _root:Node3D

func build(parent:Node3D)->Node3D:
	if is_instance_valid(_root): return _root
	_root=Node3D.new()
	_root.name="Meadow Lark"
	parent.add_child(_root)
	carts.clear()
	passengers.clear()
	axles.clear()
	var contact:=_contact_mesh()
	for i in 6:
		var cart:=Geo.new()
		cart.set_process(false)
		cart.name="Cart %d"%(i+1)
		cart.material.shader=Geo.STONE
		cart.rng.seed=4100+i
		_root.add_child(cart)
		carts.append(cart)
		_bed(cart,RAIL[i])
		var shade:=MeshInstance3D.new()
		shade.name="Wheel contact"
		shade.mesh=contact
		shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cart.add_child(shade)
		for s:float in SIDES:
			var pair:MeshInstance3D
			if axles.is_empty():
				_axle(cart)
				pair=cart.get_child(-1)
			else:
				pair=axles[0].duplicate()
				cart.add_child(pair)
			pair.name="Rear axle" if s<0. else "Front axle"
			pair.position=Vector3(.92*s,RADIUS+.014,0)
			axles.append(pair)
		for j in 6:
			_resident(cart,i*6+j,RAIL[i])
			var seat:MeshInstance3D=cart.get_child(-1)
			seat.position=Vector3((floori(j*.5)-1)*.865-.053,.544,SIDES[j%2]*.333)
			passengers.append(seat)
	update(0.,0.)
	return _root

func update(arrival:float,departure:float)->void:
	var run:=-19.*(1.-clampf(arrival,0.,1.))+15.4*clampf(departure,0.,1.)
	for i in carts.size():
		var cart:=carts[i]
		var x:=1350.-4.4*floori(i*.5)+run
		var side:float=SIDES[i%2]
		# Pass the nests, park in two files, then tuck inside the stone piers.
		var merge:=smoothstep(1350.,1353.65,x)
		var lane:=1.48+.52*smoothstep(1336.,1341.,x)-.91*merge
		var drop:=smoothstep(1353.1,1356.45,x)
		cart.position=Vector3(x,.085*smoothstep(1351.15,1352.4,x)-3.75*drop,95.+side*lane)
		cart.rotation=Vector3(0.,side*.22*sin(merge*PI),-.49*sin(drop*PI))
		cart.visible=arrival>0. and x<1356.45
		cart.get_node("Wheel contact").visible=x<1351.9
		for k in 2:
			axles[i*2+k].rotation.z=wrapf(-run/RADIUS+.35*k,-PI,PI)
		for j in 6:
			var person:=passengers[i*6+j]
			person.rotation.z=.038*sin(run*2.7+j*1.6+i)-.085*sin(drop*PI)

func _contact_mesh()->ArrayMesh:
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo=true
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for x:float in SIDES:
		for z:float in SIDES:
			var center:=Vector3(.92*x,.038,.88*z)
			for k in 12:
				surface.set_color(Color(.011,.008,.019,.96))
				surface.add_vertex(center)
				surface.set_color(Color(.011,.008,.019,0.))
				for angle in [k*TAU/12.,(k+1)*TAU/12.]:
					surface.add_vertex(center+Vector3(.33*cos(angle),0.,.128*sin(angle)))
	surface.index()
	return surface.commit()

func _bed(g:Geo,dye:Color):
	for j in 7:
		g._box(Vector3(0,.491,(j-3)*.22),Vector3(2.8,.104,.213),g._jitter(Geo.OAK,.18))
	for s:float in SIDES:
		g._box(Vector3(0,.386,s*.56),Vector3(2.82,.127,.124),Geo.WOOD)
		for h in [.618,.792]:
			g._box(Vector3(0,h,s*.735),Vector3(2.8,.123,.062),g._jitter(ASH,.16))
			g._box(Vector3(s*1.377,h,0),Vector3(.073,.124,1.41),g._jitter(Geo.OAK))
		g._box(Vector3(0,.88,s*.727),Vector3(2.82,.052,.083),HEMP)
		for k:float in SIDES:
			var post:=Vector3(k*1.344,.691,s*.736)
			g._box(post,Vector3(.081,.47,.132),Geo.WOOD)
			for h in [.579,.827,.88]:
				g._box(Vector3(post.x,h,post.z),Vector3(.108,.039,.147),HEMP)
			g._box(post+Vector3(0,.054,s*.07),Vector3(.043,.043,.019),Geo.BRASS,.56)
		# Dyed rail wrap and sewn cream edging. Keep clear of the wheels.
		g._box(Vector3(0,.733,s*.766),Vector3(.843,.38,.09),dye,Geo.LINEN)
		for h in [.603,.873]:
			g._box(Vector3(0,h,s*.813),Vector3(.844,.029,.012),LINING,Geo.LINEN)
		for k in 7:
			g._box(Vector3((k-3)*.114,.533,s*.797),Vector3(.064,.065+.036*(k%2),.032),dye,Geo.LINEN)
		for r in [Vector3(.236,.057,.021),Vector3(.058,.184,.021)]:
			g._box(Vector3(0,.737,.818*s),r,LINING,Geo.LINEN)
		var a:=Vector3(1.13,.386,s*.56)
		var b:=Vector3(2.24,.708,s*.427)
		g._bar(a,b,.092,Geo.OAK)
		g._bar(a.lerp(b,.762),b,.104,HEMP)
		for t in [.29,.73,.96]:
			g._bar(a.lerp(b,t),a.lerp(b,t+.036),.115,ASH)
		# Two warm hooded lamps at the draw end.
		var lamp:=Vector3(1.344,.926,s*.735)
		g._drum(lamp,.09,.09,.05,8,Geo.IRON,.59)
		g._drum(lamp+Vector3.UP*.049,.072,.065,.126,8,Color("ffb953"),Geo.ENAMEL,1.08)
		g._drum(lamp+Vector3.UP*.174,.094,.035,.068,8,Geo.IRON,.59)
	for row in [-.865,0.,.865]:
		g._box(Vector3(row-.107,.645,0),Vector3(.456,.191,1.31),Geo.WOOD)
		g._box(Vector3(row-.107,.734,0),Vector3(.477,.067,1.321),HEMP,Geo.LINEN)
	g._batch("Slatted oak and patched rails")

func _axle(g:Geo):
	g._box(Vector3.ZERO,Vector3(.075,.075,1.824),Geo.IRON,.57)
	for side:float in SIDES:
		var p:=Vector3(0,0,.88*side)
		for k in 5:
			var dir:=Vector3(cos(k*PI/5.),sin(k*PI/5.),0)*.397
			g._bar(p-dir,p+dir,.043,ASH)
		for k in 20:
			var a:=Vector3(cos(k*TAU/20.),sin(k*TAU/20.),0.)
			var b:=Vector3(cos((k+1)*TAU/20.),sin((k+1)*TAU/20.),0.)
			var h:=Vector3.BACK*.057
			g._quad(p+a*RADIUS+h,p+a*RADIUS-h,p+b*RADIUS-h,p+b*RADIUS+h,INK,.31)
			g._quad(p+a*.365-h,p+a*.365+h,p+b*.365+h,p+b*.365-h,HEMP)
			g._quad(p+a*.365+h,p+a*RADIUS+h,p+b*RADIUS+h,p+b*.365+h,Geo.IRON,.33)
			g._quad(p+a*.365-h,p+b*.365-h,p+b*RADIUS-h,p+a*RADIUS-h,Geo.IRON,.33)
		g.space=Transform3D(Basis(Vector3.RIGHT,PI*.5*side),p-Vector3.BACK*(.072*side))
		g._drum(Vector3.ZERO,.112,.097,.155,10,Geo.OAK)
		g._drum(Vector3.UP*.154,.083,.074,.036,8,Geo.BRASS,.58)
		g.space=Transform3D.IDENTITY
	g._batch("Wheels")

# Low-poly curved surfaces batched per passenger; no separate nodes per limb.
func _oval(g:Geo,p:Vector3,r:Vector3,tone:Color,edges:=8):
	for k in edges:
		var a:=g._spoke(TAU*k/edges,1.)*r
		var b:=g._spoke(TAU*(k+1)/edges,1.)*r
		var h:=Vector3.UP*r.y
		# A little lantern bounce keeps faces legible in the unlit aisle.
		g._quad(p+h,p+b*.8+h*.55,p+a*.8+h*.55,p+a*.8+h*.55,tone,Geo.LINEN,.12)
		g._quad(p+a*.8+h*.55,p+b*.8+h*.55,p+b,p+a,tone,Geo.LINEN,.105)
		g._quad(p+a,p+b,p+b*.78-h*.59,p+a*.78-h*.59,tone,Geo.LINEN,.087)
		g._quad(p+a*.78-h*.59,p+b*.78-h*.59,p-h,p-h,tone,Geo.LINEN,.064)

func _resident(g:Geo,id:int,dye:Color):
	var coat:=dye.lerp(RAIL[(id*5+1)%6],.46).lerp(LINING,g.rng.randf_range(.04,.36))
	var skin:Color=SKIN[(id*5+2)%SKIN.size()]
	var hair:Color=HAIR[(id*3+4)%HAIR.size()]
	var high:=g.rng.randf_range(.78,.91)
	var scarf:Color=RAIL[(id+2)%6].lightened(.21)
	_oval(g,Vector3(-.074,.482,0),Vector3(.205,.322,.263),coat.darkened(.21))
	_oval(g,Vector3(.171,.326,0),Vector3(.251,.177,.251),coat)
	for side:float in SIDES:
		_oval(g,Vector3(.263,.178,side*.115),Vector3(.117,.152,.107),coat.darkened(.12),6)
		_oval(g,Vector3(.313,.068,side*.116),Vector3(.134,.061,.097),HEMP,6)
		# A few lift a hand toward the party, the rest hold the lap quilt.
		var shoulder:=Vector3(-.05,high-.186,.213*side)
		var elbow:=Vector3(.069,.458,.24*side)
		var hand:=Vector3(.208,.497,.066*side)
		if id%5==0 and side==-SIDES[id%2]:
			elbow=Vector3(.134,.63,.255*side)
			hand=Vector3(.225,.881,.248*side)
		g._bar(shoulder,elbow,.134,coat)
		g._bar(elbow,hand,.109,coat.lightened(.085))
		_oval(g,hand,Vector3(.068,.074,.054),skin,6)
	g._bar(Vector3(.381,.396,-.161),Vector3(.381,.396,.161),.034,LINING)
	for s:float in SIDES:
		g._bar(Vector3(.05,.507,s*.164),Vector3(.375,.401,s*.164),.024,HEMP)
	_oval(g,Vector3(-.048,high-.158,0),Vector3(.183,.095,.211),scarf)
	var yaw:float=SIDES[id%2]*g.rng.randf_range(-.12,.89)
	g.space=Transform3D(Basis(Vector3.UP,yaw),Vector3(-.039,high+.016,0))
	_oval(g,Vector3.ZERO,Vector3(.157,.185,.153),skin,9)
	_oval(g,Vector3(-.077,.023,0),Vector3(.118,.159,.169),hair)
	if id%4!=1: _oval(g,Vector3(-.024,.113,0),Vector3(.178,.121,.18),hair)
	if id%4==0: _oval(g,Vector3(-.177,.121,0),Vector3(.087,.091,.102),hair.lightened(.08),7)
	if id%6==3: _oval(g,Vector3(.097,-.115,0),Vector3(.089,.106,.112),hair)
	for s:float in SIDES:
		g._box(Vector3(.139,.017,s*.062),Vector3(.022,.03,.037),LINING,Geo.LINEN,.27)
		g._box(Vector3(.145,.017,s*.062),Vector3(.026,.029,.02),INK)
		g._box(Vector3(.135,.047,s*.069),Vector3(.021,.016,.061),hair)
		_oval(g,Vector3(.001,-.015,s*.142),Vector3(.043,.056,.033),skin,5)
	_oval(g,Vector3(.147,-.022,0),Vector3(.046,.039,.032),skin.darkened(.09),6)
	g._box(Vector3(.137,-.076,0),Vector3(.017,.012,.065),HEMP)
	g._batch("Resident %02d"%(id+1))
