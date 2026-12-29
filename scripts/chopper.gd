extends Node3D
## Goblin motor pool. Front points toward +Z. Seat anchors are in bike space.
const RIDER := Vector3(0,.95,-.22)
const SIDECAR := Vector3(1.1,.67,0)
const COPPER := Color("c16b37")
const ROSE := Color("e48d51")
const GILT := Color("ffc965")
const BRONZE := Color("6c3624")
const DARK := Color("19191e")
const RUBBER := Color("28262a")
const STEEL := Color("909398")
const IRON := Color("49464b")
const LEATHER := Color("573129")
const PURPLE := Color("8433a0")
const BONE := Color("b89b72")
const FUR := Color("d9d8d0")
const BRASS_EDGE := Color("d48a38")
const LAMP := Color("ffdb85")
const VERDIGRIS := Color("4c8374")
const OLD_COPPER := Color("8a543c")
const EXHAUST := Vector3(.401,1.379,-1.085)
const HANDWHEELS := {"pressure":Color("2edbd9"), "heat":Color("f64223")}

var wheels : Array[Node3D] = []
var valves := {}
var exhausts : Array[CPUParticles3D] = []
var reliefs := {}
var vent_time := {"pressure":0., "heat":0.}
var previous := Vector3.ZERO
var initialized := false
var metal := StandardMaterial3D.new()
var matte := StandardMaterial3D.new()
var fire := StandardMaterial3D.new()
var batches := {}
var primitives := {}
var counts := {}
var offset := Vector3.ZERO

func setup() -> void:
	_build(true)

func _build(with_sidecar:bool) -> void:
	for mat:StandardMaterial3D in [metal, matte, fire]:
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
	metal.metallic = .46
	metal.roughness = .42
	matte.roughness = .89
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_wheel(Vector3(0,.48,-.94),.48,.34)
	_wheel(Vector3(0,.455,1.24),.455,.24)
	if with_sidecar: _wheel(Vector3(1.71,.365,-.26),.365,.205)
	_frame()
	if with_sidecar: _passenger()
	_finish(self)
	_handwheels()
	_exhausts()
	primitives.clear()
	var shadows := [[0.,.09,.69,1.75,.67],[0.,-.94,.41,.51,.85],[0.,1.24,.32,.47,.85]]
	if with_sidecar:
		shadows.insert(1,[1.08,0.,.87,1.05,.61])
		shadows.append([1.71,-.26,.30,.38,.84])
	_contact(self,shadows)
	previous = global_position
	initialized = true

func vent(kind:String) -> void:
	if not valves.has(kind): return
	vent_time[kind] = .48
	reliefs[kind].restart()
	reliefs[kind].emitting = true

func _process(delta:float) -> void:
	if not initialized:
		return
	var step := global_position-previous
	previous = global_position
	var moving := is_visible_in_tree() and step.length_squared()<=4. and step.length()>delta*.09
	_drive(delta,step.dot(global_basis.z.normalized()),moving)

func _drive(delta:float,distance:float,moving:bool) -> void:
	for plume in exhausts:
		if moving != plume.emitting: plume.emitting = moving
	for key in valves:
		if vent_time[key]<=0: continue
		vent_time[key] = maxf(0.,vent_time[key]-delta)
		var t:float = 1.-vent_time[key]/.48
		valves[key].rotation.y = sin(t*PI)*PI*.63
	if not moving: return
	for node in wheels:
		node.rotate_x(distance/node.position.y)

