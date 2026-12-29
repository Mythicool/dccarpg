extends "res://scripts/speedbump.gd"

# The loose brace uses the same shutter and salvaged gym hardware as the
# redoubt. All four props have their origin on the floor and frontage at +Z.
const FONT=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
const LACQUER=Color("138379")
const DEEP=Color("0e4045")
const GOLD=Color("ffb536")
const CERAMIC=Color("fff1c6")
const RUST=Color("d06839")
const GLASS=Color("85dad4")
const CRANK=Vector3(-.17,.688,0)
const HUB=Vector3(-.91,.53,0)
const GEAR=Vector3(.93,.53,0)
const DECK=Vector3(.93,1.17,0)
const PITCH=.224
const GRIP=Vector3(.409,1.53,0)
const GRIP_SPAN=.347
const BALL=Vector3(0,-.068,.115)
const TO_RIDER=Basis(Vector3.UP,-PI*.5)
var _kind:=""
var _crank:MeshInstance3D
var _wheel:MeshInstance3D
var _gear:MeshInstance3D
var _drink:MeshInstance3D
var _liquid:=ShaderMaterial.new()
var _pedals:Array[MeshInstance3D]=[]
var _tools:MeshInstance3D
var _bench_body:MeshInstance3D
var _ash:MultiMeshInstance3D

func setup(kind:String="bike") -> void:
	if not _kind.is_empty(): return
	_kind=kind
	rng.seed=33034
	material.shader=STONE
	set_process(false)
	match kind:
		"bike":
			_frame()
			_mixer()
			for x in [-.94,.94]:
				space=_place(x,-.674,-.055*x)
				_case()
			_batch("PedalStill")
			_gearwork()
			pedal(0.)
		"table":
			_bench()
			_batch("AlchemyTable")
			_bench_body=get_child(-1)
			_distillery()
			_batch("Glassware")
			_tools=get_child(-1)
		"banner":
			_sign()
			_batch("RevUpStandard")
		"brace":
			_salvage()
			_batch("RedoubtBrace")
		_:
			push_error("Unknown workshop prop '%s'"%kind)

# Drives are functions of elapsed time, including after a checkpoint reset.
# The platforms stay level at opposite ends of the moving crank arms.
func pedal(t:float) -> void:
	if not _crank: return
	var angle:=.83-maxf(0.,t)*TAU*1.32
	_crank.rotation.z=angle
	_wheel.rotation.z=angle*2.
	_gear.rotation.z=angle*3.
	for i in 2:
		_pedals[i].position=CRANK+Vector3(PITCH*cos(angle),PITCH*sin(angle),.32)*(2*i-1)
	_drink.visible=t>0.
	_drink.rotation.y=angle*3.4
	_drink.scale.y=1.+.053*sin(angle*3.)
	_liquid.set_shader_parameter("pink",smoothstep(.085,2.25,t))

# Call after the character's regular pose. The hips rock under load and the
# two leg chains solve to the treads, with no stretching of the limb meshes.
func mount(hero,t:float) -> void:
	if not _crank or hero.kind not in ["hero","carl_early"]: return
	pedal(t)
	hero.global_transform=global_transform*Transform3D(TO_RIDER.transposed(),Vector3.ZERO)
	var cycle:=_crank.rotation.z
	var sway:=sin(cycle)
	var pump:=cos(2.*cycle)
	var hip:=Vector3(.011*sway,1.318+.006*pump,-.448-.008*pump)
	hero.root.position=hip
	hero.root.rotation=Vector3.ZERO
	hero.body.rotation=Vector3(.537+.021*pump,-.032*sway,.034*sway)
	hero.head.rotation=Vector3(-.384-.018*pump,.027*sway,-.032*sway)
	var inverse:Basis=hero.body.basis.transposed()
	var hands:=inverse*(TO_RIDER*GRIP-hip)
	var axis:=inverse*Vector3.RIGHT
	if hero.kind=="carl_early":
		hero._grip_pole(hands-axis*GRIP_SPAN,hands+axis*GRIP_SPAN,axis)
	else:
		hero.rig.weapon.visible=false
	for i in 2:
		var side:=float(i*2-1)
		var suffix:="L" if i==0 else "R"
		var leg:Node3D=hero.rig["leg"+suffix]
		var shin:Node3D=hero.rig["shin"+suffix]
		# At +90 degrees yaw the rider's right foot reaches the near pedal.
		var contact:=TO_RIDER*(_pedals[1-i].position+Vector3.UP*.0235)
		var tilt:=Basis(Vector3.UP,.052*side)*Basis(Vector3.RIGHT,.078+.097*sway*side)
		hero._reach(leg,shin,contact-hip-tilt*BALL,.433,Vector3(.328*side,0,1.))
		hero.rig["foot"+suffix].basis=(leg.basis*shin.basis).transposed()*tilt
		hero.rig["cape"+suffix].rotation=Vector3(.489+.054*pump,-.153*side,.063*side)
		hero.rig["hem"+suffix].rotation=Vector3(-.318+.061*sway,-.105*side,.047*side)
		if hero.kind=="hero":
			hero._reach(hero.rig["arm"+suffix],hero.rig["elbow"+suffix],
				hands+axis*side*GRIP_SPAN,.369,Vector3(.46*side,-1,0))

