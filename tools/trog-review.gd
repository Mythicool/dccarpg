extends SceneTree

const Reptile = preload("res://scripts/trog.gd")
const TYPES = ["pygmy","basher","virtuoso"]
var pack: Array[Reptile] = []
var cam: Camera3D

func _initialize():
	call_deferred("_inspect")

func _inspect():
	for i in 12:
		var kind: String = TYPES[i%3]
		var unit := Reptile.new()
		root.add_child(unit)
		pack.append(unit)
		unit.position = Vector3((i%3-1)*1.83,0,(i/3)*2.65)
		unit.rotation.y = i*.69
		var placement := unit.transform
		unit.setup(kind)
		unit.setup(kind)
		unit._phase = float(i)
		assert(unit.get_child_count()==1)
		var mesh: ArrayMesh = unit.get_child(0).mesh
		if i<3:
			var bounds := mesh.get_aabb()
			var tris := mesh.surface_get_array_index_len(0)/3
			print(kind," bounds ",bounds," tri ",tris)
			assert(bounds.end.y>.99 and bounds.end.y<1.85)
			assert(absf(bounds.position.y)<.015)
			assert(tris<7500)
			assert(mesh.get_surface_count()==1)
			var arrays := mesh.surface_get_arrays(0)
			for point in arrays[Mesh.ARRAY_VERTEX]: assert(point.is_finite())
			for normal in arrays[Mesh.ARRAY_NORMAL]: assert(normal.is_finite())
		else:
			assert(mesh==pack[i%3].get_child(0).mesh)
			assert(unit._mat!=pack[i%3]._mat)
		unit.pose(.1,1.,.35,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").x>.99)
		unit.pose(.2,0.,.5,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").y>.99)
		if kind=="virtuoso":
			for v in [0.,1.3,4.57]:
				unit.reach=v
				unit.pose(.2,0.,.5,0.,0.,0.)
				assert(is_equal_approx(unit._mat.get_shader_parameter("tip"),v))
		unit.pose(.3,1.,.5,1.,0.,1.)
		assert(unit._mat.get_shader_parameter("stride")==Vector4(0,0,0,1))
		assert(unit._mat.get_shader_parameter("action")==Vector4(0,0,0,1))
		assert(placement==unit.transform)
	var start := Time.get_ticks_usec()
	for i in 360:
		for unit in pack:
			unit.pose(i/60.,.74,(i%60)/60.,0.,0.,0.)
	print("Mean microseconds per dozen pose calls ",(Time.get_ticks_usec()-start)/360.)
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101318")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.world_3d.environment = env
	var key := DirectionalLight3D.new()
	key.light_color = Color("a4cce8")
	key.light_energy = .76
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 25.
	root.add_child(key)
	key.look_at(Vector3(4.5,-8.,4.3),Vector3.UP)
	var warm := OmniLight3D.new()
	warm.light_energy = 2.8
	warm.light_color = Color("ffaa66")
	warm.position = Vector3(1.,2.5,1.8)
	warm.omni_range = 6.
	root.add_child(warm)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.,40.)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("534e4a")
	plane.material = stone
	ground.mesh = plane
	root.add_child(ground)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	var game := Vector3(8,16,13)
	for i in 12:
		pack[i].pose(.21,1.,0.,0.,0.,0.)
	await _shot("play",Vector3(0,.63,3.9),game,13.4*root.size.y/900.)
	for i in 12:
		pack[i].visible = i<3
		pack[i].rotation.y = 0.
		pack[i].pose(.11,0.,0.,0.,0.,0.)
	var mid := Vector3(0,.81,0)
	await _shot("front",mid,Vector3(0,.065,1),3.)
	await _shot("angle",mid,Vector3(.49,.43,1),3.12)
	await _shot("game",mid,game,3.94)
	for i in 3: pack[i].rotation.y = PI
	await _shot("back",mid,Vector3(.21,.65,1),3.15)
	for i in 3:
		pack[i].rotation.y = 0.
		pack[i].pose(.11,0.,.35,0.,0.,0.)
	await _shot("raised",mid,Vector3(.65,.32,1),3.31)
	for i in 3:
		pack[i].position.x = (i-1.)*2.33
		pack[i].rotation.y = PI*.5
		pack[i].pose(.11,0.,0.,0.,0.,0.)
	await _shot("side",mid,Vector3(0,.09,1),4.)
	for label in ["wind","swing","strike","down"]:
		for i in 3:
			var value: float = {"wind":.35,"swing":.447,"strike":.51,"down":0.}[label]
			pack[i].reach = 1.9
			pack[i].pose(.11,0.,value,0.,0.,1. if label=="down" else 0.)
		await _shot(label,mid+Vector3(.43,0,0),Vector3(.14,.33,1),4.79)
	await _shot("settle",Vector3(0,.23,0),Vector3(0,.05,1),4.3)
	pack[0].visible = false
	pack[1].visible = false
	pack[2].reach = 4.57
	pack[2].position.x = 0.
	pack[2].pose(.11,0.,.5,0.,0.,0.)
	await _shot("lash",Vector3(1.64,.84,0),Vector3(0,.12,1),3.63)
	pack[2].reach = 0.
	pack[2].pose(.11,0.,.5,0.,0.,0.)
	await _shot("bite",Vector3(0,.84,0),Vector3(.34,.25,1),2.18)
	pack[2].rotation.y = 0.
	pack[2].pose(.11,0.,0.,0.,0.,0.)
	await _shot("gaze",Vector3(0,1.28,.4),Vector3(-.61,.15,1),.81)
	quit()

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized()*13.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://build/trog-"+label+".png")
	print(label," ",error_string(status))
	assert(status == OK)
