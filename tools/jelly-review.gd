extends SceneTree

const Mob = preload("res://scripts/jelly.gd")
var units: Array[Mob] = []
var camera: Camera3D
var tag := ""
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		if failures<5: push_error(label)
		failures += 1

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): tag = args[0]+"-"
	var triangles := 0
	for i in 12:
		var unit := Mob.new()
		root.add_child(unit)
		units.append(unit)
		unit.position = Vector3((i%3-1)*1.91,0.,(i/3)*2.31)
		unit.rotation.y = .532*i
		var placement := unit.transform
		unit.setup("jelly")
		unit.setup("jelly")
		unit._phase = i*.412
		check(unit.get_child_count()==2,"two surfaces")
		for m in 2:
			var mesh: ArrayMesh = unit.get_child(m).mesh
			if i==0:
				var bounds := mesh.get_aabb()
				var count := mesh.surface_get_array_index_len(0)/3
				triangles += count
				print(unit.get_child(m).name," bounds ",bounds," triangles ",count)
				var arrays := mesh.surface_get_arrays(0)
				for vertex in arrays[Mesh.ARRAY_VERTEX]:
					check(vertex.is_finite() and vertex.y>.1 and vertex.y<1.86,"out-of-range vertex")
				for n in arrays[Mesh.ARRAY_NORMAL]:
					check(n.is_finite() and n.length()>.9,"bad normal")
				for j in arrays[Mesh.ARRAY_INDEX]:
					check(j>=0 and j<arrays[Mesh.ARRAY_VERTEX].size(),"mesh index")
			else:
				check(mesh==units[0].get_child(m).mesh,"mesh not shared")
				check(unit._mats[m]!=units[0]._mats[m],"shared animation state")
		unit.pose(.21,1.,.4,0.,0.,0.)
		check(unit._mats[0].get_shader_parameter("state").x>.99,"wind-up")
		unit.pose(.27,.5,.5,.2,0.,0.)
		check(unit._mats[0].get_shader_parameter("state").y>.99,"pulse")
		check(unit._mats[0].get_shader_parameter("state").z>.19,"hurt")
		unit.pose(.77,1.,.5,1.,0.,.745)
		check(unit._mats[0].get_shader_parameter("motion").w>.99,"bounce")
		unit.pose(1.,1.,.5,1.,0.,1.)
		check(unit._mats[0].get_shader_parameter("state")==Vector4(0.,0.,0.,1.),"death")
		check(unit.transform==placement,"actor placement")
	var start := Time.get_ticks_usec()
	for frame in 360:
		for unit in units:
			unit.pose(frame/60.,.68,(frame%60)/60.,.16,0.,0.)
	print("Mean usec per dozen ",(Time.get_ticks_usec()-start)/360.," combined triangles ",triangles)
	check(triangles<8500,"triangle budget")
	print("JELLY CHECKS ",failures," failures")
	if DisplayServer.get_name()=="headless":
		quit(failures)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("151321")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .29
	root.world_3d.environment = env
	var shadow := DirectionalLight3D.new()
	shadow.light_color = Color("afd6ff")
	shadow.light_energy = .69
	shadow.shadow_enabled = true
	shadow.directional_shadow_max_distance = 22.
	root.add_child(shadow)
	shadow.look_at(Vector3(3.,-7.,4.),Vector3.UP)
	var warm := OmniLight3D.new()
	warm.light_color = Color("ff956a")
	warm.light_energy = 2.3
	warm.omni_range = 7.
	warm.position = Vector3(1.8,2.8,1.5)
	root.add_child(warm)
	var ground := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(40.,40.)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("4e4344")
	floor_mesh.material = stone
	ground.mesh = floor_mesh
	root.add_child(ground)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	var game := Vector3(8.,16.,13.)
	for i in units.size():
		units[i].pose(.27,.24,[0.,.4,.5][i%3],0.,0.,0.)
	await _shot("game",Vector3(0,.91,3.46),game,13.4*root.size.y/900.)
	for i in units.size():
		units[i].visible = i<3
		units[i].rotation.y = 0.
	await _shot("group",Vector3(0.,.96,0.),Vector3(.48,.7,2.),3.48)
	units[0].hide()
	units[2].hide()
	var focus := Vector3(0.,.96,0.)
	for pose in [["front",.11,0.,0.,0.,0.],["advance",.61,1.,0.,0.,0.],["warn",.73,.1,.4,0.,0.],["pulse",.83,.1,.5,0.,0.],["hurt",1.1,0.,0.,.84,0.],["drop",1.3,0.,0.,0.,.56],["bounce",1.4,0.,0.,0.,.745],["down",1.6,0.,0.,0.,1.]]:
		units[1].pose(pose[1],pose[2],pose[3],pose[4],0.,pose[5])
		await _shot(pose[0],focus,Vector3(.38,.83,2.),2.27)
		if pose[0]=="front":
			await _shot("over",Vector3(0.,1.41,0.),game,1.66)
			await _shot("profile",focus,Vector3(-2.,.24,.11),2.27)
			units[1].get_child(1).hide()
			await _shot("inside",Vector3(0.,1.41,0.),game,1.36)
			units[1].get_child(1).show()
		if pose[0]=="down":
			await _shot("dead",Vector3(0.,.34,0.),game,1.95)
			var settled := root.get_texture().get_image().get_data()
			units[1].pose(4.8,0.,0.,0.,0.,1.)
			for i in 3: await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().get_data()==settled,"movement after death")
	print("JELLY RENDERS ",failures," failures")
	quit(failures)

func _shot(label: String, point: Vector3, offset: Vector3, span: float) -> void:
	camera.position = point+offset.normalized()*12.
	camera.look_at(point)
	camera.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/jelly-"+tag+label+".png"
	var status := root.get_texture().get_image().save_png(path)
	check(status==OK,"render "+label)
	print(path)
