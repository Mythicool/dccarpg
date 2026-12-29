extends "res://scripts/mob_mesh.gd"
## Ground-level origin. +Z forward. The pigmented tissue writes depth first,
## then one outward-facing gel surface tints it without sorting the folds.
const BRAIN := Vector3(0,1.407,0)
const INK := Color("251634")
const WINE := Color("74203f")
const FLESH := Color("e87179")
const PEACH := Color("ffc08e")
const VIOLET := Color("784ea4")
const AQUA := Color("68e4e0")
const SKY := Color("b7fbf3")
static var _meshes: Array[ArrayMesh] = []
static var _shaders: Array[Shader] = []
var _mats: Array[ShaderMaterial] = []
var _phase := 0.

func setup(kind: String) -> void:
	if not _mats.is_empty(): return
	assert(kind=="jelly")
	_phase = fposmod(float(get_instance_id()%997)*.618034,TAU)
	if _meshes.is_empty():
		_begin_mesh()
		_cortex()
		_collar()
		_tendrils()
		_meshes.append(_end_mesh())
		_begin_mesh()
		_bell()
		_meshes.append(_end_mesh())
		for surface in [TISSUE,GEL]:
			var shade := Shader.new()
			shade.code = MOTION+surface
			_shaders.append(shade)
	for i in 2:
		var mat := ShaderMaterial.new()
		mat.shader = _shaders[i]
		_mats.append(mat)
		_attach("Cortex" if i==0 else "Bell",_meshes[i],mat,1.56)
		if i==1: get_child(-1).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pose(0.,0.,0.,0.,0.,0.)

func pose(time: float, pace: float, attack: float, hurt: float, _roll: float, death: float) -> void:
	var fall := clampf((death-.02)/.54,0.,1.)
	var bounce := clampf((death-.56)/.37,0.,1.)
	var alive := 1.-smoothstep(.03,.56,death)
	var warning := smoothstep(.04,.40,attack)*(1.-smoothstep(.40,.51,attack))
	var pulse := smoothstep(.41,.50,attack)*(1.-smoothstep(.52,.83,attack))
	var motion := Vector4(2.96*time+_phase,clampf(pace,0.,1.)*alive,fall*fall,4.*bounce*(1.-bounce))
	var state := Vector4(warning*alive,pulse*alive,clampf(hurt,0.,1.)*alive,clampf(death,0.,1.))
	for mat in _mats:
		mat.set_shader_parameter("motion",motion)
		mat.set_shader_parameter("state",state)

func _cortex() -> void:
	# The lobes are split along Z. Rows of looping gyri ride the dorsal
	# surface, so their darker gaps remain legible at the overhead camera.
	_part(0,.38,.11)
	for side in [-1.,1.]:
		var pole := Vector3(side*.164,0.,0.)
		_oval(BRAIN+pole,Vector3(.159,.192,.302),WINE,10,7)
		for k in 6:
			var path := []
			var widths := []
			var tones := []
			for j in 17:
				var t := -1.481+j*2.962/16.
				t += .122*sin(t*4.5+k*.755)*cos(t)
				var a := -.39+k*.588+.221*sin(t*(4.64+.56*sin(k*2.19))+k*1.69+side*.62)+.103*cos(t*8.7+k*1.164)
				a -= .213*smoothstep(2.4,2.73,a)
				var normal := Vector3(.158*side*cos(a)*cos(t),.191*sin(a)*cos(t),.301*sin(t))
				path.append(BRAIN+pole+normal)
				widths.append(.015+.034*cos(t)+.005*sin(k*3.4+j*1.57))
				tones.append(FLESH.lerp(PEACH,clampf(.105+.21*sin(t*6.3+k*4.7)+.111*sin(a),0.,.5)))
			_sweep(path,widths,tones,6)
		# Curving temporal folds and a separate, darker hind lobe.
		var curve := []
		for i in 10:
			var a := -1.3+i*.29
			curve.append(BRAIN+pole+Vector3(side*.114*cos(a),-.123+.023*cos(3.*i),.273*sin(a)))
		_sweep(curve,[.026,.047,.055,.042,.053,.039,.053,.039,.041,.026],Color("bd4a67"),7)
		_oval(BRAIN+Vector3(.105*side,-.144,-.143),Vector3(.12,.1,.145),Color("9a355a"),9)
	_part(0,.37,.23)
	_sweep([BRAIN-Y*.047,BRAIN-Y*.192,Vector3(0,1.109,.01),Vector3(0,.943,.029)],
		[.087,.121,.083,.025],[WINE,VIOLET,Color("563676"),INK],10)

