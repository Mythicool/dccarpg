extends Node3D
## Floor level is y = 0. The caller owns the hole in the tiles, all collision,
## and the clock. The approach along +X stays clear of the elevated stonework.
const DROP_TIME := 1.7
const HATCH_TIME := 3.4
const HATCHLINGS := 7
const JADE := Color("55ffdd")
var _time := 0.
var _drop := DROP_TIME
var _glow: OmniLight3D
var _seal: MeshInstance3D
var _whorl: ShaderMaterial
var _clutch: Array[ArrayMesh] = []
var _brood_skin: ShaderMaterial
var _hatching: Array[Node3D] = []

class Shaft extends "res://scripts/world.gd":
	const ASH := Color("686680")
	const BLUE := Color("26405a")
	const PIT := Color("111126")
	const LAPIS := Color("555295")
	const TURNS := 32

	func build() -> void:
		material.shader = STONE
		rng.seed = 403
		_liner()
		_steps()
		_rim()
		_arches()
		_batch("The descent")

	func _liner() -> void:
		# Closed backing below the mortar joints, including the bottom.
		_drum(Vector3.DOWN*6.4,3.09,3.09,.17,64,PIT)
		for row in 11:
			var y := -.57*row
			var shade := PIT.lerp(BLUE,clampf(1.-row*.11,0.,1.))
			for i in 32:
				var a := (i+.5*(row%2))*TAU/32
				var b := a+TAU/32
				_quad(_spoke(a,3.086,y),_spoke(a,3.086,y-.58),_spoke(b,3.086,y-.58),_spoke(b,3.086,y),PIT)
				a += .005
				b -= .005
				_quad(_spoke(a,3.022,y-.012),_spoke(a,3.022,y-.56),_spoke(b,3.022,y-.56),_spoke(b,3.022,y-.012),_jitter(shade,.15))
			if row in [1,3,6,10]:
				_ring(2.91,3.08,y,64,0.,IRON,.48)
				_ring(2.926,2.97,y+.01,64,.035,LAPIS,.18,.8/(row+1.))

	func _steps() -> void:
		# A full turn descends 5.6 units. The inner edge and the riser are
		# separate faces so that the treads remain legible in overhead view.
		for i in TURNS:
			var a := PI+(i-.55)*TAU/TURNS
			var b := a+TAU/TURNS
			var y := -.055-i*.175
			var fade := 1.-smoothstep(2.,22.,i)
			var tone := PIT.lerp(_jitter(Color("afa4a1"),.09),fade)
			var p := _spoke(a,1.51,y)
			var q := _spoke(b,1.51,y)
			var u := _spoke(b,3.07,y)
			var v := _spoke(a,3.07,y)
			var down := Vector3.DOWN*.31
			_quad(p,q,u,v,tone,0.,.075*fade)
			_quad(p,p+down,q+down,q,tone.darkened(.52))
			_quad(q,q+down,u+down,u,tone.darkened(.36))
			_quad(v,v+down,p+down,p,tone.darkened(.48))
			# Raise the bronze nosing off the stone, including the worn bevel.
			var lift := Vector3.UP*.014
			_quad(p+lift*.55,p.lerp(q,.076)+lift*.55,v.lerp(u,.076)+lift*.55,v+lift*.55,BLACK)
			var lo := q.lerp(p,.15)+lift
			var hi := u.lerp(v,.15)+lift
			_quad(lo,q+lift,u+lift,hi,PIT.lerp(BRASS,fade),.52,.17*fade)
			_quad(q+lift,q-Vector3.UP*.034,u-Vector3.UP*.034,u+lift,PIT.lerp(OLD_GOLD,fade),.4)
			_quad(p.lerp(v,.054)+lift,q.lerp(u,.054)+lift*1.6,q.lerp(u,.16)+lift*1.6,p.lerp(v,.16)+lift,PIT.lerp(JADE,fade),.25,fade*.83)

	func _rim() -> void:
		# The shaft is inscribed in a 6.2 by 6.2 opening. Each octant
		# reaches the square boundary exactly, even at the four corners.
		for i in 64:
			var a := TAU*i/64
			var b := TAU*(i+1)/64
			var l := 3.10/maxf(absf(cos(a)),absf(sin(a)))
			var r := 3.10/maxf(absf(cos(b)),absf(sin(b)))
			_quad(_spoke(a,3.01),_spoke(b,3.01),_spoke(b,r),_spoke(a,l),_jitter(BLUE))
			_quad(_spoke(a,2.986,.09),_spoke(a,2.986,-.24),_spoke(b,2.986,-.24),_spoke(b,2.986,.09),IRON,.38)
		_ring(2.986,3.77,.056,64,0.,BLACK)
		_ring(2.986,3.065,.092,64,0.,OLD_GOLD,.56,.33)
		_ring(3.08,3.15,.083,64,.048,JADE,.28,.87)
		_ring(3.195,3.68,.076,32,.016,ASH,0.)
		_ring(3.675,3.78,.086,64,0.,BRASS,.66,.12)
		for i in 32:
			var a := TAU*(i+.5)/32
			space = Transform3D(Basis(Vector3.UP,-a),_spoke(a,3.44))
			if i%4 == 1:
				_box(Vector3(0,.085,0),Vector3(.38,.023,.165),IRON,.65)
				_box(Vector3(0,.101,0),Vector3(.287,.018,.072),JADE,.15,.78)
			else:
				_drum(Vector3(0,.077,0),.079,.048,.025,6,OLD_GOLD,.74)
		space = Transform3D.IDENTITY
		for s in [-1.,1.]:
			for x in [-4.,-3.67,-3.34]:
				space = _place(x,.252*s,.92*s)
				_box(Vector3(0,.113,0),Vector3(.676,.03,.105),JADE,.25,.86)
		space = Transform3D.IDENTITY

	func _arches() -> void:
		# Three pointed archivolts on the far rim. The two carved vanes
		# on each pier face into the well. Keep the foreground open.
		const START := 3.91
		const SPAN := .66
		const R := 3.67
		for i in 4:
			var a := START+i*SPAN
			space = Transform3D(Basis(Vector3.UP,-a-PI*.5),_spoke(a,R))
			_drum(Vector3.ZERO,.60,.48,.28,8,ASH)
			_drum(Vector3.UP*.28,.485,.46,.11,8,OLD_GOLD,.67)
			_drum(Vector3.UP*.39,.427,.35,1.71,8,BLUE)
			_drum(Vector3.UP*1.96,.37,.54,.34,8,ASH)
			_drum(Vector3.UP*2.28,.535,.535,.095,8,BRASS,.72,.16)
			_drum(Vector3.UP*2.375,.52,.264,.45,8,BLUE)
			_drum(Vector3.UP*2.825,.246,.0,.42,8,OLD_GOLD,.47)
			for k in 8:
				var p := _spoke(k*TAU/8.,.393,.365)
				_bar(p,p+Vector3.UP*1.62,.071,OLD_GOLD,.53)
			_box(Vector3(0,1.2,.396),Vector3(.19,1.36,.08),TEAL,.44)
			_box(Vector3(0,1.2,.45),Vector3(.085,1.12,.05),JADE,.25,1.06)
			for s in [-1.,1.]:
				_bar(Vector3(s*.28,.44,.33),Vector3(s*.16,1.8,.31),.11,ASH)
			space = Transform3D.IDENTITY
			if i==3: break
			var mid := a+SPAN*.5
			space = Transform3D(Basis(Vector3.UP,-mid-PI*.5),_spoke(mid,R*cos(SPAN*.5)))
			var rise := 1.64 if i==1 else 1.08
			for side in [-1.,1.]:
				var prev := Vector3(side*R*sin(SPAN*.5),2.12,0.)
				for j in 7:
					var t := (j+1.)/7.
					var point := Vector3(side*R*sin(SPAN*.5)*(1.-t*t),2.12+rise*(1.34*t-.34*t*t),0.)
					_bar(prev.lerp(point,.02),point.lerp(prev,.02),.357,_jitter(ASH))
					_bar(prev+Vector3.BACK*.174,point+Vector3.BACK*.174,.093,BRASS,.6)
					prev = point
			var tip := Vector3.UP*(2.12+rise)
			_drum(tip-Vector3.UP*.327,.07,.31,.35,4,OLD_GOLD,.64)
			_drum(tip+Vector3.UP*.023,.31,.05,.24,4,BRASS,.64)
			# Negative space between the three hanging chevrons.
			for k in (3 if i==1 else 1):
				for side in [-1.,1.]:
					var center := tip-Vector3.UP*(.62+.33*k)
					var p := center+Vector3(.435*side,.237,0.)
					_bar(center,p,.132,IRON,.44)
					var save := space
					space *= Transform3D(Basis(Vector3.BACK,side*.50),(center+p)*.5)
					_box(Vector3(0,0,.077),Vector3(.478,.073,.045),JADE,.1,1.56)
					space = save
		space = Transform3D.IDENTITY

