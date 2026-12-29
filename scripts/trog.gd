extends "res://scripts/mob_mesh.gd"
## Upright monitor lizards. The three variants each share one indexed mesh.
## +Z is forward. Set reach to the marked distance for a lash or 0 for a bite.

static var _cache := {}
static var _shader: Shader
var _mat: ShaderMaterial
var _phase: float
var _speed: float
var reach := 4.57

func setup(kind: String) -> void:
	if _mat:
		return
	assert(kind in ["pygmy","basher","virtuoso"])
	_heavy = kind == "basher"
	_venom = kind == "virtuoso"
	_size = 1.07 if _heavy else (1. if _venom else .68)
	_speed = 13.8 if _heavy else (16. if _venom else 21.)
	_phase = float(get_instance_id() % 997)*.618034
	if not _shader:
		_shader = Shader.new()
		_shader.code = SCALES
	if not _cache.has(kind):
		_begin_mesh()
		_palette()
		_trunk()
		for side in [-1.,1.]:
			_leg(side)
			_arm(side)
		if not _venom:
			_cudgel()
		_skull()
		_cache[kind] = _end_mesh()
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("venom",_venom)
	_mat.set_shader_parameter("size_factor",_size)
	_attach(kind.capitalize(),_cache[kind],_mat,4.6 if _venom else .84)
	pose(0.,0.,0.,0.,0.,0.)

func pose(time: float, pace: float, attack: float, hurt: float, _roll: float, death: float) -> void:
	var fall := smoothstep(.03,.90,death)
	var alive := 1.-fall
	var t := time*_speed+_phase
	var walk := clampf(pace,0.,1.)*alive
	var breathe := sin(time*4.8+_phase)*alive
	var wink := maxf(fall,smoothstep(.985,.999,sin(time*2.72+_phase)))
	var guard := smoothstep(0.,.32,attack)*(1.-smoothstep(.36,.50,attack))*alive
	var blow := smoothstep(.38,.50,attack)*(1.-smoothstep(.57,.93,attack))*alive
	_mat.set_shader_parameter("stride",Vector4(sin(t)*walk,cos(t)*walk,breathe,wink))
	_mat.set_shader_parameter("action",Vector4(guard,blow,clampf(hurt,0.,1.)*alive,fall))
	if _venom:
		_mat.set_shader_parameter("tip",clampf(reach,1.02,4.57) if reach>0. else 0.)

