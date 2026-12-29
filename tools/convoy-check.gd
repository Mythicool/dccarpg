extends SceneTree

const Convoy=preload("res://scripts/convoy.gd")
const Geometry=preload("res://scripts/world.gd")
var cam:Camera3D
var failed:=false

func _initialize() -> void:
	call_deferred("_run")

func _expect(ok:bool,message:String) -> void:
	if not ok and not failed:
		push_error(message)
		failed=true

func _run() -> void:
	var set_piece:=Geometry.new()
	root.add_child(set_piece)
	set_piece._lighting()
	set_piece.material.shader=Geometry.STONE
	set_piece.rng.seed=37038
	for i in 28:
		for j in 13:
			set_piece._box(Vector3(i-24,-.124,j-6),Vector3(.986,.25,.986),set_piece._jitter(Geometry.STONE_BLUE))
	set_piece._batch("Road")
	for x:float in [-17.,-9.,-2.]:
		var lamp:=OmniLight3D.new()
		set_piece.add_child(lamp)
		lamp.position=Vector3(x,3,2.5)
		lamp.light_color=Color("ffbf84")
		lamp.light_energy=2.1
		lamp.omni_range=7.5
	var train:=Convoy.new()
	var start:=Time.get_ticks_msec()
	var model:=train.build(set_piece)
	var ms:=Time.get_ticks_msec()-start
	_expect(train.build(set_piece)==model,"Build is not idempotent")
	_expect(train._axles.size()==8 and train._chains.size()==6,"Missing axle or chain")
	var bounds:=AABB()
	var tris:=0
	for part:MeshInstance3D in model.get_children():
		var arrays:=part.mesh.surface_get_arrays(0)
		var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		tris+=floori((vertices.size() if arrays[Mesh.ARRAY_INDEX]==null else arrays[Mesh.ARRAY_INDEX].size())/3.)
		for p in vertices:
			bounds=bounds.expand(part.transform*p)
	_expect(bounds.position.x>=-19. and bounds.end.x<=0.001 and bounds.position.z>=-1.7 and bounds.end.z<=1.7,"Outside corridor bounds")
	_expect(bounds.position.y>=-.001 and bounds.end.y<2.,"Floor or ceiling penetration")
	for n in 301:
		var d:=n*.063
		train.animate(d,n*.016)
		for i in train._axles.size():
			var axle:=train._axles[i]
			_expect(absf(axle.position.y-Convoy.RADIUS-.012)<.00001,"Lost ground contact")
			_expect(axle.transform.basis.x.distance_to(Vector3.RIGHT.rotated(Vector3.BACK,-d/Convoy.RADIUS+.414*i))<.00001,"Wheel slipped")
		for line in train._chains:
			_expect(line.transform.basis.x.is_equal_approx(Vector3.RIGHT),"Chain detached from hitch")
	train.animate(0.,0.)
	_expect(train._axles[0].transform.basis.is_equal_approx(Basis.IDENTITY),"Replay drift")
	if DisplayServer.get_name()!="headless":
		cam=Camera3D.new()
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		root.add_child(cam)
		cam.current=true
		await _shot("route",-9.46,13.4,Vector3(8,16,13))
		await _shot("front",-2.6,4.56,Vector3(7,7,11))
		await _shot("links",-4.48,2.41,Vector3(1,3,11))
		await _shot("ramp",-17.,4.84,Vector3(-8,7,11))
	print("RESULT convoy build_ms=",ms," bounds=",bounds," parts=",model.get_child_count()," triangles=",tris," poses=301 failed=",failed)
	quit(1 if failed else 0)

func _shot(label:String,x:float,size:float,offset:Vector3) -> void:
	var focus:=Vector3(x,.83,0)
	cam.position=focus+offset
	cam.size=size
	cam.look_at(focus)
	for i in 4: await process_frame
	_expect(root.get_texture().get_image().save_png("res://build/convoy-"+label+".png")==OK,"Could not save "+label)
