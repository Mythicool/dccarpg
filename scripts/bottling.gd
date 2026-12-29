extends "res://scripts/world.gd"

# Free-standing props for the second-floor filling room. Their parent owns
# placement, pickups and collision. All dimensions are in local game units.
const FONT=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
const CREAM=Color("f0deba")
const CHINA=Color("efe8cb")
const INK=Color("121d2a")
const COBALT=Color("244560")
const GLAZE=Color("985436")
const GREEN=Color("126c64")
const FOAM=Color("fdf1c1")
const RED=Color("cf342e")
const AMBER=Color("ffb23b")
const COPPER=Color("b7663e")
const CHROME=Color("bcc4bc")
const SLATE=Color("475466")
const SUN=Color("ffe490")

var _kind:=""
var _flame:Node3D
var _whole:MeshInstance3D
var _broken:MeshInstance3D

func setup(kind:String="jug") -> void:
	if not _kind.is_empty(): return
	_kind=kind
	rng.seed=3233
	material.shader=STONE
	match kind:
		"dice":
			_stakes()
			_batch("Roll")
		"stash":
			_crate_and_leaflet()
			_batch("ConsultantStock")
		"vat":
			_tub()
			_batch("FillingTub")
			_accessories()
			_batch("BucketsAndJugs")
		"door":
			_doorway()
			_batch("IndustrialFrame")
			_doors()
			_batch("Shut")
			_whole=get_child(-1)
			_wreckage()
			_batch("Sundered")
			_broken=get_child(-1)
			set_broken(false)
		"jug":
			_stoneware()
			_batch("CeramicJug")
			_flame=Node3D.new()
			_flame.name="Flame"
			add_child(_flame)
			var first:=get_child_count()
			_torch(Vector3.UP*.712,.77,3.,3.12)
			for i in range(get_child_count()-1,first-1,-1):
				get_child(i).reparent(_flame,false)
			set_lit(false)
		_:
			push_error("Unknown bottling prop '%s'"%kind)
	set_process(not fires.is_empty())

func set_lit(lit:bool) -> void:
	if _flame: _flame.visible=lit

func set_broken(broken:bool) -> void:
	if _whole:
		_whole.visible=not broken
		_broken.visible=broken

# Outward-facing round metalwork. Start from the current local +Z face.
func _stud(p:Vector3,r:float,c:=BRASS) -> void:
	var old:=space
	space*=Transform3D(Basis(Vector3.RIGHT,PI*.5),p)
	_drum(Vector3.ZERO,r,r*.83,r*.59,8,c,.73,.16)
	space=old

func _chevrons(p:Vector3,k:float,c:Color) -> void:
	for j in 2:
		for side in [-1.,1.]:
			var a:=p+Vector3(0,.091*j,.0)*k
			var b:=a+Vector3(.083*side,-.052,.0)*k
			var dy:=Vector3.DOWN*.034*k
			_quad(a,b,b+dy,a+dy,c,ENAMEL,.45)

