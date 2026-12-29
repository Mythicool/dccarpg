extends SceneTree
const KIT=preload("res://scripts/shelter.gd")

func _initialize(): call_deferred("review")

func review():
	var stage=load("res://scripts/world.gd").new()
	root.add_child(stage)
	stage._lighting()
	var kit:=KIT.new()
	stage.add_child(kit)
	kit.position=Vector3(800,0,160)
	var start:=Time.get_ticks_usec()
	kit.build()
	print("Kit ",Time.get_ticks_usec()-start," us")
	var total:=0
	var bad:=0
	for node in kit.get_children():
		if not node is MeshInstance3D or not node.mesh is ArrayMesh: continue
		var tris:=int(node.mesh.surface_get_array_index_len(0)/3)
		total+=tris
		print(node.name," ",tris," triangles")
		for v in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p:Vector3=node.transform*v
			if not p.is_finite() or (p.y>.061 and absf(p.z)<1.36 and absf(p.x)<13.97):
				push_error("Crossing blocked %s at %s"%[node.name,p])
				bad+=1
				break
			if p.y<=.08: continue
			for at in [Vector2(-2.5,-6.1),Vector2(0,-7.55),Vector2(4.75,.84),Vector2(-5.1,.6)]:
				if at.distance_to(Vector2(p.x,p.z))<.48:
					push_error("Interaction blocked %s by %s"%[at,p])
					bad+=1
					break
	print("Total ",total," triangles")
	for state in [false,true,false]:
		kit.set_mail(state)
		if kit._book.visible!=state or kit._glow.visible!=state or (kit._flag_arm.rotation.x< -1.)!=state or (kit._flap.rotation.x>1.4)!=state:
			push_error("Mail toggle failed")
			bad+=1
	if total>74000 or total<24000:
		push_error("Unexpected geometry budget")
		bad+=1
	if bad>0 or DisplayServer.get_name()=="headless":
		quit(1 if bad else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["map",Vector3(0,.61,0),25.,Vector3(4,28,13)],["entry",Vector3(-10,.43,0),13.4],
		["post",Vector3(-2.5,1.243,-7.9),4.2,Vector3(5,5,10)],["open",Vector3(-2.5,1.243,-7.9),4.2,Vector3(5,5,10)],
		["tvs",Vector3(0,.92,-7.6),8.4],["chair",Vector3(-5.1,.663,2.3),3.8,Vector3(4,5,11)],
		["rest",Vector3(6,.47,-5),7.4],["table",Vector3(4.75,.64,2.3),5.4]]:
		kit.set_mail(shot[0] in ["open","tvs"])
		cam.size=shot[2]
		cam.position=kit.position+shot[1]+(shot[3] if shot.size()>3 else Vector3(8,16,13))
		cam.look_at(kit.position+shot[1])
		for i in 4: await process_frame
		if root.get_texture().get_image().save_png("res://build/shelter-%s.png"%shot[0])!=OK:
			quit(1)
			return
	quit()
