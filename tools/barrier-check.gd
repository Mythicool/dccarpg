extends SceneTree
const Barrier = preload("res://scripts/barrier.gd")
const Hall = preload("res://scripts/level_two.gd")
const FX = preload("res://scripts/fx.gd")
const CENTER := Vector3(1056.,0.,95.)
var errors := 0

func _initialize() -> void:
	call_deferred("_check")

func require(ok:bool,what:String) -> void:
	if ok: return
	errors += 1
	if errors<4: push_error(what)

func _check() -> void:
	var hallway := Hall.new()
	root.add_child(hallway)
	var shell := Barrier.new()
	var dome := shell.build(hallway)
	dome.position = CENTER
	require(shell.build(hallway)==dome,"Rebuilding duplicated shell.")
	var instance:MeshInstance3D = dome.get_child(0)
	var arrays := instance.mesh.surface_get_arrays(0)
	var indices:PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vertices:PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	require(indices.size()==3072,"Triangle budget mismatch")
	require(vertices.size()==960,"Unexpected vertices")
	for v in vertices:
		require(v.y>=0 and v.y<=3.901 and absf((v/Vector3(4.,3.9,4.)).length()-1.)<.0001,"Shell shape")
	var bounds := instance.get_aabb()
	require(bounds.position.is_equal_approx(Vector3(-4.,0.,-4.)) and bounds.size.is_equal_approx(Vector3(8.,3.9,8.)),"Bounds")
	for n in range(-1,1202):
		shell.animate(n/60.,n/600.)
		require(is_equal_approx(shell.material.get_shader_parameter("elapsed"),clampf(n/60.,0.,20.)),"Age")
		require(is_equal_approx(shell.material.get_shader_parameter("pulse"),clampf(n/600.,0.,1.)),"Impact")
		require(dome.position==CENTER and dome.scale==Vector3.ONE,"Animation changed caller transform")
	print("BARRIER failures=%d vertices=%d triangles=%d samples=1203"%[errors,vertices.size(),indices.size()/3])
	if DisplayServer.get_name()=="headless":
		quit(errors)
		return
	hallway.material.shader = Hall.STONE
	hallway._lighting()
	hallway.tiles(Rect2(1044,90,24,10))
	hallway._batch("Tile")
	hallway.blocks(1044,90,24,0,true)
	hallway.blocks(1068,100,24,PI,false)
	var fx := FX.new()
	root.add_child(fx)
	for side in [-1,1]:
		fx.point(CENTER+Vector3(side*4.,3.5,-1),Color("ffefcc"),3.,8.)
	fx.ring(Vector2(1056.,95.),1.1,Color("f0ad43"),.25,true)
	fx.ring(Vector2(1059.,94.),.67,Color("fc1732"),.29)
	for i in 4:
		fx.box(hallway,CENTER+Vector3(0,.25+i*.5,-1.5),Vector3(.9,.5,.9),fx.mat(Color("654127") if i%2==0 else Color("d9b06d")))
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	root.add_child(cam)
	cam.current = true
	var frames := {}
	for shot in [["forming",.16,0.,13.4],["held",5.,0.,13.4],["impact",8.,1.,13.4],["ripple",8.12,.66,9.],["ending",19.43,0.,13.4],["off",20.,0.,13.4]]:
		shell.animate(shot[1],shot[2])
		cam.size = shot[3]
		var look := CENTER + Vector3(0,.43,0)
		cam.position = look+Vector3(8.,16.,13.)
		cam.look_at(look)
		for i in 3: await process_frame
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		require(frame.save_png("res://build/barrier-"+shot[0]+".png")==OK,"Capture "+shot[0])
		frames[shot[0]] = frame
	# Compare against the expired spell on the same light tiles. Sampling projected
	# points keeps this independent of window resolution and GPU color precision.
	var changed := 0
	var violet := 0
	var warnings := [0,0]
	var samples := 0
	var scale := Vector2(frames.off.get_size())/root.get_visible_rect().size
	for i in range(-40,41):
		for j in range(-40,41):
			if i*i+j*j>1600: continue
			var xy := Vector2i(cam.unproject_position(CENTER+Vector3(i*.1,.09,j*.1))*scale)
			var normal:Color = frames.off.get_pixelv(xy)
			var held:Color = frames.held.get_pixelv(xy)
			if held.b-normal.b>.05: changed+=1
			if i>20 and normal.r-normal.g>.32:
				warnings[0]+=1
				if held.r-held.g>.18: warnings[1]+=1
			samples+=1
	for y in range(1,31):
		for z in range(-20,21):
			var point := Vector3(-sqrt(1.-pow(y/39.,2)-pow(z/40.,2))*4.,y*.1,z*.1)
			var xy := Vector2i(cam.unproject_position(CENTER+point)*scale)
			var impact:Color = frames.impact.get_pixelv(xy)
			if impact.b-impact.g>.28 and impact.r-impact.g>.1: violet+=1
	require(changed>samples*.12,"Weak shield contrast")
	require(violet>samples*.008,"West impact invisible")
	require(warnings[0]>0 and warnings[1]>warnings[0]*.75,"Shield hides warning marker")
	print("BARRIER visual failures=%d changed=%d/%d violet=%d warning=%d/%d"%[errors,changed,samples,violet,warnings[1],warnings[0]])
	quit(errors)
