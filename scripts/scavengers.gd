extends "res://scripts/mob_mesh.gd"
## Floor Two scavengers, facing +Z. The larger grub has a flexing stinger.
## Mesh scale is baked once. External growth via node.scale remains independent.

static var _cache := {}
static var _shader: Shader
var _mat: ShaderMaterial
var _phase: float
var _canine: bool

func setup(kind: String, grown := false) -> void:
	if _mat: return
	assert(kind=="grub" or kind=="dingo")
	_canine = kind=="dingo"
	_size = 1.76 if grown and not _canine else 1.
	_phase = float(get_instance_id()%991)*.618034
	var key := "grown" if _size>1. else kind
	if not _shader:
		_shader = Shader.new()
		_shader.code = COAT
	if not _cache.has(key):
		_begin_mesh()
		if _canine:
			_hound()
		else:
			_larva(grown)
		_cache[key] = _end_mesh()
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("canine",_canine)
	_mat.set_shader_parameter("factor",_size)
	_attach(key.capitalize(),_cache[key],_mat,.92)
	pose(0.,0.,0.,0.,0.,0.)

func pose(time: float, pace: float, attack: float, hurt: float, _roll: float, death: float) -> void:
	var fall := smoothstep(.025,.92,death)
	var live := 1.-fall
	var t := time*(17.8 if _canine else 8.7)+_phase
	var walk := clampf(pace,0.,1.)*live
	var breathe := sin(time*4.6+_phase)*live
	var blink := maxf(fall,smoothstep(.986,.999,sin(time*2.92+_phase)))
	var brace := smoothstep(0.,.35,attack)*(1.-smoothstep(.35,.49,attack))*live
	var snap := smoothstep(.375,.5,attack)*(1.-smoothstep(.55,.94,attack))*live
	_mat.set_shader_parameter("gait",Vector4(sin(t)*walk,cos(t)*walk,breathe,blink))
	_mat.set_shader_parameter("action",Vector4(brace,snap,clampf(hurt,0.,1.)*live,fall))

