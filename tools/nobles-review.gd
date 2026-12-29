extends SceneTree
const Noble = preload("res://scripts/nobles.gd")
var pack: Array[Noble] = []
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_inspect")

func _inspect() -> void:
	for i in 16:
		var kind := "courtier" if i%2 else "knight"
		var unit := Noble.new()
		pack.append(unit)
		root.add_child(unit)
		unit.position = Vector3((i%4-1.5)*1.87,0,(i/4)*2.16)
		unit.rotation.y = i*.73
		var placement := unit.transform
		unit.setup(kind)
		unit.setup(kind)
		unit._phase = float(i)
		assert(unit.get_child_count()==1)
		var mesh: ArrayMesh = unit.get_child(0).mesh
		if i<2:
			var bounds := mesh.get_aabb()
			var tris := mesh.surface_get_array_index_len(0)/3
			print(kind," bounds ",bounds," tri ",tris)
			assert(bounds.end.y>1.23 and bounds.end.y<1.45)
			assert(absf(bounds.position.y)<.02)
			assert(tris<6500)
			assert(mesh.get_surface_count()==1)
			var arrays := mesh.surface_get_arrays(0)
			for point in arrays[Mesh.ARRAY_VERTEX]: assert(point.is_finite())
		else:
			assert(mesh==pack[i%2].get_child(0).mesh)
			assert(unit._mat!=pack[i%2]._mat)
		unit.pose(.1,1.,.34,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").x>.99)
		unit.pose(.2,0.,.5,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").y>.99)
		unit.pose(.3,1.,.5,1.,0.,1.)
		assert(unit._mat.get_shader_parameter("motion")==Vector4.ZERO)
		assert(unit._mat.get_shader_parameter("action")==Vector4(0,0,0,1))
		assert(unit._mat.get_shader_parameter("lid")==1.)
		assert(placement==unit.transform)
	var start := Time.get_ticks_usec()
	for i in 300:
		for unit in pack: unit.pose(i/60.,.74,(i%60)/60.,0.,0.,0.)
	print("Mean microseconds per 16 pose calls ",(Time.get_ticks_usec()-start)/300.)
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101318")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .28
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.world_3d.environment = env
	var key := DirectionalLight3D.new()
	key.light_color = Color("bba9f9")
	key.light_energy = .72
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 25.
	root.add_child(key)
	key.look_at(Vector3(4.5,-8.,4.3),Vector3.UP)
	var warm := OmniLight3D.new()
	warm.light_energy = 1.95
	warm.light_color = Color("ffb599")
	warm.position = Vector3(1.,2.5,1.8)
	warm.omni_range = 6.
	root.add_child(warm)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.,40.)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("423d4c")
	plane.material = stone
	ground.mesh = plane
	root.add_child(ground)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	var game := Vector3(8,16,13)
	for unit in pack: unit.pose(.21,1.,0.,0.,0.,0.)
	await _shot("play",Vector3(0,.64,3.16),game,13.4*root.size.y/900.)
	for i in 16:
		pack[i].visible = i<2
		pack[i].rotation.y = 0.
		pack[i].position.x = (i-.5)*1.71
		pack[i]._phase = 0.
		pack[i].pose(0.,0.,0.,0.,0.,0.)
	var mid := Vector3(0,.69,0)
	await _shot("front",mid,Vector3(0,.061,1),1.97)
	await _shot("angle",mid,Vector3(.51,.43,1),2.15)
	await _shot("game",mid,game,2.82)
	for i in 2: pack[i].rotation.y = PI
	await _shot("back",mid,Vector3(.21,.61,1),2.3)
	for i in 2: pack[i].rotation.y = PI*.5
	await _shot("side",mid,Vector3(0,.09,1),1.95)
	for i in 2:
		pack[i].rotation.y = 0.
		pack[i]._phase = 3.*i
		pack[i].pose(.36,1.,0.,0.,0.,0.)
	await _shot("stagger",mid,Vector3(.43,.17,1),2.27)
	for i in 2: pack[i].pose(.11,0.,.5,0.,0.,0.)
	await _shot("shove",mid,Vector3(.71,.29,1),2.33)
	for i in 2: pack[i].pose(.11,0.,0.,0.,0.,1.)
	await _shot("down",Vector3(0,.18,-.26),game,2.87)
	await _shot("settle",Vector3(0,.24,-.26),Vector3(.43,.07,1),2.2)
	quit()

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized()*12.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://build/nobles-"+label+".png")
	print(label," ",error_string(status))
	assert(status == OK)
