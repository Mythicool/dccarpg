extends SceneTree
const Geometry=preload("res://scripts/world.gd")
const Model=preload("res://scripts/rescue_chair.gd")
func _initialize():
	call_deferred("run")
func run():
	var w=Geometry.new()
	root.add_child(w)
	w._lighting()
	w.material.shader=Geometry.STONE
	w.rng.seed=391
	for x in range(-14,15):
		for z in range(-12,13): w._box(Vector3(x,-.12,z),Vector3(.988,.24,.988),w._jitter(Color("c4c5c3")))
	w._batch("Tiles")
	w._point(Vector3(1,2.8,1),Color("ffdd96"),4.,7.)
	var maker=Model.new()
	var model=maker.build(w)
	var geo=model.get_child(0)
	var bounds=geo.get_aabb()
	var count=geo.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
	var ok=maker.build(w)==model and model.get_child_count()==1 and bounds.size.x<=1.6 and bounds.size.z<=1.15 and bounds.position.y>=-.005 and bounds.position.y<.01 and bounds.end.y<1.39
	if DisplayServer.get_name()!="headless":
		var cam=Camera3D.new()
		root.add_child(cam)
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.current=true
		for pair in [["play",13.4,Vector3(8,16,13)],["close",2.3,Vector3(8,10,13)]]:
			cam.position=Vector3.UP*.65+pair[2]
			cam.look_at(Vector3.UP*.65)
			cam.size=pair[1]
			for i in 5: await process_frame
			await RenderingServer.frame_post_draw
			ok=root.get_texture().get_image().save_png("res://build/chair-"+pair[0]+".png")==OK and ok
	print("RESULT Chair ",bounds," tris=",count," ok=",ok)
	quit(0 if ok else 1)
