extends SceneTree
const Actor = preload("res://scripts/scavengers.gd")
const GAME = Vector3(8,16,13)
var units: Array[Actor] = []
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_review")

func _review() -> void:
	for i in 12:
		var kind := "dingo" if i%3==2 else "grub"
		var unit := Actor.new()
		root.add_child(unit)
		units.append(unit)
		unit.position = Vector3((i%3-1)*1.94,0,(i/3)*2.47)
		unit.rotation.y = i*.93
		var initial := unit.transform
		unit.setup(kind,i%3==1)
		unit.setup(kind)
		unit._phase = float(i)
		assert(unit.get_child_count()==1)
		var mesh: ArrayMesh = unit.get_child(0).mesh
		if i<3:
			var bounds := mesh.get_aabb()
			print(kind, " aabb ",bounds, " triangles ",mesh.surface_get_array_index_len(0)/3)
			assert(absf(bounds.position.y)<.045)
			assert(mesh.get_surface_count()==1)
			assert(mesh.surface_get_array_index_len(0)<18000)
			for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]: assert(v.is_finite())
		else:
			assert(mesh==units[i%3].get_child(0).mesh and unit._mat!=units[i%3]._mat)
		unit.pose(.1,.92,.35,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").x>.99)
		unit.pose(.2,.92,.5,0.,0.,0.)
		assert(unit._mat.get_shader_parameter("action").y>.99)
		unit.pose(.3,1.,.5,1.,0.,1.)
		assert(unit._mat.get_shader_parameter("action")==Vector4(0,0,0,1))
		assert(unit._mat.get_shader_parameter("gait")==Vector4(0,0,0,1))
		assert(unit.transform==initial)
	var base: AABB = units[0].get_child(0).mesh.get_aabb()
	var grown: AABB = units[1].get_child(0).mesh.get_aabb()
	assert(is_equal_approx(grown.size.x/base.size.x,1.76))
	assert(grown.size.z>2.*base.size.z)
	units[6].scale = Vector3.ONE*1.62
	units[6].pose(0.,1.,0.,0.,0.,0.)
	assert(is_equal_approx(units[6].scale.x,1.62))
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var world = load("res://scripts/world.gd").new()
	root.add_child(world)
	world._lighting()
	world.material.shader = world.STONE
	world.rng.seed=1183
	world._floor(-15,-12,30,30,Color("d9d7ce"))
	world._batch("PaleTiles")
	var fx=load("res://scripts/fx.gd").new()
	root.add_child(fx)
	for i in 12:
		fx.shadow(units[i],[.41,.73,.68][i%3])
		units[i].pose(.23,.91,0.,0.,0.,0.)
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	await _shot("play",13.4,Vector3(0,.3,3.62),GAME)
	for i in 12:
		units[i].visible = i<3
		units[i].rotation.y=0.
		units[i].pose(.055,0.,0.,0.,0.,0.)
	units[0].position.x=-1.32
	units[2].position.x=1.43
	for i in 3: world._point(units[i].position+Vector3(.36,1.44,1.19),Color("ffdbac"),.76,3.1)
	await _shot("angle",2.51,Vector3(0,.49,0),Vector3(.51,.39,1))
	await _shot("front",2.16,Vector3(0,.49,0),Vector3(.01,.09,1))
	await _shot("game",2.95,Vector3(0,.4,0),GAME)
	for i in 3: units[i].rotation.y=PI
	await _shot("back",2.79,Vector3(0,.39,0),Vector3(.43,.57,1))
	for i in 3:
		units[i].rotation.y=PI*.5
		units[i].position.x=(i-1.)*2.36
	await _shot("side",4.26,Vector3(0,.42,0),Vector3(0,.075,1))
	units[0].rotation.y=0.
	await _shot("mouth",.71,units[0].position+Vector3(0,.14,.14),Vector3(-.59,.38,1))
	units[0].hide()
	units[1].position=Vector3(-1.41,0,0)
	units[2].position=Vector3(1.13,0,0)
	for state in [["trot",.71,0.],["wind",0.,.35],["pounce",0.,.51],["dead",0.,0.]]:
		for i in [1,2]: units[i].pose(.41,state[1],state[2],0.,0.,1. if state[0]=="dead" else 0.)
		await _shot(state[0],3.36,Vector3(0,.44,0),Vector3(.1,.26,1))
	units[1].hide()
	units[2].rotation.y=0.
	units[2].pose(.1,0.,0.,0.,0.,0.)
	await _shot("mask",1.19,units[2].position+Vector3(0,.613,.396),Vector3(.49,.25,1))
	quit()

func _shot(label: String, span: float, at: Vector3, offset: Vector3) -> void:
	cam.position=at+offset.normalized()*11.
	cam.size=span
	cam.look_at(at)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var status:=root.get_texture().get_image().save_png("res://build/scavenge-"+label+".png")
	print(label," ",error_string(status))
	assert(status==OK)
