extends Node3D

# Each room is one static mesh. Keeping corridor batches separate also keeps
# each light list short on the Compatibility renderer.
const STONE = preload("res://scripts/stone.gdshader")
const FIRE = preload("res://scripts/torch.gdshader")
const OLD_GOLD = Color("be8e48")
const BRASS = Color("e8b960")
const IRON = Color("34363b")
const STEEL = Color("75716b")
const WOOD = Color("754529")
const OAK = Color("9b6435")
const EMBER = Color("ff7825")
const JADE = Color("4fffd8")
const CLOTH = Color("973530")
const STONE_BLUE = Color("666c6b")
const TRIM = Color("888379")
const CHALK = Color("d9c99f")
const BLACK = Color("171a20")

var rng := RandomNumberGenerator.new()
var material := ShaderMaterial.new()
var points := PackedVector3Array()
var norms := PackedVector3Array()
var colors := PackedColorArray()
var channels := PackedVector2Array()
var indices := PackedInt32Array()
var space := Transform3D.IDENTITY
var fires : Array[OmniLight3D] = []
var ages := PackedFloat32Array()
var powers := PackedFloat32Array()
var clock := 0.0
var timer_label: Label3D
var shown_hour := -1

func setup() -> void:
	rng.seed = 40147
	material.shader = STONE
	_lighting()
	_junction()
	_safe_room()
	_workshop()
	_borough()
	_rot_district()
	_motes()

func _process(delta: float) -> void:
	clock += delta
	if timer_label and "remaining" in get_parent():
		var hours := floori(ceilf(float(get_parent().get("remaining"))) / 3600.0)
		if hours != shown_hour:
			shown_hour = hours
			timer_label.text = "COLLAPSE   %dD %02dH" % [floori(hours/24.0),hours%24]
	for i in fires.size():
		var t := clock * 6.0 + ages[i]
		fires[i].light_energy = powers[i] * (1.0 + .046*sin(t) + .034*sin(2.4*t) + .018*sin(4.1*t))

func _lighting() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0b1017")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a7bbd4")
	env.ambient_light_energy = .31
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("a4cce8")
	moon.light_energy = .76
	moon.shadow_enabled = true
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 42.0
	moon.shadow_bias = .16
	moon.shadow_normal_bias = 2.55
	add_child(moon)
	moon.look_at(Vector3(4.5,-8.0,4.3),Vector3.UP)

func _motes() -> void:
	var particle := QuadMesh.new()
	particle.size = Vector2(.018,.018)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	particle.material = mat
	for p in [Vector3(0,1,0), Vector3(-20,1,0), Vector3(-36,1,0),
			Vector3(-52,1,0), Vector3(-76,1,0), Vector3(16,1,0), Vector3(0,1,-21)]:
		var motes := CPUParticles3D.new()
		motes.position = p
		motes.lifetime = 9.0
		motes.amount = 160
		motes.preprocess = 6.0
		motes.mesh = particle
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		motes.emission_box_extents = Vector3(7,1.4,7)
		motes.direction = Vector3(.4,1,.2)
		motes.spread = 40.0
		motes.initial_velocity_min = .07
		motes.initial_velocity_max = .35
		motes.gravity = Vector3(0,-.012,0)
		motes.scale_amount_min = .24
		motes.scale_amount_max = 1.4
		var ramp := Gradient.new()
		ramp.offsets = PackedFloat32Array([0,.25,.75,1.0])
		ramp.colors = PackedColorArray([Color("ffb26200"),Color("ffd174d2"),Color("e7e1bc66"),Color("ffb26200")])
		motes.color_ramp = ramp
		add_child(motes)

func _batch(label: String) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = norms
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_TEX_UV] = channels
	data[Mesh.ARRAY_INDEX] = indices
	var geom := ArrayMesh.new()
	geom.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var instance := MeshInstance3D.new()
	instance.name = label
	instance.mesh = geom
	instance.material_override = material
	add_child(instance)
	points = PackedVector3Array()
	norms = PackedVector3Array()
	colors = PackedColorArray()
	channels = PackedVector2Array()
	indices = PackedInt32Array()
	space = Transform3D.IDENTITY

func _quad(a:Vector3, b:Vector3, c:Vector3, d:Vector3, tint:Color, metal:=0.0, glow:=0.0) -> void:
	# Discs and cone tips collapse the first half of their quad.
	var cross := (b-a).cross(c-a)
	if cross.length_squared() < 1.0e-12:
		cross = (c-a).cross(d-a)
	var n := (space.basis * cross).normalized()
	var idx := points.size()
	var uv := Vector2(metal,glow)
	for p:Vector3 in [a,b,c,d]:
		points.append(space*p)
		norms.append(n)
		colors.append(tint)
		channels.append(uv)
	indices.append(idx)
	indices.append(idx+2)
	indices.append(idx+1)
	if c != d:
		indices.append(idx)
		indices.append(idx+3)
		indices.append(idx+2)

func _box(p:Vector3, size:Vector3, col:Color, metal:=0.0, glow:=0.0) -> void:
	var lo := p-size*.5
	var hi := p+size*.5
	var a := Vector3(lo.x,hi.y,lo.z)
	var b := Vector3(lo.x,hi.y,hi.z)
	var c := hi
	var d := Vector3(hi.x,hi.y,lo.z)
	var y := Vector3(0,size.y,0)
	_quad(a,b,c,d,col,metal,glow)
	_quad(b,b-y,c-y,c,col,metal,glow)
	_quad(c,c-y,d-y,d,col,metal,glow)
	_quad(a,a-y,b-y,b,col,metal,glow)
	_quad(d,d-y,a-y,a,col,metal,glow)
	if lo.y > .05:
		_quad(a-y,d-y,c-y,b-y,col,metal,glow)

func _spoke(angle:float, radius:float, h:=0.0) -> Vector3:
	return Vector3(cos(angle)*radius,h,sin(angle)*radius)

func _drum(p:Vector3, radius:float, top:float, height:float, edges:int, col:Color, metal:=0.0, glow:=0.0) -> void:
	var crown := p + Vector3(0,height,0)
	for i in edges:
		var a := TAU * i / edges
		var b := TAU * (i+1) / edges
		var v := crown+_spoke(a,top)
		var u := crown+_spoke(b,top)
		_quad(v,u,p+_spoke(b,radius),p+_spoke(a,radius),col,metal,glow)
		if top > 0.0:
			_quad(crown,u,v,v,col,metal,glow)

func _bar(a:Vector3, b:Vector3, width:float, col:Color, metal:=.0) -> void:
	var prev := space
	var up := (b-a).normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	if side.length_squared() < .01:
		side = Vector3.RIGHT
	space *= Transform3D(Basis(side,up,side.cross(up)),(a+b)*.5)
	_box(Vector3.ZERO,Vector3(width,a.distance_to(b),width),col,metal)
	space = prev

func _place(x:float,z:float, yaw:=0.0, y:=0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw),Vector3(x,y,z))

func _jitter(col:Color, amount:=.12) -> Color:
	var f := rng.randf_range(1.0-amount,1.0+amount)
	return Color(col.r*f,col.g*f,col.b*f)

