extends SceneTree
const Diner = preload("res://scripts/diner.gd")
const World = preload("res://scripts/world.gd")
const CENTER = Vector3(1136,0,68)
const VIEW = Vector3(8.,16.,13.)
var camera: Camera3D
var errors := 0

func _initialize() -> void:
	call_deferred("_check")

func _assert(ok: bool,detail: String) -> void:
	if not ok:
		errors += 1
		if errors<6: push_error(detail)

func _capture(label: String,at: Vector3,span: float,offset:=VIEW) -> void:
	camera.position = CENTER+at+offset.normalized()*24.
	camera.look_at(CENTER+at)
	camera.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	_assert(root.get_texture().get_image().save_png("res://build/diner-"+label+".png")==OK,"capture")

func _check() -> void:
	var stage := World.new()
	root.add_child(stage)
	stage.position = CENTER
	var diner := Diner.new()
	var started := Time.get_ticks_usec()
	var room := diner.build(stage)
	var ms := (Time.get_ticks_usec()-started)*.001
	_assert(diner.build(stage)==room,"duplicate build")
	_assert(diner.room.timer_label.text=="4D  20H","initial time")
	diner.set_clock(115*3600+1)
	_assert(diner.room.timer_label.text=="4D  20H","clock rounds early")
	diner.set_clock(115*3600)
	_assert(diner.room.timer_label.text=="4D  19H","clock stuck")
	diner.set_clock(116*3600)
	var triangles := 0
	var batches := 0
	var labels := 0
	var lights := 0
	for child in room.get_children():
		if child is Label3D: labels+=1
		if child is OmniLight3D: lights+=1
		if not child is MeshInstance3D: continue
		batches+=1
		var data: Array = child.mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		triangles+=idx.size()/3
		for i in range(0,idx.size(),3):
			var a := vertices[idx[i]]
			var b := vertices[idx[i+1]]
			var c := vertices[idx[i+2]]
			_assert(a.is_finite() and b.is_finite() and c.is_finite(),"nonfinite vertex")
			if maxf(a.y,maxf(b.y,c.y))<.06: continue
			var bounds := Rect2(Vector2(a.x,a.z),Vector2.ZERO).expand(Vector2(b.x,b.z)).expand(Vector2(c.x,c.z))
			var inside := false
			for block: Rect2 in Diner.BLOCKS:
				if block.grow(.001).encloses(bounds): inside=true
			_assert(inside,"%s exceeds BLOCKS %s"%[child.name,bounds])
	for target in [Vector2(-12,0),Vector2(-8,0),Vector2(0,-3),Vector2(6,2)]:
		for block: Rect2 in Diner.BLOCKS:
			_assert(not block.grow(1.2).has_point(target),"target blocked %s"%target)
	print("DINER failures=%d batches=%d triangles=%d labels=%d lights=%d build_ms=%.1f"%[errors,batches,triangles,labels,lights,ms])
	if DisplayServer.get_name()=="headless":
		quit(errors)
		return
	stage.material.shader = World.STONE
	stage._lighting()
	stage._floor(-12,-8,24,16)
	stage._box(Vector3(0,1.94,-8.19),Vector3(24,3.88,.38),World.STONE_BLUE)
	stage._batch("Room")
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(camera)
	camera.current = true
	await _capture("room",Vector3(0,.42,0),23.)
	await _capture("entry",Vector3(-8,.43,0),13.4)
	await _capture("monitor",Vector3(0,.43,-3),13.4)
	await _capture("equipment",Vector3(6,.43,2),13.4)
	await _capture("counter",Vector3(-7.5,1.58,-6.4),6.1,Vector3(.36,.69,1.13))
	await _capture("weights",Vector3(7.,.64,4.),2.25,Vector3(.37,.71,.66))
	await _capture("seating",Vector3(-4.8,.76,5.49),3.4,Vector3(.37,.71,.66))
	quit(errors)
