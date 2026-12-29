extends SceneTree
## Exercise the real campaign, then show the two native outfits under matched
## lighting. A Draft tag inspects a scratch pack in the actor studio alone.
## Use DraftCompare after a DONUT_GAME_FUR=compare preview bake and pack.
const Actor = preload("res://scripts/actors.gd")
const LIVE := "res://assets/donut.res"
const SCRATCH := "res://tools/temp/donut/"
var tag := ""
var camera: Camera3D
var lights: Node3D
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--fresh") or DisplayServer.get_name() == "headless":
		push_error("Use the F-local preview runner")
		quit(1)
		return
	tag = args[args.size()-1]
	var path := LIVE
	if tag.begins_with("Draft"):
		path = SCRATCH + "preview.res"
		Actor._donut_asset = load(path)
	var model := load(path)
	print("Live view ", path)
	seed(905)
	if path == LIVE:
		var game = load("res://main.tscn").instantiate()
		game.SAVE = ProjectSettings.globalize_path(SCRATCH + "live-test.json")
		game.auto_test = true
		game.fx.quiet = true
		root.add_child(game)
		game.set_process(false)
		if game.cat.rig.head.mesh != model.get_meta(&"joints").head:
			push_error("The campaign did not bind the authored Donut head")
			quit(1)
			return
		game.cat.phase = .42
		game.cat.pose(.31, 0., 0., 0., 0., 0.)
		camera = game.cam
		await _capture("game")
		game.hud.hide()
		var target: Vector3 = game.cat.global_position + Vector3.UP*.52
		await _shot("detail",target,Vector3(.15,.48,1.),1.42)
		game.free()
		await process_frame

	_lighting()
	var story := _actor("donut_early")
	var royal := _actor("donut")
	if royal.rig.head.mesh != model.get_meta(&"royal").head:
		push_error("The bonus actor did not bind the royal Donut head")
		quit(1)
		return
	story.position.x = -.56
	royal.position.x = .56
	story.rotation.y = .29
	royal.rotation.y = -.39
	royal.set_pass(false)
	await _shot("outfits",Vector3(0,.565,0),Vector3(0,.24,1),1.47)
	if tag.begins_with("DraftCompare"):
		var before: Resource = load(SCRATCH + "control.res")
		var compare := _actor("donut_early")
		for key in before.get_meta(&"joints"):
			compare.rig[key].mesh = before.get_meta(&"joints")[key]
		compare.position.x = -.458
		story.position.x = .458
		royal.hide()
		story.rotation.y = 0.
		await _shot("compare",Vector3(0,.623,.29),Vector3(.05,.194,1),.958)
		story.rotation.y = -.49
		compare.rotation.y = -.49
		await _shot("compare-side",Vector3(-.095,.57,-.11),Vector3(0,.122,1),1.38)
		compare.free()
	story.hide()
	royal.show()
	royal.position = Vector3.ZERO
	royal.rotation.y = 0.
	await _shot("royal",Vector3(0,.55,-.08),Vector3(1.,.24,.69),1.37)
	await _shot("back",Vector3(0,.52,-.095),Vector3(.73,.57,-1.),1.54)
	royal.hide()
	story.show()
	story.position = Vector3.ZERO
	story.rotation.y = 0.
	story.set_pass(true)
	await _shot("armor",Vector3(0,.52,-.12),Vector3(-1.,.36,.67),1.32)
	story.pose(.55,0.,0.,0.,0.,0.)
	await _shot("blink",story.head.global_position+Vector3(0,.052,.09),Vector3(.09,.23,1),.806)
	story.pose(1.64,0.,.46,0.,0.,0.)
	await _shot("cast",Vector3(0,.62,-.12),Vector3(.38,.37,1.),1.54)
	story.pose(2.5,0.,0.,0.,0.,0.)
	story.position.y = 1.2
	story.donut_leap(.31,1.85)
	await _shot("spring",story.body.global_transform*Vector3(0,-.025,.39),Vector3(.13,.42,1.),.80)
	story.pose(2.5,0.,0.,0.,0.,0.)
	story.donut_leap(.49,1.2)
	await _shot("leap",Vector3(0,1.66,-.29),Vector3(-1.,.26,.64),1.32)
	story.position.y = 0.
	story.pose(2.91,0.,0.,0.,0.,0.)
	story.injured()
	await _shot("rest",Vector3(0,.29,-.21),Vector3(-1.,.57,.89),1.28)
	story.pose(2.72,0.,0.,0.,0.,0.)
	story.bite(.54)
	await _shot("bite",story.head.global_position + Vector3(0,-.32,-.13),Vector3(-.62,.62,1.),1.68)

	var studio := preload("res://scripts/studio.gd").new()
	lights.hide()
	root.add_child(studio)
	studio.build()
	var carl := _actor("carl_early")
	carl.position = Vector3(-.55,.696,.115)
	story.position = Vector3(.72,.696,.115)
	carl.set_pass(true)
	carl.set_pads(true)
	carl.set_gauntlet(true,false)
	for who in [carl,story]:
		who.pose(.4,0.,0.,0.,0.,0.)
		who.interview(.4,who == story)
	await _shot("interview",Vector3(0,1.18,.1),Vector3(0,.18,1),2.61)
	print("LIVE DONUT ",failures," failures")
	quit(1 if failures else 0)

func _actor(kind: String) -> Actor:
	var actor := Actor.new()
	root.add_child(actor)
	actor.setup(kind)
	actor.phase = .42
	actor.pose(.31,0.,0.,0.,0.,0.)
	return actor

func _capture(label: String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/donut/%s-%s.png" % [tag,label]
	var err := root.get_texture().get_image().save_png(path)
	if err != OK:
		push_error("Capture failed " + path)
		failures += 1
	else:
		print(path)

func _shot(label: String, target: Vector3, ray: Vector3, span: float) -> void:
	camera.position = target + 6. * ray.normalized()
	camera.look_at(target)
	camera.size = span
	await _capture(label)

func _lighting() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	lights = Node3D.new()
	root.add_child(lights)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("292539")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c4c5e6")
	env.ambient_light_energy = .24
	root.world_3d.environment = env
	for d in [Vector3(-.84,1.5,1.85),Vector3(1.5,1,-1.2)]:
		var light := DirectionalLight3D.new()
		lights.add_child(light)
		light.position = d
		light.look_at(Vector3.ZERO)
		light.light_color = Color("ffe7c9") if d.z>0 else Color("97d8ff")
		light.light_energy = .55 if d.z>0 else .68
		light.shadow_enabled = true
		light.directional_shadow_max_distance = 14
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(32,32)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("292439")
	plane.material_override = material
	lights.add_child(plane)