func _collar() -> void:
	var contour := []
	var widths := []
	var colors := []
	for i in 65:
		var a := TAU*i/64.
		var radial := X*cos(a)+Z*sin(a)
		contour.append(radial*(.476+.014*cos(8.*a))+Y*(1.118+.043*cos(8.*a)))
		widths.append(.036+.011*sin(8.*a))
		colors.append(Color("5e4296").lerp(AQUA,.43+.36*cos(a*8.)))
	_part(2,.32,.33)
	_sweep(contour,widths,colors,6)
	_part(2,.42,.16)
	_sweep([Y*1.035,Y*1.092,Y*1.183,Y*1.22],[.06,.188,.316,.232],[INK,Color("633368"),Color("643f81"),VIOLET],14)
	for i in 8:
		var a := (i+.5)*PI*.25
		var radial := X*cos(a)+Z*sin(a)
		var p := radial*.49+Y*1.078
		_part(2,.33,.51)
		_oval(p,Vector3(.05,.061,.05),AQUA,7,4)
		_part(2,.15,.27)
		var curl := (Z*cos(a)-X*sin(a))*.052
		_sweep([p,p-radial*.058+Y*.09+curl*.43,p-radial*.13+Y*.131+curl,p-radial*.22+Y*.109,p-radial*.341+Y*.072-curl],
			[.028,.041,.036,.046,.037],[AQUA,VIOLET,INK,VIOLET,INK],6)

func _tendrils() -> void:
	# Eight long trailing filaments and four short ruffled oral arms.
	for i in 12:
		var inner := i>=8
		var a := i*PI*(.5 if inner else .25)+(.0 if inner else PI*.125)
		var radial := X*cos(a)+Z*sin(a)
		var tangent := Z*cos(a)-X*sin(a)
		var path := []
		var widths := []
		var colors := []
		var influence := []
		var length := .61+.084*cos(i*3.6) if inner else .79+.103*sin(i*2.37)
		var sections := 13 if inner else 16
		for j in sections:
			var u := float(j)/(sections-1)
			var wave := sin(8.3*u+i*2.08)
			var curl := smoothstep(.77,1.,u)
			var radius := .044+.116*u if inner else .49-.094*u
			var pos := Y*(1.081-length*u+.081*curl*curl)+radial*(radius+.066*wave*u)
			pos += tangent*(.081*sin(u*6.9+i*.74)*u+.115*curl)
			path.append(pos)
			var w := lerpf(.041,.011,u)
			if inner:
				widths.append(Vector2(w*1.77*(1.+.38*cos(17.8*u)),w*.75))
				colors.append(Color("bd6297").lerp(PEACH,u*.91))
			else:
				widths.append(w*(.82 if i%2 else 1.))
				colors.append(VIOLET.lerp(INK,sin(PI*u)*.82).lerp(AQUA,smoothstep(.49,.94,u)))
			influence.append(u)
		_part(i+3,.27,.15 if inner else .29)
		_sweep(path,widths,colors,6,influence,tangent)

func _bell() -> void:
	# Uneven scalloped rim narrows into a convex umbrella. UV coordinates
	# wind around the bell, leaving the center clear to read the folds.
	const PROFILE = [[.974,.508],[1.042,.542],[1.074,.552],[1.121,.536],[1.194,.499],[1.308,.484],[1.428,.452],[1.563,.404],[1.684,.331],[1.763,.226],[1.812,.117],[1.829,.029]]
	const N = 48
	_part(1,.86,.27)
	for row in PROFILE.size():
		var fade := 1.-smoothstep(0.,5.,row)
		var h: float = PROFILE[row][0]
		var r: float = PROFILE[row][1]
		for j in N:
			var a := TAU*j/N
			var radial := X*cos(a)+Z*sin(a)
			var scallop := cos(8.*a)
			var p := radial*r*(1.+.029*scallop)+Y*(h+(.054*scallop+.012*cos(16.*a))*fade)
			_st.set_uv(Vector2(1.,fade))
			_st.set_color(Color("9983d3").lerp(AQUA,.76-.36*fade))
			_st.add_vertex(p)
			if row:
				var l := (row-1)*N+j
				var next := (row-1)*N+(j+1)%N
				_face(l,next,l+N)
				_face(next,next+N,l+N)
	var top := (PROFILE.size()-1)*N
	for j in range(1,N-1):
		_face(top,top+j,top+j+1)

