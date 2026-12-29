extends "res://scripts/world.gd"

# The host owns the flagstones on the near bank, encounter and travel.
# Reuse the world's mesh builder and torch shader, without a second sky or sun.
const AZURE := Color("55d9ed")
const VERMILION := Color("ff5427")
const SLATE := Color("556175")
const PALE := Color("b3b4a8")
const COPPER := Color("9c5732")
const TARP := Color("2f868a")

func setup() -> void:
	rng.seed=211922
	material.shader=STONE
	_labyrinth()
	_batch("OuterRings")
	_portcullis()
	_batch("RaisedGate")
	_span()
	_batch("OakAndIron")
	_shelter()
	_batch("Bedrolls")
	_stores()
	_batch("Provisions")

func _labyrinth() -> void:
	# The approach is tangent to the outer edge of the first ring. The inner
	# courses have offset openings and transverse partitions.
	for ring in 3:
		var radius := 19.-4.65*ring
		var step := 1.32/radius
		var count := ceili(13./1.32)
		var h := [3.08,3.56,2.58][ring] as float
		for i in range(-count,count+1):
			if absi(i-[0,5,-3][ring])<2:
				continue
			var a := i*step
			space=_place(radius*sin(a),27.-radius*cos(a),-a)
			_box(Vector3(0,h*.5-2,.0),Vector3(1.38,h+3.9,.86),BLACK)
			for k in 5:
				var c := _jitter(SLATE,.21)
				_box(Vector3(0,h*(.5+k)/5.,0),Vector3(1.295,h/5.-.032,1.06),c)
			_box(Vector3(0,h-.03,0),Vector3(1.33,.16,1.22),TRIM)
			_box(Vector3(0,h+.07,0),Vector3(1.32,.043,.084),AZURE,.13,.78)
			if (i+2*ring)%4==0:
				_box(Vector3(0,h*.5,-.52),Vector3(.54,h+.58,.52),SLATE)
				_box(Vector3(0,h+.32,-.52),Vector3(.75,.13,.71),IRON,.32)
				_box(Vector3(0,h+.41,-.52),Vector3(.41,.055,.4),AZURE,.1,.6)
		if ring==2:
			continue
		for i in [-6,2,7]:
			var a :float = (i-ring*2)*step
			var r := radius-2.3
			space=_place(r*sin(a),27.-r*cos(a),-a)
			_box(Vector3(0,1.25,0),Vector3(.78,2.55,4.4),SLATE)
			_box(Vector3(0,2.59,0),Vector3(.94,.12,4.4),TRIM)
			_box(Vector3(0,2.68,0),Vector3(.08,.06,4.55),AZURE,.1,.58)
	space=Transform3D.IDENTITY
	_box(Vector3(0,-.44,16.5),Vector3(28,.8,17),Color("263040"))
	# Recessed aqueduct below the bridge, dotted with cool glints.
	_box(Vector3(0,-6,3),Vector3(32,.14,13),Color("194854"),.1,.43)
	_box(Vector3(0,-3,-.24),Vector3(22,5.8,.4),Color("18202a"))
	for i in range(-7,8):
		var x:=i*1.44
		for j in 5:
			_box(Vector3(x,-.68-.79*j,-.156),Vector3(1.412,.76,.64),_jitter(SLATE),.0,.087-.017*j)
		if i%2==0:
			_box(Vector3(x,-2.47,.23),Vector3(.69,4.49,.52),SLATE,.0,.074)
			_box(Vector3(x,-.62,.22),Vector3(.86,.15,.66),STEEL,.36,.095)
			_box(Vector3(x,-.87,.22),Vector3(.8,.26,.61),IRON,.36,.11)
			_box(Vector3(x,-1.27,.5),Vector3(.22,.66,.08),AZURE,.26,.38)
	for i in 90:
		var p := Vector3(rng.randf_range(-14,14),-5.91,rng.randf_range(-2,9))
		var strength := rng.randf_range(.05,.24)
		for j in 3:
			p.x+=rng.randf_range(-.28,.28)
			p.z+=rng.randf_range(.05,.16)
			_box(p,Vector3(rng.randf_range(.1,.64),.016,.024),AZURE,.32,strength)

