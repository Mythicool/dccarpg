extends SceneTree
## Combine the neutral Blender surfaces with the captured game hierarchy.
## The two dictionaries point at the same ArrayMesh when a joint is shared.
const DATA := "res://tools/temp/donut/"
const ASSET := "res://assets/donut.res"
const PREVIEW := DATA + "preview.res"

func _initialize() -> void:
	# A failed assertion during authoring must not strand a headless process.
	quit(1)
	var preview := OS.get_cmdline_user_args().has("--preview")
	if preview and OS.get_environment("DONUT_GAME_FUR") == "compare":
		if not _pack("control.bin", DATA + "control.res"): return
	if _pack("surfaces.bin", PREVIEW if preview else ASSET):
		quit(0)

func _pack(filename: String, path: String) -> bool:
	var source := FileAccess.open(DATA + filename, FileAccess.READ)
	assert(source and source.get_buffer(4).get_string_from_ascii() == "DNT1")
	var layers := [{}, {}]
	var totals := [0, 0]
	var shared := 0
	while source.get_position() < source.get_length():
		var joint := source.get_buffer(24).get_string_from_ascii()
		var mask := source.get_32()
		var count := source.get_32()
		var size := source.get_32()
		assert(mask in [1, 2, 3] and count > 0 and size > 0 and size % 3 == 0)
		assert(source.get_position() + 48*count + 4*size <= source.get_length())
		var vertices := source.get_buffer(12*count).to_vector3_array()
		var normals := source.get_buffer(12*count).to_vector3_array()
		var colors := source.get_buffer(16*count).to_color_array()
		var props := source.get_buffer(8*count).to_vector2_array()
		var indices := source.get_buffer(4*size).to_int32_array()
		for i in count:
			assert(vertices[i].is_finite() and vertices[i].length() < 2., joint)
			assert(normals[i].is_normalized(), joint + " normal " + str(normals[i]))
			assert(props[i].is_finite(), joint)
		for index in indices:
			assert(index >= 0 and index < count, joint)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = props
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.resource_name = joint
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		assert(mesh.get_surface_count() == 1)
		for i in 2:
			if mask & (1 << i):
				assert(not layers[i].has(joint))
				layers[i][joint] = mesh
				totals[i] += size/3
		if mask == 3: shared += 1
	source.close()

	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "joints.json"))
	var hierarchy := []
	for key: String in manifest:
		var joint: Dictionary = manifest[key]
		var xyz: Array = joint.pivot
		hierarchy.append([key, joint.parent, Vector3(xyz[0],xyz[1],xyz[2])])
		for layer in layers:
			assert(layer.has(key) == (joint.points > 0), "Surface mismatch for " + key)
	assert(hierarchy.size() == 27 and shared > 0)
	for layer in layers:
		assert(layer.size() == hierarchy.size()-1)
	var model := Resource.new()
	model.set_meta(&"rig", hierarchy)
	model.set_meta(&"joints", layers[0])
	model.set_meta(&"royal", layers[1])
	var err := ResourceSaver.save(model, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Cannot save " + path + " " + error_string(err))
		return false
	var check := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	assert(check.get_meta(&"rig") == hierarchy)
	var story: Dictionary = check.get_meta(&"joints")
	var royal: Dictionary = check.get_meta(&"royal")
	var reused := 0
	for key in story:
		if story[key] == royal[key]: reused += 1
	assert(reused == shared and story.size() == layers[0].size() and royal.size() == layers[1].size())
	print("Saved ", hierarchy.size(), " pivots, ", shared, " shared meshes. Story ", totals[0],
		" triangles, royal ", totals[1], " triangles to ", path)
	return true