# The host turns the cleared table onto its long edge for the blast.
func set_cover(active:bool) -> void:
	if not _tools: return
	_tools.visible=not active
	if not active: _reset_bench()

func _reset_bench() -> void:
	_bench_body.transform=Transform3D.IDENTITY
	if _ash: _ash.hide()

func _rock(t:float) -> Transform3D:
	var angle:=.192*sin(t*13.5)*exp(-3.85*t)*(1.-smoothstep(.9,1.2,t))
	var pivot:=Vector3(0,.8925 if angle>=0. else 1.0435,-.68)
	var tilt:=Basis(Vector3.RIGHT,angle)
	return Transform3D(tilt,pivot-tilt*pivot)

# Cover faces north, so local +Z points up and -Y is the sheltered side.
# Move the mesh around its lower rail, preserving the host's collision anchor.
func recover(t:float) -> void:
	if not _bench_body or _tools.visible: return
	if t>=1.2 or t<=0.:
		_reset_bench()
		return
	_bench_body.transform=_rock(t)
	if not _ash: _make_ash()
	_ash.visible=t<1.13
	if not _ash.visible: return
	# Loose cinders ride the moving lip until dislodged, then tumble in
	# independent ballistic arcs. No per-frame additions or random state.
	for i in _ash.multimesh.instance_count:
		var seed_angle:=i*2.4
		var delay:=.04+.023*(i%17)
		var u:=maxf(0.,t-delay)
		var scale_factor:=.078+.034*cos(seed_angle*2.)
		var v:=.976-.08*smoothstep(0.,delay,t)
		var start:=Vector3(.81*sin(seed_angle),v,.68+scale_factor*.19)
		var chip:=_rock(minf(delay,t))*start
		if u>0.:
			chip+=Vector3(.94*sin(seed_angle),-2.87-.38*cos(seed_angle),.48+.4*sin(i*.48))*u
			chip.z-=4.905*u*u
			# One small bounce on the tile floor. Fade by shrinking in place.
			if chip.z<-.625:
				var depth:=-.625-chip.z
				chip.z=-.625+.073*maxf(0.,depth*(2.-depth))
				scale_factor*=1.-smoothstep(.19,.84,depth)
		var spin:=Basis(Vector3.BACK,seed_angle)*Basis(Vector3.RIGHT,PI*.5+u*(12.+i%7))
		_ash.multimesh.set_instance_transform(i,Transform3D(spin*Basis.from_scale(Vector3(1.,1.,.67)*scale_factor),chip))

func _make_ash() -> void:
	var chips:=MultiMesh.new()
	chips.transform_format=MultiMesh.TRANSFORM_3D
	chips.use_colors=true
	chips.instance_count=26
	var flake:=CylinderMesh.new()
	flake.bottom_radius=.49
	flake.top_radius=.23
	flake.height=.35
	flake.radial_segments=5
	flake.rings=0
	var soot:=StandardMaterial3D.new()
	soot.vertex_color_use_as_albedo=true
	flake.material=soot
	chips.mesh=flake
	var colorset:=[Color("302834"),Color("d49d6c"),Color("594a41"),Color("ed6723")]
	for i in chips.instance_count: chips.set_instance_color(i,colorset[i%colorset.size()])
	_ash=MultiMeshInstance3D.new()
	_ash.name="LooseCinders"
	_ash.multimesh=chips
	add_child(_ash)