# World-space puffs leave a wake on turns. The soft, short-lived billboards
# use the same mesh and radial opacity profile in both exhaust stacks.
func _exhausts() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.,.24,.69,1.])
	ramp.colors = PackedColorArray([Color(1,1,1,.87),Color(1,1,1,.73),Color(1,1,1,.19),Color(1,1,1,0.)])
	var mist := GradientTexture2D.new()
	mist.width = 48
	mist.height = 48
	mist.gradient = ramp
	mist.fill = GradientTexture2D.FILL_RADIAL
	mist.fill_from = Vector2(.5,.5)
	mist.fill_to = Vector2(1,.5)
	var vapor := StandardMaterial3D.new()
	vapor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	vapor.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	vapor.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vapor.albedo_texture = mist
	vapor.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.material = vapor
	var expand := Curve.new()
	expand.add_point(Vector2(0,.27))
	expand.add_point(Vector2(.44,.74))
	expand.add_point(Vector2(1,1))
	for key in HANDWHEELS:
		var outlet := EXHAUST
		if key=="pressure": outlet.x *= -1.
		for relief in [false,true]:
			var plume := CPUParticles3D.new()
			plume.emitting = false
			plume.mesh = quad
			plume.local_coords = false
			plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plume.position = outlet+Vector3(0,.017,-.006)
			plume.one_shot = relief
			plume.amount = 12 if relief else 16
			plume.explosiveness = .68 if relief else .0
			plume.lifetime = .49 if relief else .36
			plume.direction = Vector3(0,.91,-.42)
			plume.spread = 13.
			plume.gravity = Vector3(0,.82,0)
			plume.initial_velocity_min = 1.78 if relief else .81
			plume.initial_velocity_max = 2.62 if relief else 1.34
			plume.scale_amount_min = .62 if relief else .49
			plume.scale_amount_max = .96 if relief else .74
			plume.scale_amount_curve = expand
			var fade := Gradient.new()
			var steam := Color("e2f2ff")
			if relief: steam = steam.lerp(HANDWHEELS[key],.23)
			fade.offsets = PackedFloat32Array([0.,.09,.43,1.])
			fade.colors = PackedColorArray([Color(steam,.09),Color(steam,.50),Color(steam,.29),Color(steam,0.)])
			plume.color_ramp = fade
			add_child(plume)
			if relief: reliefs[key] = plume
			else: exhausts.append(plume)

# Batch the frame by material. Wheels have independent pivots.
func _part(data:Array, p:Vector3, axes:Basis, col:Color, mat:StandardMaterial3D) -> void:
	if not batches.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(mat)
		batches[mat] = st
		counts[mat] = 0
	var st:SurfaceTool = batches[mat]
	var pts:PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var tris:PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var normal_matrix := axes.inverse().transposed()
	st.set_color(col)
	for i in pts.size():
		st.set_normal((normal_matrix*normals[i]).normalized())
		st.add_vertex(p-offset+axes*pts[i])
	var first:int = counts[mat]
	for i in tris:
		st.add_index(first+i)
	counts[mat] = first+pts.size()

func _finish(node:Node3D) -> void:
	for mat in batches:
		var st:SurfaceTool = batches[mat]
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		node.add_child(mi)
	batches.clear()
	counts.clear()

func _box(p:Vector3,s:Vector3,col:Color,axes:=Basis.IDENTITY,mat:StandardMaterial3D=metal) -> void:
	if not primitives.has("box"):
		primitives["box"] = BoxMesh.new().get_mesh_arrays()
	_part(primitives["box"],p,axes*Basis.from_scale(s),col,mat)

func _oval(p:Vector3,s:Vector3,col:Color,mat:StandardMaterial3D=metal) -> void:
	if not primitives.has("ball"):
		var m := SphereMesh.new()
		m.radial_segments = 12
		m.rings = 6
		primitives["ball"] = m.get_mesh_arrays()
	_part(primitives["ball"],p,Basis.from_scale(s),col,mat)

func _tube(a:Vector3,b:Vector3,r:float,col:Color,mat:StandardMaterial3D=metal,n:=9) -> void:
	if not primitives.has(n):
		var m := CylinderMesh.new()
		m.radial_segments = n
		m.rings = 0
		m.height = 1.
		m.bottom_radius = 1.
		m.top_radius = 1.
		primitives[n] = m.get_mesh_arrays()
	var rot := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	_part(primitives[n],(a+b)*.5,rot*Basis.from_scale(Vector3(r,a.distance_to(b),r)),col,mat)

func _contact(parent:Node3D, patches:Array) -> void:
	# Soft grounding for unshadowed local lights. A single surface follows the rig.
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.vertex_color_use_as_albedo = true
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	fan.set_material(shade)
	for patch in patches:
		var center := Vector3(patch[0],.075,patch[1])
		for j in 16:
			fan.set_color(Color(.014,.009,.013,patch[4]))
			fan.add_vertex(center)
			fan.set_color(Color(.014,.009,.013,0.))
			for k in 2:
				var a := (j+k)*TAU/16
				fan.add_vertex(center+Vector3(cos(a)*patch[2],0,sin(a)*patch[3]))
	var layer := MeshInstance3D.new()
	layer.mesh = fan.commit()
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(layer)

