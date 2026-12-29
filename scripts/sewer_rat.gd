extends Node3D
## Sewer encounters. +Z points forward. A corpse can be held indefinitely at death = 1.
## One surface per species, with the motion of each animal driven by its own uniforms.

static var _meshes := {}
static var _shader: Shader
var _skin: ShaderMaterial
var _phase: float

func setup(kind: String) -> void:
	if _skin:
		return
	assert(kind == "rat" or kind == "thug")
	if not _shader:
		_shader = Shader.new()
		_shader.code = COAT
	if not _meshes.has(kind):
		_st = SurfaceTool.new()
		_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if kind == "rat":
			_rat()
		else:
			_scavenger()
		_st.generate_normals()
		_meshes[kind] = _st.commit()
		_st = null
	_skin = ShaderMaterial.new()
	_skin.shader = _shader
	_skin.set_shader_parameter("biped",kind == "thug")
	var shape := MeshInstance3D.new()
	shape.name = "SewerRat" if kind == "rat" else "NeedleCarrier"
	shape.mesh = _meshes[kind]
	shape.material_override = _skin
	shape.extra_cull_margin = .65
	add_child(shape)
	_phase = float(get_instance_id() % 997) * .618034
	pose(0.,0.,0.,0.,0.,0.)

func pose(time: float, pace: float, attack: float, hurt: float, _roll: float, death: float) -> void:
	var fall := smoothstep(.03,.88,death)
	var life := 1.-fall
	var stride := 22.*time + _phase
	var idle := sin(6.*time + _phase)*life
	var sniff := sin(15.*time + _phase)*life
	var run := clampf(pace,0.,1.)*life
	var blink := smoothstep(.988,.999,sin(time*2.81+_phase))
	var wind := smoothstep(0.,.35,attack)*(1.-smoothstep(.35,.5,attack))
	var strike := smoothstep(.35,.51,attack)*(1.-smoothstep(.54,.94,attack))
	_skin.set_shader_parameter("step_cycle",Vector4(sin(stride)*run, cos(stride)*run, idle, sniff))
	_skin.set_shader_parameter("action",Vector4((strike-.46*wind)*life,wind*life,clampf(hurt,0.,1.)*life,fall))
	_skin.set_shader_parameter("eyelid",maxf(blink,fall))

# UV stores the joint number and weight. UV2 holds metal and light response.
const COAT := """
shader_type spatial;
uniform bool biped;
uniform vec4 step_cycle;
uniform vec4 action;
uniform float eyelid;
varying float glint;
varying float metal;
varying vec3 local;

void vertex() {
	vec3 p = VERTEX;
	local = p;
	float w = UV.y;
	int bone = int(round(UV.x));
	float lunge = action.x;
	float guard = action.y;
	float fall = action.w;
	float walk = step_cycle.x;
	float reach = step_cycle.y;
	float bob = step_cycle.z * .008 + abs(walk)*.033 - guard*.051 - action.z*.033;
	float mass = 1.;
	if (bone == 1 || bone == 2 || bone == 3 || bone == 4) {
		float side = (bone == 1 || bone == 4) ? 1. : -1.;
		p.z += w*side*walk*(biped ? .117 : .146);
		p.y += max(0.,reach*side)*w*.081;
		mass = 1.-w;
	} else if (bone == 5) {
		p.x += (.067*step_cycle.z + .112*walk)*w*w;
		p.y += (.022*step_cycle.w + .021*reach)*w*w;
		mass = 1.-w;
	} else if (bone == 6 || bone == 7 || bone == 10) {
		if (bone == 10) {
			float mid = biped ? .49 : .392;
			p.y = mix(p.y,mid,eyelid*.91);
			p.z -= eyelid*.014;
		}
		p.y += .012*step_cycle.w + .034*lunge;
		p.x += .013*step_cycle.z;
		p.z += (biped ? .045 : .095)*lunge;
		if (bone == 7) {
			p.y -= .024*max(0.,lunge)*w;
			p.z -= .014*max(0.,lunge)*w;
		}
	} else if (bone == 8) {
		// Pivot the needle about the hand. Keep its shaft rigid during the thrust.
		float a = w*(-.45*lunge - .20*guard + .06*walk);
		mat2 pitch = mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)));
		p.yz = pitch*(p.yz - vec2(.286,.142)) + vec2(.286,.142);
		NORMAL.yz = pitch*NORMAL.yz;
		p.z += w*(.208*lunge - .058*walk);
		p.y += w*(.045*lunge + .048*guard);
	} else if (bone == 9) {
		p.z += w*(.081*walk - .115*lunge);
	}
	p.y += bob*mass;
	p.z += ((biped ? .137 : .187)*lunge - .103*action.z)*mass;
	p.x += .016*walk*mass;
	// Roll onto the flank. Keep the tail on the floor, settle loose gear last.
	float angle = 1.571*fall;
	mat2 turn = mat2(vec2(cos(angle),-sin(angle)),vec2(sin(angle),cos(angle)));
	float axis = biped ? .26 : .28;
	p.xy = turn*(p.xy-vec2(0.,axis)) + vec2(0.,axis - (biped ? .183 : .127)*fall);
	NORMAL.xy = turn*NORMAL.xy;
	if (bone == 5) {
		// Keep the cross-section round while the bent tip settles onto the floor.
		float center = biped ? .104*sin(4.*w) : .39*w*w + .098*sin(6.*w);
		float rest = biped ? .073 : .06-.036*w;
		p.y = mix(p.y,rest+.78*(center-local.x),fall*smoothstep(.07,.42,w));
	}
	if (bone == 8) p.y += .198*fall*w;
	p.y = max(.005,p.y);
	VERTEX = p;
	metal = UV2.x;
	glint = UV2.y * (1.-fall);
	if (bone == 10) glint *= 1.-eyelid;
}
void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.5);
	// Low-contrast clumps follow the length of the coat. Local coordinates
	// keep markings attached through the whole gait and fall.
	float strand = local.x*196. + 6.*sin(local.z*7.) + local.y*82.;
	float tuft = sin(strand + 2.*cos(strand*.41-local.z*18.));
	float fur = .033*tuft*smoothstep(.14,.26,local.y)*(1.-metal);
	ALBEDO = paint*(1.-.22*action.w+fur);
	METALLIC = metal*.54;
	ROUGHNESS = .82-.55*metal;
	EMISSION = paint*(.099+glint) + rim*vec3(.25,.38,.46) + vec3(1.1,.66,.37)*action.z + vec3(.55,.12,.024)*action.y;
}
"""