func _stoneware() -> void:
	# Two-tone glaze, loop handle and the same gold stamp as the crate.
	var levels:=[[0.,.181],[.038,.217],[.339,.224],[.385,.226],
		[.425,.216],[.521,.151],[.557,.084],[.632,.074],[.641,.093],[.698,.091]]
	for j in levels.size()-1:
		var low=levels[j]
		var high=levels[j+1]
		var c:=CHINA if j<3 and j>0 else GLAZE
		for i in 16:
			var a:=TAU*i/16.
			var b:=TAU*(i+1)/16.
			_quad(_spoke(a,low[1],low[0]),_spoke(a,high[1],high[0]),_spoke(b,high[1],high[0]),_spoke(b,low[1],low[0]),c,ENAMEL,.246)
	_drum(Vector3.UP*.698,.092,.087,.011,16,COPPER,.22)
	_drum(Vector3.UP*.708,.058,.055,.052,10,CHALK,LINEN)
	_drum(Vector3.UP*.349,.226,.227,.015,16,COBALT,ENAMEL,.22)
	_drum(Vector3.UP*.039,.219,.219,.016,16,GLAZE,ENAMEL,.25)
	# Cap the foot so tumbling items stay solid when viewed from beneath.
	for i in 16:
		var a:=_spoke(i*TAU/16.,.181)
		var b:=_spoke((i+1)*TAU/16.,.181)
		_quad(Vector3.ZERO,a,b,b,GLAZE,ENAMEL)
	var handle_center:=Vector3(.157,.518,0)
	for i in 12:
		var a:=2.452-i*.343
		var b:=a-.343
		var side_a:=Vector3(cos(a),sin(a),0)
		var side_b:=Vector3(cos(b),sin(b),0)
		for j in 6:
			var p:=TAU*j/6.
			var q:=TAU*(j+1)/6.
			var v:=Vector3.BACK*.026*sin(p)+handle_center
			var w:=Vector3.BACK*.026*sin(q)+handle_center
			var r:=.116+.026*cos(p)
			var t:=.116+.026*cos(q)
			_quad(v+side_a*r,v+side_b*r,w+side_b*t,w+side_a*t,GLAZE,ENAMEL,.24)
	_box(Vector3(0,.214,.216),Vector3(.201,.193,.023),GREEN,ENAMEL)
	_chevrons(Vector3(0,.209,.232),.93,AMBER)

func _pip_face(p:Vector3,basis:Basis,n:int) -> void:
	var old:=space
	space*=Transform3D(basis,p)
	for x in [-1,0,1]:
		for z in [-1,0,1]:
			var filled:bool=(x==0 and z==0 and n%2==1) or (x*z==1 and n>1) or (x*z== -1 and n>=4) or (x!=0 and z==0 and n==6)
			if filled:
				_drum(Vector3(.096*x,0,.096*z),.031,.03,.005,10,RED if n==1 else INK,ENAMEL)
	space=old

func _die(value:int) -> void:
	var old:=space
	# Beveled corners around the three visible faces of each ivory cube.
	var edge:=.169
	var inset:=.148
	for j in 3:
		var normal:Vector3=[Vector3.UP,Vector3.RIGHT,Vector3.BACK][j]
		var across:Vector3=[Vector3.RIGHT,Vector3.BACK,Vector3.UP][j]
		var along:=normal.cross(across)
		for s in [-1.,1.]:
			var a:Vector3=normal*s*edge
			var x:=across*inset
			var z:=along*inset
			_quad(a-x-z,a+x-z,a+x+z,a-x+z,CREAM,ENAMEL,.17)
			for k in [-1.,1.]:
				var b:Vector3=a+x*k
				var c:Vector3=normal*s*inset+across*k*edge
				_quad(b+z,b-z,c-z,c+z,CHALK,ENAMEL,.16)
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			for y in [-1.,1.]:
				var p:=Vector3(x,y,z)*inset
				var delta:=edge-inset
				var a:=p+Vector3(x*delta,0,0)
				var b:=p+Vector3(0,y*delta,0)
				var c:=p+Vector3(0,0,z*delta)
				_quad(a,b,c,c,CHALK,ENAMEL)
	_pip_face(Vector3.UP*edge,Basis.IDENTITY,value)
	_pip_face(Vector3.BACK*edge,Basis(Vector3.RIGHT,PI*.5),4)
	_pip_face(Vector3.RIGHT*edge,Basis(Vector3.BACK,-PI*.5),2 if value==6 else 1)
	_pip_face(Vector3.LEFT*edge,Basis(Vector3.BACK,PI*.5),5 if value==6 else 6)
	_pip_face(Vector3.FORWARD*edge,Basis(Vector3.RIGHT,-PI*.5),3)
	space=old

