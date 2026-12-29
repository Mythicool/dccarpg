extends Node3D
## Chapter 15 Green Slime. Local +Z leads. The acidic membrane, beads,
## blisters and spray share a single opaque surface across the encounter.

static var _mesh: ArrayMesh
static var _shader: Shader
var _material: ShaderMaterial
var _phase: float

func setup(_kind: String) -> void:
	if _material: return
	if not _mesh:
		_mesh = _build()
		_shader = Shader.new()
		_shader.code = GEL
	_material = ShaderMaterial.new()
	_material.shader = _shader
	var gel := MeshInstance3D.new()
	gel.name = "GreenSlime"
	gel.mesh = _mesh
	gel.material_override = _material
	gel.extra_cull_margin = .9
	add_child(gel)
	_phase = float(get_instance_id() % 997) * .618034
	pose(0.,0.,0.,0.,0.,0.)

func pose(t: float, pace: float, swing: float, hurt: float, _dodge: float, dead: float) -> void:
	# Compress before the strike, then whip the upper surface over the victim.
	# 0..0.49 is the telegraph, 0.50 the impact and 0.50..1.0 recoil.
	var wind := smoothstep(0.,.34,swing) * (1.-smoothstep(.34,.5,swing))
	var strike := smoothstep(.35,.52,swing) * (1.-smoothstep(.53,.96,swing))
	var life := 1. - clampf(dead,0.,1.)
	var beat := 12.7*t + _phase
	var hop := maxf(0.,sin(beat)) * pace * life
	var stretch := (.035*sin(4.7*t+_phase) + .16*sin(beat-.83)*pace - .31*wind + .27*strike) * life
	_material.set_shader_parameter("motion",Vector4(fmod(t+_phase,4096.),hop,stretch,(strike-.38*wind)*life))
	_material.set_shader_parameter("state",Vector4(maxf(strike,wind),clampf(hurt,0.,1.),life,dead))

const GEL := """
shader_type spatial;
uniform vec4 motion;
uniform vec4 state;
varying vec3 local;
varying float bubble;

void vertex() {
	float t = motion.x;
	float life = state.z;
	vec3 v = VERTEX;
	bubble = step(.5, UV.x);
	if (UV.x > 1.5) {
		// Spray erupts from inside the silhouette and falls onto its fringe.
		float cycle = fract(t * .83 + UV.y);
		float flight = 4. * cycle * (1. - cycle);
		v *= smoothstep(.0, .3, flight);
		v.xz += UV2 * (.13 + .54 * cycle);
		v.y += (.14 + .64 * (1. - cycle) + .48 * flight) * life;
	}
	local = v;
	float skin = smoothstep(.0,.82,v.y);
	float warp = .04 * sin(v.x*5.4+v.y*7.+t*4.) + .03 * cos(v.z*7.5-v.y*6.-t*4.7);
	float height = 1. + motion.z - .27 * state.y;
	float breadth = inversesqrt(height);
	v.xz *= (breadth + warp) * (1. + .59 * smoothstep(.05,.7,state.w));
	v.y *= height * (.046 + .954 * life * life) * (1. + warp * .44);
	v.x += sin(t*3.75+skin*2.) * .037 * skin;
	v.z += (.50 * motion.w + .03 * cos(t*3.15)) * skin;
	v.y += .126 * motion.y + .03 * (1. - life);
	float shear = 3. * motion.w * max(local.y,0.) * max(.82-local.y,0.) / (.82*.82*.82);
	NORMAL = normalize(vec3(NORMAL.x / breadth, (NORMAL.y - shear*NORMAL.z / breadth) / height, NORMAL.z / breadth));
	VERTEX = v;
}

void fragment() {
	// Approximate light through cloudy acid without a transparent pass.
	float t = motion.x;
	float flow = sin(local.x*11. + local.z*8.4 + t*1.36);
	float vein = sin(local.y*19. + flow*2.4 - local.z*3. - t*2.);
	vec3 n = normalize(NORMAL + vec3(flow*.055, vein*.042, flow*vein*.034));
	float rim = pow(1. - clamp(dot(n,VIEW),0.,1.),2.);
	float light = max(0., dot(n,normalize(vec3(-.39,.53,.75))));
	float gloss = smoothstep(.946,.987,light) * .42 + smoothstep(.989,.997,light) * .54;
	float fizz = pow(.5 + .5*vein,5.) * (.5 + .5 * flow);
	vec3 pigment = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) pigment = pow(pigment,vec3(2.2));
	vec3 core = pigment * (.82 + .20*flow + .17*vein);
	vec3 caustic = vec3(.56,.88,.04) * (.15*fizz + .3*bubble);
	vec3 edge = mix(vec3(.25,.87,.44),vec3(.95,1.,.48),bubble) * rim;
	float wet = mix(.46,1.,smoothstep(.02,.31,local.y));
	vec3 hot = state.x * vec3(.53,.32,.005) + state.y * vec3(1.,.93,.64);
	ALBEDO = core * (.21 + .72 * state.z);
	ROUGHNESS = .24;
	SPECULAR = .51;
	EMISSION = (core*.39 + caustic + edge*.88 + vec3(.83,1.,.73)*gloss + hot) * wet * state.z;
}
"""

