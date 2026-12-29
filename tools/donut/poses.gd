extends SceneTree
## Copy the actual actor matrices without applying motion twice in Blender.
const Actor = preload("res://scripts/actors.gd")
const OUTPUT = "res://tools/temp/donut/poses.json"
var poses := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var cat := Actor.new()
	root.add_child(cat)
	cat.setup("donut_early")
	cat.phase = .42
	if ResourceLoader.exists("res://assets/donut.res"):
		var layers: Dictionary = load("res://assets/donut.res").get_meta(&"joints")
		for key in layers:
			if cat.rig[key].mesh != layers[key]:
				push_error("Missing joint " + key)
				quit(1)
				return
		print("Verified ",layers.size()," live surfaces.")
	for gear in [true,false]:
		cat.set_pass(gear)
		cat.pose(.31,0.,0.,0.,0.,0.)
		capture(cat,"stand" if gear else "bare")
		if not gear: break
		cat.pose(.55,0.,0.,0.,0.,0.)
		capture(cat,"blink")
		cat.pose(.60,0.,0.,0.,0.,0.)
		capture(cat,"half")
		cat.pose(1.64,0.,.46,0.,0.,0.)
		capture(cat,"cast")
		cat.pose(1.71,0.,.285,0.,0.,0.)
		capture(cat,"windup")
		cat.stride=1.12
		cat.pose(2.,.92,0.,0.,0.,0.)
		capture(cat,"run")
		for label in ["crouch","leap","land"]:
			cat.pose(2.5,0.,0.,0.,0.,0.)
			cat.donut_leap({"crouch":.106,"leap":.49,"land":.887}[label],1.2)
			capture(cat,label)
		cat.pose(2.72,0.,0.,0.,0.,0.)
		cat.bite(.54)
		capture(cat,"bite")
		cat.pose(2.91,0.,0.,0.,0.,0.)
		cat.injured()
		capture(cat,"injured")
		for talk in [false,true]:
			var t := .4 if talk else 1.2
			cat.pose(t,0.,0.,0.,0.,0.)
			cat.interview(t,talk)
			capture(cat,"talk" if talk else "sit")
	var f := FileAccess.open(OUTPUT,FileAccess.WRITE)
	f.store_string(JSON.stringify(poses))
	f.close()
	cat.free()
	print("Saved ",poses.size()," live poses.")
	quit()

func capture(cat: Actor,label: String) -> void:
	var snapshot := {}
	for key in cat.rig:
		var node: Node3D = cat.rig[key]
		var t := node.transform
		var b := t.basis
		var p := t.origin
		assert(t.is_finite())
		snapshot[key] = {"show":node.is_visible_in_tree(),"matrix":[
			[b.x.x,b.y.x,b.z.x,p.x],[b.x.y,b.y.y,b.z.y,p.y],
			[b.x.z,b.y.z,b.z.z,p.z],[0,0,0,1]]}
	print(label,"    head ",cat.head.global_position,"    eyes ",cat.rig.eyes.scale.y,"    jaw ",cat.rig.jaw.rotation.x)
	poses[label] = snapshot
