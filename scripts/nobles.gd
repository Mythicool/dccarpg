extends "res://scripts/mob_mesh.gd"
## Two unarmed partygoers with the same pose contract as other +Z enemies.
## Shared geometry, individual stumbles, expressions and fabric colours.

static var _cache := {}
static var _shader: Shader
var _mat: ShaderMaterial
var _phase: float
var _dress: bool

func setup(kind: String) -> void:
	if _mat:
		return
	assert(kind=="knight" or kind=="courtier")
	_dress = kind=="courtier"
	_phase = float(get_instance_id()%997)*.618034
	if not _shader:
		_shader = Shader.new()
		_shader.code = SATIN
	if not _cache.has(kind):
		_begin_mesh()
		_costume()
		for side in [-1.,1.]:
			_legs(side)
			_sleeve(side)
		_face_details()
		_cache[kind] = _end_mesh()
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	var fabric := [Color("126677"),Color("6a3584"),Color("214d95"),Color("187355")] if _dress else [
		Color("222636"),Color("262546"),Color("1a3641"),Color("372839")]
	var tint: Color = fabric[get_instance_id()%4]
	_mat.set_shader_parameter("cloth",Vector3(tint.r,tint.g,tint.b))
	_attach(kind.capitalize(),_cache[kind],_mat,1.14)
	pose(0.,0.,0.,0.,0.,0.)

func pose(time: float, pace: float, attack: float, hurt: float, _roll: float, death: float) -> void:
	var fall := smoothstep(.02,.94,death)
	var live := 1.-fall
	var t := time*12.+_phase
	var step := clampf(pace,0.,1.)*live
	var wobble := sin(time*4.1+_phase)*live
	var scan := sin(time*2.85+_phase)*live
	var blink := maxf(fall,smoothstep(.975,.999,sin(time*3.66+_phase)))
	var recoil := smoothstep(0.,.34,attack)*(1.-smoothstep(.34,.5,attack))*live
	var shove := smoothstep(.37,.5,attack)*(1.-smoothstep(.55,.92,attack))*live
	_mat.set_shader_parameter("motion",Vector4(sin(t)*step,cos(t)*step,wobble,scan))
	_mat.set_shader_parameter("action",Vector4(recoil,shove,clampf(hurt,0.,1.)*live,fall))
	_mat.set_shader_parameter("lid",blink)

