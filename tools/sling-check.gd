extends SceneTree
## Isolated rig, transition and projectile handoff checks. No savegame or level loads.
const Actor = preload("res://tools/sling-actors.gd")
const Live = preload("res://scripts/actors.gd")
var camera: Camera3D
var tag := "review"
var errors := 0
var carl: Actor

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	if not ok:
		if errors<8: push_error(label)
		errors += 1

func _hands() -> void:
	var rig := carl.rig
	for hand in [[rig.wrapR,rig.support_hand],[rig.wrapL,rig.pinch,rig.bare_hand,rig.loose_hand,rig.glove,rig.gauntlet]]:
		var count := 0
		for part in hand: count += int(part.is_visible_in_tree())
		check(count==1,"extra or missing hand")

func _baseline(other: Live) -> void:
	for a in [carl,other]:
		a.set_gauntlet(true,false)
		a.stride = 0.
		a.last_t = 0.
		a.phase = .6
	for p in range(61):
		for a in [carl,other]:
			a.set_gauntlet(true,p>20)
			a.pose(p*.03,.71,(p%20)/19.,.18,(p%30)/29. if p>30 else 0.,0.)
		_hands()
		for key in other.rig:
			if key in ["sling","bandL","bandR","pouch","stone","pinch","thumb","index"]: continue
			var active: Node3D = carl.rig[key]
			var original: Node3D = other.rig[key]
			check(active.visible==original.visible,"visibility "+key)
			if active.visible: check(active.transform.is_equal_approx(original.transform),"transform "+key)

func _transitions() -> void:
	var rig := carl.rig
	carl.set_sleeve(false)
	carl.set_sling(true)
	carl.set_gauntlet(true,true,true)
	carl.pose(1.,0.,.24,0.,0.,0.)
	_hands()
	check(not rig.gauntlet.visible and rig.bracer.visible and rig.pinch.visible,"bracer retained on draw")
	carl.set_sling(false)
	_hands()
	check(rig.gauntlet.visible and not rig.sling.visible,"gauntlet restoration")
	carl.set_gauntlet(true,false)
	carl.set_sling(true)
	for i in 8:
		carl.pose(1.+i*.01,.17,.25,0.,.48 if i==0 else 0.,.47 if i==1 else 0.)
		match i:
			2: carl.interview(1.,true)
			3: carl.ride()
			4: carl.hold_bar(.13)
			5: carl.thrust_spear(.17)
			7: carl.set_sleeve(true)
		_hands()
		check(rig.sling.visible==(i==6),"sling in special pose "+str(i))
	carl.set_sling(true)
	carl.pose(1.3,0.,.24,0.,0.,0.)
	check(not rig.sling.visible and rig.glove.visible,"sling before acquisition")
	carl.set_sleeve(false)

