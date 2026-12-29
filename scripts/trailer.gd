extends "res://scripts/world.gd"

# The private trailer is represented as an open dollhouse. The room stays
# fixed in local space; only the horizon beyond the bathroom porthole moves.
const NAVY=Color("18223b")
const VIOLET=Color("35284d")
const OCEAN=Color("285798")
const ROYAL=Color("224588")
const VELVET=Color("396fc5")
const WINE=Color("7a3550")
const GOLD=Color("cf924a")
const SUN=Color("ffcc77")
const CREAM=Color("f8e1c7")
const PEARL=Color("9ccbcc")
const CYAN=Color("74eaf8")
const SEA=Color("215264")
const RASPBERRY=Color("d65968")
const CHROME=Color("a0bbd2")
const WATER=Color("83cfff")
const SHADE=Color("0f101d")
var _built:=false
var _treats:MeshInstance3D

func build() -> void:
	if _built: return
	_built=true
	rng.seed=272825
	material.shader=STONE
	_deck()
	_batch("GreenRoom")
	_cabin()
	_batch("Hull")
	_bathroom()
	_batch("Bathroom")
	_window()
	_batch("Porthole")
	_couch()
	_batch("BlueVelvet")
	_coffee()
	_batch("CoffeeTable")
	_biscuits()
	_batch("CatTreats")
	_treats=get_child(-1)
	_bar_cart()
	_batch("Drinks")
	_camera_door()
	_batch("Shutter")
	_point(Vector3(1,2.44,-2),CREAM,4.8,6.4)
	_point(Vector3(5.81,2.57,-4.18),SUN,5.1,5.43)
	_point(Vector3(9.12,2.71,.91),Color("ffc98f"),5.2,5.48)
	_point(Vector3(-5.78,2.7,-3.29),WATER,4.2,5.38)
	_point(Vector3(-2.91,1.87,-4.52),CYAN,3.5,4.82)
	_point(Vector3(-6.7,2.47,2.16),SUN,6.1,6.48)
	_point(Vector3(1.66,2.31,4.85),Color("c989ed"),3.42,7.12)

func set_treats(shown:bool) -> void:
	_treats.visible=shown

func _deck() -> void:
	_box(Vector3(0,-.148,0),Vector3(16,.28,12),SHADE,ENAMEL)
	for j in 24:
		var z:=j*.5-5.75
		var x:=-8.
		while x<7.996:
			var length:=minf(8.-x,rng.randf_range(1.52,3.3))
			if x+length>7.73: length=8.-x
			_box(Vector3(x+length*.5,-.043,z),Vector3(length-.009,.094,.493),_jitter(Color("5e3844"),.12),VINYL,.055)
			x+=length
	for inset in [.51,.648]:
		for s in [-1.,1.]:
			_box(Vector3((8.-inset)*s,.015,0),Vector3(.04,.01,12.-inset*2),GOLD,.62,.22)
			_box(Vector3(0,.015,(6.-inset)*s),Vector3(16.-inset*2,.01,.04),GOLD,.62,.22)
	# Quarter-fans in the empty corners keep the approach clear, echoing
	# the fluting above the couch. The deck is still flush underfoot.
	for corner in [[-7.26,5.26,0.],[7.26,5.26,PI*.5]]:
		space=_place(corner[0],corner[1],corner[2])
		for i in 12:
			var a:float=-PI*.5*i/12.
			var b:float=-PI*.5*(i+1)/12.
			for r in [.68,1.94,2.115]:
				_quad(_spoke(a,r,.022),_spoke(b,r,.022),_spoke(b,r+.036,.022),_spoke(a,r+.036,.022),GOLD,ENAMEL,.26)
			_quad(_spoke(a,.73,.022),_spoke(a-.021,.73,.022),_spoke(b+.024,1.864,.022),_spoke(a-.033,1.864,.022),WINE if i%2 else VIOLET,LINEN,.28)
			_quad(_spoke(a,1.985,.022),_spoke(b,1.985,.022),_spoke((a+b)*.5,2.095,.022),_spoke((a+b)*.5,2.095,.022),SUN,ENAMEL,.23)
	# A large woven oval gives the lounge its own warmth and contrast.
	space=_place(1.145,-.467).scaled_local(Vector3(.679,1,.999))
	_drum(Vector3.UP*.013,3.739,3.71,.029,96,VIOLET,LINEN,.16)
	_ring(3.54,3.65,.044,80,.008,GOLD,LINEN,.36)
	_ring(3.26,3.34,.046,80,.0,CREAM,LINEN,.14)
	_ring(3.03,3.153,.046,80,.09,WINE,LINEN,.22)
	for j in 36:
		var a:=TAU*j/36.
		var w:=.054
		_quad(_spoke(a,3.525,.048),_spoke(a+w,3.44,.048),_spoke(a,3.34,.048),_spoke(a-w,3.44,.048),SUN if j%3==0 else WINE,LINEN,.23)
	for s in [-1.,1.]:
		for j in 3:
			var n:=j*.26
			var a:=Vector3(.3*s,.048,2.69-n)
			var b:=Vector3(2.75*s,.048,.37-n)
			var c:=Vector3(2.75*s,.048,.419-n)
			var d:=Vector3(.3*s,.048,2.739-n)
			_quad(a,b,c,d,Color("654668"),LINEN,.22)
	space=Transform3D.IDENTITY