const SATIN := """
shader_type spatial;
uniform vec3 cloth;
uniform vec4 motion;
uniform vec4 action;
uniform float lid;
varying float lustre;
varying float sparkle;
varying vec3 pigment;
varying vec3 rest;

mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex() {
	vec3 p = VERTEX;
	rest = p;
	int joint = int(round(UV.x));
	float w = UV.y;
	float sway = motion.z;
	float scan = motion.w;
	float fall = action.w;
	float guard = action.x;
	float shove = action.y;
	float step_x = motion.x;
	float step_y = motion.y;
	float mass = 1.;
	if (joint == 1 || joint == 2) {
		float side = joint == 1 ? 1. : -1.;
		p.z += side*step_x*w*.167;
		p.y += max(0.,step_y*side)*w*.098;
		p.x += w*side*(.038*scan+.064*fall);
		mass -= w;
	} else if (joint == 3 || joint == 4) {
		float side = joint == 3 ? 1. : -1.;
		// Flailing open hands and a short two-handed shove.
		p.y += w*(.094*side*sway+.11*guard+.21*shove);
		p.x += side*w*(.08*scan+.096*guard-.145*shove+.117*fall);
		p.z += w*(.13*side*step_x+.114*side*scan-.12*guard+.32*shove-.26*fall);
	} else if (joint == 5 || joint == 6 || joint == 7) {
		if (joint == 6) {
			p.y = mix(p.y,1.12,lid*.97);
			p.z -= .034*lid;
		}
		if (joint == 7) {
			p.y += w*(.049*sway-.087*action.z);
			p.z += w*(.035*scan-.062*shove);
		}
		mat2 look = turn(.22*scan-.082*step_x);
		p.xz = look*(p.xz-vec2(0.,.048))+vec2(0.,.048);
		NORMAL.xz = look*NORMAL.xz;
		mat2 nod = turn(-.103*sway+.16*shove-.21*action.z);
		p.yz = nod*(p.yz-vec2(.93,.058))+vec2(.93,.058);
		NORMAL.yz = nod*NORMAL.yz;
	} else if (joint == 8) {
		p.z += w*(.039*abs(step_x)+.028*sway+.072*fall);
		p.x += w*.054*step_x;
		p.y += w*.042*abs(step_y);
	}
	mat2 stagger = turn((.11*sway+.082*step_x)*mass);
	p.xy = stagger*(p.xy-vec2(0.,.22))+vec2(0.,.22);
	NORMAL.xy = stagger*NORMAL.xy;
	p.y += mass*(.018*scan + .037*abs(step_x) - .057*guard - .084*action.z);
	p.z += mass*(.19*shove - .13*guard - .14*action.z);
	mat2 settle = turn(-1.57*fall);
	p.yz = settle*(p.yz-vec2(.37,0.))+vec2(.37-.115*fall,-.062*fall);
	NORMAL.yz = settle*NORMAL.yz;
	p.y = max(.004,p.y);
	VERTEX = p;
	lustre = UV2.x;
	sparkle = UV2.y;
	pigment = COLOR.rgb;
	if (sparkle > .99) pigment *= cloth;
}
void fragment() {
	vec3 paint = pigment;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.65);
	ALBEDO = paint*(1.-.28*action.w);
	METALLIC = .56*lustre;
	ROUGHNESS = .74-.51*lustre;
	float gold = sparkle<.99 ? sparkle : .026;
	if (sparkle > .99 && lustre > .35) {
		// Tiny woven diamonds on the formal gowns.
		vec2 stitch = vec2(rest.x*34.+rest.z*29.,rest.y*40.);
		vec2 motif = fract(vec2(stitch.x+stitch.y,stitch.x-stitch.y))-.5;
		gold += .33*(1.-smoothstep(.035,.18,length(motif)));
	}
	EMISSION = paint*(.105+gold)*(1.-action.w)+rim*vec3(.27,.35,.49)
		+ action.z*vec3(1.22,.72,.47)+action.x*vec3(.51,.11,.02);
}
"""

const IVORY := Color("fff2dc")
const CHALK := Color("e6dece")
const GOLD := Color("efbc5e")
const AMBER := Color("ad652b")
const ROSE := Color("ce2949")
const RUBY := Color("f0184d")
const HIDE := Color("d9837e")
const WARM := Color("f0a88e")
const SNOUT := Color("cb6268")
const SHADE := Color("8f4653")
const DARK := Color("271d2b")
const INK := Color("131522")
const HAIR := Color("4a2c39")
const LAPEL := Color("41435c")
const BOOT := Color("282534")

