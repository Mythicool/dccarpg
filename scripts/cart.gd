extends Node3D
## The workshop cart points east. Gameplay owns its position and visibility.
const START := Vector3(17.5, 0, -3.3)
const GATE := Vector3(23.82, 0, 0)
const WHEEL := .365
const INK := Color("1d1820")
const IRON := Color("47505c")
const STEEL := Color("a0aab0")
const RUST := Color("9c492d")
const BRASS := Color("e4a44b")
const PIN := Color("ffda82")
const TUSK := Color("f0d6a2")
const WOOD := Color("90512c")
const OAK := Color("bc7339")
const ROPE := Color("e1b679")
const RED := Color("983828")
const EYE := Color("ff6422")
const MAGIC := Color("bfff56")
const SIDES := [-1.0, 1.0]

var cart: Node3D
var _body := Node3D.new()
var _loadout: MeshInstance3D
var _axles: Array[Node3D] = []
var _leaves: Array[Node3D] = []
var _previous_x := START.x
var _opened := false
var _material := ShaderMaterial.new()
var _mesh := SurfaceTool.new()
var _origin := Vector3.ZERO

func setup() -> void:
	if cart:
		return
	_material.shader = preload("res://scripts/stone.gdshader")
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	cart = Node3D.new()
	cart.name = "BarrelCart"
	add_child(cart)
	cart.position = START
	cart.add_child(_body)
	_frame()
	for x in SIDES:
		for z in SIDES:
			_barrel(Vector3(.425*x, .56, .407*z))
	_finish(_body, "Roped barrels")
	_wheels()
	_contact_shade()
	_salvage()
	_loadout = _finish(_body, "Workshop salvage")
	_loadout.hide()
	_gate()

func set_loaded(loaded := true) -> void:
	_loadout.visible = loaded

func open_door() -> void:
	if _opened:
		return
	_opened = true
	var swing := create_tween().set_parallel()
	for i in 2:
		var angle: float = -SIDES[i] * deg_to_rad(99)
		swing.tween_property(_leaves[i], "rotation:y", angle, .28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).set_delay(i*.015)
		swing.tween_property(_leaves[i], "rotation:y", angle*.95, .17).set_trans(Tween.TRANS_SINE).set_delay(.28+i*.015)

func _process(_delta: float) -> void:
	if cart:
		var dx := cart.position.x - _previous_x
		_previous_x = cart.position.x
		var rear := _rise(-.63)
		var front := _rise(.63)
		_body.rotation.z = atan2(front-rear,1.26)
		_body.position.y = (front+rear)*.5 + WHEEL*(1.-cos(_body.rotation.z))
		for axle in _axles:
			axle.rotation.z -= dx/WHEEL

func _rise(offset:float) -> float:
	var x := cart.position.x + offset - GATE.x
	return .70 * clampf((x+1.78)/1.78,0.,1.) * (1.-smoothstep(1.44,2.25,absf(cart.position.z)))

