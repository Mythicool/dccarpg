extends "res://scripts/world.gd"

# Authored around the glass door. The host provides the masonry and all
# collision. Keep the central lane clear even when the reception gate seals.
const FONT=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
const CYAN=Color("6ffbff")
const INK=Color("122536")
const BLUE=Color("207b90")
const RED=Color("ff3337")
const SCARLET=Color("c62c3f")
const INOX=Color("c4d9dd")
const GLOW=Color("ffcd60")
const PAD=Color("233043")
const MIRROR_Z=-9.27
const TILE_WIDTH=3.6
const BAR_AT=Vector3(14,.402,6)
var _leaves:Array[Node3D]=[]
var _lights:Array[OmniLight3D]=[]
var _strips:=StandardMaterial3D.new()
var _glass:=ShaderMaterial.new()
var _reflection:=ShaderMaterial.new()
var _barbell:MeshInstance3D
var _contact:MeshInstance3D
var _beacon:OmniLight3D
var _seal:Node3D

func build() -> void:
	if _barbell: return
	rng.seed=23024
	material.shader=STONE
	_make_finishes()
	_entryway()
	_reception()
	_batch("FrontDesk")
	_weight_room()
	_lighting_rails()
	_barbell=make_barbell()
	_barbell.name="LoadedBar"
	_barbell.position=BAR_AT
	_barbell.rotation.y=-.32
	add_child(_barbell)
	_beacon=_point(BAR_AT+Vector3(.24,1.36,.28),GLOW,6.4,3.5)
	set_open(false)
	set_lockdown(false)
	set_barbell(true)

func set_open(open:bool) -> void:
	for i in _leaves.size():
		_leaves[i].position.z=(1.-2.*i)*(1.214 if open else 0.)

func set_lockdown(locked:bool) -> void:
	var col:=RED if locked else CYAN
	_strips.albedo_color=col
	_strips.emission=col
	_seal.visible=locked
	_glass.set_shader_parameter("tint",col)
	_reflection.set_shader_parameter("tint",col)
	for lamp in _lights:
		lamp.light_color=col
		lamp.light_energy=4.15 if locked else 2.55

func set_barbell(shown:bool) -> void:
	_barbell.visible=shown
	_contact.visible=shown
	_beacon.visible=shown

# Grip at the local origin, shaft along X. A carried copy and the pickup
# share a single ArrayMesh. No gameplay-specific parenting in this kit.
func make_barbell() -> MeshInstance3D:
	var bar:=MeshInstance3D.new()
	if _barbell:
		bar.mesh=_barbell.mesh
	else:
		_heavy_bar()
		_batch("Grip")
		var source:=get_child(-1) as MeshInstance3D
		bar.mesh=source.mesh
		source.free()
	bar.material_override=material
	return bar

func _make_finishes() -> void:
	_strips.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	_strips.emission_enabled=true
	_strips.emission_energy_multiplier=.57
	_glass.shader=Shader.new()
	_glass.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 tint : source_color;
void fragment() {
	float edge = min(min(UV.x,1.-UV.x), min(UV.y,1.-UV.y));
	float band = fract(.54*UV.x-.91*UV.y+.6 + .17*VIEW.x);
	float gleam = 1.-smoothstep(.055,.075,abs(band-.5));
	gleam += 1.-smoothstep(.008,.013,abs(band-.38));
	gleam += .55*(1.-smoothstep(.005,.032,edge));
	ALBEDO = mix(tint,vec3(1.),gleam*.52);
	ALPHA = .21+.25*gleam;
}
"""
	# Re-project only the static equipment into the mirror. Orthographic
	# gameplay cameras share one direction, so no second viewport is needed.
	_reflection.shader=Shader.new()
	_reflection.shader.code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform vec3 tint : source_color;
uniform float mirror_z;
varying vec2 panel;
void vertex() {
	vec3 eye = normalize((inverse(MODELVIEW_MATRIX)*vec4(0.,0.,1.,0.)).xyz);
	float depth = max(VERTEX.z-mirror_z,0.);
	VERTEX.z = mirror_z + .038 - .01*depth;
	VERTEX.xy += eye.xy * (VERTEX.z-mirror_z+depth) / max(.2,eye.z);
	panel = VERTEX.xy;
}
void fragment() {
	if (panel.x<2.22 || panel.x>23.78 || panel.y<.38 || panel.y>3.13) discard;
	float fade = smoothstep(.6,3.2,panel.y);
	ALBEDO = mix(.35*COLOR.rgb + .094*tint, vec3(.18,.31,.37), fade*.65);
}
"""
	_reflection.set_shader_parameter("mirror_z",MIRROR_Z)