func _point(at:Vector3,tint:Color,power:float,radius:float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = space*at
	light.light_color = tint
	light.light_energy = power*.51
	light.omni_range = radius
	light.omni_attenuation = 1.15
	light.light_specular = .58
	add_child(light)
	return light

func _torch(at:Vector3, size:=1.0, power:=4.5, radius:=5.4) -> void:
	var phase := rng.randf_range(0.0,100.0)
	if power > 0:
		fires.append(_point(at+Vector3(0,.32*size,.19), Color("ff9137"),power,radius))
		ages.append(phase)
		powers.append(power*.51)
	for i in 2:
		var torch := MeshInstance3D.new()
		torch.position = space * (at + Vector3(0,.25*size,0))
		torch.mesh = QuadMesh.new()
		torch.scale = (Vector3(.7,.92,1) if i==0 else Vector3(3.4,3.4,1))*size
		torch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := ShaderMaterial.new()
		mat.shader = FIRE
		mat.set_shader_parameter("flame",1.0 if i==0 else 0.0)
		mat.set_shader_parameter("phase",phase)
		mat.set_shader_parameter("hue", Color("ff6911") if i == 0 else Color("ff6d0d"))
		torch.material_override = mat
		add_child(torch)


func _paving(x:float,z:float,w:float,d:float,h:float,c:Color) -> void:
	var x0 := x+.011
	var x1 := x+w-.011
	var z0 := z+.011
	var z1 := z+d-.011
	var trims := []
	for i in 4:
		trims.append(rng.randf_range(.02,.055) + (rng.randf_range(.0,.13) if rng.randf()<.18 else 0.0))
	var center := Vector3(x+w*.5,h,z+d*.5)
	var pts := [
		Vector3(x0,h,z0+trims[0]),Vector3(x0,h,z1-trims[1]),
		Vector3(x0+trims[1],h,z1),Vector3(x1-trims[2],h,z1),
		Vector3(x1,h,z1-trims[2]),Vector3(x1,h,z0+trims[3]),
		Vector3(x1-trims[3],h,z0),Vector3(x0+trims[0],h,z0)
	]
	for i in 8:
		var a:Vector3 = pts[i]
		var b:Vector3 = pts[(i+1)%8]
		var edge_a := a + (a-center).normalized()*.024 + Vector3.DOWN*.039
		var edge_b := b + (b-center).normalized()*.024 + Vector3.DOWN*.039
		_quad(center,a,b,b,c)
		_quad(a,edge_a,edge_b,b,c.lightened(.075))
	if rng.randf() < .125:
		var origin := Vector3(x0+.025,h+.003,rng.randf_range(z0+.18,z1-.18))
		var end := Vector3(x1-.045,h+.003,rng.randf_range(z0+.16,z1-.16))
		var last := origin
		for i in 7:
			var target := origin.lerp(end,(i+1.0)/7.0) + Vector3(0,0,rng.randf_range(-.095,.095))
			var shift := Vector3(0,0,rng.randf_range(.009,.024))
			_quad(last,last+shift,target+shift,target,BLACK)
			last = target

func _floor(x:float,z:float,w:float,d:float,tint:Color=STONE_BLUE) -> void:
	_box(Vector3(x+w*.5,-.27,z+d*.5),Vector3(w,.48,d),BLACK)
	var rows := roundi(d/1.1)
	var r := d/rows
	for j in rows:
		var dist := .0
		while dist < w - .02:
			var len := rng.randf_range(1.11,1.79)
			if dist < .01 and (j%2)==1:
				len *= .57
			if dist+len > w-.54:
				len = w-dist
			var tone := _jitter(tint,.1).lerp(_jitter(Color("967964")),.23*rng.randf())
			_paving(x+dist,z+j*r,len,r,rng.randf_range(-.008,.008),tone)
			dist += len

func _ring(r:float,R:float,h:float,steps:int,gap:float,c:Color,metal:=.72,glow:=.0) -> void:
	for i in steps:
		var a := (i+gap)*TAU/steps
		var b := (i+1-gap)*TAU/steps
		_quad(_spoke(a,r,h),_spoke(b,r,h),_spoke(b,R,h),_spoke(a,R,h),_jitter(c,.08),metal,glow)

func _medallion(boss:=false) -> void:
	var accent := Color("ef8142") if boss else Color("61d7ca")
	var patina := Color("70503a") if boss else Color("45716b")
	var back := Color("462f2d") if boss else Color("32454a")
	var stone := Color("625350") if boss else Color("556269")
	_ring(.0,3.46,.018,80,.0,BLACK,0)
	_ring(3.42,3.465,.023,80,.0,OLD_GOLD)
	_ring(3.11,3.40,.023,40,.024,stone,.0)
	_ring(3.00,3.09,.026,80,.0,OLD_GOLD)
	_ring(2.94,2.97,.026,80,.0,BRASS)
	_ring(2.53,2.90,.023,64,.014,back,.0)
	_ring(2.42,2.51,.025,80,.0,patina)
	_ring(.0,2.39,.023,32,.012,stone,.0)
	_ring(1.68,1.71,.028,64,.0,OLD_GOLD)
	_ring(1.59,1.62,.028,64,.0,patina)
	for i in 64:
		var a := i*TAU/64
		var sz := .12 if (i%4)==0 else .06
		_quad(_spoke(a,2.72-sz,.029),_spoke(a+.023,2.72,.029),_spoke(a,2.72+sz,.029),_spoke(a-.023,2.72,.029),accent if (i%8)==0 else OLD_GOLD,.6,.27)
	for i in 16:
		var a := i*TAU/16
		var apex := 1.52 if i%2==1 else (2.25 if i%4==2 else 2.83)
		var point := _spoke(a,apex,.036)
		var base := _spoke(a,.87,.036)
		var left := _spoke(a-.157,1.13,.036)
		var right := _spoke(a+.157,1.13,.036)
		_quad(_spoke(a,.86,.034),_spoke(a+.195,1.15,.034),_spoke(a,apex+.095,.034),_spoke(a-.195,1.15,.034),BLACK)
		_quad(base,right,point,point,BRASS if i%2==0 else patina,.63,.09)
		_quad(base,point,left,left,Color("8f602f") if i%2==0 else back,.53)
	_ring(.0,1.00,.040,48,.0,BLACK)
	_ring(.90,.99,.043,48,.0,OLD_GOLD)
	_ring(.86,.88,.044,48,.0,BRASS)
	_ring(.0,.84,.043,48,.0,back)
	for i in 24:
		var a := TAU*i/24
		var b := TAU*(i+1)/24
		var a1 := Vector3(.74*cos(a),.046,.33*sin(a)*absf(sin(a)))
		var b1 := Vector3(.74*cos(b),.046,.33*sin(b)*absf(sin(b)))
		_quad(Vector3(0,.046,0),b1,a1,a1,BRASS,.58,.1)
	_ring(.0,.265,.050,24,.0,BLACK)
	_ring(.10,.20,.053,24,.0,accent,.6,.52)
	_ring(.0,.075,.054,12,.0,CHALK,.12,.95)


func _pillar(x:float, height:float, jade:=false) -> void:
	var old := space
	space *= _place(x,0)
	var levels := maxi(1,floori(height/.51))
	var h := height/levels
	for k in levels:
		var width := rng.randf_range(.70,.75)
		_box(Vector3(0,h*(k+.5),-.09),Vector3(width,h-.023,width),_jitter(Color("686563")))
		for side in [-1.0,1.0]:
			_box(Vector3(side*.29,h*(k+.5),.306),Vector3(.075,h-.024,.081),_jitter(TRIM))
	for band in [0.0,height-.22]:
		_box(Vector3(0,band+.11,-.076),Vector3(.88,.195,.93),TRIM)
		_box(Vector3(0,band+.05,-.076),Vector3(.95,.09,1.0),IRON,.5)
		_box(Vector3(0,band+.147,-.076),Vector3(.91,.044,.97),OLD_GOLD,.62)
	if height > 2.0:
		for y in [.64,height-.54]:
			_box(Vector3(0,y,-.09),Vector3(.78,.12,.86),IRON,.52)
			_box(Vector3(0,y,-.09),Vector3(.80,.028,.87),OLD_GOLD,.76)
		if jade:
			_box(Vector3(0,height*.5,.308),Vector3(.29,1.22,.07),IRON,.4)
			_box(Vector3(0,height*.5,.35),Vector3(.061,.85,.042),JADE,.2,.68)
			_point(Vector3(0,1.44,.69),JADE,.95,3.3)
	space = old

func _sconce(x:float,y:float,depth:=.56) -> void:
	var p := Vector3(x,y,depth)
	_bar(Vector3(x,y-.47,.02),p,.105,IRON,.7)
	_box(Vector3(x,y-.36,.104),Vector3(.28,.61,.22),IRON,.45)
	_drum(p-Vector3.UP*.2,.097,.24,.25,8,IRON,.6)
	_drum(p+Vector3.UP*.031,.252,.252,.054,8,BRASS,.69)
	_drum(p+Vector3.UP*.083,.22,.12,.084,8,EMBER,.1,.74)
	for i in 6:
		var a := i*TAU/6
		_bar(p+_spoke(a,.154,-.1),p+_spoke(a,.287,.26),.039,IRON,.7)
	_torch(p+Vector3.UP*.103)

func _flag(x:float,top:float,col:Color) -> void:
	var old := space
	space *= _place(x,.18,0.0,top)
	_box(Vector3.ZERO,Vector3(1.75,.068,.079),OLD_GOLD,.74)
	for s in [-1.0,1.0]:
		_box(Vector3(s*.81,0,0),Vector3(.14,.13,.13),BRASS,.55)
	var n := 18
	for i in n:
		var l := i*1.28/n-.64
		var r := (i+1)*1.28/n-.64
		var left := .034*cos(l*19)
		var right := .034*cos(r*19)
		var h0 := -2.32+absf(l)*.94
		var h1 := -2.32+absf(r)*.94
		if rng.randf() < .15:
			h1 += rng.randf()*.24
		var c := OLD_GOLD if i==1 or i==n-2 else col
		_quad(Vector3(l,-.04,left),Vector3(l,h0,left+.06),Vector3(r,h1,right+.06),Vector3(r,-.04,right),c)
		_quad(Vector3(l,h0+.115,left+.05+.021),Vector3(l,h0+.074,left+.06+.021),Vector3(r,h1+.074,right+.06+.021),Vector3(r,h1+.115,right+.05+.021),OLD_GOLD,.45)
	for s in [-1.0,1.0]:
		_bar(Vector3(0,-.42,.117),Vector3(s*.36,-.92,.117),.047,BRASS,.31)
		_bar(Vector3(s*.36,-.92,.117),Vector3(0,-1.46,.117),.047,BRASS,.31)
	_quad(Vector3(0,-.64,.129),Vector3(-.14,-.92,.129),Vector3(0,-1.26,.129),Vector3(.14,-.92,.129),BRASS,.45,.17)
	space = old

func _chain(x:float,y:float,w:float) -> void:
	var count := ceili(w/.146)
	for i in count:
		var a := float(i)/count
		var b := (i+1.0)/count
		var p := Vector3(x+w*a,y-2.72*a*(1.0-a),.173)
		var q := Vector3(x+w*b,y-2.72*b*(1.0-b),.173)
		_bar(p,q,.042,IRON,.74)
		if i%2 == 0:
			_bar(p+Vector3.UP*.068,q+Vector3.UP*.068,.032,STEEL,.82)
			_bar(p,p+Vector3.UP*.068,.032,STEEL,.82)
			_bar(q,q+Vector3.UP*.068,.032,STEEL,.82)

func _rubble(w:float) -> void:
	for i in ceili(w*2.25):
		var pos := Vector3(rng.randf_range(.05,w-.05),.0,.2+pow(rng.randf(),3)*1.1)
		var r := rng.randf_range(.027,.13)
		_drum(pos,r,r*.65,r*.81,rng.randi_range(4,6),_jitter(TRIM,.36))

# The two walls facing the camera are cut at their foundation courses.
func _wall(x:float,z:float,w:float,yaw:float,high:bool,style:="brick") -> void:
	space = _place(x,z,yaw)
	var h := 3.52 if high else .52
	var courses := 9 if high else 2
	var c := Color("775952")
	if style=="iron":
		c = Color("554d50")
	if style=="green":
		c = Color("733e35")
	if style=="rot":
		c = Color("52645b")
	_box(Vector3(w*.5,h*.5-1.09,-.57),Vector3(w,h+2.0,1.04),BLACK)
	for k in courses:
		var d := .0
		while d < w-.005:
			var len := rng.randf_range(.66,1.06)
			if d==0.0 and k%2==0:
				len = .4
			if d+len>w-.32:
				len = w-d
			var col := _jitter(c,.22)
			var dep := rng.randf_range(.0,.055)
			_box(Vector3(d+len*.5,(k+.5)*h/courses,-.26+dep),Vector3(len-.028,h/courses-.024,.54),col)
			d += len
	_box(Vector3(w*.5,.133,-.09),Vector3(w,.236,.49),_jitter(TRIM))
	_box(Vector3(w*.5,.226,-.09),Vector3(w,.039,.55),IRON,.52)
	_box(Vector3(w*.5,h-.04,-.51),Vector3(w,.18,1.32),Color("353538"))
	_box(Vector3(w*.5,h+.09,-.51),Vector3(w,.084,1.17),Color("11141a"))
	_box(Vector3(w*.5,h-.043,.154),Vector3(w,.048,.035),OLD_GOLD,.63)
	if high:
		_box(Vector3(w*.5,h-.39,-.091),Vector3(w,.155,.39),_jitter(TRIM))
		_box(Vector3(w*.5,h-.27,-.091),Vector3(w,.071,.44),IRON,.68)
		_rubble(w)
	var bays := maxi(1, roundi(w/4.0))
	var span := w / bays
	for i in bays+1:
		_pillar(.19 if i==0 else (w-.19 if i==bays else i*span), h+.19, high and i%2==0 and style=="green")
		if i == bays or not high:
			continue
		var center := (i+.5)*span
		if style == "iron" or style == "crest":
			_flag(center,h-.47,CLOTH)
		elif style != "green" and style != "rot":
			_chain(i*span+.44,h-.65,span-.88)
		if style == "green":
			_lichen(center,span)
		if style == "rot":
			var flank := -1. if i%2 == 0 else 1.
			_incrustation(center+flank*span*.274,flank)
	space = Transform3D.IDENTITY

func _lichen(x:float,w:float) -> void:
	for i in 32:
		var dx := rng.randf_range(-.38,.38)*w
		var y := .15+rng.randf_range(.06,1.52)*exp(-absf(dx))
		var s := rng.randf_range(.043,.15)
		var p := Vector3(x+dx,y,.078)
		_box(p, Vector3(s*1.6,s,.083),_jitter(Color("42866c"),.30),0,.21)
		if rng.randf() < .37:
			_box(p+Vector3(0,.02,.061),Vector3(s*.6,s*.38,.06),JADE,0,.69)
	for i in 16:
		var p := Vector3(x+rng.randf_range(-.4,.4)*w,0,rng.randf_range(.25,.81))
		var h := rng.randf_range(.09,.34)
		_drum(p,.029,.023,h,5,Color("4e947e"))
		_drum(p+Vector3.UP*h,h*.32,.014,h*.26,7,JADE,.0,.48)
	_point(Vector3(x,.86,.61), JADE,1.67,4.9)

func _braziers(x:float,z:float, size:=1.0) -> void:
	space = _place(x,z).scaled_local(Vector3.ONE*size)
	_drum(Vector3.ZERO,.49,.44,.17,8,TRIM)
	_drum(Vector3.UP*.17,.37,.23,.55,8,IRON,.41)
	_drum(Vector3.UP*.68,.209,.552,.42,10,Color("463736"),.53)
	_drum(Vector3.UP*1.06,.549,.562,.098,10,OLD_GOLD,.77)
	_drum(Vector3.UP*1.164,.526,.31,.105,10,EMBER,.31,.74)
	for i in 10:
		var a := i*TAU/10
		_bar(_spoke(a,.19,.56),_spoke(a,.64,1.35),.068,IRON,.63)
		_drum(_spoke(a,.64,1.35),.089,.0,.165,5,OLD_GOLD,.85)
	_torch(Vector3.UP*1.23,1.72*size,6.7,7.7)
	space = Transform3D.IDENTITY


func _grate(x:float,z:float,yaw:float,width:float) -> void:
	space = _place(x,z,yaw)
	_box(Vector3(0,.027,0),Vector3(width,.02,.62),BLACK)
	for k in [-1,1]:
		_box(Vector3(0,.049,.325*k),Vector3(width,.055,.078),STEEL,.68)
		_box(Vector3(0,.033,.234*k),Vector3(width,.02,.04),Color("739b8a"),.24,.3)
	var count := roundi(width/.153)
	for j in count:
		var off := ((j+.5)/count-.5)*width
		_box(Vector3(off,.041,0),Vector3(.062,.055,.62),IRON,.76)
		if j%4==0:
			_box(Vector3(off,.081,.317),Vector3(.066,.032,.066),OLD_GOLD,.81)
			_box(Vector3(off,.081,-.317),Vector3(.066,.032,.066),OLD_GOLD,.81)
	space = Transform3D.IDENTITY

func _entry() -> void:
	_box(Vector3(0,-.74,7.48),Vector3(5,2.37,.94),BLACK)
	space = _place(0,7.0,PI)
	# Halved double doors along the foreground cut plane.
	for k in [-1.0,1.0]:
		for j in 8:
			_box(Vector3(k*(j+.5)*.3,.35,-.075),Vector3(.277,.72,.32),_jitter(WOOD))
		for j in 2:
			_box(Vector3(k*1.19,.13+j*.47,.11),Vector3(2.34,.103,.14),IRON,.65)
		_box(Vector3(k*.096,.351,.112),Vector3(.126,.79,.134),OLD_GOLD,.55)
		_box(Vector3(k*1.2,.744,-.082),Vector3(2.33,.08,.37),IRON,.55)
	space = Transform3D.IDENTITY

func _junction() -> void:
	_floor(-7,-7,14,14)
	_medallion()
	_wall(-7,-7,2.5,.0,true,"crest")
	_wall(4.5,-7,2.5,.0,true,"crest")
	_wall(-7,-2.5,4.5,PI*.5,true,"green")
	_wall(-7,7,4.5,PI*.5,true)
	_wall(7,2.5,4.5,-PI*.5,false)
	_wall(7,-7,4.5,-PI*.5,false)
	_wall(-2.4,7,4.6,PI,false)
	_wall(7,7,4.6,PI,false)
	_entry()
	_braziers(-6.53,3.02)
	_braziers(-4.85,-6.46)
	_braziers(4.85,-6.46)
	_braziers(6.62,2.96,.75)
	space = _place(-7,7,PI*.5)
	_sconce(1.32,1.58)
	space = Transform3D.IDENTITY
	_grate(-7,0,PI*.5,4.77)
	_grate(7,0,PI*.5,4.77)
	_point(Vector3(.5,3.3,.45), Color("7ecacd"),1.11,7.75)
	_remains(-5.94,-3.94,1.17)
	_remains(4.48,6.23,2.88)
	_remains(-4.65,6.18,.13)
	_batch("The crossing")
	_floor(-4.5,-14,9,7,Color("545960"))
	_wall(-4.5,-7,7,PI*.5,true,"iron")
	_wall(4.5,-14,7,-PI*.5,false)
	_grate(0,-7,0.0,8.69)
	_grate(0,-12.86,0.0,8.69)
	_braziers(-4.11,-11.92,.84)
	_braziers(4.11,-11.92,.84)
	_remains(-3.724,-9.441,1.65)
	_batch("North artery")

# Chapter 19. A piece of a public waiting room transplanted into the stone.
# The service counter and sleeping bays hug the perimeter, leaving GUIDE clear.
const ENAMEL := -1.0
const VINYL := -2.0
const LINEN := -3.0
const TEAL := Color("286665")
const MILK := Color("dddcc3")
const MINT := Color("95ffe1")

func _rest_wall(x:float,z:float,w:float,yaw:float,high:bool) -> void:
	space = _place(x,z,yaw)
	var h := 3.56 if high else .48
	_box(Vector3(w*.5,h*.5-.95,-.52),Vector3(w,h+1.9,1.04),Color("aba990"),ENAMEL)
	_box(Vector3(w*.5,h+.04,-.48),Vector3(w,.13,1.22),BLACK)
	var trim := 1.3 if high else .42
	for i in int(w*2):
		_box(Vector3((i+.5)*.5,trim*.5,.014),Vector3(.491,trim,.055),_jitter(TEAL,.045),ENAMEL)
	_box(Vector3(w*.5,.08,.052),Vector3(w,.16,.094),IRON,.55)
	_box(Vector3(w*.5,trim,.047),Vector3(w,.073,.09),Color("d9a451"),ENAMEL)
	if high:
		_box(Vector3(w*.5,3.38,.05),Vector3(w,.23,.16),TEAL,ENAMEL)
		for x0 in [w*.24,w*.76]:
			_box(Vector3(x0,3.32,.181),Vector3(2.49,.18,.36),IRON,.43)
			_box(Vector3(x0,3.29,.27),Vector3(2.31,.081,.26),Color("fff4ce"),ENAMEL,1.35)
	space = Transform3D.IDENTITY

func _linoleum() -> void:
	_box(Vector3(-17.5,-.24,0),Vector3(9,.46,10),IRON)
	for z in 20:
		for x in 18:
			var edge := mini(mini(x,17-x),mini(z,19-z))
			var tile := Color("9b9b88") if (x+z)%2 else Color("b3ae98")
			if edge == 1: tile = Color("4a7770")
			if edge == 2 and x%3 == z%3: tile = Color("b39769")
			var p := Vector3(-21.75+x*.5,0,-4.75+z*.5)
			var a := Vector3(.247,0,.247)
			var b := Vector3(.247,0,-.247)
			_quad(p-a,p-b,p+a,p+b,_jitter(tile,.046),VINYL)
	for s in [-1,1]:
		_box(Vector3(-17.5+s*3.42,.004,0),Vector3(.04,.006,7.88),TEAL,ENAMEL)
		_box(Vector3(-17.5,.004,s*3.92),Vector3(6.85,.006,.04),TEAL,ENAMEL)

func _print_panel(caption:String,p:Vector3,height:float,tint:Color) -> Label3D:
	var text_panel := Label3D.new()
	text_panel.text = caption
	text_panel.font_size = 64
	text_panel.pixel_size = height/64.0
	text_panel.outline_size = 0
	text_panel.modulate = tint
	text_panel.transform = space * Transform3D(Basis.IDENTITY,p)
	text_panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(text_panel)
	return text_panel

func _monitor(i:int) -> void:
	var bright:Color = [Color("ffbd64"),Color("78d6ff"),MINT][i]
	space = _place(-17.5+(i-1)*2.68,-4.46,0,2.29)
	_box(Vector3(0,0,-.27),Vector3(.48,.48,.55),IRON,.55)
	space *= Transform3D(Basis(Vector3.RIGHT,-.45),Vector3.ZERO)
	_box(Vector3.ZERO,Vector3(2.59,1.5,.213),IRON,.62)
	_box(Vector3(0,0,.114),Vector3(2.55,1.45,.066),BLACK,ENAMEL)
	_box(Vector3(0,0,.154),Vector3(2.39,1.29,.019),Color("0b222b"),ENAMEL,.32)
	_box(Vector3(0,.588,.17),Vector3(2.37,.047,.01),bright,ENAMEL,.95)
	_box(Vector3(1.12,-.684,.15),Vector3(.064,.02,.017),MINT,ENAMEL,1.0)
	match i:
		0:
			timer_label = _print_panel("COLLAPSE   2D 18H",Vector3(0,.36,.183),.195,bright)
			_print_panel("NEXT EPISODE   ~6H",Vector3(0,.092,.183),.164,MILK)
			_print_panel("CRAWLERS   3,594,517",Vector3(0,-.324,.183),.197,bright)
		1:
			_print_panel("LEADERBOARD",Vector3(0,.23,.183),.278,bright)
			_print_panel("LOCKED UNTIL\nFLOOR 3 COLLAPSES",Vector3(0,-.255,.183),.157,MILK)
		2:
			_print_panel("SAFE ROOM",Vector3(0,.327,.183),.267,bright)
			_print_panel("EXPERIENCE COOKIES",Vector3(0,-.047,.183),.19,MILK)
			_print_panel("1 PER CRAWLER DAILY",Vector3(0,-.355,.183),.153,bright)

func _dispenser(x:float) -> void:
	space = _place(x,-4.92)
	_box(Vector3(0,1.20,.184),Vector3(.84,.61,.35),TEAL,ENAMEL)
	_box(Vector3(0,1.18,.366),Vector3(.68,.26,.031),BLACK,ENAMEL)
	_box(Vector3(0,1.4,.371),Vector3(.55,.038,.027),MINT,ENAMEL,.96)
	_box(Vector3(0,1.03,.43),Vector3(.69,.035,.233),STEEL,.63)
	# The cookie itself sits on a plate that the crawler can reach.
	_drum(Vector3(0,.973,.728),.23,.33,.05,16,MILK,ENAMEL)
	_drum(Vector3(0,1.024,.728),.28,.28,.008,16,TEAL,ENAMEL)
	for j in 3:
		var p := Vector3(.037*cos(j*2.5),1.035+j*.049,.732+.038*sin(j*2.5))
		_drum(p,.195,.173,.048,13,Color("d28b42"),LINEN)
		for k in 7:
			_drum(p+_spoke(k*2.4,.05+.015*k,.047),.027,.018,.016,5,Color("48271d"),ENAMEL)

func _counter() -> void:
	space = _place(-17.5,-4.49)
	_box(Vector3(0,.455,.008),Vector3(8.12,.897,.851),TEAL,ENAMEL)
	for i in 12:
		_box(Vector3((i-5.5)*.662,.47,.437),Vector3(.65,.706,.054),_jitter(Color("568781"),.05),ENAMEL)
	_box(Vector3(0,.842,.467),Vector3(8.14,.043,.049),Color("c89b56"),ENAMEL)
	_box(Vector3(0,.92,.055),Vector3(8.24,.103,1.08),Color("bcb59f"),ENAMEL)
	# Closed service shutters underneath the three information displays.
	for x in [-2.68,0,2.68]:
		_box(Vector3(x,1.7,-.423),Vector3(2.55,1.4,.089),IRON,.35)
		for j in 8:
			_box(Vector3(x,1.032+j*.103,-.355),Vector3(2.41,.092,.073),STEEL,.44)
	for i in 3: _monitor(i)
	for x in [-16.19,-15.08]: _dispenser(x)
	space = Transform3D.IDENTITY

func _waiting_seats() -> void:
	space = _place(-21.43,-2.05,PI*.5)
	# One of Earth's windows, now looking straight at buried stone.
	_box(Vector3(0,2.19,-.5),Vector3(3.27,1.57,.092),IRON,.51)
	for i in 5:
		for j in 6:
			_box(Vector3((j-2.5)*.51,1.657+i*.269,-.442),Vector3(.49,.256,.033),_jitter(Color("534c4b"),.21))
	for j in 4:
		_box(Vector3((j-1.5)*1.049,2.19,-.391),Vector3(.071,1.464,.103),STEEL,.45)
	for h in [1.465,2.218,2.916]:
		_box(Vector3(0,h,-.38),Vector3(3.31,.073,.131),STEEL,.48)
	_box(Vector3(0,1.431,-.354),Vector3(3.42,.084,.31),MILK,ENAMEL)
	for j in 6:
		_bar(Vector3(-1.6,2.9-j*.066,-.273),Vector3(1.6,2.82-j*.084,-.273),.052,Color("a69e83"))
	_box(Vector3(0,.32,0),Vector3(3.31,.099,.17),IRON,.62)
	for i in 5:
		var x := (i-2)*.658
		var vinyl := Color("c7773c") if i==3 else Color("336574")
		_box(Vector3(x,.466,0),Vector3(.61,.115,.57),vinyl,VINYL)
		space *= Transform3D(Basis(Vector3.RIGHT,-.19),Vector3(x,.779,-.31))
		_box(Vector3.ZERO,Vector3(.59,.553,.11),vinyl,VINYL)
		space = _place(-21.43,-2.05,PI*.5)
		_bar(Vector3(x,.308,.13),Vector3(x,.308,-.29),.054,STEEL,.64)
		if i%2==0:
			_box(Vector3(x,.163,0),Vector3(.09,.325,.095),STEEL,.68)
			_box(Vector3(x,.04,0),Vector3(.114,.065,.63),IRON,.62)
	for j in 6:
		var x := (j-2.5)*.658
		_box(Vector3(x,.481,0),Vector3(.039,.378,.064),STEEL,.64)
		_box(Vector3(x,.662,.01),Vector3(.072,.073,.44),IRON,ENAMEL)
	space = Transform3D.IDENTITY

func _rest_notices() -> void:
	space = _place(-22,2.26,PI*.5)
	_box(Vector3(0,2.02,.086),Vector3(2.65,1.19,.077),IRON,.46)
	_box(Vector3(0,2.02,.135),Vector3(2.55,1.09,.04),Color("825f44"),LINEN)
	var board := space
	for j in 5:
		space = board * Transform3D(Basis(Vector3.BACK,.11*sin(7.3*j)),Vector3((j-2)*.467,2.01+.132*cos(j*4.76),.168))
		_box(Vector3.ZERO,Vector3(.418,.639,.017),CHALK if j%2 else MILK,LINEN)
		for k in 5:
			_box(Vector3(-.024,.139-.062*k,.014),Vector3(.277 if k!=4 else .158,.018,.005),Color("807567"),LINEN)
		_box(Vector3(0,.261,.02),Vector3(.046,.039,.018),CLOTH,ENAMEL)
	# The cutaway retains one marked ceiling tile over a cot.
	space = _place(-21.801,3.56,PI*.5,3.49)
	_box(Vector3.ZERO,Vector3(.85,.046,.52),Color("aca48f"),LINEN)
	space *= Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.UP*.032)
	_print_panel("AMW",Vector3.ZERO,.157,Color("514c46"))
	space = Transform3D.IDENTITY

