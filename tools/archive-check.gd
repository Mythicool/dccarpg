extends SceneTree
## Read the room in isolation at its actual Floor Two lighting coordinates.
const Guild = preload("res://scripts/archive.gd")
const Actor = preload("res://scripts/actors.gd")
const CENTER = Vector3(997,0,68)
const VIEW = Vector3(8.,16.,13.)
var errors := 0
var camera: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		errors+=1
		if errors<=6: push_error(message)

func _shot(label: String, focus: Vector3, direction: Vector3, span: float) -> void:
	camera.position = CENTER+focus+direction.normalized()*24.
	camera.look_at(CENTER+focus)
	camera.size = span
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	var path := "res://build/archive-%s.png"%label
	check(root.get_texture().get_image().save_png(path)==OK,"save image")
	print(path)

func _run() -> void:
	var room := Guild.new()
	root.add_child(room)
	room.position = CENTER
	var started := Time.get_ticks_usec()
	room.build()
	var elapsed := (Time.get_ticks_usec()-started)*.001
	var children := room.get_child_count()
	room.build()
	check(room.get_child_count()==children,"room built twice")
	var triangles := 0
	var batches := 0
	var lights := 0
	var spaces := {
		"door":Rect2(-10.,-3.,5.,6.),
		"desk":Rect2(-1.,-3.,2.,2.),
		"chest":Rect2(2.5,1.5,3.,3.),
		"puddle":Rect2(3.3,-1.7,3.4,3.4)
	}
	for n in room.get_children():
		if n is OmniLight3D: lights+=1
		if not n is MeshInstance3D: continue
		batches+=1
		var data: Array = n.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		triangles+=index.size()/3
		for i in range(0,index.size(),3):
			var a := vertices[index[i]]
			var b := vertices[index[i+1]]
			var c := vertices[index[i+2]]
			check(a.is_finite() and b.is_finite() and c.is_finite(),"invalid vertex")
			if maxf(a.y,maxf(b.y,c.y))<=.06: continue
			# The jambs touch z = +/-3 and must not project into the opening.
			var r := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
			for key in spaces:
				check(not r.intersects(spaces[key]),n.name+" obstructs "+key)
	print("ARCHIVE CHECKS ",errors," failures   batches=",batches,"  triangles=",triangles,"  lights=",lights,"  build=",elapsed," ms")
	if DisplayServer.get_name()=="headless":
		quit(errors)
		return
	var lighting := preload("res://scripts/world.gd").new()
	root.add_child(lighting)
	lighting._lighting()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current=true
	await _shot("overview",Vector3(0,.69,-.35),VIEW,23.)
	await _shot("detail",Vector3(0,1.21,-4.),Vector3(.58,.95,1.47),3.45)
	await _shot("sign",Vector3(0,1.85,-9.),Vector3(.3,.38,1.37),6.7)
	for kind in ["carl_early","donut_early"]:
		var a := Actor.new()
		root.add_child(a)
		a.setup(kind)
		a.set_pass(true)
		a.set_sleeve(false)
		a.position=CENTER+Vector3(0 if kind=="carl_early" else 1.32,0,-2.)
		a.rotation.y=PI
	await _shot("desk",Vector3(0,.75,-2.),VIEW,12.06)
	await _shot("west",Vector3(-8.31,.71,.07),VIEW,12.06)
	await _shot("east",Vector3(4.,.71,2.),VIEW,12.06)
	quit(errors)