func _portcullis() -> void:
	for s in [-1.,1.]:
		space=_place(2.98*s,8.28)
		_box(Vector3(0,-2,0),Vector3(1.62,6,2.12),SLATE)
		for i in 8:
			_box(Vector3(0,.355+.71*i,0),Vector3(1.42,.686,1.8),_jitter(SLATE,.13))
		for y in [.28,3.23,5.46]:
			_box(Vector3(0,y,0),Vector3(1.71,.32,2.11),TRIM)
			_box(Vector3(0,y+.06,0),Vector3(1.77,.094,2.16),OLD_GOLD,.64)
		for z in [-.93,.93]:
			_box(Vector3(0,1.84,z),Vector3(.47,2.55,.24),IRON,.46)
			_box(Vector3(0,1.84,z*1.14),Vector3(.086,1.85,.044),VERMILION,.24,.88)
			_box(Vector3(.55*s,2.22,z),Vector3(.12,4.28,.16),OLD_GOLD,.42)
		for i in 3:
			var y:=5.68+i*.205
			_box(Vector3(0,y,0),Vector3(1.55-.35*i,.17,1.86-.4*i),_jitter(SLATE))
		_drum(Vector3.UP*6.16,.39,.18,.39,8,IRON,.64)
		_drum(Vector3.UP*6.52,.24,.24,.08,8,OLD_GOLD,.55)
		_drum(Vector3.UP*6.59,.24,.0,.48,8,VERMILION,.12,1.22)
		space.origin.z+=1.02
		_flag(0,5.36,Color("742339"))
		space.origin.z-=1.02
		# Hoist reels under the gold courses, facing the approach.
		space=space*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,4.52,-1.44))
		_drum(Vector3.ZERO,.57,.57,.58,16,IRON,.6)
		_drum(Vector3.UP*.01,.55,.55,.04,16,OLD_GOLD,.7)
		for i in 12:
			var a:=i*TAU/12
			_bar(_spoke(a,.46,-.025),_spoke(a,.64,-.025),.117,STEEL,.6)
		space=_place(2.98*s,8.28)
		_point(Vector3(0,3.75,-1.78),VERMILION,5.4,5.)
	space=_place(0,8.28)
	# Inset grille sits high, with only its lower row of teeth exposed.
	_box(Vector3(0,4.82,0),Vector3(4.75,.23,.29),IRON,.59)
	for i in range(-6,7):
		var y:=3.96-.56*pow(absf(i/6.),2.)
		_box(Vector3(.34*i,(4.92+y)*.5,0),Vector3(.13,4.92-y,.17),STEEL,.64)
		_drum(Vector3(.34*i,y-.39,0),0.,.139,.42,4,OLD_GOLD,.63)
		_box(Vector3(.34*i,y+.04,0),Vector3(.19,.08,.22),BRASS,.5)
	# Individual arch stones are radial wedges, not overlapping square blocks.
	for i in 17:
		var a := PI*(i+.019)/17.
		var b := PI*(i+.981)/17.
		var r := 1.99 if i==8 else 2.18
		var R := 3.0 if i==8 else 2.76
		var z := .87 if i==8 else .75
		var c := OLD_GOLD if i==8 else _jitter(TRIM,.16)
		var u:=Vector3(cos(a),sin(a),0)
		var v:=Vector3(cos(b),sin(b),0)
		var origin:=Vector3.UP*2.62
		var p:=origin+u*r
		var q:=origin+v*r
		var t:=origin+v*R
		var w:=origin+u*R
		var dz:=Vector3.BACK*z
		_quad(p+dz,w+dz,t+dz,q+dz,c)
		_quad(p-dz,q-dz,t-dz,w-dz,c)
		_quad(p-dz,p+dz,q+dz,q-dz,SLATE)
		_quad(w-dz,t-dz,t+dz,w+dz,c)
		_quad(p-dz,w-dz,w+dz,p+dz,SLATE)
		_quad(q-dz,q+dz,t+dz,t-dz,SLATE)
		_quad(w-dz*.92,t-dz*.92,t-dz*.78,w-dz*.78,VERMILION,.1,.68)
		_quad(w+dz*.78,t+dz*.78,t+dz*.92,w+dz*.92,VERMILION,.1,.68)
	space=Transform3D.IDENTITY