func _cap(at:Vector3,r:float,col:=BRASS) -> void:
	var old:=space
	space*=Transform3D(Basis(Vector3.RIGHT,PI*.5),at)
	_drum(Vector3.ZERO,r,r*.94,.022,6,col,.77,.21)
	space=old

func _rim(inner:float,outer:float,width:float,col:Color) -> void:
	# Annulus in the wheel's XY plane, showing the spokes from either side.
	var half:=Vector3.BACK*width*.5
	for i in 32:
		var a:=TAU*i/32.
		var b:=TAU*(i+1)/32.
		var u:=Vector3(cos(a),sin(a),0.)
		var v:=Vector3(cos(b),sin(b),0.)
		var p:=u*outer
		var q:=v*outer
		var r:=v*inner
		var s:=u*inner
		_quad(p+half,q+half,r+half,s+half,col,.59,.12)
		_quad(q-half,p-half,s-half,r-half,col,.59,.12)
		_quad(p-half,q-half,q+half,p+half,col,.59)
		_quad(s+half,r+half,r-half,s-half,col,.59)

func _frame() -> void:
	# Cross feet hold both axles above the floor. The fork on the right
	# goes directly up to the gearbox beneath the blender.
	for x in [HUB.x,GEAR.x]:
		_box(Vector3(x,.083,.042),Vector3(.175,.106,.727),STEEL_BLUE,.74)
		for side in [-1.,1.]:
			_box(Vector3(x,.067,.042+.329*side),Vector3(.201,.134,.147),RUBBER,VINYL)
			var z:float=.177*side
			_bar(Vector3(x,.127,z),Vector3(x,.531,z),.085,DEEP,.65)
			_box(Vector3(x,.157,z),Vector3(.112,.05,.127),BRASS,.64)
			var end:=Vector3(x,.531,z)
			_bar(end,CRANK+Vector3.BACK*z,.058,LACQUER,.31)
			if x<0.:
				_bar(end,Vector3(-.337,1.005,0),.056,LACQUER,.29)
			else:
				_bar(end,Vector3(.43,1.075,0),.069,LACQUER,.29)
				_bar(end,DECK+Vector3.BACK*z,.081,BRASS,.64)
		_cap(Vector3(x,.53,.221),.052)
	_bar(CRANK,Vector3(-.435,1.17,0),.081,LACQUER,.29)
	_bar(CRANK,Vector3(.424,1.032,0),.086,RUST,.31)
	_bar(Vector3(-.34,.934,0),Vector3(.433,1.02,0),.076,LACQUER,.31)
	# Contrasting enamel racing stripe helps separate the frame from the
	# rider's legs in the steep gameplay view.
	var seat_bar:=Vector3(-.34,.934,0)
	var fork:=Vector3(.433,1.02,0)
	for s in [-1.,1.]:
		var offset:=Vector3(.0,.013,.039*s)
		_bar(seat_bar.lerp(fork,.138)+offset,seat_bar.lerp(fork,.873)+offset,.022,GOLD,.48)
	for i in 3:
		var p:=CRANK.lerp(Vector3(.424,1.032,0),.48+i*.078)
		space=Transform3D(Basis(Vector3.BACK,.701),p)
		_box(Vector3.ZERO,Vector3(.025,.091,.092),CERAMIC,ENAMEL,.23)
	space=Transform3D.IDENTITY
	_bar(Vector3(-.408,1.078,0),Vector3(-.449,1.171,0),.065,CHROME,.74)
	_drum(Vector3(-.517,1.129,0),.118,.161,.076,12,RUBBER,VINYL)
	_drum(Vector3(-.517,1.201,0),.164,.146,.033,12,SCARLET,VINYL,.17)
	_box(Vector3(-.372,1.193,0),Vector3(.267,.069,.145),SCARLET,VINYL,.14)
	var stem:=GRIP+Vector3(.086,-.051,0)
	_bar(Vector3(.422,.933,0),stem,.08,CHROME,.75)
	_box(stem,Vector3(.091,.087,.481),CHROME,.73)
	for s in [-1.,1.]:
		_bar(stem+Vector3.BACK*.212*s,GRIP+Vector3.BACK*.256*s,.068,CHROME,.66)
		_box(GRIP+Vector3.BACK*GRIP_SPAN*s,Vector3(.07,.07,.196),RUBBER,VINYL)
		_box(GRIP+Vector3.BACK*.448*s,Vector3(.081,.081,.018),RUST,ENAMEL,.28)
		_box(GRIP+Vector3.BACK*.241*s,Vector3(.079,.079,.026),BRASS,.64,.19)
		# Belt from the chainring to a smaller cog on the back axle.
		_bar(CRANK+Vector3(0,.171*s,.11),HUB+Vector3(0,.086*s,.11),.024,IRON,.74)
		_bar(CRANK+Vector3(0,.171*s,-.11),GEAR+Vector3(0,.057*s,-.11),.024,IRON,.74)
	_box(Vector3(.937,1.147,0),Vector3(.611,.108,.478),DEEP,ENAMEL,.23)
	_box(Vector3(.937,1.205,0),Vector3(.586,.023,.442),GOLD,.6,.36)
	# Folded recipe tucked under the right stabilizer.
	space=_place(.872,.686,-.14,.012)
	_box(Vector3.ZERO,Vector3(.654,.019,.474),CERAMIC,LINEN,.11)
	_box(Vector3(0,.015,-.161),Vector3(.6,.008,.084),LACQUER,ENAMEL,.25)
	for i in 4:
		_box(Vector3(-.099,.015,-.046+i*.065),Vector3(.338-i*.019,.007,.018),WOOD,LINEN)
	_drum(Vector3(.192,.014,.044),.091,.094,.014,9,SCARLET,ENAMEL,.56)
	space=Transform3D.IDENTITY