# UV.x selects a joint, UV.y gives its influence. UV2 carries sheen and glow.
const SCALES := """
shader_type spatial;
uniform bool venom;
uniform float size_factor;
uniform vec4 stride;
uniform vec4 action;
uniform float tip;
varying float sheen;
varying float glow;
varying vec3 local;

mat2 spin(float a) {
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}

void vertex() {
	vec3 p = VERTEX / size_factor;
	local = p;
	int bone = int(round(UV.x));
	float w = UV.y;
	float step_x = stride.x;
	float step_y = stride.y;
	float breath = stride.z;
	float guard = action.x;
	float hit = action.y;
	float fall = action.w;
	float bite = venom && tip <= 0. ? hit : 0.;
	float push = .20*hit + .142*bite - .11*guard - .14*action.z;
	float bob = .016*breath + .047*abs(step_x) - .085*guard - .063*hit - .063*action.z;
	float mass = 1.;
	sheen = UV2.x;
	glow = UV2.y*(1.-fall);
	if (bone == 1 || bone == 2) {
		float side = bone == 1 ? 1. : -1.;
		p.z += side*.20*step_x*w + .045*hit*sin(w*3.1416);
		p.y += max(0.,side*step_y)*.13*w;
		mass -= w;
	} else if (bone == 3) {
		p.x += (.17*breath + .25*step_x + .16*hit)*w*w;
		p.y += (.051*step_y - .042*guard)*w*w;
		mass -= w;
	} else if (bone == 4 || bone == 5) {
		bool club = bone == 4 && !venom;
		if (club) {
			// Grip stays closed around the rigid shaft as it comes down.
			mat2 arc = spin(w*(1.01*hit - 1.14*guard + .14*step_x));
			vec2 grip = vec2(.76,.254);
			p.yz = arc*(p.yz - grip) + grip;
			NORMAL.yz = arc*NORMAL.yz;
			p.y += (.31*guard + .14*hit - .04*step_y)*w;
			p.x -= (.19*hit - .07*guard)*w;
			p.z += (.30*hit - .15*guard - .12*step_x)*w;
		} else {
			float side = bone == 4 ? 1. : -1.;
			p.z -= (.17*step_x*side + .18*hit - .10*guard)*w;
			p.x += (.09*guard + .11*hit)*side*w;
			p.z += .49*bite*w;
			p.x -= .31*bite*side*w;
			p.y += (.095*guard - .05*hit + .026*breath)*w;
		}
	} else if (bone >= 6 && bone <= 10) {
		float gape = ((venom ? .52 : .31)*hit - .31*bite + .24*guard + .018*(1.+breath))*(1.-fall);
		if (bone == 7) {
			mat2 open = spin(gape);
			p.yz = open*(p.yz - vec2(1.224,.271)) + vec2(1.224,.271);
			NORMAL.yz = open*NORMAL.yz;
		} else if (bone == 8) {
			p.y = mix(p.y,1.403,stride.w*.94);
			p.xz *= 1.-.118*stride.w;
			glow *= 1.-stride.w;
		} else if (bone == 9) {
			// The lash starts inside the jaw. A travelling bend leads the snap.
			float whip = tip > 0. ? smoothstep(.16,.98,hit) : 0.;
			p.z += w*whip*(tip - .856 - push) - w*.204*(1.-whip);
			p.y -= w*whip*.22 + sin(w*3.1416)*.15*whip;
			p.y -= .036*(1.-w)*whip;
			p.x += sin(w*8.-4.*hit)*w*.36*whip*(1.-hit);
			glow *= whip;
		} else if (bone == 10) {
			p.x *= 1.+(.19*guard + .10*hit + .03*breath)*w;
			p.z += (.14*guard + .05*hit)*w;
		}
		p.y += .019*breath + .039*guard;
		p.x += .024*breath;
		p.z += .115*hit + .055*bite - .038*guard;
	} else if (bone == 11) {
		p.z += (.065*abs(step_x)+.04*hit)*w;
		p.x += .046*step_y*w;
	}
	p.y += bob*mass;
	p.z += push*mass;
	p.x += .034*step_x*mass;
	// Collapse across the empty hand. Settle the tail on the tiles.
	mat2 roll = spin(1.538*fall);
	p.xy = roll*(p.xy-vec2(0.,.52)) + vec2(0.,.52-.30*fall);
	NORMAL.xy = roll*NORMAL.xy;
	if (bone == 3) {
		p.y = mix(p.y,.14-.113*w+local.x-.24*w*w,fall*smoothstep(.08,.46,w));
		p.x += .39*fall*w;
	} else if (bone == 4) {
		p.y -= .56*fall*w;
		p.z += .31*fall*w;
	} else if (bone == 5) {
		p.y += .26*fall*w;
		p.z -= .23*fall*w;
	} else if (bone == 10) {
		p.y += .16*fall*w;
		p.z -= .21*fall*w;
	}
	p.y = max(.004,p.y);
	VERTEX = p*size_factor;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.7);
	// Subtle overlapping chevrons, anchored in the rest pose.
	float row = 114.*local.y+39.*local.z;
	float ridge = sin(row+2.5*abs(sin(73.*local.x+51.*local.z)));
	float mottling = .048*ridge*(1.-sheen);
	ALBEDO = paint*(1.+mottling-.26*action.w);
	METALLIC = .46*sheen;
	ROUGHNESS = .67-.45*sheen;
	EMISSION = paint*(.11+glow)+rim*vec3(.23,.34,.42)
		+ vec3(1.18,.73,.51)*action.z + vec3(.52,.14,.02)*action.x;
}
"""

const DARK := Color("201d28")
const IVORY := Color("ffdfac")
const LEATHER := Color("74402a")
const WRAP := Color("c59466")
const BARK := Color("4d2924")
const GOLD := Color("e19c40")
const VENOM := Color("bfff4c")
var _heavy: bool
var _venom: bool
var _hide: Color
var _deep: Color
var _high: Color
var _belly: Color
var _trim: Color