const INK := Color("211b23")
const FANG := Color("ffdfa5")
const HIDE := Color("ae6767")
const HAIR := Color("6a5860")
const BRASS := Color("efad53")
const IRON := Color("516170")
const CREAM := Color("efddbd")
const SHADOW := Color("40333c")
const WATER := Color("c4e9ed")
const SIDES := [-1.,1.]
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
var _st: SurfaceTool
var _first := 0
var _bone := 0

func _part(id: int, metal := 0., light := 0.) -> void:
	_bone = id
	_st.set_uv2(Vector2(metal,light))

func _tri(a: int, b: int, c: int) -> void:
	_st.add_index(a)
	_st.add_index(b)
	_st.add_index(c)

# Sweep an ellipse around a polyline with a parallel-transported frame.
func _tube(path: Array, radii: Array, colors: Variant, n := 8, axis := X, weights := []) -> void:
	var u := axis
	for i in path.size():
		var tangent: Vector3 = (path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]).normalized()
		if absf(tangent.dot(u)) > .99:
			u = Y if absf(tangent.y) < .99 else Z
		u = (u - tangent*tangent.dot(u)).normalized()
		var v := u.cross(tangent)
		var size: Vector2 = radii[i] if radii[i] is Vector2 else Vector2.ONE*radii[i]
		_st.set_uv(Vector2(_bone,1. if weights.is_empty() else weights[i]))
		_st.set_color(colors[i] if colors is Array else colors)
		for j in n:
			var a := j*TAU/n
			_st.add_vertex(path[i] + u*cos(a)*size.x + v*sin(a)*size.y)
			if i > 0:
				var l := _first+(i-1)*n+j
				var r := _first+(i-1)*n+(j+1)%n
				_tri(l,r,l+n)
				_tri(r,r+n,l+n)
	var end := _first+(path.size()-1)*n
	for j in range(1,n-1):
		_tri(_first,_first+j+1,_first+j)
		_tri(end,end+j,end+j+1)
	_first += path.size()*n

func _ball(p: Vector3, size: Vector3, col: Color, n := 10, rows := 6) -> void:
	var path := []
	var widths := []
	for i in rows:
		var a := .14+(PI-.28)*i/(rows-1)
		path.append(p-Y*cos(a)*size.y)
		widths.append(Vector2(size.x,size.z)*sin(a))
	_tube(path,widths,col,n)

