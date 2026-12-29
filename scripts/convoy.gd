extends RefCounted

# The host moves the front hitch east (+X). One batch per bed, axle and
# moving chain. The same wheel and link meshes are shared along the train.
const Geometry = preload("res://scripts/world.gd")
const ROWS = [3,3,3,4]
const GAP = 1.05
const RADIUS = .365
const STEEL = Color("7c9299")
const CHROME = Color("acc4c7")
const DARK = Color("192433")
const RUBBER = Color("15121b")
const TEAL = Color("23776e")
const LINING = Color("e1ca96")
const GOLD = Color("d8923b")
const AMBER = Color("ff8818")
const QUILTS = [Color("967961"),Color("3d8682"),Color("903f3a"),
	Color("485b66"),Color("c49451"),Color("6d635d"),Color("76877a")]
const SIDES = [-1.,1.]

var _rig:Geometry
var _axles:Array[MeshInstance3D]=[]
var _chains:Array[MeshInstance3D]=[]

func build(parent:Node3D) -> Node3D:
	if is_instance_valid(_rig): return _rig
	_rig=Geometry.new()
	_rig.name="MeadowLarkConvoy"
	_rig.set_process(false)
	_rig.material.shader=Geometry.STONE
	_rig.rng.seed=37039
	parent.add_child(_rig)
	_axles.clear()
	_chains.clear()
	var x:=-.352
	var seat:=0
	for car in ROWS.size():
		var length:float=ROWS[car]+.6
		var mid:=x-length*.5
		_bed(length,car)
		for row in ROWS[car]:
			for lane in 3:
				_seat(length*.5-.754-row,(lane-1)*.893,seat)
				seat+=1
		_rig._batch("Platform%d"%(car+1))
		_rig.get_child(-1).position.x=mid
		for s:float in SIDES:
			var axle:=_wheels()
			axle.position=Vector3(mid+(length*.5-.64)*s,RADIUS+.012,0)
			_axles.append(axle)
		x-=length+GAP
		if car<ROWS.size()-1:
			for s:float in SIDES:
				var line:=_coupling()
				line.position=Vector3(x+GAP*.5,.493,.893*s)
				_chains.append(line)
	_shade()
	animate(0.,0.)
	return _rig

# Absolute distance makes restore, rewind and stationary poses deterministic.
# Each coupling's axle runs through its two anchor points.
func animate(distance:float,elapsed:float) -> void:
	if not is_instance_valid(_rig): return
	for i in _axles.size():
		_axles[i].rotation.z=wrapf(-distance/RADIUS+.414*i,-PI,PI)
	for i in _chains.size():
		_chains[i].rotation.x=.19*sin(distance*4.7+i*.92)+.042*sin(elapsed*2.1+i)

