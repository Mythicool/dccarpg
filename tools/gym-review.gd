extends SceneTree

const GYM=preload("res://scripts/gym.gd")
const WORLD=preload("res://scripts/world.gd")

func _initialize():
	call_deferred("review")

func review():
	var level:=Node3D.new()
	root.add_child(level)
	var room=load("res://scripts/warrens.gd").new()
	level.add_child(room)
	room.material.shader=room.STONE
	room.rng.seed=555
	room._lighting()
	room._floor(348,90,14,6)
	room._wall(348,90,14,0,true,"iron")
	room._wall(362,96,14,PI,false)
	room._batch("Approach")
	var start:=Time.get_ticks_usec()
	room.build_gym()
	var gym:=room.gym as GYM
	print("Built gym with shell in ",Time.get_ticks_usec()-start," us")
	var faces:=0
	var parts:=0
	var errors:=0
	for node in gym.find_children("*","MeshInstance3D",true,false):
		var mesh=node.mesh
		if not mesh is ArrayMesh: continue
		var data=mesh.surface_get_arrays(0)
		var tris:=int(data[Mesh.ARRAY_INDEX].size()/3)
		faces+=tris
		parts+=1
		print(node.name," ",tris," tris at ",node.get_aabb())
		for vert in data[Mesh.ARRAY_VERTEX]:
			var p:Vector3=gym.to_local(node.to_global(vert))
			if not p.is_finite() or (p.y>.105 and p.x>4 and p.x<24.72 and p.z>-7.26 and p.z<7.9 and node!=gym._barbell):
				push_error("Unexpected obstacle or invalid position %s in %s"%[p,node.name])
				errors+=1
				break
	print(faces," triangles across ",parts," mesh instances.")
	gym.set_open(true)
	gym.set_barbell(false)
	gym.set_lockdown(true)
	var carried:=gym.make_barbell()
	var bounds:=carried.get_aabb()
	if carried.mesh!=gym._barbell.mesh or not carried.visible or bounds.get_center().length()>.02 or bounds.size.x<3. or bounds.size.x>3.5:
		push_error("Unbalanced barbell")
		errors+=1
	carried.free()
	if gym._barbell.visible or gym._contact.visible or gym._beacon.visible or not gym._seal.visible or gym._lights[1].light_color!=GYM.RED or absf(gym._leaves[0].position.z)<1.2:
		push_error("Incorrect state change")
		errors+=1
	gym.set_lockdown(false)
	gym.set_open(false)
	gym.set_barbell(true)
	if not gym._barbell.visible or not gym._beacon.visible or gym._seal.visible or gym._lights[2].light_color!=GYM.CYAN or gym._leaves[1].position.z!=0.:
		push_error("Incorrect state restore")
		errors+=1
	if faces>60000 or faces<2000 or parts>22:
		push_error("Unexpected model budget")
		errors+=1
	if errors or DisplayServer.get_name()=="headless":
		quit(1 if errors else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["entry",Vector3(-2,.43,0),13.4],["glass",Vector3(0,1.76,0),6.,Vector3(12,7,5)],
		["desk",Vector3(2.8,.83,-3),5.9],["rack",Vector3(8,1.26,-8.),5.8,Vector3(2,5,14)],
		["open",Vector3(2,.43,.0),9.],["blue",Vector3(13,.43,0),20.],
		["sealed",Vector3(2,.43,0),9.],["red",Vector3(13,.43,0),20.],
		["boss",Vector3(16,.43,-1),13.4],["bar",Vector3(14,.38,6),4.7]]:
		gym.set_open(shot[0]=="open")
		gym.set_lockdown(shot[0] in ["sealed","red","boss","bar"])
		cam.size=shot[2]
		cam.position=gym.position+shot[1]+(shot[3] if shot.size()>3 else Vector3(8,16,13))
		cam.look_at(gym.position+shot[1])
		for i in 5:
			await process_frame
		var output:="res://build/gym-%s.png"%shot[0]
		if root.get_texture().get_image().save_png(output)!=OK:
			quit(1)
			return
		print(output)
	quit()