func _stakes() -> void:
	# Scuffed cloth, two distinct rolls and uneven stacks of copper and gold.
	_box(Vector3(0,.027,0),Vector3(1.688,.034,1.139),GREEN,LINEN)
	for s in [-1.,1.]:
		_box(Vector3(.761*s,.046,0),Vector3(.016,.009,.97),CHALK,LINEN)
		_box(Vector3(0,.046,.478*s),Vector3(1.536,.009,.016),CHALK,LINEN)
	space=_place(-.329,.082,.31,.215)
	_die(6)
	space=_place(.112,-.08,-.226,.215)
	_die(5)
	space=Transform3D.IDENTITY
	for pile in [[.526,-.23,6],[.479,.033,4],[.602,.275,2],[.121,.306,1],[-.322,-.292,1],[-.585,-.202,1]]:
		for j in int(pile[2]):
			var p:=Vector3(pile[0]+rng.randf_range(-.014,.014),.049+j*.041,pile[1])
			var col:=COPPER if j%3==1 else BRASS
			_drum(p,.121,.119,.036,14,col,.72,.23)
			_drum(p+Vector3.UP*.037,.083,.078,.004,12,OLD_GOLD,.61,.16)
			_box(p+Vector3.UP*.042,Vector3(.03,.008,.095),SUN,.69,.29)

func _crate_and_leaflet() -> void:
	var bin:=_place(-.279,-.124)
	space=bin
	_box(Vector3(0,.063,0),Vector3(1.81,.099,1.261),WOOD)
	for x in [-.825,.825]:
		for z in [-.55,.55]:
			_box(Vector3(x,.391,z),Vector3(.117,.758,.12),WOOD)
	for s in [-1.,1.]:
		for j in 3:
			var y:=.186+.216*j
			_box(Vector3(.893*s,y,0),Vector3(.092,.192,1.355),_jitter(OAK),0.,.168)
			_box(Vector3(0,y,.637*s),Vector3(1.812,.192,.083),_jitter(OAK),0.,.168)
		_box(Vector3(0,.743,.632*s),Vector3(1.864,.067,.126),CHALK)
		_box(Vector3(.864*s,.743,0),Vector3(.139,.067,1.255),CHALK)
		_box(Vector3(.721*s,.435,.688),Vector3(.121,.69,.054),SLATE,.73)
		for j in 3:
			_stud(Vector3(.721*s,.186+.216*j,.713),.031)
	_box(Vector3(0,.391,.69),Vector3(.742,.457,.029),GREEN,ENAMEL)
	_chevrons(Vector3(0,.374,.71),1.89,AMBER)
	for i in 3:
		for j in [-1.,1.]:
			space=bin*_place((i-1)*.544,j*.264,rng.randf_range(-.34,.34),.113)
			_stoneware()
	space=_place(.907,-.357,.3,.016)
	_stoneware()
	# A stray leaflet with a tongue-in-cheek recruitment tree.
	space=_place(.907,.522,-.047,.028)
	_box(Vector3.ZERO,Vector3(.581,.031,.807),CREAM,LINEN)
	_box(Vector3(0,.021,-.291),Vector3(.537,.012,.162),GREEN,ENAMEL)
	_box(Vector3(0,.021,.272),Vector3(.53,.012,.168),RED,ENAMEL)
	for row in 3:
		for col in row+1:
			_drum(Vector3((col-row*.5)*.135,.019,-.124+row*.112),.054,.046,.013,8,AMBER if row==0 else GREEN,ENAMEL,.14)
	for line in [["REV-UP",-.294,.137],["RECRUIT  TWO!",.272,.088]]:
		var text:=_print_panel(line[0],Vector3(0,.036,line[1]),line[2],CHINA)
		text.font=FONT
		text.rotate_object_local(Vector3.RIGHT,-PI*.5)
	space=Transform3D.IDENTITY

func _hoop(y:float,r:float,h:float,edges:int,col:Color) -> void:
	# Open staves need an annular band, not a lid.
	for j in edges:
		var a:=TAU*j/edges
		var b:=TAU*(j+1)/edges
		var p:=_spoke(a,r,y)
		var q:=_spoke(b,r,y)
		var dy:=Vector3.UP*h
		_quad(p,p+dy,q+dy,q,col,.77)
		_quad(p+dy,_spoke(a,r-.053,y+h),_spoke(b,r-.053,y+h),q+dy,col,.76,.18)