func _bed(length:float,car:int) -> void:
	var end:=length*.5
	var g:=_rig
	for i in 10:
		g._box(Vector3(0,.573,(i-4.5)*.282),Vector3(length,.107,.272),g._jitter(Geometry.OAK,.19))
	for s:float in SIDES:
		var z:=s*1.397
		g._box(Vector3(0,.456,z*.878),Vector3(length,.183,.158),Geometry.WOOD)
		g._box(Vector3(0,.707,z),Vector3(length,.236,.111),TEAL,Geometry.ENAMEL)
		g._box(Vector3(0,.815,z),Vector3(length,.057,.133),GOLD,.44,.23)
		g._box(Vector3(0,1.11,z),Vector3(length,.061,.06),CHROME,.7)
		g._box(Vector3(s*(end-.076),.491,0),Vector3(.144,.179,2.926),Geometry.WOOD)
		for k:float in SIDES:
			var pos:=Vector3(k*(end-.116),0,z)
			g._box(pos+Vector3.UP*.828,Vector3(.132,.737,.137),Geometry.OAK)
			for y:float in [.51,.756,1.123]:
				g._box(pos+Vector3.UP*y,Vector3(.155,.089,.16),STEEL,.68)
				g._box(pos+Vector3(0,y,s*.086),Vector3(.05,.05,.025),GOLD,.55,.24)
			var lamp:=pos+Vector3.UP*1.197
			g._drum(lamp,.121,.126,.066,8,DARK,.52)
			g._drum(lamp+Vector3.UP*.066,.092,.082,.188,8,AMBER,Geometry.ENAMEL,1.33)
			g._drum(lamp+Vector3.UP*.12,.096,.093,.063,8,LINING,Geometry.ENAMEL,1.57)
			g._drum(lamp+Vector3.UP*.254,.126,.054,.076,8,DARK,.62)
			g._box(Vector3(k*end,.493,.893*s),Vector3(.14,.116,.144),STEEL,.72)
		# Salvaged medical bag, white cross on the outside.
		var bag:=Vector3(.04,.888,z+.104*s)
		g._box(bag,Vector3(.786,.472,.238),DARK,Geometry.VINYL)
		g._box(bag+Vector3(0,.014,.012*s),Vector3(.754,.439,.248),Color("a43132"),Geometry.VINYL)
		for k:float in SIDES:
			g._box(bag+Vector3(.29*k,.012,0),Vector3(.042,.451,.278),Geometry.WOOD,Geometry.VINYL)
			g._box(bag+Vector3(.29*k,.036,.143*s),Vector3(.068,.088,.024),GOLD,.56)
		g._box(bag+Vector3(0,.012,.143*s),Vector3(.317,.101,.019),LINING,Geometry.ENAMEL,.46)
		g._box(bag+Vector3(0,.012,.144*s),Vector3(.101,.313,.02),LINING,Geometry.ENAMEL,.46)
		g._box(bag+Vector3(0,.244,0),Vector3(.248,.052,.085),DARK,Geometry.VINYL)
		if car==0:
			g._bar(Vector3(end,.493,.893*s),Vector3(end+.296,.644,.563*s),.072,Geometry.OLD_GOLD,.58)
			g._box(Vector3(end+.296,.644,.563*s),Vector3(.111,.102,.331),DARK,Geometry.VINYL)
	# The loading ramp is pinned vertically for travel. Two runners are
	# separated by a narrow gap, with dark metal hinges and yellow cleats.
	g.space=Transform3D(Basis(Vector3.BACK,-.053),Vector3(-end+.018,.632,0))
	for s:float in SIDES:
		for j in 4:
			g._box(Vector3(0,.547,(.171+j*.298)*s),Vector3(.058,1.075,.285),g._jitter(Geometry.OAK))
		for z:float in [.153,1.1]:
			g._box(Vector3(-.05,.547,z*s),Vector3(.056,1.114,.078),DARK,.5)
			g._box(Vector3(-.054,.028,z*s),Vector3(.092,.156,.149),CHROME,.73)
		for i in 5:
			g._box(Vector3(-.074,.172+.224*i,.61*s),Vector3(.054,.067,1.209),GOLD if i in [0,4] else Geometry.WOOD,.11,.08)
		g._bar(Vector3(0,.877,1.176*s),Vector3(.304,.489,1.393*s),.031,STEEL,.65)
	g.space=Transform3D.IDENTITY

