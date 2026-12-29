extends "res://scripts/mob_mesh.gd"
## Rustic sling carrier. Local +Z forward, with a shared indexed mesh.
## The caller launches the actual projectile at attack = 0.50.

const BARK := Color("7b3f1e")
const WOOD := Color("ef9d48")
const BRASS := Color("ebaf49")
const PINE := Color("153b35")
const MOSS := Color("38814e")
const FADE := Color("80ac54")
const CREAM := Color("edddae")
const INK := Color("231923")
const BOOT := Color("32222c")
const TAN := Color("975339")
const RUST := Color("b53c24")
const GOLD := Color("ffbb34")
const SKIN := Color("ec986e")
const PINK := Color("c64546")
const HAIR := Color("84402c")
const COPPER := Color("ce5824")
const GRIP := Vector3(.247,.488,.338)
const POUCH := Vector3(-.066,.599,.249)
const SIDES := [-1.,1.]
static var _mesh: ArrayMesh
static var _porter_mesh: ArrayMesh
static var _shader: Shader
var _mat: ShaderMaterial
var _phase: float
var _raised := false
var _porter := false

func setup(porter:=false) -> void:
	if _mat: return
	_porter=porter
	_phase = float(get_instance_id()%983)*.618034
	if not _shader:
		_shader = Shader.new()
		_shader.code = RIG
	var body:=_porter_mesh if porter else _mesh
	if not body:
		_begin_mesh()
		_overalls()
		for s in SIDES:
			_leg(s)
			_arm(s)
		_rocks()
		_face_and_cap()
		if porter:
			_cargo()
		else:
			_slingshot()
		body = _end_mesh()
		if porter: _porter_mesh=body
		else: _mesh=body
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("porter",porter)
	_mat.set_shader_parameter("raised",_raised)
	_attach("JugCarrier" if porter else "Slinger",body,_mat,.88)
	pose(0.,0.,0.,0.,0.,0.)

func set_raised(value: bool) -> void:
	_raised = value
	if _mat: _mat.set_shader_parameter("raised",value)

func set_livery(wear:float) -> void:
	_mat.set_shader_parameter("wear",wear)

func pose(t: float, move: float, attack: float, hurt: float, fall: float, dead: float) -> void:
	var down := smoothstep(.03,.94,dead)
	var live := 1.-down
	var step := clampf(move,0.,1.)*live
	var phase := t*(11. if _raised else 19.)+_phase
	var breath := sin(t*5.12+_phase)*live
	var blink := smoothstep(.985,.999,sin(t*3.47+_phase))*live
	var draw := smoothstep(.015,.343,attack)*(1.-smoothstep(.584,.91,attack))*live
	var snap := smoothstep(.431,.5,attack)*(1.-smoothstep(.50,.614,attack))*live
	var free := smoothstep(.439,.5,attack)*(1.-smoothstep(.665,.937,attack))*live
	var recoil := smoothstep(.449,.563,attack)*(1.-smoothstep(.611,.907,attack))*live
	_mat.set_shader_parameter("gait",Vector4(sin(phase)*step,cos(phase)*step,breath,blink))
	# The same hand-control channel drives the lift on the unarmed variant.
	_mat.set_shader_parameter("shot",Vector4(0.,attack*live,0.,0.) if _porter else Vector4(draw,snap,free,recoil))
	_mat.set_shader_parameter("state",Vector3(clampf(hurt,0.,1.)*live,clampf(fall,0.,1.)*live,down))