func _suspension(s:float) -> void:
	var anchor:=Vector3(s*1.91,.34,.59)
	var reel:=Vector3(s*2.98,4.5,7.13)
	var d:=(reel-anchor).normalized()
	var along:=d.cross(Vector3.UP).normalized()
	var up:=along.cross(d)
	# Alternating chain planes and a slight sag between anchor and winch.
	var n:=25
	for i in n:
		var f:=(i+.5)/n
		var middle:=anchor.lerp(reel,f)-Vector3.UP*(1.07*f*(1.-f))
		var axis:=(d+Vector3.UP*(.26*f-.13)).normalized()
		var side:=along if i%2==0 else up
		for j in 8:
			var a:=TAU*(j+.5)/8.
			var b:=TAU*(j+1.5)/8.
			var p:=middle+axis*.231*cos(a)+side*.106*sin(a)
			var q:=middle+axis*.231*cos(b)+side*.106*sin(b)
			_bar(p,q,.062,OLD_GOLD if i%5==0 else STEEL,.66)

func _span() -> void:
	for i in 22:
		var z:=(i+.5)*8./22.
		var y:=rng.randf_range(-.115,-.099)
		var width:=rng.randf_range(4.06,4.24)
		var tint:=_jitter(Color("975d3d"),.23)
		_box(Vector3(0,y,z),Vector3(width,.24,.347),tint)
		for k in 3:
			var px:=rng.randf_range(-1.8,1.4)
			var pz:=rng.randf_range(-.124,.124)
			_box(Vector3(px,y+.121,z+pz),Vector3(rng.randf_range(.17,.63),.005,.018),tint.darkened(.32))
		for s in [-1.,1.]:
			_drum(Vector3(1.74*s,.057,z),.048,.048,.034,6,BRASS,.7)
	for s in [-1.,1.]:
		_box(Vector3(s*1.74,-.23,4),Vector3(.45,.48,8.26),WOOD)
		_box(Vector3(s*1.74,.035,4),Vector3(.19,.054,8.12),IRON,.66)
		_box(Vector3(s*2.,.033,4),Vector3(.18,.1,8.12),OLD_GOLD,.66)
		for z in [.56,7.42]:
			_box(Vector3(s*1.85,.154,z),Vector3(.61,.34,.59),IRON,.55)
			_box(Vector3(s*1.85,.284,z),Vector3(.64,.067,.62),OLD_GOLD,.58)
			_drum(Vector3(s*1.85,.31,z),.18,.12,.13,6,STEEL,.53)
		_suspension(s)
		for k in 8:
			_box(Vector3(s*(2.97+k*1.025),-.18,.0),Vector3(1.,.55,.53),_jitter(SLATE))
		_braziers(3.*s,.06,.91)
		_point(Vector3(2.88*s,1.,4.31),AZURE,4.2,5.5)
	# Repeating iron hinges and the inlaid labyrinth on the deck.
	for k in 2:
		var z:=.22+k*7.54
		_box(Vector3(0,.047,z),Vector3(3.93,.062,.24),IRON,.42)
		for j in 9:
			_box(Vector3((j-4)*.38,.118,z),Vector3(.31,.118,.21),COPPER if j%2==0 else STEEL,.45)
	space=_place(0,2.28)
	_drum(Vector3.UP*.022,1.28,1.28,.054,36,IRON,.48)
	_ring(1.19,1.28,.084,40,.022,OLD_GOLD)
	_ring(1.07,1.13,.083,40,.04,VERMILION,.3,.46)
	for i in 3:
		for j in 19:
			var a:=(j+i*7)*TAU/21.
			var b:=(j+i*7+1)*TAU/21.
			var r:=.29+i*.29
			_quad(_spoke(a,r,.085),_spoke(b,r,.085),_spoke(b,r+.089,.085),_spoke(a,r+.089,.085),BRASS,.64,.15)
		var t:=i*7*TAU/21.
		_bar(_spoke(t,.1+i*.29,.078),_spoke(t,.31+i*.29,.078),.074,BRASS,.63)
	_drum(Vector3.UP*.086,.117,.117,.045,8,VERMILION,.1,1.12)
	space=Transform3D.IDENTITY

