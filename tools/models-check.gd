extends SceneTree
const Actor = preload("res://scripts/actors.gd")
var errors := 0

func _initialize():
	call_deferred("check")

func require(valid: bool, msg: String):
	if not valid:
		errors += 1
		if errors<8:
			push_error(msg)

func check():
	for id in OS.get_cmdline_user_args():
		var actor := Actor.new()
		root.add_child(actor)
		var t := Time.get_ticks_msec()
		actor.setup(id)
		var elapsed := Time.get_ticks_msec()-t
		var clone := Actor.new()
		root.add_child(clone)
		clone.setup(id)
		var triangles := 0
		var soles := {}
		var points := {}
		for key in actor.rig.keys():
			var joint: Node3D = actor.rig[key]
			if joint is MeshInstance3D:
				var data: PackedVector3Array = joint.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var indexed: int = joint.mesh.surface_get_array_index_len(0)
				triangles += (indexed if indexed > 0 else data.size())/3
				require(joint.mesh==clone.rig[key].mesh,"shared mesh")
				if key.begins_with("foot") or key.begins_with("paw"):
					soles[joint] = data
				if key in ["head","body","elbowL","elbowR","legL","legR","shinL","shinR","footL","footR","armL","armR","hemL","hemR","capeL","capeR"]:
					points[joint] = data
		print(id," bake ",elapsed,"ms ",triangles," triangles ",actor.rig.size()," joints")
		if id=="carl_early":
			require(not actor.rig.has("weapon") and not actor.rig.padL.visible and not actor.rig.padR.visible, "No early weapon or pads")
		if id=="hero":
			require(actor.rig.has("weapon") and actor.rig.has("padL"), "Bonus equipment")
		var clock := 0.
		if not soles.is_empty():
			actor.phase = 1.44
			var min_stance := INF
			var max_stance := -INF
			var worst := []
			for speed in [0., .3, .7, 1.]:
				for i in 90:
					clock += 1./60.
					var swing := 0. if i<50 else (i-50.)/40.
					actor.pose(clock,speed,swing,0.,0.,0.)
					var floor_y := INF
					for foot in soles:
						var tr: Transform3D = foot.global_transform
						for v in soles[foot]:
							floor_y = minf(floor_y,(tr*v).y)
					min_stance = minf(floor_y,min_stance)
					if floor_y>max_stance:
						max_stance = floor_y
						worst = [speed,i,actor.stride]
					require(is_finite(floor_y),"invalid pose "+id)
			print("Support height range ",min_stance," to ",max_stance," worst ",worst)
			require(max_stance<.01 and min_stance>-.01,"contact "+id)
		if id=="hero" or id=="carl_early":
			var worst := 0.
			var detail := []
			for i in 98:
				clock += 1./90.
				actor.pose(clock,1. if i<49 else 0.,0.,0.,float(i%49)/48.,0.)
				var low := INF
				var key: String
				for part in points:
					var tr: Transform3D = part.global_transform
					for v in points[part]:
						var y: float = (tr*v).y
						if y<low:
							low = y
							key = part.name
				if low<worst:
					worst = low
					detail = [key,i]
			print("Roll minimum ",worst," ",detail)
			require(worst>-.01,"roll contact "+id)
			actor.pose(clock,0,0,0,0,0)
			actor.ride()
			for s in [-1.,1.]:
				var suffix := "L" if s<0 else "R"
				var hand: Vector3 = actor.rig["elbow"+suffix].global_transform * (Vector3.DOWN*.369)
				var foot: Vector3 = actor.rig["foot"+suffix].global_transform * Vector3(0,-.062,.083)
				var target := Vector3(.541*s,1.46,.43)
				var peg := Vector3(.448*s,.395,.313)
				print("Ride grip distance ",hand.distance_to(target)," peg distance ",foot.distance_to(peg))
				require(hand.distance_to(target)<.04 and foot.distance_to(peg)<.04,"grip/peg")
			if id=="hero":
				require(not actor.rig.weapon.visible,"bat stow")
				actor.pose(clock,0,0,0,0,0)
				require(actor.rig.weapon.visible,"bat return")
		for i in 24:
			clock += .031
			var blend := float(i)/23.
			actor.pose(clock,1.-blend,blend,.5,0,blend)
			for joint in actor.rig.values():
				require(joint.global_transform.is_finite(),"bad transform "+id)
		actor.free()
		clone.free()
	print("CHECKS COMPLETE ",errors," failures")
	quit(1 if errors else 0)
