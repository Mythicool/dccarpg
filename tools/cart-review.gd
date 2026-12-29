extends SceneTree

func _initialize():
	call_deferred("review")

var cam := Camera3D.new()
func shot(label:String,at:Vector3,size:float,eye:=Vector3(8,16,13)):
	cam.position = at+eye
	cam.size = size
	cam.look_at(at)
	for i in 5:
		await process_frame
	var path := OS.get_environment("TEMP").path_join("cart-"+label+".png")
	assert(root.get_texture().get_image().save_png(path)==OK)
	print(path)

func review():
	var world = load("res://scripts/world.gd").new()
	root.add_child(world)
	world.setup()
	var rig = load("res://scripts/cart.gd").new()
	root.add_child(rig)
	var start := Time.get_ticks_msec()
	rig.setup()
	print("Cart and door setup ",Time.get_ticks_msec()-start,"ms")
	assert(rig.cart.position==Vector3(17.5,0,-3.3) and not rig._loadout.visible)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	var draw := DisplayServer.get_name()!="headless"
	if draw:
		await shot("workshop",Vector3(19,.43,0),13.4)
		await shot("empty",rig.cart.position+Vector3.UP*.83,3.4,Vector3(8,8,13))
	rig.set_loaded()
	assert(rig._loadout.visible)
	rig.cart.position = Vector3(21.624,0,0)
	await process_frame
	await process_frame
	assert(absf(rig._axles[0].rotation.z)>.1)
	if draw:
		await shot("cargo",rig.cart.position+Vector3.UP*.95,3.32)
		await shot("gate",Vector3(23,.89,0),6.45)
		await shot("front",Vector3(23.82,1.95,0),5.,Vector3(-8,3,2))
	rig.open_door()
	rig.open_door()
	await create_timer(.56).timeout
	assert(rig._leaves[0].rotation.y>1.57 and rig._leaves[1].rotation.y< -1.57)
	rig.cart.position = Vector3(23.714,0,0)
	if draw:
		await shot("crossing",Vector3(23,.89,0),6.45)
		rig.cart.hide()
		await shot("open",Vector3(22,.43,0),9.)
	print("Cart review passed")
	quit()
