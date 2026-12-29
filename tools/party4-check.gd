extends SceneTree
## Test story gear in isolation. No story progress, saves or level imports.
const Actor = preload("res://scripts/actors.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, label: String) -> void:
	if value: return
	if errors<8: push_error(label)
	errors += 1

func _run() -> void:
	var carl := Actor.new()
	root.add_child(carl)
	carl.setup("carl_early")
	carl.phase = .13
	var rig := carl.rig
	check(not rig.bracer.visible and not rig.gauntlet.visible,"bracer at opening")
	for sleeve in [true,false]:
		carl.set_sleeve(sleeve)
		for e in [false,true]:
			for active in [true,false]:
				carl.set_gauntlet(e,active)
				for attack in [0.,.48]:
					carl.pose(carl.last_t+.1,0.,attack,0.,0.,0.)
					var count := 0
					for hand in [rig.loose_hand,rig.glove,rig.bare_hand,rig.gauntlet]:
						count += int(hand.is_visible_in_tree())
					check(count==1,"duplicate or missing hand")
					check(rig.glove.visible==sleeve,"opening glove")
					check(rig.bracer.visible==(e and not sleeve),"incorrect bracer state")
					check(rig.gauntlet.visible==(e and active and not sleeve),"incorrect fist state")
					if e and not active and not sleeve:
						check(rig.bare_hand.visible==(attack>0.),"bracer-only attack")
	carl.set_gauntlet(true,false)
	carl.ride()
	check(rig.bare_hand.visible and not rig.loose_hand.visible,"grip while riding")
	carl.set_gauntlet(true,false,true)
	carl.pose(carl.last_t+.1,0.,0.,0.,0.,0.)
	check(rig.bare_hand.visible and rig.bracer.visible and not rig.gauntlet.visible,"bare fist during delay")
	carl.set_gauntlet(true,true)
	carl.set_pads(true)
	carl.set_pass(true)
	var snap := carl.last_t
	for i in 10:
		carl.set_gauntlet(true,true)
		carl.pose(snap+i/60.,0.,0.,0.,0.,0.)
		check(carl._snap_time==snap,"trigger repeatedly restarts")
	check(absf(rig.gauntlet.position.y)<.001,"spikes did not settle")
	var start := carl.last_t
	for i in 8:
		carl.stride=i*TAU/8.
		carl.pose(start,1.,0.,0.,0.,0.)
		var a: float = rig.footL.global_position.z
		var b: float = rig.footR.global_position.z
		check(absf(a+b)<.006,"feet must run in opposition")
		if i in [2,6]:
			check(absf(a-b)>.58,"running stride too short")
			var left: Vector3 = rig.elbowL.global_transform*(Vector3.DOWN*.387)
			var right: Vector3 = rig.elbowR.global_transform*(Vector3.DOWN*.387)
			check((a-b)*(left.z-right.z)<0.,"arm swing must oppose step")
	var points := {}
	for part in [rig.gauntlet,rig.bracer,rig.padL,rig.padR,rig.strapL,rig.strapR,rig.bare_hand,rig.loose_hand]:
		points[part] = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for active in [false,true]:
		carl.set_gauntlet(true,active)
		var low := INF
		var worst := []
		for i in 196:
			carl.pose(carl.last_t+.011,1. if i<98 else 0.,0.,0.,(i%98)/97.,0.)
			for part in points:
				if not part.visible: continue
				var tr: Transform3D = part.global_transform
				for vertex in points[part]:
					var height: float = (tr*vertex).y
					if height<low:
						low = height
						worst = [part.name,i]
		print("Roll clearance ",low," on ",worst," with active gauntlet ",active)
		check(low>-.01,"gear intersects floor")
	carl.set_gauntlet(false,false)
	carl.position = Vector3(383.,0.,89.)
	carl.rotation.y = 1.23
	var gym = load("res://scripts/gym.gd").new()
	var bar: MeshInstance3D = gym.make_barbell()
	var metal: PackedVector3Array = bar.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var worst_error := 0.
	var clearance := INF
	for i in 300:
		var phase := (i%100)/99.
		var dodge := phase if i>=200 else 0.
		var attack := phase if i<200 else .0
		carl.pose(carl.last_t+.004,1. if i>=100 else 0.,attack,0.,dodge,0.)
		carl.hold_bar(attack)
		var frame := carl.bar_grip()
		check(frame.is_finite() and absf(frame.basis.determinant()-1.)<.0001,"grip frame")
		var right: Vector3 = rig.elbowL.global_transform*(Vector3.DOWN*.369)
		var left: Vector3 = rig.elbowR.global_transform*(Vector3.DOWN*.369)
		worst_error = maxf(worst_error,(frame*(Vector3.RIGHT*.321)).distance_to(left))
		worst_error = maxf(worst_error,(frame*(Vector3.LEFT*.321)).distance_to(right))
		for v in metal:
			clearance = minf(clearance,(frame*v).y)
	print("300 barbell poses. Max grip error ",worst_error," min clearance ",clearance)
	check(worst_error<.001,"hands leave shaft")
	check(clearance>.0,"bar clips floor")
	bar.free()
	gym.free()
	carl.pose(carl.last_t+.016,0.,0.,0.,0.,0.)
	check(not rig.wrapL.visible and rig.bare_hand.visible and rig.support_hand.visible,"drop the bar")
	carl.set_gauntlet(true,false)
	carl.position = Vector3(527.6,0.,93.)
	carl.rotation.y = -PI*.5
	var slot := Vector3(527.054,1.166,92.698)
	var error := 0.
	var lower := INF
	var highest := -INF
	var holes := 0.
	for i in 121:
		var cycle := i/120.
		carl.pose(carl.last_t+.003,0.,cycle,0.,0.,0.)
		carl.thrust_spear(cycle)
		var spear: Transform3D = rig.spear.global_transform
		var grip: Vector3 = rig.wrapL.global_position
		var brace: Vector3 = rig.wrapR.global_position
		error = maxf(error,maxf(grip.distance_to(spear.origin),brace.distance_to(spear*(Vector3.DOWN*.438))))
		holes = maxf(holes,(slot-spear.origin).slide(spear.basis.y).length())
		lower = minf(lower,carl.spear_tip().y)
		highest = maxf(highest,carl.spear_tip().y)
		check(rig.spear.visible and rig.wrapL.visible and rig.wrapR.visible and rig.bracer.visible and not rig.loose_hand.visible,"spear grip state")
	print("Spear height ",lower," to ",highest," grip error ",error," opening error ",holes)
	check(holes<.001 and error<.001 and highest-lower>.33,"spear reach")
	carl.pose(carl.last_t+.016,0.,0.,0.,0.,0.)
	check(not rig.spear.visible and not rig.wrapL.visible and rig.loose_hand.visible and rig.support_hand.visible,"drop the spear")
	_seated(carl)
	carl.set_sleeve(true)
	check(not rig.gauntlet.visible and not rig.bracer.visible,"reset to opening")
	carl.free()
	var cat := Actor.new()
	root.add_child(cat)
	cat.setup("donut_early")
	cat.set_pass(true)
	var bounds := {}
	var layers := {}
	for key in cat.rig:
		var mesh: Node3D = cat.rig[key]
		if mesh is MeshInstance3D and mesh.is_visible_in_tree():
			layers[mesh] = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			bounds[mesh.name] = INF
	for i in 24:
		cat.pose(i*.071,0.,0.,0.,0.,.86)
		cat.injured()
		for part in layers:
			var tr: Transform3D = part.global_transform
			var value: float = bounds[part.name]
			for vertex in layers[part]:
				value = minf(value,(tr*vertex).y)
			bounds[part.name] = value
	print("Injury minima ",bounds)
	check(bounds.values().min()>-.011,"injured body through floor")
	check(bounds.values().min()<.01,"injured cat floats")
	cat.pose(2.,0.,0.,0.,0.,0.)
	cat.bite(.539)
	check(cat.rig.teeth.visible and cat.rig.jaw.rotation.x>.8,"teeth during lunge")
	cat.pose(2.093,0.,0.,0.,0.,0.)
	cat.bite(.927)
	var bite_point := cat.head.global_transform*Vector3(0,-.11,.248)
	check(absf(bite_point.y-1.42)<.001,"bite height")
	cat.pose(2.11,0.,0.,0.,0.,0.)
	check(not cat.rig.teeth.visible and cat.rig.jaw.rotation.x==0.,"bite resets")
	_seated(cat)
	cat.free()
	print("PARTY CHECKS ",errors," failures")
	quit(1 if errors else 0)

func _seated(actor: Actor) -> void:
	var cat := actor.kind=="donut_early"
	actor.position = Vector3(.72 if cat else -.55,.696,.115)
	actor.rotation = Vector3.ZERO
	var soles := {}
	for key: String in actor.rig:
		if key.begins_with("paw") or key.begins_with("foot") or key.begins_with("tail") or key.begins_with("hem"):
			var part: MeshInstance3D = actor.rig[key]
			soles[part] = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var lowest := {}
	var talking := 0
	for i in 44:
		var t := 3.3+i*.053
		actor.pose(t,0.,0.,0.,0.,0.)
		actor.interview(t,i>5)
		if actor.rig.mouth.visible: talking += 1
		for part in soles:
			var tr: Transform3D = part.global_transform
			var low := INF
			for vertex in soles[part]:
				low = minf(low,(tr*vertex).y)
			lowest[part.name] = minf(lowest.get(part.name,INF),low)
	for key in lowest:
		if key.begins_with("foot"): check(absf(lowest[key]-.35)<.008,"seated footrest "+key)
		elif key.begins_with("paw"): check(absf(lowest[key]-.696)<.008,"seated paw "+key)
		else: check(lowest[key]>.676,"cloth/tail through seat "+key)
	print("Studio ",actor.kind," minima ",lowest," talking samples ",talking)
	check(talking>13 and talking<=38,"speech motion")
	actor.pose(7.,0.,0.,0.,0.,0.)
	check(not actor.rig.mouth.visible and actor.root.position.z==0.,"studio resets")
