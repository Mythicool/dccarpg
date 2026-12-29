extends SceneTree
## Isolated F-local prop review. Run with --headless to skip the contact sheet.
const MODEL := preload("res://scripts/roadside.gd")
var cam := Camera3D.new()
var failed := false

func _initialize() -> void:
	call_deferred("review")

func check(value:bool,label:String) -> void:
	if not value:
		push_error(label)
		failed = true

func shot(label:String,target:Vector3,size:float,eye:=Vector3(8,16,13)) -> void:
	cam.position = target + eye
	cam.size = size
	cam.look_at(target)
	for i in 5:
		await process_frame
	var path := OS.get_environment("TEMP").path_join("roadside-"+label+".png")
	check(root.get_texture().get_image().save_png(path)==OK,"Capture failed")
	print(path)

func review() -> void:
	# Use the actual game lighting, with the review floor well outside Floor One.
	var world = load("res://scripts/world.gd").new()
	root.add_child(world)
	world.material.shader = preload("res://scripts/stone.gdshader")
	world.rng.seed = 50021
	world._lighting()
	world._floor(-11,80,22,12)
	world._batch("TestFloor")
	var positions := [Vector3(-5,0,86),Vector3(1,0,86),Vector3(5.7,0,86)]
	var limit := [Vector3(2.5,3.1,1.2),Vector3(2.2,1.9,.7),Vector3(1.12,1.1,1.1)]
	for i in 3:
		var kind:String = ["rest","graffiti","goat"][i]
		var scene := MODEL.new()
		root.add_child(scene)
		scene.position = positions[i]
		var start := Time.get_ticks_usec()
		scene.setup(kind)
		var elapsed := Time.get_ticks_usec()-start
		var obj:MeshInstance3D = scene.get_child(0)
		var mesh := obj.mesh
		var box := obj.get_aabb()
		var lo := box.position
		var hi := box.end
		print(kind," ",elapsed,"us ",box," ",mesh.surface_get_array_index_len(0)/3," tris")
		check(lo.y>=0 and hi.y<limit[i].y,kind+" vertical")
		check(lo.x>=-limit[i].x and hi.x<=limit[i].x,kind+" width")
		check(lo.z>=-limit[i].z and hi.z<=limit[i].z,kind+" depth")
		var normals:PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		for normal in normals:
			if not normal.is_finite() or normal.length_squared()<.98:
				check(false,kind+" has incorrect normal")
				break
		var other := MODEL.new()
		other.setup(kind)
		check(mesh==other.get_child(0).mesh,kind+" cache")
		other.free()
		world._point(scene.position+Vector3(.91,2.8,1.95),Color("ffe0b1"),2.42,5.5)
	root.add_child(cam)
	if DisplayServer.get_name()!="headless":
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.current = true
		await shot("game",Vector3(0,.55,86),13.4)
		await shot("rest",positions[0]+Vector3.UP*1.27,4.13,Vector3(5,9,13))
		await shot("graffiti",positions[1]+Vector3.UP*.84,3.42)
		await shot("goat",positions[2]+Vector3(.0,.42,.14),2.28)
		await shot("side",positions[2]+Vector3(.0,.42,.14),1.89,Vector3(-6,6,13))
	print("Roadside review ", "failed" if failed else "passed")
	quit(int(failed))