func _cot(z:float) -> void:
	space = _place(-21.27,z)
	for side in [-1,1]:
		var x:float = .489*side
		_bar(Vector3(x,.434,-1.099),Vector3(x,.434,1.099),.049,STEEL,.67)
		for k in [-1,1]:
			_bar(Vector3(x,.023,.91*k),Vector3(x,.434,.57*k),.052,IRON,.59)
	_box(Vector3(0,.436,0),Vector3(.973,.157,2.14),MILK,LINEN)
	_box(Vector3(0,.568,-.76),Vector3(.73,.142,.439),Color("f2eddc"),LINEN)
	_box(Vector3(0,.515,.298),Vector3(1.031,.118,1.575),Color("557b81"),LINEN)
	for j in 3:
		_box(Vector3(0,.579,.812+j*.071),Vector3(1.034,.016,.027),CHALK,LINEN)
	_box(Vector3(0,.577,-.436),Vector3(1.042,.052,.172),Color("bdd1bc"),LINEN)
	# Drawn-back privacy curtains, on individual runners.
	_bar(Vector3(-.609,2.36,-1.15),Vector3(.67,2.36,-1.15),.04,STEEL,.61)
	_bar(Vector3(.67,2.36,-1.15),Vector3(.67,2.36,1.15),.04,STEEL,.61)
	_bar(Vector3(.67,2.36,1.15),Vector3(-.609,2.36,1.15),.04,STEEL,.61)
	for side in [-1,1]:
		for j in 8:
			var a := Vector3(.67+.048*cos(j*PI),2.33,side*(1.15-j*.053))
			var b := Vector3(.67-.048*cos(j*PI),2.33,side*(1.097-j*.053))
			var tuck := Vector3(.032,-1.12,side*.019*j)
			var hem := Vector3(.027,-2.118,0)
			var col := Color("7bb4a7") if j%2 else Color("679689")
			_quad(a,b,b+tuck,a+tuck,col,LINEN)
			_quad(a+tuck,b+tuck,b+hem,a+hem,col,LINEN)
			_quad(a+tuck,b+tuck,b+tuck+Vector3(.012,-.088,0),a+tuck+Vector3(.012,-.088,0),CHALK,LINEN)
	space = Transform3D.IDENTITY

