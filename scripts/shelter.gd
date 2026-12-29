extends "res://scripts/world.gd"

# Floor Two. Emergency accommodation with the bathrooms to either side
# of the west entrance. No vendors. The host owns movement and saves.
const FONT=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
const PAPER=Color("d9d6c9")
const TILE=Color("b5b8b2")
const SLATE=Color("364752")
const GREEN=Color("326b67")
const PAINT=Color("d99038")
const ICE=Color("bdefff")
const OXBLOOD=Color("a84032")
const LAMP=Color("fff1be")
const RAIL=Color("8f9c9d")
const CHROME_TINT=Color("bed0d3")
const CANVAS=Color("858669")
const POST=Color("22232b")
const RED=Color("f03837")
const SPELL=Color("b799ff")
const MAIL_AT=Vector3(-2.5,0,-7.9)
const CHAIR_AT=Vector3(-5.1,0,2.3)
const TABLE_AT=Vector3(4.75,0,2.3)

var _flap:MeshInstance3D
var _flag_arm:MeshInstance3D
var _book:MeshInstance3D
var _glow:OmniLight3D

func build() -> void:
	if _flap: return
	rng.seed=3031
	material.shader=STONE
	_tiles()
	_batch("WhiteTiles")
	_blocks(-14,-11,28,0,true)
	_batch("RearWall")
	_blocks(-14,-2.5,8.5,PI*.5,true)
	_blocks(-14,11,8.5,PI*.5,true)
	_washroom(-6.08,"TOILETTES")
	_washroom(6.08,"DOUCHES")
	_batch("Washrooms")
	_blocks(14,-11,22,-PI*.5,false)
	_blocks(14,11,28,PI,false)
	_batch("Cutaway")
	_display_wall()
	_batch("Broadcasts")
	for row in 2:
		for side in [-1.,1.]:
			for j in 6:
				_field_cot((4.74+j*1.47)*side,-4.994-3.71*row,0)
		_batch("NorthCots%d"%row)
		for j in 13:
			_field_cot((j-6)*1.867,5.22+3.775*row,PI)
		_batch("SouthCots%d"%row)
	_break_table()
	_batch("FoldingTable")
	_wheelchair()
	_batch("Wheelchair")
	_letterbox()
	set_mail(false)
	for x in [-9.,.0,9.]:
		for side in [-1.,1.]:
			_point(Vector3(x,3.13,side*6.17),ICE if side<0 else LAMP,2.68,8.61)
	_point(Vector3(-11.91,2.76,0),LAMP,2.43,6.4)

func set_mail(opened:bool) -> void:
	_flap.rotation.x=PI*.487 if opened else 0.
	_flag_arm.rotation.x=-PI*.5 if opened else 0.
	_book.visible=opened
	_glow.visible=opened

func _tiles() -> void:
	_box(Vector3(0,-.235,0),Vector3(28,.426,22),Color("656668"),VINYL)
	for i in 28:
		for j in 22:
			var p:=Vector3(i-13.5,-.021,j-10.5)
			_box(p,Vector3(.989,.048,.989),_jitter(TILE,.047),VINYL,.055)
			if rng.randf()<.056:
				var a:=p+Vector3(-.492,.026,rng.randf_range(-.25,.25))
				for k in 6:
					var b:=a+Vector3(.164,.0,rng.randf_range(-.061,.061))
					_quad(a,b,b+Vector3.BACK*.013,a+Vector3.BACK*.013,Color("8d908c"),VINYL)
					a=b
	for s in [-1.,1.]:
		_box(Vector3(0,.013,3.54*s),Vector3(27.68,.012,.09),GREEN,VINYL)
		_box(Vector3(0,.013,3.412*s),Vector3(27.68,.011,.047),PAINT,VINYL)
		_box(Vector3(3.866*s,.015,-6.957),Vector3(.108,.011,6.827),GREEN,VINYL)
		_box(Vector3(-13.678,.016,1.766*s),Vector3(.256,.016,1.353),PAINT,VINYL)
	for j in 20:
		_box(Vector3(-13.862,.013,(j-9.5)*.243),Vector3(.225,.018,.204),SLATE,.62)