func _palette() -> void:
	if _heavy:
		_hide = Color("b14426")
		_deep = Color("5b222e")
		_high = Color("ee8940")
		_belly = Color("f1b077")
		_trim = Color("f9b032")
	elif _venom:
		_hide = Color("3566a5")
		_deep = Color("252348")
		_high = Color("36c6cb")
		_belly = Color("99debe")
		_trim = VENOM
	else:
		_hide = Color("518d53")
		_deep = Color("1a4947")
		_high = Color("abcb5a")
		_belly = Color("e1bc73")
		_trim = Color("ffb843")

func _trunk() -> void:
	var width := 1.30 if _heavy else (.84 if _venom else 1.)
	_part(0,.11)
	_sweep([Y*.48,Y*.56,Y*.67,Y*.78+Z*.01,Y*.94+Z*.045,Y*1.05+Z*.077,
			Y*1.13+Z*.116,Y*1.24+Z*.194,Y*1.30+Z*.27],
		[.125,Vector2(.206,.168),.164,Vector2(.164*width,.155),Vector2(.217*width,.20),
			Vector2(.237*width,.195),Vector2(.18*width,.152),.159,.144],
		[_deep,_hide,_deep,_hide,_hide,_hide,_high,_hide,_deep],14)
	# A continuous throat shell. Each overlap rolls under the next scale.
	var neck := []
	var plates := []
	var shades := []
	for i in 7:
		var y := .669+.068*i
		var z := .117+.012*i+.0015*i*i
		var r := (.101+.048*sin(i*.434))*width
		neck.append_array([Vector3(0,y,z),Vector3(0,y+.019,z+.013),Vector3(0,y+.047,z+.014)])
		plates.append_array([Vector2(r*.94,.061),Vector2(r,.073),Vector2(r,.071)])
		shades.append_array([_hide,_belly,IVORY.lerp(_belly,.57)])
	neck.append(Vector3(0,1.197,.352))
	plates.append(Vector2(.115,.082))
	shades.append(_belly)
	_sweep(neck,plates,shades,12)
	for i in 6:
		var base := Vector3(0,.757+.077*i,-.12+.025*maxi(i-3,0))
		var length := (.118 if _heavy else .081)+i*.012
		_sweep([base,base+Vector3(0,.038,-.052),base+Vector3(0,.118,-length)],
			[.057,.043,.004],[_deep,_hide,_high],6)
		for side in [-1.,1.]:
			var flank := base+Vector3(side*width*(.061+.009*i),.016,.013)
			_sweep([flank,flank+Vector3(.024*side,.027,-.038),flank+Vector3(.057*side,.048,-.041)],
				[.035,.036,.008],[_deep,_high,_deep],5)
	_part(3,.15)
	var tail := []
	var widths := []
	var rings := []
	var weights := []
	for i in 21:
		var t := i/20.
		tail.append(Vector3(.24*t*t,.56-.46*sin(1.84*t)+.068*pow(t,7.),-.083-1.37*t+.17*t*t*t))
		widths.append((.172 if _heavy else .145)*pow(1.-t,1.18)+.009)
		rings.append(_deep if i in [2,3,7,8,11,12,15,18] else (_high if i in [4,9,13,16,19] else _hide))
		weights.append(t)
	_sweep(tail,widths,rings,10,weights)
	# Loincloth, threaded waist cord, a little pair of hanging teeth.
	_part(0)
	_sweep([Y*.545,Y*.596,Y*.666,Y*.672],[Vector2(.218,.185),Vector2(.212,.185),
		Vector2(.192,.177),Vector2(.186,.167)],[BARK,LEATHER,LEATHER,WRAP],14)
	_part(11)
	var cloth := Color("9c3026") if not _heavy else Color("3a4352")
	_sweep([Vector3(0,.604,.171),Vector3(0,.504,.208),Vector3(.014,.366,.233),Vector3(-.027,.289,.237)],
		[Vector2(.103,.021),Vector2(.142,.022),Vector2(.105,.016),Vector2(.043,.013)],
		[LEATHER,cloth,cloth,BARK],8,[0.,.36,.84,1.])
	_part(0,.69,.08)
	_oval(Vector3(0,.609,.194),Vector3(.059,.056,.022),GOLD,8,4)
	_part(0)
	for s in [-1.,1.]:
		var p := Vector3(.085*s,.625,.17)
		_sweep([p,p+Vector3(s*.007,-.04,.035),p+Vector3(-s*.013,-.107,.067)],
			[.016,.023,.003],[WRAP,IVORY,WRAP],6)

