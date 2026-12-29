extends SceneTree
const KIT=preload("res://scripts/studio.gd")

func _initialize(): call_deferred("review")

func review():
	var stage=load("res://scripts/world.gd").new()
	root.add_child(stage)
	stage._lighting()
	var kit:=KIT.new()
	stage.add_child(kit)
	kit.position=Vector3(700,0,90)
	kit.build()
	for node in kit.get_children():
		if node is MeshInstance3D and node.mesh is ArrayMesh:
			print(node.name," ",int(node.mesh.surface_get_array_index_len(0)/3)," triangles")
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["wide",Vector3(4.4,4.7,12),7.4],["host",Vector3(4.4,4.7,12),5.6],["house",Vector3(-2,6,13),13.]]:
		cam.size=shot[2]
		cam.position=kit.position+shot[1]
		cam.look_at(kit.position+Vector3(0,1.48,0))
		for i in 4: await process_frame
		if root.get_texture().get_image().save_png("res://build/gym-studio-%s.png"%shot[0])!=OK:
			quit(1)
			return
	quit()