# The borrowed bedding, mismatched cups, makeshift awning and cart are a
# visual shorthand for a much larger group. Keep the walking lane open.
func _bedroll(x:float,z:float,yaw:float,col:Color) -> void:
	space=_place(x,z,yaw)
	_box(Vector3(0,.012,0),Vector3(.985,.009,2.17),Color("20181c"),-3.)
	_box(Vector3(0,.054,0),Vector3(.94,.08,2.15),Color("4f3d30"),-3)
	_box(Vector3(0,.103,0),Vector3(.84,.098,2.09),PALE,-3)
	_box(Vector3(.04,.184,-.79),Vector3(.66,.145,.38),CHALK,-3)
	for i in 16:
		var p:=(i-5)*.092
		var q:=p+.092
		var ya:=.214+.013*sin(i*1.6)
		var yb:=.214+.013*sin((i+1)*1.6)
		var c:=CHALK if i==2 or i==4 or i==14 else col
		_quad(Vector3(-.405,ya,p),Vector3(-.405,yb,q),Vector3(.405,yb,q),Vector3(.405,ya,p),c,-3)
		for s in [-1.,1.]:
			_quad(Vector3(.405*s,ya,p),Vector3(.405*s,yb,q),Vector3(.49*s,.041,q),Vector3(.49*s,.041,p),c,-3)
	_box(Vector3(0,.212,-.468),Vector3(.9,.061,.136),col.lightened(.21),-3)
	_box(Vector3(0,.145,1.02),Vector3(.87,.154,.08),col,-3)

func _shelter() -> void:
	_bedroll(-7.97,-4.45,.08,CLOTH)
	_bedroll(-6.68,-4.41,-.035,TARP)
	_bedroll(-5.35,-4.62,-.12,Color("995476"))
	_bedroll(-7.04,-1.26,PI*.48,Color("5e7494"))
	space=_place(-6.75,-4.78)
	for x in [-2.,2.]:
		for z in [-1.14,1.14]:
			_bar(Vector3(x,.04,z),Vector3(x,1.48-x*.29,z),.07,WOOD)
			_box(Vector3(x,.124,z),Vector3(.27,.24,.24),SLATE)
			_box(Vector3(x,1.43-x*.29,z),Vector3(.132,.077,.132),CHALK)
	# A partially rolled-back striped canopy exposes the nearest beds.
	for i in 15:
		var x0:=-2.+i*.164
		var x1:=x0+.164
		var y0:=1.44-x0*.29-.21*sin(i*PI/15.)
		var y1:=1.44-x1*.29-.21*sin((i+1)*PI/15.)
		var c:=CHALK if i in [2,4,11] else _jitter(TARP,.09)
		_quad(Vector3(x0,y0,-1.17),Vector3(x0,y0,1.17),Vector3(x1,y1,1.17),Vector3(x1,y1,-1.17),c,-3.)
		_quad(Vector3(x0,y0,1.17),Vector3(x0,y0-.19,1.18),Vector3(x1,y1-.19,1.18),Vector3(x1,y1,1.17),c,-3.)
	for z in [-1.14,1.14]:
		for i in 15:
			var x0:=-2.+i*.164
			var x1:=x0+.164
			var y0:=1.44-x0*.29-.21*sin(i*PI/15.)
			var y1:=1.44-x1*.29-.21*sin((i+1)*PI/15.)
			_bar(Vector3(x0,y0,z),Vector3(x1,y1,z),.037,OLD_GOLD)
		_bar(Vector3(.46,1.31,z),Vector3(2.,.86,z),.042,OLD_GOLD)
	_bar(Vector3(.46,1.29,-1.2),Vector3(.46,1.29,1.2),.125,TARP)
	space=_place(-5.52,-1.36,.17)
	_crate()
	_lantern(.015,.47,0)
	space=_place(-7.8,-2.7,-.14)
	_crate()
	for i in 3:
		_tin(Vector3(-.22+i*.19,.47,-.04),CHALK)
	space=Transform3D.IDENTITY

func _tin(p:Vector3,c:Color) -> void:
	_drum(p,.069,.07,.16,8,c,-1)
	_drum(p+Vector3.UP*.16,.071,.07,.02,8,PALE,.58)
	_drum(p+Vector3.UP*.18,.056,.056,.006,8,BLACK)

func _lantern(x:float,y:float,z:float) -> void:
	var p:=Vector3(x,y,z)
	_drum(p,.2,.19,.084,8,IRON,.53)
	_drum(p+Vector3.UP*.084,.139,.138,.325,8,Color("ffb74b"),.05,1.94)
	for i in 4:
		_bar(p+_spoke(i*PI*.5,.14,.04),p+_spoke(i*PI*.5,.14,.44),.024,IRON,.5)
	_drum(p+Vector3.UP*.389,.214,.103,.112,8,OLD_GOLD,.65)
	_drum(p+Vector3.UP*.489,.105,.105,.068,8,IRON,.68)
	_point(p+Vector3.UP*.47,Color("ffb255"),5.9,5.4)

