extends SceneTree

const Outrider := preload("res://scripts/outrider.gd")
const Stage := preload("res://scripts/world.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if ok: return
	failures += 1
	if failures <= 5: push_error(message)

func _run() -> void:
	var rider := Outrider.new()
	var other := Outrider.new()
	var pen := Node3D.new()
	root.add_child(pen)
	var body := rider.build(pen)
	var second := other.build(pen)
	second.position = Vector3(2.4,0,0)
	second.rotation.y = 1.1
	check(body == rider.build(pen) and body.get_child_count()==1,"Repeated setup duplicated the actor")
	var saddle := rider._saddle as MeshInstance3D
	var lance := rider._lance
	check(saddle.mesh == (other._saddle as MeshInstance3D).mesh,"Unshared rider geometry")
	check(lance.mesh == other._lance.mesh,"Unshared weapon geometry")
	check(rider._paint != other._paint,"Shared windup material")
	var triangles := 0
	for part in [saddle,lance]:
		var mesh: ArrayMesh = part.mesh
		var arrays := mesh.surface_get_arrays(0)
		triangles += mesh.surface_get_array_index_len(0)/3
		for p: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
			check(p.is_finite() and p.length() < 1.87,"Vertex out of bounds")
	check(triangles<9000,"Rider triangle count")
	var previous := -1.
	var start := lance.to_global(Vector3.UP*1.194)
	var top := 0.
	var low := 10.
	var max_gap := 0.
	for i in 241:
		var w := clampf((i-120)/90.,0.,1.)
		rider.pose(i/60.,i<120,w,true)
		other.pose(i/60.,false,0.,false)
		check(saddle.is_visible_in_tree() and not other._lance.is_visible_in_tree(),"Rider visibility")
		check(other._dog.is_visible_in_tree() and second.position==Vector3(2.4,0,0) and is_equal_approx(second.rotation.y,1.1),"Mount transform")
		check(body.transform==Transform3D.IDENTITY and lance.global_transform.is_finite(),"Caller transform")
		check(is_zero_approx(other._paint.get_shader_parameter("brace")),"Cross-instance windup")
		var action: Vector4 = rider._dog._mat.get_shader_parameter("action")
		var gait: Vector4 = rider._dog._mat.get_shader_parameter("gait")
		var socket := Vector3(gait.x*.031,.017*gait.z+.032*absf(gait.x)-.093*action.x,-.117*action.x)
		max_gap = maxf(max_gap,(saddle.position-socket).length())
		check(lance.global_position.distance_to(saddle.to_global(Outrider.GRIP))<.001,"Weapon grip")
		if i<120:
			top = maxf(top,saddle.position.y)
			low = minf(low,saddle.position.y)
		else:
			var pitch := acos(clampf(lance.basis.y.y,-1.,1.))
			check(pitch>=previous,"Thrust jerked backward")
			previous = pitch
	check(max_gap<.001,"Rider separated from moving saddle")
	check(top-low>.035,"No vertical stride")
	var finish := lance.to_global(Vector3.UP*1.194)
	check(finish.z>1.34 and finish.y<1. and finish.y>.7 and start.y>1.95,"Lance does not level toward +Z")
	rider.pose(4.,true,1.,false)
	check(not lance.is_visible_in_tree() and rider._dog.is_visible_in_tree(),"Unseated weapon still visible")
	check(rider._dog._mat.get_shader_parameter("action").x>.99,"Unseated windup missing")
	rider.pose(4.,false,0.,true)
	check(lance.is_visible_in_tree() and is_zero_approx(rider._paint.get_shader_parameter("brace")),"Rearming failed")
	print("OUTRIDER triangles=",triangles," stance=",start," charge=",finish," saddle gap=",max_gap)
	if DisplayServer.get_name()!="headless":
		second.hide()
		await _render(rider,body)
	print("OUTRIDER checks=",checks," failures=",failures)
	quit(1 if failures else 0)

func _render(rider,body: Node3D) -> void:
	var stage := Stage.new()
	root.add_child(stage)
	stage._lighting()
	stage.material.shader = Stage.STONE
	stage._box(Vector3(0,-.16,0),Vector3(16,.3,16),Stage.STONE_BLUE)
	stage._batch("Outrider ground")
	stage._point(Vector3(-1.4,2.7,2.7),Color("ffe9d1"),2.3,5.9)
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.01
	camera.current = true
	for view in ["front","side","rear","charge","unseated","game","game-charge"]:
		var focus := Vector3(0,1.,0)
		var angle := Vector3(2.1,.96,4.2)
		if view=="side": angle = Vector3(4.,.53,.2)
		if view=="rear":
			angle = Vector3(-2.1,1.65,-4.2)
			focus.y = 1.16
		if view=="charge": angle = Vector3(3.,.9,2.)
		if view.begins_with("game"):
			angle = Vector3(8,16,13)
			camera.size = 5.
			body.rotation.y = -.38
		rider.pose(1.18,view=="side",1. if view.ends_with("charge") else 0.,view!="unseated")
		camera.position = focus+angle
		camera.look_at(focus)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var shot := root.get_texture().get_image()
		check(shot.save_png("res://build/outrider-"+view+".png")==OK,"Capture failed")