func _pane(node:Node3D, at:Transform3D, width:float) -> void:
	var pane:=MeshInstance3D.new()
	var panel:=QuadMesh.new()
	panel.size=Vector2(width,2.54)
	pane.mesh=panel
	pane.transform=at
	pane.material_override=_glass
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(pane)

func _entryway() -> void:
	var base:=_place(0,0,PI*.5)
	space=base
	_box(Vector3(0,.035,0),Vector3(5,.068,.48),INOX,.82)
	for j in [-.09,.09]:
		_box(Vector3(0,.078,j),Vector3(5,.025,.045),IRON,.74)
	for s in [-1.,1.]:
		_box(Vector3(2.34*s,1.52,0),Vector3(.32,3.06,.56),INK,ENAMEL)
		for h in [.19,2.74]:
			_box(Vector3(2.34*s,h,0),Vector3(.43,.27,.68),STEEL,.78)
			_box(Vector3(2.34*s,h+.04,0),Vector3(.46,.048,.7),BRASS,.72)
		_box(Vector3(1.28*s,1.42,-.12),Vector3(.086,2.77,.106),INOX,.82)
		_pane(self,base*_place(s*1.76,-.12,0,1.41),.9)
		for y in [.2,1.,1.12,2.67]:
			_box(Vector3(1.78*s,y,-.12),Vector3(.96,.065,.072),BRASS,.7)
	_box(Vector3(0,2.82,0),Vector3(4.78,.26,.55),BLACK,.63)
	# A tilted marquee keeps the words readable from the combat camera.
	space=base*Transform3D(Basis(Vector3.RIGHT,-.68),Vector3(0,3.12,.18))
	_box(Vector3.ZERO,Vector3(5.12,.94,.32),BRASS,.78)
	_box(Vector3(0,0,.17),Vector3(5.01,.82,.062),INK,ENAMEL)
	var panel:=_print_panel("Fitness, Weights, Gains",Vector3(0,0,.214),.50,Color("fff4ce"))
	panel.font=FONT
	for s in [-1.,1.]:
		_box(Vector3(.0,.353*s,.211),Vector3(4.88,.021,.02),SCARLET,.1,.9)
		_box(Vector3(2.31*s,0,.22),Vector3(.11,.21,.06),BRASS,.6,.32)
	# The exposed steel door header has the gym's plate emblem on top.
	space=base*Transform3D(Basis(Vector3.RIGHT,.73),Vector3(0,3.82,-.285))
	_drum(Vector3.ZERO,.54,.52,.105,24,BRASS,.66)
	_drum(Vector3.UP*.105,.45,.45,.03,24,INK,ENAMEL)
	_plate_mark(.148,.85,GLOW)
	_batch("GymEntry")
	for s in [-1.,1.]:
		space=base*_place(.626*s,.08)
		var leaf:=Node3D.new()
		leaf.name="LeftGlass" if s<0 else "RightGlass"
		add_child(leaf)
		_leaves.append(leaf)
		_pane(leaf,space*_place(0,0,0,1.406),1.182)
		for edge in [-1.,1.]:
			_box(Vector3(.598*edge,1.405,0),Vector3(.057,2.62,.105),INOX,.76)
			_box(Vector3(0,1.405+edge*1.257,0),Vector3(1.2,.102,.108),INOX,.8)
		for y in [1.,1.12]:
			_box(Vector3(0,y,0),Vector3(1.18,.052,.03),BRASS,.68,.24)
		for side in [-1.,1.]:
			var x:float=-.46*s
			for y in [.85,1.64]:
				_box(Vector3(x,y,.074*side),Vector3(.075,.078,.17),STEEL,.76)
			_box(Vector3(x,1.245,.161*side),Vector3(.062,.87,.063),INOX,.82)
		_batch("Handles")
		get_child(-1).reparent(leaf,false)
	space=base
	for s in [-1.,1.]:
		_bar(Vector3(s*1.25,.22,.315),Vector3(-s*1.25,2.61,.315),.124,RED,.28)
		_bar(Vector3(s*1.25,.22,-.215),Vector3(-s*1.25,2.61,-.215),.124,RED,.28)
	_batch("Sealed")
	_seal=get_child(-1)
	_seal.material_override=_strips

