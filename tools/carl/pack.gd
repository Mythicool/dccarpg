extends SceneTree
## Convert the studio's scratch buffers to a single native, compressed Resource.
const INPUT = "res://tools/temp/carl/surfaces.bin"
const ASSET = "res://assets/carl.res"

func _initialize() -> void:
	var source := FileAccess.open(INPUT, FileAccess.READ)
	var layers := {}
	var tris := 0
	while source.get_position() < source.get_length():
		var joint := source.get_buffer(32).get_string_from_ascii()
		var count := source.get_32()
		var size := source.get_32()
		assert(count > 0 and size % 3 == 0)
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		var vertices := source.get_buffer(12*count).to_vector3_array()
		var normals := source.get_buffer(12*count).to_vector3_array()
		var colors := source.get_buffer(16*count).to_color_array()
		var params := source.get_buffer(8*count).to_vector2_array()
		var indices := source.get_buffer(4*size).to_int32_array()
		assert(indices.size() == size)
		for i in count:
			assert(vertices[i].is_finite() and vertices[i].length() < 2.)
			assert(normals[i].is_normalized(), joint + " normal " + str(normals[i]))
		for idx in indices:
			assert(idx >= 0 and idx < count)
		data[Mesh.ARRAY_VERTEX] = vertices
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_COLOR] = colors
		data[Mesh.ARRAY_TEX_UV] = params
		data[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.resource_name = joint
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		assert(mesh.get_surface_count() == 1 and not layers.has(joint))
		layers[joint] = mesh
		tris += size/3
	source.close()
	var model := Resource.new()
	model.set_meta(&"joints",layers)
	assert(layers.has("head") and layers.has("body"))
	var err := ResourceSaver.save(model,ASSET,ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("Cannot save " + ASSET + " " + error_string(err))
		quit(1)
		return
	var loaded: Dictionary = load(ASSET).get_meta(&"joints")
	assert(loaded.size() == layers.size())
	print("Saved ",layers.size()," refined parts, ",tris," triangles to ",ASSET)
	quit()