func _blocks(x:float,z:float,w:float,angle:float,tall:bool) -> void:
	space=_place(x,z,angle)
	var courses:=10 if tall else 2
	var h:=courses*.378
	_box(Vector3(w*.5,h*.5-.146,-.183),Vector3(w,h+.294,.26),Color("696e68"))
	for row in courses:
		var offset:=.0
		while offset<w-.005:
			var span:=minf(w-offset,.419 if row%2==1 and offset==.0 else .84)
			if offset+span>w-.18: span=w-offset
			var tint:=_jitter(Color("a5a9a5") if row>=3 else GREEN,.082)
			_box(Vector3(offset+span*.5,(row+.5)*.378,-.127),Vector3(span-.017,.362,.269),tint)
			offset+=span
	_box(Vector3(w*.5,.092,.01),Vector3(w,.163,.13),SLATE,ENAMEL)
	_box(Vector3(w*.5,h+.012,-.169),Vector3(w,.103,.47),SLATE,ENAMEL)
	_box(Vector3(w*.5,h+.065,-.029),Vector3(w,.017,.031),RAIL,.71)
	if tall:
		_box(Vector3(w*.5,1.171,.029),Vector3(w,.105,.064),PAINT,ENAMEL,.24)
		for y in [3.426,3.567]:
			_box(Vector3(w*.5,y,.127),Vector3(w,.084,.086),RAIL,.68)
		for j in range(1,int(w),3):
			_box(Vector3(j,3.496,.165),Vector3(.071,.367,.105),SLATE,.74)
		for j in range(2,int(w),5):
			_box(Vector3(j,3.143,.108),Vector3(1.92,.204,.29),SLATE,.68)
			for y in [3.081,3.182]:
				_box(Vector3(j,y,.251),Vector3(1.722,.074,.066),ICE,ENAMEL,.99)
	space=Transform3D.IDENTITY

func _notice(at:Vector3,caption:String,w:float,h:float) -> void:
	_box(at,Vector3(w,.605,.091),PAPER,ENAMEL)
	_box(at+Vector3.BACK*.056,Vector3(w-.089,.532,.039),GREEN,ENAMEL)
	var label:=_print_panel(caption,at+Vector3.BACK*.085,h,PAPER)
	label.font=FONT

func _washroom(z:float,caption:String) -> void:
	space=_place(-13.9,z,PI*.5)
	_box(Vector3(0,1.231,.036),Vector3(1.822,2.456,.139),SLATE,.64)
	_box(Vector3(0,1.194,.117),Vector3(1.58,2.358,.076),Color("527976"),ENAMEL)
	_box(Vector3(.605,1.376,.198),Vector3(.066,.68,.094),RAIL,.72)
	_box(Vector3(0,1.839,.156),Vector3(.411,.445,.049),PAPER,ENAMEL)
	_box(Vector3(0,1.839,.182),Vector3(.334,.36,.018),Color("416974"),ENAMEL,.16)
	for i in 5:
		_box(Vector3(0,.221+i*.056,.156),Vector3(1.206,.023,.052),SLATE,.7)
	_notice(Vector3(0,2.72,.094),caption,2.316,.409)
	space=Transform3D.IDENTITY

func _display_wall() -> void:
	var signal_pattern:=Shader.new()
	signal_pattern.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 tint : source_color;