func _case() -> void:
	# Two open cases, with raised screw threads around each jar neck.
	var base:=space
	_box(Vector3(0,.039,0),Vector3(.796,.078,.52),WOOD)
	for s in [-1.,1.]:
		for i in 2:
			_box(Vector3(0,.082+i*.101,.247*s),Vector3(.789,.091,.041),_jitter(OAK),.0,.15)
			_box(Vector3(.372*s,.09+i*.101,0),Vector3(.042,.096,.478),WOOD)
		_box(Vector3(.295*s,.121,.269),Vector3(.052,.228,.021),STEEL_BLUE,.68)
		_cap(Vector3(.295*s,.176,.277),.019)
		for i in 3:
			space=base*_place(.224*(i-1),.112*s,0.,.079)
			_drum(Vector3.ZERO,.093,.098,.204,10,GLASS,ENAMEL,.54)
			_drum(Vector3.UP*.204,.098,.077,.031,10,MILK,ENAMEL,.27)
			_drum(Vector3.UP*.233,.073,.073,.049,10,GLASS,ENAMEL,.31)
			_drum(Vector3.UP*.268,.092,.09,.027,10,MINT,ENAMEL,.88)
			_drum(Vector3.UP*.295,.061,.061,.003,10,DEEP,ENAMEL)
		space=base