func _costume() -> void:
	_part(0,.42 if _dress else .24,1.)
	_sweep([Y*.278,Y*.313,Y*.404,Y*.562,Y*.669,Y*.829,Y*.874,Y*.93],
		[Vector2(.219,.168),Vector2(.317,.226),Vector2(.346,.274),Vector2(.357,.287),
		Vector2(.367,.262),Vector2(.399,.221),Vector2(.355,.199),Vector2(.224,.161)],
		[CHALK,CHALK,Color.WHITE,Color.WHITE,CHALK,Color.WHITE,Color.WHITE,CHALK],16)
	if _dress:
		_part(8,.43,1.)
		_sweep([Y*.153,Y*.186,Y*.29,Y*.445,Y*.51],
			[Vector2(.461,.371),Vector2(.489,.389),Vector2(.42,.348),Vector2(.374,.31),Vector2(.351,.282)],
			[CHALK,Color.WHITE,CHALK,Color.WHITE,CHALK],18,[1.,.95,.67,.17,0.])
		_part(8,.68,.12)
		_sweep([Y*.158,Y*.175,Y*.194],[Vector2(.473,.382),Vector2(.493,.39),Vector2(.491,.393)],
			[AMBER,GOLD,AMBER],18,[1.,.98,.95])
		_part(0,.43)
		_sweep([Y*.485,Y*.52,Y*.541],[Vector2(.37,.295),Vector2(.369,.297),Vector2(.361,.289)],
			[SHADE,ROSE,AMBER],16)
		_part(0,.69,.16)
		var chain := []
		var diameters := []
		for i in 11:
			var a := (i-5)*.23
			var p := Vector3(.343*sin(a),.688+.153*absf(a),.29*cos(a))
			chain.append(p)
			diameters.append(.009)
			_oval(p,Vector3.ONE*(.027 if i%2 else .019),IVORY,6,4)
		_sweep(chain,diameters,GOLD,5,[],Y)
		_sweep([Y*.586+Z*.294,Y*.658+Z*.296,Y*.698+Z*.284],[.004,Vector2(.05,.031),.016],[AMBER,RUBY,GOLD],6)
		for s in [-1.,1.]:
			_part(0,.47)
			_sweep([Vector3(0,.51,-.284),Vector3(.116*s,.509,-.287),Vector3(.145*s,.516,-.271)],
				[.024,Vector2(.077,.048),Vector2(.065,.044)],[SHADE,ROSE,RUBY],7,[],Y)
			_part(8,.41)
			_sweep([Vector3(0,.51,-.292),Vector3(.052*s,.401,-.313),Vector3(.156*s,.252,-.359)],
				[.032,Vector2(.036,.014),Vector2(.051,.009)],[RUBY,ROSE,SHADE],6,[0.,.27,.76])
	else:
		_part(0,.2)
		_sweep([Y*.493+Z*.276,Y*.66+Z*.247,Y*.845+Z*.202,Y*.887+Z*.17],
			[.024,Vector2(.077,.045),Vector2(.17,.041),Vector2(.16,.033)],[CHALK,IVORY,IVORY,CHALK],10)
		for s in [-1.,1.]:
			_part(8,.14,1.)
			_sweep([Vector3(.128*s,.433,-.233),Vector3(.136*s,.28,-.248),Vector3(.199*s,.129,-.333)],
				[Vector2(.176,.045),Vector2(.142,.04),Vector2(.048,.02)],Color.WHITE,7,[0.,.58,1.])
			_part(0,.51)
			_oval(Vector3(s*.124,.423,-.273),Vector3(.023,.025,.016),GOLD,7,4)
			_sweep([Vector3(.013*s,.499,.298),Vector3(.104*s,.671,.263),Vector3(.205*s,.804,.191),
					Vector3(.155*s,.883,.153)],
				[.006,Vector2(.044,.028),Vector2(.094,.041),Vector2(.041,.021)],[INK,LAPEL,LAPEL,INK],7)
			_sweep([Vector3(.014*s,.795,.27),Vector3(.087*s,.798,.262),Vector3(.116*s,.798,.247)],
				[.028,Vector2(.057,.043),Vector2(.062,.035)],[INK,LAPEL,INK],7,[],Y)
		_oval(Vector3(0,.798,.276),Vector3(.037,.041,.034),INK)
		_part(0,.75,.09)
		for i in 3:
			_oval(Vector3(0,.551+i*.078,.295-i*.012),Vector3.ONE*.017,GOLD,6,4)
		_part(0,.31,.11)
		_oval(Vector3(-.261,.769,.188),Vector3(.057,.049,.049),ROSE)
		_oval(Vector3(-.255,.782,.22),Vector3(.033,.024,.019),RUBY,7,4)

func _legs(s: float) -> void:
	_part(1 if s>0. else 2,.07)
	var p := X*s*.18
	_sweep([p+Y*.369,p+Y*.278+Z*.031,p+Y*.22+Z*.051,p+Y*.144,p+Y*.091],
		[.126,.127,.112,.102,.082],[INK,LAPEL,INK,LAPEL,INK],9,[0.,.26,.45,.81,1.])
	_part(1 if s>0. else 2,.62)
	_sweep([p+Y*.007+Z*.056,p+Y*.037+Z*.056,p+Y*.072+Z*.056,p+Y*.118+Z*.056,p+Y*.133+Z*.056],
		[Vector2(.11,.181),Vector2(.112,.191),Vector2(.107,.184),Vector2(.097,.139),Vector2(.093,.109)],
		[INK,INK,BOOT,BOOT,INK],10)
	_oval(p+Vector3(0,.132,.146),Vector3(.064,.022,.027),GOLD if _dress else LAPEL,7,4)