func _safe_room() -> void:
	_floor(-13,-2.5,6,5)
	_wall(-13,-2.5,6,0.0,true,"green")
	_wall(-7,2.5,6,PI,false)
	_grate(-12.86,0,PI*.5,4.77)
	_batch("Passage")
	# The transferred room uses its original local coordinates. Move its entire
	# assembly, including unbatched labels and lights, to the end of the district.
	var first := get_child_count()
	_linoleum()
	_rest_wall(-22,-5,9,.0,true)
	_rest_wall(-22,5,10,PI*.5,true)
	_rest_wall(-13,-5,2.5,-PI*.5,false)
	_rest_wall(-13,2.5,2.5,-PI*.5,false)
	_rest_wall(-13,5,9,PI,false)
	_counter()
	_waiting_seats()
	_rest_notices()
	_cot(.96)
	_cot(3.43)
	_point(Vector3(-20.63,2.79,1.54),Color("ffe2ae"),2.17,5.51)
	_point(Vector3(-17.01,3.21,-2.18),Color("daffef"),1.54,7.4)
	for s in [-1,1]:
		_box(Vector3(-13.1,.551,2.68*s),Vector3(.36,1.09,.34),IRON,.47)
		_box(Vector3(-13.1,1.06,2.68*s),Vector3(.34,.129,.31),MINT,ENAMEL,.96)
	_box(Vector3(-13.32,.014,0),Vector3(.062,.022,4.99),MINT,ENAMEL,.63)
	_batch("Safe Room - Limited Services")
	for i in range(first,get_child_count()):
		var part := get_child(i) as Node3D
		part.position.x -= 60.0


