extends RefCounted
## A bank of smoke whose leading edge is the origin. The caller moves the
## root east and supplies scene time, so pauses hold both the smoke and ash.

const TIME_UNIFORMS := """
uniform float clock = 0.0;
uniform float pressure = 0.0;
"""
const MIST := "shader_type spatial;\n" + TIME_UNIFORMS + """
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
varying vec3 place;
varying vec4 id;

void vertex() {
	id = COLOR;
	float t = clock * (1.14 + .68 * id.g) + 6.28318 * id.r;
	float push = .21 + pressure * .32;
	// Low rolls reach east and turn back at the crest.
	vec3 arc = vec3(push * sin(t), -.46 * cos(t), .19 * sin(.84 * t + id.b * 6.28));
	vec2 corner = (UV * 2. - 1.) * UV2 * (.96 + .092 * sin(.71*t));
	place = VERTEX + arc + transpose(mat3(MODELVIEW_MATRIX)) * vec3(corner, 0.);
	VERTEX = place;
}
void fragment() {
	vec2 p = UV*2.-1.;
	float t = clock * (.041+.039*id.g);
	vec2 drift = vec2(-.68*t,-t);
	vec2 uv = p * .26 + id.rb * 3.;
	vec2 fold = vec2(texture(clouds,uv+drift).r,texture(clouds,uv.yx+.54*drift).r)-.5;
	vec2 q = uv + (.14+.08*pressure)*fold;
	float f = texture(clouds,q+drift*.66).r;
	float detail = texture(clouds,q*2.72+drift).r;
	float turbulent = f*.72 + detail*.28;
	float d = length(p + fold*.21) + (.5-turbulent)*.51;
	float edge = (1.-smoothstep(.48,.95,d)) * (1.-smoothstep(.86,1.,max(abs(p.x),abs(p.y))));
	float clip = smoothstep(-6.,-5.2,place.x) * (1.-smoothstep(-.54,0.,place.x));
	clip *= (1.-smoothstep(3.18,3.8,abs(place.z))) * (1.-smoothstep(3.69,4.2,place.y));
	clip *= smoothstep(-.03,.23,place.y);
	float rim = smoothstep(.38,.78,d) * smoothstep(.22,.68,turbulent);
	float light = .34+.32*id.b+.33*pressure+.39*smoothstep(-2.8,-.36,place.x);
	vec3 soot = mix(vec3(.028,.019,.047),vec3(.226,.183,.278),smoothstep(.32,.86,turbulent));
	vec3 violet = vec3(.51,.17,.97)*light;
	float curl = .78*rim + .21*smoothstep(.57,.83,f);
	ALBEDO = soot + violet * curl;
	ALPHA = edge * clip * (.88+.11*id.b);
}
"""

const GROUND := "shader_type spatial;\n" + TIME_UNIFORMS + """
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void fragment() {
	vec2 p = UV*2.-1.;
	float n = texture(clouds,UV*1.55-vec2(.21,.061)*clock).r;
	float d = length(p*vec2(.88,.93)) + (n-.5)*.24;
	float edge = 1.-smoothstep(.82,1.,max(abs(p.x),abs(p.y)));
	float flame = smoothstep(.51,.85,d)*smoothstep(.4,.79,n);
	ALBEDO = vec3(.039,.012,.062)+flame*vec3(.72,.17,1.);
	ALPHA = edge * (1.-smoothstep(.62,1.09,d)) * .94;
}
"""