func _plate_mark(y:float,k:float,col:Color) -> void:
	_box(Vector3(0,y,0),Vector3(.92,.035,.06)*k,col,ENAMEL,.85)
	for s in [-1.,1.]:
		for j in 2:
			_box(Vector3((.24+.112*j)*s*k,y,.0),Vector3(.088,.04,.44-.17*j)*k,col,ENAMEL,.85)

func _reception() -> void:
	space=_place(3,-3.05,-PI*.5)
	_box(Vector3(0,.051,.02),Vector3(3.49,.095,.98),BLACK,VINYL)
	_box(Vector3(0,.56,0),Vector3(3.21,.94,.82),INK,ENAMEL)
	for s in [-1.,1.]:
		_box(Vector3(0,.57,s*.42),Vector3(2.95,.63,.055),BLUE,ENAMEL)
		for j in 11:
			_box(Vector3((j-5)*.26,.57,s*.46),Vector3(.052,.63,.034),INOX,.71)
		_box(Vector3(1.606*s,.56,0),Vector3(.16,.94,.9),SCARLET,ENAMEL)
		for h in [.18,.94]:
			_box(Vector3(0,h,0),Vector3(3.36,.081,.95),BRASS,.72)
	_box(Vector3(0,1.04,0),Vector3(3.49,.132,.99),INK,.44)
	_box(Vector3(0,1.116,0),Vector3(3.41,.034,.95),OAK,VINYL)
	# Office loot. Tilt the screen toward the camera and give it an inset
	# keyboard, hinge, rubber bezel and a stylized membership ledger.
	var desk:=space
	space*=_place(.43,.0,PI-.43,1.143)
	_box(Vector3.ZERO,Vector3(.71,.032,.47),INOX,.57)
	for i in 5:
		_box(Vector3(0,.022,-.164+i*.05),Vector3(.628,.016,.038),BLACK,ENAMEL)
	_box(Vector3(0,.019,.152),Vector3(.22,.012,.118),STEEL,.63)
	space*=Transform3D(Basis(Vector3.RIGHT,-.41),Vector3(0,.03,-.207))
	_box(Vector3(0,.212,0),Vector3(.71,.432,.045),BLACK,.62)
	_box(Vector3(0,.217,.024),Vector3(.641,.346,.018),BLUE,ENAMEL,.65)
	for j in 4:
		_box(Vector3(-.054,.321-j*.067,.039),Vector3(.432-j*.042,.023,.011),MINT,ENAMEL,1.37)
		_box(Vector3(.213,.321-j*.067,.039),Vector3(.066,.035,.011),BRASS,.36,1.21)
	space=desk*_place(-.73,.102,.14,1.139)
	_box(Vector3.ZERO,Vector3(.39,.042,.53),PAD,VINYL)
	_box(Vector3.UP*.027,Vector3(.35,.021,.47),MILK,LINEN)
	_box(Vector3(0,.047,-.198),Vector3(.19,.013,.062),INOX,.67)
	for j in 6:
		_box(Vector3(0,.042,-.11+j*.05),Vector3(.26,.005,.013),INK,ENAMEL)
	space=desk
	_drum(Vector3(-1.254,1.137,0),.155,.155,.045,16,BLACK,.6)
	_drum(Vector3(-1.254,1.182,0),.147,.067,.101,16,BRASS,.76)
	_drum(Vector3(-1.254,1.283,0),.032,.04,.05,8,STEEL,.7)
	space=_place(1.16,-5.76,PI*.5)
	_box(Vector3(0,.672,0),Vector3(1.,1.32,.76),INK,ENAMEL)
	for j in 3:
		var y:=.247+j*.421
		_box(Vector3(0,y,.39),Vector3(.936,.38,.061),TEAL,ENAMEL)
		_box(Vector3(0,y+.087,.422),Vector3(.24,.092,.021),MILK,LINEN)
		_box(Vector3(0,y-.03,.446),Vector3(.32,.058,.073),INOX,.75)
	for j in 3:
		_box(Vector3(.04*j,1.389+.094*j,0),Vector3(.46,.093,.53),[CLOTH,CHALK,BLUE][j],LINEN)
	space=Transform3D.IDENTITY