func _wheel(p:Vector3,r:float,w:float,parent:Node3D=self) -> Node3D:
	var node := Node3D.new()
	parent.add_child(node)
	node.position = p
	if parent==self: wheels.append(node)
	offset = p
	var axis := Vector3.RIGHT
	# Nearly solid black discs. Only the riveted centre plates are metal.
	for band in [[r,w*.84,DARK,matte],[r*.94,w,RUBBER,matte],[r*.77,w+.012,DARK,matte],[r*.46,w+.028,BRONZE,metal],[r*.405,w+.041,IRON,metal],[r*.226,w+.071,COPPER,metal],[r*.125,w+.105,STEEL,metal]]:
		_tube(p-axis*band[1]*.5,p+axis*band[1]*.5,band[0],band[2],band[3],24)
	for i in 12:
		var rot := Basis(axis,TAU*i/12)
		var d := rot*Vector3.UP
		_box(p+d*(r*.956),Vector3(w*.96,r*.075,r*.129),RUBBER,rot,matte)
		if i%2==0:
			var center := p+d*r*.322
			var extent := axis*(w+.06)*.5
			_tube(center-extent,center+extent,.017,GILT,metal,6)
	_finish(node)
	offset = Vector3.ZERO
	return node

func _taper(a:Vector3,b:Vector3,r1:float,r2:float,col:Color,mat:StandardMaterial3D) -> void:
	var cone := CylinderMesh.new()
	cone.radial_segments = 10
	cone.rings = 0
	cone.height = a.distance_to(b)
	cone.bottom_radius = r1
	cone.top_radius = r2
	_part(cone.get_mesh_arrays(),(a+b)*.5,Basis(Quaternion(Vector3.UP,(b-a).normalized())),col,mat)

# A pair of identical spigots shares the side manifold. The painted
# handwheels and pipe collars are gameplay cues. Neither circuit has a gauge.
func _handwheels() -> void:
	for key in HANDWHEELS:
		var handle := Node3D.new()
		add_child(handle)
		valves[key] = handle
		handle.name = key.capitalize()+" valve"
		handle.position = Vector3(.432,1.123,.355 if key=="pressure" else .66)
		handle.basis = Basis(Vector3.FORWARD,.67)
		handle.rotation_order = EULER_ORDER_ZXY
		var color:Color = HANDWHEELS[key]
		for i in 16:
			var a := Basis(Vector3.UP,TAU*i/16)*Vector3.RIGHT*.118
			var b := Basis(Vector3.UP,TAU*(i+1)/16)*Vector3.RIGHT*.118
			_tube(a,b,.022,color,matte,6)
			if i%4==0:
				_tube(Vector3.ZERO,a,.015,GILT,metal,6)
		_tube(Vector3.DOWN*.038,Vector3.UP*.022,.052,BRONZE)
		_tube(Vector3.UP*.022,Vector3.UP*.032,.044,GILT,metal,6)
		_tube(Vector3.UP*.032,Vector3.UP*.036,.024,color,fire,6)
		_finish(handle)