func _mixer() -> void:
	space=_place(DECK.x,0,0,DECK.y)
	_drum(Vector3.UP*.046,.251,.208,.189,12,LACQUER,ENAMEL,.27)
	_drum(Vector3.UP*.063,.254,.248,.038,12,RUST,.68,.24)
	_cap(Vector3(0,.148,.223),.053,GOLD)
	_drum(Vector3.UP*.222,.218,.203,.068,12,BRASS,.66,.16)
	_drum(Vector3.UP*.282,.204,.165,.041,12,CHROME,.72,.17)
	# A fluted glass shell with clear faces, graduated marks and a pouring
	# handle. The spinning contents are a separate opaque, foamy mesh.
	for i in 12:
		var a:=TAU*i/12.
		var b:=a+.106
		_quad(_spoke(a,.158,.311),_spoke(a,.205,.822),_spoke(b,.205,.822),_spoke(b,.158,.311),GLASS,ENAMEL,.84)
	for i in 6:
		var y:=.395+.064*i
		var r:=.171+.0058*i
		_box(Vector3(0,y,r),Vector3(.105 if i%2==0 else .063,.014,.019),MINT,ENAMEL,.54)
	_bar(Vector3(.168,.395,0),Vector3(.315,.431,0),.05,GLASS)
	_bar(Vector3(.315,.431,0),Vector3(.336,.742,0),.058,GLASS)
	_bar(Vector3(.336,.742,0),Vector3(.192,.761,0),.057,GLASS)
	_drum(Vector3.UP*.8,.205,.211,.04,12,GLASS,ENAMEL,.34)
	_drum(Vector3.UP*.836,.224,.223,.064,12,DEEP,ENAMEL,.27)
	_drum(Vector3.UP*.897,.215,.18,.026,12,GOLD,.63,.66)
	_drum(Vector3.UP*.923,.081,.071,.042,10,MINT,ENAMEL,.72)
	space=Transform3D.IDENTITY

func _gearwork() -> void:
	# Spokes, rim stripe and a single brass counterweight on each wheel.
	for x in [HUB.x,GEAR.x]:
		_rim(.369,.424,.096,RUBBER if x<0. else RUST)
		_rim(.355,.369,.1,CHROME)
		_rim(.395,.413,.102,GOLD if x>0. else CERAMIC)
		for i in 12:
			var a:=TAU*i/12.
			var arm:=Vector3(cos(a),sin(a),0)
			_bar(arm*.045,arm*.362,.017 if x<0. else .044,CHROME if x<0. else DEEP,.68)
		_box(Vector3(0,.317,0),Vector3(.113,.079,.095),BRASS,.71,.32)
		_iron_axle(.352,.039,false)
		space=Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,0,-.122))
		_drum(Vector3.ZERO,.087,.087,.243,12,BRASS,.71,.16)
		_batch("SpokedWheel" if x<0. else "Flywheel")
		if x<0.:
			_wheel=get_child(-1)
			_wheel.position=HUB
		else:
			_gear=get_child(-1)
			_gear.position=GEAR
	_rim(.131,.168,.207,BRASS)
	_iron_axle(.467,.039,false)
	for i in 8:
		var a:=TAU*i/8.
		_bar(Vector3.ZERO,Vector3(cos(a),sin(a),0)*.136,.027,CHROME,.73)
	for side in [-1.,1.]:
		_box(Vector3(side*PITCH*.5,0,side*.219),Vector3(PITCH+.04,.053,.036),CHROME,.7,.18)
		_box(Vector3(side*PITCH,0,side*.271),Vector3(.039,.039,.127),BRASS,.65)
	_batch("ChainRing")
	_crank=get_child(-1)
	_crank.position=CRANK
	for i in 2:
		_box(Vector3.ZERO,Vector3(.145,.047,.186),RUBBER,VINYL)
		for side in [-1.,1.]:
			_box(Vector3(0,0,.093*side),Vector3(.124,.032,.012),GOLD,ENAMEL,.47)
		_batch("Tread%d"%i)
		_pedals.append(get_child(-1))
	for i in 3:
		space=_place(0,0,TAU*i/3.)
		_bar(Vector3.ZERO,Vector3(.152,.05,0),.024,CHROME,.71)
	space=Transform3D.IDENTITY
	# The blade remains visible in the empty carafe.
	_batch("Blades")
	var blades:=get_child(-1) as MeshInstance3D
	blades.position=DECK+Vector3.UP*.342
	_drum(Vector3.ZERO,.148,.176,.336,12,Color("ea7a43"),ENAMEL,.74)
	_drum(Vector3.UP*.334,.176,.179,.028,12,CERAMIC,ENAMEL,.55)
	for i in 17:
		var y:=rng.randf_range(.03,.406)
		var p:=_spoke(TAU*i/17.,.145+y*.083,y)
		_drum(p,.028,.018,.034,6,CERAMIC,ENAMEL,.64)
	_batch("Foam")
	_drink=get_child(-1)
	_drink.position=blades.position
	# A separate material keeps the churn visible beneath the glass. Use
	# the vertex color to keep cream caps and bubbles pale through the mix.
	_liquid.shader=Shader.new()
	_liquid.shader.code="""
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float pink = 0.0;
void fragment() {
	float foam = step(0.7, COLOR.g);
	vec3 liquid = mix(vec3(1.,.55,.17), vec3(1.,.21,.61), pink);
	float side = abs(dot(NORMAL,VIEW));
	vec3 lit = liquid * (.87+.25*side) + vec3(.28*pow(1.-side,3.));
	ALBEDO = mix(lit, vec3(1.,.95,.8+.2*pink), foam);
}
"""
	_drink.material_override=_liquid