const CINDERS := "shader_type spatial;\n" + TIME_UNIFORMS + """
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying float fade;
void vertex() {
	float life = fract(clock * (.44+.26*COLOR.g) + COLOR.r);
	float u = life - (.1+.11*pressure) * (1.-UV.x);
	float a = u * 3.3 - 1.67;
	float r = .59 + COLOR.b * 1.1;
	vec3 trail = vec3((cos(a)-1.)*r, r*(1.+sin(a)), .31*sin(3.3*a+COLOR.r*6.28));
	fade = smoothstep(.03,.23,u)*(1.-smoothstep(.63,1.,u));
	float width = UV2.x * (.18+UV.x) * (UV.y*2.-1.);
	vec2 path = normalize((mat3(MODELVIEW_MATRIX)*vec3(-r*sin(a),r*cos(a),1.023*cos(3.3*a+COLOR.r*6.28))).xy);
	VERTEX += trail + transpose(mat3(MODELVIEW_MATRIX))*vec3(-path.y*width,path.x*width,0.);
}
void fragment() {
	float r = abs(UV.y*2.-1.);
	float hot = 1.-smoothstep(.045,.31,r);
	ALBEDO = mix(vec3(.4,.034,.94),vec3(1.,.63,1.),hot);
	ALPHA = fade * UV.x * (1.-r) * (.46+.63*hot+smoothstep(.87,1.,UV.x));
}
"""

const ROLLS := 54
const SPARKS := 17
const SEGMENTS := 10
static var _noise: ImageTexture
var _layers: Array[ShaderMaterial] = []

func build(parent: Node3D) -> Node3D:
	var bank := Node3D.new()
	bank.name = "Pressure front"
	parent.add_child(bank)
	if not _noise:
		var source := FastNoiseLite.new()
		source.seed = 3882
		source.frequency = .026
		source.fractal_octaves = 4
		var noise := source.get_seamless_image(192,192)
		noise.generate_mipmaps()
		_noise = ImageTexture.create_from_image(noise)
	var wash := PlaneMesh.new()
	wash.size = Vector2(6.,7.6)
	_layer(bank,"Soot",wash,GROUND,-2).position = Vector3(-3.,.062,0.)
	_layer(bank,"Smoke",_billows(),MIST,0)
	_layer(bank,"Cinders",_embers(),CINDERS,1)
	animate(0.,0.)
	return bank

func _layer(root: Node3D, label: String, mesh: Mesh, code: String, priority: int) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = mesh
	var shader := Shader.new()
	shader.code = code
	var surface := ShaderMaterial.new()
	surface.shader = shader
	surface.render_priority = priority
	if code!=CINDERS: surface.set_shader_parameter("clouds",_noise)
	_layers.append(surface)
	instance.material_override = surface
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.extra_cull_margin = 3.
	root.add_child(instance)
	return instance

func _billows() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3900
	var points: Array[Vector3] = []
	for i in ROLLS:
		var x := lerpf(-4.91,-.79,(i%3)*.5) + rng.randf_range(-.35,.35)
		var z := lerpf(-2.94,2.94,(i%18/3)*.2) + rng.randf_range(-.26,.26)
		var y := .6 + floorf(i/18.)*(1.09-.045*z*z) + rng.randf_range(-.39,.39)
		if i>=36:
			x -= .94 if i%3==2 else -.23
			z *= .85
		points.append(Vector3(x,y,z))
	# Fixed isometric camera. Draw from the back of the bank to its leading
	# edge in one submission, independently of the root's position.
	var view := Vector3(8,16,13)
	points.sort_custom(func(a,b): return view.dot(a)<view.dot(b))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for center in points:
		var scale := rng.randf_range(1.24,1.87)
		surface.set_color(Color(rng.randf(),rng.randf(),rng.randf()))
		surface.set_uv2(Vector2(scale,scale*rng.randf_range(.81,1.19)))
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
			surface.set_uv(corner)
			surface.add_vertex(center)
	return surface.commit()

func _embers() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3801
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in SPARKS:
		var base := Vector3(rng.randf_range(-.81,-.12),.16,rng.randf_range(-3.2,3.2))
		surface.set_color(Color(rng.randf(),rng.randf(),rng.randf()))
		surface.set_uv2(Vector2(rng.randf_range(.05,.135),0.))
		for j in SEGMENTS:
			for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
				surface.set_uv(Vector2((j+corner.x)/SEGMENTS,corner.y))
				surface.add_vertex(base)
	return surface.commit()

func animate(seconds: float, intensity: float) -> void:
	var pressure := clampf(intensity,0.,1.)
	for layer in _layers:
		layer.set_shader_parameter("clock",seconds)
		layer.set_shader_parameter("pressure",pressure)
