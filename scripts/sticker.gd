extends Node3D
## First Floor Rot Sticker. Local +Z leads, +Y points away from the surface.
## Feed swing = elapsed / 3 during attachment. The owner handles the blast.

static var _skin: ArrayMesh
static var _shader: Shader
var _material: ShaderMaterial
var _phase: float

func setup(_kind: String) -> void:
	if _material:
		return
	if not _skin:
		_skin = _build()
		_shader = Shader.new()
		_shader.code = SKIN_SHADER
	var model := MeshInstance3D.new()
	model.name = "RotSticker"
	model.mesh = _skin
	model.extra_cull_margin = .25
	_material = ShaderMaterial.new()
	_material.shader = _shader
	model.material_override = _material
	add_child(model)
	_phase = float(get_instance_id() % 997) * .618034
	pose(0., 0., 0., 0., 0., 0.)

func pose(t: float, speed_ratio: float, swing: float, hurt: float, _dodge: float, dead: float) -> void:
	var life := 1. - clampf(dead, 0., 1.)
	var fuse := clampf(swing, 0., 1.) if swing >= .01 and dead <= 0. else 0.
	var run := clampf(speed_ratio, 0., 1.) * life if fuse == 0. else 0.
	var step := 35. * t + _phase
	var chatter := sin(t * 86. + _phase) * (.55 + .45 * sin(19. * t + _phase)) * life
	var breath := .005 * sin(t * 6. + _phase) * life + .009 * run * absf(sin(step))
	# Six full beats over three seconds. End on a crest even with a coarse timestep.
	var pulse := pow(.5 + .5 * cos(TAU * (3. * fuse + 3. * fuse * fuse)), 2.)
	var heat := (.22 + .33 * fuse + pulse * (.52 + .4 * fuse)) if fuse > 0. else 0.
	_material.set_shader_parameter("motion", Vector4(sin(step) * run, cos(step) * run, chatter, breath))
	_material.set_shader_parameter("state", Vector4(heat, fuse, clampf(hurt, 0., 1.), life))

# One indexed surface for the entire swarm, with per-creature animation uniforms.
# UV = gait group, distance along leg. UV2 = jaw side, moving body weight.
# Vertex alpha controls how much of the internal glow shows through the skin.
const SKIN_SHADER := """
shader_type spatial;
uniform vec4 motion;
uniform vec4 state;
varying float lumen;
varying float body;
void vertex() {
	float heat = state.x;
	float grip = smoothstep(0., .09, state.y);
	float foot = UV.y;
	body = UV2.y;
	lumen = COLOR.a;
	VERTEX.z += UV.x * motion.x * foot * .066;
	VERTEX.y += max(0., UV.x * motion.y) * foot * .060;
	VERTEX.xz *= 1. - foot * (.17 * grip + .41 * (1. - state.w));
	VERTEX.x += UV2.x * (.023 * motion.z - .011 * grip);
	VERTEX.z += abs(UV2.x) * (.013 * motion.z - .044 * state.z);
	VERTEX.y += body * (motion.w + .004 * motion.z - .025 * grip);
	VERTEX.y += max(0., VERTEX.y - .105) * body * (.65 * state.y + .41 * heat);
	VERTEX.xz *= 1. + (.085 * state.y + .055 * heat) * body;
	VERTEX.y *= (.13 + .87 * state.w) * (1. - .22 * state.z);
}
void fragment() {
	float rim = pow(1. - clamp(dot(NORMAL, VIEW), 0., 1.), 2.);
	float wet = smoothstep(.13, .9, body);
	vec3 skin = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) { skin = pow(skin, vec3(2.2)); }
	ALBEDO = skin;
	ROUGHNESS = .52 - .10 * wet;
	SPECULAR = .29;
	vec3 edge = vec3(.24, .43, .54) * rim * (.58 + .26 * wet);
	vec3 glow = vec3(1., .041 + .077 * state.y, .018) * state.x * (.13 + 1.52 * lumen);
	vec3 glint = vec3(.76, .32, .075) * smoothstep(.96, 1., lumen);
	EMISSION = (edge + glow + glint) * state.w + vec3(.95, .49, .34) * state.z;
}
"""

const N := 96
const INK := Color("131222")
const FOLD := Color("44364f")
const LIP := Color("8795aa")
const HORN := Color("e4b694")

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

# Seal the small rings at the poles and hook tips, including in silhouette.
func _cap(st: SurfaceTool, first: int, n: int, reverse: bool) -> void:
	for j in range(1,n-1):
		st.add_index(first)
		st.add_index(first + (j+1 if reverse else j))
		st.add_index(first + (j if reverse else j+1))