const RIG := """
shader_type spatial;
uniform bool raised;
uniform bool porter;
uniform float wear=0.;
uniform vec4 gait;
uniform vec4 shot;
uniform vec3 state;
varying float gloss;
varying float glow;
varying vec3 rest;
varying float eye;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

mat3 link_basis(vec3 axis) {
	vec3 along = normalize(axis);
	vec3 side = normalize(cross(along,vec3(1.,0.,0.)));
	return mat3(side,cross(along,side),along);
}

void vertex() {
	vec3 p = VERTEX;
	rest = p;
	int joint = int(round(UV.x));
	float w = UV.y;
	float stride = gait.x;
	float breath = gait.z;
	float hurt = state.x;
	float slump = state.y;
	float dead = state.z;
	float draw = shot.x;
	float snap = shot.y;
	float loose = shot.z;
	float kick = shot.w;
	float mass = 1.;
	float spectral = raised ? (1.-dead) : 0.;
	gloss = UV2.x;
	glow = UV2.y*(1.-dead);
	eye = 0.;
	// Both ends of the two elastic bands are constrained to these hand targets.
	vec3 left = vec3(-.139*draw, .206*draw, .243*draw)
		+ vec3(.014*stride, .022*breath+.015*gait.y, -.074*stride-.053*kick);
	vec3 right = vec3(-.055*draw-.151*kick, .296*draw-.074*kick, .014*draw-.141*kick)
		+ vec3(.012*stride,.013*breath,.055*stride);
	// Both palms and the jug travel together. The two elbow chains keep their
	// different rest lengths while the carrier raises the label for inspection.
	vec3 load_offset = vec3(.022*stride,.012*breath+.018*gait.y+.232*snap,.064*snap-.019*stride);
	if (porter) {
		left = vec3(.178,.465,.377)-vec3(.247,.488,.338)+load_offset;
		right = vec3(-.178,.465,.377)-vec3(-.102,.599,.226)+load_offset;
	}
	left += vec3(-.269,.099,.09)*dead;
	right += vec3(.061,-.038,.09)*dead;
	vec3 anchor = vec3(-.066,.599,.249);
	vec3 released = vec3(.247,.713,.385)+left+vec3(0.,-.031*(1.-snap),.048*snap);
	vec3 pocket = mix(anchor+right,released,loose);
	float nod = -.09*breath+.045*stride-.159*hurt-.23*slump+.178*spectral;
	if (joint == 1 || joint == 2) {
		float side = joint == 1 ? 1. : -1.;
		p.z += w*side*(.149*stride+.044*draw+.087*dead);
		p.y += w*.094*max(0.,side*gait.y);
		p.x += w*side*(.029*draw+.049*slump);
		mass -= w;
	} else if (joint == 3 || joint == 4) {
		p += joint==3 ? left : right;
	} else if (joint == 16) {
		p += load_offset;
	} else if (joint >= 12 && joint <= 15) {
		// Two oriented links per arm. Keep the cross sections round even when
		// the elbow reverses direction between loading and aiming.
		bool front = joint<14;
		bool forearm = joint==13 || joint==15;
		vec3 shoulder = vec3(front ? .181 : -.181,.615,.017);
		vec3 elbow = front ? vec3(.289,.468,.109) : vec3(-.286,.472,.092);
		vec3 palm = front ? vec3(.247,.488,.338) : vec3(-.102,.599,.226);
		vec3 shift = front ? left : right;
		vec3 bend = shift*.45;
		bend += front ? vec3(.012*draw,.122*draw,.047*draw)
			: vec3(-.025*draw,.199*draw+.034*kick,-.12*draw);
		vec3 origin = forearm ? elbow : shoulder;
		vec3 axis = forearm ? palm-elbow : elbow-shoulder;
		vec3 delta = forearm ? shift-bend : bend;
		mat3 frame = link_basis(axis+delta)*transpose(link_basis(axis));
		float distance_along = dot(p-origin,axis)/dot(axis,axis);
		p = origin+frame*(p-origin)+distance_along*delta;
		p -= distance_along*(frame*axis-axis);
		if (forearm) p += bend;
		NORMAL = frame*NORMAL;
	} else if (joint == 5) {
		p += mix(pocket-anchor,left,w);
	} else if (joint == 6) {
		p += pocket-anchor;
	} else if (joint == 7) {
		// Hide the held stone while the host's projectile is travelling.
		p = pocket+(p-anchor)*(1.-smoothstep(.83,.998,loose));
	} else if (joint == 8 || joint == 9 || joint == 10) {
		if (joint==9) {
			float close = max(dead,raised ? 0. : gait.w);
			p.y = mix(p.y,.882,close*.94);
			p.z -= close*.025;
			eye = 1.-close;
		} else if (joint==10) {
			p.y += (.014*breath+.018*gait.y-.036*hurt)*w;
			p.x += .016*w*stride;
		}
		mat2 pivot = turn(nod);
		p.yz = pivot*(p.yz-vec2(.72,.012))+vec2(.72,.012);
		NORMAL.yz = pivot*NORMAL.yz;
		p.x += .024*breath+.037*draw;
		p.z -= .044*draw;
	} else if (joint==11) {
		p.z -= .107*stride*w;
		p.x -= .035*abs(gait.y)*w;
	}
	p.y += mass*(.014*breath+.039*abs(stride)-.047*draw-.043*hurt-.145*slump);
	p.z += mass*(.042*draw-.113*hurt+.08*slump+.058*spectral);
	p.x += mass*(.024*stride+.05*spectral*breath);
	mat2 topple = turn(1.58*dead);
	p.xy = topple*(p.xy-vec2(0.,.389))+vec2(0.,.389-.238*dead);
	NORMAL.xy = topple*NORMAL.xy;
	if (joint==11) p.y += .185*dead;
	p.y=max(.004,p.y);
	VERTEX=p;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	// Sun-faded or dark green caps and dungarees. Leave the glaze alone.
	float wool=smoothstep(.01,.19,paint.g-max(paint.r,paint.b));
	paint*=1.+wear*wool*vec3(.53,.19,-.28);
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float weave = sin(rest.x*387.+rest.z*191.)*sin(rest.y*409.);
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.28);
	float spectral = raised ? 1.-state.z : 0.;
	vec3 spirit = vec3(.19,.93,.92);
	paint = mix(paint,dot(paint,vec3(.22,.69,.09))*vec3(.41,.81,.92),spectral*.87);
	ALBEDO=paint*(1.+weave*.048-.27*state.z);
	ROUGHNESS=.79-.52*gloss;
	METALLIC=.61*gloss;
	EMISSION=paint*(.092+glow)+rim*vec3(.19,.245,.26)+vec3(.98,.61,.42)*state.x
		+vec3(.41,.096,.022)*shot.x*(1.-spectral)
		+spirit*spectral*(.097+.61*rim+1.45*eye);
}
"""