func _eyes(p: Vector3, s: float, r: float) -> void:
	var out := Vector3(.60*s,.30,.74)
	_part(10,.6)
	_ball(p,Vector3.ONE*r*1.28,INK)
	_part(10,.25,1.22)
	_ball(p+out*r*.50,Vector3.ONE*r*.95,Color("ff711b"))
	_part(10,.3)
	_ball(p+out*r*.93,Vector3.ONE*r*.58,INK,8,5)
	_part(10,0.,1.8)
	_ball(p+(out*1.21+Y*.37)*r,Vector3.ONE*r*.25,CREAM,6,4)

func _paws(pos: Vector3, bone: int, col: Color, claw: Color) -> void:
	_part(bone)
	_ball(pos,Vector3(.054,.032,.078),col,8,5)
	for i in [-1,0,1]:
		var root := pos + Vector3(i*.024,-.006,.023)
		var tip := root + Vector3(.014*i,-.012,.071-absf(i)*.016)
		_tube([root,tip,tip+Vector3(.005*i,-.006,.024)],[.021,.014,.002],[col,col,claw],5)

func _rat() -> void:
	_part(0)
	_tube([Vector3(0,.29,-.54),Vector3(0,.30,-.48),Vector3(0,.32,-.33),
		Vector3(0,.34,-.18),Vector3(0,.32,.0),Vector3(0,.30,.17),Vector3(0,.31,.27),Vector3(0,.33,.38)],
		[.051,.145,Vector2(.208,.215),Vector2(.208,.238),Vector2(.18,.21),.182,.158,.093],
		[SHADOW,HAIR,HAIR,Color("857278"),HAIR,Color("7b6268"),SHADOW,SHADOW],18)
	# Ruffled spine, buff underside and small, swept tufts along the flanks.
	var buff := Color("b18a7c")
	_tube([Vector3(0,.215,-.338),Vector3(0,.197,-.215),Vector3(0,.196,.012),Vector3(0,.206,.192)],
		[.059,Vector2(.155,.114),Vector2(.153,.105),.072],[HAIR,buff,buff,HAIR],14)
	for i in 13:
		var a := (i-6.)*.15
		var p := Vector3(.033*sin(i*1.7),.516-.096*a*a,-.101+a*.289)
		_tube([p,p+Vector3(.015*sin(i),.044,-.043),p+Vector3(.024*sin(i),.060,-.125)],
			[.048,.033,.002],[HAIR,Color("5a4951"),SHADOW],6)
	for side in SIDES:
		for i in 5:
			var p := Vector3(side*(.136+.019*sin(i)),.32+.019*i,.203-.103*i)
			_tube([p,p+Vector3(.027*side,.003,-.041),p+Vector3(.047*side,-.044,-.134)],
				[.049,.038,.002],[HAIR,Color("867177"),HAIR],6,Y)
	_part(5)
	var tail := []
	var widths := []
	var colors := []
	var weights := []
	for i in 30:
		var t := i/29.
		tail.append(Vector3(.39*t*t+.098*sin(6.*t),.068+.19*pow(1.-t,6.)+.036*t,-.48-.91*t+.24*t*t*t))
		widths.append((.061-.053*t)*(1. if i%2 else .92))
		colors.append(Color("965157") if i%2 else Color("d99083"))
		weights.append(t)
	_tube(tail,widths,colors,8,X,weights)
	for side in SIDES:
		var s: float = side
		_part(1 if s>0 else 2)
		_tube([Vector3(s*.122,.351,-.29),Vector3(s*.17,.255,-.205),Vector3(s*.172,.181,-.19),
			Vector3(s*.182,.088,-.35),Vector3(s*.187,.042,-.275)],[.091,.113,.079,.045,.035],
			[HAIR,HAIR,SHADOW,SHADOW,HIDE],10,X,[0.,.26,.45,.87,1.])
		_paws(Vector3(s*.187,.037,-.25),_bone,HIDE,FANG)
		_part(3 if s>0 else 4)
		_tube([Vector3(s*.12,.302,.21),Vector3(s*.14,.167,.139),Vector3(s*.14,.071,.228),
			Vector3(s*.14,.04,.25)],[.074,.058,.034,.028],[HAIR,SHADOW,SHADOW,HIDE],9,X,[0.,.39,.84,1.])
		_paws(Vector3(s*.14,.037,.262),_bone,HIDE,FANG)
	# A narrow, sloping bridge and paired muzzle pads around the incisors.
	_part(6)
	_tube([Vector3(0,.35,.214),Vector3(0,.369,.31),Vector3(0,.369,.406),
		Vector3(0,.343,.50),Vector3(0,.305,.577),Vector3(0,.297,.652)],
		[.07,.147,.148,.113,.082,.049],[SHADOW,HAIR,Color("897578"),HAIR,HAIR,CREAM],16)
	_part(7)
	_tube([Vector3(0,.278,.404),Vector3(0,.238,.50),Vector3(0,.218,.60)],
		[.075,Vector2(.084,.057),Vector2(.052,.026)],[SHADOW,HAIR,Color("e4ae94")],10,X,[0.,.5,1.])
	_part(6,.65)
	_ball(Vector3(0,.303,.659),Vector3(.052,.043,.039),Color("9b484e"))
	for side in SIDES:
		var s: float = side
		_part(6)
		_ball(Vector3(s*.040,.264,.59),Vector3(.053,.042,.064),Color("dabda5"))
		_tube([Vector3(s*.021,.252,.62),Vector3(s*.02,.196,.63),Vector3(s*.016,.18,.621)],
			[.021,.017,.013],[CREAM,FANG,BRASS],7)
		for j in 3:
			var p := Vector3(s*.074,.255+j*.012,.592)
			_tube([p,p+Vector3(s*.088,.013*(j-1),.026*j-.01),p+Vector3(s*(.164+.024*j),.05*(j-1),.076*j-.066)],
				[.006,.004,.001],CREAM,4)
		# The last rings turn back into the concha, leaving a raised rim.
		var ear := Vector3(s*.148,.472,.346)
		var axis := Vector3(.68*s,.45,.58).normalized()
		_tube([ear-axis*.057,ear-axis*.025,ear,ear+axis*.021,ear+axis*.029,ear+axis*.017],
			[.048,.091,.104,.101,.084,.063],[SHADOW,HAIR,HIDE,Color("e4a48f"),HIDE,Color("75333d")],14)
		_tube([Vector3(s*.051,.401,.533),Vector3(s*.096,.434,.473),Vector3(s*.142,.445,.409)],
			[.016,.029,.004],[SHADOW,HAIR,SHADOW],8,Y)
		for i in 2:
			var p := Vector3(s*.106,.337-i*.032,.461)
			_tube([p,p+Vector3(.014*s,.005,-.04),p+Vector3((.076-.014*i)*s,-.032,-.113)],
				[.026,.035,.002],[HAIR,buff,HAIR],6,Y)
		_eyes(Vector3(s*.099,.392,.495),s,.034)

