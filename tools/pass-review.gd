extends SceneTree

const Actor = preload("res://scripts/actors.gd")
var cam: Camera3D
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(valid: bool, msg: String) -> void:
	if valid: return
	errors += 1
	printerr(msg)

func _run() -> void:
	var carl := Actor.new()
	var donut := Actor.new()
	var actors := [carl,donut]
	for a in actors:
		root.add_child(a)
		a.setup("carl_early" if a==carl else "donut_early")
		a.phase = .52
		a.pose(.21,0,0,0,0,0)
		check(not a.rig.desperado.visible, "Pass starts visible")
		if a==donut: check(a.rig.pelt.visible and not a.rig.crupper.visible,"Armor starts equipped")
		for state in [true,false,true]:
			a.set_pass(state)
			check(a.rig.desperado.visible == state,"Wrong tattoo state")
			if a==carl:
				check(not a.rig.sleeve.visible,"Sleeve reset")
			else:
				check(a.rig.crupper.visible==state and a.rig.pelt.visible!=state,"Wrong crupper state")
				check(a.rig.crupper.global_transform == a.body.global_transform,"Misaligned crupper")
	print("Pass checks finished with ",errors," failures")
	if DisplayServer.get_name()=="headless" or errors:
		quit(errors)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("363a45")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	root.world_3d.environment = env
	for d in [Vector3(-.84,1.5,1.85),Vector3(1.5,1,-1.2)]:
		var light := DirectionalLight3D.new()
		root.add_child(light)
		light.position = d
		light.look_at(Vector3.ZERO)
		light.light_color = Color("ffe7c9") if d.z>0 else Color("97d8ff")
		light.light_energy = .72 if d.z>0 else .97
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 18
	cam = Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	carl.hide()
	donut.set_pass(false)
	var center := Vector3(0,.48,-.06)
	var rear := Vector3(-2,1.33,-1.3)
	await _shot("before",center,rear,1.24)
	donut.set_pass(true)
	await _shot("armor",center,rear,1.24)
	await _shot("top",center,Vector3(-.7,5,0),1.35)
	await _shot("side",center,Vector3(-3,.33,.7),1.18)
	donut.pose(.41,1.,.36,0,0,0)
	await _shot("cast",center,Vector3(-.82,.52,1.),1.24)
	donut.hide()
	carl.show()
	var neck: Vector3 = carl.body.global_transform * Vector3(-.088,.692,.066)
	await _shot("neck",neck,Vector3(-2.,.04,1.3),.33)
	carl.pose(.4,1.,.41,0.,0.,0.)
	neck = carl.body.global_transform * Vector3(-.088,.692,.066)
	await _shot("punch",neck,Vector3(-2.,.42,1.3),.63)
	donut.show()
	donut.position.x = 1.36
	donut.rotation.y = -2.27
	for a in actors: a.pose(.64,0.,0.,0.,0.,0.)
	await _shot("party",Vector3(.61,.92,0),Vector3(8,16,13),2.95)
	await _shot("game",Vector3(.61,.92,0),Vector3(8,16,13),13.4 * root.size.y / 900.)
	quit(errors)

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized() * 9.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://tools/temp/pass-"+label+".png")
	check(status==OK, "Save failed")
	print(label, " ", shot.get_size(), " ", error_string(status))