func _overalls() -> void:
	_part(0)
	_sweep([Y*.289,Y*.366,Y*.441,Y*.54,Y*.613,Y*.659,Y*.718],
		[.119,Vector2(.176,.144),Vector2(.183,.166),Vector2(.159,.142),
		Vector2(.192,.134),Vector2(.198,.123),Vector2(.1,.104)],
		[PINE,MOSS,MOSS,FADE,RUST,RUST,BARK],14)
	# Bib front and a repaired pocket, with the seam stitches left exposed.
	_sweep([Y*.429+Z*.061,Y*.517+Z*.082,Y*.613+Z*.096,Y*.63+Z*.088],
		[Vector2(.167,.113),Vector2(.143,.087),Vector2(.136,.057),Vector2(.134,.052)],
		[PINE,MOSS,MOSS,FADE],12)
	_sweep([Vector3(.029,.497,.173),Vector3(.022,.546,.168),Vector3(.011,.573,.161)],
		[Vector2(.036,.009),Vector2(.067,.014),Vector2(.064,.014)],[PINE,PINE,FADE],7)
	_sweep([Y*.4,Y*.42,Y*.449,Y*.46],[Vector2(.187,.17),Vector2(.197,.188),
			Vector2(.198,.19),Vector2(.192,.186)],[BOOT,TAN,TAN,BOOT],16)
	_part(0,.71,.09)
	_oval(Vector3(0,.431,.186),Vector3(.054,.034,.014),BRASS,8,4)
	_oval(Vector3(0,.431,.192),Vector3(.037,.02,.013),BOOT,8,4)
	_sweep([Vector3(-.047,.431,.205),Vector3(.014,.431,.205)],[.006,.008],BRASS,5)
	for s in SIDES:
		_part(0)
		var p:=Vector3(.096*s,.6,.134)
		_sweep([p,p+Vector3(.026*s,.074,-.035),p+Vector3(.029*s,.101,-.132),
				p+Vector3(.026*s,.058,-.235),p+Vector3(-.056*s,-.129,-.283)],
			[Vector2(.033,.019),Vector2(.029,.026),Vector2(.029,.017),Vector2(.031,.022),Vector2(.033,.018)],
			[PINE,FADE,MOSS,PINE,FADE],7)
		_part(0,.67,.13)
		_oval(p+Z*.017,Vector3(.023,.024,.012),BRASS,6,4)
	_part(0)
	_sweep([Vector3(0,.68,0),Vector3(0,.699,.009),Vector3(0,.726,.022)],
		[Vector2(.145,.129),Vector2(.162,.14),Vector2(.14,.123)],[BARK,RUST,WOOD],12)