# Chapter 19. Both passages skirt the same spine of masonry. A line of
# braziers distinguishes the high route from the damp copper-green way.
const OXIDE := Color("477166")
const TARNISH := Color("a8824d")
const MOULD := Color("213830")
const VERDIGRIS := Color("97d491")

func _rot_district() -> void:
	_floor(-27,-7,14,14,Color("727671"))
	_wall(-27,-7,14,0,true,"rot")
	_wall(-13,7,14,PI,false,"rot")
	_wall(-13,-7,4.5,-PI*.5,false,"rot")
	_wall(-13,2.5,4.5,-PI*.5,false,"rot")
	_wall(-27,2,4,PI*.5,true,"rot")
	_culvert(-27,0,PI*.5,JADE)
	_culvert(-21.75,-7,0,VERDIGRIS)
	_braziers(-26.55,-6.49,.85)
	_braziers(-13.53,3.14,.81)
	_remains(-20.78,-5.88,.75)
	_sump(-20,0,2.12)
	_point(Vector3(-16.8,2.89,-4.67),Color("b6e9a6"),2.27,6.8)
	_point(Vector3(-24.96,2.3,4.08),JADE,1.85,7.8)
	_batch("Rot Sticker gallery - fork")

	_floor(-45,-7,18,5,Color("867261"))
	_wall(-45,-7,18,0,true,"rot")
	_wall(-27,-2,18,PI,false,"rot")
	for x in [-43.2,-36,-28.8]:
		space = _place(x,-7)
		_sconce(0,1.59)
	space = Transform3D.IDENTITY
	_remains(-31.48,-6.42,-.24)
	_remains(-39.14,-2.81,2.94)
	_grate(-27.5,-4.5,PI*.5,4.7)
	_grate(-44.5,-4.5,PI*.5,4.7)
	_batch("Torch passage")

	_floor(-45,2,18,5,Color("647878"))
	_wall(-45,2,18,0,true,"rot")
	_wall(-27,7,18,PI,false,"rot")
	for x in [-43.2,-36,-28.8]:
		_culvert(x,2,0,JADE)
		_grate(x,4.5,PI*.5,4.7)
	_remains(-33.8,2.76,2.07)
	_point(Vector3(-34.31,1.6,6.73),Color("c0edb7"),1.7,6.91)
	_batch("Damp passage")

	_floor(-59,-7,14,14,Color("767972"))
	_wall(-59,-7,14,0,true,"rot")
	_wall(-45,7,14,PI,false,"rot")
	_wall(-45,-2,4,-PI*.5,false,"rot")
	_wall(-59,-2.5,4.5,PI*.5,true,"rot")
	_wall(-59,7,4.5,PI*.5,true,"rot")
	_culvert(-57.25,-7,0,VERDIGRIS)
	_culvert(-46.75,-7,0,VERDIGRIS)
	_braziers(-58.53,-3.04,.82)
	_braziers(-58.53,3.04,.82)
	_remains(-58.3,5.79,-1.68)
	_remains(-45.4,1.28,1.2)
	_grate(-52,0,PI*.5,13.53)
	for z in [-3.3,3.3]:
		for x in [-54.4,-49.6]:
			_sump(x,z,1.02)
	_point(Vector3(-50.2,3.3,-.85),Color("bae0a8"),2.39,8.21)
	_batch("Rot Sticker gallery - drains")

	_floor(-73,-2.5,14,5,Color("706f6c"))
	_wall(-73,-2.5,14,0,true,"rot")
	_wall(-59,2.5,14,PI,false,"rot")
	space = _place(-73,-2.5)
	_sconce(5.25,1.59)
	space = Transform3D.IDENTITY
	_culvert(-60.75,-2.5,0,VERDIGRIS)
	_remains(-63.4,1.86,1.4)
	_grate(-59.47,0,PI*.5,4.77)
	_grate(-72.6,0,PI*.5,4.77)
	_point(Vector3(-72.72,2.21,.65),MINT,2.84,6.66)
	_batch("Safe Room approach")

