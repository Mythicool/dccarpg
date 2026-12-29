extends SceneTree
## Native actor inspection, two 120-frame turns at 24 fps. The SpinCheck tag
## samples three angles per outfit, offset to cover six distinct directions.
const Actor = preload("res://scripts/actors.gd")
const RESOURCE := "res://assets/donut.res"
const SIZE := Vector2i(1280, 960)
const FPS := 24
const TURN := 5 * FPS
const CHECK := [0, 40, 80, 140, 180, 220]
const PITCH := 0.195
const PAWS := ["pawarmL", "pawarmR", "pawlegL", "pawlegR"]

var view := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var lights := Node3D.new()
var cats: Array[Actor] = []
var centre := Vector3(0., 0., -.086)
var span := 1.44
var floor_y := INF
var contacts: Array[Vector4] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("--fresh") or not args.has("--preview") or DisplayServer.get_name() == "headless":
		push_error("Run the F-local Donut preview with -Test donut/orbit")
		quit(1)
		return
	var tag := args[args.size() - 1]
	var dir := ProjectSettings.globalize_path("res://build/donut/%s-frames" % tag)
	if not tag.is_valid_filename() or not dir.to_upper().begins_with("F:/"):
		push_error("Invalid frame destination")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(dir) != OK:
		push_error("Cannot create " + dir)
		quit(1)
		return
	var model := load(RESOURCE)
	if model == null or not model.has_meta(&"royal") or not model.has_meta(&"joints"):
		push_error("Both Donut wardrobes are required")
		quit(1)
		return
	seed(905)
	_studio()
	for kind in ["donut", "donut_early"]:
		var cat := Actor.new()
		stage.add_child(cat)
		cat.setup(kind)
		cat.phase = .42
		cat.set_pass(false)
		cat.pose(.31, 0., 0., 0., 0., 0.)
		var layers: Dictionary = model.get_meta(&"royal" if kind == "donut" else &"joints")
		for key in layers:
			var joint: MeshInstance3D = cat.rig[key]
			if joint.mesh != layers[key] or joint.material_override != cat.material or cat.material.shader != Actor.shader:
				push_error("Unbound game mesh or shader on %s/%s" % [kind, key])
				quit(1)
				return
		cats.append(cat)
	_fit()
	_floor()
	var ticks := CHECK if tag.begins_with("SpinCheck") else range(TURN * 2)
	_pose(0)
	for i in 3:
		await process_frame
	var started := Time.get_ticks_msec()
	for frame in ticks.size():
		await process_frame
		_pose(ticks[frame])
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		var path := dir.path_join("%04d.png" % frame)
		if image == null or image.get_size() != SIZE or image.save_png(path) != OK:
			push_error("Cannot save the full frame " + path)
			quit(1)
			return
		if ticks.size() == CHECK.size() or frame % FPS == 0:
			print("Turntable ", frame, " of ", ticks.size(), "    ", path)
	print("DONUT ORBIT    ", ticks.size(), " native frames at ", FPS, " fps    ", SIZE,
			"    ", (Time.get_ticks_msec() - started) / 1000., " s to capture")
	quit()


func _studio() -> void:
	# Use an independent 4:3 render target. The game uses a 16:9 canvas,
	# which would otherwise letterbox or crop the captured viewport.
	view.size = SIZE
	view.world_3d = World3D.new()
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(view)
	view.add_child(stage)
	var monitor := TextureRect.new()
	monitor.texture = view.get_texture()
	monitor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	monitor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(monitor)
	monitor.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("181123")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ded4f3")
	env.ambient_light_energy = .255
	view.world_3d.environment = env
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.current = true
	camera.far = 14.
	stage.add_child(lights)
	_light(Vector3(-1.25, 1.72, 2.38), "ffe6cd", .51, true)
	_light(Vector3(1.68, .67, 1.23), "d9dbff", .17)
	_light(Vector3(1.66, 1.23, -2.2), "c2c7ff", .55)
	_light(Vector3(-1.86, .5, -2.5), "ffb887", .22)