func _weight_room() -> void:
	# A bank of six mirrors behind the benches. Leave just enough space
	# inside the masonry for the shallow projected reflection.
	for j in 6:
		space=_place(4.+TILE_WIDTH*j,MIRROR_Z)
		_box(Vector3(0,1.76,-.117),Vector3(3.6,3.02,.19),INK,ENAMEL)
		_box(Vector3(0,1.76,-.04),Vector3(3.56,2.84,.08),Color("4b8898"),.74,.25)
		for s in [-1.,1.]:
			_box(Vector3(1.78*s,1.76,.041),Vector3(.074,2.91,.112),INOX,.78)
			_box(Vector3(0,1.76+1.405*s,.052),Vector3(3.59,.1,.12),STEEL,.79)
		for a in [-1.35,-.87]:
			var w:=.28 if a< -1 else .078
			_quad(Vector3(a,.407,.009),Vector3(a+w,.407,.009),Vector3(a+1.69+w,3.11,.009),Vector3(a+1.69,3.11,.009),Color("77a8b4"),.75,.2)
		_box(Vector3(0,3.362,0),Vector3(3.6,.32,.23),INK,ENAMEL)
		_box(Vector3(0,.173,.064),Vector3(3.6,.3,.26),INK,ENAMEL)
	_batch("MirrorWall")
	for j in 6:
		space=_place(4.+j*TILE_WIDTH,-8.24)
		_mat(3.55,1.835)
		if j in [0,5]:
			_dumbbell_rack()
		elif j in [1,4]:
			_bench_press()
		else:
			_cable_machine(-1. if j==2 else 1.)
	_batch("PressAndCableRow")
	var machines:=get_child(-1) as MeshInstance3D
	var reflection:=MeshInstance3D.new()
	reflection.name="EquipmentReflection"
	reflection.mesh=machines.mesh
	reflection.material_override=_reflection
	reflection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shader displaces the visual image behind and above the source.
	reflection.extra_cull_margin=3.3
	add_child(reflection)
	space=_place(1.11,6.95,PI*.5)
	_mat(3.45,1.64)
	_dumbbell_rack()
	_batch("WestRack")
	for x in [4.8,10.,18.,22.1]:
		space=_place(x,9.13)
		_mat(3.34,1.085)
		if x in [4.8,22.1]:
			_dumbbell_rack()
		else:
			_bench_top()
			_roll_towel()
	_batch("Benches")
	for z in [-6.1,-1.95,2.19,6.53]:
		space=_place(25.38,z,PI*.5)
		_mat(3.78,1.02)
		for i in 3:
			var rack:=space
			space*=_place((i-1)*1.11,0)
			var plates:=2+(i+int(absf(z)))%3
			_drum(Vector3.UP*.087,.421,.455,.066,14,IRON,.74)
			for j in plates:
				_drum(Vector3.UP*(.153+.133*j),.4,.389,.125,14,[SCARLET,BLUE,INK][i],VINYL)
				_drum(Vector3.UP*(.152+.133*j),.4,.401,.019,14,INOX,.67)
			_drum(Vector3.UP*(.152+.133*plates),.185,.174,.021,12,STEEL,.78)
			_drum(Vector3.UP*(.175+.133*plates),.073,.073,.214,10,INOX,.71)
			space=rack
	_batch("PlateStorage")
	# Thin gold lane ends and rubber lifting pad establish where the loaded
	# bar belongs. They stay in place once it has been taken.
	space=_place(BAR_AT.x,BAR_AT.z,-.32)
	_mat(3.85,1.5,GLOW)
	space=Transform3D.IDENTITY
	_batch("LiftingPad")
	space=_place(BAR_AT.x,BAR_AT.z,-.32)
	for s in [-1.,1.]:
		var j:float=s*1.103
		_box(Vector3(j,.075,.023),Vector3(.482,.004,.237),Color("10141b"),VINYL)
		_box(Vector3(j,.079,0),Vector3(.428,.004,.106),Color("050911"),VINYL)
	_batch("PlateShadows")
	_contact=get_child(-1)
	_contact.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _mat(w:float,d:float,col:=BLUE) -> void:
	_box(Vector3(0,.043,0),Vector3(w,.058,d),PAD,VINYL)
	for s in [-1.,1.]:
		_box(Vector3((w*.5-.11)*s,.074,0),Vector3(.072,.01,d-.145),col,ENAMEL,.25)
		for j in 3:
			_box(Vector3((w*.5-.239-.078*j)*s,.075,0),Vector3(.032,.01,d*.51-.115*j),col,ENAMEL,.3)

