extends Node3D

const F = preload("res://scripts/floor.gd")
const GOLD := Color("ffb84c")
const ICE := Color("6ef5ff")
const RED := Color("ff3923")
var shadow_material : ShaderMaterial
var ring_shader : Shader
var tile_ring : Shader
var traces := []
var sparks := []
var sound_bank := {}
var quiet := false
var shard := PrismMesh.new()
var ball := SphereMesh.new()

func _ready():
	shadow_material = ShaderMaterial.new()
	shadow_material.shader=Shader.new()
	shadow_material.shader.code="""
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void fragment(){
	float d=length(UV-.5)*2.;
	ALBEDO=vec3(.008,.003,.002);
	ALPHA=.79*pow(1.-smoothstep(.0,1.,d),1.4);
}
"""
	ring_shader=Shader.new()
	ring_shader.code="""
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 tint:source_color;
uniform float fill=0.;
uniform float rim=.04;
uniform bool dash=false;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float d=length(p);
	float a=abs(d-.94);
	float edge=1.-smoothstep(rim*.45,rim,a);
	if(dash && sin(atan(p.y,p.x)*12.)<-.5)edge*=.25;
	ALBEDO=tint.rgb*1.55;
	ALPHA=(edge+0.22*exp(-a*12.)+fill*(1.-smoothstep(.9,.95,d)))*tint.a;
}
"""
	# Additive rings disappear on the white tiles downstairs.
	tile_ring=Shader.new()
	tile_ring.code=ring_shader.code.replace("blend_add","blend_mix").replace("tint.rgb*1.55","tint.rgb*.78")
	shard.size=Vector3(.07,.25,.05)
	ball.radius=.105
	ball.height=.21
	ball.radial_segments=9
	ball.rings=4
	for key in ["slash","hit","boom","bolt","gulp","level","open","dash","hurt","click","step","boss","score"]:
		var path="res://assets/audio/"+key+".ogg"
		if ResourceLoader.exists(path): sound_bank[key]=load(path)
	if sound_bank.has("score"):
		var stream=sound_bank.score
		stream.loop=true
		var player=AudioStreamPlayer.new()
		player.stream=stream
		add_child(player)
		player.volume_db=-13.5
		player.play()

func sound(key:String, db:float=-7, pitch:float=1.0):
	if quiet or not sound_bank.has(key): return
	var player:=AudioStreamPlayer.new()
	player.stream=sound_bank[key]
	player.volume_db=db
	player.pitch_scale=pitch*randf_range(.94,1.055)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func point(pos:Vector3,c:Color,energy:float,reach:float) -> OmniLight3D:
	var l:=OmniLight3D.new()
	l.position=pos
	l.light_color=c
	l.light_energy=energy
	l.omni_range=reach
	l.omni_attenuation=1.45
	add_child(l)
	return l

func mat(c:Color, glow:=false) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	if glow:
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
	else:
		m.metallic=.28
		m.roughness=.68
	return m

func geo(parent:Node3D,mesh:Mesh,m:Material,v:Vector3)->MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=m
	node.position=v
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func box(parent:Node3D, v:Vector3, dimensions:Vector3,m:Material):
	var mesh:=BoxMesh.new()
	mesh.size=dimensions
	return geo(parent,mesh,m,v)

func shadow(parent:Node3D, radius:float):
	var plane=PlaneMesh.new()
	plane.size=Vector2(2.7,2.2)*radius
	return geo(parent,plane,shadow_material,Vector3(0,.052,0))

func ring(p:Vector2,radius:float,c:Color,fill:float=0,dash:=false):
	var m:=ShaderMaterial.new()
	m.shader=tile_ring if p.x>=700. else ring_shader
	m.set_shader_parameter("tint",c)
	m.set_shader_parameter("fill",fill)
	m.set_shader_parameter("rim",clampf(.037/radius,.012,.065))
	m.set_shader_parameter("dash",dash)
	var plane=PlaneMesh.new()
	plane.size=Vector2.ONE*radius*2.128
	return geo(self,plane,m,F.world(p,.067))

func wave(p:Vector2,radius:float,c:Color,time:=.38,fill:=.1):
	var obj=ring(p,radius,c,fill)
	obj.scale=Vector3(.16,1,.16)
	var tw=create_tween().set_parallel()
	tw.tween_property(obj,"scale",Vector3.ONE,time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t): obj.material_override.set_shader_parameter("tint",Color(c,t)),1.,0.,time)
	tw.chain().tween_callback(obj.queue_free)