func _light(from: Vector3, hue: String, energy: float, shadows := false) -> void:
	var lamp := DirectionalLight3D.new()
	lights.add_child(lamp)
	lamp.position = from
	lamp.look_at(Vector3.ZERO)
	lamp.light_color = Color(hue)
	lamp.light_energy = energy
	if shadows:
		lamp.shadow_enabled = true
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		lamp.directional_shadow_max_distance = 6.6
		lamp.shadow_blur = 2.4
		lamp.shadow_opacity = .55


func _fit() -> void:
	# The extremum of a vertex over a full orbit depends only on height
	# and distance to the axis. Fit both wardrobes once, with no zoom drift.
	var top := -INF
	var bottom := INF
	var radius := 0.
	for cat in cats:
		for key in cat.rig:
			var joint := cat.rig[key] as MeshInstance3D
			if joint == null or not joint.is_visible_in_tree(): continue
			for i in joint.mesh.get_surface_count():
				var local: PackedVector3Array = joint.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
				var vertices := joint.global_transform * local
				for p in vertices:
					var r := Vector2(p.x - centre.x, p.z - centre.z).length()
					radius = maxf(radius, r)
					top = maxf(top, p.y * cos(PITCH) + r * sin(PITCH))
					bottom = minf(bottom, p.y * cos(PITCH) - r * sin(PITCH))
					floor_y = minf(floor_y, p.y)
				if cat == cats[0] and key in PAWS:
					_paw(vertices)
	centre.y = (top + bottom) * .5 / cos(PITCH)
	span = maxf(span, maxf((top - bottom) / .86, 2. * radius * SIZE.y / SIZE.x / .88))
	camera.size = span
	print("Orbit centre ", centre, "    span ", span, "    floor ", floor_y, "    paw contacts ", contacts.size())


func _paw(vertices: PackedVector3Array) -> void:
	var low := INF
	for p in vertices:
		low = minf(low, p.y)
	var patch := Rect2()
	var first := true
	for p in vertices:
		if p.y > low + .035: continue
		var q := Vector2(p.x, p.z)
		patch = Rect2(q, Vector2.ZERO) if first else patch.expand(q)
		first = false
	var c := patch.get_center()
	var r := patch.size * .57
	contacts.append(Vector4(c.x, c.y, maxf(.043, r.x), maxf(.046, r.y)))


func _floor() -> void:
	# A diffuse plum sweep receives the actual key shadow. Four softer
	# contact patches follow the lower pad geometry, even in GL Compatibility.
	var plane := MeshInstance3D.new()
	var mat := ShaderMaterial.new()
	var shading := Shader.new()
	shading.code = """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform vec4 pads[4];
varying vec2 point;
void vertex() {
	point = VERTEX.xz;
}
void fragment() {
	vec2 q = point * vec2(2.55, 1.72);
	float ao = 1.0 - .46 * exp(-dot(q, q));
	for (int i=0; i<4; i++) {
		vec2 delta = (point - pads[i].xy) / pads[i].zw;
		float r2 = dot(delta, delta);
		ao *= (1.0 - .58 * exp(-.48*r2)) * (1.0 - .74 * exp(-1.85*r2));
	}
	float softbox = exp(-.47 * dot(point, point));
	vec3 plum = mix(vec3(.109, .082, .153), vec3(.298, .224, .317), softbox);
	ALBEDO = (OUTPUT_IS_SRGB ? plum : pow(plum, vec3(2.2))) * ao;
	ROUGHNESS = 1.0;
}
"""
	mat.shader = shading
	assert(contacts.size() == 4)
	mat.set_shader_parameter("pads", PackedVector4Array(contacts))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(28., 28.)
	plane.mesh = mesh
	plane.material_override = mat
	plane.position.y = floor_y + .001
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(plane)


func _pose(tick: int) -> void:
	cats[0].visible = tick < TURN
	cats[1].visible = not cats[0].visible
	# Leave out the duplicated 360-degree endpoint. The camera and lighting
	# move exactly three degrees across the costume cut and the loop seam.
	var a := deg_to_rad(33.) - TAU * (tick % TURN) / TURN
	lights.rotation.y = a
	camera.position = centre + 4.8 * Vector3(sin(a) * cos(PITCH), sin(PITCH), cos(a) * cos(PITCH))
	camera.look_at(centre)