func _bench_top() -> void:
	_box(Vector3(0,.473,.0),Vector3(2.46,.132,.33),INK,.73)
	_box(Vector3(0,.542,.0),Vector3(2.417,.076,.526),MILK,ENAMEL)
	_box(Vector3(-.38,.647,0),Vector3(1.61,.182,.562),SCARLET,VINYL)
	_box(Vector3(.854,.647,0),Vector3(.77,.182,.562),SCARLET,VINYL)
	for s in [-1.,1.]:
		_box(Vector3(.86*s,.272,0),Vector3(.133,.34,.17),INOX,.74,.17)
		_box(Vector3(.86*s,.145,0),Vector3(.163,.114,.768),INOX,.78)
		for j in [-1.,1.]:
			_box(Vector3(.86*s,.137,.334*j),Vector3(.189,.132,.158),BLACK,VINYL)
			_box(Vector3(.0,.685,.283*j),Vector3(2.396,.024,.018),CHALK,LINEN,.18)
		_bar(Vector3(s*.86,.18,0),Vector3(s*.59,.434,0),.077,IRON,.73)

func _roll_towel() -> void:
	space*=_place(-.77,.0,.13,.845)
	space*=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3.ZERO)
	for j in 2:
		var at:=Vector3(.223*j,-.296,.0)
		_drum(at,.113,.113,.592,14,MILK,LINEN)
		_drum(at+Vector3.UP*.057,.115,.115,.042,14,BLUE,LINEN)
		_drum(at+Vector3.UP*.516,.115,.115,.042,14,BLUE,LINEN)
		_drum(at+Vector3.UP*.593,.066,.064,.007,14,TRIM,LINEN)