# Branching black growth hangs between pillars. A few chalky shelf fungi
# catch the light. Keep the relief shallow so wall crawlers stay readable.
func _incrustation(x:float,flank:float) -> void:
	var root := Vector3(x,.13,.092)
	var length := rng.randf_range(.54,1.03)
	for i in 6:
		var p := root
		var width := rng.randf_range(.04,.18)
		var side := -1.0 if i%2==0 else 1.0
		var step := rng.randf_range(.14,.48)*length
		for k in 6:
			var q := p+Vector3(side*rng.randf_range(-.11,.27),step,rng.randf_range(-.01,.01))
			_bar(p,q,width,_jitter(MOULD,.23))
			if k>=2 and rng.randf()<.55:
				_bar(p,p+Vector3(-side*.22,.24,0),width*.54,OXIDE)
			p = q
			width *= .76
	for i in rng.randi_range(5,13):
		var s := rng.randf_range(.046,.22)
		var p := root+Vector3(rng.randf_range(-.21,.25),rng.randf_range(.08,1.54)*length,0)
		_drum(p,s*.53,s,s*.28,6,_jitter(OXIDE))
		_drum(p+Vector3.UP*s*.28,s,s*.81,s*.14,6,_jitter(VERDIGRIS),0,.14)
	# Thin spreading shoots are green to separate them from the round black mobs.
	for i in rng.randi_range(3,5):
		var p := root+Vector3(rng.randf_range(-.21,.21),-.106,.145)
		for k in rng.randi_range(4,7):
			var q := p+Vector3(flank*rng.randf_range(-.31,.12),0,rng.randf_range(.08,.23)*length)
			_bar(p,q,.051-.006*k,_jitter(OXIDE),.16)
			if k<3:
				var r := rng.randf_range(.051,.187)
				_drum(q,r,r*.67,r*.16,5,_jitter(MOULD.lerp(OXIDE,.44)),.21)
			p = q

# A recessed iron grille with a fan of individually cut arch stones.
func _culvert(x:float,z:float,yaw:float,accent:Color) -> void:
	space = _place(x,z,yaw,1.19)
	var arch := space
	_box(Vector3(0,-.49,.179),Vector3(1.88,1.1,.05),BLACK)
	for i in 13:
		var a := PI*(i+.5)/13
		space = arch*Transform3D(Basis(Vector3.BACK,a),Vector3.ZERO)
		_box(Vector3(1.088,0,.215),Vector3(.39 if i==6 else .302,.248,.31),_jitter(TRIM,.18))
		_box(Vector3(.938,0,.35),Vector3(.056,.228,.044),TARNISH,.62)
		_quad(Vector3(0,0,.187),Vector3(.99,-.13,.187),Vector3(.99,.13,.187),Vector3(0,0,.187),BLACK)
	space = arch
	for s in [-1,1]:
		for j in 3:
			_box(Vector3(1.088*s,-.188-.39*j,.215),Vector3(.305,.368,.31),_jitter(TRIM))
	for i in range(-4,5):
		var dx := i*.204
		var h := sqrt(.86-dx*dx)
		_box(Vector3(dx,(h-1.09)*.5,.262),Vector3(.084,h+1.09,.075),STEEL,.79)
		_box(Vector3(dx,-.158,.322),Vector3(.059,.059,.036),TARNISH,.81)
	_box(Vector3(0,-.158,.286),Vector3(1.83,.133,.059),IRON,.53)
	_box(Vector3(0,-.95,.217),Vector3(1.84,.117,.014),accent,.23,.42)
	_point(Vector3(0,-.53,.93),accent,2.96,5.73)
	space = Transform3D.IDENTITY

func _sump(x:float,z:float,r:float) -> void:
	space = _place(x,z)
	_ring(0,r,.017,36,0,BLACK,.24)
	_ring(.85*r,.99*r,.022,24,.023,OXIDE)
	_ring(.82*r,.86*r,.028,40,.0,TARNISH)
	_ring(.96*r,.99*r,.029,40,.0,TARNISH)
	_ring(.62*r,.77*r,.024,32,.06,OXIDE,.2,.15)
	for i in range(-6,7):
		var dx := r*i*.127
		var width := 2*sqrt(.68*r*r-dx*dx)
		_box(Vector3(dx,.035,0),Vector3(.048*r,.022,width),_jitter(IRON),.73)
	for side in [-1,1]:
		_box(Vector3(0,.043,.33*side*r),Vector3(1.52*r,.021,.079*r),STEEL,.64)
		for j in 4:
			_drum(_spoke(PI*j/4.0,.915*side*r,.029),.038*r,.034*r,.026,6,OLD_GOLD,.58)
	space = Transform3D.IDENTITY

func _workshop() -> void:
	_floor(7,-2.5,6,5)
	_wall(7,-2.5,6,0.0,true)
	_wall(13,2.5,6,PI,false)
	space = _place(7,-2.5)
	_sconce(3,1.58)
	space = Transform3D.IDENTITY
	_grate(12.86,0,PI*.5,4.77)
	_batch("Fuse passage")
	_floor(13,-6,11,12,Color("725d50"))
	_wall(13,-6,11,0.0,true,"iron")
	_wall(13,-2.5,3.5,PI*.5,true)
	_wall(13,6,3.5,PI*.5,true)
	_wall(24,-6,12,-PI*.5,false)
	_wall(24,6,11,PI,false)
	_braziers(13.43,3.0,.85)
	_braziers(13.43,-3.0,.85)
	_braziers(23.4,4.77,.94)
	_point(Vector3(19.2,3.1,-.42),Color("bdd1e2"),1.05,6.8)
	_shop_props()
	_batch("Workshop")