func _test() -> void:
	var base := Live.new()
	root.add_child(base)
	base.setup("carl_early")
	_baseline(base)
	_transitions()
	var rig := carl.rig
	carl.position = Vector3(758.,.05,88.)
	carl.rotation.y = .922
	carl.set_gauntlet(true,false)
	var worst := 0.
	var worst_pose := []
	var target_error := 0.
	var mask_error := 0.
	var reach := 0.
	var max_aim := 0.
	var min_head := INF
	var wrist := 1.
	var elbow_gap := INF
	var forearm_gap := INF
	var last := Vector3.ZERO
	var leap := .0
	var abrupt := []
	for test in 4:
		for i in 241:
			var p := i/240.
			var pace := 1. if test in [1,2] else 0.
			var t := test*2.17+.39*p
			var hurt := .9 if test>=2 else 0.
			carl.set_sling(true)
			carl.set_gauntlet(true,test==1,test>0)
			carl.pose(t,pace,p,hurt,0.,0.)
			check(rig.sling.visible and rig.pinch.visible and rig.wrapR.visible,"equipped")
			_hands()
			check(rig.stone.visible==(p<Actor.SLING_RELEASE or p>=.94),"release")
			for key in ["sling","bandL","bandR","pouch","stone","pinch","thumb","index","wrapR","elbowL","elbowR","armL","armR"]:
				var tr: Transform3D = rig[key].global_transform
				check(tr.is_finite() and tr.basis.determinant()>0.,"transform "+key)
			for band: Node3D in [rig.bandL,rig.bandR]:
				var end: Vector3 = rig.pouch.global_transform*Vector3(.057*signf(band.position.x),0.,.004)
				mask_error = maxf(mask_error,end.distance_to(band.global_transform*Vector3.UP))
			var handle: Vector3 = rig.sling.global_position
			target_error = maxf(target_error,handle.distance_to(rig.wrapR.global_position))
			var tab: Vector3 = rig.pouch.global_transform*Vector3(0.,0.,-.078)
			var fingers: Vector3 = rig.pinch.global_transform*Actor.PINCH
			if p<.289 or p>.98:
				var miss := tab.distance_to(fingers)
				if miss>worst:
					worst = miss
					worst_pose = [test,p,carl.to_local(tab),carl.to_local(fingers)]
			var eye: Vector3 = rig.head.global_transform*Vector3(0.,.18,.008)
			min_head = minf(min_head,eye.distance_to(rig.pinch.global_position))
			var joint: Vector3 = rig.elbowL.global_position
			wrist = minf(wrist,joint.direction_to(rig.pinch.global_position).dot(rig.pinch.global_basis.z))
			var inner := carl.body.to_local(joint)
			var fore := carl.body.to_local(joint.lerp(rig.pinch.global_position,.45))
			elbow_gap = minf(elbow_gap,Vector2(inner.x,inner.z).length())
			forearm_gap = minf(forearm_gap,Vector2(fore.x,fore.z).length())
			var now := carl.to_local(joint)
			if i and now.distance_to(last)>leap:
				leap = now.distance_to(last)
				abrupt = [test,p]
			last = now
			if p>.249 and p<.299:
				reach = maxf(reach,carl.sling_tip().distance_to(rig.stone.global_position))
				max_aim = maxf(max_aim,absf(carl.global_basis.x.dot(rig.sling.global_basis.z)))
			if p>.4 and p<.51:
				check(fingers.distance_to(tab)>.4,"fingers follow released sling")
	carl.pose(2.,0.,Actor.SLING_RELEASE,0.,0.,0.)
	check(not rig.stone.visible and rig.pouch.global_position.distance_to(carl.sling_tip())<.0001,"handoff")
	print("Fork at release ",carl.to_local(carl.sling_tip())," full draw ",reach," lateral aiming error ",max_aim)
	print("Band error ",mask_error," left palm ",target_error," pinch ",worst," worst ",worst_pose," cheek ",min_head," wrist cosine ",wrist)
	print("Min elbow clearance ",elbow_gap," min forearm ",forearm_gap," abrupt ",leap," at ",abrupt)
	check(target_error<.0002 and mask_error<.0002,"disconnected handle or band")
	check(worst<.001,"disconnected fingers")
	check(reach>.5 and max_aim<.01,"short or off-axis draw")
	check(elbow_gap>.38 and forearm_gap>.326 and min_head>.215,"torso or cheek clearance")
	check(wrist>.91 and leap<.02,"wrist bend or elbow pop")
	for i in 64:
		carl.stride = TAU*i/64.
		for k in 13:
			carl.pose(2.,1.,k*.024,.0,0.,0.)
			var tab: Vector3 = rig.pouch.global_transform*Vector3(0.,0.,-.078)
			var fingers: Vector3 = rig.pinch.global_transform*Actor.PINCH
			check(tab.distance_to(fingers)<.0003,"pinch across strides")
	for rate in [24,30,60,90,120,144]:
		var elapsed := 0.
		var released := false
		var reloaded := false
		while elapsed<.39:
			carl.pose(2.+elapsed,.85,elapsed/.39,.0,0.,0.)
			if not rig.stone.visible and not released:
				released = true
				check(elapsed>=.145 and elapsed<.145+1./rate,"release at "+str(rate))
			if released and rig.stone.visible: reloaded = true
			elapsed += 1./rate
		carl.pose(2.39,.85,.0,.0,0.,0.)
		check(released and (reloaded or rig.stone.visible),"loop at "+str(rate))
	carl.position = Vector3.ZERO
	carl.rotation.y = 0.
	carl.set_sling(false)
	_baseline(base)
	base.free()
	print("SLING CHECKS ",errors," failures")

func _shot(label: String, center: Vector3, direction: Vector3, span: float) -> void:
	camera.position = center + direction.normalized()*9.
	camera.look_at(center)
	camera.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/sling-%s-%s.png" % [tag,label]
	check(root.get_texture().get_image().save_png(path)==OK,"save "+label)
	print(path)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty(): tag = args[0]
	carl = Actor.new()
	root.add_child(carl)
	carl.setup("carl_early")
	_test()
	if DisplayServer.get_name()=="headless":
		quit(errors)
		return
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
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	carl.set_pads(true)
	carl.set_pass(true)
	carl.set_gauntlet(true,false)
	carl.set_sling(true)
	var game := Vector3(8.,16.,13.)
	for pose in [["rest",0.],["lift",.136],["draw",.276],["flight",.333],["shot",Actor.SLING_RELEASE],["open",.462],["recover",.67],["run",.89]]:
		carl.pose(.7+pose[1]*.39,1. if pose[0]=="run" else 0.,pose[1],0.,0.,0.)
		var focus := Vector3(0.,1.44,.31)
		await _shot(pose[0],focus,Vector3(-1.53,.76,1.42),1.4)
		if pose[0] in ["rest","draw","open"]:
			await _shot(pose[0]+"-front",focus,Vector3(.16,.26,2.),1.39)
			await _shot(pose[0]+"-over",Vector3(0.,1.17,.17),game,2.51)
			await _shot(pose[0]+"-side",focus,Vector3(-2.,.36,.09),1.33)
		if pose[0]=="draw":
			await _shot("detail",carl.rig.pouch.global_position,Vector3(-.82,1.23,1.29),.71)
			await _shot("rear",focus,Vector3(.39,1.38,-1.12),1.73)
	carl.hide()
	for i in 6:
		var dummy := Actor.new()
		root.add_child(dummy)
		dummy.setup("carl_early")
		check(dummy.rig.sling.mesh==carl.rig.sling.mesh,"shared fork")
		dummy.set_pads(true)
		dummy.set_pass(true)
		dummy.set_gauntlet(true,false)
		dummy.set_sling(true)
		dummy.position = Vector3((i%3-1)*2.25,0.,(i/3-.5)*2.74)
		dummy.rotation.y = -.37 if i<3 else -2.48
		dummy.phase = .6
		dummy.pose(.7,0.,[0.,.279,.448][i%3],0.,0.,0.)
	await _shot("group",Vector3(0.,1.,0.),game,6.1)
	await _shot("game",Vector3(0.,1.,0.),game,13.4*root.size.y/900.)
	quit(errors)