func _boiler() -> void:
	_box(Vector3(0,.46,.03),Vector3(.59,.34,.72),IRON)
	_tube(Vector3(0,.48,.3),Vector3(0,1.04,.30),.253,COPPER,metal,14)
	for y in [.61,.90,1.008]:
		_tube(Vector3(0,y,.3),Vector3(0,y+.043,.3),.27,BRONZE if y==.90 else ROSE,metal,14)
	# Wide hopper between the handlebars, with a dark mouth and lumps of coal.
	_taper(Vector3(0,1.032,.3),Vector3(0,1.292,.32),.138,.258,ROSE,metal)
	_tube(Vector3(0,1.267,.32),Vector3(0,1.313,.32),.274,GILT,metal,12)
	_tube(Vector3(0,1.313,.32),Vector3(0,1.32,.32),.233,DARK,matte,12)
	for i in 6:
		var p := Vector3(.136*cos(i*2.4),1.327,.32+.14*sin(i*2.4))
		_box(p,Vector3(.115,.094,.115),RUBBER if i%2 else IRON,Basis(Vector3(.5,1,.3).normalized(),i*.76),matte)
	for i in 12:
		var d := Basis(Vector3.UP,i*TAU/12)*Vector3.RIGHT
		var p := Vector3(0,1.026,.3)+d*.26
		_tube(p,p+d*.016,.014,BRASS_EDGE,metal,6)
	_tube(Vector3(.126,.944,.355),Vector3(.29,.944,.355),.055,BRONZE)
	_tube(Vector3(.29,.944,.284),Vector3(.29,.944,.733),.063,OLD_COPPER)
	for key in HANDWHEELS:
		var hub := Vector3(.29,.944,.355 if key=="pressure" else .66)
		var dir := Vector3(.62,.784,0)
		_tube(hub-Vector3.BACK*.064,hub+Vector3.BACK*.064,.078,VERDIGRIS)
		_tube(hub,hub+dir*.139,.054,BRONZE)
		_tube(hub+dir*.091,hub+dir*.151,.07,HANDWHEELS[key],matte)
		_tube(hub+dir*.151,hub+dir*.226,.035,STEEL)
		_tube(hub+dir*.135,hub+dir*.161,.061,GILT,metal,6)
	# Oxidized feed pipe snakes around the exposed side of the boiler.
	var path := [Vector3(-.18,.975,.35),Vector3(-.306,.975,.35),
			Vector3(-.31,.975,.142),Vector3(-.31,.77,.142),Vector3(-.31,.702,.016)]
	for i in path.size()-1:
		_tube(path[i],path[i+1],.031,VERDIGRIS)
		_tube(path[i],path[i].lerp(path[i+1],.26),.044,BRASS_EDGE)
	for s:float in [-1.,1.]:
		var pedal := Vector3(.411*s,.332,.162*s-.047)
		_tube(Vector3(.371*s,.49,-.047),pedal,.033,STEEL)
		_box(pedal+Vector3(.079*s,0,0),Vector3(.19,.046,.117),DARK,Basis.IDENTITY,matte)
		_box(pedal+Vector3(.079*s,0,.059),Vector3(.124,.027,.012),BRASS_EDGE)

func _saddle() -> void:
	# Long, toothy alligator skull facing aft. The fur stops at RIDER.
	_oval(Vector3(0,.817,-.305),Vector3(.629,.207,.85),BONE,matte)
	_oval(Vector3(0,.899,-.229),Vector3(.61,.139,.621),FUR,matte)
	_oval(Vector3(0,1.02,-.59),Vector3(.59,.30,.413),BONE,matte)
	_oval(Vector3(0,1.123,-.924),Vector3(.429,.206,.718),BONE,matte)
	_oval(Vector3(0,1.077,-1.174),Vector3(.389,.19,.311),BONE,matte)
	for s:float in [-1.,1.]:
		_oval(Vector3(.209*s,1.105,-.659),Vector3(.169,.166,.184),DARK,matte)
		_taper(Vector3(.155*s,1.177,-.766),Vector3(.198*s,1.151,-.525),.057,.046,BONE,matte)
		_taper(Vector3(.198*s,1.151,-.525),Vector3(.164*s,1.085,-.492),.046,.058,BONE,matte)
		_taper(Vector3(.171*s,1.16,-.797),Vector3(.103*s,1.15,-1.181),.059,.035,BONE,matte)
		_oval(Vector3(.089*s,1.172,-1.226),Vector3(.071,.023,.118),DARK,matte)
		for i in 6:
			var z := -.75-i*.097
			var p := Vector3((.191-.009*i)*s,1.105,z)
			_taper(p,p+Vector3(.028*s,-.095-.043*(i%2),-.019),.036,.004,FUR,matte)
		for i in 6:
			var p := Vector3(.235*s,.916,-.05-i*.061)
			_taper(p,p+Vector3(.08*s,-.085-.021*(i%3),-.025),.048,.005,FUR,matte)