func _borough() -> void:
	_floor(-9,-26,18,12,Color("62565a"))
	_floor(-9,-30,6.6,4)
	_floor(2.4,-30,6.6,4)
	space = _place(0,-20.6).scaled_local(Vector3(1.46,1,1.46))
	_medallion(true)
	_wall(-9,-30,6.6,0.0,true,"iron")
	_wall(2.4,-30,6.6,0.0,true,"iron")
	_wall(-9,-14,16,PI*.5,true,"iron")
	_wall(9,-30,16,-PI*.5,false)
	_wall(-4.5,-14,4.5,PI,false)
	_wall(9,-14,4.5,PI,false)
	_braziers(-8.52,-21.92,1.24)
	_braziers(8.52,-21.92,1.24)
	_braziers(4.98,-14.47)
	_braziers(-4.98,-14.47)
	_point(Vector3(0,3.86,-20.65),Color("ed8067"),.92,8.2)
	_remains(-8.22,-18.31,1.76)
	_remains(5.62,-29.27,.4)
	_remains(-5.337,-29.16,.12)
	_remains(8.31,-24.45,-1.25)
	_batch("Borough")
	space = _place(0,-26)
	for j in 13:
		var h := -.177*j-.07
		var d := -(j+.5)*.318
		_box(Vector3(0,h-.28,d),Vector3(4.79,.56,.312),_jitter(TRIM).darkened(j*.057))
		_box(Vector3(0,h-.01,d+.14),Vector3(4.79,.043,.055),OLD_GOLD.darkened(j*.057),.75)
		for k in [-1.0,1.0]:
			_box(Vector3(k*2.37,h-.11,d),Vector3(.22,.77,.315),_jitter(STONE_BLUE))
	_box(Vector3(0,-.73,-4.43),Vector3(5.28,5.57,.73),BLACK)
	for k in [-1.0,1.0]:
		_pillar(k*2.38,4.1)
		_box(Vector3(k*2.57,.03,-2.04),Vector3(.42,.44,3.82),IRON,.63)
		_box(Vector3(k*2.55,.28,-2.04),Vector3(.48,.08,3.82),OLD_GOLD,.62)
	_braziers(-2.72,-25.52,1.13)
	_braziers(2.72,-25.52,1.13)
	_arch()
	_batch("Descent")



func _table(x:float,z:float,yaw:float,w:float) -> void:
	space = _place(x,z,yaw)
	for i in [-1,1]:
		for j in [-1,1]:
			var leg := Vector3(i*(w*.5-.14),.432,j*.306)
			_box(leg,Vector3(.118,.864,.118),WOOD)
			_box(leg+Vector3.UP*.317,Vector3(.135,.087,.135),IRON,.65)
	_box(Vector3(0,.735,0),Vector3(w-.12,.117,.714),WOOD.darkened(.12))
	for i in 4:
		_box(Vector3(0,.861,(i-1.5)*.228),Vector3(w,.095,.22),_jitter(OAK))



func _arch() -> void:
	# Ring of red voussoirs over the last landing. The open arch is behind
	# the interaction point so the player remains visible during descent.
	space = _place(0,-29.70)
	var base := Color("944e37")
	for s in [-1,1]:
		for j in 8:
			_box(Vector3(2.38*s,j*.342+.172,0),Vector3(.68,.327,.794),_jitter(base,.18))
		for j in [0.0,2.55]:
			_box(Vector3(2.38*s,j+.084,0),Vector3(.84,.18,.92),TRIM)
			_box(Vector3(2.38*s,j+.104,0),Vector3(.868,.063,.942),OLD_GOLD,.6)
		for j in 3:
			_box(Vector3(2.38*s,j*.342+.172,-.412),Vector3(.66,.323,.271),_jitter(base))
	_box(Vector3(0,1.39,-.65),Vector3(4.76,2.82,.35),BLACK)
	var anchor := space
	for j in 17:
		var angle := PI*((j+.5)/17.0-.5)
		var x := 2.384*sin(angle)
		var h := 2.72+2.384*cos(angle)
		var rot := Basis(Vector3.BACK,-angle)
		space = anchor * Transform3D(rot,Vector3(x,h,.0))
		var keystone := j==8
		var col := OLD_GOLD if keystone else _jitter(base)
		var outer := .246
		var inner := .181
		var a := Vector3(-inner,-.34,.424)
		var b := Vector3(inner,-.34,.424)
		var c := Vector3(outer,.34,.424)
		var d := Vector3(-outer,.34,.424)
		var back := Vector3.FORWARD*.841
		_quad(a,b,c,d,col)
		_quad(b,b+back,c+back,c,col)
		_quad(a,d,d+back,a+back,col)
		_quad(d,c,c+back,d+back,col)
		_quad(b,a,a+back,b+back,col)
		_box(Vector3(0,.34,0),Vector3(.494,.072,.91),IRON,.6)
		_box(Vector3(0,-.34,0),Vector3(.366,.063,.91),OLD_GOLD,.6)
		_box(Vector3(0,.15,.443),Vector3(.079,.079,.063),BRASS,.74)
	space = anchor * _place(0,.536,.0,4.88)
	_mask()
	space = anchor
	_point(Vector3(0,3.04,1.426),Color("ef762e"),2.57,5.62)
	space = Transform3D.IDENTITY

func _mask() -> void:
	# Pointy-eared brass face with torch-red slits and an underbite.
	_box(Vector3(0,.048,0),Vector3(.88,.79,.216),OLD_GOLD,.57)
	_box(Vector3(0,-.34,.032),Vector3(.672,.344,.227),OLD_GOLD,.57)
	_box(Vector3(0,-.263,.164),Vector3(.536,.11,.049),BLACK)
	_quad(Vector3(0,.19,.21),Vector3(-.129,-.136,.22),Vector3(.029,-.177,.395),Vector3(.112,-.122,.24),BRASS,.68)
	for k in [-1.0,1.0]:
		var ear := Vector3(k*1.157,.498,-.096)
		_quad(Vector3(k*.38,.313,0),Vector3(k*.38,-.241,0),Vector3(k*.687,-.077,.0),ear,BRASS,.61)
		_quad(Vector3(k*.475,.219,.04),Vector3(k*.475,-.114,.04),Vector3(k*.61,-.036,.04),ear*.828,Color("7d4828"),.31)
		_bar(Vector3(k*.075,.071,.158),Vector3(k*.442,.266,.158),.135,IRON,.54)
		_bar(Vector3(k*.125,.048,.227),Vector3(k*.343,.154,.227),.051,EMBER)
		_box(Vector3(k*.196,.066,.259),Vector3(.054,.071,.054),EMBER,.13,.93)
		_drum(Vector3(k*.246,-.36,.205),.086,.0,.252,5,CHALK,.3,.1)

func _barrel(x:float,z:float,r:=.375) -> void:
	var h := r*2.61
	var p := Vector3(x,.015,z)
	_drum(p,r*.88,r,h*.51,10,_jitter(WOOD))
	_drum(p+Vector3.UP*h*.51,r,r*.88,h*.5,10,_jitter(OAK))
	for u in [.094,.45,.866]:
		var d := r*(1.028 if u==.45 else .974)
		_drum(p+Vector3.UP*h*u,d,d,h*.079,10,IRON,.68)
	_drum(p+Vector3.UP*h*1.02,.079,.077,.063,7,OLD_GOLD,.52)

func _bomb(p:Vector3,r:float) -> void:
	_drum(p,r*.51,r,r*.76,10,IRON,.74)
	_drum(p+Vector3.UP*r*.76,r,r*.997,r*.38,10,CLOTH,.42)
	_drum(p+Vector3.UP*r*1.14,r,r*.466,r*.711,10,IRON,.79)
	_drum(p+Vector3.UP*r*1.85,r*.46,r*.41,r*.216,8,OLD_GOLD,.77)
	_bar(p+Vector3.UP*r*2,p+Vector3(.433,2.44,0)*r,.043,CHALK)
	_bar(p+Vector3(.433,2.44,0)*r,p+Vector3(.84,2.29,0)*r,.043,CHALK)

func _forge() -> void:
	space = _place(18.57,-5.72)
	_box(Vector3(0,.367,.323),Vector3(2.76,.75,.947),Color("484142"))
	_box(Vector3(0,1.15,.09),Vector3(2.43,.947,.352),BLACK)
	for k in [-1,1]:
		for j in 3:
			_box(Vector3(k*1.127,.945+.32*j,.21),Vector3(.486,.301,.834),_jitter(Color("945541")))
		_box(Vector3(k*1.14,1.68,.24),Vector3(.59,.174,.917),OLD_GOLD,.43)
	for j in 5:
		_box(Vector3(0,1.948+j*.314,.157),Vector3(2.81-j*.39,.305,.94),_jitter(Color("693f32")))
	_box(Vector3(0,1.788,.251),Vector3(2.916,.123,1.026),IRON,.62)
	_box(Vector3(0,.782,.301),Vector3(1.77,.167,.753),EMBER,.0,.89)
	for j in 8:
		var p := Vector3((j-3.5)*.223,.83,.415)
		_drum(p,.147,.071,rng.randf_range(.086,.209),6,Color("cc3613"),.2,.7)
		if j%2==0:
			_torch(p+Vector3.UP*.145,rng.randf_range(.53,.74),.0)
		_box(p+Vector3(0,.378,.247),Vector3(.044,.98,.056),IRON,.72)
	_point(Vector3(0,1.24,1.075),Color("ff641a"),6.24,6.36)
	space *= _place(0,.79,.0,2.234).scaled_local(Vector3.ONE*.66)
	_mask()

