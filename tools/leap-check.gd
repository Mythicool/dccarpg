extends SceneTree
## Isolated pose check. The level (simulated here) drives Donut's trajectory.
const Cat = preload("res://scripts/actors.gd")
var errors := 0
var camera: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, reason: String) -> void:
	if ok: return
	if errors < 6: push_error(reason)
	errors += 1

func _cat(kind := "donut_early", dressed := true) -> Cat:
	var cat := Cat.new()
	root.add_child(cat)
	cat.setup(kind)
	cat.set_pass(dressed)
	cat.phase = .42
	return cat

func _height(p: float, peak: float) -> float:
	var u := clampf((p-.14)/.7,0.,1.)
	return 4.*peak*u*(1.-u)

func _test(kind: String, dressed: bool, peak: float) -> void:
	var cat := _cat(kind,dressed)
	var idle := _cat(kind,dressed)
	var points := {}
	for joint in cat.rig.values():
		if joint is MeshInstance3D and joint.is_visible_in_tree():
			points[joint] = joint.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var worst := INF
	var lowest := []
	var contact := 0.
	var drift := 0.
	var stance := {}
	var extension := 0.
	for i in 201:
		var p := i*.005
		var t := .38+p
		cat.position = Vector3(913.,_height(p,peak),93.)
		cat.rotation.y = .6
		cat.pose(t,0.,0.,0.,0.,0.)
		var tr := cat.transform
		var hip := cat.root.transform
		cat.donut_leap(p,peak)
		check(cat.transform==tr and cat.root.transform==hip,"level movement overwritten")
		for joint: Node3D in points:
			var xform := joint.global_transform
			check(xform.is_finite(),"invalid joint "+str(joint.name))
			var paw := joint.name.begins_with("paw")
			if not paw and (xform*joint.get_aabb()).position.y > .015: continue
			var low := INF
			for v in points[joint]:
				low = minf(low,(xform*v).y)
			if low < worst:
				lowest = [joint.name,p]
				worst = low
			if paw and (p<=.10 or p>=.88): contact = maxf(contact,absf(low))
			if paw and (p<=.10 or p>=.89):
				var paw_pos := xform.origin
				if i==0: stance[joint] = paw_pos
				drift = maxf(drift,paw_pos.distance_to(stance[joint]))
		if i==98:
			var front := cat.to_local(cat.rig.pawarmR.global_position)
			var rear := cat.to_local(cat.rig.pawlegR.global_position)
			extension = front.z-rear.z
		# Test interruption on every tick, even when the actor is still aloft.
		cat.pose(t,.82,0.,0.,0.,0.)
		idle.stride = cat.stride
		idle.last_t = t
		idle.pose(t,.82,0.,0.,0.,0.)
		for key in cat.rig:
			check(cat.rig[key].transform.is_equal_approx(idle.rig[key].transform),"pose residue in "+key)
	print(kind," gear=",dressed," peak=",peak," lowest=",worst," on ",lowest," stance error=",contact," drift=",drift," reach=",extension)
	check(worst>-.002,"floor intersection")
	check(contact<.002 and drift<.0002,"slipping stance")
	check(extension>.96,"pounce too short")
	cat.free()
	idle.free()

func _shot(label: String, focus: Vector3, ray: Vector3, span: float) -> void:
	camera.position = focus+ray.normalized()*12.
	camera.look_at(focus)
	camera.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/leap-%s.png"%label
	check(root.get_texture().get_image().save_png(path)==OK,"save image")
	print(path)

func _run() -> void:
	_test("donut_early",true,1.85)
	_test("donut_early",false,.36)
	_test("donut",true,.83)
	print("LEAP CHECKS ",errors," failures over 603 poses")
	if DisplayServer.get_name()=="headless":
		quit(errors)
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("343442")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a3b7e1")
	env.ambient_light_energy = .34
	root.world_3d.environment = env
	for d in [Vector3(-.84,1.5,1.85),Vector3(1.5,1,-1.2)]:
		var light := DirectionalLight3D.new()
		root.add_child(light)
		light.position = d
		light.look_at(Vector3.ZERO)
		light.light_color = Color("ffe7c9") if d.z>0 else Color("97d8ff")
		light.light_energy = .75 if d.z>0 else .94
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 18
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(36,36)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("4a4553")
	ground.material_override = material
	root.add_child(ground)
	var cats := []
	for i in 5:
		var cat := _cat()
		cats.append(cat)
		var p: float = [.108,.28,.49,.706,.89][i]
		cat.position = Vector3(0.,_height(p,1.8),(i-2)*2.13)
		cat.pose(.38+p,0.,0.,0.,0.,0.)
		cat.donut_leap(p,1.8)
	await _shot("profile",Vector3(0.,1.46,-.28),Vector3(-3.,.2,0.),6.)
	await _shot("game",Vector3(0.,1.15,-.28),Vector3(8.,16.,13.),11.9)
	for i in 5:
		cats[i].visible = i==2
	var apex := Vector3(0.,2.26,-.3)
	await _shot("catch",apex,Vector3(-2.,.56,1.37),1.38)
	await _shot("front",apex+Vector3.BACK*.4,Vector3(.29,-.38,1.6),1.33)
	quit(errors)