func _frame() -> void:
	_boiler()
	_saddle()
	_tube(Vector3(-.239,1.42,.62),Vector3(.239,1.42,.62),.055,BRONZE)
	_tube(Vector3(-.087,1.42,.62),Vector3(.087,1.42,.62),.068,IRON)
	for s in [-1.0,1.0]:
		var x:float = .22*s
		_tube(Vector3(x,.485,-.94),Vector3(x,.344,.35),.065,COPPER)
		_tube(Vector3(x,.485,-.94),Vector3(x,.85,-.39),.055,ROSE)
		_tube(Vector3(x,.344,.35),Vector3(x,1.154,.68),.053,ROSE)
		_tube(Vector3(x,.48,1.24),Vector3(x,1.49,.576),.049,STEEL)
		_tube(Vector3(x,.54,1.20),Vector3(x,.82,1.016),.071,COPPER)
		_tube(Vector3(x,.981,.91),Vector3(x,1.28,.716),.069,ROSE)
		_tube(Vector3(x,.462,1.24),Vector3(0,.462,1.24),.074,BRONZE)
		_tube(Vector3(0,1.415,.636),Vector3(.506*s,1.47,.541),.042,GILT)
		_tube(Vector3(.505*s,1.47,.541),Vector3(.572*s,1.45,.306),.062,LEATHER,matte)
		_tube(Vector3(x,.343,.313),Vector3(.51*s,.343,.313),.052,IRON)
		_tube(Vector3(x,.49,-.047),Vector3(.355*s,.49,-.047),.217,STEEL)
		_tube(Vector3(.35*s,.49,-.047),Vector3(.372*s,.49,-.047),.148,COPPER)
		for i in 5:
			_box(Vector3(0,.61+i*.056,.074+i*.034*s+.12*s),Vector3(.64,.031,.166),STEEL)
		var tip := EXHAUST*Vector3(s,1,1)
		var base := Vector3(.401*s,.368,-.744)
		_tube(Vector3(.35*s,.415,.131),base,.063,COPPER)
		_tube(base,tip,.097,BRONZE)
		_tube(base.lerp(tip,.35),base.lerp(tip,.88),.117,COPPER if s>0 else OLD_COPPER)
		_tube(base.lerp(tip,.916),tip,.121,GILT)
		_tube(tip,tip+base.direction_to(tip)*.004,.096,BRONZE,matte)
		_tube(tip,tip+base.direction_to(tip)*.005,.077,DARK,matte)
		_tube(base.lerp(tip,.469),base.lerp(tip,.5),.121,VERDIGRIS)
		for t in [.36,.43,.77,.84]:
			_tube(base.lerp(tip,t),base.lerp(tip,t+.045),.129,IRON)
		for j in 4:
			var seam := base.lerp(tip,.535+.062*j)+Vector3(s*.113,0,0)
			_tube(seam,seam+Vector3(s*.015,0,0),.014,BRASS_EDGE,metal,6)
	# Brass headlamp, brake light and segmented wheel guards.
	_tube(Vector3(0,1.185,.659),Vector3(0,1.185,.977),.19,BRONZE)
	_tube(Vector3(0,1.185,.952),Vector3(0,1.185,1.015),.209,GILT)
	_oval(Vector3(0,1.185,1.023),Vector3(.326,.326,.082),LAMP,fire)
	for k in [-1.,1.]:
		_tube(Vector3(k*.076,1.034,1.065),Vector3(k*.076,1.336,1.065),.009,BRONZE,metal,6)
		_tube(Vector3(k*.172,1.185,1.073),Vector3(k*.18,1.185,1.003),.011,BRONZE,metal,6)
		for s in [-1.,1.]:
			_tube(Vector3(k*.076,1.185+s*.151,1.065),Vector3(k*.076,1.185+s*.158,1.004),.009,BRONZE,metal,6)
			var p := Vector3(k*.13,1.185+s*.13,1.01)
			_tube(p,p+Vector3.BACK*.023,.014,STEEL,metal,6)
	_tube(Vector3(-.172,1.185,1.073),Vector3(.172,1.185,1.073),.01,BRONZE,metal,6)
	_box(Vector3(0,.974,-1.314),Vector3(.245,.117,.079),Color("ff3713"),Basis.IDENTITY,fire)
	for i in 9:
		var rot := Basis(Vector3.RIGHT,(i-4)*.205)
		_box(Vector3(0,.48,-.94)+rot*Vector3.UP*.558,Vector3(.331,.055,.125),BRONZE if i%3==1 else COPPER,rot)
		var front_rot := Basis(Vector3.RIGHT,(i-4)*.122)
		var trim:Color = [OLD_COPPER,COPPER,ROSE,COPPER,VERDIGRIS,COPPER,COPPER,OLD_COPPER,COPPER][i]
		var cap := Vector3(0,.455,1.24)+front_rot*Vector3.UP*.521
		_box(cap,Vector3(.294,.05,.071),trim,front_rot)
		for s in [-1.,1.]:
			_box(cap+Vector3(.137*s,0,0),Vector3(.019,.059,.072),BRASS_EDGE,front_rot)

