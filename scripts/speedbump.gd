extends "res://scripts/world.gd"

# A redoubt made of the workshop tables and parts from the weight room.
# Local origin is the middle of the fifteen-foot patch, with the nose west.
const NOSE=-2.27
const RISE=1.11
const RUN=2.86
const TOP=1.22
const STEEL_BLUE=Color("597081")
const CHROME=Color("c4d9dd")
const SCARLET=Color("c62c3f")
const RUBBER=Color("142234")
const OIL=Color("11121b")
const FURY=Color("ff3041")
var _modules:Array[MeshInstance3D]=[]
var _strip:Mesh

func build() -> void:
	if not _modules.is_empty(): return
	material.shader=STONE
	rng.seed=260826
	_base()
	_save_module("TableWalls")
	_ramp(false)
	_save_module("Wedge")
	_ramp(true)
	_save_module("FiftyStars")
	_scrap()
	_save_module("Crushed")
	set_stage(0)

func _save_module(label:String) -> void:
	_batch(label)
	_modules.append(get_child(-1))

func set_stage(n:int) -> void:
	for i in _modules.size():
		_modules[i].visible=(i<3 and i<n and n<4) or (i==3 and n==4)

# All road strips use the same geometry, with their own visibility/position.
func make_strip() -> MeshInstance3D:
	if not _strip:
		material.shader=STONE
		space=Transform3D.IDENTITY
		_box(Vector3(0,.059,0),Vector3(.312,.109,4.),RUBBER,VINYL)
		for s in [-1.,1.]:
			_box(Vector3(.144*s,.119,0),Vector3(.026,.026,3.98),BRASS,.56,.18)
			_box(Vector3(0,.094,1.971*s),Vector3(.362,.178,.089),CHROME,.78)
		for j in 10:
			var z:=(j-4.5)*.382
			_box(Vector3(0,.134,z),Vector3(.247,.054,.346),STEEL_BLUE,.64)
			_box(Vector3(.094,.163,z),Vector3(.023,.017,.208),FURY,ENAMEL,.87)
			space=_place(0,z,.94+.14*(j%2),.214)
			_star()
			space=Transform3D.IDENTITY
		_batch("StripSource")
		var source:=get_child(-1) as MeshInstance3D
		_strip=source.mesh
		source.free()
	var strip:=MeshInstance3D.new()
	strip.name="SpikeStrip"
	strip.mesh=_strip
	strip.material_override=material
	return strip

func _iron_axle(length:float, radius:float, ends:=true) -> void:
	# Adapted barbell axles with a rubber collar and hex nut at each end.
	var old:=space
	for s in [-1.,1.]:
		space=old*Transform3D(Basis(Vector3.RIGHT,PI*.5*s),Vector3.ZERO)
		_drum(Vector3.ZERO,radius,radius,length*.5,10,CHROME,.82,.14)
		if ends:
			_drum(Vector3.UP*(length*.5-.081),radius*2.46,radius*2.46,.077,12,RUBBER,VINYL)
			_drum(Vector3.UP*(length*.5-.037),radius*2.36,radius*2.36,.011,12,SCARLET,VINYL,.25)
			_drum(Vector3.UP*length*.5,radius*1.43,radius*1.43,.044,6,BRASS,.72,.11)
	space=old

func _shutter() -> void:
	# Turn the old red vinyl bench tops on their sides to cover the ends.
	var old:=space
	_box(Vector3.ZERO,Vector3(1.94,.59,.102),RUBBER,.62)
	_box(Vector3(0,.0,.048),Vector3(1.91,.53,.06),MILK,ENAMEL)
	_box(Vector3(-.327,0,.09),Vector3(1.232,.495,.126),SCARLET,VINYL,.19)
	_box(Vector3(.637,0,.09),Vector3(.607,.495,.126),SCARLET,VINYL,.19)
	for s in [-1.,1.]:
		_box(Vector3(.0,.184*s,.154),Vector3(1.86,.023,.012),CHALK,LINEN,.13)
		_box(Vector3(.783*s,.01,.141),Vector3(.113,.622,.08),STEEL_BLUE,.62)
		_box(Vector3(.783*s,.027,.184),Vector3(.032,.629,.019),CHROME,.87)
		for k in [-1.,1.]:
			space=old*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(s*.783,.239*k,.183))
			_drum(Vector3.ZERO,.049,.049,.033,6,BRASS,.81,.2)
		space=old

