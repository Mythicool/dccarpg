extends SceneTree

const KIT=preload("res://scripts/pedal.gd")
const FLOOR=preload("res://scripts/level_two.gd")
const ACTOR=preload("res://scripts/actors.gd")
const LIMITS={"bike":Vector3(2.86,2.15,1.95),"brace":Vector3(2.78,1.4,.98),
	"table":Vector3(2.68,1.7,1.36),"banner":Vector3(2.72,2.86,.56)}
var failures:=0

func _initialize(): call_deferred("run")

func check(value:bool,message:String):
	if not value:
		failures+=1
		push_error(message)

func inspect_model(key:String,item:Node3D,draw:=true):
	var bounds:=AABB()
	var triangles:=0
	var parts:=0
	var limit:Vector3=LIMITS[key]
	var within:=true
	for child in item.get_children():
		if not child is MeshInstance3D: continue
		parts+=1
		triangles+=child.mesh.surface_get_array_index_len(0)/3
		for v:Vector3 in child.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var p:Vector3=child.transform*v
			bounds=bounds.expand(p)
			within=within and p.is_finite() and p.y>-.001 and p.y<=limit.y and absf(p.x)<=limit.x*.5+.0001 and absf(p.z)<=limit.z*.5+.0001
	if draw: print(key,"    ",triangles," tris, ",parts," batches,  ",bounds)
	check(within,key+" geometry out of bounds "+str(bounds))
	check(triangles>=250 and triangles<14000,key+" triangle budget")

func inspect_rider(bike,hero):
	var foot_error:=0.
	var hand_error:=0.
	var clearance:=INF
	var knee_clearance:=INF
	var worst_t:=0.
	for yaw in [0.,-.77,2.431]:
		bike.rotation.y=yaw
		for n in 72:
			var t:=n/90.
			hero.pose(t,0.,0.,0.,0.,0.)
			bike.mount(hero,t)
			for i in 2:
				var suffix:="L" if i==0 else "R"
				var foot:Node3D=hero.rig["foot"+suffix]
				var hand:Node3D=hero.rig["elbow"+suffix]
				var contact:Vector3=bike._pedals[1-i].to_global(Vector3.UP*.0235)
				var grip:Vector3=bike.to_global(KIT.GRIP+Vector3.BACK*(1.-2.*i)*KIT.GRIP_SPAN)
				foot_error=maxf(foot_error,foot.to_global(KIT.BALL).distance_to(contact))
				hand_error=maxf(hand_error,hand.to_global(Vector3.DOWN*.369).distance_to(grip))
				var knee:Node3D=hero.rig["shin"+suffix]
				var cap:=knee.to_global(Vector3(0,0,.111))
				var near:=Geometry3D.get_closest_point_to_segment(cap,hand.global_position,grip)
				knee_clearance=minf(knee_clearance,cap.distance_to(near))
				for spike in 5:
					var a:=TAU*spike/5.
					var tip:=knee.to_global(Vector3(sin(a)*.068*1.43,cos(a)*.076*1.42,.26))
					var distance:=tip.distance_to(Geometry3D.get_closest_point_to_segment(tip,hand.global_position,grip))
					if distance<clearance:
						clearance=distance
						worst_t=t
	bike.rotation.y=0.
	print(hero.kind," max ankle contact ",foot_error,"  grip error ",hand_error)
	print("Min spike to wrist line ",clearance," at t=",worst_t,"  cap to forearm ",knee_clearance)
	check(foot_error<.0004 and hand_error<.0004,"Incorrect rider contact")
	check(clearance>.126 and knee_clearance>.235,"Knee intersects arm")
	bike.mount(hero,2.4)
	bike.pedal(0.)
	hero.pose(1.,0.,0.,0.,0.,0.)
	if hero.kind=="carl_early":
		check(not hero.rig.wrapL.visible and not hero.rig.wrapR.visible,"Did not release grips")
		check(hero.rig.loose_hand.visible and hero.rig.support_hand.visible,"Stowed hands after dismount")
	check(not bike._drink.visible and bike._liquid.get_shader_parameter("pink")==0.,"Blend not reset")
	check(hero.root.position.y<.91,"Rider dismount")
	hero.hide()