func _leg(s: float) -> void:
	var foot := Vector3(s*.114,.055,.061)
	_part(1 if s>0. else 2)
	_sweep([Vector3(s*.078,.357,0),Vector3(s*.094,.296,.02),Vector3(s*.113,.236,.053),
			Vector3(s*.117,.187,.024),Vector3(s*.122,.141,.007),Vector3(s*.119,.104,.013)],
		[.091,.096,.08,.074,.079,.059],[PINE,MOSS,MOSS,PINE,MOSS,FADE],10,[0.,.27,.51,.71,.85,1.])
	var knee := Vector3(s*.115,.235,.129)
	if s<0.:
		_sweep([knee-Y*.047-Z*.018,knee+X*.008,knee+Y*.038-Z*.006],
			[Vector2(.039,.012),Vector2(.054,.012),Vector2(.036,.016)],[TAN,BARK,TAN],6,[.68,.52,.35])
		for j in 3:
			var p := knee+Vector3(-.018+.021*j,.026,.014)
			_sweep([p,p+Vector3(-.006,.017,-.001)],[.004,.004],CREAM,4,[.39,.34])
	else:
		for j in 3:
			var p := Vector3(.084+.031*j,.164,.069)
			_sweep([p,p+Vector3(.008,.006*sin(j)-.048,.015)],[.019,.002],FADE,5,[.78,1.])
	_part(1 if s>0. else 2,.38)
	_sweep([foot-Y*.048,foot-Y*.025,foot+Y*.019,foot+Y*.052,foot+Y*.085],
		[Vector2(.089,.146),Vector2(.093,.152),Vector2(.089,.146),Vector2(.076,.094),Vector2(.071,.073)],
		[INK,TAN,BOOT,INK,BOOT],10)
	_part(1 if s>0. else 2,.71,.12)
	var buckle := foot+Vector3(0,.042,.082)
	_oval(buckle,Vector3(.057,.022,.044),BRASS,8,4)
	_oval(buckle+Y*.008,Vector3(.033,.019,.024),INK,7,4)
	_sweep([buckle+Vector3(-.044,.022,.007),buckle+Vector3(.01,.027,.009)],[.007,.007],BRASS,5)

func _rocks() -> void:
	_part(11)
	var p := Vector3(-.194,.365,-.085)
	_sweep([p-Y*.087,p-Y*.054,p+Y*.024,p+Y*.073,p+Y*.094],
		[.049,.096,.099,.065,.076],[BOOT,BARK,TAN,BOOT,TAN],10,[1.,.82,.39,.14,0.])
	_sweep([p+Y*.053,p+Y*.062,p+Y*.076],[.082,.084,.077],[BARK,WOOD,BARK],10,[.18,.156,.126])
	_part(0)
	for i in 5:
		var q:=p+Vector3(.042*sin(2.4*i),.089+.013*sin(i),.041*cos(2.4*i))
		_oval(q,Vector3(.032,.034,.027),Color("9ba2a8") if i%2 else Color("575364"),6,4)

func _arm(s: float) -> void:
	var left := s>0.
	var joint := 3 if left else 4
	var shoulder := Vector3(s*.181,.615,.017)
	var elbow := Vector3(.289,.468,.109) if left else Vector3(-.286,.472,.092)
	var hand := GRIP if left else POUCH+Vector3(-.036,0,-.023)
	var sleeve := RUST if left else WOOD
	_part(0)
	_oval(shoulder,Vector3(.074,.078,.081),sleeve)
	_part(12 if left else 14)
	_sweep([shoulder.lerp(elbow,-.126),shoulder,shoulder.lerp(elbow,.31),shoulder.lerp(elbow,.89),elbow],
		[.061,.081,.079,.063,.046],[BARK,sleeve,sleeve,BARK,BARK],10)
	_oval(elbow,Vector3(.058,.059,.056),sleeve)
	_part(13 if left else 15)
	_sweep([elbow,elbow.lerp(hand,.34),elbow.lerp(hand,.78),hand],
		[.052,.05,.037,.043],[BARK,SKIN,TAN,SKIN],10)
	_sweep([elbow.lerp(hand,.012),elbow.lerp(hand,.127),elbow.lerp(hand,.218)],
		[.061,.067,.059],[TAN,CREAM,TAN] if left else [BARK,RUST,BARK],9)
	_part(joint)
	_oval(hand,Vector3(.059,.068,.059),SKIN)
	for j in [-1.,0.,1.]:
		var p := hand+Vector3(s*.044,.026*j,.013)
		_sweep([p,p+Z*.046,p+Vector3(-s*.037,-.004,.058)],[.021,.018,.012],[TAN,SKIN,SKIN],6,[],Y)