func _sleeve(s: float) -> void:
	var joint := 3 if s>0. else 4
	var shoulder := Vector3(s*.37,.786,.016)
	var elbow := Vector3(s*.483,.548,.066)
	var wrist := Vector3(s*.551,.526,.229)
	var hand := Vector3(s*.566,.546,.307)
	_part(joint,.41 if _dress else .23,1.)
	_sweep([shoulder-X*s*.119,shoulder-X*s*.032+Y*.017,shoulder+X*s*.018-Y*.024,
			shoulder+X*s*.064-Y*.094,elbow+Y*.03,elbow,elbow.lerp(wrist,.61),wrist-Z*.017],
		[.094,.094,.103,.086,.078,.105,.089,.079] if _dress else [.094,.129,.143,.121,.103,.105,.089,.079],
		[CHALK,Color.WHITE,Color.WHITE,CHALK,Color.WHITE,CHALK,Color.WHITE,CHALK],
		10,[0.,.065,.14,.28,.39,.45,.72,.87],Y)
	if _dress:
		_sweep([shoulder+Y*.12,shoulder+Y*.074,shoulder+X*s*.028,shoulder+X*s*.049-Y*.091,
				shoulder+X*s*.075-Y*.131],[.061,.13,.167,.155,.115],
			[CHALK,Color.WHITE,Color.WHITE,Color.WHITE,CHALK],10,[.061,.073,.114,.215,.306])
		_part(joint,.59,.12)
		var trim := shoulder+X*s*.071-Y*.127
		var axis := Vector3(s*.464,-.886,0.)
		_sweep([trim-axis*.014,trim,trim+axis*.02],[.132,.135,.113],[AMBER,GOLD,AMBER],10,[.276,.296,.318])
	_part(joint,.53,.05)
	_sweep([wrist-Z*.038,wrist,wrist+Z*.029],[.099,.103,.093],[AMBER,GOLD,AMBER] if _dress else [CHALK,IVORY,CHALK],
		9,[.84,.9,.92])
	_part(joint)
	_oval(hand,Vector3(.086,.081,.085),HIDE)
	for i in [-1.,0.,1.]:
		var root := hand+Vector3(i*.041,.018,.047)
		var tip := root+Vector3(i*.024,.086-.017*absf(i),.062)
		_sweep([root,root.lerp(tip,.59)+Z*.014,tip,tip+Vector3(.005*s,.009,-.012)],
			[.031,.033,.024,.014],[HIDE,WARM,HIDE,ROSE if _dress else SHADE],6)
	_oval(hand+Vector3(-s*.074,.037,.033),Vector3(.039,.051,.038),WARM,6,4)

