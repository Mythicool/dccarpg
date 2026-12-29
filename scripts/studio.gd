extends "res://scripts/trailer.gd"

# Everything beyond the tangible velvet couch is a projection. Audience
# seats are rendered as flickering signals and translucent viewing pods.
const NEON=Color("fd66c3")
const LILAC=Color("b897ff")
const INK=Color("141128")
const FONT=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")

func build() -> void:
	if _built: return
	_built=true
	rng.seed=280028
	material.shader=STONE
	_drum(Vector3.DOWN*.74,7.51,7.51,.24,96,INK,VINYL)
	for i in 3:
		var r:=6.58-i*.54
		var y:=-.5+i*.165
		_drum(Vector3.UP*y,r,r,.165,80,NAVY,ENAMEL,.08)
		_drum(Vector3.UP*(y+.082),r+.022,r+.022,.048,80,[NEON,CYAN,LILAC][i],ENAMEL,1.19)
		_ring(r-.161,r-.11,y+.169,80,.005,GOLD,.6,.54)
	_drum(Vector3.DOWN*.028,5.381,5.381,.028,80,INK,VINYL,.16)
	for i in [2.79,2.95,4.98,5.19]:
		_ring(i,i+.041,.005,80,.002,LILAC if i<4. else CYAN,.45,.67)
	for j in 48:
		var a:=TAU*j/48.
		var b:=TAU*(j+.28)/48.
		_quad(_spoke(a,4.39,.004),_spoke(b,4.39,.004),_spoke(b,4.86,.004),_spoke(a,4.86,.004),NEON if j%4==0 else LILAC,ENAMEL,.42)
	_batch("ProjectedStage")
	_couch()
	# Fold-out footrest attached under the left-hand seat.
	for x in [.143,.757]:
		_box(Vector3(x,.218,-2.22),Vector3(.062,.069,.483),GOLD,.66)
	_box(Vector3(.45,.258,-1.984),Vector3(.822,.078,.493),GOLD,.7,.14)
	space=_place(.45,-1.984,0,.34)
	_cushion(Vector3(.84,.098,.52),ROYAL,VELVET)
	_batch("RealCouch")
	get_child(-1).position=Vector3(-1,-.043,3)
	_stars()
	_wings()
	_batch("VelourAndFootlights")
	_audience()
	_batch("Stadium")
	var signal_light:=ShaderMaterial.new()
	signal_light.shader=Shader.new()
	signal_light.shader.code="""
shader_type spatial;
render_mode cull_disabled,unshaded;
varying float phase;
void vertex() { phase=dot(VERTEX.xz,vec2(1.96,1.62)); }
void fragment() {
	float shine=UV.y>1. ? .81+.28*sin(phase+TIME*3.) : .53;
	ALBEDO=COLOR.rgb*shine*UV.y;
}
"""
	get_child(-1).material_override=signal_light
	for side in [-1.,1.]:
		var spot:=SpotLight3D.new()
		add_child(spot)
		spot.position=Vector3(2.73*side,5.32,1.5)
		spot.spot_range=10.
		spot.spot_angle=18.
		spot.light_color=CYAN if side>0 else NEON
		spot.light_energy=1.45
		spot.basis=Basis.looking_at(Vector3(1.27*side,.92,.0)-spot.position)
	_point(Vector3(-2,2.92,1.84),Color("ffdfbe"),6.7,7.)
	_point(Vector3(2.65,2.7,1.31),Color("87caff"),6.9,7.)
	_point(Vector3(.1,2.11,-2.12),NEON,5.8,6.)

func _stars() -> void:
	var backdrop:=MeshInstance3D.new()
	var panel:=QuadMesh.new()
	panel.size=Vector2(49,18)
	backdrop.mesh=panel
	backdrop.position=Vector3(0,5,-10)
	backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var finish:=ShaderMaterial.new()
	finish.shader=Shader.new()
	finish.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
