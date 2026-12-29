extends SceneTree

const Slinger = preload("res://scripts/slinger.gd")
const GAME := Vector3(8,16,13)
var crew: Array[Slinger] = []
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	for i in 12:
		var actor := Slinger.new()
		root.add_child(actor)
		crew.append(actor)
		actor.position = Vector3((i%3-1.)*2.,0,(i/3)*2.4)
		actor.rotation.y = .77*i
		var initial := actor.transform
		actor.set_raised(i%3==2)
		actor.setup()
		actor.setup()
		assert(actor.get_child_count()==1)
		var mesh: ArrayMesh = actor.get_child(0).mesh
		var mat: ShaderMaterial = actor.get_child(0).material_override
		assert(mat.get_shader_parameter("raised")==bool(i%3==2))
		if i==0:
			var bounds := mesh.get_aabb()
			print("Base mesh ",mesh.surface_get_array_index_len(0)/3," triangles at ",bounds)
			assert(bounds.end.y>1.09 and bounds.end.y<1.24)
			assert(absf(bounds.position.y)<.017)
			assert(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<24600)
			for p in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: assert(p.is_finite())
		else:
			assert(mesh==crew[0].get_child(0).mesh)
			assert(mat!=crew[0].get_child(0).material_override)
		actor.pose(0.,0.,.36,0.,0.,0.)
		assert(mat.get_shader_parameter("shot").x>.99)
		assert(mat.get_shader_parameter("shot").y<.01)
		actor.pose(.11,0.,.5,0.,0.,0.)
		assert(mat.get_shader_parameter("shot").y>.99)
		actor.pose(.29,1.,.5,1.,1.,1.)
		assert(mat.get_shader_parameter("shot")==Vector4.ZERO)
		assert(mat.get_shader_parameter("gait")==Vector4.ZERO)
		assert(actor.transform==initial)
		actor.set_raised(true)
		actor.pose(.77,1.,0.,0.,0.,0.)
		assert(mat.get_shader_parameter("raised"))
		actor.set_raised(i%3==2)
		actor.pose(.91,.72,.1,0.,0.,0.)
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var world := preload("res://scripts/world.gd").new()
	root.add_child(world)
	world._lighting()
	world.material.shader=world.STONE
	world.rng.seed=398
	world._floor(-13,-12,28,28,Color("c3c1b9"))
	world._batch("Floor")
	var fx := preload("res://scripts/fx.gd").new()
	root.add_child(fx)
	for i in crew.size():
		fx.shadow(crew[i],.57)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	await _shot("play",13.4,Vector3(0,.55,3.62),GAME)
	for i in 12:
		crew[i].visible=i<3
		crew[i].position.x=(i-1.)*1.43
		crew[i].rotation.y=0.
		crew[i]._phase=0.
		crew[i].pose(.1,0.,i*.19,0.,0.,0.)
	world._point(Vector3(.14,2.3,1.7),Color("ffd5a5"),3.1,5.3)
	var center := Vector3(0,.59,.11)
	await _shot("front",2.35,center,Vector3(0,.048,1))
	await _shot("angle",2.44,center,Vector3(.46,.39,1))
	await _shot("game",2.67,center,GAME)
	for i in 3: crew[i].rotation.y=PI
	await _shot("back",2.29,center,Vector3(-.31,.39,1))
	for i in 3:
		crew[i].rotation.y=PI*.5
		crew[i].pose(.22,0.,[.01,.38,.51][i],0.,0.,0.)
	await _shot("side",2.54,Vector3(.17,.59,0),Vector3(0,.1,1))
	for i in 3: crew[i].pose(.17,.8,.33,0.,0.,.5*i)
	await _shot("fallen",2.61,Vector3(.17,.54,0),Vector3(.061,.43,1))
	crew[0].hide()
	crew[2].hide()
	crew[1].rotation.y=0.
	for state in [["aim",.38],["release",.5],["recoil",.66],["ready",.96]]:
		crew[1].pose(.15,0.,state[1],0.,0.,0.)
		await _shot(state[0],1.37,center,Vector3(-.84,.18,1))
	crew[1].set_raised(true)
	crew[1].pose(.15,0.,.33,0.,0.,0.)
	await _shot("raised",1.46,center,Vector3(.64,.23,1))
	quit()

func _shot(label: String, span: float, at: Vector3, offset: Vector3) -> void:
	cam.position=at+offset.normalized()*12.
	cam.size=span
	cam.look_at(at)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var status:=root.get_texture().get_image().save_png("res://build/slinger-"+label+".png")
	print(label," ",error_string(status))
	assert(status==OK)