func _cabin() -> void:
	# Full-height far banks and low foreground sills for the combat camera.
	for k in 4:
		space=[_place(0,-6),_place(-8,0,PI*.5),_place(0,6,PI),_place(8,0,-PI*.5)][k]
		var tall:=k<2
		var width:=16. if k%2==0 else 12.
		var h:=3.45 if tall else .49
		_box(Vector3(0,h*.5-.22,-.146),Vector3(width,.44+h,.292),NAVY,ENAMEL)
		for j in int(width):
			var x:=j+.5-width*.5
			var bath:bool=(k==0 and x< -1.) or (k==1 and x>2.)
			var col:=SEA if bath else WINE if k==0 else VIOLET
			_box(Vector3(x,h*.5,.017),Vector3(.98,h-.05,.068),_jitter(col),VINYL,.14)
			_box(Vector3(x+.491,h*.5,.05),Vector3(.021,h,.048),GOLD,.63,.19)
		for y in [.18,h-.076]:
			_box(Vector3(0,y,.046),Vector3(width,.129,.142),NAVY,ENAMEL)
			_box(Vector3(0,y+.052,.118),Vector3(width,.048,.059),GOLD,.67,.27)
		_box(Vector3(0,h+.017,-.06),Vector3(width+.13,.118,.502),NAVY,ENAMEL)
		_box(Vector3(0,h+.077,.101),Vector3(width,.028,.054),SUN,ENAMEL,.84)
		if tall:
			_box(Vector3(0,3.141,.106),Vector3(width,.076,.079),CREAM,ENAMEL,.76)
			for j in int(width/2):
				_box(Vector3(2*j-width*.5+1.,.607,.063),Vector3(1.807,.506,.036),NAVY,ENAMEL)
	# Brass rays and a fluted wall beneath warm shaded sconces.
	space=_place(1,-5.83)
	_box(Vector3(0,1.84,.0),Vector3(4.62,2.24,.1),NAVY,ENAMEL)
	for s in [-1.,1.]:
		for i in 9:
			var lo:=Vector3(s*(.12+.091*i),.766,.061)
			var hi:=Vector3(s*(.14+.23*i),2.887-.014*i*i,.061)
			_bar(lo,hi,.045,GOLD,.57)
		for y in [.739,2.927]:
			_box(Vector3(0,y,.074),Vector3(4.63,.054,.059),GOLD,.74,.31)
		_box(Vector3(2.28*s,1.84,.076),Vector3(.067,2.21,.069),GOLD,.74,.22)
		_wall_lamp(Vector3(1.913*s,1.771,.238))
	space=_place(-7.81,1.75,PI*.5)
	for x in [-2.4,.0,2.4]:
		_wall_lamp(Vector3(x,1.93,.176))
	space=Transform3D.IDENTITY

func _wall_lamp(p:Vector3) -> void:
	_box(p-Vector3.BACK*.13,Vector3(.303,1.15,.192),NAVY,ENAMEL)
	_drum(p-Vector3.UP*.402,.135,.135,.799,10,CREAM,ENAMEL,1.34)
	for s in [-1.,1.]:
		_drum(p+Vector3.UP*(s*.405-.078),.184,.184,.156,10,GOLD,.68,.43)
		_box(p+Vector3(.123*s,0,.081),Vector3(.031,.764,.042),GOLD,.63,.16)

