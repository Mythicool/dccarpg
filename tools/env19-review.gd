extends SceneTree

class ClockHost extends Node3D:
	var remaining := 237600.

func _initialize():
	call_deferred("shoot")

func shoot():
	var level = load("res://scripts/world.gd").new()
	var started = Time.get_ticks_msec()
	var host := ClockHost.new()
	root.add_child(host)
	host.add_child(level)
	level.setup()
	print("World ",Time.get_ticks_msec()-started," ms")
	var bike = load("res://scripts/chopper.gd").new()
	root.add_child(bike)
	bike.setup()
	print("With bike ",Time.get_ticks_msec()-started," ms")
	var cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	var pass_name = OS.get_cmdline_user_args()[0]
	if pass_name == "test":
		var floor_api=load("res://scripts/floor.gd")
		for xy in [Vector2(-18,0), Vector2(21,0),Vector2(0,-28)]:
			assert(floor_api.clear_line(Vector2.ZERO,xy))
		assert(bike.wheels.size()==3)
		host.remaining = 320400.
		bike.position.z+=1.25
		await process_frame
		await process_frame
		assert(abs(bike.wheels[0].rotation.x)>0.1)
		assert(level.timer_label.text=="COLLAPSE   3D 17H")
		host.remaining = 237600.
		for i in 300:
			await process_frame
		assert(level.timer_label.text=="COLLAPSE   2D 18H")
		print("Walks, wheels, clock changes and 300 frames OK")
		quit()
		return
	for shot in [["west",Vector3(-18,.43,0),13.4],["hub",Vector3(0,.43,1),13.4],["east",Vector3(18,.43,0),13.4],["ride",Vector3(.68,.72,0),2.85,Vector3(8,5,8)],["desk",Vector3(-17.5,1.5,-4.25),4.9,Vector3(1,3,9)],["exit",Vector3(0,.43,-25),13.4],["rear",Vector3(.68,.72,0),2.9,Vector3(-6,6,-10)]]:
		var p = shot[1]
		cam.size = shot[2]
		cam.position = p+(shot[3] if shot.size()>3 else Vector3(8,16,13))
		cam.look_at(p)
		for i in 8:
			await process_frame
		var path = OS.get_environment("TEMP").path_join("env19-%s-%s.png"%[pass_name,shot[0]])
		root.get_texture().get_image().save_png(path)
		print(path," draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," tris ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