func _leg(s: float) -> void:
	_part(1 if s>0. else 2,.08)
	var bulk := 1.16 if _heavy else 1.
	# A large thigh returns to the high hock before the long three-toed foot.
	_sweep([Vector3(s*.121,.553,.012),Vector3(s*.204,.501,.093),Vector3(s*.233,.415,.152),
			Vector3(s*.237,.369,.105),Vector3(s*.242,.305,-.033),Vector3(s*.246,.214,-.151),
			Vector3(s*.241,.146,-.061),Vector3(s*.235,.077,.042)],
		[.116,.138*bulk,.102*bulk,.088,.078*bulk,.054,.045,.047],
		[_deep,_hide,_high,_hide,_hide,_deep,_hide,_deep],10,[0.,.19,.38,.44,.61,.79,.91,1.])
	var foot := Vector3(s*.236,.062,.119)
	_oval(foot,Vector3(.083,.057,.147),_hide,9,5)
	for i in [-1.,0.,1.]:
		var p := foot+Vector3(.039*i,-.014,.051)
		var tip := p+Vector3(.056*i+.02*s,-.014,.176-.057*absf(i))
		_sweep([p,p.lerp(tip,.54)+Y*.019,tip,tip+Vector3(.018*i,-.025,.056)],
			[.035,.033,.022,.003],[_hide,_high,_deep,IVORY],6)

func _arm(s: float) -> void:
	var club := s>0. and not _venom
	var hand := Vector3(.47,.76,.254) if club else Vector3(s*.399,.71,.281)
	var elbow := Vector3(s*.392,.805,-.036)
	var mass := 1.36 if _heavy else (.82 if _venom else 1.)
	var cap := Vector3(s*.248*mass,1.02,.061)
	_part(4 if s>0. else 5,.07)
	_sweep([Vector3(.167*s*mass,1.024,.054),cap,cap.lerp(elbow,.53),elbow,
			elbow.lerp(hand,.35),elbow.lerp(hand,.8),hand],
		[.088*mass,.121*mass,.099*mass,.071*mass,.084*mass,.063*mass,.068*mass],
		[_deep,_high,_hide,_deep,_hide,_hide,_deep],10,[0.,.09,.23,.41,.65,.91,1.])
	_oval(hand,Vector3(.088,.084,.091)*mass,_hide)
	for i in 3:
		var p := cap+Vector3(s*(.043+i*.022),.057-i*.035,.038-i*.061)*mass
		var axis := Vector3(s,.68-i*.16,-.46)
		_sweep([p,p+axis*.047*mass,p+axis*(.12 if _heavy else .083)*mass],
			[.053*mass,.044*mass,.004],[_deep,_high,IVORY if _heavy else _deep],6,[.08,.09,.12])
	if _heavy:
		for i in 3:
			var start := .32+i*.136
			_sweep([elbow.lerp(hand,start),elbow.lerp(hand,start+.07),elbow.lerp(hand,start+.135)],
				[.125-.009*i,.128-.009*i,.115-.009*i],[LEATHER,WRAP,LEATHER],9,[.62+i*.09,.67+i*.09,.71+i*.09])
	# Fingers turn around the club or spread into a claw.
	for i in [-1.,0.,1.]:
		var p := hand+Vector3(s*.047,i*.042,.019)*mass
		var knuckle := p+Vector3(.014*s,i*.008,.069)*mass
		var claw := knuckle+Vector3(-s*.059,-.008,.027)*mass if club else knuckle+Vector3(-s*.019,.031*i,.063)*mass
		_sweep([p,knuckle,claw,claw+Vector3(-s*.047,-.023,.013)],
			[.037*mass,.032*mass,.022*mass,.002],[_hide,_high,_deep,IVORY],6)

