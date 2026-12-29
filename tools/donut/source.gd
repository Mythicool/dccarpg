extends SceneTree
## Capture the original geometry before any surface substitutions.
const Actor = preload("res://scripts/actors.gd")
const OUTPUT = "res://tools/temp/donut/"

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var cat := Actor.new()
	root.add_child(cat)
	cat.kind = "donut_early"
	cat._donut()
	cat._flush()
	Actor.models[cat.kind] = cat._parts
	cat.setup(cat.kind)
	cat.phase = .42
	cat.set_pass(true)
	cat.pose(.23,0,0,0,0,0)
	var joints := {}
	var data := FileAccess.open(OUTPUT+"source.bin", FileAccess.WRITE)
	var total := 0
	for part in cat._parts:
		var node: Node3D = cat.rig[part[0]]
		var p: Vector3 = part[2]
		var joint := {"parent":part[1],"pivot":[p.x,p.y,p.z], "enabled":node.visible, "points":0}
		if part.size()==4:
			var arrays: Array = part[3].surface_get_arrays(0)
			var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var rgb: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			joint.points = xyz.size()
			data.store_buffer(xyz.to_byte_array())
			data.store_buffer(rgb.to_byte_array())
			data.store_buffer(uv.to_byte_array())
			total += xyz.size()/3
		joints[part[0]] = joint
	data.close()
	var manifest := FileAccess.open(OUTPUT+"joints.json",FileAccess.WRITE)
	manifest.store_string(JSON.stringify(joints,"\t",false))
	manifest.close()
	print("Captured ",joints.size()," joints, ",total," triangles. ",joints.keys())
	cat.free()
	quit()
