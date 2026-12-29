extends SceneTree

const KIT=preload("res://scripts/speedbump.gd")
const ROOM=preload("res://scripts/world.gd")

func _initialize():
	call_deferred("review")

func review():
	var room:=ROOM.new()
	root.add_child(room)
	room.material.shader=room.STONE
	room.rng.seed=132
	room._lighting()
	room._floor(-11,-6,18,12,Color("464360"))
	room._batch("Terrain")
	room._point(Vector3(-3,3,-1),Color("c989ff"),5.2,8.3)
	room._point(Vector3(2.24,2.14,2.28),Color("69d7fb"),4.5,7.3)
	var kit:=KIT.new()
	room.add_child(kit)
	var t:=Time.get_ticks_usec()
	kit.build()
	var test:=kit.make_strip()
	var other:=kit.make_strip()
	room.add_child(test)
	room.add_child(other)
	test.position=Vector3(-4,0,0)
	other.position=Vector3(-7,0,0)
	print("Build + 2 strips ",Time.get_ticks_usec()-t," us")
	var bad:=0
	if other.mesh!=test.mesh or test.get_aabb().size.z<3.9 or test.get_aabb().size.x>.43:
		push_error("Strip instances or axes invalid")
		bad+=1
	var total:=0
	for node in kit._modules:
		var data=node.mesh.surface_get_arrays(0)
		var faces:=int(data[Mesh.ARRAY_INDEX].size()/3)
		total+=faces
		print(node.name," ",faces," triangles ",node.get_aabb())
		for p in data[Mesh.ARRAY_VERTEX]:
			if not p.is_finite() or p.y<-.027 or p.y>1.54 or maxf(absf(p.x),absf(p.z))>2.275:
				push_error("Outside placement zone in %s, vertex %s"%[node.name,p])
				bad+=1
				break
	for n in [0,1,2,3,4,0,3]:
		kit.set_stage(n)
		var shown:=0
		for item in kit._modules:
			if item.visible: shown+=1
		if shown!=[0,1,2,3,1][n]:
			push_error("Unexpected visible module count for %d"%n)
			bad+=1
	print("Total ",total," tris, one strip ",int(test.mesh.surface_get_array_index_len(0)/3)," tris")
	if total>23000 or total<3000:
		push_error("Unexpected redoubt complexity")
		bad+=1
	if bad or DisplayServer.get_name()=="headless":
		quit(1 if bad else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["base",1,Vector3(0,.39,0),5.5],["wedge",2,Vector3(0,.39,0),5.5],
		["studs",3,Vector3(-.4,.59,0),6.0,Vector3(-10,6.3,6)],
		["stars",3,Vector3(-.54,.81,0),2.4],["play",3,Vector3(-1.6,.43,0),13.4],
		["parts",4,Vector3(0,.28,0),6.],["strip",0,Vector3(-4,.18,0),4.7]]:
		kit.set_stage(shot[1])
		cam.size=shot[3]
		cam.position=shot[2]+(shot[4] if shot.size()>4 else Vector3(8,16,13))
		cam.look_at(shot[2])
		for i in 5:
			await process_frame
		var output:="res://build/gym-redoubt-%s.png"%shot[0]
		if root.get_texture().get_image().save_png(output)!=OK:
			quit(1)
			return
		print(output)
	quit()