func _bench() -> void:
	# Planked top, through-bolted metal collar, mortised feet and a heavy
	# stretcher that reads from the protected side of the overturned bench.
	for s in [-1.,1.]:
		var x:float=s*1.055
		for z in [-.426,.426]:
			_box(Vector3(x,.493,z),Vector3(.168,.932,.186),WOOD)
			_box(Vector3(x,.084,z),Vector3(.206,.168,.222),DEEP,.67)
			_box(Vector3(x,.158,z),Vector3(.211,.042,.226),BRASS,.65,.13)
			# Floor-facing box bottoms are normally omitted. They become
			# exposed when the host tips the table, so close each foot.
			var p:=Vector3(x-.103,0,z-.111)
			var u:=Vector3.RIGHT*.206
			var v:=Vector3.BACK*.222
			_quad(p,p+u,p+u+v,p+v,STEEL_BLUE,.69,.134)
		_box(Vector3(x,.254,0),Vector3(.155,.108,1.036),OAK)
		_box(Vector3(0,.826,s*.424),Vector3(2.281,.16,.176),WOOD)
		_box(Vector3(0,.813,s*.518),Vector3(2.29,.034,.02),GOLD,.63,.16)
		_bar(Vector3(x,.341,0),Vector3(.421*s,.899,0),.114,RUST,.32)
		_cap(Vector3(x,.812,.516),.049)
	_box(Vector3(0,.25,0),Vector3(2.39,.148,.145),WOOD)
	# A mortise collar and a matching alchemy seal on the underside make
	# the intact workbench recognizable when it is serving as cover.
	for s in [-1.,1.]:
		_box(Vector3(s*.832,.25,0),Vector3(.106,.167,.168),BRASS,.71,.14)
		_box(Vector3(s*.832,.25,0),Vector3(.052,.174,.177),DEEP,.66,.25)
	space=Transform3D(Basis(Vector3.RIGHT,PI),Vector3(0,.186,0))
	_drum(Vector3.ZERO,.177,.186,.042,16,BRASS,.69,.22)
	_drum(Vector3.UP*.042,.159,.159,.008,16,DEEP,ENAMEL,.19)
	for i in 3:
		var a:=i*TAU/3.-PI*.5
		var tip:=_spoke(a,.123,.053)
		_bar(tip,_spoke(a+TAU/3.,.123,.053),.021,GOLD,.63)
		_drum(tip,.024,.022,.015,8,MINT,ENAMEL,.45)
	space=Transform3D.IDENTITY
	for i in 6:
		var z:float=.215*(i-2.5)
		_box(Vector3(0,.958,z),Vector3(2.608,.138,.206),_jitter(Color("af7041"),.174),.0,.13)
		for j in 4:
			var v:=Vector3(.51*(j-1.5),1.028,z+rng.randf_range(-.078,.078))
			_box(v,Vector3(rng.randf_range(.11,.346),.005,.009),WOOD)
	for s in [-1.,1.]:
		_box(Vector3(0,.968,s*.645),Vector3(2.667,.151,.07),DEEP,.61,.26)
		_box(Vector3(s*1.297,.968,0),Vector3(.073,.151,1.3),DEEP,.61,.26)
		for j in 7:
			_drum(Vector3(.412*(j-3),1.043,s*.642),.026,.026,.017,6,GOLD,.61,.34)
		_box(Vector3(s*1.061,1.034,0),Vector3(.128,.019,1.264),BRASS,.68,.17)
	# Central inlaid transmutation circles aid recognition in both poses.
	_drum(Vector3.UP*1.025,.528,.532,.016,32,DEEP,ENAMEL,.24)
	_ring(.463,.49,1.044,40,.047,GOLD,.64,.52)
	_ring(.277,.299,1.044,40,.047,MINT,.51,.42)
	for i in 3:
		var a:=TAU*i/3.-PI*.5
		var p:=_spoke(a,.422,1.046)
		_bar(p,_spoke(a+TAU/3.,.422,1.046),.038,BRASS,.59)
		_drum(p,.058,.052,.018,10,CERAMIC,ENAMEL,.35)
	_drum(Vector3.UP*1.042,.104,.048,.044,8,GLASS,ENAMEL,.52)