func _seat(x:float,z:float,i:int) -> void:
	var g:=_rig
	g.space=g._place(x,z,g.rng.randf_range(-.037,.037),.624)
	var tint:=g._jitter(QUILTS[(i*5+floori(i/6.))%QUILTS.size()],.085)
	var high:=g.rng.randf_range(.938,1.14)
	var fold:=g.rng.randf_range(.601,.77)
	var hem:=g.rng.randf_range(.12,.249)
	var slack:=g.rng.randf_range(-.046,.05)
	g._box(Vector3(-.098,.344,0),Vector3(.568,.119,.712),DARK,Geometry.VINYL)
	g._box(Vector3(-.354,high*.59,0),Vector3(.084,high*.811,.689),TEAL,Geometry.VINYL)
	for s:float in SIDES:
		var foot:=Vector3(.224,.016,s*.339)
		g._bar(foot,Vector3(-.363,.421,s*.339),.041,STEEL,.58)
		g._bar(Vector3(-.31,.016,s*.339),Vector3(.154,.454,s*.339),.041,STEEL,.58)
		g._bar(Vector3(-.362,.218,s*.339),Vector3(-.4,high,s*.339),.039,CHROME,.71)
		g._box(Vector3(-.056,.545,s*.36),Vector3(.528,.064,.073),DARK,Geometry.VINYL)
	# A cover falls over the backrest, across the cushion and over the
	# footboard. Break the fold across the width to catch the side light.
	var profile:=[Vector2(-.423,high-.225),Vector2(-.406,high+.056),Vector2(-.28,high+.058),
		Vector2(-.177,high*.783),Vector2(.073,fold),Vector2(.211,fold+.012),Vector2(.325,fold-.084),
		Vector2(.371,hem+.108),Vector2(.386,hem+.05),Vector2(.398,hem)]
	var folds:=[-.06,.053+slack,.032,.061-slack,-.06]
	for j in range(1,profile.size()):
		var col:=LINING if j==8 or (j==2 and i%2) else tint
		var a:Vector2=profile[j-1]
		var b:Vector2=profile[j]
		# Turn the two edges inward over the cushion, tucked inside the arms.
		if j>=3 and j<=6:
			for s:float in SIDES:
				var edge:=.336*s
				var under:=.286*s
				g._quad(Vector3(a.x,a.y-.06,edge),Vector3(b.x,b.y-.06,edge),
					Vector3(b.x,.38,under),Vector3(a.x,.38,under),tint.darkened(.18),Geometry.LINEN,.11)
		for lane in 4:
			var u:=(lane-2)*.168
			var v:=u+.168
			var h0:float=folds[lane]
			var h1:float=folds[lane+1]
			g._quad(Vector3(a.x,a.y+h0,u),Vector3(a.x,a.y+h1,v),Vector3(b.x,b.y+h1,v),Vector3(b.x,b.y+h0,u),col,Geometry.LINEN,.12)
	# Luggage is secured to individual chairs, leaving the path at the nose
	# of each platform clear for the next loading ramp.
	if i%5==0 or i%7==1:
		g.space*=Transform3D(Basis(Vector3.UP,slack*3.)*Basis(Vector3.RIGHT,PI*.5),Vector3(.105,fold+.139,-.301))
		g._drum(Vector3.ZERO,.139,.139,.604,10,LINING,Geometry.LINEN)
		g._drum(Vector3.UP*.605,.091,.084,.008,10,Geometry.OAK,Geometry.LINEN)
		g._drum(Vector3.UP*.614,.047,.042,.008,10,LINING,Geometry.LINEN)
		for along:float in [.1,.44]:
			g._drum(Vector3.UP*along,.149,.149,.052,10,Geometry.WOOD,Geometry.VINYL)
			g._box(Vector3(.098,along+.026,-.109),Vector3(.048,.076,.039),GOLD,.52)
	elif i%5==2:
		g.space*=Transform3D(Basis(Vector3.UP,slack*4.)*Basis(Vector3.BACK,-.16),Vector3(.064,fold+.153,0))
		g._box(Vector3.ZERO,Vector3(.304,.255,.504),Geometry.WOOD,Geometry.VINYL)
		g._box(Vector3.UP*.106,Vector3(.323,.058,.521),Geometry.OAK,Geometry.VINYL)
		for side:float in SIDES:
			g._box(Vector3(0,.007,.154*side),Vector3(.334,.268,.044),DARK,Geometry.VINYL)
			g._box(Vector3(.169,.064,.154*side),Vector3(.024,.071,.064),GOLD,.48,.25)
		g._box(Vector3.UP*.149,Vector3(.042,.056,.158),DARK,Geometry.VINYL)
	g.space=Transform3D.IDENTITY