func _tub() -> void:
	_drum(Vector3.UP*.016,1.717,1.636,.104,32,INK,.55)
	_drum(Vector3.UP*.117,1.536,1.637,.229,32,WOOD)
	for j in 32:
		var a:float=(j+.012)*TAU/32.
		var b:float=(j+.988)*TAU/32.
		var h:=rng.randf_range(1.683,1.754)
		var p:=_spoke(a,1.432,.233)
		var q:=_spoke(b,1.432,.233)
		var u:=_spoke(a,1.613,h)
		var v:=_spoke(b,1.613,h)
		var r:=_spoke(a,1.508,h)
		var t:=_spoke(b,1.508,h)
		var col:=_jitter(Color("975034"),.199)
		_quad(p,u,v,q,col,0.,.119)
		_quad(u,r,t,v,col.lightened(.22))
		_quad(r,_spoke(a,1.406,.26),_spoke(b,1.406,.26),t,col.darkened(.22))
		_quad(p,_spoke(a,1.406,.26),r,u,WOOD)
		_quad(q,v,t,_spoke(b,1.406,.26),WOOD)
	for band in [[.294,1.505],[.734,1.563],[1.433,1.643]]:
		_hoop(band[0],band[1],.146,32,SLATE)
		_hoop(band[0]+.036,band[1]+.008,.026,32,BRASS)
		for j in 16:
			var angle:float=j*TAU/16.+.093
			space=_place(0,0,angle)
			_stud(Vector3(0,band[0]+.099,band[1]-.017),.043,CHROME)
	space=Transform3D.IDENTITY
	_drum(Vector3.UP*1.263,1.467,1.492,.231,48,Color("c28230"),ENAMEL,.41)
	_surface()
	for j in 86:
		var angle:=rng.randf()*TAU
		var r:=rng.randf_range(1.174,1.447) if j<60 else rng.randf_range(.06,1.214)
		var width:=rng.randf_range(.029,.107)
		var p:=_spoke(angle,r,1.495)
		_drum(p,width,width*.64,width*.54,7,_jitter(FOAM,.115),ENAMEL,.27)
	_drum(Vector3(0,.922,1.681),.119,.114,.326,12,COPPER,.77)
	_box(Vector3(0,.936,1.726),Vector3(.232,.218,.61),COPPER,.74)
	_drum(Vector3(0,.747,1.976),.117,.116,.256,12,COPPER,.71)
	_drum(Vector3(0,.757,1.976),.139,.14,.056,12,BRASS,.74)
	_drum(Vector3(0,1.217,1.681),.079,.072,.147,10,CHROME,.69)
	space=_place(0,1.681,0,1.376)
	_hoop(0,.257,.075,20,RED)
	for j in 5:
		_bar(Vector3.UP*.032,_spoke(j*TAU/5.,.233,.032),.051,RED)
	_drum(Vector3.ZERO,.083,.062,.094,8,CHROME,.78)
	space=Transform3D.IDENTITY

func _bucket() -> void:
	for j in 12:
		var a:=j*TAU/12.
		var b:=(j+1)*TAU/12.
		_quad(_spoke(a,.239,.018),_spoke(a,.296,.466),_spoke(b,.296,.466),_spoke(b,.239,.018),_jitter(CHROME),.68)
	_hoop(.426,.314,.056,12,CHROME)
	_drum(Vector3.UP*.044,.211,.209,.033,12,SLATE,.68)
	for j in 12:
		var a:=j*PI/12.
		var b:=(j+1)*PI/12.
		_bar(Vector3(cos(a)*.291,.394+.32*sin(a),0),Vector3(cos(b)*.291,.394+.32*sin(b),0),.025,CHROME,.77)