func arc(p:Vector2,dir:Vector2,radius:float,c:Color,angle:=2.65,height:=.83):
	var mesh:=ImmediateMesh.new()
	var m=mat(Color.WHITE,true)
	m.vertex_color_use_as_albedo=true
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		var f=i/48.
		var d=dir.rotated(angle*(f-.5))
		var a=pow(sin(f*PI),.55)
		var lift=height+.32*(f-.5)
		mesh.surface_set_color(Color(c,.015))
		mesh.surface_add_vertex(F.world(d*(radius-.7*a),lift-.15*a))
		mesh.surface_set_color(Color(c,a))
		mesh.surface_add_vertex(F.world(d*radius,lift))
	mesh.surface_end()
	var obj=geo(self,mesh,m,F.world(p))
	obj.rotation.y=.82
	var tw=create_tween().set_parallel()
	tw.tween_property(obj,"rotation:y",-.65,.205).set_trans(Tween.TRANS_SINE)
	tw.tween_property(m,"albedo_color:a",0.,.165).set_delay(.04)
	tw.chain().tween_callback(obj.queue_free)

func burst(pos:Vector3,c:Color,count:=12,power:=1.0):
	var m=mat(c,true)
	for i in count:
		var obj=geo(self,shard,m,pos)
		var v=Vector3(randf_range(-1,1),randf_range(.15,1.6),randf_range(-1,1))*randf_range(1.4,4.9)*power
		obj.rotation=Vector3(randf()*PI,randf()*PI,randf()*PI)
		sparks.append([obj,v,randf_range(.17,.45),randf_range(.6,1.45)])
	if count>=10:
		var l=point(pos,c,3.6*power,3.8*power)
		var tw=create_tween()
		tw.tween_property(l,"light_energy",0.,.2*power)
		tw.tween_callback(l.queue_free)

func tick(dt:float):
	for s in sparks:
		s[2]-=dt
		if s[2]<=0 or s[0].position.y<0:
			s[0].queue_free()
			continue
		s[1].y-=dt*11
		s[0].position+=s[1]*dt
		s[0].rotate_x(dt*8)
		s[0].scale=Vector3.ONE*(minf(1,s[2]*5)*s[3])
	sparks=sparks.filter(func(s): return s[2]>0 and is_instance_valid(s[0]) and not s[0].is_queued_for_deletion())

func missile(p:Vector2,is_bomb:bool):
	var root=Node3D.new()
	add_child(root)
	root.position=F.world(p,1)
	if is_bomb:
		var cyl=CylinderMesh.new()
		cyl.top_radius=.09
		cyl.bottom_radius=.09
		cyl.height=.54
		geo(root,cyl,mat(Color("b43816")),Vector3.ZERO)
		geo(root,ball,mat(GOLD,true),Vector3(0,.33,0))
	else:
		geo(root,ball,mat(Color("ffa1fc"),true),Vector3.ZERO).scale=Vector3.ONE*1.33
		geo(root,ball,mat(Color(.7,.15,.95,.28),true),Vector3.ZERO).scale=Vector3.ONE*2.4
	return root

func portcullis(width:=9.0):
	var root=Node3D.new()
	add_child(root)
	root.position=F.world(F.GATE)
	root.scale.x=width/9.
	var iron=mat(Color("3c3736"))
	var copper=mat(Color("ad7545"))
	for i in range(-7,8):
		box(root,Vector3(i*.59,1.65,0),Vector3(.095,3.3,.12),iron)
		box(root,Vector3(i*.59,.64,0),Vector3(.17,.17,.2),copper).rotation.z=PI/4
	for i in [0.64,2.62]:
		box(root,Vector3(0,i,0),Vector3(9,.12,.17),iron)
	return root

func chest(pos:Vector2):
	var root=Node3D.new()
	add_child(root)
	root.position=F.world(pos)
	root.rotation.y=-.75
	var wood=mat(Color("703419"))
	var brass=mat(Color("d6a052"))
	box(root,Vector3(0,.43,0),Vector3(1.55,.82,.86),wood)
	for x in [-.68,.68]:
		box(root,Vector3(x,.43,0),Vector3(.12,.86,.89),brass)
	for y in [.1,.64,.82]:
		box(root,Vector3(0,y,0),Vector3(1.58,.054,.91),brass)
	box(root,Vector3(0,.54,.48),Vector3(.29,.3,.08),brass)
	box(root,Vector3(0,.67,0),Vector3(1.61,.035,.94),mat(GOLD,true))
	shadow(root,1.1)
	return root