func _wheels() -> MeshInstance3D:
	if not _axles.is_empty():
		var pair:=_axles[0].duplicate() as MeshInstance3D
		_rig.add_child(pair)
		return pair
	var g:=_rig
	g._box(Vector3.ZERO,Vector3(.077,.077,3.),DARK,.68)
	for s:float in SIDES:
		var p:=Vector3(0,0,1.507*s)
		for i in 9:
			var tip:=Vector3(cos(i*PI/9.),sin(i*PI/9.),0)*.347
			g._bar(p-tip,p+tip,.014,CHROME,.69)
		_hoop(p,RADIUS,.316,.092,RUBBER)
		_hoop(p,.319,.291,.074,CHROME,.77)
		_hoop(p+Vector3.BACK*(.079*s),.278,.254,.027,STEEL,.72)
		for j in 4:
			var u:=p+Vector3(cos(j*PI*.5),sin(j*PI*.5),0)*.273
			g._bar(u,u+Vector3.BACK*(.078*s),.021,STEEL,.64)
		g.space=Transform3D(Basis(Vector3.RIGHT,PI*.5*s),p-Vector3.BACK*(.052*s))
		g._drum(Vector3.ZERO,.078,.078,.146,10,DARK,.67)
		g._drum(Vector3.UP*.145,.056,.05,.031,6,GOLD,.61,.16)
		g.space=Transform3D.IDENTITY
	g._batch("SpokeWheels")
	return g.get_child(-1)

func _hoop(p:Vector3,r:float,bore:float,depth:float,col:Color,metal:=0.) -> void:
	var dz:=Vector3.BACK*depth*.5
	for i in 24:
		var a:=Vector3(cos(i*TAU/24.),sin(i*TAU/24.),0)
		var b:=Vector3(cos((i+1)*TAU/24.),sin((i+1)*TAU/24.),0)
		var u:=p+r*a
		var v:=p+r*b
		var j:=p+bore*a
		var k:=p+bore*b
		_rig._quad(u-dz,v-dz,v+dz,u+dz,col,metal)
		_rig._quad(j+dz,k+dz,k-dz,j-dz,col,metal)
		_rig._quad(u+dz,v+dz,k+dz,j+dz,col,metal)
		_rig._quad(v-dz,u-dz,j-dz,k-dz,col,metal)

func _coupling() -> MeshInstance3D:
	if not _chains.is_empty():
		var chain:=_chains[0].duplicate() as MeshInstance3D
		_rig.add_child(chain)
		return chain
	for i in 7:
		var x:=(i-3)*.15
		var drop:=.152*(1.-pow(x/(GAP*.5),2))
		var bend:=Basis(Vector3.BACK,atan2(.304*x,pow(GAP*.5,2.)))
		var twist:=Basis(Vector3.RIGHT,i*PI*.5)
		_rig.space=Transform3D(bend*twist,Vector3(x,-drop,0))
		var prev:=Vector3(.107,0,0)
		for k in range(1,9):
			var theta:=k*PI*.25
			var pt:=Vector3(.107*cos(theta),.063*sin(theta),0)
			var overlap:=(pt-prev).normalized()*.009
			_rig._bar(prev-overlap,pt+overlap,.035,Geometry.BRASS if i%2 else CHROME,.72)
			prev=pt
	_rig._batch("Chain")
	return _rig.get_child(-1)

func _shade() -> void:
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for pair in _axles:
		for s:float in SIDES:
			var p:=Vector3(pair.position.x,.036,1.508*s)
			for j in 12:
				st.set_color(Color(.01,.01,.016,.94))
				st.add_vertex(p)
				st.set_color(Color(.01,.01,.016,0))
				for n in [j,j+1]:
					st.add_vertex(p+Vector3(.357*cos(TAU*n/12.),0,.173*sin(TAU*n/12.)))
	var shade:=MeshInstance3D.new()
	shade.name="TireContacts"
	shade.mesh=st.commit()
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(shade)
