extends "res://scripts/world.gd"
## Bumper plates and a two-piece steel frame. Set the root at the throw origin.
## Calling damage_state repeatedly at the same fraction does not shake the rack.

const SCARLET := Color("d92b31")
const MIDNIGHT := Color("152437")
const COBALT := Color("176693")
const CHROME := Color("d2dade")
const ANNEALED := Color("642d25")
const COAL := Color("161519")
const HOT := Color("ff7624")
const LEMON := Color("ffdd75")
const PEG := Vector3(.49,1.271,-.134)
const TIME_TO_SETTLE := .43
var _posts: Array[MeshInstance3D] = []
var _plates: Array[MeshInstance3D] = []
var _nuts: Array[MeshInstance3D] = []
var _vapour: MeshInstance3D
var _lamp: OmniLight3D
var _requested := 0.
var _from := 0.
var _current := 0.
var _age := TIME_TO_SETTLE

func build() -> void:
	if _lamp: return
	rng.seed = 24083
	material.shader = Shader.new()
	material.shader.code = ENAMEL_FINISH
	_anchors()
	for side in [-1.,1.]:
		_bank(side)
	_scorch()
	_lamp = _point(Vector3(0,1.22,.54),HOT,2.1,2.5)
	_air()
	_layout(_requested,0.)
	set_process(false)

func damage_state(fraction: float) -> void:
	var level := clampf(fraction,0.,1.)
	if is_equal_approx(level,_requested): return
	_from = _current
	_requested = level
	if not _lamp:
		_current = level
		return
	if level<_current or level==0. or not is_inside_tree() or not is_visible_in_tree():
		_age = TIME_TO_SETTLE
		_layout(level,0.)
		set_process(false)
		return
	_age = 0.
	_layout(_current,1.)
	set_process(true)

func _process(delta: float) -> void:
	_age = minf(TIME_TO_SETTLE,_age+delta)
	var t := _age/TIME_TO_SETTLE
	_layout(lerpf(_from,_requested,1.-pow(1.-t,1.68)),1.-t)
	if t>=1.: set_process(false)

func _layout(level: float, shock: float) -> void:
	_current = level
	var tremor := sin(_age*47.)*shock*shock
	var buckle := smoothstep(.02,1.,level)
	for i in 2:
		var s := 2.*i-1.
		var bend := .22*level+(1.19 if i==0 else .62)*smoothstep(.38 if i==0 else .52,1.,level)
		var pivot := Vector3(s*.49,.219,-.364)
		var twist := Basis(Vector3.UP,-s*(.24 if i==0 else .12)*buckle)
		var lean := twist*Basis(Vector3.BACK,-s*(.27*buckle+.057*tremor))*Basis(Vector3.RIGHT,-bend+.042*tremor)
		var skid := Vector3(0,0,.37*smoothstep(.43,1.,level))
		var frame := Transform3D(lean,pivot-lean*pivot+skid)
		_posts[i].transform = frame
		# The exposed plates tumble off opposite pegs on successive blows.
		var slide := smoothstep(.035+.24*i,.25+.24*i,level)
		var start := frame*Vector3(s*PEG.x,PEG.y,.201)
		var landing := Vector3(s*(.806+.113*i),.094,.87-.098*i)
		var path := start.lerp(landing,slide)
		path.y = lerpf(start.y,landing.y,slide*slide) + .095*sin(PI*slide)
		path.z += .21*sin(PI*slide)
		var roll := Basis(Vector3.RIGHT,-1.527*slide)*Basis(Vector3.BACK,s*slide*2.56)
		_plates[i].transform = Transform3D(lean.slerp(Basis.IDENTITY,slide)*roll,path)
		var ejection := smoothstep(.49+.24*i,.74+.24*i,level)
		var bolt := frame*Vector3(s*.146,1.661,-.098)
		var end := Vector3(s*1.216,.064,.227-.46*i)
		var p := bolt.lerp(end,ejection)
		p.y += sin(PI*ejection)*.54
		_nuts[i].transform = Transform3D(Basis(Vector3.RIGHT,ejection*6.37)*Basis(Vector3.BACK,s*ejection*4.13),p)
	var pulse := shock*shock
	material.set_shader_parameter("impact",pulse)
	material.set_shader_parameter("burn",level)
	_lamp.position.y = 1.23-.72*buckle
	_lamp.light_energy = .94+3.7*pulse-.57*level
	_vapour.position.y = 1.48-.54*buckle
	_vapour.material_override.set_shader_parameter("impact",shock)
	_vapour.material_override.set_shader_parameter("burn",level)

