extends RefCounted

# The wheelbase, sling and dropped throw share a single draw call.
const MeshWriter=preload("res://scripts/world.gd")
const STEEL=Color("afc4cd")
const DARK=Color("283745")
const TIRE=Color("191723")
const TREAD=Color("34303a")
const WINE=Color("952d43")
const SEAM=Color("f49c60")
const JUTE=Color("ffd396")
const TEAL=Color("29827f")
var rig:MeshWriter

func build(parent:Node3D)->Node3D:
	if is_instance_valid(rig): return rig
	rig=MeshWriter.new()
	rig.name="RescueChair"
	rig.material.shader=MeshWriter.STONE
	rig.set_process(false)
	rig.rng.seed=3808
	parent.add_child(rig)
	for s:float in [-1.,1.]:
		_side(s)
		_wheel(Vector3(-.226,.41,.433*s),.407,s,true)
		_wheel(Vector3(.364,.138,.317*s),.137,s,false)
		_pipe(Vector3(-.25,.295,.307*s),Vector3(.205,.574,-.307*s),.019,STEEL)
	_pipe(Vector3(-.226,.41,-.504),Vector3(-.226,.41,.504),.032,DARK)
	rig._box(Vector3(-.031,.59,0),Vector3(.636,.077,.66),WINE,rig.VINYL)
	rig._box(Vector3(.286,.597,0),Vector3(.013,.018,.646),SEAM)
	rig.space=Transform3D(Basis(Vector3.BACK,.104),Vector3(-.327,.61,0))
	rig._box(Vector3(0,.305,0),Vector3(.064,.616,.686),WINE,rig.VINYL)
	for y:float in [.075,.535,.577]:
		rig._box(Vector3(.0,y,0),Vector3(.069,.013,.659),SEAM,rig.LINEN)
	rig._box(Vector3(-.049,.28,0),Vector3(.051,.331,.496),Color("5d1d2a"),rig.LINEN)
	rig._box(Vector3(-.079,.419,0),Vector3(.019,.031,.49),SEAM)
	_throw()
	rig.space=Transform3D.IDENTITY
	rig._batch("RescueChair")
	return rig

func _pipe(a:Vector3,b:Vector3,r:float,c:Color)->void:
	var prev=rig.space
	var axis=(b-a).normalized()
	var tangent=axis.cross(Vector3.BACK if absf(axis.z)<.99 else Vector3.RIGHT).normalized()
	rig.space*=Transform3D(Basis(tangent,axis,tangent.cross(axis)),a)
	rig._drum(Vector3.ZERO,r,r,b.distance_to(a),8,c,.61 if c==STEEL else .08)
	rig.space=prev

func _side(s:float)->void:
	var z=.328*s
	var posts=[Vector3(.379,.27,z),Vector3(-.32,.27,z),Vector3(-.32,.598,z),Vector3(-.39,1.268,z),Vector3(-.448,1.298,z),Vector3(-.635,1.298,z)]
	for i in posts.size()-1: _pipe(posts[i],posts[i+1],.027,STEEL)
	_pipe(posts[4],posts[5],.046,TIRE)
	_pipe(Vector3(.241,.27,z),Vector3(.241,.872,z),.024,STEEL)
	_pipe(Vector3(-.32,.56,z),Vector3(.31,.56,z),.022,STEEL)
	_pipe(Vector3(-.353,.856,z),Vector3(.28,.856,z),.021,STEEL)
	rig._box(Vector3(-.037,.91,z),Vector3(.642,.069,.099),DARK,rig.VINYL)
	rig._box(Vector3(-.037,.943,z),Vector3(.597,.016,.089),TIRE,rig.VINYL)
	_pipe(Vector3(.27,.575,z),Vector3(.58,.189,.297*s),.026,STEEL)
	_pipe(Vector3(.487,.301,.308*s),Vector3(.58,.189,.297*s),.035,DARK)
	for dx:float in [-1.,1.]:
		_pipe(Vector3(.364,.138,.317*s+dx*.049),Vector3(.386,.302,z),.016,STEEL)
	var pad=Vector3(.614,.179,.159*s)
	rig._box(pad,Vector3(.286,.035,.279),DARK,.43)
	for j in 5: rig._box(pad+Vector3(.05*j-.1,.021,0),Vector3(.025,.01,.24),TREAD)
	rig._box(pad+Vector3(.14,0,0),Vector3(.015,.039,.25),SEAM,rig.ENAMEL,.32)

func _wheel(hub:Vector3,r:float,s:float,large:bool)->void:
	var n=32 if large else 16
	var thick=.036 if large else .024
	for j in n:
		var ang=j*TAU/n
		var ray=Vector3(cos(ang),sin(ang),0)
		var next=ray.rotated(Vector3.BACK,TAU/n)
		var mid=r-thick
		rig._bar(hub+mid*ray,hub+mid*next,thick*2,TIRE)
		rig._bar(hub+(r-.008)*ray,hub+(r-.008)*ray.lerp(next,.44),thick*.53,TREAD)
		if large:
			var offset=hub+Vector3.BACK*.083*s
			rig._bar(offset+ray*.321,offset+next*.321,.029,STEEL,.58)
			if j%4==0: _pipe(offset+ray*.321,hub+ray*.357,.011,STEEL)
			if j%2==0: rig._bar(hub+Vector3.BACK*.018*s,hub+mid*ray,.011,STEEL,.45)
			if j in [5,21]: rig._bar(hub+.239*ray,hub+.308*ray,.036,SEAM,.22)
	var axis=Vector3.BACK*s
	_pipe(hub-axis*.043,hub+axis*.043,.076 if large else .094,DARK)
	_pipe(hub-axis*.049,hub+axis*.049,.044 if large else .032,SEAM)

func _throw()->void:
	# Layered fabric sits loosely across the cushion, with a fringed flap
	# hanging over the near footrest.
	rig.space=Transform3D(Basis(Vector3.UP,-.115),Vector3(.024,.633,.022))
	for i in 3:
		rig._box(Vector3(.014*i,.027+.055*i,0),Vector3(.461,.052,.493-.015*i),TEAL if i!=1 else JUTE,rig.LINEN)
	for s:float in [-1.,1.]:
		for k in 2: rig._box(Vector3(.028,.167,s*(.159+.035*k)),Vector3(.458,.008,.018),JUTE,rig.LINEN)
	rig.space*=Transform3D(Basis(Vector3.BACK,-.98),Vector3(.241,.144,0))
	rig._box(Vector3(.17,0,0),Vector3(.366,.038,.448),TEAL,rig.LINEN)
	for x:float in [.244,.296]: rig._box(Vector3(x,.021,0),Vector3(.022,.009,.447),JUTE,rig.LINEN)
	for k in 13:
		var start=Vector3(.35,.01,k*.034-.206)
		rig._bar(start,start+Vector3(.057+.014*sin(k),-.03,.003),.015,JUTE)