func _scavenger() -> void:
	var grey := Color("8d949d")
	var slate := Color("4e5565")
	var red := Color("cb412b")
	_part(0)
	_tube([Y*.143,Y*.193,Y*.243,Y*.304,Y*.351+Z*.025,Y*.39+Z*.037],
		[.07,.116,.105,.127,.147,.089],[INK,SHADOW,SHADOW,slate,grey,slate],14)
	# Belt, brass clasp, and a scrap of red cloth trailing off one shoulder.
	_part(0,.35)
	_tube([Y*.215,Y*.25],[.123,.118],[INK,Color("834631")],14)
	_part(0,.65)
	_ball(Vector3(0,.23,.12),Vector3(.041,.032,.012),BRASS,7,5)
	_part(0)
	_tube([Y*.334+Z*.013,Y*.37+Z*.012,Y*.409+Z*.03],[.152,.164,.136],[Color("891d1e"),red,Color("ff7243")],14)
	_tube([Vector3(.07,.369,-.092),Vector3(.173,.37,-.177),Vector3(.19,.29,-.27),Vector3(.25,.27,-.39)],
		[.024,Vector2(.048,.022),Vector2(.066,.013),.002],[red,red,Color("c33225"),red],7)
	_part(5)
	var tail := []
	var widths := []
	var colors := []
	var weights := []
	for i in 17:
		var t := i/16.
		tail.append(Vector3(.104*sin(4.*t),.192+.12*t*t-.078*sin(PI*t),-.075-.624*t))
		widths.append(.051+.038*sin(t*PI)-.048*pow(t,9.))
		colors.append(INK if i >= 14 or i%5<3 else grey)
		weights.append(t)
	_tube(tail,widths,colors,10,X,weights)
	for side in SIDES:
		var s: float = side
		_part(1 if s>0 else 2)
		_tube([Vector3(s*.061,.187,0.),Vector3(s*.095,.116,.043),Vector3(s*.121,.068,-.028),Vector3(s*.123,.036,.014)],
			[.068,.051,.041,.034],[slate,SHADOW,INK,INK],9,X,[0.,.42,.86,1.])
		_paws(Vector3(s*.123,.037,.042),_bone,INK,CREAM)
		var hand := Vector3(.209,.286,.142) if s>0 else Vector3(-.239,.226,.119)
		var elbow := Vector3(.21*s,.244,-.025)
		_part(8 if s>0 else 9)
		_tube([Vector3(.106*s,.334,.014),Vector3(.172*s,.307,-.03),elbow,elbow.lerp(hand,.54),hand],
			[.072,.067,.051,.045,.039],[slate,grey,INK,Color("94552e"),INK],10,Y,[0.,.14,.44,.76,1.])
		_ball(hand,Vector3(.052,.054,.054),INK)
		for j in 3:
			var p := hand+Vector3(s*.046,(j-1)*.026,.008)
			_tube([p,p+Z*.039,p+Vector3(-s*.03,-.004,.057)],[.018,.016,.004],[slate,INK,CREAM],6,Y)
	_part(8,.23)
	var palm := Vector3(.209,.286,.142)
	var shaft := Vector3(.06,.41,.91).normalized()
	_tube([palm-shaft*.46,palm-shaft*.421,palm+shaft*.284,palm+shaft*.341],
		[.026,.018,.017,.022],[BRASS,Color("754536"),Color("b97849"),BRASS],8)
	_part(8,.85,.31)
	_tube([palm+shaft*.322,palm+shaft*.375,palm+shaft*.53,palm+shaft*.757],
		[.032,.037,.023,.002],[IRON,WATER,Color("90b7c3"),WATER],7)
	_part(8)
	for j in 4:
		var p := palm + shaft*(.251+j*.017)
		_tube([p,p+shaft*.009,p+shaft*.016],[.021,.026,.022],[red,BRASS,red],8)
	# Broad wedge skull with two white cheek fans, dark eyestripe and cream brows.
	_part(6)
	_tube([Vector3(0,.368,.055),Vector3(0,.411,.077),Vector3(0,.472,.074),
		Vector3(0,.544,.055),Vector3(0,.594,.051),Vector3(0,.609,.034)],
		[.064,Vector2(.174,.126),Vector2(.198,.159),Vector2(.168,.14),Vector2(.11,.092),.061],
		[INK,CREAM,grey,grey,slate,slate],18)
	for side in SIDES:
		var s: float = side
		_part(6)
		var p := Vector3(s*.133,.552,.029)
		_tube([p,p+Vector3(s*.028,.045,-.018),p+Vector3(s*.047,.104,-.026)],
			[.068,Vector2(.068,.043),.014],[slate,CREAM,CREAM],10)
		_tube([p+Z*.044,p+Vector3(s*.023,.046,.026),p+Vector3(s*.042,.082,.006)],
			[.043,.041,.007],[INK,INK,SHADOW],10)
		for i in 3:
			var a := Vector3(s*.109,.461-i*.023,.13)
			_tube([a,a+Vector3(.043*s,.006,.002),a+Vector3((.137-.018*i)*s,.01-i*.013,-.047)],
				[.064,.049,.002],[grey,CREAM,CREAM],8,Y)
		_tube([Vector3(s*.028,.488,.211),Vector3(s*.113,.486,.185),Vector3(s*.167,.47,.129),Vector3(s*.239,.451,.104)],
			[.038,.06,.046,.002],INK,10,Y)
		_tube([Vector3(s*.036,.513,.215),Vector3(s*.109,.539,.18),Vector3(s*.186,.546,.107)],
			[.017,.029,.005],CREAM,9,Y)
		_eyes(Vector3(s*.109,.49,.223),s,.028)
		_part(6)
		_ball(Vector3(s*.039,.435,.235),Vector3(.054,.043,.052),CREAM)
		_tube([Vector3(s*.054,.416,.255),Vector3(s*.056,.374,.253)],[.015,.002],FANG,6)
	_part(6,.56)
	_ball(Vector3(0,.465,.276),Vector3(.049,.033,.031),INK)
	_part(7)
	_ball(Vector3(0,.398,.198),Vector3(.072,.029,.072),SHADOW)