func _shop_props() -> void:
	_forge()
	_table(15.336,-5.42,.0,2.842)
	for j in 4:
		_bomb(Vector3(j*.55-1.057,.92,.071),rng.randf_range(.173,.24))
	for j in 3:
		_box(Vector3(1.02,.994+.167*j,-.164),Vector3(.437,.147,.412),_jitter(STEEL),.82)
	_table(21.86,-5.4,.0,2.57)
	for j in 6:
		var x := -.983+j*.382
		_drum(Vector3(x,.913,.061),.143,.143,.514,8,_jitter(CLOTH))
		_drum(Vector3(x,1.423,.061),.064,.046,.094,6,IRON,.57)
		_bar(Vector3(x,1.51,.061),Vector3(x+.119,1.61,.023),.029,CHALK)
	space = Transform3D.IDENTITY
	_barrel(23.5,-4.66,.41)
	_barrel(23.59,-3.84,.344)
	_barrel(22.84,-4.46,.312)
	_barrel(13.58,5.38,.369)
	_barrel(14.39,5.36,.397)
	_barrel(13.52,4.66,.31)
	_barrel(22.42,5.37,.417)
	_barrel(21.65,5.42,.336)
	_bomb(Vector3(14.88,.023,5.436),.311)
	_bomb(Vector3(15.443,.023,5.37),.273)
	_grate(16.28,.0,PI*.5,10.352)
	_grate(20.06,.0,PI*.5,10.352)
	_engine()
	_coal_bin()
	_powder_cart()

func _engine() -> void:
	# Boiler, steam take-off, piston and flywheel at the workshop wall.
	space = _place(13.57,-4.02,PI*.5)
	var copper := Color("b86237")
	_box(Vector3(0,.124,0),Vector3(1.48,.24,.85),IRON,.59)
	_drum(Vector3(.214,.244,0),.397,.397,1.323,12,copper,.57)
	_drum(Vector3(.214,1.565,0),.398,.232,.164,12,OLD_GOLD,.58)
	for j in 4:
		_drum(Vector3(.214,.30+j*.384,0),.423,.423,.085,12,IRON,.56)
	_drum(Vector3(.214,1.72,0),.151,.151,.58,10,IRON,.71)
	_drum(Vector3(.214,2.25,0),.194,.202,.115,10,BRASS,.7)
	_drum(Vector3(.214,2.366,0),.145,.145,.008,10,BLACK)
	var steam := MeshInstance3D.new()
	steam.mesh = QuadMesh.new()
	steam.position = space*Vector3(.214,2.972,0)
	steam.scale = Vector3(.96,1.17,1.)
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var vapor := ShaderMaterial.new()
	vapor.shader = FIRE
	vapor.set_shader_parameter("flame",-1.0)
	vapor.set_shader_parameter("hue",Color("c9cfcb"))
	steam.material_override = vapor
	add_child(steam)
	_bar(Vector3(.214,1.833,0),Vector3(-.50,1.833,0),.137,copper,.65)
	_bar(Vector3(-.50,1.833,0),Vector3(-.50,.56,0),.132,copper,.65)
	_drum(Vector3(-.50,.586,0),.192,.192,.872,9,OLD_GOLD,.51)
	for j in 5:
		_drum(Vector3(-.50,1.023+j*.097,0),.211,.211,.037,9,IRON,.56)
	space *= Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(-.248,.768,.473))
	_ring(.422,.517,0,24,0,BRASS)
	_ring(.386,.421,.004,24,0,copper)
	for j in 8:
		_bar(Vector3.ZERO,_spoke(j*TAU/8,.427),.055,IRON,.67)
	_drum(Vector3(0,-.15,0),.128,.107,.24,10,copper,.57)
	space = Transform3D.IDENTITY

func _coal_bin() -> void:
	space = _place(23.39,-2.46,-PI*.5)
	_box(Vector3(0,.22,0),Vector3(1.91,.422,.88),BLACK)
	for s in [-1,1]:
		_box(Vector3(.956*s,.314,0),Vector3(.068,.628,1.025),IRON,.46)
		for j in 3:
			_box(Vector3(0,.093+.174*j,.476*s),Vector3(1.924,.163,.066),_jitter(OAK))
	for j in 67:
		var x := rng.randf_range(-.82,.82)
		var z := rng.randf_range(-.357,.357)
		var h := .66-.217*absf(x)-.261*absf(z)
		var r := rng.randf_range(.087,.19)
		_drum(Vector3(x,h-.096,z),r,.48*r,r*1.31,5,_jitter(Color("343339"),.38),.24)
	for j in 12:
		var p := Vector3(rng.randf_range(-.83,.83),.014,rng.randf_range(.54,.99))
		_drum(p,.083,.047,.092,5,BLACK)
	# Stacked spare chopper discs with worn copper hub plates.
	space = _place(23.43,2.85)
	for j in 4:
		var p := Vector3(.039*sin(j),.021+j*.237,.054*cos(j))
		_drum(p,.433,.441,.218,16,Color("24242a"))
		_drum(p+Vector3.UP*.218,.179,.179,.022,10,OLD_GOLD,.64)
		_drum(p+Vector3.UP*.24,.092,.092,.016,8,IRON,.61)
	space = Transform3D.IDENTITY

func _powder_cart() -> void:
	space = _place(18.21,5.26)
	var deck := space
	for i in 5:
		_box(Vector3(0,.332,(i-2)*.22),Vector3(2.128,.117,.206),_jitter(OAK))
	for s in [-1,1]:
		_box(Vector3(0,.44,.562*s),Vector3(2.187,.138,.088),IRON,.47)
		for k in [-1,1]:
			space = deck * Transform3D(Basis(Vector3.RIGHT,s*PI*.5),Vector3(.772*k,.256,s*.534))
			_drum(Vector3(0,-.05,0),.253,.253,.105,12,IRON,.7)
			_drum(Vector3(0,.056,0),.091,.083,.042,8,OLD_GOLD,.72)
			space = deck*_place(k*.426,s*.26,.0,.381)
			_barrel(0,0,.259)
			_drum(Vector3(0,.273,0),.27,.27,.098,10,CLOTH)
			space = deck
	space = Transform3D.IDENTITY


func _remains(x:float, z:float, yaw:float) -> void:
	space = _place(x,z,yaw)
	var ivory := Color("b4a283")
	# Old skull, broken ribs, long bones and a rusted manacle.
	_drum(Vector3(0,.018,0),.126,.168,.185,7,ivory)
	_drum(Vector3(0,.201,0),.168,.092,.078,7,ivory)
	_box(Vector3(.0,.081,.125),Vector3(.183,.124,.135),ivory)
	for k in [-1,1]:
		_box(Vector3(k*.069,.159,.153),Vector3(.072,.069,.049),BLACK)
		_box(Vector3(k*.037,.071,.197),Vector3(.016,.057,.01),Color("514433"))
	for j in 3:
		var u := Vector3(.26+j*.112,.048,-.054+j*.026)
		for k in [-1,1]:
			var tip := u+Vector3(-.041,.086,k*.147)
			_bar(u,tip,.037,ivory)
			_bar(tip,tip+Vector3(.024,.061,k*-.027),.033,ivory)
	for k in [-1.0,1.0]:
		var a := Vector3(.34*k,.062,.41)
		var b := Vector3(.702*k,.041,k*.16+.34)
		_bar(a,b,.052,ivory)
		for p:Vector3 in [a,b]:
			_drum(p-Vector3.UP*.03,.06,.049,.073,5,ivory)
	space *= _place(-.46,-.051)
	_ring(.129,.18,.036,12,.0,Color("8e593b"),.85)
	for j in 6:
		_box(Vector3(j*-.104-.185,.046,.041*sin(j)),Vector3(.114,.032,.057 if j%2==0 else .026),STEEL,.74)
	space = Transform3D.IDENTITY