const COAT := """
shader_type spatial;
uniform bool canine;
uniform float factor;
uniform vec4 gait;
uniform vec4 action;
varying vec3 rest;
varying float gloss;
varying float light;
varying float mottled;
mat2 turn(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex() {
	vec3 p = VERTEX / factor;
	rest = p;
	int joint = int(round(UV.x));
	float w = UV.y;
	float run = gait.x;
	float reach = gait.y;
	float breath = gait.z;
	float brace = action.x;
	float snap = action.y;
	float hurt = action.z;
	float fall = action.w;
	gloss = UV2.x;
	light = UV2.y*(1.-fall);
	mottled = 0.;
	if (canine) {
		float mass = 1.;
		if (joint>=1 && joint<=4) {
			// Opposite pairs of paws land together.
			float side = joint==1 || joint==4 ? 1. : -1.;
			float front = joint<=2 ? 1. : 0.;
			float lift = max(0.,side*reach);
			p.z += .208*side*run*w + .419*front*snap*w;
			p.y += .127*lift*w + .082*front*snap*w;
			p.x += side*w*(.015*lift+.043*brace);
			mass -= w;
		} else if (joint==5) {
			p.x += (.13*breath+.12*run-.24*snap)*w*w;
			p.y += (.052*reach+.14*brace+.106*snap)*w;
		} else if (joint>=6) {
			if (joint == 7) {
				float open = (.061+.044*breath+.46*brace+.14*snap)*(1.-fall);
				mat2 jaw = turn(open);
				p.yz = jaw*(p.yz-vec2(.666,.589))+vec2(.666,.589);
				NORMAL.yz = jaw*NORMAL.yz;
			}
			if (joint == 8) {
				p.y = mix(p.y,.79,gait.w*.97);
				p.xz *= 1.-.055*gait.w;
				light *= 1.-gait.w;
			}
			if (joint == 9) p.z += (-.125*brace-.058*snap+.019*breath-.099*fall)*w;
			mat2 head = turn(.061*breath+.051*run+.181*brace-.07*snap);
			p.yz = head*(p.yz-vec2(.656,.49))+vec2(.656,.49);
			NORMAL.yz = head*NORMAL.yz;
			p.x += .026*breath;
			p.z += .117*snap;
			p.y += .019*reach;
		}
		p.y += mass*(.017*breath+.032*abs(run)-.093*brace+.066*snap-.068*hurt);
		p.z += mass*(.31*snap-.117*brace-.094*hurt);
		p.x += mass*.031*run;
		mat2 collapse = turn(-1.546*fall);
		p.xy = collapse*(p.xy-vec2(0.,.436))+vec2(0.,.436-.256*fall);
		NORMAL.xy = collapse*NORMAL.xy;
		if (joint==5) p.y = mix(p.y,.144-.075*w-rest.x+.065*w*w,fall*w);
		if (joint>=1 && joint<=4) p.z += .132*fall*w*(joint<=2 ? 1. : -1.);
	} else {
		float f = clamp((p.z+.405)*1.21,0.,1.);
		float r = 7.2*f;
		// A compression wave travels along the segments. Anchor the belly.
		float pulse = run*cos(r)-reach*sin(r);
		float swell = .026*breath+.094*pulse;
		float skin = 1.-smoothstep(.24,.339,p.z);
		p.x *= 1.+skin*swell;
		p.y *= 1.+skin*swell;
		p.z += .041*(run*sin(r)+reach*cos(r))*skin;
		p.x += .033*breath*(1.-f) + .036*pulse;
		p.z += f*(.153*snap-.062*brace-.059*hurt);
		p.y += smoothstep(.081,.362,rest.z)*(.072*brace+.029*snap+.009*breath);
		if (joint==0) mottled = 1.;
		if (joint==1) {
			p.x += sign(rest.x)*(.032*brace-.021*snap+.012*breath)*w;
			p.y -= (.016*brace+.018*breath)*w;
		} else if (joint==2) {
			p.x += (.19*brace-.35*snap+.045*run+.14*fall)*w*w;
			p.y += (.084*brace+.141*snap+.029*breath)*w;
			p.y -= .373*fall*w*w;
			p.z += .21*snap*w*w;
		} else if (joint==3 && UV2.y>0.) {
			p.z -= .03*fall;
		}
		p.y *= 1.-.25*hurt-.48*fall;
		p.x *= 1.+.31*fall;
		p.x += .095*fall*sin(f*5.9);
	}
	p.y = max(.005,p.y);
	VERTEX = p*factor;
}
void fragment() {
	vec3 paint = COLOR.rgb;
	float grain = sin(201.*rest.x+97.*rest.y+14.*sin(8.3*rest.z+2.*rest.y));
	if (mottled>.5) {
		float strands = sin(792.*rest.x+539.*rest.y+23.*sin(24.*rest.z));
		float brindle = sin(29.*rest.z+4.*sin(31.*rest.y))+sin(rest.x*25.+rest.y*9.)+.49*grain+.51*strands;
		paint = mix(paint*vec3(.29,.27,.46),paint*vec3(1.33,1.17,1.0),smoothstep(-.44,.71,brindle));
	}
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.57);
	ALBEDO = paint*(1.+.044*grain*(1.-gloss)-.31*action.w);
	ROUGHNESS = .81-.55*gloss;
	METALLIC = .25*gloss;
	EMISSION = paint*(.073+light)+rim*vec3(.16,.23,.29)
		+ vec3(.64,.126,.028)*action.x + vec3(1.24,.76,.49)*action.z;
}
"""

const DARK := Color("1e1921")
const SHADOW := Color("432836")
const CREAM := Color("f2dfbd")
const FANG := Color("fff1d3")
const GOLD := Color("ffb22f")
const RUST := Color("8f4329")
const TAWNY := Color("c16734")
const SAND := Color("ecad63")
const MAHOGANY := Color("683525")
const RUBY := Color("a43843")