uniform float phase;
void fragment(){
	float line=step(.84,fract(UV.y*42.))*.082;
	float j=floor(UV.x*19.);
	float bar=1.-abs(fract(UV.x*19.)-.5);
	float v=sin(j*.417+phase+TIME*.62)*cos(j*.127+phase+TIME*.38);
	float h=.28+.61*abs(v);
	float y=1.-UV.y;
	float power=step(.64,bar)*step(y,h);
	float cap=step(.64,bar)*step(abs(y-h-.045),.012);
	vec3 glow=mix(vec3(.04,.12,.15),tint*(.46+.59*y),power);
	ALBEDO=mix(glow,vec3(.92,.91,.84),cap)*(1.-line);
}
"""
	for i in 3:
		space=_place((i-1)*2.764,-10.764)
		_box(Vector3(0,2.062,.068),Vector3(.452,1.007,.18),SLATE,.63)
		space*=Transform3D(Basis(Vector3.RIGHT,-.218),Vector3(0,2.036,.246))
		var col:Color=[Color("f7ab49"),MINT,ICE][i]
		_box(Vector3.ZERO,Vector3(2.664,1.569,.199),POST,.67)
		_box(Vector3(0,0,.1),Vector3(2.531,1.445,.026),Color("102e39"),ENAMEL,.36)
		for side in [-1.,1.]:
			_box(Vector3(0,side*.654,.121),Vector3(2.458,.021,.019),col,ENAMEL,.78)
		_box(Vector3(1.21,-.747,.11),Vector3(.084,.02,.018),MINT,ENAMEL,.88)
		var screen:=MeshInstance3D.new()
		var pane:=QuadMesh.new()
		pane.size=Vector2(2.331,1.039)
		screen.mesh=pane
		screen.transform=space*_place(0,.139,0,.081)
		screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var finish:=ShaderMaterial.new()
		finish.shader=signal_pattern
		finish.set_shader_parameter("tint",col)
		finish.set_shader_parameter("phase",i*1.935)
		screen.material_override=finish
		add_child(screen)
		for j in 4:
			_box(Vector3(-.863+j*.579,-.53,.137),Vector3(.49,.028,.018),col,ENAMEL,.51)
	space=_place(0,-10.855)
	_notice(Vector3(-6.771,2.246,.104),"ABRI   DE   SECOURS",4.29,.466)
	_notice(Vector3(6.771,2.246,.104),"ZONE   DE   REPOS",4.29,.466)
	space=Transform3D.IDENTITY

func _field_cot(x:float,z:float,yaw:float) -> void:
	space=_place(x+rng.randf_range(-.048,.048),z+rng.randf_range(-.096,.096),yaw+rng.randf_range(-.036,.036))
	var fabric:=_jitter(CANVAS,.16)
	_box(Vector3(0,.009,.005),Vector3(.967,.008,2.124),Color("9a9b90"),LINEN)
	for side in [-1.,1.]:
		_box(Vector3(.463*side,.413,0),Vector3(.062,.064,2.191),RAIL,.74)
		_box(Vector3(0,.427,1.023*side),Vector3(.949,.049,.073),SLATE,.77)
		for k in [-1.,1.]:
			_bar(Vector3(.437*k,.051,.805*side),Vector3(-.422*k,.428,.805*side),.047,RAIL,.68)
			_box(Vector3(.435*k,.052,.805*side),Vector3(.106,.089,.095),POST,VINYL)
		_box(Vector3(.0,.248,.847*side),Vector3(.075,.076,.058),STEEL,.61)
	_box(Vector3(0,.444,0),Vector3(.913,.062,2.105),SLATE,LINEN)
	_box(Vector3(0,.497,0),Vector3(.868,.08,2.046),fabric,LINEN)
	if rng.randf()>.14:
		var pillow:=_jitter(Color("bcbcae"),.08)
		var frame:=space
		space*=_place(0,-.782,rng.randf_range(-.069,.069))
		var edge:=[Vector3(-.368,0,-.133),Vector3(-.368,0,.133),Vector3(-.307,0,.192),Vector3(.307,0,.192),Vector3(.368,0,.133),Vector3(.368,0,-.133),Vector3(.307,0,-.192),Vector3(-.307,0,-.192)]
		for j in 8:
			var a:Vector3=edge[j]
			var b:Vector3=edge[(j+1)%8]
			var p:=a*.84+Vector3.UP*.645
			var q:=b*.84+Vector3.UP*.645
			_quad(a+Vector3.UP*.536,b+Vector3.UP*.536,q,p,pillow.darkened(.12),LINEN)
			_quad(Vector3.UP*.663,p,q,q,pillow,LINEN)
		space=frame
	var spread:=rng.randf_range(.368,1.463)
	var blanket:Color=_jitter([SLATE,Color("65796f"),Color("707575"),Color("8d745c")][rng.randi_range(0,3)])
	var end:=.984-spread
	_box(Vector3(0,.582,end+spread*.5),Vector3(.885,.089,spread),blanket,LINEN)
	for f in [.055,.138]:
		_box(Vector3(0,.63,end+f),Vector3(.893,.014,.034),CHALK,LINEN)
	for s in [-1.,1.]:
		for j in 6:
			var p:=Vector3(s*.446,.624,end+j*spread/6.)
			var q:=p+Vector3.BACK*spread/6.
			var a:=Vector3(.047*s,-.163+.033*sin(j*2.3),.012)
			var b:=Vector3(.047*s,-.163+.033*sin((j+1)*2.3),.012)
			_quad(p,q,q+b,p+a,blanket,LINEN)
	for j in 8:
		var q:=rng.randf_range(-.48,.921)
		var c:=blanket if q>=end else fabric
		_box(Vector3(rng.randf_range(-.367,.353),.628 if q>=end else .539,q),Vector3(.057,.006,.028),c.lightened(.174),LINEN)
	space=Transform3D.IDENTITY

func _break_table() -> void:
	space=_place(TABLE_AT.x,TABLE_AT.z)
	_box(Vector3(0,.009,0),Vector3(3.016,.007,1.198),Color("8b9189"),LINEN)
	for s in [-1.,1.]:
		for j in [-1.,1.]:
			var foot:=Vector3(1.181*s,.058,.465*j)
			_bar(foot,Vector3(1.054*s,.857,.364*j),.066,RAIL,.73)
			_box(foot,Vector3(.085,.107,.09),BLACK,VINYL)
			_bar(Vector3(.573*s,.846,.384*j),Vector3(1.087*s,.426,.384*j),.046,RAIL,.71)
		_box(Vector3(1.141*s,.264,0),Vector3(.068,.061,.853),RAIL,.66)
	_box(Vector3(0,.849,0),Vector3(3.071,.109,1.12),SLATE,.68)
	_box(Vector3(0,.92,0),Vector3(3.04,.061,1.097),Color("9b7355"),VINYL)
	# Supplies are neutral. Loot and milestone rewards remain in the UI.
	for i in 3:
		_box(Vector3(-1.+.04*i,1.006+i*.106,-.064),Vector3(.58,.102,.784),PAPER if i==1 else GREEN,LINEN)
		_box(Vector3(-1.+.04*i,1.055+i*.106,.18),Vector3(.587,.019,.061),GREEN if i==1 else PAPER,LINEN)
	space*=_place(.353,.034,-.186,.966)
	_box(Vector3.ZERO,Vector3(.663,.029,.821),OXBLOOD,ENAMEL)
	_box(Vector3.UP*.021,Vector3(.612,.018,.768),PAPER,LINEN)
	_box(Vector3(0,.039,-.346),Vector3(.339,.03,.104),RAIL,.73)
	for i in 8:
		_box(Vector3(-.016,.034,-.219+.068*i),Vector3(.423,.008,.017),SLATE,ENAMEL)
	_box(Vector3(.401,.017,0),Vector3(.038,.037,.478),SLATE,ENAMEL)
	space=Transform3D.IDENTITY

func _wheelchair() -> void:
	var frame:=_place(CHAIR_AT.x,CHAIR_AT.z,2.43)
	space=frame
	_box(Vector3(0,.009,.052),Vector3(.906,.008,1.28),Color("888e8c"),LINEN)
	_box(Vector3(0,.583,0),Vector3(.616,.126,.581),SLATE,VINYL)
	_box(Vector3(0,.989,-.275),Vector3(.628,.634,.116),GREEN,VINYL)
	_box(Vector3(0,1.244,-.208),Vector3(.586,.05,.022),PAPER,LINEN)
	for s in [-1.,1.]:
		var x:float=.33*s
		_bar(Vector3(x,.243,-.19),Vector3(x,1.326,-.303),.046,RAIL,.76)
		_bar(Vector3(x,1.323,-.302),Vector3(x,1.333,-.61),.046,RAIL,.74)
		_box(Vector3(x,1.33,-.539),Vector3(.067,.072,.259),BLACK,VINYL)
		_box(Vector3(x,.461,.03),Vector3(.068,.061,.657),RAIL,.76)
		_box(Vector3(x,.756,.177),Vector3(.041,.313,.045),RAIL,.72)
		_box(Vector3(x,.919,.007),Vector3(.099,.07,.519),SLATE,VINYL)
		_bar(Vector3(x,.56,.274),Vector3(x,.179,.564),.044,RAIL,.77)
		_box(Vector3(.227*s,.168,.649),Vector3(.241,.034,.241),SLATE,.67)
		_bar(Vector3(.306*s,.46,.334),Vector3(.286*s,.126,.413),.052,RAIL,.71)
		_bar(Vector3(.3*s,.443,-.27),Vector3(-.3*s,.244,-.27),.043,RAIL,.62)
		space=frame*Transform3D(Basis(Vector3.BACK,-PI*.5*s),Vector3(.292*s,.117,.42))
		_drum(Vector3.ZERO,.112,.112,.059,12,POST,VINYL)
		_drum(Vector3.UP*.06,.067,.067,.022,12,RAIL,.71)
		space=frame*Transform3D(Basis(Vector3.BACK,-PI*.5*s),Vector3(.381*s,.413,-.125))
		_drum(Vector3.ZERO,.074,.073,.112,12,SLATE,.67)
		_drum(Vector3.UP*.11,.045,.039,.034,8,CHROME_TINT,.66)
		for j in 28:
			var a:=TAU*j/28.
			var b:=TAU*(j+1)/28.
			_bar(_spoke(a,.377,.041),_spoke(b,.377,.041),.064,POST)
			_bar(_spoke(a,.321,.078),_spoke(b,.321,.078),.025,CHROME_TINT,.77)
			if j%2==0:
				_bar(_spoke(a,.04,.063),_spoke(a+.077,.369,.041),.014,RAIL,.71)
		space=frame
	space=Transform3D.IDENTITY

func _letterbox() -> void:
	# Black rural box with an arched tin roof. The door and flag are baked
	# about independent pivots so restores can set either end state instantly.
	var origin:=_place(MAIL_AT.x,MAIL_AT.z)
	space=origin
	_box(Vector3(0,.032,0),Vector3(.649,.055,.619),SLATE,.56)
	_box(Vector3(0,.578,0),Vector3(.195,1.149,.213),OAK)
	_box(Vector3(0,1.042,0),Vector3(.208,.134,1.153),WOOD)
	_bar(Vector3(0,.607,.081),Vector3(0,.987,.48),.137,WOOD)
	_box(Vector3(0,1.161,0),Vector3(.779,.128,1.241),POST,.68)
	_box(Vector3(0,1.236,-.559),Vector3(.766,.194,.109),POST,.66)
	for s in [-1.,1.]:
		_box(Vector3(.352*s,1.389,0),Vector3(.078,.446,1.202),POST,.61)
		_box(Vector3(.388*s,1.204,0),Vector3(.026,.043,1.196),RAIL,.71)
		for j in [-1.,1.]:
			_drum(Vector3(.237*s,.059,.209*j),.037,.037,.039,6,CHROME_TINT,.71)
	_box(Vector3(0,1.401,-.581),Vector3(.72,.417,.049),POST,.62)
	for j in 20:
		var a:=PI*j/20.
		var b:=PI*(j+1)/20.
		var center:=Vector3(0,1.593,-.603)
		var p:=center+Vector3(cos(a),sin(a),0)*.392
		var q:=center+Vector3(cos(b),sin(b),0)*.392
		var dz:=Vector3.BACK*1.206
		_quad(p,q,q+dz,p+dz,POST,.71)
		_quad(center,p,q,q,POST,.64)
		_bar(p+dz,q+dz,.032,RAIL,.78)
		_bar(p,q,.038,BLACK,.74)
	_batch("MailboxPost")
	_box(Vector3(0,.194,0),Vector3(.719,.402,.054),POST,.68)
	for j in 20:
		var a:=PI*j/20.
		var b:=PI*(j+1)/20.
		var center:=Vector3(0,.39,.025)
		var p:=center+Vector3(cos(a),sin(a),0)*.363
		var q:=center+Vector3(cos(b),sin(b),0)*.363
		_quad(center,p,q,q,POST,.69)
		_bar(p,q,.022,SLATE,.68)
	_box(Vector3(0,.714,.059),Vector3(.168,.064,.096),RAIL,.67)
	_box(Vector3(0,.374,.038),Vector3(.408,.231,.019),PAPER,ENAMEL,.31)
	for s in [-1.,1.]:
		_bar(Vector3(.194*s,.474,.056),Vector3(0,.341,.056),.023,GREEN)
		_bar(Vector3(.194*s,.263,.055),Vector3(.058*s,.379,.055),.021,GREEN)
	_batch("MailboxDoor")
	_flap=get_child(-1)
	_flap.position=MAIL_AT+Vector3(0,1.193,.614)
	_box(Vector3(0,.455,0),Vector3(.058,.945,.068),RED,ENAMEL,.62)
	_box(Vector3(0,.855,.161),Vector3(.071,.211,.333),RED,ENAMEL,.53)
	_box(Vector3(0,.004,0),Vector3(.088,.143,.121),RED,ENAMEL,.29)
	_box(Vector3(.064,.0,.0),Vector3(.044,.063,.073),RAIL,.67)
	_batch("MailFlag")
	_flag_arm=get_child(-1)
	_flag_arm.position=MAIL_AT+Vector3(.427,1.467,.267)
	space=origin*_place(0,.763,-.035,1.318)
	_box(Vector3.ZERO,Vector3(.492,.107,.625),PAPER,LINEN,.22)
	for s in [-1.,1.]:
		_box(Vector3(0,.066*s,0),Vector3(.517,.031,.651),Color("532877"),VINYL,.43)
		_box(Vector3(.208*s,.085,0),Vector3(.022,.017,.567),BRASS,.76,.56)
		_box(Vector3(0,.085,.271*s),Vector3(.431,.017,.019),BRASS,.76,.56)
	_box(Vector3(-.244,0,0),Vector3(.046,.144,.648),Color("62358d"),VINYL,.42)
	_ring(.128,.143,.091,24,.059,SPELL,.42,.98)
	for j in 4:
		var a:=PI*.5*j
		_quad(_spoke(a,.172,.092),_spoke(a+.785,.041,.092),Vector3.UP*.092,_spoke(a-.785,.041,.092),SPELL,.52,1.26)
	_batch("Spellbook")
	_book=get_child(-1)
	_glow=_point(MAIL_AT+Vector3(.18,1.685,.765),SPELL,4.42,2.36)
