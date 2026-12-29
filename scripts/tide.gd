extends RefCounted
## Noncombat janitor swarm. Local X increases along the route to the stairs.
## Sort once from east to west so crushing a path only changes the draw count.

const COLS := 8
const ROWS := 20
const COUNT := COLS * ROWS
const Coat := preload("res://scripts/scavengers.gd")
static var _grub: ArrayMesh
static var _shadow: PlaneMesh
static var _skin_shader: Shader
static var _shade_shader: Shader
var _bodies: MultiMesh
var _shades: MultiMesh
var _skin: ShaderMaterial
var _shade: ShaderMaterial

# Reduced geometry for a crowd. Preserve the segmented silhouette, dark head,
# paired ivory jaws, lateral spots and brindle ridges of the individual mob.
class CrowdGrub extends "res://scripts/mob_mesh.gd":
	func bake() -> ArrayMesh:
		_begin_mesh()
		_part(0,.08)
		var points := []
		var widths := []
		var colors := []
		for i in 9:
			var radius := .089 + .088 * pow(sin(PI*i/8.),.57)
			var p := Vector3(0,radius+.007,-.356+.079*i)
			points.append_array([p-Z*.034,p])
			widths.append_array([radius*.83,radius])
			colors.append_array([Coat.SHADOW,Coat.SAND if i%3==1 else Coat.TAWNY])
		_sweep(points,widths,colors,7)
		_part(1,.45)
		_sweep([Vector3(0,.117,.218),Vector3(0,.137,.316),Vector3(0,.119,.417)],
			[.079,.14,Vector2(.086,.067)],[Coat.MAHOGANY,Coat.DARK,Coat.RUST],7)
		for s in [-1.,1.]:
			_part(1,.27)
			_sweep([Vector3(.11*s,.124,.345),Vector3(.094*s,.088,.429),
					Vector3(.03*s,.103,.501)],[.047,.032,.002],
					[Coat.RUST,Coat.SAND,Coat.CREAM],5)
			var eye := Vector3(.065*s,.199,.375)
			_oval(eye,Vector3(.035,.034,.031),Coat.DARK,4,3)
			_part(2,.52,.45)
			_oval(eye+Vector3(.006*s,.017,.018),Vector3(.025,.023,.024),Coat.GOLD,4,3)
			_part(1,.21)
			for i in range(1,8,2):
				var radius := .089+.088*pow(sin(PI*i/8.),.57)
				var base := Vector3(radius*s*.81,radius*1.33,-.356+.079*i)
				_sweep([base,base+Vector3(s*.051,.061,-.071)],
					[.027,.002],[Coat.MAHOGANY,Coat.CREAM],3)
		return _end_mesh()

# Custom data holds independent timing, speed, pigmentation, and height in
# the pile. The contact shadow travels with the grub's center of mass.
const MOTION := """
uniform float elapsed = 0.0;
vec3 crawl(vec4 id) {
	float t = elapsed * (1.35 + 1.05 * id.y) + id.x * 6.283185;
	return vec3(.064*cos(.68*t), id.w*(.176+.041*cos(1.23*t)), .177*sin(t));
}
"""
const SKIN := "shader_type spatial;\n" + MOTION + """
varying float gloss;
varying float eyes;
void vertex() {
	vec4 id = INSTANCE_CUSTOM;
	vec3 p = VERTEX;
	float brindle = sin(35.*p.x + 3.6*sin(30.*p.z) + 4.*id.x);
	float t = elapsed * (6.2 + 3.8 * id.y) + id.x * 6.283185;
	float arc = 8.8*p.z - t;
	float pulse = sin(arc);
	float soft = 1.0 - smoothstep(.17,.33,p.z);
	p.x += .042*pulse + .038*soft*sin(.43*t) + .036*(1.-soft)*cos(.39*t);
	p.xy *= 1. + soft*.103*pulse;
	p.z += .041*cos(arc)*soft;
	p.y += .035*(1.-soft)*(.5+.5*cos(t));
	vec3 drift = crawl(id);
	VERTEX = p + drift;
	gloss = UV2.x;
	eyes = UV2.y;
	// A broken umber stripe bends across each ring. Topmost larvae catch
	// the light, while the packed bodies underneath darken toward the floor.
	if (UV.x < .5) {
		COLOR.rgb *= mix(vec3(.55,.47,.59),vec3(1.19,1.09,.98),.5+.5*brindle);
	}
	COLOR.rgb *= mix(vec3(.72,.53,.67),vec3(1.16,1.22,1.05),id.z);
	COLOR.rgb *= (.58+.42*smoothstep(.0,.25,p.y))*(.79+.37*id.w);
}
void fragment() {
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint,vec3(2.2));
	ALBEDO = paint;
	ROUGHNESS = .74-.56*gloss;
	EMISSION = paint*(.065+eyes) + vec3(.09,.12,.16)*pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
}
"""
const SHADE := "shader_type spatial;\nrender_mode unshaded, depth_draw_never;\n" + MOTION + """
void vertex() {
	VERTEX.xz += crawl(INSTANCE_CUSTOM).xz;
}
void fragment() {
	ALBEDO = vec3(.046,.023,.033);
	ALPHA = .64*(1.-smoothstep(.085,.5,length(UV-.5)));
}
"""

