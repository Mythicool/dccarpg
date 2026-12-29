extends SceneTree
## Run with --script res://tools/gravity-check.gd -- --fresh.
## Remove --headless to save the two inspection views under build/gravity-*.
const Rack = preload("res://scripts/gravity_rack.gd")
var rack := Rack.new()
var failed := false
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failed = true

func visible_loads() -> int:
	var n := 0
	for kind in Rack.KINDS:
		if rack.get_node(kind).visible: n += 1
	return n

func run() -> void:
	root.add_child(rack)
	rack.setup()
	var size := rack.get_child_count()
	rack.setup()
	check(size==rack.get_child_count(),"Setup duplicates parts")
	check(rack.muzzle.position.z < -1.3 and rack.muzzle.position.y > 0.,"Muzzle clears deck")
	check(rack.perch.position.y > .85 and rack.perch.position.z > .6,"Perch clears chute")
	check(visible_loads()==3,"Exactly three loaded")
	var triangles := 0
	for part in rack.get_children():
		if not part is MeshInstance3D: continue
		check(part.mesh.get_surface_count()==1,part.name+" batched")
		triangles += part.mesh.surface_get_array_index_len(0)/3
	print("Gravity rack incl. carried bundle: ",triangles," triangles")
	for kind in Rack.KINDS:
		var item := rack.payload(kind) as MeshInstance3D
		check(not item.get_parent() and item.visible and item.transform==Transform3D.IDENTITY,kind+" socket")
		check(item.mesh==rack.get_node(kind).mesh,kind+" geometry reused")
		var bounds := item.get_aabb()
		check(bounds.has_point(Vector3.ZERO) and bounds.get_longest_axis_size() < .56,kind+" origin and radius")
		item.free()
	check(rack.payload("unknown")==null,"Unsupported key")
	var top: float = rack.get_node("FreeWeights").position.y
	for i in Rack.CAPACITY:
		var kind: String = Rack.KINDS[i]
		var item := rack.get_node(kind) as Node3D
		var start := item.position
		rack.fire(kind)
		rack.tick(.08)
		check(item.visible and item.position.z < start.z and item.rotation.x < 0.,kind+" roll")
		check(rack.get_node("Stop").rotation.x < -1.5,kind+" catch")
		check(rack.get_node("FreeWeights").position.y < top,kind+" drop")
		rack.tick(.0799)
		check(item.position.distance_to(rack.muzzle.position) < .002,kind+" handoff")
		rack.tick(.0002)
		check(visible_loads()==2-i,kind+" clears exit")
		rack.tick(1.)
		check(is_zero_approx(rack.get_node("Stop").rotation.x),kind+" reset")
		top = rack.get_node("FreeWeights").position.y
		rack.fire(kind)
		check(visible_loads()==2-i,kind+" ignores duplicate")
		if i<2:
			check(rack.get_node(Rack.KINDS[i+1]).position.is_equal_approx(start),kind+" feed")
	rack.fire("last")
	check(visible_loads()==0,"Final bundle carried separately")
	for n in range(-1,6):
		rack.set_spent(n)
		check(visible_loads()==3-clampi(n,0,3),"Restore "+str(n))
	rack.set_spent(0)
	rack.fire("uno")
	rack.tick(.1)
	rack.set_spent(2)
	rack.tick(1.)
	check(visible_loads()==1 and rack.get_node("shredder").visible,"Restore during launch")
	rack.set_spent(0)
	if DisplayServer.get_name()!="headless":
		await preview()
	print("Gravity rack ",checks," checks, failed=",failed)
	quit(1 if failed else 0)

func preview() -> void:
	var world := preload("res://scripts/world.gd").new()
	root.add_child(world)
	world._lighting()
	world.material.shader = world.STONE
	world._box(Vector3(0,-.1,0),Vector3(1.9,.2,2.6),Color("4e3433"),.66)
	world._batch("InspectionDeck")
	world._box(Vector3(0,-.72,0),Vector3(22,.1,20),Color("463f3a"))
	world._batch("Floor")
	world._point(Vector3(-1.6,3.4,-1.1),Color("ffc78b"),1.95,8.)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.5
	var bundle := rack.payload("last")
	root.add_child(bundle)
	for view in ["loaded","release","mounted"]:
		var aim := Vector3(0,.44,-.1)
		if view=="loaded":
			camera.position = Vector3(-3.6,5.,-2.95)
			bundle.position = Vector3(-1.58,-.45,.5)
		elif view=="release":
			camera.position = Vector3(4.,3.5,-2.2)
			bundle.position = Vector3(1.64,-.45,.69)
			rack.fire("uno")
			rack.tick(.115)
		else:
			world.get_node("InspectionDeck").hide()
			bundle.hide()
			var tow := preload("res://scripts/tow.gd").new()
			root.add_child(tow)
			tow.setup()
			tow.rotation.y = PI*.5
			tow.position = Vector3(2,-.67,0)
			rack.reparent(tow.rack,false)
			rack.set_spent(0)
			tow.tick(1./60.,.0,.0,.0)
			aim = Vector3(0,.3,0)
			camera.position = aim+Vector3(8,16,13)
			camera.size = 5.
			check(rack.global_position.is_equal_approx(tow.rack.global_position),"Flush on trailer")
			check(rack.muzzle.global_position.x < tow.rack.global_position.x-1.3,"Rear-facing at road angle")
		camera.look_at(aim)
		await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		var path := ProjectSettings.globalize_path("res://build/gravity-"+view+".png")
		check(shot.save_png(path)==OK,"Save "+view)
