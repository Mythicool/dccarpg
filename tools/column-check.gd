extends SceneTree
const Column=preload("res://scripts/column.gd")
const Geo=preload("res://scripts/world.gd")
var checks:=0
var errors:=0
var cam:Camera3D

func _initialize():
	call_deferred("run")

func expect(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		if errors<6: push_error(label)

func run():
	var stage:=Geo.new()
	root.add_child(stage)
	var train:=Column.new()
	var start:=Time.get_ticks_msec()
	var model:=train.build(stage)
	var ms:=Time.get_ticks_msec()-start
	expect(model==train.build(stage) and train.carts.size()==6,"Duplicate or missing cart")
	expect(train.passengers.size()==36 and train.axles.size()==12,"Count mismatch")
	var triangles:=0
	var last:=6
	for i in 201:
		var approach:=minf(i*.01,1.)
		var descent:=maxf(i*.01-1.,0.)
		train.update(approach,descent)
		var visible:=0
		for n in 6:
			var cart:=train.carts[n]
			expect(cart.transform.is_finite(),"Bad cart transform")
			if cart.visible: visible+=1
			if i==100:
				var wanted:=Vector3(1350.-4.4*floori(n*.5),0.,93.+(n%2)*4.)
				expect(cart.position.is_equal_approx(wanted),"Cart parked in wrong lane")
				for part:MeshInstance3D in cart.get_children():
					var bounds:=part.transform*part.get_aabb()
					triangles+=part.mesh.surface_get_array_index_len(0)/3
					expect(bounds.position.z>=-1.01 and bounds.end.z<=1.01,"Aisle obstruction")
					expect(bounds.position.x>=-1.49 and bounds.end.x<=2.29,"Overlapping carts")
			if i<=100:
				for k in 2:
					var axle:=train.axles[n*2+k]
					var angle:=19.*(1.-approach)/Column.RADIUS+.35*k
					expect(absf(axle.position.y-Column.RADIUS-.014)<.0001,"Wheel contact")
					expect(axle.basis.x.distance_to(Vector3.RIGHT.rotated(Vector3.BACK,angle))<.0001,"Wheel rotation")
			for k in 6:
				var rider:=train.passengers[n*6+k]
				expect(rider.get_parent()==cart and rider.is_visible_in_tree()==cart.visible,"Passenger lost")
		if i==0 or i==200: expect(visible==0,"Convoy outside active sequence")
		elif i<=100: expect(visible==6,"Cart missing on approach")
		else:
			expect(visible<=last and visible%2==0,"Cart returned after descending")
			last=visible
	train.update(1.,0.)
	expect(train.carts[0].position==Vector3(1350.,0.,93.) and train.carts[5].visible,"Rewind")
	if DisplayServer.get_name()!="headless":
		stage._lighting()
		stage.material.shader=Geo.STONE
		stage.rng.seed=41
		for j in 19:
			for k in 12:
				stage._box(Vector3(1336.5+j,-.124,89.5+k),Vector3(.984,.25,.984),stage._jitter(Geo.STONE_BLUE))
		stage._batch("Gallery")
		for x in [1342.,1346.,1351.]:
			stage._point(Vector3(x,3.4,95.),Color("ffca95"),2.7,7.)
		cam=Camera3D.new()
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		root.add_child(cam)
		cam.current=true
		await shot("convoy",Vector3(1345.75,.64,95),Vector3(8,16,13),12.)
		await shot("cart",Vector3(1350.3,.86,93.),Vector3(8,7,12),3.42)
	print("RESULT column checks=",checks," failures=",errors," carts=",train.carts.size()," riders=",train.passengers.size()," tris=",triangles," build_ms=",ms)
	quit(1 if errors else 0)

func shot(tag:String,focus:Vector3,view:Vector3,size:float):
	cam.position=focus+view
	cam.size=size
	cam.look_at(focus)
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw
	expect(root.get_texture().get_image().save_png("res://build/column-"+tag+".png")==OK,"Could not save preview")
