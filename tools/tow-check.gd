extends SceneTree

const Bike = preload("res://scripts/chopper.gd")
const Tow = preload("res://scripts/tow.gd")
const Geometry = preload("res://scripts/world.gd")
var failed := false
var checks := 0
var cam:Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok:bool,message:String) -> void:
	checks += 1
	if not ok and not failed:
		failed = true
		push_error(message)

func _run() -> void:
	var old := Bike.new()
	root.add_child(old)
	old.setup()
	_check(old.wheels.size()==3 and old.wheels[2].position==Vector3(1.71,.365,-.26),"Old sidecar missing")
	old.position.z += .45
	old._process(.05)
	_check(old.wheels[2].basis.is_equal_approx(Basis(Vector3.RIGHT,.45/.365)),"Old sidecar wheel does not turn")
	old.free()
	var rig := Tow.new()
	root.add_child(rig)
	var start := Time.get_ticks_msec()
	rig.setup()
	var ms := Time.get_ticks_msec()-start
	var count := rig.get_child_count()
	rig.setup()
	_check(rig.get_child_count()==count and not rig.is_processing(),"Repeated setup or duplicate movement")
	_check(rig.wheels.size()==2 and rig._tires.size()==2,"Expected two bike wheels, two trailer wheels")
	_check(rig.rider.transform==Transform3D.IDENTITY,"Mounted pose already applies saddle offset")
	_check(rig.rack.global_position.is_equal_approx(Vector3(0,.67,-4.03)),"Bad rack position")
	var bounds := AABB()
	var triangles := 0
	var meshes := 0
	for part:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		var arrays := part.mesh.surface_get_arrays(0)
		var points:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		meshes += 1
		triangles += floori((points.size() if arrays[Mesh.ARRAY_INDEX]==null else arrays[Mesh.ARRAY_INDEX].size())/3.)
		for point in points:
			var p := part.global_transform*point
			var local := rig.rack.to_local(p)
			_check(not (absf(local.x)<.95 and absf(local.z)<1.3 and local.y>.0001),"Blocked payload at %s"%local)
			if part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				bounds = bounds.expand(p)
	_check(bounds.position.y>=-.001 and bounds.end.y<1.6,"Bike/trailer height")
	_check(bounds.position.x>=-1.42 and bounds.end.x<=1.42 and bounds.position.z>=-5.45 and bounds.end.z<=1.71,"Rig footprint")
	rig.tick(.016,0,.749,0)
	_check(not rig._hot and rig.vent_time.heat==0.,"Early warning")
	rig.tick(.016,0,.75,0)
	_check(rig._hot and rig.vent_time.heat==.48 and rig._coils.albedo_color.g>.7,"Missing heat signal at 75%")
	rig.tick(.2,0,.86,0)
	_check(rig.vent_time.heat<.3,"Repeated relief pulse")
	rig.tick(.5,0,.40,0)
	_check(not rig._hot and rig.vent_time.heat==0.,"Cooldown")
	rig.position.z = .54
	rig.tick(.045,12.,.6,0)
	for wheel in rig.wheels+rig._tires:
		_check(wheel.basis.is_equal_approx(Basis(Vector3.RIGHT,.54/wheel.position.y)),"Straight wheel slip")
	rig.position = Vector3(15.,0.,-4.)
	rig.rotation.y = PI*.5
	rig.tick(.016,0.,0.,0.)
	_check(rig._tongue.rotation.y==0.,"Teleport did not reset")
	for i in 600:
		var steering := sin(i*.022)
		rig.position.x += .2
		rig.position.z -= steering*.031
		rig.rotation.y = PI*.5+steering*.18
		rig.tick(1./60.,12.,.8,steering)
		_check(absf(rig._tongue.rotation.y)<=Tow.MAX_SWING+.0001,"Jackknifed")
		_check(rig._tongue.to_global(Vector3.UP*Tow.PIN.y).distance_to(rig.to_global(Tow.PIN))<.0001,"Loose pin")
		_check(is_equal_approx(rig.rack.global_position.y,Tow.DECK.y),"Deck not level")
		_check(rig.rider.global_transform==rig.global_transform,"Rider left bike")
		for tire in rig._tires:
			_check(is_equal_approx(tire.global_position.y,Tow.RADIUS),"Lost tire contact")
	rig.transform = Transform3D.IDENTITY
	rig.tick(.016,0.,.21,0.)
	for i in 75: rig.tick(.016,12.,.21,1.)
	_check(rig._tongue.rotation.y<-.19,"Trailer never swung left for +X steer")
	for i in 75: rig.tick(.016,12.,.21,-1.)
	_check(rig._tongue.rotation.y>.19,"Trailer never swung right for -X steer")
	for i in 100: rig.tick(.016,12.,.21,0.)
	_check(absf(rig._tongue.rotation.y)<.001,"Hitch did not recenter")
	rig.tick(.016,0.,.12,0.)
	_check(not rig.exhausts[0].emitting,"Idle exhaust")
	if DisplayServer.get_name()!="headless":
		var stage := Geometry.new()
		root.add_child(stage)
		stage._lighting()
		stage.material.shader = Geometry.STONE
		stage.rng.seed = 401
		for i in 20:
			for j in 20:
				stage._box(Vector3(i-10,-.127,j-12),Vector3(.986,.25,.986),stage._jitter(Geometry.STONE_BLUE))
		stage._batch("Workshop")
		var key := OmniLight3D.new()
		stage.add_child(key)
		key.position = Vector3(2,3.5,-1.5)
		key.omni_range = 8.
		key.light_energy = 3.
		key.light_color = Color("ffce92")
		cam = Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		root.add_child(cam)
		cam.current = true
		# Let world-space particles from the accelerated track test dissipate.
		await create_timer(.65).timeout
		await _shot("flat",4.78,Vector3(9,5,3))
		for i in 80: rig.tick(.016,12.,.58,1.)
		rig.tick(.016,12.,.93,1.)
		await create_timer(.12).timeout
		await _shot("hot",5.15,Vector3(-10,10,-4))
	print("RESULT tow checks=",checks," build_ms=",ms," meshes=",meshes," tris=",triangles," bounds=",bounds," failed=",failed)
	quit(1 if failed else 0)

func _shot(label:String,size:float,view:Vector3) -> void:
	var focus := Vector3(0,.62,-1.82)
	cam.position = focus+view
	cam.size = size
	cam.look_at(focus)
	for i in 4: await process_frame
	_check(root.get_texture().get_image().save_png("res://build/tow-"+label+".png")==OK,"Capture failed")
