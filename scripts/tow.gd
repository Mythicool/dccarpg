extends "res://scripts/chopper.gd"
## Forward is +Z. The bike retains its two valves and loses the detachable car.
## The trailer turns at the pintle, independently of the bike and its rider.

const PIN := Vector3(0,.48,-1.60)
const DECK := Vector3(0,.67,-2.43)
const AXLE := 2.63
const TRACK := 1.21
const RADIUS := .455
const MAX_SWING := .21
const BREACH := .75

# ride() adds the saddle offset inside the actor. rack is the flush upper face
# of the flatbed, with 1.90 x 2.60 clear and an open rear discharge edge.
var rider := Node3D.new()
var rack := Node3D.new()
var _tongue := Node3D.new()
var _tires : Array[Node3D] = []
var _coils := StandardMaterial3D.new()
var _last_axle := Vector3.ZERO
var _last_heading := 0.
var _tracking := false
var _hot := false
var _pulse := 0.

func setup() -> void:
	if initialized: return
	_build(false)
	set_process(false) # the chase supplies speed and heat through tick()
	# Keep overlapping exhaust and relief bursts translucent in the chase view.
	# The two stacks share one quad material private to this bike.
	var steam := exhausts[0].mesh.surface_get_material(0) as StandardMaterial3D
	steam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	steam.albedo_color = Color(.92,.95,1.,.082)
	rider.name = "Rider"
	add_child(rider)
	_tongue.name = "Tow pin"
	_tongue.position.z = PIN.z
	add_child(_tongue)
	rack.name = "Launcher mount"
	rack.position = DECK
	_tongue.add_child(rack)
	_coils.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_coils.albedo_color = Color("9a4123")
	_clevis()
	_drawbar()
	_flatbed()
	for s:float in [-1.,1.]:
		_tires.append(_wheel(Vector3(s*TRACK,RADIUS,-AXLE),RADIUS,.27,_tongue))
	_contact(_tongue,[[0.,DECK.z,1.44,1.82,.69],[0.,-.78,.48,.73,.45],
		[-TRACK,-AXLE,.30,.49,.89],[TRACK,-AXLE,.30,.49,.89]])
	primitives.clear()

func tick(delta:float, speed:float, heat:float, turn:float) -> void:
	var moving := absf(speed)>.09 and is_visible_in_tree()
	_drive(delta,speed*delta,moving)
	var hot := heat>=BREACH
	if hot and not _hot and is_visible_in_tree(): vent("heat")
	_hot = hot
	_pulse = fmod(_pulse+delta*12.,TAU) if hot else 0.
	var glow := Color("9a4123").lerp(Color("f56a18"),clampf(heat,0.,BREACH)/BREACH)
	if hot:
		glow = Color("ff3212").lerp(Color("fff08b"),.50+.34*cos(_pulse)+.6*(heat-BREACH))
	_coils.albedo_color = glow

	# Aim the drawbar from the previous axle to the new pin. This keeps the
	# wheels rolling straight across the floor while the bike changes heading.
	var pin := _tongue.global_position
	var bike_yaw := atan2(global_basis.z.x,global_basis.z.z)
	var to_pin := pin-_last_axle
	to_pin.y = 0.
	var distance := speed*delta
	var yaw_step := 0.
	var step := global_position-previous
	previous = global_position
	if not _tracking or step.length()>maxf(2.,absf(distance)*1.6):
		_tongue.rotation.y = 0.
		_tracking = true
	elif moving:
		if step.length_squared()>.000001 and to_pin.length_squared()>.001:
			var yaw := wrapf(atan2(to_pin.x,to_pin.z)-bike_yaw,-PI,PI)
			_tongue.rotation.y = clampf(yaw,-MAX_SWING,MAX_SWING)
		else:
			# Stationary camera previews can run the rig in place.
			var target := -MAX_SWING*clampf(turn,-1.,1.)
			_tongue.rotation.y = lerpf(_tongue.rotation.y,target,1.-exp(-absf(distance)/AXLE))
		yaw_step = wrapf(bike_yaw+_tongue.rotation.y-_last_heading,-PI,PI)
		if step.length_squared()>.000001:
			distance = to_pin.dot(_tongue.global_basis.z)-AXLE
	_last_heading = bike_yaw+_tongue.rotation.y
	_last_axle = pin-_tongue.global_basis.z*AXLE
	if moving:
		for tire in _tires:
			# The outside wheel traverses a longer arc.
			tire.rotate_x((distance-tire.position.x*yaw_step)/RADIUS)

func _clevis() -> void:
	for s:float in [-1.,1.]:
		var pivot := Vector3(.225*s,.48,-.94)
		var heel := Vector3(.225*s,PIN.y,PIN.z+.035)
		_tube(pivot,heel,.052,IRON)
		_tube(pivot+Vector3.RIGHT*.026*s,pivot+Vector3.RIGHT*.084*s,.083,ROSE,metal,8)
		_tube(heel,Vector3(0,PIN.y,PIN.z+.035),.052,BRONZE)
		_tube(heel,heel.lerp(pivot,.19),.066,BRASS_EDGE)
		# Heat bands around the existing twin exhausts, clear of the saddle.
		var cap := EXHAUST*Vector3(s,1,1)
		var base := Vector3(.401*s,.368,-.744)
		for t:float in [.52,.65]:
			_tube(base.lerp(cap,t),base.lerp(cap,t+.071),.121,Color.WHITE,_coils,12)
	_tube(PIN-Vector3.UP*.124,PIN+Vector3.UP*.128,.057,STEEL)
	_tube(PIN+Vector3.UP*.10,PIN+Vector3.UP*.157,.093,GILT,metal,6)
	_finish(self)

