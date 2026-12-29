extends SceneTree
const Animal = preload("res://scripts/sewer_rat.gd")
var units: Array[Animal] = []
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_check")

func _check() -> void:
	for i in 8:
		var unit := Animal.new()
		root.add_child(unit)
		var kind := "rat" if i%2 == 0 else "thug"
		unit.position = Vector3(i%2*1.56-.78,0,(i/2)*2.2)
		var before := unit.transform
		unit.setup(kind)
		unit.setup(kind)
		unit._phase = float(i)
		units.append(unit)
		assert(unit.get_child_count()==1)
		var mesh: ArrayMesh = unit.get_child(0).mesh
		var bounds := mesh.get_aabb()
		if i < 2:
			print(kind,": ",bounds,", ",mesh.surface_get_array_index_len(0)/3," triangles")
			assert(absf(bounds.position.y)<.01)
			assert(bounds.size.y > .48 and bounds.size.y < .75)
			assert(bounds.end.z > .6)
		else:
			assert(mesh == units[i%2].get_child(0).mesh)
			assert(unit._skin != units[i%2]._skin)
		unit.pose(.3,1.,.5,1.,0.,1.)
		assert(unit.transform == before)
		assert(unit._skin.get_shader_parameter("step_cycle") == Vector4.ZERO)
		assert(unit._skin.get_shader_parameter("action") == Vector4(0,0,0,1))
		assert(unit._skin.get_shader_parameter("eyelid") == 1.)
		unit.pose(.4,1.,.35,0.,0.,0.)
		assert(unit._skin.get_shader_parameter("action").y > .99)
		unit.pose(.56,0.,.51,0.,0.,0.)
		assert(unit._skin.get_shader_parameter("action").x > .99)
	var start := Time.get_ticks_usec()
	for i in 480:
		for unit in units:
			unit.pose(i/60.,.9,(i%60)/60.,0.,0.,0.)
	print("Mean microseconds per eight pose calls ",(Time.get_ticks_usec()-start)/480.)
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101318")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.world_3d.environment = env
	var key := DirectionalLight3D.new()
	key.light_color = Color("a4cce8")
	key.light_energy = .76
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 25.
	root.add_child(key)
	key.look_at(Vector3(4.5,-8.,4.3),Vector3.UP)
	var warm := OmniLight3D.new()
	warm.light_energy = 2.3
	warm.light_color = Color("ffaa66")
	warm.position = Vector3(1.,1.7,1.2)
	warm.omni_range = 5.
	root.add_child(warm)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.,40.)
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("534e4a")
	plane.material = stone
	ground.mesh = plane
	root.add_child(ground)
	# The encounter spawner supplies contact shadows at runtime.
	var contact := PlaneMesh.new()
	contact.size = Vector2(1.26,1.55)
	var ink := ShaderMaterial.new()
	ink.shader = Shader.new()
	ink.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void fragment() {
	ALBEDO = vec3(.008,.003,.002);
	ALPHA = .78 * pow(1.-smoothstep(0.,1.,length(UV-.5)*2.),1.4);
}
"""
	contact.material = ink
	for i in units.size():
		var disc := MeshInstance3D.new()
		disc.mesh = contact
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		disc.position.y = .006
		if i%2: disc.scale.z = .68
		units[i].add_child(disc)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	var game := Vector3(8,16,13)
	for i in 8:
		units[i].pose(.2,1.,.1,0.,0.,0.)
		units[i].rotation.y = i*.9
	await _shot("play",Vector3(0,.3,3.3),game,13.4*root.size.y/900.)
	for i in 8:
		units[i].visible = i<2
		units[i].rotation.y = 0.
		units[i].pose(.1,0.,0.,0.,0.,0.)
	var center := Vector3(0,.29,0)
	await _shot("front",center,Vector3(0,.14,1),1.66)
	await _shot("angle",center,Vector3(.55,.49,1),1.94)
	await _shot("game",center,game,2.43)
	for i in 2:
		units[i].rotation.y = PI*.5
	await _shot("side",center,Vector3(0,.27,1),2.38)
	for i in 2:
		units[i].rotation.y = 0.
		units[i].pose(.3,.92,.51,0.,0.,0.)
	await _shot("attack",center,Vector3(.43,.52,1),2.25)
	for i in 2:
		units[i].rotation.y = PI*.5
		units[i].position.x = i*1.92-.96
	await _shot("thrust",center,Vector3(0,.21,1),2.6)
	for i in 2:
		units[i].rotation.y = 0.
		units[i].pose(.3,0.,0.,0.,0.,1.)
	await _shot("dead",center,game,2.46)
	for i in 2: units[i].rotation.y = PI*.5
	await _shot("ground",center,Vector3(0,.09,1),2.52)
	quit()

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized()*9.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://tools/temp/rats/"+label+".png")
	print(label," ",error_string(status))
	assert(status == OK)