func _larva(grown: bool) -> void:
	# Soft segments taper into dark folds. Only the head has a hard shell.
	_part(0,.067)
	var path := []
	var widths := []
	var tones := []
	for i in 9:
		var u := i/8.
		var radius := .091+.083*pow(sin(PI*u),.52)
		var p := Vector3(0,radius+.008,-.356+.079*i)
		path.append_array([p-Z*.031,p-Z*.011,p+Z*.014,p+Z*.036])
		widths.append_array([radius*.898,radius*.992,radius,radius*.886])
		tones.append_array([MAHOGANY,TAWNY,RUST,SHADOW])
		for j in 33:
			var a := (j+.46)*PI/33.+.036*sin(5.*i+2.*j)
			var n := Vector3(cos(a),sin(a),0.)
			var root := p+n*radius*.929+Z*.019*sin(11.*i+j*2.)
			var tip := root+n*(.039+.011*sin(3.*j+i))-Z*(.044+.028*cos(j*.52+i))
			_sweep([root,tip],[.008,.0006],[RUST,SAND if (i+j)%5==0 else TAWNY],3)
	_sweep(path,widths,tones,14)
	_part(3,.41)
	_sweep([Vector3(0,.125,.207),Vector3(0,.126,.291),Vector3(0,.132,.354),Vector3(0,.114,.414)],
		[.084,.133,Vector2(.138,.112),Vector2(.095,.067)],[SHADOW,MAHOGANY,DARK,RUST],13)
	_oval(Vector3(0,.093,.408),Vector3(.072,.058,.036),DARK,8,4)
	for s in [-1.,1.]:
		_part(1,.55)
		_sweep([Vector3(s*.095,.129,.344),Vector3(s*.103,.101,.407),Vector3(s*.076,.075,.465),
				Vector3(s*.026,.093,.489)],[.042,.039,.027,.002],[MAHOGANY,RUST,SAND,CREAM],
				7,[0.,.33,.7,1.])
		_part(3,.34)
		_sweep([Vector3(.026*s,.223,.307),Vector3(.068*s,.214,.357),Vector3(.094*s,.175,.401)],
			[.015,.023,.004],[RUST,SAND,CREAM],6)
		for j in 3:
			var eye := Vector3(s*(.053+j*.026),.156-j*.006,.414-j*.014)
			_part(3,.57)
			_oval(eye,Vector3.ONE*(.021-.002*j),DARK,6,4)
			_part(3,.34,.59)
			_oval(eye+Vector3(.007*s,.006,.013),Vector3.ONE*(.012-.0015*j),GOLD,6,4)
		for j in 6:
			var r := .091+.083*pow(sin(PI*(j+1)/8.),.52)
			var p := Vector3(s*r*.978,r+.031,-.278+.079*j)
			_part(3,.31)
			_oval(p,Vector3(.011,.022,.016),SAND,6,4)
			_oval(p+X*.006*s,Vector3(.009,.015,.009),DARK,6,4)
	if grown:
		_part(2,.26)
		_sweep([Vector3(0,.119,-.281),Vector3(0,.132,-.392),Vector3(.012,.14,-.505),
				Vector3(.023,.199,-.587),Vector3(.012,.309,-.638),Vector3(0,.416,-.615),
				Vector3(-.017,.48,-.557)],[.081,.071,.04,.039,.033,.021,.002],
			[MAHOGANY,DARK,RUST,SHADOW,RUST,SAND,FANG],9,[0.,.16,.34,.49,.68,.86,1.])

func _hound() -> void:
	_part(0)
	_sweep([Vector3(0,.488,-.559),Vector3(0,.51,-.475),Vector3(0,.52,-.292),Vector3(0,.521,-.112),
			Vector3(0,.499,.096),Vector3(0,.488,.28),Vector3(0,.526,.371),Vector3(0,.626,.492)],
		[.074,Vector2(.159,.176),Vector2(.175,.174),Vector2(.15,.151),Vector2(.187,.204),
			Vector2(.214,.235),Vector2(.201,.21),Vector2(.116,.149)],
		[MAHOGANY,TAWNY,RUST,TAWNY,RUST,TAWNY,SAND,MAHOGANY],16)
	# Dark saddle and the lighter breast beneath the mane.
	_sweep([Vector3(0,.573,-.504),Vector3(0,.61,-.361),Vector3(0,.598,-.145),
			Vector3(0,.599,.106),Vector3(0,.61,.282),Vector3(0,.696,.448)],
		[.061,Vector2(.123,.096),Vector2(.13,.093),Vector2(.151,.127),Vector2(.19,.157),.087],
		[TAWNY,MAHOGANY,MAHOGANY,SHADOW,MAHOGANY,DARK],12)
	_sweep([Vector3(0,.344,.069),Vector3(0,.325,.238),Vector3(0,.373,.359),Vector3(0,.532,.474)],
		[.05,Vector2(.139,.079),Vector2(.134,.097),.082],[RUST,CREAM,CREAM,SAND],12)
	for s in [-1.,1.]:
		_limb(s,true)
		_limb(s,false)
	_part(5)
	_sweep([Vector3(0,.573,-.456),Vector3(0,.594,-.561),Vector3(.014,.541,-.703),
			Vector3(.029,.418,-.82),Vector3(.041,.294,-.931),Vector3(.048,.216,-1.066),
			Vector3(.063,.19,-1.188),Vector3(.065,.224,-1.243)],
		[.069,.057,.074,.081,.088,.063,.036,.004],[MAHOGANY,TAWNY,RUST,TAWNY,SAND,CREAM,CREAM,CREAM],
		10,[0.,.13,.303,.45,.596,.746,.9,1.])
	for i in 7:
		var w := .306+i*.079
		var p := Vector3(.016+i*.007,.545-.053*i,-.706-.061*i)
		for side in [-1.,1.]:
			var v := Vector3(.055*side,-.032,-.074)
			var tip := p+v*1.31+Vector3(side*.017,-.06+.007*i,-.067-.022*sin(1.9*i))
			_sweep([p,p+v,tip],[.049,.039,.003],
				[RUST,SAND,TAWNY] if i<4 else [SAND,CREAM,CREAM],5,[w,w+.058,w+.16])
	_mask()