func _crate() -> void:
	_box(Vector3(.02,.011,.02),Vector3(.85,.008,.693),Color("20181c"),-3.)
	_box(Vector3(0,.22,0),Vector3(.76,.43,.63),WOOD)
	for i in 4:
		_box(Vector3(i*.19-.285,.453,0),Vector3(.18,.032,.64),_jitter(OAK))
	for x in [-.31,.31]:
		_box(Vector3(x,.244,0),Vector3(.074,.455,.67),STEEL,.62)

func _stores() -> void:
	_bedroll(7.24,-1.03,PI*.48,TARP)
	_bedroll(7.61,-2.29,PI*.5,CLOTH)
	space=_place(7.76,-4.87,.09)
	_crate()
	for i in 3:
		_box(Vector3(.02,.515+i*.107,0),Vector3(.72,.101,.45),PALE if i==1 else TARP,-3)
	space=_place(5.35,-1.58,-.35)
	_crate()
	_lantern(.18,.47,.05)
	_tin(Vector3(-.19,.47,-.08),CHALK)
	_tin(Vector3(-.12,.47,.15),CLOTH)
	space=_place(5.7,-3.34,.33)
	_cart()
	space=_place(6.78,-4.67,-.162)
	_crate()
	# Spray paint beside the stacked blankets.
	for i in 5:
		var p:=Vector3(-.24+.126*i,.47,.085*sin(i*1.5))
		_drum(p,.054,.054,.22,9,PALE,.29)
		_drum(p+Vector3.UP*.162,.055,.055,.047,9,BLACK)
		_drum(p+Vector3.UP*.22,.053,.053,.052,9,[TARP,EMBER,CLOTH,BRASS,BLACK][i],-1)
	space=Transform3D.IDENTITY

func _cart() -> void:
	var old:=space
	for s in [-1.,1.]:
		for z in [-.42,.42]:
			space=old*Transform3D(Basis(Vector3.BACK,-PI*.5),Vector3(s*.265-.033,.101,z))
			_drum(Vector3.ZERO,.098,.098,.066,10,BLACK)
			_drum(Vector3.UP*.066,.055,.055,.011,8,PALE,.55)
			space=old
			_box(Vector3(s*.265,.01,z),Vector3(.112,.008,.16),Color("20181c"),-3.)
			_bar(Vector3(s*.265,.108,z),Vector3(s*.265,.264,z),.031,STEEL,.65)
		_bar(Vector3(s*.265,.244,-.5),Vector3(s*.265,.244,.5),.041,PALE,.65)
		_bar(Vector3(s*.265,.244,-.48),Vector3(s*.346,1.11,-.73),.041,PALE,.68)
		for j in 11:
			var z:=(j-5)*.096
			_bar(Vector3(s*.268,.431,z),Vector3(s*.34,.954,1.12*z),.016,PALE,.68)
		for j in 7:
			var x:=(j-3)*.089
			_bar(Vector3(x,.431,s*.48),Vector3(x*1.24,.954,s*.538),.016,PALE,.68)
		for j in 5:
			var x:=.268+.018*j
			var y:=.431+j*.13
			var z:=.48+.0145*j
			var w:=.03 if j==4 else .016
			_bar(Vector3(s*x,y,-z),Vector3(s*x,y,z),w,PALE,.7)
			_bar(Vector3(-x,y,s*z),Vector3(x,y,s*z),w,PALE,.7)
	_box(Vector3(0,.423,0),Vector3(.54,.037,.96),STEEL,.61)
	_box(Vector3(0,1.103,-.73),Vector3(.77,.072,.071),CLOTH,-2.)
	_box(Vector3(.076,.641,.02),Vector3(.398,.42,.82),TARP,-3.)
	_box(Vector3(.056,.93,.236),Vector3(.426,.241,.396),CHALK,-3.)
	_box(Vector3(.056,.93,.236),Vector3(.431,.246,.06),WOOD)
	for i in 4:
		_tin(Vector3(-.204,.86,-.367+.197*i),CHALK if i%2 else CLOTH)
	_drum(Vector3(.142,.86,-.259),.105,.105,.296,12,SLATE,.54)
	_drum(Vector3(.142,1.156,-.259),.073,.073,.102,12,STEEL,.7)
