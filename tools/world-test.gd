extends SceneTree
func _initialize():
	call_deferred("shoot")
func shoot():
	var level = load("res://scripts/world.gd").new()
	var started = Time.get_ticks_msec()
	root.add_child(level)
	level.setup()
	print("Build took ",Time.get_ticks_msec()-started,"ms")
	var bike = load("res://scripts/chopper.gd").new()
	root.add_child(bike)
	bike.setup()
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 14
	root.add_child(cam)
	cam.current = true
	for p in [Vector3.ZERO,Vector3(0,0,4),Vector3(18,0,0),Vector3(0,0,-26)]:
		cam.size = 4.6 if p == Vector3.ZERO else 14.0
		cam.position = p+Vector3(8,16,13)
		cam.look_at(p)
		for i in 6:
			await process_frame
		var path = OS.get_environment("TEMP").path_join("world-test-%s-%s.png"%[p.x,p.z])
		root.get_texture().get_image().save_png(path)
		print(path)
	quit()