func _anchors() -> void:
	# Low black lifting mat with overheated enamel at its edges.
	_box(Vector3(0,.029,-.076),Vector3(1.96,.042,1.268),MIDNIGHT,.19)
	for side in [-1.,1.]:
		var x: float = .49*side
		_box(Vector3(.896*side,.052,-.076),Vector3(.044,.008,1.186),SCARLET,.51,.19)
		_box(Vector3(x,.108,-.094),Vector3(.193,.128,1.086),IRON,.76)
		_box(Vector3(x,.171,-.094),Vector3(.134,.011,1.042),STEEL,.65)
		for z in [-.576,.394]:
			_box(Vector3(x,.103,z),Vector3(.224,.114,.148),COAL,.33)
			_drum(Vector3(x,.161,z),.062,.062,.024,12,CHROME,.78)
			_drum(Vector3(x,.185,z),.045,.039,.041,6,IRON,.72)
	_box(Vector3(0,.139,-.18),Vector3(1.268,.127,.18),ANNEALED,.71)
	for i in 7:
		space = _place((i-3)*.123,-.18,-.46,.204)
		_box(Vector3.ZERO,Vector3(.05,.006,.143),LEMON if i%3 else SCARLET,.54,.32)
	_batch("WeldedFeet")

func _bank(side: float) -> void:
	var x := side*PEG.x
	var y := PEG.y
	_box(Vector3(x,.954,-.206),Vector3(.148,1.609,.161),MIDNIGHT,.67)
	_box(Vector3(x,.954,-.115),Vector3(.058,1.607,.025),SCARLET,.56,.11)
	_bar(Vector3(x,.182,-.505),Vector3(x,1.278,-.214),.096,STEEL,.61)
	_bar(Vector3(x,.183,.213),Vector3(x,.49,-.19),.086,ANNEALED,.72)
	_box(Vector3(x,1.745,-.2),Vector3(.201,.073,.198),IRON,.74)
	_box(Vector3(x,1.784,-.2),Vector3(.169,.014,.152),OLD_GOLD,.59,.16)
	for j in 10:
		_box(Vector3(x,.314+.141*j,-.094),Vector3(.039,.068,.018),COAL,.22)
	for h in [.944,1.667]:
		_box(Vector3(side*.279,h,-.215),Vector3(.552,.128,.183),IRON,.76)
		_box(Vector3(side*.282,h,-.118),Vector3(.547,.061,.018),ANNEALED,.71)
		_box(Vector3(side*.015,h,-.116),Vector3(.025,.107,.027),HOT,.48,1.18)
		_box(Vector3(side*.015,h+.064,-.197),Vector3(.027,.007,.16),HOT,.48,1.18)
		for j in 3:
			space = Transform3D(Basis(Vector3.BACK,-.43*side),Vector3(side*(.052+.046*j),h+.011*j,-.102))
			_box(Vector3.ZERO,Vector3(.018,.071,.007),LEMON,.41,.59)
		space = Transform3D.IDENTITY
	for high in [false,true]:
		var center := Vector3(x,y if high else .548,-.134)
		space = Transform3D(Basis(Vector3.RIGHT,PI*.5),center)
		_drum(Vector3.ZERO,.112,.083,.133,12,IRON,.73)
		_drum(Vector3.UP*.078,.061,.059,.424,12,CHROME,.74,.05)
		_drum(Vector3.UP*.493,.072,.063,.019,12,IRON,.67)
		_drum(Vector3.UP*.514,.043,.033,.013,6,LEMON,.67,.49)
		space = Transform3D(Basis.IDENTITY,center+Vector3.BACK*.158)
		_plate(.319 if high else .36,COAL,false)
		if not high:
			space.origin.z = .203
			_plate(.353,SCARLET,true)
	_batch("CrushedSpar" if side<0. else "BentSpar")
	_posts.append(get_child(-1))
	_plate(.311,COBALT if side<0 else SCARLET,true)
	_batch("FreePlate")
	_plates.append(get_child(-1))
	space = Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
	_drum(Vector3.UP*-.064,.028,.033,.102,9,IRON,.75)
	for i in 3:
		_drum(Vector3.UP*(-.06+i*.019),.035,.035,.01,9,CHROME,.83)
	_drum(Vector3.UP*.012,.061,.064,.012,12,CHROME,.85)
	_drum(Vector3.UP*.024,.052,.049,.033,6,OLD_GOLD,.7,.12)
	_batch("ShearedBolt")
	_nuts.append(get_child(-1))

