extends SceneTree

const Room=preload("res://scripts/market.gd")
const F=preload("res://scripts/floor.gd")
const GAME:=Vector3(8,16,13)
var room:Room
var cam:Camera3D
var failed:=false

func _initialize() -> void:
	call_deferred("_check")

func expect(ok:bool,label:String) -> void:
	if not ok:
		push_error(label)
		failed=true

func _check() -> void:
	room=Room.new()
	root.add_child(room)
	room._lighting()
	room.setup()
	room.shift(0.)
	expect(room.crew.size()==40,"Forty workers at the lookout")
	var meshes:={}
	var obstacles:Array[Vector2]=[]
	for j in 8:
		obstacles.append(Vector2(925.+j%4*1.12,91.+floori(j/4.)*.86))
	for local in [Vector2(.0,1.997),Vector2(-1.262,1.663),Vector2(1.471,1.456),
		Vector2(1.133,1.974),Vector2(1.799,1.919),Vector2(-1.923,.956),Vector2(-2.295,.497),
		Vector2(1.946,-1.256),Vector2(-1.946,-1.256)]:
		obstacles.append(Vector2(931,89)+local.rotated(.54))
	for w in room.crew:
		var mesh:ArrayMesh=w.actor.get_child(0).mesh
		if not meshes.has(mesh):
			var count:=int(mesh.surface_get_array_index_len(0)/3)
			print("Worker ",w.actor.get_child(0).name," triangles ",count)
			expect(mesh.get_surface_count()==1 and count<7200,"Compact worker mesh")
			for v in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				expect(v.is_finite(),"Nonfinite worker vertex")
		meshes[mesh]=meshes.get(mesh,0)+1
	print("Shared meshes ",meshes.values())
	expect(meshes.size()==2,"Sling and jug carry mesh shared")
	var min_gap:=INF
	var min_prop:=INF
	var min_vat:=INF
	var near=[]
	var prop=[]
	var count:=0
	var previous:Array[Vector2]=[]
	var biggest_step:=0.
	for frame in range(-240,241):
		var now:=(frame+240)/60.
		if frame<0: room.shift(now)
		else: room.pursuit(now,frame/240.,0)
		var points:Array[Vector2]=[]
		for i in room.crew.size():
			var actor:Node3D=room.crew[i].actor
			var v:=Vector2(actor.position.x,actor.position.z)
			expect(F.legal(v,.35,false,false),"Walkable position "+str(v))
			for j in points.size():
				var gap:=points[j].distance_to(v)
				if gap<min_gap:
					min_gap=gap
					near=[i,j,v,points[j],frame]
			for ob in obstacles:
				var gap:=ob.distance_to(v)
				if gap<min_prop:
					min_prop=gap
					prop=[i,v,ob,frame]
			min_vat=minf(min_vat,v.distance_to(Vector2(931,89)))
			points.append(v)
			if not previous.is_empty(): biggest_step=maxf(biggest_step,previous[i].distance_to(v))
			count+=1
		previous=points
	print("Samples ",count,". Largest step ",biggest_step,". Closest workers ",min_gap," ",near)
	print("Closest jug ",min_prop," ",prop,". Closest to vat ",min_vat)
	expect(min_gap>.68 and min_prop>.66 and min_vat>2.1 and biggest_step<.2,"Crowd clearance and speed")
	for half in 2:
		var center:=Vector2.ZERO
		for i in 20:
			var v:=previous[20*half+i]
			expect(F.ROOMS[46].has_point(v),"Inside passage")
			center+=v/20.
		print("Group ",half," centered at ",center)
		expect(center.distance_to(Vector2(912.5+half*5.,93.))<.12,"Inside impact zone")
	for blasts in 3:
		room.pursuit(9.+blasts,1.,blasts)
		for i in 40: expect(room.crew[i].actor.visible==(i>=20*blasts),"Impact visibility")
	room.pursuit(13.,1.,0)
	room.pursuit(13.1,1.,1)
	room.pursuit(13.35,1.,1)
	var mat:ShaderMaterial=room.crew[24].actor.get_child(0).material_override
	expect(mat.get_shader_parameter("state").x>.15,"Second group flinches")
	var initial=room.crew[0].actor
	room.clear_crew()
	await process_frame
	expect(room.crew.is_empty() and not is_instance_valid(initial),"Crew removed")
	room.pursuit(0.,1.,2)
	expect(room.crew.is_empty(),"Post-combat restore skips crew")
	room.pursuit(1.,1.,1)
	expect(room.crew.size()==40 and not room.crew[0].actor.visible,"Mid-fight restore")
	room.clear_crew()
	await process_frame
	if DisplayServer.get_name()=="headless":
		print("Crowd checks ", "FAILED" if failed else "passed")
		quit(1 if failed else 0)
		return
	cam=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	room.shift(1.3)
	await _shot("working",Vector3(930,.6,92),18.4)
	await _shot("lookout",Vector3(923.5,.6,93),13.4)
	var porter:Node3D=room.crew[0].actor
	for i in range(1,room.crew.size()): room.crew[i].actor.hide()
	porter.pose(1.3,0.,1.,0.,0.,0.)
	await _shot("lift",porter.position+Vector3.UP*.59,1.74,porter.basis*Vector3(-.4,.21,1.)*4.)
	room.pursuit(3.,.5,0)
	await _shot("running",Vector3(923,.5,93),12.)
	room.pursuit(5.,1.,0)
	await _shot("trap",Vector3(915,.5,93),11.)
	room.pursuit(5.1,1.,1)
	room.pursuit(5.35,1.,1)
	await _shot("reaction",Vector3(917,.5,93),8.4)
	print("Crowd render checks ", "FAILED" if failed else "passed")
	quit(1 if failed else 0)

func _shot(label:String,p:Vector3,span:float,offset:=GAME) -> void:
	cam.size=span
	cam.position=p+offset
	cam.look_at(p)
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var path:="res://build/crowd-"+label+".png"
	expect(root.get_texture().get_image().save_png(path)==OK,"Capture "+path)
