extends SceneTree
const Rack=preload("res://scripts/impact_rack.gd")
const CENTER=Vector3(383,0,89)
const GAME=Vector3(8,16,13)
var rack: Rack
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	rack=Rack.new()
	root.add_child(rack)
	rack.position=CENTER
	rack.build()
	var count:=rack.get_child_count()
	rack.build()
	assert(count==rack.get_child_count())
	var tris:=0
	for obj in rack.get_children():
		if obj is MeshInstance3D and obj.mesh is ArrayMesh:
			tris+=obj.mesh.surface_get_array_index_len(0)/3
	print("Components ",count," triangles ",tris)
	assert(tris<11000)
	for i in 5:
		rack.damage_state(i*.25)
		rack._process(.12)
		rack.damage_state(i*.25)
		rack._process(.32)
		assert(not rack.is_processing())
		assert(is_equal_approx(rack._current,i*.25))
		assert(rack.position==CENTER)
		_bounds()
	rack.damage_state(-1.)
	assert(rack._current==0.)
	assert(rack._posts[0].transform.is_equal_approx(Transform3D.IDENTITY))
	if DisplayServer.get_name()=="headless":
		quit()
		return
	rack.free()
	var room=load("res://scripts/warrens.gd").new()
	root.add_child(room)
	room.material.shader=room.STONE
	room.rng.seed=555
	room._lighting()
	room.build_gym()
	rack=room.rack as Rack
	assert(rack.global_position==CENTER)
	room.gym.set_lockdown(true)
	room.gym.set_barbell(false)
	var effects=load("res://scripts/fx.gd").new()
	root.add_child(effects)
	effects.ring(Vector2(CENTER.x,CENTER.z),1.68,Color("ff6147"),.25,true)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	await _shot("top",3.24)
	await _shot("front",2.72,Vector3(3,6,17))
	await _shot("play",13.4,GAME,Vector3(-1,.44,.3))
	for i in 4:
		rack.damage_state(.25*(i+1))
		rack.set_process(false)
		rack._process(.13)
		rack.set_process(false)
		await _shot("hit"+str(i+1),3.48)
		rack._process(.31)
		await _shot("settled"+str(i+1),3.67)
	room.gym.set_lockdown(false)
	await _shot("after",12.)
	rack.damage_state(0.)
	await _shot("reset",3.24)
	quit()

func _bounds() -> void:
	var bounds:=AABB(Vector3.ZERO,Vector3.ZERO)
	for obj in rack.get_children():
		if obj is MeshInstance3D and obj.mesh is ArrayMesh:
			for v in obj.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var p:Vector3=obj.transform*v
				assert(p.is_finite())
				bounds=bounds.expand(p)
	print("Damage ",rack._current," bounds ",bounds)
	assert(bounds.position.y>=-.04 and bounds.end.y<1.90)
	assert(bounds.end.x<=1.55 and bounds.position.x>=-1.55)

func _shot(label:String,span:float,view:=GAME,offset:=Vector3(0,.78,0)) -> void:
	cam.size=span
	cam.position=CENTER+offset+view
	cam.look_at(CENTER+offset)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var status:=root.get_texture().get_image().save_png("res://build/rack-"+label+".png")
	print(label," ",error_string(status))
	assert(status==OK)