func build(parent: Node3D, seed_value: int) -> Node3D:
	if not _grub:
		var maker := CrowdGrub.new()
		_grub = maker.bake()
		maker.free()
		_shadow = PlaneMesh.new()
		_shadow.size = Vector2(.73,1.38)
		_skin_shader = Shader.new()
		_skin_shader.code = SKIN
		_shade_shader = Shader.new()
		_shade_shader.code = SHADE
	var tide := Node3D.new()
	tide.name = "Grub tide %d" % seed_value
	parent.add_child(tide)
	_skin = ShaderMaterial.new()
	_skin.shader = _skin_shader
	_shade = ShaderMaterial.new()
	_shade.shader = _shade_shader
	_bodies = _batch(tide,"Brindle grubs",_grub,_skin)
	_shades = _batch(tide,"Contact shadows",_shadow,_shade)
	var placements := _layout(seed_value)
	for i in COUNT:
		var pose: Transform3D = placements[i][0]
		_bodies.set_instance_transform(i,pose)
		_bodies.set_instance_color(i,Color.WHITE)
		_bodies.set_instance_custom_data(i,placements[i][1])
		pose.origin.y = .046
		_shades.set_instance_transform(i,pose)
		_shades.set_instance_color(i,Color.WHITE)
		_shades.set_instance_custom_data(i,placements[i][1])
	animate(0.,1.)
	return tide

static func _layout(seed_value: int) -> Array:
	var roll := RandomNumberGenerator.new()
	roll.seed = seed_value
	var placements := []
	var field := roll.randf()*TAU
	for row in ROWS:
		var z := (row-(ROWS-1)*.5)*.349
		for col in COLS:
			var x := (col-(COLS-1)*.5)*.598 + sin(row*1.38+field)*.132
			var pos := Vector3(x+roll.randf_range(-.14,.14),.015,z+roll.randf_range(-.1,.1))
			var heading := -PI*.5 + .47*sin(z*1.67+x*.76+field) + roll.randf_range(-.51,.51)
			if roll.randf()<.24: heading += PI
			var size := roll.randf_range(.8,1.2)
			var pose := Transform3D(Basis(Vector3.UP,heading).scaled(Vector3.ONE*size),pos)
			var crest := smoothstep(.03,1.73,cos(x*1.92-field)+sin(z*1.93+field))
			var lift := crest*roll.randf_range(.48,1.) + roll.randf()*.25
			lift = minf(lift,1.)
			placements.append([pose,Color(roll.randf(),roll.randf(),roll.randf(),lift)])
	placements.sort_custom(func(a,b): return a[0].origin.x > b[0].origin.x)
	return placements

func _batch(parent: Node3D, label: String, mesh: Mesh, material: Material) -> MultiMesh:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	# Set an explicit white tint for the GL path with custom per-instance data.
	group.use_colors = true
	group.use_custom_data = true
	group.mesh = mesh
	group.instance_count = COUNT
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.multimesh = group
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.extra_cull_margin = .5
	parent.add_child(batch)
	return group

func animate(elapsed: float, remaining: float) -> void:
	var count := ceili(COUNT*clampf(remaining,0.,1.))
	if count != _bodies.visible_instance_count:
		_bodies.visible_instance_count = count
		_shades.visible_instance_count = count
	if count:
		_skin.set_shader_parameter("elapsed",elapsed)
		_shade.set_shader_parameter("elapsed",elapsed)