func _face_details() -> void:
	_part(5,.065)
	_sweep([Vector3(0,.858,.116),Vector3(0,.918,.123),Vector3(0,1.037,.09),Vector3(0,1.151,.066),
			Vector3(0,1.234,.058),Vector3(0,1.282,.027)],
		[.146,Vector2(.244,.21),Vector2(.284,.244),Vector2(.257,.229),Vector2(.211,.19),Vector2(.105,.109)],
		[SHADE,HIDE,WARM,HIDE,WARM,HIDE],14)
	# Muzzle, flared disk and the lip below it.
	_sweep([Vector3(0,1.083,.179),Vector3(0,1.043,.299),Vector3(0,1.023,.388),Vector3(0,1.034,.436)],
		[.128,Vector2(.169,.108),Vector2(.115,.079),Vector2(.104,.061)],[HIDE,WARM,HIDE,SNOUT],11)
	_sweep([Vector3(0,1.034,.401),Vector3(0,1.036,.437),Vector3(0,1.043,.467),Vector3(0,1.044,.473)],
		[Vector2(.116,.068),Vector2(.141,.087),Vector2(.126,.081),Vector2(.113,.063)],
		[SHADE,SNOUT,WARM,SNOUT],12)
	_oval(Vector3(0,.927,.325),Vector3(.146,.047,.064),DARK,10,5)
	_oval(Vector3(0,.899,.311),Vector3(.137,.036,.075),ROSE if _dress else SNOUT,10,5)
	_part(5,.23)
	_sweep([Vector3(0,1.024,-.074),Vector3(0,1.177,-.044),Vector3(0,1.257,.005),Vector3(0,1.309,.018)],
		[.122,Vector2(.246,.168),Vector2(.213,.187),Vector2(.108,.108)],[DARK,HAIR,HAIR,DARK],12)
	if _dress:
		_oval(Vector3(0,1.264,-.137),Vector3(.162,.129,.145),HAIR,10,6)
		_part(5,.61,.12)
		_sweep([Vector3(0,1.267,-.121),Vector3(0,1.297,-.126),Vector3(0,1.31,-.129)],
			[.163,.164,.154],[AMBER,GOLD,AMBER],12)
	else:
		for i in 4:
			var p := Vector3((i-1.5)*.069,1.217,.179)
			_sweep([p,p+Vector3(-.027,.064,-.068),p+Vector3(.051,.121,-.196),p+Vector3(.094,.083,-.266)],
				[.027,.062,.043,.006],[DARK,HAIR,Color("704048"),DARK],7)
	for s in [-1.,1.]:
		_part(5)
		_oval(Vector3(s*.052,1.042,.476),Vector3(.036,.047,.01),SHADE,8,5)
		_oval(Vector3(s*.053,1.041,.484),Vector3(.025,.033,.009),DARK,7,4)
		_oval(Vector3(s*.18,1.004,.257),Vector3(.104,.086,.088),SNOUT if _dress else HIDE,9,5)
		_oval(Vector3(s*.224,1.027,.298),Vector3(.042,.034,.037),WARM,7,4)
		# Short, upcurved tusks. Keep the eyes readable from a high camera.
		_part(5,.25,.054)
		_sweep([Vector3(.109*s,.923,.334),Vector3(.165*s,.929,.384),Vector3(.197*s,.981,.411),
				Vector3(.21*s,1.052,.428),Vector3(.209*s,1.105,.41)],
			[.047,.041,.031,.017,.002],[AMBER,CHALK,IVORY,IVORY,IVORY],8,[],Y)
		_part(7)
		var base := Vector3(s*.215,1.139,.007)
		var tip := Vector3(s*.424,1.25,-.064)
		_sweep([base,base.lerp(tip,.41),base.lerp(tip,.74)+Y*.034,tip],
			[.061,Vector2(.102,.059),Vector2(.069,.042),.009],
			[SHADE,HIDE,WARM,HIDE],8,[0.,.36,.72,1.],Y)
		_sweep([base+Z*.046,base.lerp(tip,.5)+Z*.047,tip+Vector3(-s*.015,.021,.016)],
			[.017,Vector2(.062,.024),.005],[SHADE,SNOUT,HAIR],7,[0.,.47,.94],Y)
		if _dress:
			_part(5,.76,.24)
			var drop := Vector3(.278*s,1.094,.053)
			_sweep([drop+Y*.052,drop,drop-Y*.055,drop-Y*.099],
				[.018,.022,.036,.004],[GOLD,AMBER,RUBY,GOLD],7)
		var eye := Vector3(.141*s,1.12,.282)
		_part(5)
		_oval(eye-Z*.024,Vector3(.08,.075,.05),HAIR if _dress else SHADE,8,5)
		_part(6,.39,.14)
		_oval(eye,Vector3(.062,.058,.042),IVORY,9,5)
		_part(6,.4)
		_oval(eye+Vector3(.008*s,.009,.033),Vector3(.032,.038,.017),DARK,8,5)
		_part(6,.18,.93)
		_oval(eye+Vector3(.003*s,.021,.047),Vector3.ONE*.011,IVORY,6,4)
		_part(5)
		_sweep([Vector3(s*.048,1.183,.258),Vector3(s*.119,1.199,.252),Vector3(s*.221,1.157,.198)],
			[.009,.027,.009],HAIR,7,[],Y)