func _flask(p:Vector3,r:float,h:float,tint:Color) -> void:
	_drum(p,.74*r,r,.37*h,10,tint,ENAMEL,.36)
	_drum(p+Vector3.UP*.37*h,r,r*.87,h*.09,10,tint,ENAMEL,.53)
	_drum(p+Vector3.UP*.46*h,r*.88,r*.41,h*.19,10,GLASS,ENAMEL,.29)
	_drum(p+Vector3.UP*.65*h,r*.41,r*.41,h*.18,10,GLASS,ENAMEL,.24)
	_drum(p+Vector3.UP*.819*h,r*.51,r*.51,h*.08,10,MINT,ENAMEL,.34)
	_drum(p+Vector3.UP*.891*h,r*.34,r*.37,h*.109,8,OAK)

func _distillery() -> void:
	for i in 4:
		var c:Color=[LACQUER,SCARLET,GLASS,GOLD][i]
		_flask(Vector3(.697+.264*(i%2),1.044,-.35+.29*floori(i/2.)),.119,.517-i*.058,c)
	# An upright retort, water jacket and descending copper condenser.
	_drum(Vector3(-.842,1.043,-.277),.231,.217,.069,12,DEEP,.57)
	_drum(Vector3(-.842,1.111,-.277),.184,.168,.057,12,GOLD,ENAMEL,.81)
	_flask(Vector3(-.842,1.166,-.277),.184,.496,RUST)
	_flask(Vector3(-.799,1.044,.331),.142,.248,LACQUER)
	var tip:=Vector3(-.842,1.643,-.277)
	for i in 29:
		var a:=TAU*i/12.
		var v:=Vector3(-.824+.067*sin(a),1.562-i*.006+.059*cos(a),-.18+i*.017)
		_bar(tip,v,.033,BRASS,.77)
		tip=v
	_bar(tip,Vector3(-.799,1.282,.331),.037,BRASS,.68)
	# Flat copper balance and a tiny set of nested weights.
	_drum(Vector3(.792,1.042,.323),.209,.176,.048,16,BRASS,.64)
	for i in 3:
		var p:=_spoke(i*TAU/3.,.082)+Vector3(.792,1.09,.323)
		_drum(p,.066,.051,.063+i*.027,8,STEEL_BLUE,.62)
		_drum(p+Vector3.UP*(.063+i*.027),.035,.033,.028,8,BRASS,.77,.24)

func _cloth_point(x:float,y:float) -> Vector3:
	var wave:=sin(x*8.4+.57*y)*.045+sin(x*17.-y)*.016
	var sag:=.132*(1.-x*x)
	return Vector3(x,y-sag,.024+wave)