# The shaft has a dark core below the first seven steps. Small curved bands
# slip toward its center, quickening when something crosses the threshold.
const WHORL := """
shader_type spatial;
render_mode unshaded;
uniform float clock;
uniform float draw;
void fragment() {
	vec2 p = UV*2.-1.;
	float r = length(p);
	if (r>1.) discard;
	float arm = atan(p.y,p.x)*3. + 7.*r + .66*clock + draw*5.;
	float streak = pow(max(0.,sin(arm)),7.)*pow(max(0.,sin(arm*4.+r*32.)),4.);
	float halo = smoothstep(.08,.8,r)*(1.-smoothstep(.67,1.,r));
	ALBEDO = vec3(.012,.009,.036) + halo * (vec3(.084,.067,.2) +
		vec3(.0,.47,.62)*streak*(.3+draw));
}
"""

# A band of light closes over the shaft and drops. Geometry is additive and
# depth tested, leaving actors on the rim and their silhouettes visible.
const SEAL := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float age;
varying vec3 rest;
varying float side;
void vertex() {
	rest = VERTEX;
	side = 1. - abs(NORMAL.y);
	float h = rest.y+.5;
	float pinch = smoothstep(.18,.84,age);
	VERTEX.xz *= (1.-pinch*.95) * (1. - h*.34);
	VERTEX.y = .154 + h*3.6*smoothstep(0.,.25,age) - 3.83*smoothstep(.46,1.,age);
}
float line(float v, float w) {return 1.-smoothstep(w*.35,w,abs(v));}
void fragment() {
	float h = rest.y+.5;
	float r = length(rest.xz);
	float a = atan(rest.z,rest.x)+age*3.16;
	float wave = .5+.5*cos(a*16.+h*6.);
	float spokes = pow(wave,26.);
	float band = line(r-.95,.025) + .5*line(r-.85,.012);
	band += line(r+.04*wave - fract(.99-1.6*age),.07)*.85;
	float burst = .12+.82*exp(-155.*(age-.22)*(age-.22));
	float web = .12+.65*spokes+.45*line(h-.19*wave-.08,.027);
	float body = mix(band+burst*(.15+.29*spokes),web*(1.-smoothstep(.0,.91,h)),side);
	ALBEDO = mix(vec3(.14,.89,1.),vec3(1.,.84,.32),burst);
	ALPHA = clamp(body,0.,.92)*smoothstep(0.,.09,age)*(1.-smoothstep(.69,.99,age));
}
"""

func setup() -> void:
	if _glow: return
	var stone := Shaft.new()
	stone.name = "Archivolts"
	add_child(stone)
	stone.set_process(false)
	stone.build()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(3.06,3.06)
	_whorl = _material(WHORL)
	var core := _instance(self,"Below",floor_mesh,_whorl)
	core.position.y = -1.34
	var column := CylinderMesh.new()
	column.height = 1.
	column.top_radius = 2.965
	column.bottom_radius = 2.965
	column.cap_top = false
	column.radial_segments = 64
	_seal = _instance(self,"Descent rule",column,_material(SEAL))
	_seal.extra_cull_margin = 4.
	_seal.visible = false
	_glow = OmniLight3D.new()
	_glow.position = Vector3(.27,.83,-.21)
	_glow.light_color = JADE
	_glow.omni_range = 5.4
	_glow.light_specular = .45
	add_child(_glow)
	tick(0.)

func _material(source: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = source
	return mat

func _instance(parent: Node3D, label: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func consume() -> void:
	_drop = 0.
	tick(0.)

class Brood extends "res://scripts/mob_mesh.gd":
	const Coat := preload("res://scripts/scavengers.gd")
	const LEMON := Color("ffdc63")
	const WING := Color("b3d8cb")
	const RESIN := Color("b55926")

	func nest(sleeping: bool) -> ArrayMesh:
		_begin_mesh()
		var rng := RandomNumberGenerator.new()
		rng.seed = 399
		if not sleeping:
			_part(0,.41)
			_sweep([Y*.018,Y*.094,Y*.223,Y*.41],[1.41,1.45,1.18,.57],
				[Coat.DARK,Coat.SHADOW,Coat.MAHOGANY,Coat.RUST],16)
		# A high central pupa, five close to it, ten leaning out at the edge.
		# Repeat the same offsets for the empty cradles and the soft bodies.
		for i in 16:
			var tier := 0 if i==0 else (1 if i<6 else 2)
			var a := i*TAU/(10. if tier==2 else 5.) + tier*.39
			var out := Vector3(sin(a),0.,cos(a))
			var side := out.cross(Y)
			var base := out*(tier*.486)+Y*(.39-.145*tier)
			var axis := Y+out*rng.randf_range(.04,.126)*tier+side*rng.randf_range(-.17,.17)
			axis *= rng.randf_range(.89,1.09)*(1.12-.143*tier)
			var size := rng.randf_range(.92,1.08)
			var paint := Coat.SAND.lerp(Coat.CREAM,rng.randf_range(.17,.72))
			if sleeping:
				_part(1,.46)
				var joints := []
				var radii := []
				var tints := []
				for j in 6:
					var p := base+axis*(.126+j*.108)
					var r := size*(.143+.121*sin((j+.63)*PI/6.))
					joints.append_array([p-axis*.035,p])
					radii.append_array([r*.877,r])
					tints.append_array([Coat.TAWNY,paint])
				_sweep(joints,radii,tints,8)
				var head := base+axis*.752
				_oval(head,Vector3(.199,.169,.199),Coat.MAHOGANY)
				for s in [-1.,1.]:
					_part(1,.69)
					# Folded wing buds and paired mandibles under the hood.
					var elbow: Vector3 = head+side*.135*s
					_sweep([elbow,elbow-axis*.148+side*.084*s,elbow-axis*.415+side*.11*s],
						[.037,Vector2(.126,.077),.024],[Coat.CREAM,Coat.SAND,RESIN],6)
					_sweep([head+out*.126+side*.089*s,head+out*.211+side*.083*s,head+out*.237-axis*.11+side*.04*s],
						[.047,.039,.001],[Coat.RUST,Coat.CREAM,Coat.FANG],5)
					_part(1,.48,.66)
					_oval(head+side*.116*s+out*.116+Y*.071,Vector3(.048,.064,.042),LEMON,5,4)
			else:
				_part(0,.48)
				_sweep([base-Y*.06,base+axis*.13,base+axis*.315,base+axis*.344],
					[.14,.24,.28,.231],[Coat.SHADOW,RESIN,Coat.TAWNY,Coat.SHADOW],8)
				for j in 5:
					var dir := out*cos(j*TAU/5.)+side*sin(j*TAU/5.)
					var reach := .46+.165*sin(j*4.7+i*.69)
					_sweep([base+axis*.15+dir*.168,base+axis*.33+dir*.245,base+axis*reach+dir*.295],
						[.083,Vector2(.071,.089),.006],[Coat.RUST,RESIN,Coat.SAND],5)
		return _end_mesh()

	func emergent() -> ArrayMesh:
		_begin_mesh()
		_part(2,.52)
		# Larval body still curled under its thorax. The stripes have only
		# begun to darken, and only one wing in each pair has unfolded.
		_sweep([Vector3(0,-.22,-.335),Vector3(0,-.144,-.388),Vector3(0,-.081,-.33),
			Vector3(0,-.065,-.27),Vector3(0,-.053,-.193),Vector3(0,-.052,-.156),-Z*.065],
			[.004,.053,.112,.127,.107,.091,.048],
			[Coat.FANG,Coat.TAWNY,Coat.DARK,LEMON,Coat.SHADOW,Coat.SAND,Coat.DARK],8)
		_oval(Vector3.ZERO,Vector3(.142,.14,.177),Coat.DARK)
		_oval(Z*.194,Vector3(.137,.119,.11),Coat.SAND)
		for s in [-1.,1.]:
			_part(2,.7,.46)
			_oval(Vector3(s*.09,.042,.252),Vector3(.061,.055,.052),LEMON,6,4)
			_part(2,.31)
			_sweep([Vector3(.066*s,.068,.218),Vector3(.086*s,.155,.283),Vector3(.168*s,.177,.32)],
				[.016,.014,.005],Coat.SHADOW,4)
			for i in 3:
				var foot := Vector3(.081*s,-.052,.093-i*.086)
				_sweep([foot,foot+Vector3(.107*s,-.038,-.024),foot+Vector3(.133*s,-.145,-.101)],
					[.026,.017,.005],[Coat.SAND,Coat.RUST,Coat.DARK],4)
			_part(3,.23,.24)
			for i in 2:
				var root := Vector3(.074*s,.091,.034-i*.07)
				var tip := Vector3((.403-i*.205)*s,.051,-.096-i*.158)
				_sweep([root,root+tip*.42,root+tip*.82,root+tip],
					[.014,Vector2(.068,.029),Vector2(.082,.018),.006],
					[Coat.SAND,WING,Coat.FANG,WING],6,[],Z)
		return _end_mesh()

	func husk() -> ArrayMesh:
		_begin_mesh()
		_part(0,.44)
		_sweep([-Y*.16,X*.055,Y*.153],[.023,Vector2(.107,.042),.004],[RESIN,Coat.SAND,Coat.FANG],5)
		return _end_mesh()

const SKIN := """
shader_type spatial;
uniform float clock;
void vertex() {
	if (UV.x > 2.5) {
		float a = sign(VERTEX.x)*sin(49.*clock+float(INSTANCE_ID)*2.37)*.87;
		mat2 flap = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 hinge = vec2(sign(VERTEX.x)*.074,.091);
		VERTEX.xy = hinge+flap*(VERTEX.xy-hinge);
		NORMAL.xy = flap*NORMAL.xy;
	} else if (UV.x > .5 && UV.x < 1.5) {
		float phase = clock*4.12 + VERTEX.x*3.93 + VERTEX.z*2.35;
		VERTEX.y += sin(phase)*.036*VERTEX.y;
		VERTEX.z += cos(phase)*.024*VERTEX.y;
	}
}
void fragment() {
	vec3 shell = pow(COLOR.rgb,vec3(OUTPUT_IS_SRGB ? 1.38 : 2.2));
	ALBEDO = shell;
	ROUGHNESS = .67-UV2.x*.51;
	EMISSION = shell*(UV2.y+.091) + vec3(.146,.074,.027)*pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
}
"""

class Mound extends Node3D:
	var sleeping: MeshInstance3D
	var bugs: MultiMeshInstance3D
	var husks: MultiMeshInstance3D
	var age := -1.

func _batch(parent: Mound, label: String, mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = label
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = mesh
	mi.multimesh.instance_count = count
	mi.material_override = _brood_skin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = .45
	mi.visible = false
	parent.add_child(mi)
	return mi

## Returns a fresh, unparented cluster. The caller can place it anywhere.
func mound() -> Node3D:
	if _clutch.is_empty():
		var maker := Brood.new()
		_clutch.assign([maker.nest(false),maker.nest(true),maker.emergent(),maker.husk()])
		maker.free()
		_brood_skin = _material(SKIN)
	var nest := Mound.new()
	nest.name = "Pupa mound"
	_instance(nest,"Split cells",_clutch[0],_brood_skin)
	nest.sleeping = _instance(nest,"Brood",_clutch[1],_brood_skin)
	nest.sleeping.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	nest.sleeping.extra_cull_margin = .1
	nest.bugs = _batch(nest,"Emergents",_clutch[2],HATCHLINGS)
	nest.husks = _batch(nest,"Molts",_clutch[3],18)
	return nest

func rupture(cluster: Node3D) -> void:
	var nest := cluster as Mound
	if not nest or nest.age >= 0.: return
	nest.age = 0.
	nest.sleeping.visible = false
	nest.bugs.visible = true
	nest.husks.visible = true
	_hatching.append(nest)
	_hatch(nest)

func _hatch(nest: Mound) -> void:
	var t := nest.age
	if t >= HATCH_TIME:
		nest.bugs.visible = false
		nest.husks.visible = false
		return
	for i in HATCHLINGS:
		var u := maxf(0.,t-i*.037)
		var a := i*2.4 + u*(1.73+.45*cos(i))+.3*sin(5.*u+i)
		var distance := .38+.39*(i%2)+1.49*smoothstep(.0,.76,u)
		var scale_by := .08+.99*smoothstep(0.,.16,u)
		scale_by *= 1.-smoothstep(HATCH_TIME-.93,HATCH_TIME-.01,u+.046*i)
		var height := .56 + (1.18+.42*cos(i*1.2))*smoothstep(0.,.35,u)+.27*sin(u*9.+i)
		var flight := Vector3(sin(a)*distance,height,cos(a)*distance)
		var yaw := a + PI*.5*smoothstep(.1,.7,u)
		var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,.39*sin(u*5.+i))
		nest.bugs.multimesh.set_instance_transform(i,Transform3D(axes.scaled(Vector3.ONE*maxf(.001,scale_by)),flight))
	nest.husks.visible = t<.89
	if not nest.husks.visible: return
	for i in nest.husks.multimesh.instance_count:
		var a := i*2.4
		var r := .36+(i%3)*.238+t*(1.46+.34*cos(i))
		var y := .62+t*(3.8+1.1*sin(a)-7.4*t)
		var spin := Basis(Vector3.UP,a)*Basis(Vector3.RIGHT,19.*t+i)
		var position3 := Vector3(sin(a)*r,y,cos(a)*r)
		nest.husks.multimesh.set_instance_transform(i,Transform3D(spin,position3))

func tick(delta: float) -> void:
	_time += delta
	if _brood_skin: _brood_skin.set_shader_parameter("clock",_time)
	for i in range(_hatching.size()-1,-1,-1):
		if not is_instance_valid(_hatching[i]):
			_hatching.remove_at(i)
			continue
		var nest := _hatching[i] as Mound
		nest.age += delta
		_hatch(nest)
		if nest.age >= HATCH_TIME: _hatching.remove_at(i)
	if not _glow: return
	_drop = minf(DROP_TIME,_drop+delta)
	_seal.visible = _drop < DROP_TIME
	var age := _drop/DROP_TIME
	if _seal.visible: _seal.material_override.set_shader_parameter("age",age)
	var pulse := smoothstep(.0,.21,age)*(1.-smoothstep(.23,.81,age))
	_whorl.set_shader_parameter("clock",_time)
	_whorl.set_shader_parameter("draw",pulse)
	_glow.light_energy = .86+.156*sin(_time*2.85)+4.13*pulse