func _base() -> void:
	for s in [-1.,1.]:
		var z:float=1.684*s
		_box(Vector3(.245,.089,z),Vector3(3.89,.156,.244),STEEL_BLUE,.68)
		_box(Vector3(.245,.163,z),Vector3(3.87,.033,.245),CHROME,.64)
		# Open central bay. Only the outer legs support the rack lattice.
		for x in [.46,1.976]:
			_box(Vector3(x,.581,z),Vector3(.172,1.033,.193),CHROME,.7)
			_box(Vector3(x,.148,z),Vector3(.337,.242,.346),RUBBER,.52)
			_box(Vector3(x,.227,z),Vector3(.36,.056,.36),BRASS,.71)
			for j in 4:
				_box(Vector3(x,.389+j*.168,z+.102*s),Vector3(.053,.081,.016),OIL)
		_bar(Vector3(-1.68,.144,z),Vector3(.513,1.067,z),.133,CHROME,.69)
		_bar(Vector3(.46,.111,z),Vector3(1.978,1.04,z),.128,STEEL_BLUE,.68)
		_bar(Vector3(-.551,.12,z),Vector3(-.553,.627,z),.134,STEEL_BLUE,.61)
		for j in 4:
			# Heavy goblin table leaves with darkened end grain.
			_box(Vector3(1.175,.205+j*.224,1.841*s),Vector3(1.948,.21,.126),_jitter(OAK,.14))
		space=_place(1.164,1.903*s,0. if s>0 else PI,.529)
		_shutter()
		space=Transform3D.IDENTITY
		for x in [.539,1.839]:
			_box(Vector3(x,.902,z),Vector3(.197,.142,.291),IRON,.75)
			_box(Vector3(x,.961,z),Vector3(.214,.05,.337),OLD_GOLD,.8)
	# The two far-end bench shutters flank a narrow opening in the rear.
	for s in [-1.,1.]:
		space=_place(2.048,1.02*s,PI*.5,.424)
		_shutter()
	space=Transform3D.IDENTITY
	for x in [.641,1.94]:
		space=_place(x,0,0,.994)
		_iron_axle(4.22,.069)
	space=_place(-.542,0,0,.585)
	_iron_axle(3.89,.053)
	space=Transform3D.IDENTITY
	for j in 5:
		var z:float=(j-2)*.775
		_box(Vector3(1.329,1.088,z),Vector3(1.693,.118,.126),STEEL_BLUE,.69)
		_box(Vector3(1.329,1.145,z),Vector3(1.687,.028,.116),CHROME,.78)
		for x in [.641,1.939]:
			_drum(Vector3(x,1.157,z),.046,.046,.043,6,BRASS,.72)
	for j in 4:
		space=_place(.837+j*.322,0,0,1.166)
		_iron_axle(3.8,.046)
	space=Transform3D.IDENTITY
	for s in [-1.,1.]:
		_box(Vector3(1.359,1.131,1.805*s),Vector3(1.739,.181,.12),RUBBER,.69)
		_box(Vector3(1.387,1.214,1.805*s),Vector3(1.565,.035,.089),BRASS,.73,.21)

func _ramp(stars:bool) -> void:
	var length:=sqrt(RUN*RUN+RISE*RISE)
	var base:=Transform3D(Basis(Vector3.BACK,atan2(RISE,RUN)),Vector3(NOSE,TOP-RISE,0))
	space=base
	if not stars:
		# Re-use broad tabletop planks. The nose is deliberately wider
		# than the rear lattice. A thin wedge at the lip meets the floor.
		for i in 12:
			var x:float=(i+.5)*length/12.
			var timber:=_jitter(Color("ab6d3e"),.205)
			_box(Vector3(x,-.064,0),Vector3(length/12.-.011,.127,4.458),timber)
			for j in 7:
				var p:=Vector3(x+rng.randf_range(-.094,.094),.002,rng.randf_range(-2.,1.52))
				_box(p,Vector3(rng.randf_range(.006,.019),.006,rng.randf_range(.123,.373)),timber.darkened(.30))
			for s in [-1.,1.]:
				_box(Vector3(x,-.067,2.233*s),Vector3(length/12.-.013,.116,.014),timber.darkened(.27))
		for s in [-1.,1.]:
			_box(Vector3(length*.5+.012,.012,2.112*s),Vector3(length-.024,.054,.17),STEEL_BLUE,.68)
			_box(Vector3(length*.5+.012,.041,2.166*s),Vector3(length-.024,.018,.024),BRASS,.67,.34)
			_box(Vector3(length*.576,-.161,1.702*s),Vector3(length*.813,.136,.143),OAK)
			for j in 7:
				_drum(Vector3(.136+.467*j,.047,2.096*s),.047,.041,.032,6,CHROME,.72,.2)
		for x in [.08,length-.08]:
			_box(Vector3(x,.017,0),Vector3(.106,.061,4.53),STEEL_BLUE,.71)
			_box(Vector3(x,.052,0),Vector3(.026,.017,4.43),BRASS,.72,.24)
	for i in 5:
		var x:float=.401+.558*i
		space=base
		if not stars:
			_box(Vector3(x,.007,0),Vector3(.103,.032,4.17),IRON,.66)
			_box(Vector3(x-.032,.024,0),Vector3(.018,.014,4.126),CHROME,.7)
			continue
		for j in 10:
			var z:float=(j-4.5)*.397+.042*((i%2)*2-1)
			space=base*_place(x,z,.409+.13*(j%3),.086)
			_star()
	space=Transform3D.IDENTITY

