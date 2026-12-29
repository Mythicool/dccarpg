extends SceneTree
## Capture the stock joint hierarchy and per-face paint directly from the authoring code.
const Actor = preload("res://scripts/actors.gd")
const OUTPUT = "res://tools/temp/carl/"

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var actor := Actor.new()
	root.add_child(actor)
	actor.kind = "carl_early"
	actor._carl()
	actor._flush()
	Actor.models[actor.kind] = actor._parts
	actor.setup(actor.kind)
	actor.phase = .13
	actor.set_sleeve(false)
	actor.set_pass(true)
	actor.set_pads(true)
	actor.set_gauntlet(true, true)
	actor.pose(1.5, 0., 0., 0., 0., 0.)
	var joints := {}
	var data := FileAccess.open(OUTPUT+"source.bin", FileAccess.WRITE)
	for part in actor._parts:
		var item: Node3D = actor.rig[part[0]]
		var p: Vector3 = part[2]
		var joint := {"parent":part[1], "pivot":[p.x,p.y,p.z], "enabled":item.visible, "points":0}
		if part.size()==4:
			var arrays: Array = part[3].surface_get_arrays(0)
			var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var rgb: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			joint.points = xyz.size()
			data.store_buffer(xyz.to_byte_array())
			data.store_buffer(rgb.to_byte_array())
			data.store_buffer(uv.to_byte_array())
		joints[part[0]] = joint
	data.close()
	var manifest := FileAccess.open(OUTPUT+"joints.json",FileAccess.WRITE)
	manifest.store_string(JSON.stringify(joints,"\t",false))
	manifest.close()
	print("Captured ", joints.size(), " campaign parts.")
	actor.free()
	quit()