func _slingshot() -> void:
	_part(3)
	# Asymmetric fork carved from a branch, with a stop knot and wrapped grips.
	_sweep([GRIP+Vector3(.018,-.134,-.022),GRIP-Y*.082,GRIP+Y*.056,GRIP+Y*.11+Z*.023],
		[.029,.024,.027,.033],[BARK,WOOD,BARK,WOOD],8)
	_sweep([GRIP-Y*.111,GRIP-Y*.086,GRIP-Y*.078],[.031,.034,.029],[BOOT,BRASS,BOOT],7)
	for side in SIDES:
		var tip := GRIP+Vector3(side*.128,.225,.047)
		_part(3)
		_sweep([GRIP+Y*.076+Z*.011,GRIP+Vector3(side*.089,.128,.031),
				tip-Y*.047,tip+Y*.032],
			[.031,.027,.021,.018],[BARK,WOOD,BARK,WOOD],7)
		_sweep([tip-Y*.025,tip-Y*.016,tip,tip+Y*.017,tip+Y*.027],
			[.026,.028,.025,.028,.024],[BOOT,GOLD,BOOT,GOLD,BOOT],8)
		_part(5,.03,.26)
		_sweep([POUCH,POUCH.lerp(tip,.5),tip],[.012,.009,.011],[RUST,GOLD,CREAM],5,[0.,.5,1.])
	_part(6)
	_oval(POUCH,Vector3(.058,.032,.031),BOOT,8,4)
	_part(7,.41,.11)
	_oval(POUCH+Z*.021+Y*.013,Vector3(.038,.034,.039),Color("a8b3c4"),7,5)

func _cargo() -> void:
	# The filling-room stoneware in a lighter mesh, including the cream glaze,
	# shoulder handle and amber rank marks. Joint 16 rides between the palms.
	var base:=Vector3(0,.156,.404)
	var glaze:=Color("985436")
	var china:=Color("efe8cb")
	var band:=Color("244560")
	_part(16,.21,.04)
	_sweep([base,base+Y*.035,base+Y*.047,base+Y*.284,base+Y*.295,base+Y*.343,
		base+Y*.426,base+Y*.456,base+Y*.509,base+Y*.517,base+Y*.555,base+Y*.557,base+Y*.6],
		[.145,.181,.182,.181,.183,.174,.117,.062,.062,.078,.077,.043,.044],
		[glaze,band,china,china,band,glaze,glaze,glaze,glaze,glaze,glaze,TAN,WOOD],12)
	_sweep([base+Y*.446+X*.056,base+Y*.478+X*.11,base+Y*.456+X*.162,
		base+Y*.406+X*.175,base+Y*.357+X*.143],[.021,.021,.021,.022,.024],glaze,6,[],Z)
	var seal:=base+Y*.167+Z*.18
	_part(16,.18,.15)
	_oval(seal,Vector3(.106,.099,.012),Color("126c64"),8,5)
	for h in [-.004,.034]:
		var tip:Vector3=seal+Y*h+Z*.013
		_sweep([tip+X*.059-Y*.036,tip,tip-X*.059-Y*.036],[.01,.011,.01],GOLD,5,[],Z)