func _surface() -> void:
	# A single animated surface over the vat, with static foam caps above
	# the waterline. Clip it to the inner rim rather than the outer staves.
	var liquid:=MeshInstance3D.new()
	var disc:=QuadMesh.new()
	disc.size=Vector2(2.98,2.98)
	liquid.mesh=disc
	liquid.position=Vector3.UP*1.5
	liquid.rotation.x=-PI*.5
	liquid.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sheen:=ShaderMaterial.new()
	sheen.shader=Shader.new()
	sheen.shader.code="""
shader_type spatial;
render_mode unshaded;
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	if(r>.991) discard;
	float t=TIME*.65;
	float eddy=sin(18.*p.x+sin(t+17.*p.y))*.56+.44*cos(14.*p.y-t);
	float ripple=sin(34.*r+eddy*2.-t*2.);
	vec3 amber=mix(vec3(.41,.181,.042),vec3(.79,.474,.122),.69+.14*ripple+.12*eddy);
	float rim=smoothstep(.85,.96,r+eddy*.11+ripple*.036);
	vec3 cream=mix(vec3(.86,.66,.35),vec3(.99,.94,.72),.6+.31*eddy);
	ALBEDO=mix(amber,cream,rim);
}
"""
	liquid.material_override=sheen
	add_child(liquid)

func _accessories() -> void:
	space=_place(.0,1.997,.97)
	_bucket()
	space=_place(-1.262,1.663,.36)
	_bucket()
	for p in [[1.471,1.456],[1.133,1.974],[1.799,1.919],[-1.923,.956],[-2.295,.497]]:
		space=_place(p[0],p[1],rng.randf_range(-.36,.526),.014)
		_stoneware()
	# Oversized fantasy pipework, alternating steel cuffs and copper shapes.
	for s in [-1.,1.]:
		space=_place(s*1.946,-1.256,PI*.5*s)
		var h:float=2.421 if s>0 else 2.127
		_drum(Vector3.UP*.017,.328,.31,.16,12,SLATE,.72)
		_drum(Vector3.UP*.175,.169,.161,h-.172,14,COPPER,.74)
		for y in [.238,.893,h-.243]:
			_drum(Vector3.UP*y,.221,.218,.109,14,BRASS,.73)
		_box(Vector3(0,h,-.683),Vector3(.283,.281,1.476),COPPER,.69)
		for z in [.0,-1.325]:
			_box(Vector3(0,h,z),Vector3(.392,.395,.379),SLATE,.64)
			_box(Vector3(0,h+.197,z),Vector3(.232,.047,.233),BRASS,.75)
		_drum(Vector3(0,1.911,-1.325),.136,.144,h-1.86,10,COPPER,.74)
	space=Transform3D.IDENTITY

func _doorway() -> void:
	# Backplate sits forward of the regular wall fittings. The center stays
	# dark through the breached door, even when mounted on a solid wall.
	_box(Vector3(0,1.807,.369),Vector3(5.998,3.625,.058),Color("070916"),ENAMEL)
	_box(Vector3(0,.087,.64),Vector3(6.095,.148,.789),SLATE,.71)
	_box(Vector3(0,.164,.859),Vector3(5.738,.031,.087),BRASS,.79,.35)
	for s in [-1.,1.]:
		var x:float=s*2.723
		_box(Vector3(x,1.876,.596),Vector3(.62,3.699,.456),COBALT,.68)
		_box(Vector3(x,1.824,.825),Vector3(.409,3.176,.071),INK,.61)
		_box(Vector3(x,1.815,.884),Vector3(.238,2.556,.098),COPPER,.66)
		_box(Vector3(x,1.815,.942),Vector3(.087,2.397,.019),AMBER,ENAMEL,1.24)
		for h in [.381,1.453,2.498,3.391]:
			_box(Vector3(x,h,.717),Vector3(.697,.231,.494),SLATE,.74)
			_stud(Vector3(x,h,.966),.116,BRASS)
		for h in [.422,3.263]:
			_bar(Vector3(x-s*.201,h,.758),Vector3(x-s*.595,h+(.404 if h<1. else -.404),.758),.184,BRASS,.72)
	_box(Vector3(0,3.541,.644),Vector3(6.072,.408,.539),COBALT,.71)
	_box(Vector3(0,3.731,.674),Vector3(6.161,.099,.572),COPPER,.74)
	_box(Vector3(0,3.482,.919),Vector3(4.815,.094,.052),RED,ENAMEL,1.13)
	for i in 15:
		var x:float=(i-7)*.297
		_box(Vector3(x,3.754,.793),Vector3(.167,.256,.341),SLATE,.69)
	_box(Vector3(0,3.578,.917),Vector3(1.823,.557,.142),INK,.63)
	for s in [-1.,1.]:
		_stud(Vector3(.796*s,3.561,.986),.082)
	var nameplate:=_print_panel("REV-UP",Vector3(0,3.587,.998),.43,SUN)
	nameplate.font=FONT