# One surface per moving part. UV channels match the workshop's metal and glow.
func _finish(parent: Node3D, label: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = _mesh.commit()
	part.material_override = _material
	parent.add_child(part)
	part.position = _origin
	_origin = Vector3.ZERO
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	return part

func _face(a:Vector3, b:Vector3, c:Vector3, d:Vector3, tint:Color, metal:=0., glow:=0.) -> void:
	_mesh.set_color(tint)
	_mesh.set_uv(Vector2(metal, glow))
	_mesh.set_normal((b-a).cross(c-a).normalized())
	for v:Vector3 in [a,c,b]:
		_mesh.add_vertex(v-_origin)
	if c != d:
		for v:Vector3 in [a,d,c]:
			_mesh.add_vertex(v-_origin)

func _box(p:Vector3, size:Vector3, col:Color, metal:=0., rot:=Basis.IDENTITY, glow:=0.) -> void:
	var x := rot.x * (size.x*.5)
	var y := rot.y * (size.y*.5)
	var z := rot.z * (size.z*.5)
	for i in 3:
		_face(p+x-y-z,p+x+y-z,p+x+y+z,p+x-y+z,col,metal,glow)
		_face(p-x-y-z,p-x-y+z,p-x+y+z,p-x+y-z,col,metal,glow)
		var tmp := x
		x = y
		y = z
		z = tmp

func _bar(a:Vector3, b:Vector3, width:float, col:Color, metal:=0.) -> void:
	_box((a+b)*.5,Vector3(width,a.distance_to(b),width),col,metal,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func _rim(angle:float, radius:float) -> Vector3:
	return Vector3(cos(angle)*radius,0,sin(angle)*radius)

# Revolve about any axis. A nonzero bore makes an open hoop.
func _turn(a:Vector3, b:Vector3, r:float, top:float, col:Color, metal:=0., n:=12, bore:=0., glow:=0.) -> void:
	var rot := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	for i in n:
		var u := rot * _rim(TAU*i/n,1.)
		var v := rot * _rim(TAU*(i+1)/n,1.)
		if top>0:
			_face(a+u*r,b+u*top,b+v*top,a+v*r,col,metal,glow)
			_face(b+u*top,b+v*bore,b+v*top,b+v*top,col,metal,glow)
		else:
			_face(a+u*r,b,a+v*r,a+v*r,col,metal,glow)
		_face(a+u*r,a+v*r,a+v*bore,a+v*bore,col,metal,glow)
		if bore>0:
			_face(b+u*top,b+u*bore,b+v*bore,b+v*bore,col,metal,glow)
			_face(a+u*r,a+v*bore,a+u*bore,a+u*bore,col,metal,glow)
			_face(a+v*bore,b+v*bore,b+u*bore,a+u*bore,col,metal,glow)

func _frame() -> void:
	for i in 9:
		_box(Vector3((i-4)*.219,.51,0),Vector3(.213,.1,1.72),WOOD.lightened(.04*(i%3)))
	for s in SIDES:
		var handle := Vector3(-1.72,.88,s*.63)
		_bar(Vector3(-.64,.38,s*.63),handle,.104,WOOD)
		_turn(handle, handle+Vector3(.37,-.17,0),.073,.069,INK,.12,8)
		for i in 4:
			var at := handle+Vector3(.088,-.041,0)*i+Vector3(.012,-.006,0)
			_turn(at,at+Vector3(.026,-.012,0),.078,.078,ROPE,0.,8)
		_box(Vector3(0,.41,s*.61),Vector3(2.02,.13,.16),WOOD)
		_box(Vector3(0,.61,s*.834),Vector3(2.,.18,.093),RED)
		_box(Vector3(.951*s,.63,0),Vector3(.103,.18,1.7),OAK)
		_box(Vector3(0,.706,s*.834),Vector3(2.,.039,.098),BRASS,.6)
		for side in SIDES:
			var p := Vector3(.915*side,0,s*.822)
			_box(p+Vector3.UP*.782,Vector3(.134,.68,.121),WOOD)
			for h in [.59,1.11]:
				_box(p+Vector3.UP*h,Vector3(.161,.115,.152),IRON,.7)
				_box(p+Vector3(0,h,.079*s),Vector3(.059,.059,.04),PIN,.6)
			for h in [.924,.985,1.046]:
				_turn(p+Vector3.UP*h,p+Vector3.UP*(h+.044),.106,.106,ROPE,0.,8)
		for h in [.957,1.023]:
			_turn(Vector3(-.92,h,.883*s),Vector3(.92,h,.883*s),.03,.03,ROPE,0.,7)
			_turn(Vector3(.985*s,h,-.84),Vector3(.985*s,h,.84),.03,.03,ROPE,0.,7)

func _wheels() -> void:
	var axis := Vector3.BACK
	_turn(-axis,axis,.067,.067,INK,.6)
	for s in SIDES:
		var p:Vector3 = axis*s*.983
		for i in 5:
			_box(p,Vector3(.053,.65,.055),OAK,0.,Basis(axis,i*PI/5))
		_turn(p-axis*.068,p+axis*.068,.346,.346,WOOD,0.,20,.266)
		_turn(p-axis*.059,p+axis*.059,WHEEL,WHEEL,IRON,.8,20,.338)
		_turn(p-axis*.071,p+axis*.071,.305,.305,BRASS,.65,20,.283)
		_turn(p-axis*.094,p+axis*.094,.136,.136,IRON,.64)
		_turn(p-axis*.121,p+axis*.121,.086,.086,BRASS,.65,8)
	var wheels := _finish(_body,"Rear axle")
	wheels.position = Vector3(-.63,WHEEL,0)
	var front := wheels.duplicate() as MeshInstance3D
	front.name = "Front axle"
	_body.add_child(front)
	front.position.x = .63
	_axles.assign([wheels,front])

func _contact_shade() -> void:
	# The forge lights are unshadowed. Feathered contact at the tyres and bed
	# keeps the wheel silhouettes planted even directly under the orange light.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	var patches := [Vector3(0,.069,0)]
	for x in SIDES:
		for z in SIDES:
			patches.append(Vector3(.63*x,.072,.983*z))
	for p:Vector3 in patches:
		var bed := p.x == 0.
		var radius := Vector3(1.6,0,1.41) if bed else Vector3(.372,0,.234)
		for i in 18:
			st.set_color(Color(.019,.009,.014,.78 if bed else .91))
			st.add_vertex(p)
			st.set_color(Color(.019,.009,.014,0.))
			st.add_vertex(p+radius*_rim(i*TAU/18.,1.))
			st.add_vertex(p+radius*_rim((i+1)*TAU/18.,1.))
	var shadow := MeshInstance3D.new()
	shadow.name = "Wheel contact"
	shadow.mesh = st.commit()
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body.add_child(shadow)

func _barrel(p:Vector3) -> void:
	const N := 16
	var mid := p+Vector3.UP*.462
	var lip := p+Vector3.UP*.941
	_turn(p,mid,.334,.394,INK,0.,N)
	_turn(mid,lip,.394,.333,INK,0.,N,.298)
	for i in N:
		var u := _rim(TAU*i/N+.013,1.)
		var v := _rim(TAU*(i+1)/N-.013,1.)
		var tint := OAK.lerp(WOOD,((i*7)%11)*.086)
		_face(p+u*.344,mid+u*.405,mid+v*.405,p+v*.344,tint)
		_face(mid+u*.405,lip+u*.344,lip+v*.344,mid+v*.405,tint)
		_face(lip+u*.344,lip+u*.298,lip+v*.298,lip+v*.344,tint.lightened(.19))
	for band in [[.116,.376],[.473,.418],[.848,.374]]:
		var at:Vector3 = p+Vector3.UP*band[0]
		_turn(at-Vector3.UP*.041,at+Vector3.UP*.041,band[1],band[1],IRON,.76,N,band[1]-.03)
		for i in 8:
			_box(at+_rim(i*PI/4,band[1]),Vector3.ONE*.038,BRASS,.7,Basis(Vector3.UP,-i*PI/4))
	_turn(lip,lip+Vector3.UP*.024,.35,.35,BRASS,.58,N,.297)
	# Branded staves face outwards on both visible rows.
	for j in 3:
		for angle in [0.0,PI*.5]:
			var rot := Basis(Vector3.UP,-angle-(j-1)*.393)
			for s in SIDES:
				_box(p+rot*Vector3(.389,.678,0),Vector3(.024,.21,.034),INK,0.,rot*Basis(Vector3.RIGHT,.54*s))

func _salvage() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1704
	for x in SIDES:
		for z in SIDES:
			var p := Vector3(x*.425,1.478,z*.407)
			_turn(p-Vector3.UP*.09,p,.288,.294,IRON,.41)
			for i in 15:
				var angle := rng.randf_range(-PI,PI)
				var at := p+_rim(angle,rng.randf_range(.04,.22))+Vector3.UP*rng.randf_range(.01,.11)
				var rot := Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,rng.randf_range(-1.1,1.1))
				_box(at,Vector3(.065,.067,rng.randf_range(.15,.29)),[STEEL,RUST,IRON,BRASS][i%4],.67,rot)
			var pos := p+Vector3(-.078,.137,-.064)
			var axle := Vector3(.21*x,1,.57*z).normalized()
			_turn(pos-axle*.031,pos+axle*.031,.137,.137,BRASS,.68,12,.066)
			for i in 8:
				var rot := Basis(Quaternion(Vector3.UP,axle))*Basis(Vector3.UP,i*PI/4)
				_box(pos+rot.x*.141,Vector3(.068,.058,.052),BRASS,.66,rot)
	# A stylized clump of Hobgoblin Pus and the conspicuous magical token.
	var blob := Vector3(.53,1.57,.487)
	for i in 5:
		var p := blob+_rim(i*TAU/5,.105)
		_turn(p-Vector3.UP*.05,p+Vector3.UP*.053,.093,.106,Color("8bb83f"),0.,7,0.,.36)
		_turn(p+Vector3.UP*.053,p+Vector3.UP*.123,.106,.045,MAGIC,0.,7,0.,.56)
	var stick := blob+Vector3.UP*.183
	_box(stick,Vector3(.154,.257,.096),Color("59285b"),.32)
	_box(stick+Vector3.UP*.094,Vector3(.168,.046,.107),PIN,.6)
	_box(stick+Vector3.UP*.151,Vector3(.14,.069,.087),MAGIC,0.,Basis.IDENTITY,1.4)

# The workshop has a continuous knee-high cutaway wall. Bridge its cap and
# keep the lintel open to the overhead camera as the cart crosses the sill.
func _gate() -> void:
	_origin = GATE
	var incline := Basis(Vector3.BACK,atan2(.70,1.78))
	var ramp := GATE+Vector3(-.89,.35,0)
	_box(ramp-incline.y*.065,Vector3(1.92,.12,3.17),INK,.45,incline)
	for j in 9:
		var at := ramp+incline.x*(j-4)*.212
		_box(at,Vector3(.20,.045,3.14),WOOD.darkened(.24+.042*(j%3)),0.,incline)
	_box(GATE+Vector3(1.06,.675,0),Vector3(2.14,.05,3.21),INK,.32)
	for i in 7:
		_box(GATE+Vector3(.16+i*.29,.705,0),Vector3(.276,.02,3.09),IRON.darkened(.3+i*.088),.44)
	for s in SIDES:
		for z in [.99,1.49]:
			_box(ramp+Vector3(0,.027,z*s),Vector3(1.92,.042,.105),IRON,.76,incline)
			for j in 5:
				_box(ramp+incline.x*(j-2)*.424+Vector3(0,.055,z*s),Vector3(.049,.028,.049),BRASS,.71,incline)
		var post := GATE+Vector3(.19,0,1.958*s)
		for i in 6:
			_box(post+Vector3.UP*(.873+.42*i),Vector3(.93,.396,.683),Color("706465").darkened(.10*(i%3)))
		for y in [.818,2.777,3.19]:
			_box(post+Vector3.UP*y,Vector3(1.04,.21,.8),IRON,.68)
			_box(post+Vector3.UP*(y+.012),Vector3(1.062,.061,.824),BRASS,.63)
		_box(post+Vector3.UP*3.34,Vector3(.85,.11,.676),RUST,.61)
		_turn(post+Vector3.UP*3.392,post+Vector3.UP*3.563,.335,.205,IRON,.64,8)
		_turn(post+Vector3.UP*3.56,post+Vector3.UP*4.041,.172,0.,TUSK,0.,7)
		for f in SIDES:
			var badge := post+Vector3(.485*f,1.837,0)
			_box(badge,Vector3(.064,1.62,.339),RED)
			_box(badge+Vector3(.042*f,0,0),Vector3(.052,.408,.408),BRASS,.73,Basis(Vector3.RIGHT,PI/4))
			_box(badge+Vector3(.081*f,0,0),Vector3(.035,.235,.235),EYE,.1,Basis(Vector3.RIGHT,PI/4),.81)
	_finish(self,"Chieftain threshold")
	for side in SIDES:
		_leaf(side)

func _leaf(s:float) -> void:
	_origin = GATE+Vector3(0,0,1.59*s)
	var p := GATE+Vector3(0,0,.795*s)
	_box(p+Vector3.UP*1.788,Vector3(.246,2.22,1.576),INK)
	for i in 7:
		var h := 3.35-i*.074
		var at := p+Vector3(0,(h+.69)*.5,(i-3)*.224*s)
		_box(at,Vector3(.279,h-.69,.214),RED.darkened((i*3%5)*.057))
		_box(at+Vector3.UP*((h-.69)*.5),Vector3(.356,.109,.227),IRON,.68)
	for y in [1.008,2.526]:
		_box(p+Vector3.UP*y,Vector3(.352,.171,1.594),IRON,.69)
		_turn(_origin+Vector3.UP*(y-.154),_origin+Vector3.UP*(y+.154),.168,.168,BRASS,.72,10)
	_box(p+Vector3.UP*.769,Vector3(.35,.155,1.59),IRON,.6)
	_box(p+Vector3(0,1.998,-.717*s),Vector3(.343,2.646,.124),RUST,.65)
	_bar(GATE+Vector3(0,3.294,.082*s),GATE+Vector3(0,2.817,1.528*s),.216,BRASS,.71)
	# Twin halves of a split war mask. Carve both sides for the +X camera.
	for f in SIDES:
		for y in [1.008,2.526]:
			for i in 5:
				var nail := GATE+Vector3(.173*f,y,(.132+.275*i)*s)
				_turn(nail,nail+Vector3(.043*f,0,0),.049,.028,PIN,.68,7)
		var base := GATE+Vector3(.218*f,1.869,0)
		var out := Vector3(f,0,0)
		var across := Vector3(0,0,s)
		var up := Vector3.UP
		_bar(base+up*1.42+across*.04,base+up*.952+across*1.53,.083,BRASS,.6)
		_box(base+across*.303,Vector3(.178,1.445,.589),INK,.49)
		_box(base+across*.276+up*.578,Vector3(.242,.44,.522),BRASS,.64)
		_bar(base+up*.693+across*.046,base+up*1.195+across*.368,.122,BRASS,.66)
		_bar(base+up*1.195+across*.368,base+up*.669+across*.56,.105,BRASS,.66)
		_bar(base+up*.33+across*.502,base+up*.702+across*1.294,.173,BRASS,.59)
		_bar(base-up*.343+across*.491,base+up*.702+across*1.294,.115,RUST,.69)
		_bar(base+out*.136+up*.062+across*.064,base+out*.136+up*.427+across*.709,.15,PIN,.66)
		_box(base+out*.156+across*.328+up*.034,Vector3(.119,.134,.417),EYE,.1,Basis(Vector3.RIGHT,-s*.45),1.28)
		_bar(base+out*.092-up*.355+across*.078,base+out*.092-up*.169+across*.578,.148,BRASS,.66)
		_box(base+out*.09-up*.519+across*.245,Vector3(.164,.212,.449),RUST,.63)
		_turn(base+out*.174-up*.624+across*.36,base+out*.253-up*.089+across*.532,.117,0.,TUSK,0.,7)
		_box(base+out*.182-up*.395+across*.131,Vector3(.082,.138,.083),TUSK)
		var ring := base-up*.425+across*1.075
		_box(ring+up*.154,Vector3(.192,.21,.178),BRASS,.72)
		_turn(ring,ring+out*.087,.181,.181,BRASS,.76,14,.118)
	_leaves.append(_finish(self,"North gate" if s<0 else "South gate"))