# Turn a closed profile around the axle, including the actual central hole.
func _plate(radius: float, paint: Color, inset: bool) -> void:
	var base := space
	space *= Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
	var shape := [Vector2(.069,-.072),Vector2(radius-.017,-.072),Vector2(radius,-.054),
		Vector2(radius,.042),Vector2(radius-.016,.068),Vector2(radius*.84,.068),
		Vector2(radius*.801,.046),Vector2(.109,.046),Vector2(.101,.078),Vector2(.069,.078)]
	for j in shape.size():
		var a: Vector2 = shape[j]
		var b: Vector2 = shape[(j+1)%shape.size()]
		var color: Color = [IRON,paint,paint,COAL,paint,COAL,paint,IRON,CHROME,COAL][j]
		for i in 20:
			var p := TAU*i/20
			var q := TAU*(i+1)/20
			_quad(_spoke(p,b.x,b.y),_spoke(q,b.x,b.y),_spoke(q,a.x,a.y),_spoke(p,a.x,a.y),
				color,.62 if j>=7 else .27,.105 if j==4 else 0.)
	if inset:
		_ring(radius*.86,radius*.925,.071,20,.037,LEMON,.67,.4)
		_ring(.109,.123,.056,16,.025,HOT,.41,.79)
		var body := space
		for i in 6:
			space = body*_place(0,0,TAU*i/6)
			_box(Vector3(radius*.604,.049,0),Vector3(.042,.008,.066),COAL,.37)
			_box(Vector3(radius*.605,.054,0),Vector3(.026,.006,.047),IRON,.51)
	space = base

func _scorch() -> void:
	for i in 26:
		var a := rng.randf_range(0,TAU)
		var v := _spoke(a,rng.randf_range(.76,1.29))
		space = _place(v.x,v.z,a*.93,.026)
		_box(Vector3.ZERO,Vector3(rng.randf_range(.036,.147),.042,.048),
			[IRON,ANNEALED,COAL,STEEL][i%4],.52)
		if i%4==0: _box(Vector3(.011,.024,0),Vector3(.027,.009,.017),HOT,.38,1.41)
	_batch("Clinker")
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(3.14,2.26)
	mark.mesh = plane
	mark.position.y = .018
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = CHAR
	mark.material_override = mat
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mark)

func _air() -> void:
	_vapour = MeshInstance3D.new()
	var panel := QuadMesh.new()
	panel.size = Vector2(2.22,2.47)
	_vapour.mesh = panel
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = VAPOUR
	_vapour.material_override = mat
	_vapour.position.z = .513
	_vapour.position.x = .155
	_vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_vapour)

