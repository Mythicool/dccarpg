extends SceneTree

const KIT=preload("res://scripts/trailer.gd")
const ROOM=preload("res://scripts/world.gd")

func _initialize():
	call_deferred("review")

func review():
	var stage:=ROOM.new()
	root.add_child(stage)
	stage._lighting()
	var kit:=KIT.new()
	stage.add_child(kit)
	kit.position=Vector3(640,0,90)
	var start:=Time.get_ticks_usec()
	kit.build()
	print("Trailer ",Time.get_ticks_usec()-start," us")
	var tris:=0
	var bad:=0
	for node in kit.find_children("*","MeshInstance3D",true,false):
		if not node.mesh is ArrayMesh: continue
		var data=node.mesh.surface_get_arrays(0)
		var faces:=int(data[Mesh.ARRAY_INDEX].size()/3)
		tris+=faces
		print(node.name," ",faces," tris ",node.get_aabb())
		for p in data[Mesh.ARRAY_VERTEX]:
			if not p.is_finite():
				bad+=1
				break
			for target in [Vector2(0,2.6),Vector2(-3,-1.8),Vector2(-3,-4.5),Vector2(1,.4),Vector2(6.52,0)]:
				if p.y>.12 and target.distance_to(Vector2(p.x,p.z))<.51:
					push_error("Blocked interaction point at %s (%s)"%[p,node.name])
					bad+=1
					break
	print("Total ",tris," tris")
	kit.set_treats(false)
	if kit._treats.visible or tris>54000 or tris<12000: bad+=1
	kit.set_treats(true)
	if bad>0 or DisplayServer.get_name()=="headless":
		quit(1 if bad else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["play",Vector3(0,.43,2.6),13.4],["overview",Vector3(0,.67,0),15.6],
		["port",Vector3(-3,1.6,-5.4),4.2,Vector3(3,4,13)],["bath",Vector3(-4.62,.53,-3.9),6.],
		["lounge",Vector3(1,.84,-2.2),4.8,Vector3(4,6,11)],["iris",Vector3(6.7,.87,0),5.4],
		["table",Vector3(1,.81,-1),2.25,Vector3(3,7,11)]]:
		cam.size=shot[2]
		cam.position=kit.position+shot[1]+(shot[3] if shot.size()>3 else Vector3(8,16,13))
		cam.look_at(kit.position+shot[1])
		for i in 5:
			await process_frame
		var output:="res://build/gym-trailer-%s.png"%shot[0]
		if root.get_texture().get_image().save_png(output)!=OK:
			quit(1)
			return
		print(output)
	quit()
