extends SceneTree
## Independent matched views of the first-floor models after joining Meadow Lark.
const Actor = preload("res://scripts/actors.gd")
var camera: Camera3D
var tag: String

func _initialize() -> void:
	call_deferred("_run")

func _shot(label: String, center: Vector3, direction: Vector3, span: float) -> void:
	camera.position = center + direction.normalized() * 9.
	camera.look_at(center)
	camera.size = span
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "res://build/party4-%s-%s.png" % [tag,label]
	assert(image.save_png(path)==OK)
	print(path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	tag = args[0] if args.size() else "review"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("373843")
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
	var floor_model := MeshInstance3D.new()
	floor_model.mesh = PlaneMesh.new()
	floor_model.mesh.size = Vector2(32,32)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("4a4553")
	floor_model.material_override = material
	root.add_child(floor_model)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	var carl := Actor.new()
	var cat := Actor.new()
	for a in [carl,cat]:
		root.add_child(a)
		a.setup("carl_early" if a==carl else "donut_early")
		a.set_pads(true)
		a.set_pass(true)
		a.position.x = -.73 if a==carl else .73
		a.phase = .13 if a==carl else 2.63
		a.pose(.17,0,0,0,0,0)
	var middle := Vector3(0,.97,0)
	if tag.begins_with("talk"):
		carl.position = Vector3(-.55,.696,.115)
		cat.position = Vector3(.72,.696,.115)
		carl.set_gauntlet(true,false)
		var studio = load("res://scripts/studio.gd").new()
		root.add_child(studio)
		studio.build()
		for i in 3:
			for a in [carl,cat]:
				var t: float = [.74,.37,.4][i]
				a.pose(t,0.,0.,0.,0.,0.)
				a.interview(t,(i==1 and a==carl) or (i==2 and a==cat))
			await _shot("both"+str(i),Vector3(0,1.21,0),Vector3(0,.5,3.),2.63)
			await _shot("high"+str(i),Vector3(0,1.21,0),Vector3(-1.2,2.5,4),3.06)
			if i==0:
				await _shot("profile",Vector3(0,1.21,0),Vector3(-3.,.65,1.),2.77)
			else:
				var actor: Node3D = carl if i==1 else cat
				await _shot("close"+str(i),actor.head.global_position+Vector3.UP*.086,Vector3(-.4,.34,4.),.882)
		quit()
		return
	if tag.begins_with("rescue"):
		carl.hide()
		cat.position = Vector3.ZERO
		cat.pose(.57,0.,0.,0.,0.,.86)
		cat.injured()
		await _shot("down",Vector3(0,.31,-.18),Vector3(-2.,.43,3.),1.05)
		await _shot("side",Vector3(0,.31,-.26),Vector3(-3.,.16,.33),1.23)
		await _shot("over",Vector3(0,.31,-.26),Vector3(8.,16.,13.),1.83)
		for i in 3:
			cat.pose(.7+i*.16,0.,0.,0.,0.,0.)
			cat.bite([.27,.537,.89][i])
			await _shot("bite"+str(i),Vector3(0,cat.root.position.y,-.07),Vector3(-1.1,.27,2.),1.71)
		cat.hide()
		carl.show()
		carl.position = Vector3(2.6,0.,0.)
		carl.rotation.y = -PI*.5
		carl.set_gauntlet(true,false)
		var wedge = load("res://scripts/speedbump.gd").new()
		root.add_child(wedge)
		wedge.build()
		wedge.set_stage(3)
		for i in 2:
			carl.pose(.6+i*.14,0.,.38*i,0.,0.,0.)
			carl.thrust_spear(.38*i)
			wedge.hide()
			await _shot("pole"+str(i),Vector3(2.16,1.11,0),Vector3(-.8,.66,2.),2.81)
			wedge.show()
			await _shot("slot"+str(i),Vector3(2.06,1.02,0),Vector3(-.63,2.,3.),2.84)
			await _shot("tip"+str(i),Vector3(2.14,1.21,-.26),Vector3(2.,2.,1.),2.61)
		quit()
		return
	if tag.begins_with("bar"):
		cat.hide()
		carl.position = Vector3.ZERO
		var gym = load("res://scripts/gym.gd").new()
		gym.material.shader = gym.STONE
		var bar = gym.make_barbell()
		root.add_child(bar)
		gym.free()
		for label in ["hold","load","impact","release","roll"]:
			var swing: float = {"hold":0.,"load":.15,"impact":.372,"release":.72,"roll":0.}[label]
			carl.pose(.3+swing,0.,swing,0.,.41 if label=="roll" else 0.,0.)
			carl.hold_bar(swing)
			bar.global_transform = carl.bar_grip()
			await _shot(label,middle,Vector3(-1.3,.91,2.),2.39)
			await _shot(label+"-over",middle,Vector3(8,16,13),3.56)
			if label=="hold":
				await _shot("hands",bar.global_position,Vector3(0,1.5,3.),.75)
		quit()
		return
	await _shot("front",middle,Vector3(0,.02,4),2.35)
	await _shot("angle",middle,Vector3(2,1.1,4),2.37)
	await _shot("back",middle,Vector3(-1.4,1.5,-4),2.52)
	await _shot("game",middle,Vector3(8,16,13),13.4*root.size.y/900.)
	for actor in [carl,cat]:
		carl.visible = actor==carl
		cat.visible = actor==cat
		var focus: Vector3 = actor.head.global_position + Vector3.UP*(.17 if actor==carl else .045)
		var span := .565 if actor==carl else .943
		for i in 2:
			var view := Vector3(-.74,.23,3) if i==0 else Vector3(-3,.24,.12)
			await _shot(actor.kind+str(i),focus,view,span)
	carl.hide()
	var center := Vector3(.73,.57,-.12)
	await _shot("cat",center,Vector3(-3,.91,1.76),1.41)
	cat.pose(.42,.1,.48,0.,0.,0.)
	await _shot("cast",center,Vector3(-.87,.46,1.2),1.44)
	cat.hide()
	carl.show()
	for i in 2:
		carl.last_t=.4
		carl.stride = PI*(i+.54)
		carl.pose(.4,1.,0.,0.,0.,0.)
		await _shot("stride"+str(i),Vector3(-.73,.95,-.14),Vector3(-3,1.4,1.3),2.27)
	carl.pose(.5,.1,.46,0.,0.,0.)
	await _shot("strike",Vector3(-.73,.98,.01),Vector3(-2.5,.82,2.2),2.33)
	for mode in ["bracer","gauntlet","punch"]:
		carl.set_gauntlet(true,mode!="bracer")
		carl.pose(carl.last_t+.24,0.,.484 if mode=="punch" else 0.,0.,0.,0.)
		var focus: Vector3 = carl.rig.elbowL.global_transform*Vector3(0,-.318,0)
		await _shot(mode,focus,Vector3(-2.,.92,1.3),.691)
		await _shot(mode+"-full",Vector3(-.73,.98,.01),Vector3(-1.26,.42,1.91),2.31)
	cat.show()
	await _shot("battle",middle,Vector3(8,16,13),13.4*root.size.y/900.)
	quit()
