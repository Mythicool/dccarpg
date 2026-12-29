extends SceneTree
## Sample actual game transforms, including hidden alternate hands and sling parts.
const Actor = preload("res://scripts/actors.gd")
const OUT = "res://tools/temp/carl/poses.json"
var poses := {}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	actor.setup("carl_early")
	actor.phase = .13
	var surfaces: Dictionary = load("res://assets/carl.res").get_meta(&"joints")
	for key in surfaces:
		assert(actor.rig[key].mesh == surfaces[key], key)
	actor.set_pass(true)
	actor.set_pads(true)
	actor.set_gauntlet(true,true)
	actor.pose(.84,0.,0.,0.,0.,0.)
	capture(actor,"blink")
	actor.pose(.98,0.,0.,0.,0.,0.)
	capture(actor,"guard")
	actor.pose(1.15,.26,.47,0.,0.,0.)
	capture(actor,"strike")
	actor.set_sling(true)
	actor.pose(1.8,0.,.249,0.,0.,0.)
	capture(actor,"draw")
	actor.set_sling(false)
	actor.set_gauntlet(true,false)
	actor.pose(2.17,0.,0.,0.,0.,0.)
	actor.interview(.37,true)
	capture(actor,"talk")
	var file := FileAccess.open(OUT,FileAccess.WRITE)
	file.store_string(JSON.stringify(poses))
	file.close()
	actor.free()
	print("Verified ",surfaces.size()," live surface references and ",poses.size()," campaign poses.")
	quit()

func capture(actor: Actor,label: String) -> void:
	var snapshot := {}
	for key in actor.rig:
		var node: Node3D = actor.rig[key]
		var t := node.transform
		var b := t.basis
		var p := t.origin
		assert(t.is_finite())
		snapshot[key] = {"show":node.is_visible_in_tree(),"matrix":[
			[b.x.x,b.y.x,b.z.x,p.x],[b.x.y,b.y.y,b.z.y,p.y],
			[b.x.z,b.y.z,b.z.z,p.z],[0,0,0,1]]}
	print(label,"  head ",actor.head.global_position)
	poses[label] = snapshot
