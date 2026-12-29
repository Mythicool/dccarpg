extends SceneTree

const Slime = preload("res://scripts/slime.gd")
const Actor = preload("res://scripts/actors.gd")
var cam: Camera3D
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(passed: bool, issue: String) -> void:
	if not passed:
		printerr(issue)
		errors += 1

func _run() -> void:
	var states := [[0.,0.,0.,0.],[1.,0.,0.,0.],[0.,.31,0.,0.],[0.,.53,0.,0.],[0.,0.,.72,0.],[0.,0.,0.,.76]]
	var units: Array[Slime] = []
	for i in states.size():
		var slime := Slime.new()
		root.add_child(slime)
		slime.position = Vector3(1.96*(i%3-1),0.,1.95*(floorf(i/3.)-.5))
		var before := slime.transform
		slime.setup("slime")
		units.append(slime)
		check(before == slime.transform, "Slime moves its root")
		check(slime.get_child(0).mesh == units[0].get_child(0).mesh, "Mesh reuse failed")
		if i>0: check(slime._material != units[0]._material, "Shared uniforms")
		slime._phase = .75
		var sample: Array = states[i]
		slime.pose(.35,sample[0],sample[1],sample[2],0.,sample[3])
	var mesh: ArrayMesh = units[0].get_child(0).mesh
	print("Slime ",mesh.surface_get_array_index_len(0)/3," triangles. Bounds ",mesh.get_aabb())
	var carl := Actor.new()
	root.add_child(carl)
	carl.setup("carl_early")
	check(not carl.rig.glove.visible and carl.rig.bare_hand.visible,"Default equipment changed")
	var alternate := Actor.new()
	root.add_child(alternate)
	alternate.setup("carl_early")
	for intact in [true,false,true]:
		carl.set_sleeve(intact)
		carl.pose(.1,0.,.47,0.,0.,0.)
		check(carl.rig.sleeve.visible == intact and carl.rig.glove.visible == intact,"Intact equipment")
		check(carl.rig.bare_hand.visible != intact and carl.rig.fray.visible != intact,"Torn equipment")
		check(carl.rig.sleeve.global_transform == carl.rig.armL.global_transform, "Upper arm drift")
		check(carl.rig.glove.global_transform == carl.rig.elbowL.global_transform, "Glove drift")
		check(not alternate.rig.glove.visible,"Equipment leaks across instances")
	print("Checks finished with ",errors," failures")
	if DisplayServer.get_name()=="headless" or errors:
		quit(errors)
		return
	carl.hide()
	alternate.hide()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101316")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.world_3d.environment = env
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("a4cce8")
	moon.light_energy = .76
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 18.
	root.add_child(moon)
	moon.look_at(Vector3(4.5,-8.,4.3))
	var torch := OmniLight3D.new()
	torch.light_energy = 2.3
	torch.light_color = Color("ffaa66")
	torch.position = Vector3(2.,1.6,1.)
	torch.omni_range = 5.
	root.add_child(torch)
	var plane := PlaneMesh.new()
	plane.size = Vector2(45,45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("534e4a")
	mat.roughness = .88
	plane.material = mat
	var floor_model := MeshInstance3D.new()
	floor_model.mesh = plane
	root.add_child(floor_model)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	var game := Vector3(8,16,13)
	await _shot("states",Vector3.UP*.5,Vector3(0,5,9),3.98)
	await _shot("game",Vector3.UP*.33,game,13.4 * root.size.y / 900.)
	for i in range(1,units.size()): units[i].hide()
	units[0].position = Vector3.ZERO
	await _shot("close",Vector3.UP*.43,game,1.7)
	await _shot("profile",Vector3.UP*.43,Vector3(.89,.21,.32),1.55)
	units[0].hide()
	carl.show()
	alternate.show()
	carl.position.x = -.67
	alternate.position.x = .67
	carl.phase = .02
	alternate.phase = .02
	for a in [carl,alternate]: a.pose(.12,0.,0.,0.,0.,0.)
	await _shot("sleeve",Vector3.UP,Vector3(-1.4,.45,3),2.55)
	for a in [carl,alternate]: a.pose(.24,0.,.495,0.,0.,0.)
	await _shot("strike",Vector3.UP,Vector3(-2.,.76,3),2.55)
	quit(errors)

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized() * 9.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://tools/temp/slime-"+label+".png")
	check(status==OK, "Save failed")
	print(label, " ", shot.get_size(), " ", error_string(status))