func _face_and_cap() -> void:
	_part(8)
	_sweep([Vector3(0,.703,.042),Vector3(0,.746,.067),Vector3(0,.826,.049),
			Vector3(0,.915,.036),Vector3(0,.991,.026),Vector3(0,1.041,.024)],
		[.091,Vector2(.146,.127),Vector2(.188,.153),Vector2(.177,.152),.144,.087],
		[TAN,SKIN,SKIN,SKIN,TAN,HAIR],15)
	_sweep([Vector3(0,.778,-.062),Vector3(0,.829,-.057),Vector3(0,.941,-.06),Vector3(0,1.003,-.031)],
		[.103,.146,.151,.123],[HAIR,COPPER,HAIR,BARK],11)
	_oval(Vector3(0,.769,.191),Vector3(.073,.029,.019),INK,9,5)
	_oval(Vector3(-.01,.755,.197),Vector3(.049,.011,.017),PINK,8,4)
	_oval(Vector3(.029,.782,.207),Vector3(.014,.016,.009),CREAM,6,4)
	for side in SIDES:
		var s: float = side
		_part(8)
		var lobe:=Vector3(s*.138,.851,.013)
		var tip:=Vector3(s*.287,.964,-.065)
		_sweep([lobe,lobe.lerp(tip,.41),lobe.lerp(tip,.73),tip],[.066,Vector2(.073,.049),Vector2(.046,.028),.004],
			[TAN,SKIN,SKIN,PINK],8,[],Y)
		_sweep([lobe+Z*.054,lobe.lerp(tip,.53)+Z*.042,tip+Vector3(-s*.041,-.021,.031)],
			[.028,Vector2(.042,.023),.006],[TAN,PINK,TAN],7,[],Y)
		for j in 4:
			var p:=Vector3(s*(.131-.019*j),.855-.027*j,.102+.018*j)
			_sweep([p,p+Vector3(s*.015,-.053,.019),p+Vector3(s*(.054-.021*j),-.119,-.007)],
				[.036,.051,.002],[HAIR,COPPER,HAIR],6)
		_oval(Vector3(s*.116,.825,.157),Vector3(.06,.052,.044),PINK,9,5)
		var eye:=Vector3(s*.077,.882,.181)
		_oval(eye-Z*.016,Vector3(.062,.05,.035),TAN,9)
		_part(9,.15)
		_oval(eye,Vector3(.046,.037,.029),CREAM,9)
		_oval(eye+Vector3(-s*.004,.001,.023),Vector3(.021,.027,.016),INK,8)
		_oval(eye+Vector3(-.007,.01,.038),Vector3.ONE*.007,Color.WHITE,6,4)
		_part(8)
		_sweep([Vector3(.018*s,.91,.195),Vector3(.069*s,.938,.182),
				Vector3(.13*s,.944,.147),Vector3(.183*s,.961,.118)],
			[.015,.028,.023,.003],[HAIR,COPPER,HAIR,HAIR],7,[],Y)
		_sweep([Vector3(.008*s,.811,.208),Vector3(.043*s,.8,.206),
				Vector3(.092*s,.784,.188),Vector3(.137*s,.795,.166)],
			[.018,.027,.017,.003],[HAIR,COPPER,HAIR,HAIR],7,[],Y)
		_oval(Vector3(s*.034,.835,.217),Vector3(.027,.021,.022),TAN,7,4)
	_oval(Vector3(0,.851,.215),Vector3(.055,.053,.053),PINK,10,6)
	_part(10,.18,.11)
	_sweep([Vector3(-.021,.827,.241),Vector3(-.027,.803,.24),Vector3(-.021,.783,.235),
			Vector3(-.019,.775,.231)],[.008,.007,.012,.004],
		[FADE,Color("96ca79"),Color("dcf4a3"),FADE],6,[0.,.43,.84,1.])
	# Crooked wool cap and a stitched cloth repair.
	_part(8)
	_sweep([Vector3(0,.958,.021),Vector3(-.006,.99,.011),Vector3(-.011,1.038,.008),
			Vector3(-.026,1.092,.003),Vector3(-.039,1.13,-.003),Vector3(-.045,1.145,-.004)],
		[Vector2(.181,.171),Vector2(.203,.197),Vector2(.192,.181),Vector2(.172,.158),
		Vector2(.111,.105),.048],[PINE,MOSS,MOSS,MOSS,FADE,MOSS],16)
	_oval(Vector3(-.047,1.147,-.007),Vector3(.034,.019,.034),PINE,7,4)
	_sweep([Vector3(0,.953,.018),Vector3(0,.979,.019),Vector3(-.008,1.009,.022)],
		[Vector2(.188,.174),Vector2(.198,.184),Vector2(.195,.182)],[PINE,PINE,MOSS],14)
	_sweep([Vector3(.015,.955,.149),Vector3(.014,.964,.149),Vector3(.013,.976,.139)],
		[Vector2(.156,.078),Vector2(.166,.091),Vector2(.155,.084)],[BARK,TAN,PINE],12)
	_sweep([Vector3(-.131,1.015,.153),Vector3(-.12,1.043,.158),Vector3(-.102,1.079,.144)],
		[Vector2(.043,.021),Vector2(.05,.02),Vector2(.033,.016)],[BARK,TAN,WOOD],6)
	for j in 3:
		var p:=Vector3(-.142+j*.021,1.049,.176)
		_sweep([p,p+Vector3(.008,.017,-.004)],[.003,.003],CREAM,4)