const MOTION := """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 motion;
uniform vec4 state;
varying vec3 rest;
varying float energy;

void vertex(){
	vec3 p = VERTEX;
	rest = p;
	float t = motion.x;
	float pace = motion.y;
	float drop = motion.z;
	float spring = motion.w;
	float live = 1.-drop;
	float draw = state.x;
	float blast = state.y;
	float flinch = state.z;
	float swell = sin(t)*live;
	float bob = .083*sin(t-.61)*live + .105*draw + .066*blast - .057*flinch;
	float pulse = .067*swell - .124*draw + .188*blast + .086*flinch;
	int id = int(round(UV.x));
	float tissue = id==0 ? .24 : 1.;
	float rim = id==1 ? UV.y : 1.;
	p.xz *= 1.+pulse*tissue*(.55+.45*rim);
	p.y -= (p.y-1.36)*pulse*tissue*.83;
	if(id>=3){
		float u = UV.y;
		float seed = float(id)*2.391;
		float a = id<11 ? (float(id)-2.5)*.785398 : (float(id)-11.)*1.570796;
		vec2 dir = vec2(cos(a),sin(a));
		float drift = sin(1.41*t-5.*u+seed);
		vec2 ripple = vec2(drift,cos(t*1.12-7.*u+seed));
		p.xz += ripple*(.073+.043*pace)*u*live;
		p.xz += dir*u*((.22+.093*u)*blast-.102*draw+.51*drop);
		p.z -= (.42*pace+.14*flinch)*u*u;
		p.y += (.029*drift*live + .183*blast+.122*pace)*u*u;
		energy = .59*pow(max(0.,sin(3.1*t-10.*u+seed)),8.);
	} else {
		energy = .081*(1.+swell);
	}
	// One falling squash and one elastic rebound. Splay the loose ends
	// instead of letting them follow the cap through the floor.
	float crush = smoothstep(.32,1.,drop)*(1.-.81*spring);
	p.xz *= 1.+.34*crush;
	p.y = (p.y-1.36)*(1.-.56*crush)+1.36+bob-1.143*drop+.31*spring;
	p.z += (.17*pace-.155*flinch+.11*blast)*(rest.y-.78);
	p.x += .041*cos(t*.76)*live;
	p.y = max(.018,p.y);
	VERTEX = p;
}
"""

const TISSUE := """
void fragment(){
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.4);
	float alive = 1.-state.w;
	ALBEDO = paint*(.94-.29*state.w);
	ROUGHNESS = .58-.34*UV2.x;
	SPECULAR = .43;
	EMISSION = (paint*(UV2.y+energy)+edge*vec3(.22,.12,.27)
		+vec3(.34,.076,.16)*state.x+vec3(.083,.307,.426)*state.y)*alive
		+vec3(1.18,.73,.51)*state.z;
}
"""
const GEL := """
void fragment(){
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.96);
	float a = atan(rest.z,rest.x);
	float veins = pow(max(0.,cos(8.*a+.51*sin(13.*rest.y))),11.);
	veins *= 1.-smoothstep(1.60,1.825,rest.y);
	float skirt = 1.-smoothstep(1.04,1.33,rest.y-.056*cos(8.*a));
	float wet = pow(max(0.,dot(NORMAL,vec3(-.49,.497,.716))),74.);
	float lip = 1.-smoothstep(.01,.035,abs(rest.y-1.026-.054*cos(8.*a)));
	float charge = state.x*.33+state.y;
	vec3 tint = mix(vec3(.13,.61,.71),vec3(.31,.17,.52),skirt);
	tint = mix(tint,vec3(.87,.32,.72),state.x*.68);
	tint = mix(tint,vec3(.42,.83,1.),state.y*.67);
	ALBEDO = tint;
	ALPHA = clamp(.135+edge*.63+veins*.203+skirt*.38+wet*.47+lip*.26+charge*.074,0.,.92);
	ROUGHNESS = .245;
	SPECULAR = .61;
	EMISSION = (tint*(.15+edge*.42+veins*.28+energy)+vec3(.062,.24,.36)*charge
		+vec3(.58,.94,1.)*wet+vec3(.23,.43,.61)*lip
		+vec3(.83,.44,.23)*state.z)*(1.-state.w*.87);
}
"""