func run():
	var room:=FLOOR.new()
	root.add_child(room)
	room.rng.seed=33
	room.material.shader=room.STONE
	room._lighting()
	var center:=Vector3(930,0,94)
	room.tiles(Rect2(917,85,26,18))
	room._batch("Tiles")
	room.blocks(917,85,26,0.,true)
	room._point(center+Vector3(2.2,3.1,.37),Color("ffefca"),3.1,8.)
	room._point(center+Vector3(-1.4,3.,.6),Color("a4ffeb"),2.6,7.)
	var models:={}
	for spec in [["banner",1.78,-1.95],["bike",-1.84,-1.42],["table",2.02,1.32],["brace",-1.85,1.39]]:
		var item:=KIT.new()
		room.add_child(item)
		item.position=center+Vector3(spec[1],.019,spec[2])
		item.setup(spec[0])
		models[spec[0]]=item
		var count:=item.get_child_count()
		item.setup(spec[0])
		check(count==item.get_child_count(),"Duplicate geometry")
		inspect_model(spec[0],item)
	var bike:Node3D=models.bike
	var initial:Transform3D=bike._crank.transform
	var last:=0.
	for n in 24:
		bike.pedal(.1*(n+1))
		var pink:float=bike._liquid.get_shader_parameter("pink")
		check(pink>=last,"Lost blend progress")
		last=pink
		check(bike._drink.visible and not bike._crank.transform.is_equal_approx(initial),"Inactive drive")
		var mean:Vector3=(bike._pedals[0].position+bike._pedals[1].position)*.5
		check(mean.is_equal_approx(KIT.CRANK),"Pedals not opposing each other")
		check(bike._pedals[0].basis.is_equal_approx(Basis.IDENTITY),"Unlevel tread")
		inspect_model("bike",bike,false)
	check(last==1.,"Final mix did not turn pink")
	bike.pedal(0.)
	check(not bike._drink.visible and bike._crank.transform.is_equal_approx(initial),"Idle reset")
	for active in [true,false,true,false]:
		models.table.set_cover(active)
		check(models.table._tools.visible!=active,"Glassware visibility")
	var hero:=ACTOR.new()
	room.add_child(hero)
	hero.setup("carl_early")
	hero.set_pads(true)
	hero.set_pass(true)
	hero.set_gauntlet(true,false)
	inspect_rider(bike,hero)
	bike.pedal(0.)
	if failures or DisplayServer.get_name()=="headless":
		quit(1 if failures else 0)
		return
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.current=true
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	for shot in [["all","",8.55,.74],["bike","bike",2.96,.987,Vector3(4,6,16)],
		["drive","bike",3.56,.835],["side","bike",3.31,1.118,Vector3(3,6,16)],
		["rider","bike",3.62,1.012],["top","bike",3.35,1.128,Vector3(12,5,12)],
		["finished","bike",3.31,1.118,Vector3(3,6,16)],["scale","bike",10.8,1.023],
		["banner","banner",3.62,1.414,Vector3(3,7,16)],
		["brace","brace",2.18,.634],["tools","table",2.815,.798],
		["cover","table",2.53,.69,Vector3(7,8,14)],["reverse","table",2.48,.69,Vector3(-8,10,-15)]]:
		if shot[0]=="drive": bike.pedal(.734)
		var poses:={"side":.245,"rider":1.59,"top":.011,"finished":2.4,"scale":2.4}
		hero.visible=poses.has(shot[0])
		if hero.visible: bike.mount(hero,poses[shot[0]])
		var target:Vector3=center if shot[1]=="" else models[shot[1]].position
		for key in models: models[key].visible=shot[1]=="" or key==shot[1]
		if shot[0]=="cover":
			models.table.set_cover(true)
			models.table.rotation.x=PI*.5
			models.table.position.y+=.68
		if shot[0] in ["cover","reverse"]:
			target=center+Vector3(2.02,0,1.922)
		target.y+=shot[3]
		cam.size=shot[2]
		cam.position=target+(shot[4] if shot.size()>4 else Vector3(8,16,13))
		cam.look_at(target)
		for i in 4: await process_frame
		check(root.get_texture().get_image().save_png("res://build/pedal-%s.png"%shot[0])==OK,"Capture failed")
	quit(1 if failures else 0)