func _doors() -> void:
	for s in [-1.,1.]:
		var x:float=1.21*s
		_box(Vector3(x,1.722,.469),Vector3(2.371,3.277,.127),COBALT,.68)
		for j in 6:
			_box(Vector3((.324+j*.34)*s,1.776,.547),Vector3(.309,2.936,.077),_jitter(GLAZE,.16),.37)
		for y in [.41,1.764,3.085]:
			_box(Vector3(x,y,.614),Vector3(2.097,.176,.146),SLATE,.76)
			for k in 5:
				_stud(Vector3((.396+k*.417)*s,y,.692),.058)
		for z in [.103,2.31]:
			_box(Vector3(z*s,1.789,.605),Vector3(.14,3.094,.171),SLATE,.68)
		_box(Vector3(.056*s,1.789,.688),Vector3(.036,3.124,.027),RED,ENAMEL,.93)
		for y in [.818,2.681]:
			_drum(Vector3(2.365*s,y-.261,.751),.138,.139,.522,12,BRASS,.69)
			_box(Vector3(2.221*s,y,.679),Vector3(.567,.221,.115),COBALT,.72)
			_stud(Vector3(2.031*s,y,.738),.071)
		for j in [-1.,1.]:
			_bar(Vector3(1.976*s,1.742+.947*j,.651),Vector3(.47*s,1.742+.107*j,.656),.112,COPPER,.69)
	space=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,1.78,.716))
	_drum(Vector3.ZERO,.785,.745,.135,32,SLATE,.78)
	_drum(Vector3.UP*.133,.611,.59,.069,32,INK,.69)
	_ring(.642,.697,.141,36,.027,AMBER,.58,.7)
	for j in 16:
		var a:=j*TAU/16.
		_bar(_spoke(a,.744,.085),_spoke(a,.858,.085),.114,COPPER,.78)
	space=Transform3D.IDENTITY
	_chevrons(Vector3(0,1.73,.923),4.61,AMBER)

func _wreckage() -> void:
	for s in [-1.,1.]:
		for i in 3:
			var x:float=s*(1.613+i*.282)
			var h:=rng.randf_range(1.431,2.81)
			_box(Vector3(x,.164+h*.5,.513),Vector3(.267,h,.177),_jitter(GLAZE),.26,.21)
			var a:=Vector3(x-.128,h+.164,.598)
			var b:=Vector3(x+.128,h+.164,.598)
			var c:=a+Vector3(.094,.29,.124)
			_quad(a,b,c,c,OAK)
		_bar(Vector3(2.44*s,2.876,.687),Vector3(1.48*s,2.167,.84),.114,BRASS,.74)
		_drum(Vector3(2.39*s,.819,.695),.134,.138,.488,10,BRASS,.68)
		for j in 4:
			var h:float=.218+j*.076
			_bar(Vector3(.23*s,h,.547),Vector3((1.983-j*.184)*s,h,.903),.105,_jitter(OAK))
		_box(Vector3(2.172*s,.391,.631),Vector3(.339,.432,.298),SLATE,.7)
