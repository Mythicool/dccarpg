extends SceneTree

const Tide = preload("res://scripts/tide.gd")
const Level = preload("res://scripts/level_two.gd")
const OFFSET = Vector3(8,16,13)
var cam: Camera3D
var failures := 0
var samples := 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, label: String) -> void:
	samples += 1
	if not ok:
		failures += 1
		if failures < 6: push_error("Tide failure: "+label)

func _run() -> void:
	var corridor := Node3D.new()
	root.add_child(corridor)
	var swarms: Array[Tide] = []
	var reference := Tide._layout(3700)
	for n in 5:
		var swarm := Tide.new()
		var holder := swarm.build(corridor,3700+n%4)
		holder.position = Vector3(8*n,0,0)
		swarms.append(swarm)
		_check(holder.get_child_count()==2,"two instanced draws")
		_check(swarm._bodies.mesh==swarms[0]._bodies.mesh,"shared mesh")
		_check(swarm._bodies.instance_count==Tide.COUNT,"population")
		# The dummy renderer returns identity transforms for every MultiMesh.
		var placements := Tide._layout(3700+n%4)
		var prev := 99.
		for i in Tide.COUNT:
			var body: Transform3D = placements[i][0]
			var ref: Transform3D = reference[i][0]
			_check(body.is_finite() and absf(body.origin.x)<2.5 and absf(body.origin.z)<3.6,"bounds")
			if DisplayServer.get_name()!="headless":
				var shade := swarm._shades.get_instance_transform(i)
				_check(swarm._bodies.get_instance_transform(i).is_equal_approx(body),"uploaded transform")
				_check(absf(body.origin.x-shade.origin.x)<.00001 and absf(body.origin.z-shade.origin.z)<.00001,"contact")
			_check(body.origin.x<=prev,"west to east clearance order")
			_check(body.is_equal_approx(ref)==(n%4==0),"deterministic seed")
			prev = body.origin.x
		for i in range(-2,103):
			swarm.animate(2.5+n,1.-i*.01)
			var exposed := swarm._bodies.visible_instance_count
			_check(exposed==swarm._shades.visible_instance_count,"paired shadows")
			_check(absf(exposed-Tide.COUNT*clampf(1.-i*.01,0.,1.))<1.001,"population fraction")
		_check(swarm._bodies.visible_instance_count==0,"empty")
		swarm.animate(2.5+n,1.)
		_check(swarm._bodies.visible_instance_count==Tide.COUNT,"restored count")
	var triangles := Tide._grub.surface_get_array_index_len(0)/3
	_check(triangles<500,"mesh cost")
	print("Tide checks=",samples," swarms=",swarms.size()," count=",Tide.COUNT," triangles/grub=",triangles," failures=",failures)
	if DisplayServer.get_name()=="headless":
		quit(1 if failures else 0)
		return
	var place := Level.new()
	root.add_child(place)
	place._lighting()
	place.material.shader=place.STONE
	place.rng.seed=3721
	place.tiles(Rect2(-14,-6,35,12))
	place._batch("Tiles")
	for x in [-6.,0.,6.,12.,18.]:
		place._point(Vector3(x,4.,0.),Color("ffedcd"),2.45,8.6)
	place.blocks(-14,-6,35,0,true)
	place.blocks(21,6,35,PI,false)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	await _shot("play",13.4,Vector3(0,.43,0),OFFSET)
	var full := root.get_texture().get_image()
	swarms[0].animate(2.94,1.)
	await process_frame
	await RenderingServer.frame_post_draw
	var shifted := root.get_texture().get_image()
	var moving := 0
	for x in range(500,940,4):
		for y in range(250,560,4):
			if absf(shifted.get_pixel(x,y).r-full.get_pixel(x,y).r)>.09:
				moving += 1
	_check(moving>500,"animated body movement")
	print("Changed red samples over 0.44s: ",moving)
	await _shot("close",2.7,Vector3(.5,.2,1),Vector3(-.6,1,.9))
	swarms[0].animate(3.1,.5)
	await _shot("half",13.4,Vector3(0,.43,0),OFFSET)
	swarms[0].animate(3.65,0.)
	await _shot("clear",13.4,Vector3(0,.43,0),OFFSET)
	quit(1 if failures else 0)

func _shot(label: String, span: float, at: Vector3, offset: Vector3) -> void:
	cam.position = at+offset.normalized()*22.
	cam.size = span
	cam.look_at(at)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var status := root.get_texture().get_image().save_png("res://build/tide-"+label+".png")
	_check(status==OK,label+" capture")