func _bench_press() -> void:
	var station:=space
	space*=_place(0,.435)
	_bench_top()
	space=station*_place(0,-.36)
	for s in [-1.,1.]:
		var x:float=.843*s
		_box(Vector3(x,.142,.0),Vector3(.155,.124,.835),IRON,.73)
		_box(Vector3(x,1.031,.0),Vector3(.141,1.844,.164),INOX,.59,.15)
		_box(Vector3(x,1.909,.0),Vector3(.16,.172,.19),INK,.67)
		_bar(Vector3(x,.745,0),Vector3(x,.198,.357),.08,STEEL,.6)
		_box(Vector3(x,1.376,.21),Vector3(.161,.122,.416),SCARLET,.72)
		_box(Vector3(x,1.482,.37),Vector3(.161,.22,.09),SCARLET,.72)
		for j in 8:
			_box(Vector3(x,.834+.14*j,.085),Vector3(.048,.067,.01),BLACK)
	space*=_place(0,.225,0,1.496)
	_sleeve(-1.388,.048,2.776,10,INOX,.79,.23)
	for s in [-1.,1.]:
		_sleeve(s*1.033,.327,s*.139,16,BLUE,VINYL,.24)
		_sleeve(s*1.172,.32,s*.055,16,BLACK,VINYL)
		_sleeve(s*1.23,.144,s*.056,12,INOX,.8,.2)

func _cable_machine(s:float) -> void:
	var station:=space
	var x:=s*.53
	for k in [-1.,1.]:
		_box(Vector3(x+k*.47,.16,0),Vector3(.172,.146,1.52),INK,.62)
		_box(Vector3(x+k*.47,1.59,-.44),Vector3(.151,2.884,.148),INOX,.72,.18)
		_box(Vector3(x+k*.47,1.59,-.35),Vector3(.063,2.81,.036),SCARLET,.54)
		_bar(Vector3(x+k*.47,2.27,-.44),Vector3(x+k*.47,2.934,.56),.094,STEEL,.66)
		_box(Vector3(x+k*.237,1.53,-.32),Vector3(.043,2.76,.041),INOX,.8)
		_bar(Vector3(x+.46*k,2.91,.532),Vector3(x+.46*k,2.82,.774),.073,BLACK,.65)
	_box(Vector3(x,2.977,-.112),Vector3(1.132,.133,1.24),INK,.76)
	_box(Vector3(x,2.95,.51),Vector3(1.2,.19,.09),SCARLET,.47)
	_box(Vector3(x,2.952,.568),Vector3(.788,.058,.016),MILK,ENAMEL,.38)
	for j in 10:
		_box(Vector3(x,.288+j*.119,-.27),Vector3(.728,.094,.406),INK,.63)
		_box(Vector3(x-.18,.291+j*.119,-.061),Vector3(.144,.038,.026),GLOW,ENAMEL,.31)
		_box(Vector3(x,.285+j*.119,-.046),Vector3(.049,.052,.081),SCARLET if j==3 else STEEL,.68)
	_box(Vector3(x,1.966,-.285),Vector3(.044,1.46,.046),BLACK,VINYL)
	_box(Vector3(x,2.45,.36),Vector3(.047,.844,.046),INK,.66)
	_box(Vector3(x,2.03,.36),Vector3(1.1,.081,.082),INOX,.74,.2)
	for k in [-1.,1.]:
		_bar(Vector3(x+.516*k,2.042,.36),Vector3(x+.94*k,1.86,.36),.086,BLACK,.53)
	space=station*_place(x,.448,0,.14)
	_box(Vector3(0,.22,0),Vector3(.123,.4,.547),STEEL,.6)
	_box(Vector3(0,.48,0),Vector3(.66,.16,.63),SCARLET,VINYL)
	_box(Vector3(0,.4,0),Vector3(.66,.05,.63),MILK,VINYL)