float hash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p=(UV-.5)*vec2(49,18);
	vec2 uv=p*.4+vec2(TIME*.009,0.);
	float h=.51*cloud(uv)+.29*cloud(uv*2.31)+.16*cloud(uv*5.62)+.084*cloud(uv*13.7);
	float f=exp(-.4*abs(p.y-1.+p.x*.24+7.*(h-.5)));
	vec3 tint=mix(vec3(.008,.013,.055),vec3(.18,.086,.47),h*f*1.8);
	tint+=vec3(.59,.16,.38)*pow(f,5.)*h;
	vec2 c=p*4.1;
	float star=hash(floor(c));
	vec2 shift=vec2(hash(floor(c)+22.),hash(floor(c)+11.));
	float dotlight=1.-smoothstep(.009,.18,length(fract(c)-.18-.64*shift));
	ALBEDO=tint+vec3(.68,.87,1.)*step(.84,star)*dotlight*(.82+.18*sin(TIME+star*74.));
}
"""
	backdrop.material_override=finish
	add_child(backdrop)
	# The marquee floats over the rear rim and faces the house camera.
	space=_place(-1.39,-4.11,.352,2.76)
	_box(Vector3.ZERO,Vector3(6.61,1.73,.134),INK,ENAMEL,.27)
	for s in [-1.,1.]:
		_box(Vector3(0,.843*s,.08),Vector3(6.64,.034,.063),NEON,ENAMEL,1.25)
		_box(Vector3(3.288*s,0,.08),Vector3(.046,1.682,.063),NEON,ENAMEL,1.25)
		for i in 3:
			_box(Vector3((2.596-.121*i)*s,-.615+.086*i,.094),Vector3(.97,.027,.026),CYAN,ENAMEL,.85)
	for row in [["D U N G E O N   C R A W L E R",.594,.26,CYAN],["AFTER HOURS",.075,.94,CREAM],["WITH  ODETTE",-.524,.36,NEON]]:
		var line:=_print_panel(row[0],Vector3(0,row[1],.102),row[2],row[3])
		line.font=FONT
	space=Transform3D.IDENTITY

func _wings() -> void:
	for s in [-1.,1.]:
		space=_place(-1.39,-4.11,.352,0)
		for j in 17:
			var x:float=(3.61+j*.125)*s
			var p:=Vector3(x,-.47,-1.06+.126*cos(j*1.12))
			var q:=Vector3(x+.125*s,-.47,-1.06+.126*cos((j+1)*1.12))
			var delta:=Vector3(0,8.22,-.29)
			_quad(p,q,q+delta,p+delta,WINE if j%3 else VIOLET,LINEN,.29+.115*sin(j*1.12))
		for j in 3:
			var x:float=(3.526+j*.158)*s
			_box(Vector3(x,2.33,-.592),Vector3(.047,5.02,.056),GOLD,.56,.57)
		for j in 6:
			_drum(Vector3(s*3.813,.037,j*.518-.245),.163,.144,.17,10,NAVY,.66)
			_drum(Vector3(s*3.813,.208,j*.518-.245),.131,.126,.039,10,CYAN if j%2 else NEON,ENAMEL,1.39)
		_point(Vector3(s*4.5,1.29,-.08),NEON,5.2,5.12)
	space=Transform3D.IDENTITY

func _audience() -> void:
	for tier in 6:
		var r:=7.44+tier*.761
		var y:=-.42+tier*.574
		for j in 76:
			var a:=TAU*(j-.5)/76.
			var b:=TAU*(j+.5)/76.
			if sin((a+b)*.5)<-.711 or sin((a+b)*.5+.352)>.737: continue
			_quad(_spoke(a,r,y),_spoke(b,r,y),_spoke(b,r+.775,y),_spoke(a,r+.775,y),VIOLET,VINYL,.12)
			_quad(_spoke(a,r,y),_spoke(b,r,y),_spoke(b,r,y-.59),_spoke(a,r,y-.59),INK,ENAMEL)
			_quad(_spoke(a,r,y),_spoke(b,r,y),_spoke(b,r,y-.037),_spoke(a,r,y-.037),LILAC,ENAMEL,.48)
			var p:=_spoke((a+b)*.5,r+.354,y)
			var tint:Color=[LILAC,NEON,CYAN,CREAM][rng.randi_range(0,3)]
			if j%7==0:
				_drum(p,.316,.312,.589,10,SEA,ENAMEL,.49)
				_drum(p+Vector3.UP*.592,.304,.212,.141,10,CYAN,ENAMEL,.53)
			else:
				_drum(p,.157,.117,rng.randf_range(.194,.376),5,NAVY,ENAMEL,.38)
			_drum(p+Vector3.UP*.393,.07,.077,.072,6,tint,ENAMEL,1.24)