func _bathroom() -> void:
	# Keep the cutaway bathroom partition low and the approach to the
	# sealed port clear at x=-3. A pair of brass jambs marks the opening.
	for i in 10:
		for j in 7:
			var tile:=PEARL if (i+j)%2==0 else Color("86a7ac")
			_box(Vector3(-7.675+.65*i,.02,-5.7+.6*j),Vector3(.633,.039,.582),tile,ENAMEL,.063)
	for col in [[-5.988,4.011],[-1.732,.471]]:
		_box(Vector3(col[0],.264,-1.81),Vector3(col[1],.533,.156),SEA,ENAMEL)
		_box(Vector3(col[0],.557,-1.81),Vector3(col[1],.054,.199),GOLD,.67,.24)
	_box(Vector3(-1.512,.331,-3.888),Vector3(.197,.664,4.198),SEA,ENAMEL)
	_box(Vector3(-1.512,.687,-3.888),Vector3(.224,.067,4.22),GOLD,.62,.26)
	for x in [-3.987,-1.99]:
		_drum(Vector3(x,.015,-1.81),.123,.107,.618,12,SEA,ENAMEL)
		_drum(Vector3(x,.631,-1.81),.138,.101,.114,12,GOLD,.69,.28)
	# Vanity with inset sink and chromed tap.
	space=_place(-6.04,-5.343)
	_box(Vector3(0,.513,0),Vector3(2.236,.975,.856),SEA,ENAMEL)
	for side in [-1.,1.]:
		_box(Vector3(.538*side,.535,.432),Vector3(1.03,.811,.058),NAVY,ENAMEL)
		_box(Vector3(.252*side,.736,.496),Vector3(.121,.043,.083),GOLD,.66)
	_box(Vector3(0,1.034,.0),Vector3(2.415,.114,.951),CREAM,ENAMEL)
	_drum(Vector3.UP*1.092,.308,.374,.113,24,PEARL,ENAMEL)
	_drum(Vector3.UP*1.207,.316,.313,.009,24,SEA,ENAMEL)
	_drum(Vector3(0,1.088,-.386),.046,.046,.363,10,CHROME,.78)
	_box(Vector3(0,1.435,-.274),Vector3(.078,.071,.263),CHROME,.78)
	_box(Vector3(0,2.1,-.511),Vector3(2.177,1.21,.089),GOLD,.79,.28)
	_box(Vector3(0,2.1,-.449),Vector3(2.089,1.118,.05),Color("3d7284"),.88,.13)
	for j in 2:
		_box(Vector3(.746,1.176+.148*j,.0),Vector3(.413,.142,.59),CREAM if j==0 else SEA,LINEN)
	# Litter tray with scooped granular fill and a slatted scoop beside it.
	space=_place(-6,-3.935,.08)
	_box(Vector3(0,.137,0),Vector3(1.372,.189,.809),SEA,ENAMEL)
	_box(Vector3(0,.239,0),Vector3(1.336,.038,.749),Color("b2a37f"),LINEN)
	for s in [-1.,1.]:
		_box(Vector3(.689*s,.206,0),Vector3(.069,.274,.843),CREAM,ENAMEL)
		_box(Vector3(0,.206,.412*s),Vector3(1.426,.274,.071),CREAM,ENAMEL)
	for j in 69:
		_box(Vector3(rng.randf_range(-.61,.61),.257,rng.randf_range(-.333,.333)),Vector3(.051,.036,.054),_jitter(CHALK,.35),LINEN)
	_box(Vector3(.958,.088,.119),Vector3(.056,.062,.48),SEA,ENAMEL)
	for j in 4:
		_box(Vector3(.871+j*.057,.081,-.16),Vector3(.034,.048,.206),SEA,ENAMEL)
	space=Transform3D.IDENTITY