func _sign() -> void:
	for s in [-1.,1.]:
		var x:float=1.1*s
		_drum(Vector3(x,0,0),.241,.206,.096,12,DEEP,.67)
		_drum(Vector3(x,.096,0),.189,.107,.131,12,BRASS,.68,.24)
		_drum(Vector3(x,.218,0),.061,.061,2.369,10,RUST,.68,.21)
		for y in [.249,.67,1.978,2.495]:
			_drum(Vector3(x,y,0),.092,.085,.094,10,DEEP,.68,.44)
			_drum(Vector3(x,y+.09,0),.093,.091,.031,10,GOLD,.65,.28)
		_drum(Vector3(x,2.615,0),.085,.126,.067,8,GOLD,.65,.29)
		_drum(Vector3(x,2.682,0),.126,.009,.159,8,GOLD,.65,.29)
	_box(Vector3(0,2.553,0),Vector3(2.589,.069,.068),BRASS,.68,.19)
	# Slightly scalloped cloth with a swallowtail cut, stitched trim and
	# the same orange double chevron as the room's ceramic jugs.
	var rows:=[.0,.065,.149,.204,.308,1.466,1.514,1.649,1.72,1.774]
	var shades:=[GOLD,DEEP,RUST,GOLD,LACQUER,GOLD,RUST,DEEP,GOLD]
	for i in 36:
		var a:float=(i-18)*.055
		var b:float=a+.055
		for j in rows.size()-1:
			var lo:float=rows[j]+.772
			var hi:float=rows[j+1]+.772
			var cut_a:=.414*(.5-absf(a))
			var cut_b:=.414*(.5-absf(b))
			var c:Color=GOLD if i==0 or i==35 else shades[j]
			var dy0:=1.-smoothstep(.96,1.6,lo)
			var dy1:=1.-smoothstep(.96,1.6,hi)
			_quad(_cloth_point(a,lo+dy0*cut_a),_cloth_point(b,lo+dy0*cut_b),
				_cloth_point(b,hi+dy1*cut_b),_cloth_point(a,hi+dy1*cut_a),c,LINEN,.29)
		if i%3==0:
			_bar(_cloth_point(a,2.496),Vector3(a,2.551,0),.052,CERAMIC,.4)
	for i in 2:
		for s in [-1.,1.]:
			var p:=Vector3(0,1.56-i*.19,.1)
			var q:=p+Vector3(.399*s,-.137,0)
			var drop:=Vector3.DOWN*.105
			_quad(p,q,q+drop,p+drop,GOLD,ENAMEL,.5)
	var label:=_print_panel("REV-UP",Vector3(0,1.91,.104),.517,CERAMIC)
	label.font=FONT

func _salvage() -> void:
	for s in [-1.,1.]:
		var x:float=1.038*s
		_box(Vector3(x,.072,0),Vector3(.212,.144,.976),STEEL_BLUE,.68,.17)
		_box(Vector3(x,.67,.222),Vector3(.162,1.1,.145),CHROME,.74,.19)
		_bar(Vector3(x,.135,-.404),Vector3(x,1.089,.207),.118,STEEL_BLUE,.71)
		_box(Vector3(x,.237,.211),Vector3(.251,.214,.233),RUBBER,.61)
		_box(Vector3(x,.345,.211),Vector3(.241,.038,.228),BRASS,.66)
		for i in 4:
			_box(Vector3(x,.472+i*.178,.291),Vector3(.041,.079,.018),OIL)
	for i in 5:
		var h:=.204+i*.215
		var span:=2.41+rng.randf_range(-.093,.09)
		var wood:=_jitter(OAK,.15)
		_box(Vector3(0,h,.08),Vector3(span,.207,.135),wood,.0,.11)
		for s in [-1.,1.]:
			# Unequal exposed end grain where the wooden braces snapped.
			for j in 4:
				var p:=Vector3(s*span*.5,h-.103+.052*j,.147)
				var q:=p+Vector3.UP*.052
				var tip:=p+Vector3(s*rng.randf_range(.031,.134),.021,-.058)
				var off:=Vector3.FORWARD*.134
				_quad(p,tip,q,q,wood.lightened(.21))
				_quad(p,p+off,tip,tip,wood)
				_quad(q,tip,q+off,q+off,wood)
				_quad(q+off,tip,p+off,p+off,WOOD)
	space=_place(0,.242,0.,.659)
	_shutter()
	space=_place(0,.222,0.,1.219)
	_iron_axle(.365,.043)
	space=Transform3D.IDENTITY
	_box(Vector3(0,1.197,.144),Vector3(2.43,.076,.289),RUBBER,VINYL)
	_box(Vector3(0,1.243,.137),Vector3(2.424,.024,.229),CHROME,.68,.14)
	for s in [-1.,1.]:
		_drum(Vector3(s*1.038,1.255,.146),.097,.094,.066,8,BRASS,.73,.21)
