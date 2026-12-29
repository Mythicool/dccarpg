extends SceneTree

const Bank = preload("res://scripts/backdraft.gd")
const Level = preload("res://scripts/level_two.gd")
var samples := 0
var failures := 0
var camera: Camera3D
var haze := Bank.new()

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	samples += 1
	if not ok:
		failures += 1
		if failures<=5: push_error(message)

func _shot(label: String, t: float, strength: float) -> Image:
	haze.animate(t,strength)
	for i in 2: await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_check(img.save_png("res://build/backdraft-"+label+".png")==OK,"capture failed")
	return img

func _run() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var plume := haze.build(holder)
	_check(plume.get_child_count()==3 and haze._layers.size()==3,"three layers")
	_check(plume.get_child(1).mesh.get_faces().size()==Bank.ROLLS*6,"smoke cost")
	_check(plume.get_child(2).mesh.get_faces().size()==Bank.SPARKS*Bank.SEGMENTS*6,"ember cost")
	for i in 321:
		var t := i*.05
		var power := sin(3.*t)
		var p := Vector3(964.+t*5.,0.,95.)
		plume.position = p
		plume.visible = i%2==0
		haze.animate(t,power)
		_check(plume.position==p and plume.visible==(i%2==0),"caller owns placement")
		for mat in haze._layers:
			_check(is_equal_approx(mat.get_shader_parameter("clock"),t),"time synchronization")
			_check(is_equal_approx(mat.get_shader_parameter("pressure"),maxf(0.,power)),"pressure clamped")
	if DisplayServer.get_name()!="headless":
		var corridor := Level.new()
		root.add_child(corridor)
		corridor._lighting()
		corridor.material.shader = corridor.STONE
		corridor.rng.seed = 3891
		corridor.tiles(Rect2(-16,-5,32,10))
		corridor._batch("Floor")
		corridor.blocks(-16,-5,32,0,true)
		corridor.blocks(16,5,32,PI,false)
		for x in [-12.,-6.,0.,6.,12.]:
			corridor._point(Vector3(x,4.,0.),Color("ffedcd"),2.45,8.6)
		corridor.position = plume.position
		camera = Camera3D.new()
		root.add_child(camera)
		camera.current = true
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 13.4
		var target := plume.position + Vector3(1.,.43,0.)
		camera.position = target + Vector3(8,16,13)
		camera.look_at(target)
		var low := await _shot("low",3.2,0.)
		var high := await _shot("play",3.2,1.)
		var later := await _shot("roll",3.91,1.)
		plume.hide()
		var clear := await _shot("clear",3.91,1.)
		var intensity := 0
		var motion := 0
		var dense := 0
		var spill := 0
		for x in range(0,high.get_width(),3):
			for y in range(0,high.get_height(),3):
				var b := high.get_pixel(x,y).b
				intensity += int(absf(low.get_pixel(x,y).b-b)>.05)
				motion += int(absf(later.get_pixel(x,y).b-b)>.064)
				dense += int(clear.get_pixel(x,y).b-b>.35)
				if x>860: spill += int(absf(clear.get_pixel(x,y).b-b)>.1)
		print("Changed blue samples with intensity=",intensity," motion=",motion," dense=",dense," spill=",spill)
		_check(intensity>250,"intensity articulation")
		_check(motion>900,"moving smoke bank")
		_check(dense>500,"dense smoke center")
		_check(spill==0,"keep the escape direction clear")
		plume.show()
		camera.size = 8.9
		target = plume.position + Vector3(-2.7,1.4,0.)
		camera.position = target + Vector3(8,16,13)
		camera.look_at(target)
		await _shot("close",5.1,.91)
	print("RESULT backdraft checks=",samples," failures=",failures)
	quit(1 if failures else 0)
