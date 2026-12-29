extends SceneTree
## --headless --script res://tools/galley-check.gd -- --fresh
## Omit --headless to capture both rooms at the game's camera angle.
const Galley = preload("res://scripts/galley.gd")
const World = preload("res://scripts/level_two.gd")
const KITCHEN = Vector3(1500,0,95)
const CABIN = Vector3(1540,0,95)
var setpiece := Galley.new()
var failed := false
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed = true
		push_error(label)

func run() -> void:
	var world := World.new()
	root.add_child(world)
	var prep := setpiece.kitchen(world,KITCHEN)
	var cabin := setpiece.trailer(world,CABIN)
	check(setpiece.kitchen(world,KITCHEN)==prep,"Kitchen singleton")
	check(setpiece.trailer(world,CABIN)==cabin,"Trailer singleton")
	check(prep.global_position==KITCHEN and cabin.global_position==CABIN,"Room offsets")
	for count in [2,1,0,2,-1,3]:
		setpiece.update(.125,count)
		setpiece.rewards(count)
		check(prep.get_node("ToastNear").visible==(count>=2),"Near slice taken first")
		check(prep.get_node("ToastFar").visible==(count>=1),"Far slice last")
		check(prep.get_node("MechanicBox").visible==(count>=2),"Mechanic box first")
		check(prep.get_node("SapperBox").visible==(count>=1),"Sapper box last")
	setpiece.update(.125,2)
	setpiece.update(.126,1)
	check(prep.get_node("ToastFar").position.y<-.19,"Plunger drops")
	setpiece.update(.29,1)
	check(prep.get_node("ToastFar").position.y>.07,"Far slice springs up")
	setpiece.update(.49,1)
	check(is_zero_approx(prep.get_node("ToastFar").position.y),"Slice settles")
	var low: float = prep.get_node("LastDrop").position.y
	var initial: float = cabin.get_node("Signal").scale.y
	setpiece.update(.74,2)
	check(prep.get_node("LastDrop").position.y<low,"Drip falls")
	check(cabin.get_node("Signal").scale.y!=initial,"Active signal")
	for i in [2,1,0,2]:
		setpiece.rewards(i)
		check(prep.silver.visible==(i==2) and prep.gold.visible==(i>0) and prep.second_gold.visible==(i>0),"Silver and two gold rewards %d"%i)
	for room in [prep,cabin]:
		var triangles := 0
		var meshes := 0
		for part in room.get_children():
			if not part is MeshInstance3D: continue
			meshes += 1
			triangles += part.mesh.surface_get_array_index_len(0)/3
			var bounds := true
			var aisle := true
			for vertex in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = part.transform*vertex
				if absf(p.x)>9. or absf(p.z)>7.: bounds = false
				if p.y>.1 and p.z> -3.7 and p.z<4.9 and p.x<6.1 and (p.x> -7.2 or absf(p.z)<3.): aisle = false
			check(bounds,part.name+" within shell")
			check(aisle,part.name+" leaves approach clear")
		check(meshes<12 and triangles<20000,room.name+" batching and triangle count")
		print(room.name," batches=",meshes," triangles=",triangles)
	if DisplayServer.get_name()!="headless":
		await preview(world)
	print("Galley ",checks," checks, failed=",failed)
	quit(1 if failed else 0)

func preview(world: Node3D) -> void:
	world._lighting()
	world.material.shader = world.STONE
	for center in [KITCHEN,CABIN]:
		world.tiles(Rect2(center.x-9.,center.z-7.,18.,14.))
		world._batch("Deck")
		world.blocks(center.x-9.,center.z-7.,18.,0.,true)
		world.blocks(center.x+9.,center.z+7.,18.,PI,false)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	for view in ["kitchen","cabin","toast","screen"]:
		var aim := KITCHEN if view in ["kitchen","toast"] else CABIN
		camera.size = 18.8
		if view in ["toast","screen"]:
			aim += Vector3(-2 if view=="toast" else 0,1.53,-4.9)
			camera.size = 5.3
		camera.position = aim+Vector3(8,16,13)
		camera.look_at(aim)
		await process_frame
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		check(picture.save_png(ProjectSettings.globalize_path("res://build/galley-"+view+".png"))==OK,"Capture "+view)