func _star(live:=true) -> void:
	# Sharpened black stars set edge-on; the red edge dies when chipped.
	var old:=space
	var edge:=FURY if live else STEEL_BLUE
	var light:=1.33 if live else 0.
	for i in 4:
		space=old*Transform3D(Basis(Vector3.BACK,i*PI*.5),Vector3.ZERO)
		var p:=Vector3(-.061,.054,0)
		var q:=Vector3(.054,.061,0)
		var tip:=Vector3(.006,.181,0)
		var ridge:=Vector3(.013,.103,.018)
		var root:=Vector3(0,.025,.018)
		for side in [-1.,1.]:
			var rise:=Vector3(1.,1.,side)
			var a:=p.lerp(ridge*rise,.29)
			_quad(p,tip,a,a,edge,.54,light)
			_quad(a,tip,ridge*rise,ridge*rise,OIL,.64)
			_quad(q,ridge*rise,tip,tip,BLACK,.72)
			_quad(p,root*rise,q,ridge*rise,OIL,.68)
	space=old
	space*=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,0,-.024))
	_drum(Vector3.ZERO,.037,.037,.048,8,edge,.73,light)
	_drum(Vector3.UP*.049,.017,.017,.007,6,BLACK,.77)
	space=old

func _scrap() -> void:
	# The broken shell lies below knee height. Separate the displaced braces
	# and damaged stars from the main pile so it reads at player zoom.
	for j in 24:
		var x:float=rng.randf_range(-1.59,1.59)
		var z:float=rng.randf_range(-1.32,1.32)
		space=_place(x,z,rng.randf_range(-.63,.63),.047+j*.004)
		space*=Transform3D(Basis(Vector3.RIGHT,rng.randf_range(-.044,.044)),Vector3.ZERO)
		var wood:=_jitter(OAK,.27)
		var length:=rng.randf_range(.74,1.42)
		_box(Vector3.ZERO,Vector3(.19,.078,length),wood)
		_box(Vector3(.043,.039,.018),Vector3(.013,.005,.68*length),wood.darkened(.37))
		# Cut each board to uneven splinters, with fresh end grain.
		for k in 4:
			var a:=Vector3(-.095+k*.0475,.039,length*.5)
			var b:=a+Vector3(.0475,0,0)
			var c:=a+Vector3(.034,-.048,rng.randf_range(.044,.188))
			var d:=a-Vector3.UP*.078
			var e:=b-Vector3.UP*.078
			_quad(a,c,b,b,wood.lightened(.14))
			_quad(a,d,c,c,wood)
			_quad(b,c,e,e,wood.lightened(.26))
			_quad(d,e,c,c,wood)
	for s in [-1.,1.]:
		space=_place(.66*s,1.51*s,.18*s,.143)
		space*=Transform3D(Basis(Vector3.RIGHT,-1.51),Vector3.ZERO)
		_shutter()
		space=_place(1.47*s,-.237*s,.217*s,.137)
		_iron_axle(3.19,.052)
		space=_place(-.433*s,.284*s,.573*s,.262)
		_iron_axle(2.72,.051)
		for j in 3:
			space=_place(.424*s+(j-1)*.256,.31*s,.22*j-.35,.298+.026*j)
			space*=Transform3D(Basis(Vector3.RIGHT,-s*(.176-.023*j)),Vector3.ZERO)
			_box(Vector3.ZERO,Vector3(.213,.084,1.84-j*.275),_jitter(OAK,.19))
			_box(Vector3(.033,.051,-.395),Vector3(.13,.026,.787),STEEL_BLUE,.68)
			space*=_place(0,-.245,.46,.102)
			_star(false)
	space=Transform3D.IDENTITY
	for j in 17:
		var p:=Vector3(rng.randf_range(-2.08,2.08),.032,rng.randf_range(-2.08,2.08))
		_drum(p,.047,.053,.047,6,CHROME,.74)
