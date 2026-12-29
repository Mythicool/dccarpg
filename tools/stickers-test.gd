extends SceneTree

const Sticker = preload("res://scripts/sticker.gd")
var swarm: Array[Sticker] = []
var cam: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var start := Time.get_ticks_usec()
	for i in 12:
		var unit := Sticker.new()
		root.add_child(unit)
		unit.position = Vector3((i % 4) * 1.2,0,-floorf(i / 4.) * 1.25)
		unit.rotation.y = .48 + i * .71
		var before := unit.transform
		unit.setup("sticker")
		unit._phase = i * 1.41
		unit.pose(.2,.8,0,0,0,0)
		swarm.append(unit)
		assert(unit.transform == before)
		assert(unit.get_child_count() == 1)
		assert(unit.get_child(0).mesh == swarm[0].get_child(0).mesh)
		if i > 0:
			assert(unit._material != swarm[0]._material)
	var mesh: ArrayMesh = swarm[0].get_child(0).mesh
	print("12 instances prepared in ",Time.get_ticks_usec()-start," us. Bounds ",mesh.get_aabb(),", ",mesh.surface_get_array_index_len(0)/3," triangles")
	var crests := 0
	var rising := false
	var previous := 0.
	for i in 181:
		var progress := float(i)/180.
		swarm[0].pose(i/60.,1.,progress,0.,0.,0.)
		var state: Vector4 = swarm[0]._material.get_shader_parameter("state")
		assert((state.x>0.) == (progress>=.01))
		if state.x < previous and rising: crests += 1
		rising = state.x > previous
		previous = state.x
		if i==180: assert(state.x > 1.)
	assert(crests == 6)
	swarm[0].pose(.3,1.,1.,0.,0.,1.)
	assert(swarm[0]._material.get_shader_parameter("state").x == 0.)
	start = Time.get_ticks_usec()
	for frame in 600:
		for i in 12:
			swarm[i].pose(frame/60.,.9,0. if i<6 else (frame%180)/180.,0.,0.,0.)
	print("Mean pose time per 12 actors ", (Time.get_ticks_usec()-start)/600., " us")
	if DisplayServer.get_name()=="headless":
		quit()
		return
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b1017")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	root.world_3d.environment = env
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("a4cce8")
	moon.light_energy = .76
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 42.0
	moon.shadow_bias = .16
	moon.shadow_normal_bias = 2.55
	root.add_child(moon)
	moon.look_at(Vector3(4.5,-8.0,4.3),Vector3.UP)
	var torch := OmniLight3D.new()
	torch.light_energy = 2.3
	torch.light_color = Color("ffaa66")
	torch.position = Vector3(2.,1.6,1.)
	torch.omni_range = 5.
	root.add_child(torch)
	var plane := PlaneMesh.new()
	plane.size = Vector2(45,45)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("534e4a")
	mat.roughness = .88
	plane.material = mat
	var floor_model := MeshInstance3D.new()
	floor_model.mesh = plane
	root.add_child(floor_model)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	# Reproduce the parent's radial contact shadow without loading its audio system.
	var shadow := PlaneMesh.new()
	shadow.size = Vector2(2.7,2.2)*.34*1.28
	var shade := ShaderMaterial.new()
	shade.shader = Shader.new()
	shade.shader.code = """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
void fragment() {
	ALBEDO = vec3(.008,.003,.002);
	ALPHA = .79 * pow(1. - smoothstep(0.,1.,length(UV-.5)*2.),1.4);
}
"""
	shadow.material = shade
	for i in 12:
		var contact := MeshInstance3D.new()
		contact.mesh = shadow
		contact.position.y = .052
		contact.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		swarm[i].add_child(contact)
		swarm[i].pose(.16,.95,[0.,.01,.44,1.][i%4],0.,0.,0.)
	var center := Vector3(1.8,.12,-1.25)
	var game := Vector3(8,16,13)
	await _shot("swarm",center,game,4.65)
	await _shot("game",center,game,13.4 * root.size.y / 900.)
	swarm[0].rotation.y = 0.
	swarm[0].pose(.12,0.,0.,0.,0.,0.)
	for i in range(1,12): swarm[i].hide()
	var target := Vector3.UP*.125
	await _shot("front",target,Vector3(0,.19,1.),.57)
	await _shot("side",target,Vector3(1,.27,0),.61)
	await _shot("close",target,game,.81)
	swarm[0].pose(.33,1.,0.,0.,0.,0.)
	await _shot("stride",target,game,.81)
	swarm[0].pose(.23,0.,.99,0.,0.,0.)
	await _shot("hot",target,game,.81)
	swarm[0].rotation.x = PI*.5
	swarm[0].position.y = .89
	await _shot("latch",swarm[0].position+Vector3.BACK*.14,Vector3(1,.36,.44),1.03)
	quit()

func _shot(label: String, target: Vector3, offset: Vector3, span: float) -> void:
	cam.position = target + offset.normalized() * 9.
	cam.look_at(target)
	cam.size = span
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	var status := shot.save_png("res://build/stickers-"+label+".png")
	print(label, " ", shot.get_size(), " ", error_string(status))