func _limb(s: float, fore: bool) -> void:
	var foot := Vector3(s*.134,.052,.371 if fore else -.321)
	if fore:
		_part(1 if s>0. else 2)
		_sweep([Vector3(.126*s,.607,.283),Vector3(.151*s,.493,.307),Vector3(.145*s,.358,.263),
				Vector3(.134*s,.278,.295),Vector3(.132*s,.143,.321),foot-Z*.024],
			[.088,.107,.063,.047,.036,.047],[RUST,TAWNY,SAND,TAWNY,CREAM,CREAM],9,[0.,.13,.33,.53,.86,1.])
	else:
		_part(3 if s>0. else 4)
		_sweep([Vector3(.109*s,.572,-.386),Vector3(.131*s,.485,-.391),Vector3(.139*s,.34,-.269),
				Vector3(.136*s,.266,-.346),Vector3(.136*s,.172,-.454),foot-Z*.071],
			[.098,.13,.083,.057,.042,.038],[MAHOGANY,TAWNY,SAND,RUST,TAWNY,CREAM],10,[0.,.19,.43,.59,.79,1.])
	_oval(foot,Vector3(.071,.052,.092),CREAM,8,5)
	for i in [-1.,0.,1.]:
		var p := foot+Vector3(i*.038,-.012,.044)
		_sweep([p,p+Vector3(i*.005,.002,.046),p+Vector3(i*.007,-.018,.083),
				p+Vector3(i*.008,-.034,.099)],[.029,.029,.015,.002],[SAND,CREAM,MAHOGANY,DARK],6)