func _cudgel() -> void:
	var hand := Vector3(.47,.76,.254)
	var shaft := Vector3(.117,.78,.614).normalized()
	var length := .83 if _heavy else .73
	var end := hand+shaft*length
	var radius := .157 if _heavy else .108
	_part(4)
	_sweep([hand-shaft*.207,hand-shaft*.158,hand-shaft*.119,hand+shaft*.201,
			end-shaft*.316+X*.015,end-shaft*.118,end,end+shaft*.007],
		[.041,.056,.043,.044,radius*.77,radius,radius*.81,radius*.68],
		[BARK,WRAP,BARK,LEATHER,BARK,LEATHER,BARK,WRAP],9)
	for i in 3:
		var start := hand+shaft*(.11+i*.034)
		_sweep([start,start+shaft*.019,start+shaft*.034],[.05,.055,.051],[LEATHER,WRAP,BARK],7)
	_sweep([end+shaft*.006,end+shaft*.012,end+shaft*.014,end+shaft*.019,end+shaft*.020],
		[radius*.60,radius*.56,radius*.48,radius*.27,radius*.19],[LEATHER,BARK,WRAP,LEATHER,BARK],8)
	_sweep([end-shaft*.302,end-shaft*.276,end-shaft*.247],
		[radius*.82,radius*.90,radius*.88],[BARK,WRAP,BARK],9)
	var across := shaft.cross(X).normalized()
	for i in (6 if _heavy else 2):
		var a := .41+i*2.4
		var axis := (X*cos(a)+across*sin(a)).normalized()
		var base := end-shaft*(.097+i*.043)+axis*radius*.61
		var outer := base+axis*(.172 if _heavy else .096)+shaft*.056
		_sweep([base,base.lerp(outer,.69),outer],[.055,.043,.012],
			[BARK,Color("767079"),Color("dec9b7")] if _heavy else [BARK,LEATHER,WRAP],6)

func _skull() -> void:
	var cheek := 1.16 if _heavy else 1.
	_part(6,.12)
	_sweep([Vector3(0,1.303,.121),Vector3(0,1.344,.204),Vector3(0,1.348,.331),
			Vector3(0,1.331,.43),Vector3(0,1.312,.536),Vector3(0,1.30,.672),Vector3(0,1.28,.715)],
		[.099,Vector2(.181*cheek,.164),Vector2(.22*cheek,.168),Vector2(.194,.139),
			Vector2(.146,.09),Vector2(.138,.077),Vector2(.107,.038)],
		[_deep,_hide,_high,_hide,_hide,_high,_hide],14)
	# The two halves of the mouth each carry an inner lining for the open pose.
	_part(6)
	_sweep([Vector3(0,1.251,.292),Vector3(0,1.236,.46),Vector3(0,1.237,.653),Vector3(0,1.243,.701)],
		[.085,Vector2(.171,.037),Vector2(.132,.027),Vector2(.106,.016)],DARK,12)
	_part(7)
	_sweep([Vector3(0,1.212,.267),Vector3(0,1.187,.389),Vector3(0,1.168,.528),
			Vector3(0,1.184,.642),Vector3(0,1.203,.694)],
		[.09,Vector2(.18*cheek,.078),Vector2(.138,.055),Vector2(.125,.039),Vector2(.087,.024)],
		[_deep,_hide,_belly,_belly,_hide],11)
	_oval(Vector3(0,1.211,.512),Vector3(.141,.024,.19),Color("721839"),10,4)
	for s in [-1.,1.]:
		_part(6,.1)
		var jowl := Vector3(s*.145*cheek,1.27,.313)
		_oval(jowl,Vector3(.093*cheek,.115,.145),_hide)
		# Raised nostrils and high-contrast labial scales.
		var nose := Vector3(s*.084,1.358,.646)
		_oval(nose,Vector3(.042,.025,.048),_high,7,4)
		_oval(nose+Vector3(.008*s,.015,.017),Vector3(.022,.012,.024),DARK,7,4)
		_sweep([Vector3(.104*s,1.257,.692),Vector3(.142*s,1.252,.574),
				Vector3(.178*s,1.251,.443),Vector3(.196*s*cheek,1.271,.362)],
			[.013,.022,.026,.031],[_belly,_belly,_high,_deep],6,[],Y)
		for i in 4:
			var p := Vector3((.116+i*.014)*s,1.249,.654-i*.057)
			var h := .083 if i==1 else .041
			_sweep([p,p+Vector3(.012*s,-h*.54,-.003),p+Vector3(.005*s,-h,-.019)],
				[.017,.012,.002],[WRAP,IVORY,IVORY],5)
		_eye(s)
		_part(6)
		if _venom:
			_frill(s)
		else:
			for j in 3:
				var root := Vector3(s*(.126+.031*j)*cheek,1.451-.079*j,.248)
				_sweep([root,root+Vector3(s*.043,.021,-.085),root+Vector3(s*.101,.062-j*.042,-.202)],
					[.078,.053,.004],[_deep,_high,IVORY if _heavy else _trim],7)
	_part(6)
	for i in 4:
		var p := Vector3(0,1.463-.019*i,.374-.076*i)
		var h := (.089 if _heavy else .157)-i*.014
		_sweep([p,p+Vector3(0,h*.55,-.038),p+Vector3(0,h,-.107)],
			[.053,.036,.003],[_deep,_high,_trim],7)
	if _venom:
		_lash()