const SEGMENTS := 40

func _build() -> ArrayMesh:
	# Cross sections, top down. A thick, gently scalloped edge tapers into
	# long toes of slime. A second layer of blisters breaks up the silhouette.
	var profile := [
		[.095,.816,.02,"88dd41"],
		[.201,.783,.05,"64bb2a"],[.288,.731,.06,"40be37"],
		[.356,.645,.05,"249a27"],[.394,.557,.05,"289120"],
		[.417,.425,.04,"12642f"],[.434,.341,.04,"237320"],
		[.445,.269,.06,"579f15"],[.459,.205,.09,"3d9f14"],
		[.496,.159,.13,"27992e"],[.536,.109,.16,"34a93a"],
		[.546,.068,.19,"b1e835"],[.522,.039,.18,"62cc14"],
		[.481,.019,.18,"144827"]
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2.ZERO)
	for j in profile.size():
		var row: Array = profile[j]
		for i in SEGMENTS:
			var a := TAU*i/SEGMENTS
			var folded := sin(5.*a+.23*(j+1))*.69 + sin(8.*a-.3)*.35 + cos(3.*a)*.41
			var r: float = row[0] * (1. + folded*row[2])
			var y: float = row[1]
			var color := Color(row[3]) * (1. + .18*folded)
			st.set_color(color)
			st.add_vertex(Vector3(sin(a)*r-.067*y,y,cos(a)*r+.075*y))
		if j>0: _join(st, (j-1)*SEGMENTS, SEGMENTS)
	st.set_color(Color("83e548"))
	var top := profile.size() * SEGMENTS
	_pole(st, 0, top, SEGMENTS, Vector3(-.055,.824,.062), true)
	st.set_color(Color("0a2117"))
	_pole(st, top-SEGMENTS, top+1, SEGMENTS, Vector3.UP*.014, false)
	var start := top + 2
	# Position the edges of adjoining blisters just below the skin.
	for i in 22:
		var a := i * 2.39996
		var row: Array = profile[(i*7) % 11]
		var r := .025 + .058 * pow(.5+.5*sin(3.29*i),2.)
		var y: float = row[1]
		var center := Vector3(sin(a)*row[0]-.067*y,y,cos(a)*row[0]+.075*y)
		st.set_uv(Vector2(1,0))
		start = _bead(st,start,center,r)
	for i in 5:
		st.set_uv(Vector2(2,i*.2))
		st.set_uv2(Vector2.from_angle(i * 2.39996))
		start = _bead(st,start,Vector3.ZERO,.018+i*.006)
	st.generate_normals()
	return st.commit()

func _bead(st: SurfaceTool, first: int, center: Vector3, radius: float) -> int:
	const SIDES := 10
	const ROWS := 5
	for j in ROWS:
		var tilt := PI * (j+1) / (ROWS+1)
		st.set_color(Color("12622f").lerp(Color("83df28"),.5+.5*cos(tilt)))
		for i in SIDES:
			var a := TAU * i / SIDES
			st.add_vertex(center+Vector3(sin(a)*sin(tilt),cos(tilt),cos(a)*sin(tilt))*radius)
		if j>0: _join(st,first + (j-1)*SIDES,SIDES)
	var top := first + SIDES*ROWS
	st.set_color(Color("83df28"))
	_pole(st, first, top, SIDES, center+Vector3.UP*radius, true)
	st.set_color(Color("12622f"))
	_pole(st, top-SIDES, top+1, SIDES, center+Vector3.DOWN*radius, false)
	return top + 2

func _pole(st: SurfaceTool, first: int, index: int, n: int, center: Vector3, top: bool) -> void:
	st.add_vertex(center)
	for i in n:
		var a := first + i
		var b := first + (i+1)%n
		st.add_index(index)
		st.add_index(b if top else a)
		st.add_index(a if top else b)

func _join(st: SurfaceTool, first: int, n: int) -> void:
	for j in n:
		var a := first + j
		var b := first + (j + 1) % n
		st.add_index(a)
		st.add_index(b)
		st.add_index(a + n)
		st.add_index(b)
		st.add_index(b + n)
		st.add_index(a + n)