func _window() -> void:
	# The apparent window is a procedural night horizon on a sealed disc.
	space=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(-3,1.795,-5.819))
	_drum(Vector3.ZERO,1.072,1.003,.135,56,NAVY,.61)
	_drum(Vector3.UP*.133,1.009,.972,.098,56,GOLD,.74,.17)
	_ring(.913,.98,.237,52,.0,SUN,.66,.54)
	_drum(Vector3.UP*.234,.861,.827,.081,56,NAVY,.67)
	_ring(.792,.82,.317,52,.0,CYAN,ENAMEL,.73)
	for i in 12:
		_drum(_spoke(TAU*i/12,.9,.235),.04,.03,.052,6,CHROME,.77,.3)
	var horizon:=MeshInstance3D.new()
	horizon.name="NightAtSea"
	var pane:=QuadMesh.new()
	pane.size=Vector2(1.618,1.618)
	horizon.mesh=pane
	horizon.position=Vector3(-3,1.795,-5.497)
	horizon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish:=ShaderMaterial.new()
	finish.shader=Shader.new()
	finish.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment() {
	vec2 p=UV-.5;
	if(length(p)>.491) discard;
	p.y+=sin(TIME*.8)*.021+sin(TIME*.47)*p.x*.054;
	vec3 color=mix(vec3(.015,.033,.117),vec3(.139,.36,.51),smoothstep(-.45,.07,p.y));
	vec2 cell=p*21.;
	float s=hash(floor(cell));
	vec2 offset=vec2(hash(floor(cell)+27.),hash(floor(cell)+45.));
	float star=1.-smoothstep(.008,.136,length(fract(cell)-.17-.66*offset));
	color+=vec3(.87,.92,1.)*star*step(.72,s)*(.81+.19*sin(TIME*1.1+71.*s));
	if(p.y>.031) {
		float depth=p.y-.031;
		color=mix(vec3(.033,.195,.31),vec3(.01,.034,.089),depth*1.94);
		float layer=log(.15+depth)*15.;
		float glide=sin(TIME*.72+floor(layer)*4.)*.13;
		vec2 sea=vec2(5.3*(p.x+glide),layer);
		float wave=step(.54,hash(floor(sea)))*(1.-smoothstep(.038,.18,abs(fract(layer)-.5)));
		color+=vec3(.14,.46,.59)*wave*smoothstep(.02,.31,fract(sea.x))*(1.-smoothstep(.62,.98,fract(sea.x)));
		color+=vec3(.43,.67,.85)*(1.-smoothstep(.0,.009,depth));
	}
	ALBEDO=color;
}
"""
	horizon.material_override=finish
	add_child(horizon)
	space=Transform3D.IDENTITY

# Eight rounded profiles, with a softer seam all the way around each pillow.
# The same form makes a seat, a reclining back and the two rolled arms.
func _cushion(size:Vector3,tone:Color,trim:Color) -> void:
	var loops:Array[PackedVector3Array]=[]
	var h:=size.y*.5
	var r:=minf(.19,minf(size.x,size.z)*.37)
	for level in [[-.97,.99],[-.83,.45],[-.46,.103],[-.14,0.],[.048,.039],[.13,-.035],[.26,.03],[.68,.22],[.91,.61],[1.,.99]]:
		var inset:float=level[1]*r*.58
		var row:=PackedVector3Array()
		for j in 4:
			var center:=Vector3((1. if j in [0,3] else -1.)*(size.x*.5-r),h*level[0],(1. if j<2 else -1.)*(size.z*.5-r))
			for k in 5:
				var a:=PI*.5*(j+k*.25)
				row.append(center+_spoke(a,r-inset))
		loops.append(row)
	for i in loops.size()-1:
		var tint:Color=trim if i==4 else tone.darkened(.08) if i<4 else tone
		for j in 20:
			var next:=(j+1)%20
			_quad(loops[i][j],loops[i+1][j],loops[i+1][next],loops[i][next],tint,LINEN,.33)
	for j in 20:
		var next:=(j+1)%20
		_quad(Vector3.UP*h*1.071,loops[9][next],loops[9][j],loops[9][j],tone,LINEN,.34)
		_quad(Vector3.DOWN*h,loops[0][j],loops[0][next],loops[0][next],tone,LINEN,.09)

func _couch() -> void:
	var seat:=_place(1,-3)
	space=seat
	_box(Vector3(0,.056,0),Vector3(3.993,.014,1.548),SHADE,LINEN)
	_box(Vector3(0,.194,0),Vector3(3.865,.196,1.233),NAVY,ENAMEL)
	_box(Vector3(0,.253,0),Vector3(3.928,.066,1.282),GOLD,.67,.32)
	space=seat*_place(0,0,0,.353)
	_cushion(Vector3(4.125,.231,1.446),ROYAL,OCEAN)
	for i in 3:
		var dx:float=(i-1)*1.08
		space=seat*_place(dx,.115,0,.551)
		_cushion(Vector3(1.092,.348,1.246),VELVET,CHROME)
		space=seat*_place(dx,-.556,0,1.028)
		space*=Transform3D(Basis(Vector3.RIGHT,PI*.5-.168),Vector3.ZERO)
		_cushion(Vector3(1.101,.457,1.296),ROYAL,VELVET)
		for j in [-1.,0.,1.]:
			for k in [-1.,1.]:
				var z:float=k*.284+j*.014
				_drum(Vector3(.285*j,.24,z),.045,.035,.021,8,OCEAN,LINEN,.32)
				_drum(Vector3(.285*j,.259,z),.023,.019,.016,8,SUN,.76,.19)
	for s in [-1.,1.]:
		space=seat*_place(1.838*s,0,0,.728)
		_cushion(Vector3(.469,.831,1.5),ROYAL,VELVET)
		space=seat*_place(1.826*s,.003,0,1.141)
		_cushion(Vector3(.583,.361,1.584),VELVET,CHROME)
		space=seat*_place(1.261*s,-.012,-.181*s,1.021)
		space*=Transform3D(Basis(Vector3.FORWARD,.237*s)*Basis(Vector3.RIGHT,1.3),Vector3.ZERO)
		_cushion(Vector3(.688,.297,.69),WINE if s>0 else SEA,SUN)
		_drum(Vector3.UP*.15,.061,.049,.035,12,GOLD,.7,.42)
	space=Transform3D.IDENTITY

func _coffee() -> void:
	space=_place(1,-1)
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var p:=Vector3(.949*s,.06,.29*j)
			_drum(p,.091,.062,.083,10,GOLD,.77)
			_drum(p+Vector3.UP*.08,.056,.086,.352,10,SEA,.52)
		_box(Vector3(.948*s,.262,0),Vector3(.067,.061,.609),GOLD,.71)
	var top:=space
	space=top.scaled_local(Vector3(2.066,1.,1.))
	_drum(Vector3.UP*.471,.642,.682,.084,48,GOLD,.73,.21)
	_drum(Vector3.UP*.556,.68,.658,.082,48,NAVY,ENAMEL,.11)
	_ring(.587,.616,.641,48,.0,SUN,.64,.38)
	space=top*_place(.069,-.053,0,.64)
	_drum(Vector3.ZERO,.249,.408,.151,26,PEARL,ENAMEL,.33)
	_drum(Vector3.UP*.148,.413,.409,.036,26,SUN,.68,.31)
	_drum(Vector3.UP*.187,.36,.36,.005,26,WINE,VINYL)
	space=top*_place(-.693,.118,-.24,.641)
	_box(Vector3(0,.219,0),Vector3(.361,.452,.179),RASPBERRY,VINYL,.18)
	_box(Vector3(0,.447,0),Vector3(.386,.055,.117),SUN,.52,.48)
	_box(Vector3(0,.274,.092),Vector3(.27,.156,.017),WINE,VINYL)
	var label:=_print_panel("PURRFECT",Vector3(0,.272,.106),.077,CREAM)
	label.font=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
	space=top*_place(.868,.053,0,.649)
	_drum(Vector3.ZERO,.142,.146,.034,20,GOLD,.72)
	_drum(Vector3.UP*.035,.094,.127,.251,20,CREAM,ENAMEL)
	_drum(Vector3.UP*.286,.108,.106,.006,20,WOOD,ENAMEL)
	for j in 8:
		var a:=PI*j/8.
		var b:=PI*(j+1)/8.
		_bar(Vector3(.089+.104*sin(a),.17+.073*cos(a),0),Vector3(.089+.104*sin(b),.17+.073*cos(b),0),.028,CREAM)
	space=Transform3D.IDENTITY

func _biscuits() -> void:
	for row in [[11,.26,.832],[5,.124,.832],[1,0.,.832],[8,.196,.877],[3,.071,.877]]:
		for i in row[0]:
			var a:float=TAU*i/row[0]+row[0]*.172
			var p:=_spoke(a,row[1],row[2])
			space=_place(1.069+p.x,-1.053+p.z,a,p.y)
			_drum(Vector3.ZERO,.067,.059,.046,6,_jitter(BRASS,.18),LINEN,.16)
			_drum(Vector3.UP*.045,.025,.021,.008,6,WOOD,LINEN)
	space=Transform3D.IDENTITY

func _bar_cart() -> void:
	space=_place(5.795,-5.165)
	_box(Vector3(0,.592,0),Vector3(3.259,1.144,1.023),NAVY,ENAMEL)
	for j in 14:
		_box(Vector3((j-6.5)*.221,.618,.529),Vector3(.183,.789,.039),SEA,VINYL)
	for s in [-1.,1.]:
		_box(Vector3(s*1.593,.592,.535),Vector3(.081,1.083,.112),GOLD,.69,.22)
	for y in [.187,1.074]:
		_box(Vector3(0,y,.52),Vector3(3.197,.068,.062),GOLD,.69,.22)
	_box(Vector3(0,1.191,0),Vector3(3.476,.14,1.157),SEA,ENAMEL)
	_box(Vector3(0,1.27,0),Vector3(3.482,.051,1.163),CREAM,ENAMEL)
	for i in 2:
		var y:=1.842+i*.651
		_box(Vector3(0,y,-.525),Vector3(3.375,.083,.327),NAVY,ENAMEL)
		_box(Vector3(0,y,-.354),Vector3(3.34,.037,.038),SUN,ENAMEL,.79)
		for j in 11:
			if (i+j)%5==2: continue
			var tint:Color=[SEA,WINE,GOLD,PEARL][(i+j)%4]
			var p:=Vector3((j-5)*.274,y+.043,-.503)
			var h:=rng.randf_range(.222,.308)
			_drum(p,.089,.084,h,9,tint,ENAMEL,.28)
			_drum(p+Vector3.UP*.094,.09,.09,.081,9,CREAM,LINEN,.16)
			_drum(p+Vector3.UP*h,.084,.044,.067,9,tint,ENAMEL,.21)
			_drum(p+Vector3.UP*(h+.061),.041,.041,.125,9,tint,ENAMEL,.19)
			_drum(p+Vector3.UP*(h+.176),.046,.046,.052,9,GOLD,.76,.32)
	for j in 3:
		var p:=Vector3(.764+.268*j,1.302,.171)
		_drum(p,.102,.047,.041,12,CHROME,.76)
		_drum(p+Vector3.UP*.033,.022,.021,.128,9,CHROME,.72)
		_drum(p+Vector3.UP*.159,.034,.126,.167,12,PEARL,ENAMEL,.22)
		_drum(p+Vector3.UP*.319,.13,.128,.022,12,SUN,.82,.35)
	var plate:=Vector3(-.802,1.301,.03)
	_drum(plate,.319,.431,.116,24,GOLD,.72,.28)
	for j in 9:
		var p:=plate+_spoke(j*TAU*.618,.255*sqrt(j/9.),.221-.087*j/9.)
		var tint:Color=[SUN,RASPBERRY,Color("80b167")][j%3]
		_drum(p,.078,.144,.128,10,tint,VINYL,.19)
		_drum(p+Vector3.UP*.128,.144,.077,.106,10,tint,VINYL,.23)
		_drum(p+Vector3.UP*.231,.024,.017,.069,6,WOOD)
	space=Transform3D.IDENTITY

func _camera_door() -> void:
	# Camera-shutter blades on both sides of the cutaway studio door.
	var frame:=_place(8.,0,PI*.5,1.673)
	for s in [-1.,1.]:
		space=frame*Transform3D(Basis(Vector3.RIGHT,PI*.5*s),Vector3.ZERO)
		_drum(Vector3.ZERO,1.685,1.638,.128,56,NAVY,ENAMEL)
		_ring(1.408,1.596,.135,56,.0,GOLD,.69,.16)
		_ring(1.374,1.416,.143,52,.0,RASPBERRY,ENAMEL,.96)
		_ring(1.155,1.317,.15,48,.016,SEA,.68,.17)
		for j in 10:
			var a:=j*TAU*.1
			var b:=(j+1)*TAU*.1
			var p:=_spoke(a,1.134,.144)
			var q:=_spoke(b,1.134,.144)
			var r:=_spoke(b+.73,.149,.155)
			var t:=_spoke(a+.73,.149,.155)
			var color:=Color("607895") if j%2==0 else Color("384867")
			_quad(p,q,r,t,color,.68,.28)
			_bar(p,t,.024,GOLD,.74)
			_drum(_spoke(a,1.51,.137),.043,.039,.036,6,CHROME,.63,.19)
		_drum(Vector3.UP*.144,.161,.145,.071,10,SHADE,.7)
		_drum(Vector3.UP*.216,.079,.065,.021,10,RASPBERRY,ENAMEL,1.56)
	space=Transform3D.IDENTITY
	for s in [-1.,1.]:
		_box(Vector3(8,.871,1.592*s),Vector3(.36,1.698,.21),NAVY,ENAMEL)
		_box(Vector3(8,.037,1.51*s),Vector3(.46,.072,.685),GOLD,.74,.29)