func _eye(s: float) -> void:
	var p := Vector3(s*.154,1.403,.437)
	var gaze := Vector3(.66*s,.23,.714)
	_part(6)
	_oval(p-gaze*.019,Vector3(.088,.082,.081),_deep,9)
	_part(8,.32,.56)
	_oval(p+gaze*.017,Vector3(.064,.060,.059),_trim,10,7)
	_part(8,.5)
	_oval(p+gaze*.062,Vector3(.025,.051,.024),DARK,7)
	_part(8,0.,1.6)
	_oval(p+gaze*.076+Y*.022-X*.007,Vector3.ONE*.012,IVORY,6,4)
	_part(6)
	_sweep([Vector3(.064*s,1.416,.502),Vector3(.136*s,1.465,.458),
			Vector3(.208*s,1.504,.34),Vector3(.284*s,1.552,.224)],
		[.019,.042,.047,.003],[_deep,_high,_high,IVORY if _heavy else _deep],8,[],Y)

func _frill(s: float) -> void:
	var root := Vector3(s*.141,1.318,.255)
	_part(10,.12,.08)
	for i in 7:
		var a := -.93+i*.30
		var axis := Vector3(s*cos(a),sin(a),-.36)
		var end := root+axis*(.369+.041*cos(a))
		_sweep([root,root.lerp(end,.52),root.lerp(end,.78),root.lerp(end,.89),end],
			[.063,Vector2(.084,.034),Vector2(.076,.023),Vector2(.053,.016),.005],
			[_deep,_hide,_high,_deep,VENOM],7,[0.,.41,.68,.87,1.],Vector3(-s*sin(a),cos(a),0))
		_sweep([root+Z*.033,root.lerp(end,.67)+Z*.029,end+axis*.025],
			[.016,.018,.002],[_hide,_belly,VENOM],5,[0.,.68,1.])

func _lash() -> void:
	_part(9,.35,.47)
	var muscle := Color("f23973")
	var points := []
	var widths := []
	var colors := []
	var weights := []
	for i in 17:
		var t := i/18.
		points.append(Vector3(0,1.223-.024*t,.393+.348*t))
		widths.append(.048-.023*t)
		colors.append(muscle if i%3 else Color("ff8b8c"))
		weights.append(t)
	_sweep(points,widths,colors,7,weights)
	for s in [-1.,1.]:
		_sweep([points.back(),Vector3(.034*s,1.2,.723),Vector3(.081*s,1.211,.741)],
			[.027,.021,.004],[muscle,VENOM,VENOM],6,[16./18.,17./18.,1.])
