extends SceneTree

var errors := 0
var samples := 0
var camera: Camera3D
var pool = preload("res://scripts/pool.gd").new()

func _initialize() -> void: call_deferred("run")

func check(ok: bool, label: String) -> void:
	samples += 1
	if not ok:
		errors += 1
		if errors<=3: push_error(label)

func shot(label: String, seconds: float, span: float) -> Image:
	pool.animate(seconds)
	camera.size = span
	for n in 3: await process_frame
	await RenderingServer.frame_post_draw
	var pixels := root.get_texture().get_image()
	check(pixels.save_png("res://build/pool-"+label+".png")==OK,"save")
	return pixels

func run() -> void:
	var anchor := Vector3(1002.,0.,68.)
	var stage := Node3D.new()
	root.add_child(stage)
	var prop: Node3D = pool.build(stage)
	prop.position = anchor
	check(pool.build(stage)==prop and prop.get_child_count()==1,"build once")
	var mesh: Mesh = prop.get_child(0).mesh
	check(mesh.get_surface_count()==1,"draw batch")
	var points = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var rim := 0.
	for i in points.size():
		var p: Vector3 = points[i]
		var r := Vector2(p.x,p.z).length()
		check(r<=1.6 and p.y>.016,"bounds")
		if i>=points.size()-pool.SIDES: rim+=r
	check(absf(rim/pool.SIDES-1.39)<.001,"radius")
	for i in 180:
		pool.animate(i/60.)
		check(is_equal_approx(pool.material.get_shader_parameter("seconds"),i/60.),"phase")
	if DisplayServer.get_name()!="headless":
		var lighting = preload("res://scripts/world.gd").new()
		root.add_child(lighting)
		lighting._lighting()
		var room = preload("res://scripts/archive.gd").new()
		root.add_child(room)
		room.position = anchor-Vector3(5,0,0)
		room.build()
		camera = Camera3D.new()
		root.add_child(camera)
		camera.current = true
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.position = anchor+Vector3(8,16,13)
		camera.look_at(anchor)
		await shot("play",.33,13.4)
		var a := await shot("near",.34,3.65)
		var b := await shot("later",.95,3.65)
		var changed := 0
		for x in range(0,a.get_width(),6):
			for y in range(0,a.get_height(),6):
				if absf(a.get_pixel(x,y).g-b.get_pixel(x,y).g)>.035: changed+=1
		check(changed>200,"visible waves")
		print("Animated pixels sampled ",changed)
	print("POOL ",samples," checks, ",errors," failures. Mean radius ",rim/pool.SIDES)
	quit(1 if errors else 0)
