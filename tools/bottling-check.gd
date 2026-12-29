extends SceneTree

const KIT=preload("res://scripts/bottling.gd")
const FLOOR=preload("res://scripts/level_two.gd")
const LIMITS={"door":Vector3(6.2,3.94,1.09),"vat":Vector3(5.5,3.,5.3),"dice":Vector3(1.75,.42,1.25),
	"stash":Vector3(2.45,1.025,1.95),"jug":Vector3(.6,.78,.48)}

func _initialize(): call_deferred("check")

func check():
	var room:=FLOOR.new()
	root.add_child(room)
	room.rng.seed=32
	room.material.shader=room.STONE
	room._lighting()
	var center:=Vector3(900,0,160)
	room.tiles(Rect2(887,152,26,18))
	room._batch("Tiles")
	room.blocks(887,152,26,0.,true)
	room._point(center+Vector3(.4,3,.47),Color("eeffff"),2.84,8.2)
	var models:={}
	var bad:=0
	for spec in [["door",0,-8],["vat",0,-1.184],["dice",-4.4,2.64],["stash",3.89,3.2],["jug",.825,4.53]]:
		var item:=KIT.new()
		item.position=center+Vector3(spec[1],0,spec[2])
		room.add_child(item)
		var t:=Time.get_ticks_usec()
		item.setup(spec[0])
		var elapsed:=Time.get_ticks_usec()-t
		models[spec[0]]=item
		var limit:Vector3=LIMITS[spec[0]]
		var bounds:=AABB()
		var faces:=0
		for n in item.get_children():
			if not n is MeshInstance3D or not n.mesh is ArrayMesh: continue
			bounds=bounds.merge(n.get_aabb())
			faces+=int(n.mesh.surface_get_array_index_len(0)/3)
			for p in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var depth:float=p.z if spec[0]=="door" else absf(p.z)*2.
				if not p.is_finite() or p.y<-.006 or p.y>limit.y or absf(p.x)*2.>limit.x or depth>limit.z or depth<0.:
					push_error("Outside expected footprint at %s on %s"%[p,spec[0]])
					bad+=1
					break
		print(spec[0]," ",elapsed," us; ",faces," triangles; ",bounds)
		if faces<100 or faces>21000: bad+=1
	for state in [false,true,false]:
		models.jug.set_lit(state)
		models.door.set_broken(state)
		if models.jug._flame.visible!=state or models.door._broken.visible!=state or models.door._whole.visible==state:
			bad+=1
			push_error("Model state did not toggle")
	if bad or DisplayServer.get_name()=="headless":
		quit(1 if bad else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["floor","vat",13.4,.66],["gate","door",5.94,1.72,Vector3(4,6,16)],
		["broken","door",5.94,1.72,Vector3(4,6,16)],["tub","vat",5.8,1.18],
		["stakes","dice",1.85,.19],["stock","stash",2.73,.42],["jug","jug",1.54,.42],["lit","jug",1.78,.582]]:
		models.jug.set_lit(shot[0] in ["floor","lit"])
		models.door.set_broken(shot[0]=="broken")
		var target:Vector3=models[shot[1]].position+Vector3.UP*shot[3]
		cam.size=shot[2]
		cam.position=target+(shot[4] if shot.size()>4 else Vector3(8,16,13))
		cam.look_at(target)
		for i in 4: await process_frame
		if root.get_texture().get_image().save_png("res://build/bottling-%s.png"%shot[0])!=OK:
			quit(1)
			return
	quit()