func _mask() -> void:
	_part(0)
	_sweep([Vector3(0,.473,.289),Vector3(0,.564,.346),Vector3(0,.659,.425),Vector3(0,.724,.523)],
		[.149,.217,.191,.113],[RUST,TAWNY,MAHOGANY,DARK],14)
	for i in 6:
		var p := Vector3(.024*sin(i*2.),.785-i*.018,.468-i*.051)
		_sweep([p-Y*.09,p+Vector3(0,.002,-.063),p+Vector3(0,.041,-.151)],
			[.065,.039,.002],[MAHOGANY,SHADOW,DARK],6)
	_part(6)
	_sweep([Vector3(0,.718,.396),Vector3(0,.767,.493),Vector3(0,.765,.586),
			Vector3(0,.747,.681),Vector3(0,.721,.741),Vector3(0,.695,.862)],
		[.102,.159,Vector2(.192,.172),Vector2(.156,.131),Vector2(.1,.089),Vector2(.076,.057)],
		[MAHOGANY,TAWNY,CREAM,FANG,CREAM,DARK],16)
	_part(7)
	_sweep([Vector3(0,.663,.556),Vector3(0,.63,.66),Vector3(0,.616,.743),Vector3(0,.61,.842)],
		[.081,Vector2(.11,.069),Vector2(.083,.043),Vector2(.062,.031)],[SHADOW,MAHOGANY,DARK,DARK],11)
	_oval(Vector3(0,.644,.768),Vector3(.063,.017,.095),RUBY,8,4)
	for side in [-1.,1.]:
		var s: float = side
		_part(0)
		for j in 4:
			var p := Vector3(s*.13,.669-.071*j,.406)
			_sweep([p,p+Vector3(s*.056,-.042,-.026),p+Vector3(s*.104,-.139,-.103)],
				[.068,.058,.002],[SHADOW,TAWNY,MAHOGANY if j<2 else SAND],7,[],Y)
			p = Vector3(s*.049,.61-.046*j,.456)
			_sweep([p,p+Vector3(s*.012,-.046,.027),p+Vector3(s*.026,-.128,-.013)],
				[.054,.039,.002],[MAHOGANY,SAND,CREAM],6)
		_part(6)
		for j in 4:
			var p := Vector3(.119*s,.786-.045*j,.579)
			_sweep([p,p+Vector3(s*.073,-.016,-.012),p+Vector3(s*(.143-.012*j),-.057-.02*j,-.087)],
				[.055,.056,.002],[DARK,CREAM,MAHOGANY if j%2 else DARK],7,[],Y)
		_oval(Vector3(.043*s,.677,.791),Vector3(.068,.046,.086),CREAM,9)
		# Long curved upper canines exposed outside the jaw.
		_sweep([Vector3(.084*s,.673,.789),Vector3(.097*s,.609,.809),Vector3(.096*s,.541,.795),
				Vector3(.088*s,.499,.761)],[.033,.028,.016,.002],[SAND,CREAM,FANG,FANG],7)
		for j in 3:
			var tooth := Vector3(s*(.094+.01*j),.658,.741-.029*j)
			_sweep([tooth,tooth+Vector3(.004*s,-.045,-.011)],[.012,.001],FANG,5)
		# Angular charcoal markings, with cream brows and a white centre stripe.
		_sweep([Vector3(.034*s,.769,.753),Vector3(.092*s,.78,.705),Vector3(.156*s,.758,.656),
				Vector3(.197*s,.724,.588)],[.012,.057,.061,.014],DARK,9,[],Y)
		_sweep([Vector3(.111*s,.784,.715),Vector3(.137*s,.737,.704),Vector3(.159*s,.656,.663)],
			[.029,.034,.003],DARK,7)
		_sweep([Vector3(.064*s,.791,.733),Vector3(.105*s,.828,.694),Vector3(.178*s,.843,.597)],
			[.01,.026,.004],[DARK,CREAM,CREAM],7,[],Y)
		_sweep([Vector3(.092*s,.803,.693),Vector3(.102*s,.847,.651),Vector3(.096*s,.905,.572)],
			[.036,.021,.002],DARK,7)
		var eye := Vector3(.119*s,.79,.733)
		var out := Vector3(.35*s,.16,.92)
		_part(8,.21,.68)
		_oval(eye,Vector3(.038,.028,.037),GOLD,9)
		_part(8,.45)
		_oval(eye+out*.029,Vector3(.02,.022,.016),DARK,8)
		_part(8,.11,1.29)
		_oval(eye+out*.039+Y*.008,Vector3.ONE*.007,CREAM,6,4)
		_part(9)
		var base := Vector3(s*.105,.85,.522)
		var tip := Vector3(s*.179,1.065,.467)
		_sweep([base-Y*.033,base+Y*.048,base.lerp(tip,.74),tip],[.073,Vector2(.083,.052),Vector2(.046,.029),.011],
			[TAWNY,SAND,MAHOGANY,DARK],9,[0.,.19,.72,1.])
		_sweep([base+Z*.044,base+Vector3(s*.026,.061,.048),base.lerp(tip,.81)+Z*.021],
			[.031,Vector2(.052,.018),.005],[DARK,SHADOW,MAHOGANY],7,[0.,.24,.8])
	_part(6)
	_sweep([Vector3(0,.883,.518),Vector3(0,.916,.588),Vector3(0,.866,.651),Vector3(0,.764,.737)],
		[.014,.029,.023,.013],[TAWNY,FANG,FANG,CREAM],7)
	_part(6,.54)
	_oval(Vector3(0,.71,.865),Vector3(.067,.042,.041),DARK,10)
