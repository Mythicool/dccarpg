extends RefCounted
## Protective Shell. The encounter supplies the cast clock and the westward hit pulse.
## All geometry stays local so a restored cast can be positioned before its first frame.
const RADIUS := 4.0
const HEIGHT := 3.9
const DURATION := 20.0
const SURFACE := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float elapsed = 0.0;
uniform float pulse = 0.0;
varying vec3 p;
varying vec3 triangle;
varying float facet_id;
void vertex() {
	p = VERTEX;
	triangle = vec3(UV, 1.0 - UV.x - UV.y);
	facet_id = UV2.x;
}
float band(float x, float size) {
	return 1.0 - smoothstep(size * 0.32, size, abs(x));
}
void fragment() {
	vec3 d = normalize(p);
	float grazing = 1.0 - abs(dot(NORMAL,VIEW));
	float rim = grazing*grazing*grazing;
	float reflection = max(0.0, dot(d, normalize(vec3(-0.61,0.77,0.20))));
	float beam = band(reflection-0.91,0.13) * 0.13 + band(reflection-0.88,0.018) * 0.22;
	float hue = 0.5 + 0.5 * sin(facet_id + elapsed*1.7);
	float path = d.y + 0.11*d.x + 0.025 * sin(d.z*8.0 + elapsed*1.4);
	float scan = band(fract(path*0.67-elapsed*0.19)-0.5, 0.065);
	vec3 weights = triangle / max(fwidth(triangle), vec3(0.0001));
	float edge = min(weights.x, min(weights.y, weights.z));
	float line = 1.0-smoothstep(0.0,1.22,edge);
	float gem = 1.0-smoothstep(1.3,3.6,weights.x+weights.y+weights.z-max(weights.x,max(weights.y,weights.z)));
	float footing = band(p.y-0.105,0.067);
	float etch = band(p.y-0.23,0.030)*smoothstep(-0.55,-0.25,cos(atan(d.z,d.x)*32.0));
	float discharge = band(p.y-(elapsed-18.8)*3.5,0.23);
	float shine = rim*0.85 + beam + scan*0.105 + discharge*0.38;
	shine += line*(0.075 + 0.22*hue*hue + 0.30*scan) + gem*(0.13 + 0.53*scan);
	shine += footing*0.88 + etch*0.62;
	vec3 glass = mix(vec3(0.015,0.27,0.49),vec3(0.04,0.78,0.85),0.15 + 0.65*hue);
	vec3 color = mix(glass,vec3(0.83,1.00,0.96),clamp(shine*1.12,0.0,1.0));
	float alpha = 0.048 + 0.025*hue + shine + 0.14*exp(-3.0*p.y);
	// An expanding circular front and branching seams carry the impact away from the claws.
	float radius = length(d - normalize(vec3(-1.0,0.41,0.0)));
	float front = band(radius-1.12*(1.0-pulse),0.077);
	float splash = exp(-radius*radius*3.45);
	float charge = pulse*(1.8*splash + 0.84*front + line*1.14);
	charge *= 1.0-smoothstep(0.52,1.38,radius);
	vec3 shock = mix(vec3(0.48,0.08,1.0),vec3(1.0,0.69,1.0),clamp(front+charge-0.77,0.0,1.0));
	color = mix(color,shock,clamp(charge*1.75,0.0,1.0));
	float born = smoothstep(-0.105,0.09,elapsed*2.85-d.y);
	float fade = 1.0 - smoothstep(19.65,20.0,elapsed);
	ALBEDO = color;
	ALPHA = clamp(alpha+charge,0.0,0.95) * born * fade;
}
"""
var root: Node3D
var material: ShaderMaterial

func build(parent:Node3D) -> Node3D:
	if is_instance_valid(root): return root
	root = Node3D.new()
	root.name = "Protective Shell"
	parent.add_child(root)
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Coarse octahedral facets are subdivided again for a rounded silhouette.
	# UV carries the coarse triangle coordinates even on the finer surface.
	var equator := [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD,Vector3.RIGHT]
	for i in 4: _facet(mesh,Vector3.UP,equator[i],equator[i+1],2,i)
	mesh.index()
	var dome := MeshInstance3D.new()
	dome.mesh = mesh.commit()
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	material = ShaderMaterial.new()
	material.shader = Shader.new()
	material.shader.code = SURFACE
	material.render_priority = 2
	dome.material_override = material
	root.add_child(dome)
	return root

func _facet(mesh:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,depth:int,id:int) -> void:
	if depth>0:
		var ab := (a+b).normalized()
		var bc := (b+c).normalized()
		var ca := (a+c).normalized()
		_facet(mesh,a,ab,ca,depth-1,id*4)
		_facet(mesh,ab,b,bc,depth-1,id*4+1)
		_facet(mesh,ca,bc,c,depth-1,id*4+2)
		_facet(mesh,ab,bc,ca,depth-1,id*4+3)
		return
	var extent := Vector3(RADIUS,HEIGHT,RADIUS)
	mesh.set_uv2(Vector2(id*2.39996,0))
	for row in 4:
		for col in 4-row:
			var t := Vector2(row,col)*0.25
			var x := Vector2(0.25,0.0)
			var y := Vector2(0.0,0.25)
			var points := [t,t+x,t+y]
			if row+col<3: points.append_array([t+x,t+x+y,t+y])
			for uv:Vector2 in points:
				var n := (a*(1.-uv.x-uv.y) + b*uv.x + c*uv.y).normalized()
				mesh.set_normal((n/extent).normalized())
				mesh.set_uv(uv)
				mesh.add_vertex(n*extent)

func animate(seconds:float,hit:float) -> void:
	if material == null: return
	material.set_shader_parameter("elapsed",clampf(seconds,0.0,DURATION))
	material.set_shader_parameter("pulse",clampf(hit,0.0,1.0))