func _build() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Rounded pouch, narrow sealed groove, fluted double lip, then the underside.
	# Each row is radius, height, fold depth, colour and translucency.
	var profile := [
		[.012,.252,0.,INK,.68], [.053,.247,.0003,Color("252136"),.59],
		[.106,.232,.001,INK,.28], [.154,.207,.002,Color("211e31"),.16],
		[.189,.168,.004,INK,.27], [.201,.139,.004,Color("100d19"),.55],
		[.209,.133,.002,FOLD,.84], [.219,.144,.005,Color("514459"),.25],
		[.248,.153,.012,FOLD,.21], [.269,.144,.013,LIP,.77],
		[.270,.131,.012,FOLD,.51], [.242,.119,.009,INK,.18],
		[.194,.114,.003,FOLD,.36], [.129,.072,0.,INK,.24], [.018,.054,0.,INK,.17]
	]
	st.set_uv(Vector2.ZERO)
	st.set_uv2(Vector2(0,1))
	for ring in profile.size():
		var row: Array = profile[ring]
		for i in N:
			var a := TAU * i / N
			var ridge := cos(24. * a) * (.82 + .18*sin(5. * a + .2))
			var r: float = row[0] + row[2] * ridge + row[0] * .013 * sin(5. * a)
			var y: float = row[1] + row[2] * (.72 * ridge + .58 * sin(7. * a))
			var color: Color = row[3]
			if ring >= 7 and ring <= 11:
				color *= .78 + .22 * ridge
			color.a = row[4]
			if ring > 0 and ring < 6 and i % 12 == (ring % 3):
				color.a = .91
				color = color.lerp(Color(.31,.22,.32,.91),.4)
			st.set_color(color)
			st.add_vertex(Vector3(sin(a) * r, y, cos(a) * r * .96))
		if ring > 0:
			_join(st, (ring - 1) * N, N)
	var count := profile.size() * N
	_cap(st,0,N,true)
	_cap(st,count-N,N,false)
	for side in [-1., 1.]:
		for j in 4:
			var a: float = [ .60, 1.24, 1.87, 2.53 ][j]
			var out := Vector3(side * sin(a), 0, cos(a))
			var sweep := Vector3(side * cos(a), 0, -sin(a)) * (.043 if j < 2 else -.043)
			var gait: float = side if j % 2 == 0 else -side
			var path := [out*.149 + Vector3.UP*.105 + sweep,
				out*.241 + Vector3.UP*.087 + sweep,
				out*.304 + Vector3.UP*.167 + sweep*.56,
				out*.321 + Vector3.UP*.174 + sweep*.46,
				out*.340 + Vector3.UP*.155 + sweep*.32,
				out*.376 + Vector3.UP*.059, out*.383 + Vector3.UP*.023,
				out*.371 + Vector3.UP*.003]
			count = _strand(st,count,path,[.032,.023,.022,.024,.019,.012,.009,.002],
				[INK,FOLD,INK,LIP,FOLD,INK,LIP,HORN],gait,0.)
		var jaw := [Vector3(.068*side,.114,.179), Vector3(.084*side,.104,.245),
			Vector3(.094*side,.102,.285),Vector3(.080*side,.091,.317),
			Vector3(.052*side,.072,.334),Vector3(.036*side,.061,.322)]
		count = _strand(st,count,jaw,[.042,.039,.029,.024,.014,.001],
			[INK,FOLD,INK,Color("97665e"),HORN,HORN],0.,side)
		# Pinpoint highlights above the chattering hooks.
		for i in 2:
			var axis := Vector3(side*(.22+.32*i),.78,1.).normalized()
			var p := Vector3(side*(.042+.054*i),.183,.169-.024*i)
			var s := 1. - .31 * i
			count = _strand(st,count,[p-axis*.021,p,p+axis*.013*s,p+axis*.024*s,p+axis*.029*s,p+axis*.030*s],
				[.018*s,.032*s,.026*s,.018*s,.011*s,.008*s],[INK,FOLD,INK,HORN,HORN,INK],0.,0.)
	st.generate_normals()
	return st.commit()

func _strand(st: SurfaceTool, first: int, path: Array, widths: Array, colors: Array, gait: float, jaw: float) -> int:
	const SIDES := 8
	var u := Vector3.UP
	for i in path.size():
		var axis: Vector3 = (path[mini(path.size()-1,i+1)] - path[maxi(0,i-1)]).normalized()
		u = (u - axis * axis.dot(u)).normalized()
		var v := u.cross(axis)
		var weight := float(i) / (path.size()-1)
		var col: Color = colors[i]
		col.a = 1. if gait == 0. and jaw == 0. and i in [3,4] else .07
		st.set_color(col)
		st.set_uv(Vector2(gait, weight if gait else 0.))
		st.set_uv2(Vector2(jaw * weight, 1. - weight if gait else 1.))
		for j in SIDES:
			var a := TAU * j / SIDES
			st.add_vertex(path[i] + (u*cos(a) + v*sin(a))*widths[i])
		if i > 0:
			_join(st,first + (i - 1)*SIDES,SIDES)
	_cap(st, first + (path.size()-1)*SIDES, SIDES, false)
	return first + path.size()*SIDES