func _dumbbell_rack() -> void:
	var rack:=space
	for s in [-1.,1.]:
		_box(Vector3(1.28*s,.14,0),Vector3(.146,.13,.943),INK,.73)
		_bar(Vector3(1.28*s,.157,.34),Vector3(1.28*s,1.,-.182),.117,INOX,.72)
		_bar(Vector3(1.28*s,.152,-.34),Vector3(1.28*s,.89,-.178),.109,STEEL,.74)
	for i in 2:
		var y:=.395+i*.46
		var z:=.203-i*.411
		_box(Vector3(0,y,z),Vector3(2.927,.084,.388),INK,.74)
		_box(Vector3(0,y,z+.2),Vector3(2.876,.065,.023),SCARLET,.69)
		for j in 5:
			var r:=.144-.047*i
			space=rack*_place((j-2)*.55,z,0,y+.046+r)
			_sleeve(-.233,.028,.466,6,INOX,.8,.16)
			for s in [-1.,1.]:
				_sleeve(s*.123,r,s*.109,6,IRON,VINYL)
				_sleeve(s*.181,r+.005,s*.027,6,BLUE if i==0 else SCARLET,VINYL,.4)
				_sleeve(s*.235,r*.49,s*.009,6,INOX,.77,.28)
		space=rack

# Horizontal cylinders are extruded outwards from each collar. Cap both
# faces so rotating a pickup in the hand never exposes missing plates.
func _sleeve(x:float,r:float,w:float,edges:int,c:Color,finish:float,emission:=0.) -> void:
	var prev:=space
	space*=Transform3D(Basis(Vector3.BACK,-signf(w)*PI*.5),Vector3(x,0,0))
	_drum(Vector3.ZERO,r,r,absf(w),edges,c,finish,emission)
	for i in edges:
		var a:=_spoke(TAU*i/edges,r)
		var b:=_spoke(TAU*(i+1)/edges,r)
		_quad(Vector3.ZERO,a,b,b,c,finish,emission)
	space=prev

func _heavy_bar() -> void:
	space=Transform3D.IDENTITY
	_sleeve(-1.584,.052,3.168,12,INOX,.74,.43)
	for s in [-1.,1.]:
		_sleeve(.128*s,.058,.457*s,12,IRON,.69)
		for j in 7:
			_sleeve((.153+j*.066)*s,.06,.013*s,10,INOX,.69)
		_sleeve(.778*s,.102,.112*s,12,BRASS,.7,.39)
		for j in 4:
			var x:float=.893+j*.134
			var r:float=.33 if j<3 else .276
			_sleeve(x*s,r,.127*s,18,SCARLET if j in [0,3] else INK,VINYL,.17)
			_sleeve((x+.038)*s,r+.006,.03*s,18,GLOW if j in [0,3] else INOX,ENAMEL,.58)
		_sleeve(1.426*s,.189,.039*s,16,INOX,.84)
		_sleeve(1.467*s,.125,.069*s,12,BRASS,.68,.55)
		_sleeve(1.54*s,.084,.089*s,10,BLACK,.72)
		_sleeve(1.627*s,.055,.018*s,10,GLOW,.77,.67)
		for i in 6:
			var base:=space
			var a:=i*TAU/6.
			space.origin=Vector3(0,cos(a)*.231,sin(a)*.231)
			_sleeve(1.413*s,.022,.018*s,6,BRASS,.8,.31)
			space=base

func _lighting_rails() -> void:
	for s in [-1.,1.]:
		_box(Vector3(.303,1.47,s*2.35),Vector3(.054,2.19,.115),CYAN)
	for j in 6:
		_box(Vector3(4.+TILE_WIDTH*j,3.36,MIRROR_Z+.126),Vector3(3.285,.115,.06),CYAN)
	for j in 4:
		_box(Vector3(25.842,.625,j*4.277-6.42),Vector3(.103,.069,3.89),CYAN)
	for s in [-1.,1.]:
		for j in 6:
			_box(Vector3(3.077+j*3.982,.044,7.89 if s>0 else -7.17),Vector3(3.729,.037,.062),CYAN)
	_batch("LockdownRails")
	var rail:=get_child(-1) as MeshInstance3D
	rail.material_override=_strips
	rail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [3.76,13.,22.24]:
		for z in [-5.83,5.3]:
			_lights.append(_point(Vector3(x,3.35,z),CYAN,5.,10.42))
	_point(Vector3(-1.88,2.58,.63),GLOW,4.2,5.44)