func _drawbar() -> void:
	var neck := Vector3(0,PIN.y,0)
	_oval(neck,Vector3(.237,.187,.252),ROSE)
	for s:float in [-1.,1.]:
		var heel := Vector3(s*.68,PIN.y,-1.36)
		var axis := Basis(Vector3.UP,atan2(heel.x,heel.z))
		_box(neck.lerp(heel,.5),Vector3(.112,.12,neck.distance_to(heel)),IRON,axis)
		for t:float in [.21,.77,.85]:
			_box(neck.lerp(heel,t),Vector3(.14,.148,.071),ROSE if t<.8 else VERDIGRIS,axis)
		_tube(neck.lerp(heel,.18)+Vector3.UP*.071,heel+Vector3.UP*.071,.023,BRASS_EDGE)
		# Copper expansion bulbs with a slotted brass cage on each side of
		# the A-frame. The cores pulse with the same heat as the exhausts.
		var vessel := Vector3(.399*s,.725,-.809)
		_tube(vessel-Vector3.UP*.235,vessel,.093,BRONZE)
		_oval(vessel,Vector3(.316,.39,.316),Color.WHITE,_coils)
		for sign_y:float in [-1.,1.]:
			var rim := vessel+Vector3.UP*.106*sign_y
			_tube(rim,rim+Vector3.UP*.058*sign_y,.154,COPPER,metal,12)
			_tube(rim,rim-Vector3.UP*.018*sign_y,.159,GILT,metal,12)
		for i in 6:
			var rib := vessel+Vector3(cos(i*TAU/6.),0,sin(i*TAU/6.))*.154
			_tube(rib-Vector3.UP*.111,rib+Vector3.UP*.111,.017,BRASS_EDGE,metal,6)
		_tube(vessel+Vector3.UP*.161,vessel+Vector3.UP*.203,.092,IRON,metal,6)
		_tube(vessel+Vector3.UP*.201,vessel+Vector3.UP*.216,.064,GILT,metal,6)
	_tube(Vector3(-.395,.49,-.79),Vector3(.395,.49,-.79),.063,OLD_COPPER)
	_tube(Vector3(-TRACK,RADIUS,-AXLE),Vector3(TRACK,RADIUS,-AXLE),.078,IRON)
	_finish(_tongue)

func _flatbed() -> void:
	# Build in deck space so the launcher can occupy the full top surface.
	offset = -DECK
	var wood := [Color("835339"),Color("a56a43"),Color("895437"),Color("845038")]
	for i in 9:
		var x := (i-4)*.213
		_box(Vector3(x,-.041,0),Vector3(.209,.082,2.60),wood[i%4],Basis.IDENTITY,matte)
		for z:float in [-1.13,1.13]:
			_tube(Vector3(x,-.023,z),Vector3(x,0,z),.022,IRON,metal,6)
	for z:float in [-1.21,-.20,1.21]:
		_box(Vector3(0,-.139,z),Vector3(2.04,.108,.152),IRON)
	for s:float in [-1.,1.]:
		var x := s*1.016
		_box(Vector3(x,-.062,0),Vector3(.101,.172,2.60),BRONZE)
		_box(Vector3(x,.026,0),Vector3(.102,.032,2.60),ROSE)
		_box(Vector3(.79*s,-.153,0),Vector3(.122,.131,2.58),DARK)
		for z:float in [-1.239,-.878,.49,1.237]:
			_box(Vector3(x,-.037,z),Vector3(.123,.19,.091),VERDIGRIS)
			_tube(Vector3(x,.047,z),Vector3(x,.076,z),.04,GILT,metal,6)
		# A pair of worn bone rails brackets each raised mudguard.
		for ends in [[-1.24,-.88],[.49,1.24]]:
			var a := Vector3(x,.045,ends[0])
			var b := Vector3(x,.045,ends[1])
			var crown := a.lerp(b,.5)+Vector3.UP*.145
			for end:Vector3 in [a,b]:
				_taper(end,crown,.048,.032,BONE,matte)
				_tube(end.lerp(crown,.12),end.lerp(crown,.32),.051,LEATHER,matte)
			_oval(crown,Vector3.ONE*.079,FUR,matte)
		var lamp := Vector3(x,-.089,-1.292)
		_tube(lamp+Vector3.BACK*.102,lamp-Vector3.BACK*.033,.089,BRASS_EDGE)
		_oval(lamp-Vector3.BACK*.033,Vector3(.126,.126,.082),Color("ff341a"),fire)
		_fender(s)
	_finish(_tongue)
	offset = Vector3.ZERO

func _fender(s:float) -> void:
	var hub := Vector3(TRACK*s,RADIUS,-AXLE)-DECK
	for i in 9:
		var rot := Basis(Vector3.RIGHT,(i-4)*.251)
		var panel := hub+rot*Vector3.UP*.54
		var plating := COPPER if i%3 else OLD_COPPER
		if i==2: plating = VERDIGRIS
		_box(panel,Vector3(.34,.044,.142),plating,rot)
		_box(panel+Vector3.RIGHT*.157*s,Vector3(.035,.076,.145),BRASS_EDGE,rot)
		if i%2==0:
			var line := rot*Vector3.UP
			_tube(panel+line*.02,panel+line*.034,.028,GILT,metal,6)
	for sign_z:float in [-1.,1.]:
		var brace := hub+Vector3(-.202*s,.235,.41*sign_z)
		_tube(brace,brace+Vector3(.165*s,.105,0),.035,BRONZE)
		_tube(brace,brace-Vector3.UP*.271,.039,IRON)