const ENAMEL_FINISH := """
shader_type spatial;
uniform float impact;
uniform float burn;
varying vec3 local;
void vertex() {
	local = VERTEX;
	// Bend the free ends of the split crossbars around the welded supports.
	float edge = 1. - smoothstep(.01,.4,abs(local.x));
	float flex = edge * burn * step(.824,local.y) * step(local.z,-.09);
	VERTEX.z -= .21 * flex * sign(local.x);
	VERTEX.y -= .12 * flex;
}
float pit(vec3 p) {
	vec3 q = fract(p * .1031);
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	vec3 p = local*vec3(13.,46.,21.);
	float gouge = .34*sin(6.2*p.y+5.*sin(p.x+p.z));
	float scratch = .48*pit(floor(p)) + .21*pit(floor(p*7.7)) + gouge;
	float soot = smoothstep(.27,.95,scratch+.21*burn);
	float heated = UV.y * (.92+.12*sin(TIME*7.3+local.x*36.));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = paint*(1.-.45*soot);
	METALLIC = UV.x;
	ROUGHNESS = .68-UV.x*.45+soot*.22;
	EMISSION = paint*(.082+heated*(1.-.31*burn)) + rim*vec3(.27,.325,.39)
		+ vec3(1.,.38,.045)*impact*(.65+.38*soot);
}
"""
const CHAR := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;
void fragment() {
	vec2 p = (UV-.5)*2.;
	float grain = .09*sin(31.*p.x+9.*p.y)*sin(29.*p.y+6.*p.x);
	ALBEDO = vec3(.082,.019,.009);
	ALPHA = .93*(1.-smoothstep(.52,.97,length(p)+grain));
}
"""
const VAPOUR := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float impact;
uniform float burn;
void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.),vec4(0.,1.,0.,0.),vec4(0.,0.,1.,0.),MODELVIEW_MATRIX[3]);
}
void fragment() {
	vec2 q = UV * 2. - 1.;
	float t = TIME;
	float mist = 0.;
	float cinder = 0.;
	for (int i=0;i<10;i++) {
		float k = float(i);
		float f = fract(k*.417+t*(.62+.15*sin(k)));
		float side = (i%2==0 ? -.41 : .41);
		float x = side + .12*sin(k*14.+4.*f) + .075*sin(t*4.+k)*f;
		float y = .33-1.19*f;
		vec2 p = q-vec2(x,y);
		float radius = .155+.27*f;
		mist += sin(f*3.14159)*(1.-smoothstep(.015,radius,length(p)));
		vec2 ember = (p+vec2(.091*cos(19.*k),.065))*vec2(1.,.48);
		cinder += (1.-smoothstep(.004,.019,length(ember)))*sin(f*3.14159);
	}
	float ripple = .056*sin(27.*q.y+t*8.)+.084*sin(16.*q.y+t*3.);
	float haze = 1.-smoothstep(.02,.62,length(vec2(abs(q.x)-.38+ripple,q.y+.07)));
	float hot = haze*(.18+.38*impact);
	// A short fan of sparks flies up from the broken crossbar on each hit.
	float fan = 0.;
	if (impact > .01) {
		float age = 1.-impact;
		for (int i=0;i<15;i++) {
			float k = float(i);
			float a = .25+k*.19+.07*cos(k*6.);
			vec2 axis = vec2(cos(a),-sin(a));
			vec2 p = q-vec2(0.,.1+.68*age*age);
			vec2 d = vec2(dot(p,axis)-age*(.82+.73*abs(sin(k*4.1))),dot(p,vec2(-axis.y,axis.x)));
			fan += 1.-smoothstep(.004,.022,length(d*vec2(.21,1.)));
		}
	}
	float spark = min(1.,cinder+fan*impact);
	vec3 color = mix(vec3(.12,.068,.09),vec3(1.,.33,.024),hot*1.7);
	ALBEDO = mix(color,vec3(1.6,.94,.25),spark);
	ALPHA = min(.95,(.23*mist+hot)*(1.-.34*burn)+spark);
}
"""
