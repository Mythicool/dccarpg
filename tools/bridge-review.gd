extends SceneTree

# Run directly via --script. No main scene, campaign state or saves.
func _initialize():
	call_deferred("check")

func check():
	var level := Node3D.new()
	root.add_child(level)
	level.position=Vector3(195,0,99)
	var stage = load("res://scripts/world.gd").new()
	level.add_child(stage)
	stage.rng.seed = 54
	stage.material.shader = stage.STONE
	stage._lighting()
	stage._floor(-10,-14,20,14)
	stage._batch("Approach")
	var bridge = load("res://scripts/drawbridge.gd").new()
	level.add_child(bridge)
	var start := Time.get_ticks_usec()
	bridge.setup()
	print("Model setup: ",Time.get_ticks_usec()-start," us")
	var faces := 0
	var bounds := AABB()
	var batches := 0
	for mesh in bridge.get_children():
		if not mesh is MeshInstance3D or not mesh.mesh is ArrayMesh:
			continue
		var arrays = mesh.mesh.surface_get_arrays(0)
		var tris := int(arrays[Mesh.ARRAY_INDEX].size()/3)
		faces += tris
		batches += 1
		bounds = bounds.merge(mesh.get_aabb())
		print(mesh.name," ",tris," triangles · ",mesh.get_aabb())
		for p in arrays[Mesh.ARRAY_VERTEX]:
			if not p.is_finite() or (absf(p.x)<1.85 and p.z<0 and p.y>.08):
				push_error("Blocked approach or invalid vertex in %s: %s"%[mesh.name,p])
				quit(1)
				return
			# Project geometry onto the vertical plane through the standing party.
			var d:float = (p.z+2)/13.0
			if d>0 and absf(p.x-d*8)<1.2 and p.y-d*16>0:
				push_error("Player occlusion at %s in %s"%[p,mesh.name])
				quit(1)
				return
	print("Total ",faces," triangles, ",batches," batches; bounds ",bounds)
	if faces>40000 or faces<1000 or bounds.end.z<12 or bounds.position.z> -4 or batches>8:
		push_error("Unexpected bridge geometry")
		quit(1)
		return
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.current=true
	for shot in [["play",Vector3(0,.43,-2),13.4],["gate",Vector3(0,1.7,7.6),11.,Vector3(4,6,-15)],
				["west",Vector3(-6.7,.4,-3),6.2],["east",Vector3(6.7,.4,-3),6.2],["overview",Vector3(0,.5,3),17.,Vector3(5,26,9)]]:
		cam.size=shot[2]
		cam.position=level.position+shot[1]+(shot[3] if shot.size()>3 else Vector3(8,16,13))
		cam.look_at(level.position+shot[1])
		for i in 6:
			await process_frame
		var path := OS.get_environment("TEMP").path_join("bridge-%s.png"%shot[0])
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print(path)
	quit()
