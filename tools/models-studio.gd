extends SceneTree

const Actor = preload("res://scripts/actors.gd")
var cam: Camera3D
var actors := []
var tag: String

func _initialize():
	call_deferred("shoot")

func photo(label: String, target: Vector3, offset: Vector3, size: float):
	cam.size = size
	cam.position = target + offset.normalized() * 9.0
	cam.look_at(target)
	for i in 3:
		await process_frame
	var path := OS.get_environment("TEMP").path_join("models-"+tag+"-"+label+".png")
	print("Capturing ", path)
	root.get_texture().get_image().save_png(path)

func shoot():
	var args := OS.get_cmdline_user_args()
	tag = args[0]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("363a45")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = 0.31
	root.world_3d.environment = env
	for d in [Vector3(-.84,1.5,1.85), Vector3(1.5,1,-1.2)]:
		var light := DirectionalLight3D.new()
		root.add_child(light)
		light.position = d
		light.look_at(Vector3.ZERO)
		light.light_color = Color("ffe7c9") if d.z>0 else Color("97d8ff")
		light.light_energy = .72 if d.z>0 else .97
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 18
	var ground := MeshInstance3D.new()
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(60,60)
	ground.mesh = floor_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("55535a")
	ground.material_override = mat
	root.add_child(ground)
	for i in range(1,args.size()):
		var actor := Actor.new()
		root.add_child(actor)
		actor.setup(args[i])
		actor.phase = .123 if actor.hip_height>.7 else 2.04
		actor.position.x = (i-1-(args.size()-2)*.5) * 1.73
		actor.pose(.17,0,0,0,0,0)
		actors.append(actor)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	var span := 2.43 if actors.size()<=2 else 4.35
	var center := Vector3(0,1,0)
	await photo("front",center,Vector3(0,.08,4),span)
	await photo("angle",center,Vector3(2,1.3,4),span)
	await photo("play",center,Vector3(0,16,13),11.0)
	await photo("back",center,Vector3(-2,1.5,-4),span)
	for a in actors:
		var focus: Vector3 = a.head.global_position + Vector3.UP * (.16 if a.hip_height>.7 else .055)
		await photo(a.kind,focus,Vector3(-.62,.26,3),.81)
		await photo(a.kind+"-side",focus,Vector3(3,.32,.6),.86)
	for pair in [["strike",0,.48,0],["run",1,0,0],["roll",0,0,.49],["ride",0,0,0]]:
		for a in actors:
			for j in 9:
				a.pose(.4+j*.016,pair[1],pair[2],0,pair[3],0)
			if pair[0]=="ride":
				a.ride()
		await photo(pair[0],center,Vector3(-.74,.24,1),span)
	if actors[0].kind in ["hero","carl_early"]:
		var bike = load("res://scripts/chopper.gd").new()
		root.add_child(bike)
		bike.setup()
		bike.position = actors[0].position
		actors[1].visible = false
		await photo("grip",bike.position+Vector3(0,.95,.01),Vector3(-3,.92,1.2),2.32)
		await photo("mounted",bike.position+Vector3(0,.94,.1),Vector3(-1.4,.7,3),2.38)
	quit()