func _spring() -> void:
	# A single heavy spring connects the detachable seat to its outboard wheel.
	var axle := Vector3(1.71,.365,-.26)
	var base := Vector3(1.869,.46,-.26)
	_tube(axle,Vector3(base.x,.365,-.26),.075,COPPER)
	_tube(Vector3(base.x,.365,-.26),base+Vector3.UP*.594,.044,STEEL)
	_tube(base,base+Vector3.UP*.053,.129,BRONZE)
	_tube(base+Vector3.UP*.56,base+Vector3.UP*.615,.133,ROSE)
	_tube(base+Vector3.UP*.59,Vector3(1.48,.661,-.26),.061,BRONZE)
	var last := base+Vector3(.098,.049,0)
	for i in 40:
		var a := (i+1)*TAU/8
		var next := base+Vector3(.098*cos(a),.049+.013*(i+1),.098*sin(a))
		_tube(last,next,.025,GILT,metal,6)
		last = next

func _passenger() -> void:
	_tube(Vector3(.159,.339,-.26),Vector3(1.71,.339,-.26),.087,IRON)
	for x in [.477,.624,1.47]:
		_tube(Vector3(x,.339,-.26),Vector3(x+.081,.339,-.26),.108,ROSE)
	_spring()
	# Flat-topped orc cranium, with a wide jaw and upward-curving canines.
	_oval(Vector3(1.1,.469,0),Vector3(.999,.405,1.522),BONE,matte)
	_oval(Vector3(1.1,.534,.047),Vector3(1.011,.218,1.45),PURPLE,matte)
	_oval(Vector3(1.1,.562,.0),Vector3(.921,.194,1.217),FUR,matte)
	_oval(Vector3(1.1,.703,.545),Vector3(.914,.477,.513),BONE,matte)
	_oval(Vector3(1.1,.464,.643),Vector3(.753,.247,.352),BONE,matte)
	_oval(Vector3(1.1,.538,.79),Vector3(.567,.096,.07),DARK,matte)
	_taper(Vector3(1.1,.581,.801),Vector3(1.1,.739,.793),.075,.014,DARK,matte)
	for k:float in [-1.,1.]:
		var x := 1.1+.193*k
		_oval(Vector3(x,.728,.745),Vector3(.254,.20,.12),DARK,matte)
		_taper(Vector3(1.1+.042*k,.782,.797),Vector3(1.1+.344*k,.863,.676),.072,.028,BONE,matte)
		_taper(Vector3(1.1+.347*k,.724,.684),Vector3(1.1+.26*k,.621,.757),.048,.033,BONE,matte)
		_taper(Vector3(1.1+.268*k,.457,.782),Vector3(1.1+.328*k,.616,.867),.073,.052,FUR,matte)
		_taper(Vector3(1.1+.328*k,.616,.867),Vector3(1.1+.349*k,.771,.846),.054,.0,FUR,matte)
		for j in 3:
			_box(Vector3(1.1+k*(.032+j*.07),.541,.825),Vector3(.056,.061,.038),BONE,Basis.IDENTITY,matte)
		var rail := 1.1+.435*k
		_tube(Vector3(rail,.566,-.54),Vector3(rail,.648,.373),.041,COPPER)
		_tube(Vector3(rail,.512,-.536),Vector3(rail,1.057,-.617),.036,ROSE)
		_oval(Vector3(rail,1.057,-.617),Vector3.ONE*.109,GILT)
		for i in 5:
			var p := Vector3(1.1+.36*k,.611,.232-i*.113)
			_taper(p,p+Vector3(.137*k,-.104-.049*(i%2),-.034),.075,.003,FUR,matte)
	# Donut's rebuilt backrest is two painted bones behind the extra fur.
	for y in [.717,1.003]:
		var mid := Vector3(1.1,y,-.553-(y-.7)*.17)
		for k in [-1.,1.]:
			var end := mid+Vector3(.373*k,0,0)
			_taper(mid,end,.062,.092,PURPLE,matte)
			for j in [-1.,1.]:
				_oval(end+Vector3(0,.057*j,0),Vector3(.176,.151,.184),PURPLE,matte)
			_tube(end-Vector3(.123*k,0,0),end-Vector3(.087*k,0,0),.092,BRASS_EDGE)
	_oval(Vector3(1.1,.816,-.48),Vector3(.791,.511,.215),FUR,matte)
	for i in 7:
		var p := Vector3(1.1+(i-3)*.094,1.013-.013*absf(i-3),-.443)
		_taper(p,p+Vector3(.013,-.103-.035*(i%2),.068),.068,.004,Color("eae4dd"),matte)

