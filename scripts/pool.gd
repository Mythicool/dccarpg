extends RefCounted

## Shallow spill on the guild parquet. Local positions keep the tiny wave
## crests stable even when the room is a kilometer from the scene origin.
const SIDES := 96
const ROWS := 38
const SURFACE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float seconds = 0.0;
varying vec2 p;
varying float lip;
float wave(vec2 point, float phase) {
	float life = fract(phase);
	float delta = length(point) - life * 1.84;
	float crest = exp(-delta * delta * 340.0);
	float wake = exp(-(delta + 0.125)*(delta + 0.125)*195.0);
	return (crest - 0.36 * wake) * (1.0-smoothstep(0.12,0.84,life));
}
float ripple(vec2 at, float rim) {
	float a = wave(at-vec2(-0.24,0.18),seconds*0.53);
	float b = wave(at-vec2(0.46,-0.12),seconds*0.43+0.66);
	return (a+b) * (1.0-smoothstep(0.76,0.99,rim));
}
void vertex() {
	p = VERTEX.xz;
	lip = UV.x;
	VERTEX.y += ripple(p,lip)*0.022;
}
void fragment() {
	// Project the guild's long fixtures onto the rippled surface. The floor
	// boards stay visible through the water, especially along the wet edge.
	float ridge = ripple(p,lip);
	vec2 slope = vec2(dFdx(ridge),dFdy(ridge)) / max(vec2(0.0001),vec2(length(dFdx(p)),length(dFdy(p))));
	vec2 q = p + slope * 0.012;
	float u = 0.58*q.x+q.y;
	float v = q.x-0.58*q.y;
	u += 0.028*sin(v*6.2+seconds*.9)+0.013*sin(v*11.0-seconds*1.7);
	float shaft = 1.0-smoothstep(0.012,0.046,abs(u+0.58));
	shaft += 0.22*(1.0-smoothstep(0.03,0.12,abs(u+0.77)));
	shaft *= smoothstep(-1.5,-0.72,v)*(1.0-smoothstep(-0.15,1.02,v));
	float rim = (1.0-smoothstep(0.004,0.024,abs(lip-0.972)));
	float sheen = 0.5+0.5*sin(p.x*5.6 - p.y*3.2 + 0.42*cos(seconds*1.65));
	float sparkle = max(0.0,0.027*slope.x-0.039*slope.y);
	float sky = smoothstep(-1.5,0.8,-u);
	vec3 tint = mix(vec3(0.015,0.18,0.21),vec3(0.06,0.56,0.59),sky);
	tint = mix(tint,vec3(0.08,0.79,0.69),smoothstep(0.76,0.985,lip)*0.63);
	float shine = shaft*0.66 + 0.24*ridge + sparkle + rim*(0.18+0.73*sheen);
	ALBEDO = mix(tint, vec3(0.85,1.0,0.95), clamp(shine,0.0,1.0));
	ALPHA = (0.66+0.12*sky+0.18*shine)*(1.0-smoothstep(0.986,1.0,lip));
}
"""
var root: Node3D
var material: ShaderMaterial

func build(parent: Node3D) -> Node3D:
	if is_instance_valid(root): return root
	root = Node3D.new()
	root.name = "VisitorPool"
	parent.add_child(root)
	var vertices := PackedVector3Array([Vector3(0.,.033,0.)])
	var uv := PackedVector2Array([Vector2.ZERO])
	var indices := PackedInt32Array()
	for row in range(1,ROWS+1):
		var amount := float(row)/ROWS
		for side in SIDES:
			var angle := TAU*side/SIDES
			var radius := 1.39 + .09*cos(3.*angle) + .062*sin(5.*angle+.3) + .036*cos(9.*angle-.64) + .018*sin(17.*angle)
			var edge := Vector2.from_angle(angle)*radius*amount
			vertices.append(Vector3(edge.x,.033-.012*pow(amount,7.),edge.y))
			uv.append(Vector2(amount,0.))
			var a := (row-1)*SIDES+side+1
			var b := (row-1)*SIDES+(side+1)%SIDES+1
			if row==1: indices.append_array([0,a,b])
			else: indices.append_array([a-SIDES,a,b,a-SIDES,b,b-SIDES])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SURFACE
	var surface := MeshInstance3D.new()
	surface.mesh = mesh
	surface.material_override = material
	surface.extra_cull_margin = .12
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(surface)
	return root

func animate(seconds: float) -> void:
	if material: material.set_shader_parameter("seconds",seconds)
