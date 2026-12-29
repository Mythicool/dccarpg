extends SceneTree
## Check both wardrobes against the captured hierarchy and the actual animations.
const Actor = preload("res://scripts/actors.gd")
const PREVIEW := "res://tools/temp/donut/preview.res"
const LIVE := "res://assets/donut.res"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func require(ok: bool, label: String) -> void:
	if ok: return
	failures += 1
	if failures < 12: push_error(label)

func _run() -> void:
	var preview := OS.get_cmdline_user_args().has("--preview")
	var resource := ResourceLoader.load(PREVIEW if preview else LIVE)
	if not resource:
		quit(1)
		return
	if preview:
		Actor._donut_asset = resource
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/temp/donut/joints.json"))
	for kind in ["donut_early", "donut"]:
		var cat := Actor.new()
		root.add_child(cat)
		cat.setup(kind)
		cat.phase = .42
		var early: bool = kind == "donut_early"
		var joints: Dictionary = resource.get_meta(&"joints" if early else &"royal")
		var vertices := {}
		require(cat.rig.size() == manifest.size(), "Missing joint")
		for part in Actor.models[kind]:
			var key: String = part[0]
			var ref: Dictionary = manifest[key]
			var p: Array = ref.pivot
			require(part[1] == ref.parent and part[2].is_equal_approx(Vector3(p[0],p[1],p[2])), "Rest pose " + key)
			if key == "hip": continue
			var node: MeshInstance3D = cat.rig[key]
			require(node.mesh == joints[key], "Unbound surface " + key)
			require(node.material_override == cat.material, "Shader missing on " + key)
			vertices[key] = node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for equip in [false, true, false]:
			cat.set_pass(equip)
			var dressed: bool = not early or equip
			for key in ["crupper","flapL","flapR","desperado"]:
				require(cat.rig[key].is_visible_in_tree() == dressed, kind + " " + key)
			require(cat.rig.pelt.is_visible_in_tree() != dressed, kind + " pelt")
		_pendant(cat)
		for dressed in ([false, true] if early else [true]):
			cat.set_pass(dressed)
			print(kind, " equipped=", dressed)
			if early:
				_clearance(cat, vertices, "seat", 34)
				_clearance(cat, vertices, "injury", 22)
			_clearance(cat, vertices, "cast", 68)
			_clearance(cat, vertices, "run", 74)
			_clearance(cat, vertices, "land", 32)
		cat.free()
	print("DONUT CHECKS ", failures, " failures")
	quit(1 if failures else 0)

func _clearance(cat: Actor, vertices: Dictionary, pose: String, count: int) -> void:
	# Seat and floor are both y=0 in actor space. Search all parts, including
	# the decorative fringes that can extend past the main coat during speech.
	var minima := {}
	var contact := -INF
	for i in count:
		var t := 4.66 * i / count
		cat.pose(t, float(pose == "run"), float(i)/(count-1) if pose == "cast" else 0., 0., 0., 0.)
		if pose == "seat": cat.interview(t, i % 3 != 0)
		if pose == "injury": cat.injured()
		if pose == "land": cat.donut_leap([.106,.882,.887,.892][i%4], 1.85)
		var lowest := INF
		for key: String in vertices:
			var part: MeshInstance3D = cat.rig[key]
			if not part.is_visible_in_tree(): continue
			var tr := part.global_transform
			if (tr * part.get_aabb()).position.y > .045: continue
			var down := Vector3(tr.basis.x.y, tr.basis.y.y, tr.basis.z.y)
			var low := INF
			var point := Vector3.ZERO
			for v: Vector3 in vertices[key]:
				var y := tr.origin.y + down.dot(v)
				if y < low:
					low = y
					point = v
			lowest = minf(lowest, low)
			if not minima.has(key) or minima[key][0] > low:
				minima[key] = [low,point,t]
		contact = maxf(contact, lowest)
	var limits := {}
	var tolerance := .011 if pose == "injury" else (.008 if pose == "seat" else .01)
	for key in minima:
		var y: float = minima[key][0]
		if y < .045: limits[key] = snappedf(y*1000., .01)
		if y < -tolerance or (pose == "land" and key == "body" and y < 0):
			print("  ", key, " worst local ", minima[key][1], " at ", minima[key][2])
		if y < -tolerance:
			require(false, pose + " " + key + " below support " + str(y))
	print("  ",pose, " low mm ", limits, " highest contact mm ", snappedf(1000.*contact,.01))
	require(contact < tolerance, pose + " floating " + str(contact))

func _pendant(cat: Actor) -> void:
	# Measure the centre stone, four wing accents and two tail pearls against the
	# actual front of the chest, including stray hairs and the collar.
	var skin: PackedVector3Array = cat.body.mesh.get_faces()
	var front := PackedVector3Array()
	for i in range(0,skin.size(),3):
		# The pendant's full reach is 160 mm from the joint. Ignore the
		# haunches and the rest of the coat outside that projected patch.
		var high := skin[i].max(skin[i+1]).max(skin[i+2])
		var low := skin[i].min(skin[i+1]).min(skin[i+2])
		if high.z < .25 or high.x < -.16 or low.x > .16 or high.y < -.115 or low.y > .08: continue
		for j in 3: front.append(skin[i+j])
	var probes := [Vector3(0,-.087,.013)]
	# Wing profiles in finery.py use z = offset + .16*abs(x).
	for s in [-1.,1.]:
		probes.append(Vector3(.037*s,-.063,.01192))
		probes.append(Vector3(.033*s,-.110,.01128))
		probes.append(Vector3(.048*s,-.151,.00868))
	var nearest := INF
	var worst := ""
	var details := {}
	var samples := {"idle":0., "cast":0., "run":0., "leap":.49, "land":.887, "sit":0.}
	for i in range(22,49,2): samples["spring" + str(i)] = .01*i
	var times := {}
	# At peak rearward pitch, sweep the bail through a full cycle of its
	# independent lateral swing. That exposes both outer pearls in turn.
	for i in 12:
		var label := "sway" + str(i)
		samples[label] = .34
		times[label] = (TAU * (1.+i/12.) - cat.phase) / 4.9
	for pose: String in samples:
		cat.pose(times.get(pose,.31),float(pose == "run"),.46 if pose == "cast" else 0.,0.,0.,0.)
		if samples[pose] != 0.:
			cat.donut_leap(samples[pose],1.85)
		if pose == "sit":
			if cat.kind != "donut_early": continue
			cat.interview(.31, true)
		for point: Vector3 in probes:
			var p: Vector3 = cat.rig.charm.transform * point
			var start := p + Vector3.BACK*.20
			for i in range(0,front.size(),3):
				var hit = Geometry3D.ray_intersects_triangle(start, Vector3.FORWARD, front[i],front[i+1],front[i+2])
				if hit != null and p.z-hit.z < nearest:
					nearest = p.z-hit.z
					worst = pose
				if hit != null and p.z < hit.z and (not details.has(point) or p.z-hit.z < details[point][0]):
					details[point] = [p.z-hit.z,pose,p,hit,cat.rig.charm.rotation.x]
	print(cat.kind," butterfly to chest mm ",snappedf(nearest*1000.,.01)," during ",worst)
	for point in details: print("    ",point," -> ",details[point])
	require(is_finite(nearest) and nearest > 0., "Butterfly buried during " + worst)
