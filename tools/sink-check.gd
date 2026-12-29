extends SceneTree

const Well := preload("res://scripts/sink.gd")
const Stage := preload("res://scripts/world.gd")
const CENTER := Vector3(1010,0,95)
var well := Well.new()
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 4: push_error(message)

func _run() -> void:
	root.add_child(well)
	well.position = CENTER
	well.setup()
	var parts := well.get_child_count()
	well.setup()
	check(parts == well.get_child_count(),"Repeated setup duplicated geometry")
	var mesh: ArrayMesh = well.get_node("Archivolts/The descent").mesh
	var vertices: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var max_r := 0.
	var height := 0.
	var corners := {}
	var steps := {}
	for p in vertices:
		var r := Vector2(p.x,p.z).length()
		if absf(absf(p.x)-3.1)<.001 and absf(absf(p.z)-3.1)<.001:
			corners[p] = true
		else:
			max_r = maxf(r,max_r)
		if absf(r-1.51)<.001 and p.y < 0.:
			var tread := roundi((-p.y-.055)/.175)
			if absf(-p.y-.055-.175*tread)<.001: steps[tread] = true
		height = maxf(height,p.y)
		check(p.is_finite(),"Invalid stone vertex")
		if absf(p.z)<1.8 and p.x<0.: check(p.y<.14,"Drive lane obstructed")
	check(max_r <= 4.301,"Stone exceeds radius")
	check(corners.size()==4,"Missing square corner")
	check(steps.size()==32,"Incomplete spiral")
	check(height>3.5 and height<4.3,"Crown height")
	print("SINK stone radius=",max_r," height=",height," steps=",steps.size()," corners=",corners.size()," triangles=",mesh.surface_get_array_index_len(0)/3)

	var a := well.mound()
	var b := well.mound()
	check(not a.get_parent() and not b.get_parent(),"Mound ownership")
	root.add_child(a)
	root.add_child(b)
	a.position = CENTER-Vector3(6,0,0)
	b.position = CENTER-Vector3(7,0,4)
	var radius := 0.
	var crest := 0.
	var triangles := 0
	for i in 2:
		var part: MeshInstance3D = a.get_child(i)
		check(part.mesh == b.get_child(i).mesh,"Shared mound geometry")
		triangles += part.mesh.surface_get_array_index_len(0)/3
		var data := part.mesh.surface_get_arrays(0)
		for p: Vector3 in data[Mesh.ARRAY_VERTEX]:
			radius = maxf(radius,Vector2(p.x,p.z).length())
			crest = maxf(crest,p.y)
	check(radius>=1.4 and radius<1.59,"Mound footprint")
	check(crest>=1.1 and crest<=1.7,"Mound height")
	print("SINK mound radius=",radius," height=",crest," triangles=",triangles)
	if DisplayServer.get_name()!="headless": await _render(a)
	well.rupture(a)
	well.consume()
	well.tick(.28)
	check(well._seal.visible and well._glow.light_energy>2.,"Rule did not flash")
	check(not a.sleeping.visible and a.bugs.visible and a.husks.visible,"Burst")
	check(b.sleeping.visible and not b.bugs.visible,"Mound independence")
	well.rupture(a)
	check(is_equal_approx(a.age,.28),"Repeated rupture restarted burst")
	well.rupture(b)
	b.free()
	for frame in 211:
		well.tick(1./60.)
		if a.bugs.visible:
			for i in Well.HATCHLINGS:
				var tr: Transform3D = a.bugs.multimesh.get_instance_transform(i)
				check(tr.is_finite() and tr.origin.length()<4.1,"Hatchling motion bounds")
		if frame==60: check(a.bugs.visible and not a.husks.visible,"Husk separation")
		if frame==100: check(not well._seal.visible,"Rule did not finish")
	check(not a.bugs.visible and not a.husks.visible and well._hatching.is_empty(),"Burst did not finish")
	check(well.position == CENTER and a.position == CENTER-Vector3(6,0,0),"Caller transforms changed")
	print("SINK checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func _frame() -> Image:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func _render(a: Node3D) -> void:
	var stage := Stage.new()
	root.add_child(stage)
	stage._lighting()
	stage.material.shader = Stage.STONE
	stage.position = CENTER
	# Match the square opening and isometric camera of the level.
	for s in [-1.,1.]:
		stage._box(Vector3(s*9.1,-.14,0),Vector3(12,.3,20),Stage.STONE_BLUE)
		stage._box(Vector3(0,-.14,s*6.55),Vector3(6.2,.3,6.9),Stage.STONE_BLUE)
	stage._batch("Tile cutout")
	stage._point(Vector3(-5.,3.,-1.),Color("ffe9cd"),3.,7.)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.4
	var look := CENTER+Vector3(-2,.43,0)
	camera.position = look + Vector3(8,16,13)
	camera.look_at(look)
	camera.current = true
	var idle := await _frame()
	well.consume()
	well.tick(.39)
	var active := await _frame()
	var glow := 0
	var dark := 0
	var shift := 0
	var warm := 0
	var scale_by := Vector2(idle.get_size())/root.get_visible_rect().size
	for x in range(-60,61):
		for z in range(-60,61):
			var offset := Vector3(x*.066,.12,z*.066)
			var screen := Vector2i(camera.unproject_position(CENTER+offset)*scale_by)
			var before := idle.get_pixelv(screen)
			var after := active.get_pixelv(screen)
			if before.g-before.r>.21 and before.g>.47: glow += 1
			if offset.length()<2.3 and before.get_luminance()<.128: dark += 1
			if after.g-before.g>.16 and offset.length()<3.1: shift += 1
			if offset.length() < 1.48:
				var spot := Vector2i(camera.unproject_position(a.position+offset+Vector3.UP*.4)*scale_by)
				var shell := idle.get_pixelv(spot)
				if shell.r-shell.b>.17: warm += 1
	check(glow > 130,"Rim lights")
	check(dark > 300,"Dark center")
	check(shift > 220,"Rule pulse")
	check(warm > 160,"Dormant brood contrast")
	print("SINK visible glow=",glow," void=",dark," draw=",shift," brood=",warm)

	# Hold all other motion still while comparing the flying insects with
	# the emptied mound at the same location in the scene.
	var burst := well.mound()
	root.add_child(burst)
	burst.position = a.position
	a.hide()
	well.rupture(burst)
	well.tick(1.82)
	var flying := await _frame()
	burst.bugs.hide()
	var empty := await _frame()
	var wings := 0
	for x in range(0,flying.get_width(),2):
		for y in range(0,flying.get_height(),2):
			var d := flying.get_pixel(x,y)-empty.get_pixel(x,y)
			if absf(d.r)+absf(d.g)+absf(d.b)>.16: wings += 1
	check(wings*5000 > flying.get_width()*flying.get_height(),"Emergents not visible")
	print("SINK sampled emergent pixels=",wings)
	burst.free()
	a.show()
