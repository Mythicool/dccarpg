extends SceneTree

const TABLE=preload("res://scripts/pedal.gd")
const FLOOR=preload("res://scripts/level_two.gd")
var failures:=0
var checks:=0

func _initialize(): call_deferred("run")

func check(result:bool,label:String):
	checks+=1
	if not result:
		if failures<6: push_error(label)
		failures+=1

func run():
	var room:=FLOOR.new()
	root.add_child(room)
	var prop:=TABLE.new()
	room.add_child(prop)
	prop.setup("table")
	prop.recover(.43)
	check(not prop._ash and prop._tools.visible,"Upright bench changed during recovery")
	prop.set_cover(true)
	prop.rotation.x=-PI/2.
	prop.position=Vector3(926,.72,98.5)
	var before:=prop.transform
	var mesh:=prop._bench_body.mesh
	var vertex:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low:=INF
	var high:=-INF
	var farthest:=0.
	var reverse:=false
	var t_sample:Transform3D
	var chip_sample:Transform3D
	for i in 241:
		var t:=i/200.
		prop.recover(t)
		check(before==prop.transform and not prop._tools.visible,"Host moved or tools appeared")
		var pose:=prop._bench_body.transform
		var ground:=INF
		for p in vertex: ground=minf(ground,(before*(pose*p)).y)
		low=minf(low,ground)
		high=maxf(high,ground)
		check(ground>.035 and ground<.041,"Pivot left its rail at t=%f"%t)
		var top:=Vector3(0,.9,.68)
		farthest=maxf(farthest,(pose*top).distance_to(top))
		if prop._bench_body.rotation.x<-.02: reverse=true
		if i==90:
			t_sample=pose
			chip_sample=prop._ash.multimesh.get_instance_transform(11)
		if prop._ash and prop._ash.visible:
			var chips:=prop._ash.multimesh
			for j in chips.instance_count:
				var chip:=chips.get_instance_transform(j)
				var height:float=(before*chip.origin).y
				check(chip.is_finite() and height>.08 and height<1.62,"Bad debris position")
	check(reverse and farthest>.149,"Bench did not visibly rock back and forth")
	check(prop._bench_body.transform==Transform3D.IDENTITY and not prop._ash.visible and prop._bench_body.mesh==mesh,"Resting prop changed")
	prop.recover(.45)
	check(t_sample==prop._bench_body.transform and chip_sample==prop._ash.multimesh.get_instance_transform(11),"Different pose on rewind")
	prop.set_cover(false)
	check(prop._tools.visible and prop._bench_body.transform==Transform3D.IDENTITY and not prop._ash.visible,"Recovering table did not stow correctly")
	prop.set_cover(true)
	prop.recover(.32)
	prop.recover(2.)
	check(not prop._ash.visible and prop._bench_body.transform==Transform3D.IDENTITY,"Clamped late frame left debris behind")
	print("Pivot heights ",low," to ",high,", max edge travel ",farthest)
	if DisplayServer.get_name()!="headless" and not failures:
		room.rng.seed=33034
		room.material.shader=room.STONE
		room._lighting()
		room.tiles(Rect2(917,85,26,20))
		room._batch("Tiles")
		room._point(prop.position+Vector3(1.,2.8,.65),Color("ffe0b1"),2.4,5.5)
		room._point(prop.position+Vector3(-1.26,2.,-2.),Color("f78946"),4.,6.)
		var cam:=Camera3D.new()
		root.add_child(cam)
		cam.current=true
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		var target:=prop.position+Vector3(0,0,-.48)
		for shot in [["rise",.106,2.9],["fall",.47,2.9],["end",1.2,2.9],["play",.39,11.]]:
			prop.recover(shot[1])
			cam.position=target+Vector3(8,16,13)
			cam.size=shot[2]
			cam.look_at(target)
			for n in 3: await process_frame
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/recovery-%s.png"%shot[0])==OK,"Failed capture")
	print("RESULT ",checks," checks, 241 poses, ",failures," failures")
	quit(1 if failures else 0)
