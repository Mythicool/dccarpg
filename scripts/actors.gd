extends Node3D
## Articulated, faceted dungeon inhabitants. Each joint has one opaque mesh.
## Bake the meshes once per species and share them between all its instances.

const INK = Color("201923")
const OXIDE = Color("51322b")
const LEATHER = Color("78442f")
const STEEL = Color("748397")
const MAIL = Color("344055")
const SILVER = Color("c2dbe6")
const BRASS = Color("bc7633")
const GOLD = Color("ffc969")
const FLAME = Color("ff5c0e")
const CRIMSON = Color("9d232b")
const TEAL = Color("068c9c")
const ICE = Color("53ecff")
const SHELL = Color("f0d7a5")
const HAIR = Color("73211d")
const MOSS = Color("7d924d")
const FUR = Color("52424b")
const UP = Vector3.UP
const FRONT = Vector3.BACK
const RIGHT = Vector3.RIGHT
const O = Vector3.ZERO
const SIDES = [-1.0, 1.0]

static var models := {}
static var shader: Shader
static var _donut_asset: Resource
var kind: String
var material: ShaderMaterial
var rig := {}
var root: Node3D
var body: Node3D
var head: Node3D
var hip_height: float
var phase: float
var stride := 0.0
var last_t := 0.0
var last_hit := 0.0
var _gripping := false
var _holding := false
var _snap_time := -1.
var _bar_tuck := 0.
var _sling := false
var _clenched := false
const SLING_RELEASE := .145/.39
const FORK := Vector3(0.,.299,0.)
const PINCH := Vector3(.025,.036,.123)

# Temporary baking data. A level is [height, width radius, depth radius,
# optional forward shift, optional lateral shift].
var _soft_edges := false
var _parts: Array
var _refined: Dictionary
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _props := PackedVector2Array()

func setup(species: String) -> void:
	kind = species
	phase = float(get_instance_id() % 97) * .15
	if shader == null:
		shader = Shader.new()
		shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float hit = 0.0;
void fragment(){
	vec3 paint = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) paint = pow(paint, vec3(2.2));
	ALBEDO = paint;
	METALLIC = UV.x * 0.48;
	ROUGHNESS = .82 - .48 * UV.x;
	EMISSION = paint * UV.y + vec3(1.5, .95, .64) * hit;
}
"""
	material = ShaderMaterial.new()
	material.shader = shader
	if not models.has(kind):
		if kind == "hero" or kind == "carl_early":
			if kind == "carl_early":
				_refined = load("res://assets/carl.res").get_meta(&"joints")
			_carl()
		elif kind == "donut" or kind == "donut_early":
			_donut_model()
		elif kind == "mongo":
			_mongo()
		elif kind == "rat":
			_rat()
		else:
			_humanoid()
		_flush()
		models[kind] = _parts
		_refined = {}
	for part in models[kind]:
		var joint: Node3D
		if part.size() == 4:
			var model := MeshInstance3D.new()
			model.mesh = part[3]
			model.material_override = material
			joint = model
		else:
			joint = Node3D.new()
		joint.name = part[0]
		rig.get(part[1], self).add_child(joint)
		joint.position = part[2]
		rig[part[0]] = joint
	root = rig.hip
	body = rig.body
	head = rig.head
	if kind == "hero" or kind == "carl_early":
		head.scale = Vector3.ONE * .844
	hip_height = root.position.y
	var size: float = {"brute":1.26, "boss":1.86, "goblin":.84, "rat":1.1}.get(kind, 1.0)
	root.scale = Vector3.ONE * size
	hip_height *= size
	set_sleeve(false)
	set_pass(false)
	if kind == "donut" and rig.has("pelt"):
		rig.pelt.visible = false
	set_pads(false)
	pose(0, 0, 0, 0, 0, 0)

func set_pads(equipped: bool) -> void:
	if kind != "carl_early": return
	rig.padL.visible=equipped
	rig.padR.visible=equipped
	rig.strapL.visible=equipped
	rig.strapR.visible=equipped

# The chapter 15 slime eats Carl's anatomical right sleeve and glove.
# Both sets follow the same arm joints so the swap can happen mid-punch.
func set_sleeve(intact: bool) -> void:
	if kind != "carl_early": return
	if intact: set_sling(false)
	rig.sleeve.visible = intact
	rig.glove.visible = intact
	rig.fray.visible = not intact
	set_gauntlet(false,false)

# The caller owns the two-second activation timer. Until it expires Carl
# can still close the bare hand for a quick punch or grip the handlebars.
func set_gauntlet(equipped: bool, clenched: bool, holding := false) -> void:
	if kind != "carl_early": return
	rig.bracer.visible = equipped and not rig.sleeve.visible
	_holding = holding and rig.bracer.visible
	_clenched = clenched
	var active: bool = rig.bracer.visible and clenched and not _sling
	if active and not rig.gauntlet.visible:
		_snap_time = last_t
	rig.gauntlet.visible = active
	_right_hand(_gripping)

func _right_hand(grip: bool) -> void:
	_gripping = grip
	if rig.sling.visible:
		rig.loose_hand.visible = false
		rig.bare_hand.visible = false
		return
	rig.loose_hand.visible = rig.bracer.visible and not rig.gauntlet.visible and not (grip or _holding)
	rig.bare_hand.visible = not rig.sleeve.visible and not rig.gauntlet.visible and not rig.loose_hand.visible

# Set before pose(). A pinched pouch cannot trigger a closed-fist gauntlet.
func set_sling(value: bool) -> void:
	if kind!="carl_early": return
	value = value and not rig.sleeve.visible
	if _sling==value: return
	_sling = value
	if not value: _stow_sling()
	set_gauntlet(rig.bracer.visible,_clenched,_holding)

func _stow_sling() -> void:
	rig.sling.visible = false
	rig.pinch.visible = false
	rig.support_hand.visible = true
	rig.wrapR.visible = false
	_right_hand(_gripping)

# Global launch point on the current pose, midway between the fork tips.
func sling_tip() -> Vector3:
	return rig.sling.global_transform*FORK

# Both passes and Donut's first armor arrive during the Chapter 19 box sort.
# Hide the locks beneath the scale skirt without affecting the shoulder ruff.
func set_pass(equipped: bool) -> void:
	if kind != "carl_early" and kind != "donut_early": return
	rig.desperado.visible = equipped
	if kind == "donut_early":
		rig.crupper.visible = equipped
		rig.pelt.visible = not equipped

func _flush() -> void:
	# The studio replaces individual surfaces in the same pivot space. Keep
	# the native joints, equipment states, shader and shared mesh cache.
	if not _refined.is_empty() and not _parts.is_empty() and _refined.has(_parts.back()[0]):
		_parts.back().append(_refined[_parts.back()[0]])
		return
	if _vertices.is_empty():
		return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_TEX_UV] = _props
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	_parts.back().append(mesh)
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_props = PackedVector2Array()

func _joint(id: String, parent: String, at: Vector3) -> void:
	_flush()
	_parts.append([id, parent, at])

func _tri(a: Vector3, b: Vector3, c: Vector3, paint: Color, properties: Vector2) -> void:
	if not _refined.is_empty() and _refined.has(_parts.back()[0]):
		return
	var normal := (b-a).cross(c-a).normalized()
	if normal == O:
		return
	# Flat normals and very slight pigment variation suggest hammered surfaces.
	var f := 1.-(.021 if _soft_edges else .047)*(1.-sin(float(_vertices.size())*2.8))
	var tint := Color(paint.r*f, paint.g*f, paint.b*f)
	for v in [a, c, b]:
		_vertices.append(v)
		_colors.append(tint)
		_props.append(properties)
		_normals.append(normal)

func _connect(rings: Array, col: Color, metal: float, glow: float) -> void:
	var start := _vertices.size()
	var count: int = rings[0].size()
	var props := Vector2(metal, glow)
	for index in rings.size()-1:
		var lo: PackedVector3Array = rings[index]
		var hi: PackedVector3Array = rings[index+1]
		for j in count:
			var k := (j+1) % count
			_tri(lo[j], lo[k], hi[k], col, props)
			_tri(lo[j], hi[k], hi[j], col, props)
	# Retain the facets of the ironwork and soften the skin, fabric and fur.
	# Only average vertices from this shape, leaving seams and end caps sharp.
	if _soft_edges and count>=7 and metal<.45:
		var sums: Dictionary[Vector3,Vector3] = {}
		for k in range(start,_vertices.size()):
			var v := _vertices[k]
			sums[v] = sums.get(v,O)+_normals[k]
		for k in range(start,_vertices.size()):
			var smooth := sums[_vertices[k]].normalized()
			_normals[k] = _normals[k].lerp(smooth,.72).normalized()
	for j in range(1, count-1):
		_tri(rings[0][0], rings[0][j+1], rings[0][j], col, props)
		_tri(rings[-1][0], rings[-1][j], rings[-1][j+1], col, props)

func _shape(at: Vector3, levels: Array, col: Color, n: int = 9, metal: float = 0.0, glow: float = 0.0, axes: Basis = Basis.IDENTITY) -> void:
	var rings := []
	for row in levels:
		var ring := PackedVector3Array()
		var z: float = row[3] if row.size() > 3 else 0.0
		var x: float = row[4] if row.size() > 4 else 0.0
		for j in n:
			var a := TAU * (j+.5) / n
			ring.append(at+axes*Vector3(x+sin(a)*row[1], row[0], z+cos(a)*row[2]))
		rings.append(ring)
	_connect(rings, col, metal, glow)

func _orb(p: Vector3, radii: Vector3, col: Color, n: int = 8, metal: float = 0, glow: float = 0, axes: Basis = Basis.IDENTITY) -> void:
	var w := radii.x
	var h := radii.y
	var d := radii.z
	_shape(p, [[-h,0,0],[-h*.65,w*.78,d*.78],[0,w,d],[h*.65,w*.78,d*.78],[h,0,0]], col, n, metal, glow, axes)

func _axis(tangent: Vector3) -> Basis:
	var y := tangent.normalized()
	var x := y.cross(UP if absf(y.z) > .91 else FRONT).normalized()
	return Basis(x,y,x.cross(y))

func _tube(a: Vector3, b: Vector3, r1: float, r2: float, col: Color, n: int = 7, metal: float = 0, glow: float = 0) -> void:
	_shape(a, [[0,r1,r1],[a.distance_to(b),r2,r2]], col, n, metal, glow, _axis(b-a))

func _curve(path: Array, radii: Array, col: Color, n: int = 6, metal: float = 0, glow: float = 0) -> void:
	var rings := []
	var side := RIGHT
	for j in path.size():
		var axis: Vector3 = (path[mini(path.size()-1,j+1)]-path[maxi(0,j-1)]).normalized()
		var forward := side.cross(axis).normalized()
		if forward == O:
			forward = FRONT
		side = axis.cross(forward).normalized()
		var ring := PackedVector3Array()
		for i in n:
			var a := TAU * i/n
			ring.append(path[j]+(side*sin(a)+forward*cos(a))*radii[j])
		rings.append(ring)
	_connect(rings,col,metal,glow)

func _block(p: Vector3, size: Vector3, col: Color, metal: float = 0, axes: Basis = Basis.IDENTITY, glow: float = 0) -> void:
	var w := size.x * .7071
	var d := size.z * .7071
	_shape(p, [[-size.y*.5,w,d],[size.y*.5,w,d]], col, 4, metal, glow, axes)

func _gem(p: Vector3, r: float, col: Color) -> void:
	_orb(p, Vector3(.88,1.1,.5)*r, BRASS, 6, .8)
	_orb(p+FRONT*r*.27, Vector3(.65,.8,.52)*r, col, 5, .1, 1.1)

func _heart(at: Vector3, axes: Basis) -> void:
	var red := Color("d5253d")
	_shape(at, [[-.039,0,0],[.003,.039,.011],[.016,.037,.011]],red,6,0,.09,axes)
	for s: float in SIDES:
		_orb(at+axes*Vector3(s*.017,.016,0),Vector3(.022,.019,.011),red,6,0,.09,axes)

func _carl() -> void:
	_soft_edges = true
	var early := kind == "carl_early"
	var skin := Color("d29672")
	var shorts := Color("fff2df")
	var canvas := Color("493430") if early else Color("885536")
	var charcoal := Color("28252e")
	var fold := Color("48404b")
	_joint("hip","",UP*.901)
	_shape(O, [[-.09,.254,.17],[-.042,.27,.179],[.089,.261,.169]],shorts,12)
	_shape(O, [[.031,.27,.206],[.091,.269,.205]],Color("ddc8b8"),12)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		_joint("leg"+suffix,"hip",Vector3(s*.134,0,0))
		_shape(O, [[-.412,.081,.09,.022],[-.336,.103,.109,.018],[-.261,.122,.132,.016],[-.17,.132,.15],[.015,.125,.146]],skin,10)
		# Separated shorts legs, printed on every side so the pattern survives a roll.
		_shape(O, [[-.246,.154,.168],[-.231,.157,.172],[-.201,.152,.173],[-.026,.148,.18],[.032,.137,.166]],shorts,12)
		_shape(O, [[-.236,.158,.173],[-.229,.158,.174]],Color("d9bdae"),12)
		for row in 2:
			for j in 8:
				var a := TAU*j/8.0 + row*.386
				var z := cos(a)*.17
				var x := sin(a)*(.151-row*.005)
				if x*s > -.119:
					_heart(Vector3(x,-.196+.102*row,z),Basis(UP,a))
		_joint("shin"+suffix,"leg"+suffix,Vector3(0,-.4,0))
		_shape(O, [[-.444,.051,.059],[-.362,.055,.067,-.01],[-.26,.074,.093,-.02],[-.171,.093,.105,-.029,s*.009],[-.102,.09,.096,-.021],[-.048,.083,.087],[.044,.09,.095]],skin,12)
		_orb(Vector3(0,-.003,.061),Vector3(.079,.085,.047),skin,10)
		_orb(Vector3(.045*s,-.408,-.014),Vector3(.024,.028,.032),skin,7)
		_joint("foot"+suffix,"shin"+suffix,UP*-.433)
		# Heel, instep and a broad ball of the foot with a flat weight-bearing sole.
		_shape(O,[[-.065,.064,.077,.002],[-.04,.069,.105,.02],[.007,.063,.103,.027],[.051,.053,.057]],skin,12)
		_shape(O,[[-.068,.087,.063,.13],[-.046,.092,.089,.115],[-.008,.086,.103,.097],[.014,.066,.09,.058],[.031,.045,.054,.023]],skin,12)
		for j in 5:
			var toe := Vector3(s*(j*.036-.067),-.041-j*.002,.207-.007*j-.0018*j*j)
			_orb(toe,Vector3(.026-.002*j,.027-.002*j,.045-.003*j),skin,8)
			_orb(toe+Vector3(0,.024-.002*j,.017),Vector3(.016-.0014*j,.004,.014),Color("e0ae90"),6)
			# Facing +Z puts Carl's anatomical right on the viewer's left.
			if j==1 and (s<0 or not early):
				_tube(toe-FRONT*.019,toe+FRONT*.003,.029,.029,SILVER,10,.93)
		_riot_pad(s,suffix)
	_joint("body","hip",O)
	_shape(O, [[.008,.272,.197],[.103,.271,.203],[.21,.269,.198],[.389,.31,.221],[.515,.353,.214],[.611,.274,.161],[.651,.163,.122]],canvas,12)
	_shape(O, [[.02,.109,.038,.193],[.449,.109,.052,.188],[.616,.13,.041,.141]],SHELL,7)
	_shape(O, [[.014,.293,.224],[.067,.293,.224]],OXIDE,12)
	for s: float in SIDES:
		_shape(O, [[.058,.117,.056,.163,.195*s],[.292,.132,.071,.169,.214*s],[.539,.154,.074,.153,.223*s],[.589,.119,.054,.11,.206*s]],canvas if early else Color("403939"),8)
		_tube(Vector3(s*.084,.032,.218),Vector3(s*.084,.566,.212),.018,.021,LEATHER,5)
		_curve([Vector3(.079*s,.03,.234),Vector3(.08*s,.367,.249),Vector3(.127*s,.58,.212)],[.006,.007,.005],BRASS,5,.6)
		_shape(O,[[.325,.007,.01,.252,.087*s],[.51,.059,.021,.251,.147*s],[.593,.067,.016,.18,.185*s]],LEATHER if not early else Color("614039"),5)
		if early:
			# Welts and recessed seams keep the old jacket plain and worn,
			# distinct from the badge-covered bonus outfit.
			var lining := Color("372829")
			var worn := Color("674f43")
			_curve([Vector3(.119*s,.136,.208),Vector3(.209*s,.196,.237),Vector3(.28*s,.251,.222)],[.009,.016,.009],lining,7)
			_curve([Vector3(.124*s,.127,.207),Vector3(.209*s,.183,.24),Vector3(.28*s,.239,.225)],[.006,.009,.005],worn,7)
			_curve([Vector3(.131*s,.463,.211),Vector3(.223*s,.462,.241),Vector3(.32*s,.452,.209)],[.004,.007,.003],lining,6)
			_curve([Vector3(.271*s,.081,.193),Vector3(.293*s,.297,.221),Vector3(.299*s,.447,.222)],[.002,.004,.003],worn,6)
			_orb(Vector3(.274*s,.249,.222),Vector3.ONE*.009,BRASS,6,.7)
			for i in 3:
				var y := .11+i*.092
				_orb(Vector3(.113*s,y,.218+.01*i),Vector3(.008,.008,.004),STEEL,6,.68)
			continue
		_block(Vector3(.207*s,.39,.231),Vector3(.153,.149,.039),charcoal,0,Basis(UP,s*.205))
		_block(Vector3(.207*s,.449,.25),Vector3(.158,.04,.027),fold,0,Basis(UP,s*.205))
		_orb(Vector3(.212*s,.438,.264),Vector3.ONE*.013,BRASS,5,.74)
		_block(Vector3(.209*s,.267,.239),Vector3(.13,.054,.021),SHELL if s>0 else CRIMSON,0,Basis(FRONT,.18))
	if not early:
		_block(Vector3(.223,.509,.248),Vector3(.141,.047,.018),MOSS)
		_tube(Vector3(.176,.339,.269),Vector3(.213,.417,.286),.034,0,FLAME,5,.1,.33)
		_orb(Vector3(-.223,.48,.232),Vector3(.049,.049,.022),MOSS,7)
		_block(Vector3(.012,.335,.263),Vector3(.075,.765,.035),OXIDE,0,Basis(FRONT,.732))
		_block(Vector3(-.117,.481,.29),Vector3(.1,.09,.02),SILVER,.7,Basis(FRONT,.732))
		_block(Vector3(-.117,.481,.303),Vector3(.066,.063,.018),OXIDE,0,Basis(FRONT,.732))
		_block(Vector3(.308,.078,.199),Vector3(.246,.239,.145),OXIDE,0,Basis(UP,.619))
		_block(Vector3(.35,.139,.266),Vector3(.244,.131,.051),LEATHER,0,Basis(UP,.619))
		_block(Vector3(.36,.089,.287),Vector3(.045,.057,.034),BRASS,.82)
		_block(Vector3(.257,.011,.336),Vector3(.064,.129,.012),SHELL,0,Basis(FRONT,.139))
	_tube(UP*.541,UP*.802,.125,.1,skin)
	if early:
		# Overlap the upper edge of the shirt with a proper folded neckline.
		for s: float in SIDES:
			_curve([Vector3(.002*s,.491,.235),Vector3(.055*s,.538,.219),Vector3(.108*s,.61,.169)],[.009,.013,.01],Color("bea67b"),7)
			_curve([Vector3(.013*s,.488,.239),Vector3(.012*s,.436,.241),Vector3(.014*s,.395,.239)],[.004,.005,.001],Color("c1a57b"),6)
			for j in 2:
				var y := .081+j*.062
				_curve([Vector3(.084*s,y,.225),Vector3(.047*s,y+.019,.235),Vector3(-.035*s,y+.034,.229)],[.002,.008,.001],Color("d3bb91"),6)
		_orb(Vector3(.001,.443,.242),Vector3(.008,.008,.004),Color("9b7953"),6)
		_shape(O,[[.503,.002,.001,.232],[.564,.059,.012,.215],[.616,.085,.022,.186],[.634,.093,.031,.147],[.659,.096,.048,.075],[.69,.098,.056,.038]],skin.darkened(.146),10)
		for s: float in SIDES:
			_curve([Vector3(.078*s,.68,.073),Vector3(.057*s,.628,.166),Vector3(.014*s,.59,.215)],[.003,.009,.001],skin.darkened(.148),8)
			_curve([Vector3(.085*s,.61,.192),Vector3(.047*s,.596,.207),Vector3(.004*s,.598,.216)],[.001,.004,.001],skin.darkened(.21),7)
	# A dropped hood behind the neck with gathered panels at each shoulder.
	_shape(O, [[.375,.051,.045,-.269],[.535,.201,.139,-.235],[.632,.234,.157,-.218],[.703,.194,.118,-.181]],charcoal,11)
	_shape(O, [[.613,.189,.145,-.099],[.679,.219,.163,-.102],[.693,.218,.154,-.106]],canvas,12)
	for s: float in SIDES:
		_curve([Vector3(0,.415,-.307),Vector3(.161*s,.54,-.351),Vector3(.221*s,.641,-.261),Vector3(.17*s,.673,-.077)],[.006,.027,.04,.022],fold,7)
		_curve([Vector3(0,.556,-.382),Vector3(.108*s,.559,-.366),Vector3(.187*s,.612,-.306),Vector3(.2*s,.67,-.201)],[.021,.016,.023,.004],Color("302d39"),8)
		_curve([Vector3(0,.637,-.373),Vector3(.13*s,.653,-.341),Vector3(.193*s,.672,-.274),Vector3(.196*s,.673,-.136)],[.019,.023,.022,.007],fold,8)
		_shape(O, [[.532,.085,.083,.036,.32*s],[.579,.164,.194,.018,.291*s],[.647,.157,.165,-.008,.224*s],[.698,.079,.111,-.036,.164*s]],charcoal,10)
		_curve([Vector3(s*.118,.672,.014),Vector3(.136*s,.61,.163),Vector3(.188*s,.569,.191)],[.046,.04,.02],canvas.lightened(.13),7)
		for j in 3:
			_curve([Vector3(s*.168,.58,.204),Vector3(s*(.251+j*.038),.598-j*.014,.162),Vector3(.371*s,.62-j*.027,.063),Vector3(.442*s,.524-j*.05,-.066)],[.009,.022,.031,.003],fold if j!=1 else charcoal,7)
		for j in 7:
			var u := (j+.5)/7.
			var at := Vector3(.184*s*u,.524+.064*u*u,.267-.059*u*u*u)
			var orientation := Basis(UP,.76*s*u*u)*Basis(FRONT,s*u*.55)*Basis(RIGHT,.85 if j%2==0 else -.46)
			var chain := []
			var radius := []
			for k in 9:
				chain.append(at+orientation*Vector3(.022*cos(k*PI*.25),.01*sin(k*PI*.25),0))
				radius.append(.0046)
			_curve(chain,radius,STEEL if j%2==0 else SILVER,5,.86)
		var pin := Vector3(s*.186,.59,.204)
		_orb(pin,Vector3(.035,.034,.024),STEEL,8,.82)
		_orb(pin+FRONT*.015,Vector3(.023,.022,.014),SILVER,8,.9)
		_orb(pin+FRONT*.026,Vector3(.01,.01,.006),MAIL,7,.7)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		_joint("cape"+suffix,"body",Vector3(.135*s,.581,-.218))
		_wing(s,false,charcoal,fold)
		_joint("hem"+suffix,"cape"+suffix,Vector3(s*.088,-.596,-.141))
		_wing(s,true,charcoal,fold)
		_joint("arm"+suffix,"body",Vector3(.351*s,.52,0))
		var bare := early and s<0
		_shape(O,[[-.358,.082,.085],[-.297,.087,.09],[-.196,.104,.111,.01],[-.132,.112,.115,.01],[-.015,.116,.123],[.088,.064,.071]],skin if bare else canvas,10)
		_shape(O, [[-.065,.131,.143],[.033,.142,.146],[.103,.098,.102],[.109,.07,.079]],charcoal,10)
		if bare:
			_joint("fray","arm"+suffix,O)
			# Tear the exposed edge instead of leaving a straight cuff.
			var upper := PackedVector3Array()
			var lower := PackedVector3Array()
			var ripped := PackedVector3Array()
			var rim := PackedVector3Array()
			for j in 20:
				var a := j*TAU/20.
				var p := Vector3(sin(a)*.132,-.057,cos(a)*.145)
				var tip := Vector3(sin(a)*.123,-.128-.024*cos(j*3.5),cos(a)*.126+.006)
				upper.append(p)
				lower.append(tip)
				var fray := p.lerp(tip,.58+.35*sin(j*4.78))
				fray += Vector3(.007*sin(a),-.006,.009*cos(a))
				ripped.append(fray)
				rim.append(Vector3(.14*sin(a),-.034,.145*cos(a)))
				if j in [1,7,9,12,17]:
					_tube(fray,tip-UP*.013,.009,0,canvas,6)
			_connect([lower,upper],SHELL,0,0)
			_connect([ripped,rim],canvas,0,0)
			_joint("sleeve","arm"+suffix,O)
		_shape(O, [[-.291,.112,.119],[-.265,.12,.125],[-.242,.113,.119],[-.193,.127,.136],[-.089,.136,.151],[-.034,.128,.135]],canvas,10)
		for j in 2:
			_orb(Vector3(.006*s,-.265+j*.052,.032),Vector3(.121,.031,.108),canvas.lightened(.065),9,0,0,Basis(FRONT,s*(.28-.43*j)))
		if not early:
			_block(Vector3(s*.124,-.14,.04),Vector3(.018,.093,.123),CRIMSON,0,Basis(UP,.244*s))
			for j in 4:
				_block(Vector3(s*.134,-.174+j*.02,.036),Vector3(.016,.009,.121),SHELL,0,Basis(UP,.244*s))
			_block(Vector3(s*.145,-.122,.068),Vector3(.015,.048,.056),MAIL)
		_tube(UP*-.324,UP*-.278,.122,.123,OXIDE if early else Color("b98454"),10)
		_joint("elbow"+suffix,"arm"+suffix,UP*-.327)
		_shape(O, [[-.314,.06,.061],[-.218,.067,.076],[-.119,.093,.099],[-.081,.098,.1],[.012,.087,.089],[.056,.063,.064]],skin,10)
		if early:
			if bare:
				_joint("bare_hand","elbow"+suffix,O)
				_fist(s,skin,false)
				_grull_bracer(skin)
				_joint("glove","elbow"+suffix,O)
			_shape(O,[[-.279,.079,.08],[-.213,.089,.093],[-.112,.115,.117],[.007,.108,.114],[.06,.089,.09]],canvas,10)
			_tube(UP*-.275,UP*-.236,.086,.092,INK,10)
			_tube(UP*-.346,UP*-.273,.077,.075,charcoal,9)
			_orb(Vector3(.075*s,-.255,.028),Vector3.ONE*.014,BRASS,6,.83)
			if not bare:
				_goblin_pass()
				_joint("support_hand","elbow"+suffix,O)
			_fist(s,skin,true)
			_bar_fingers(s,suffix,skin)
		elif s>0:
			_shape(O,[[-.315,.103,.112],[-.114,.139,.148],[-.055,.132,.133]],MAIL,8,.78)
			_shape(O,[[-.279,.116,.12],[-.151,.147,.152],[-.07,.139,.144]],BRASS,8,.94,.19)
			for y: float in [-.281,-.098]:
				var r := .125 if y<-.2 else .154
				_tube(UP*y,UP*(y+.027),r,r,GOLD,8,.84,.17)
			_curve([Vector3(-.039,-.105,.148),Vector3(.054,-.145,.139),Vector3(.007,-.181,.146),Vector3(.064,-.262,.102)],[.014,.008,.013,.005],GOLD,5,.16,2.07)
		else:
			_tube(UP*-.318,UP*-.244,.091,.1,SHELL,8)
			for j in 3:
				_tube(UP*(-.299+j*.018),UP*(-.291+j*.018),.094,.098,OXIDE,7)
			_tube(Vector3(-.054,-.091,.083),Vector3(-.039,-.197,.105),.024,.014,INK,5)
		if not early:
			var metal_hand := s>0
			var surface := .79 if metal_hand else 0.0
			_orb(UP*-.369,Vector3(.097,.106,.095),BRASS if metal_hand else skin,9,surface)
			for j in 4:
				_orb(Vector3(.012*s,-.306-j*.041,.071),Vector3(.071,.029,.043),GOLD if metal_hand else skin,7,surface)
			_orb(Vector3(-s*.069,-.34,.052),Vector3(.041,.063,.032),BRASS if metal_hand else skin,8,surface,0,Basis(RIGHT,-.62))
			if s<0:
				_joint("weapon","elbowL",UP*-.369)
				_bat()
	if early:
		_joint("spear","hip",O)
		_shuriken_spear()
		_slingshot(skin)
	_joint("head","body",Vector3(0,.729,.057))
	_carl_head(skin)
	if early:
		_joint("desperado","body",O)
		# The side of the neck is a staging choice. Follow the neck taper
		# from above the collar to just under the jaw.
		var axis := Basis(UP,-1.516)*Basis(RIGHT,-.096)
		var p := Vector3(-.108,.735,.006)
		_desperado(p,axis,false)

func _riot_pad(s: float, suffix: String) -> void:
	# Keep the top strap on the thigh as the shin folds for a roll.
	_joint("strap"+suffix,"leg"+suffix,UP*-.4)
	_shape(O,[[.032,.102,.111,.02],[.041,.115,.122,.02],[.083,.119,.128,.019],[.089,.114,.121,.019]],OXIDE,12)
	_shape(O,[[.046,.116,.123,.02],[.073,.119,.128,.019]],Color("694639"),12)
	_joint("pad"+suffix,"shin"+suffix,O)
	_shape(O,[[-.108,.095,.111,-.019],[-.102,.103,.119,-.019],[-.057,.099,.108,-.006],[-.05,.09,.1,-.004]],OXIDE,12)
	_shape(O,[[-.093,.104,.119,-.017],[-.067,.101,.114,-.008]],Color("694639"),12)
	var face := Basis(RIGHT,PI*.5)
	_shape(O,[[.056,.093,.105],[.087,.124,.146],[.124,.122,.144],[.151,.108,.128]],INK,12,.21,0,face)
	_shape(O,[[.117,.119,.14],[.136,.12,.141],[.153,.108,.13],[.165,.097,.116]],Color("5c626c"),12,.82,0,face)
	_shape(O,[[.136,.121,.142],[.143,.116,.137]],STEEL,12,.85,0,face)
	_shape(O,[[.154,.107,.126],[.163,.101,.12],[.179,.066,.087],[.184,.023,.029]],Color("3e4756"),12,.87,0,face)
	for j in 5:
		var a := TAU*j/5
		var p := Vector3(sin(a)*.068,cos(a)*.076,.169)
		_tube(p-FRONT*.011,p+FRONT*.016,.034,.03,INK,7,.61)
		_tube(p+FRONT*.013,Vector3(p.x*1.43,p.y*1.42,.26),.027,0,SILVER,6,.94)
		var stud := Vector3(sin(a+.63)*.101,cos(a+.63)*.12,.154)
		_orb(stud,Vector3(.011,.011,.01),STEEL,6,.81)
	_orb(FRONT*.186,Vector3(.018,.018,.014),STEEL,7,.84)

func _desperado(p: Vector3, plane: Basis, through_fur: bool) -> void:
	# Dagger, crossguard and a single drop. Donut's mark shines as a fleck
	# of gold between strands of tortoiseshell fur.
	var dark := Color("efa331") if through_fur else INK
	var blade := Color("fff8a5") if through_fur else Color("a5907d")
	var red := Color("ffba46") if through_fur else Color("9f1219")
	var glow := .83 if through_fur else .09
	var scale_ink := 1.26 if through_fur else 1.
	var frame := plane.scaled(Vector3.ONE*scale_ink)
	_block(p+frame.y*.019,Vector3(.008,.023,.003)*scale_ink,dark,0,plane,glow)
	_orb(p+frame.y*.031,Vector3(.007,.005,.003)*scale_ink,dark,6,0,glow,plane)
	for side: float in SIDES:
		_curve([p+frame.y*.01,p+frame*Vector3(.014*side,.009,0),p+frame*Vector3(.021*side,.014,-.002)],[.004,.004,.002],dark,5,0,glow)
	_shape(p,[[-.025,0,0],[.007,.011,.003]],dark,6,0,glow,frame)
	_shape(p+frame.z*.002,[[-.019,0,0],[.006,.005,.002]],blade,6,0,glow,frame)
	_shape(p,[[-.037,0,0],[-.033,.004,.003],[-.024,0,0]],red,6,0,glow+.15,frame)

# A membrane spans the fingers of each wing. The irregular scallops between
# their tips read as torn hide even from the top-down camera.
func _wing(s: float, lower: bool, hide: Color, fold: Color) -> void:
	var previous := PackedVector3Array()
	var ink := Vector2.ZERO
	for j in 17:
		var u := j/16.
		var rib := j%4==0
		var trough := sin(PI*(j%4)*.25)
		var a := Vector3(s*lerpf(-.178,.253,u),.049-u*.105,.025+u*.025)
		var b := Vector3(s*lerpf(-.263,.279,u),0,-.019+.028*trough+.029*u)
		var path: PackedVector3Array
		if lower:
			var drop := .599-.181*u-.117*trough-.046*sin(3.*PI*u)
			var tip := Vector3(s*lerpf(-.268,.407,u),-drop,-.201+.072*u+.047*trough)
			path = PackedVector3Array([b+UP*.055,b+Vector3(.026*s*u,-.167,-.057),b.lerp(tip,.64)+Vector3(.032*s*u,-.034,-.012),tip])
		else:
			var end := b+Vector3(.088*s,-.596,-.141)
			path = PackedVector3Array([a,a.lerp(end,.26)+Vector3(.025*s*u,.0,-.062+.028*trough),a.lerp(end,.72)+Vector3(.022*s*u,0,-.038+.021*trough),end-UP*.048])
		if rib:
			_curve(Array(path),[.022,.017,.012,.002] if lower else [.024,.031,.021,.018],fold,7)
		if j>0:
			for k in 3:
				var p := path[k]
				var q := path[k+1]
				var r := previous[k+1]
				var t := previous[k]
				var tone := hide.lerp(fold,.14 if j%4<2 else .39)
				_tri(p,q,r,tone,ink)
				_tri(r,t,p,tone,ink)
				_tri(r,q,p,tone,ink)
				_tri(p,t,r,tone,ink)
		previous = path

func _fist(s: float, skin: Color, glove: bool) -> void:
	# The forearm points down the local -Y axis. Knuckles lead the cross.
	var leather := Color("342a2a") if glove else skin
	_shape(O,[[-.41,.058,.077],[-.385,.075,.088],[-.324,.07,.079],[-.284,.059,.062]],leather,10)
	for j in 4:
		var p := Vector3(s*.016,-.397+j*.005,.063-j*.04)
		_orb(p,Vector3(.052,.037,.026),leather,7)
		_orb(p-Vector3(s*.049,.007,0),Vector3(.039,.032,.023),skin,7)
	_curve([Vector3(-.03*s,-.328,.054),Vector3(-.077*s,-.364,.049),Vector3(-.074*s,-.387,-.009)],[.039,.034,.023],skin,8)

func _grull_bracer(skin: Color) -> void:
	# Anatomical right. Local -Y points along the punch and -X is the
	# back of the hand. Keep the folded fingers clear of the wrist cuff.
	_joint("loose_hand","elbowL",O)
	_shape(O,[[-.394,.048,.083],[-.368,.053,.089],[-.321,.061,.076],[-.277,.059,.061]],skin,10)
	for i in 4:
		var p := Vector3(-.014,-.379+i*.004,.061-i*.041)
		var width := .023-.001*i
		var end := p+Vector3(.065,-.079+.004*i,.006-.005*i)
		_curve([p,p+Vector3(.004,-.051,.002),p+Vector3(.038,-.079,.001),end],[width,width,width*.88,width*.75],skin,7)
		_orb(end,Vector3.ONE*width*.76,skin,7)
	_curve([Vector3(.029,-.322,.039),Vector3(.071,-.364,.065),Vector3(.075,-.405,.043)],[.035,.029,.019],skin,8)
	_joint("bracer","elbowL",O)
	var iron := Color("22242c")
	var raised := Color("363c48")
	var edge := Color("707a86")
	var seam := Color("121219")
	_shape(O,[[-.309,.079,.082],[-.282,.084,.087],[-.247,.084,.092],[-.139,.113,.116],[-.125,.106,.11]],iron,8,.77)
	for y: float in [-.291,-.151]:
		var r := .092 if y<-.2 else .12
		_shape(UP*y,[[-.014,r-.004,r],[0,r,r+.006],[.017,r,r+.006]],raised,8,.85)
		_shape(UP*y,[[.013,r+.001,r+.007],[.019,r-.003,r+.003]],edge,8,.9)
	# Three angular plates overlap the wrist when the fist deploys.
	_joint("gauntlet","elbowL",O)
	_shape(O,[[-.439,.062,.091],[-.408,.094,.12],[-.347,.09,.114],[-.292,.079,.092],[-.273,.078,.084]],seam,8,.68)
	for i in 3:
		var r := .114-i*.006
		var y := -.384+.051*i
		_shape(UP*y,[[-.029,r*.81,r-.003],[-.022,r*.91,r+.009],[.011,r*.91,r+.008],[.028,r*.82,r]],iron,8,.84)
		_shape(UP*y,[[-.028,r*.83,r-.001],[-.021,r*.92,r+.01]],edge,8,.88)
		_shape(Vector3(-.095+i*.005,y,0),[[-.035,0,0],[-.016,.022,r*.81],[.016,.023,r*.75],[.025,.012,r*.56]],raised,4,.9)
	# Squared knuckle shells and a single spike per finger. Bare metal
	# catches dungeon light at the tips, with no runes or gems.
	for i in 4:
		var p := Vector3(-.031,-.416+.004*i,.081-.054*i)
		_shape(p,[[-.042,.051,.033],[-.031,.067,.038],[.008,.065,.038],[.022,.044,.032]],raised,6,.88)
		_shape(p+Vector3(.081,.009,0),[[-.038,.036,.031],[-.022,.045,.034],[.023,.038,.033]],iron,6,.89)
		var base := p+Vector3(-.009,-.038,0)
		var tip := base+Vector3(-.034,-.107+.008*i,(1.5-i)*.018)
		_tube(base+UP*.008,base-UP*.011,.032,.025,edge,6,.86)
		_tube(base,tip,.024,0,SILVER,5,.98,.105)
	_curve([Vector3(.049,-.337,.076),Vector3(.091,-.383,.067),Vector3(.091,-.404,-.012)],[.043,.039,.03],raised,6,.87)
	_tube(Vector3(.092,-.385,.048),Vector3(.092,-.394,.026),.042,.039,iron,6,.92)

func _bar_fingers(s: float, suffix: String, skin: Color) -> void:
	# Cylindrical grip for the gym shaft. The knurling is wider than the
	# chopper controls, so the fingertips need to curl around a larger bore.
	_joint("wrap"+suffix,"elbow"+suffix,UP*-.369)
	var leather := Color("342a2a") if s>0 else skin
	_shape(O,[[-.017,.026,.081,0,.062*s],[.018,.031,.091,0,.063*s],[.054,.041,.085,0,.044*s],[.094,.061,.071,0,.013*s]],leather,10)
	for i in 4:
		var z := .063-.042*i
		var start := Vector3(.037*s,.046,z)
		var knuckle := Vector3(.067*s,.001,z)
		var joint := Vector3(.052*s,-.052,z)
		var tip := Vector3(-.047*s,-.051,z)
		_curve([start,knuckle,joint],[.029,.027,.023],leather,8)
		_curve([joint.lerp(knuckle,.14),Vector3(.001*s,-.071,z),tip],[.023,.022,.019],skin,8)
		_orb(joint,Vector3(.023,.023,.021),skin,8)
		_orb(tip,Vector3.ONE*.018,skin,7)
	_curve([Vector3(-.031*s,.063,.041),Vector3(-.064*s,.031,.064),Vector3(-.075*s,-.014,.052),Vector3(-.064*s,-.043,.022)],[.036,.033,.024,.018],skin,8)

func _slingshot(skin: Color) -> void:
	# A hand-worn Y of dark wood, with pale grain across the split and a
	# wrapped grip. Keep the two band seats wide enough for a clear shot.
	var bark := Color("824228")
	var wood := Color("db8952")
	var sap := Color("ffcf83")
	var cord := Color("873d26")
	_joint("sling","hip",O)
	_shape(O,[[-.151,.028,.031,.018],[-.139,.043,.041,.014],[-.104,.038,.038,.01],[.08,.037,.038],[.116,.051,.042],[.145,.046,.036],[.163,.025,.017]],bark,9)
	_tube(Vector3(0,-.118,.01),UP*.108,.042,.045,Color("382325"),9)
	for y: float in [-.123,-.104,.096]:
		var here := Vector3(0,y,.011 if y<0. else .0)
		_tube(here,here+UP*.012,.045,.044,LEATHER.lightened(.2),9)
	for s: float in SIDES:
		var at := Vector3(.143*s,FORK.y,0.)
		var limb := [UP*.128,Vector3(.071*s,.168,.003),Vector3(.113*s,.218,.004),Vector3(.139*s,.277,0.),at+UP*.034]
		_curve(limb,[.044,.038,.031,.034,.031],wood,9)
		var grain := []
		for p: Vector3 in limb: grain.append(p+Vector3(.023*s,0.,-.009))
		_curve(grain,[.024,.025,.017,.015,.009],bark,7)
		_curve([Vector3(.006*s,.112,.038),Vector3(.047*s,.151,.04),Vector3(.087*s,.188,.034),Vector3(.115*s,.231,.032),Vector3(.128*s,.257,.028)],
				[.003,.009,.007,.004,.001],sap,6)
		_tube(at-UP*.034,at+UP*.027,.039,.041,cord,8)
		for y: float in [-.029,.019]:
			_tube(at+UP*y,at+UP*(y+.009),.042,.041,sap,8)
		_tube(at-FRONT*.033,at+FRONT*.04,.022,.019,BRASS,7,.78)
		_orb(at+FRONT*.04,Vector3(.012,.012,.007),GOLD,6,.76)
	# Band Y spans [0,1]. The rig stretches both ribbons between their
	# individual anchors and the eyelets of the moving leather pouch.
	for s: float in SIDES:
		_joint("bandL" if s<0 else "bandR","sling",FORK+Vector3(.143*s,0.,-.024))
		_shape(O,[[0.,.024,.013],[.16,.022,.01],[.94,.016,.008],[1.,.016,.01]],Color("face55"),6,.05,.32)
		_tube(UP*.918,UP,.015,.017,cord,6)
	_joint("pouch","sling",O)
	_curve([Vector3(-.062,0,.012),Vector3(-.041,0,-.031),Vector3(0,0,-.045),Vector3(.041,0,-.031),Vector3(.062,0,.012)],
			[.015,.022,.024,.022,.015],LEATHER,7)
	_block(Vector3(0.,0.,-.068),Vector3(.026,.048,.055),OXIDE)
	for s: float in SIDES:
		_orb(Vector3(.057*s,0.,.004),Vector3(.012,.017,.014),BRASS,6,.77)
	_joint("stone","pouch",O)
	_shape(O,[[-.044,.016,.023],[-.026,.041,.032],[.009,.046,.044],[.037,.032,.029,-.003,.009],[.043,.012,.013]],Color("aebed0"),6,.07,.14,Basis(FRONT,-.26))
	# Anatomical right. The last three fingers stay curled as the thumb
	# and index finger spring off the leather tab behind the stone.
	_joint("pinch","elbowL",UP*-.369)
	_orb(Vector3(-.004,0.,-.024),Vector3(.059,.082,.079),skin,9)
	for i in 3:
		var y := .011-.035*i
		var z := .069-.009*i
		var end := Vector3(.054,y,-.003)
		_curve([Vector3(-.023,y,.004),Vector3(-.011,y,z),Vector3(.036,y,z-.005),end],
				[.026,.023,.021,.018],skin,8)
		_orb(end,Vector3.ONE*.017,skin,7)
	for s: float in SIDES:
		var base := Vector3(.036*s,.042,-.027 if s>0. else .012)
		_joint("index" if s<0 else "thumb","pinch",base)
		var tip := PINCH+RIGHT*(.029*s)-base
		var mid := Vector3(.061*s,.058,.051)-base
		var last := Vector3(.025+.042*s,.053,.089)-base
		_curve([O,mid,last,tip],[.034 if s>0. else .026,.025,.021,.018],skin,8)
		_orb(tip,Vector3.ONE*.018,skin,7)
		_orb(tip+Vector3(.014*s,.003,-.006),Vector3(.006,.012,.013),skin.lightened(.27),6)

func _shuriken_spear() -> void:
	# The pole's origin is the leading grip. Match the red cutting edges
	# and four black points of the stars mounted on the Speedbump.
	var rim := Color("ff3041")
	var black := Color("142234")
	_tube(UP*-.727,UP*.831,.043,.039,STEEL,10,.81)
	for y: float in [-.726,-.596,.194,.72,.809]:
		_tube(UP*y,UP*(y+.026),.05,.05,SILVER,10,.93)
	for y: float in [-.438,0.]:
		_tube(UP*(y-.109),UP*(y+.109),.057,.057,black,10,.17)
		for i in 4:
			var start := y-.086+i*.049
			_tube(UP*start,UP*(start+.011),.059,.059,MAIL,10,.35)
	_tube(UP*.785,UP*.934,.046,.026,INK,9,.56)
	var hub := UP*.938
	for j in 4:
		var frame := Basis(FRONT,j*PI*.5)
		var a := hub+frame*Vector3(-.061,.054,0)
		var b := hub+frame*Vector3(.054,.061,0)
		var tip := hub+frame*Vector3(.006,.181,0)
		for s: float in SIDES:
			var peak := hub+frame*Vector3(.013,.103,s*.018)
			var lip := a.lerp(peak,.29)
			var center := hub+frame*Vector3(0,.025,.018*s)
			for patch in [[a,tip,lip,rim],[lip,tip,peak,INK],[b,peak,tip,black],[a,lip,center,MAIL],[lip,peak,center,black],[center,peak,b,INK],[hub,a,center,black],[hub,center,b,black]]:
				_tri(patch[0],patch[1],patch[2],patch[3],Vector2(.72,.85 if patch[3]==rim else 0.))
				_tri(patch[0],patch[2],patch[1],patch[3],Vector2(.72,.85 if patch[3]==rim else 0.))
	_tube(hub-FRONT*.029,hub+FRONT*.029,.039,.039,rim,10,.84,.32)
	_tube(hub-FRONT*.033,hub+FRONT*.033,.021,.021,INK,6,.71)
	for j in 4:
		var y := .765+j*.027
		_tube(UP*y,UP*(y+.023),.049,.05,INK if j%2 else MAIL,9,.37)

func _goblin_pass() -> void:
	# Ink shows through clothing, on the inside of the anatomical left sleeve.
	var plane := Basis(UP,-.98)
	var p := plane.z*.107+UP*-.14
	var bone := Color("d9bd89")
	_orb(p,Vector3(.05,.049,.009),bone,10,0,.13,plane)
	for s: float in SIDES:
		_tube(p+plane.x*s*.032,p+plane*Vector3(.073*s,.038,-.017),.019,0,bone,5)
		_orb(p+plane*Vector3(.021*s,.002,.009),Vector3(.014,.014,.005),INK,7,0,0,plane)
		for j in 2:
			_tube(p+plane*Vector3((j+.5)*.015*s,-.024,0),p+plane*Vector3((j+.5)*.016*s,-.06,-.008),.009,.006,bone,5)

func _bat() -> void:
	_shape(O, [[-.221,.055,.055],[-.196,.068,.068],[-.161,.044,.044],[.32,.051,.051],[.754,.098,.098],[1.107,.121,.121],[1.156,.091,.091]],Color("ae6940"),10)
	for j in 10:
		var y := -.131+j*.05
		_tube(UP*y,UP*(y+.037),.054,.055,Color("e8ca96"),8)
	for j in 4:
		var y := .69+j*.121
		var r := .099+.008*j
		for i in 8:
			var a := TAU*i/8
			var b := TAU*(i+1)/8
			_tube(Vector3(r*sin(a),y,r*cos(a)),Vector3(r*sin(b),y+.021,r*cos(b)),.014,.014,STEEL,5,.92)
		for i in 3:
			var a := TAU*i/3+j*.957
			var normal := Vector3(sin(a),0,cos(a))
			_tube(normal*(r-.019)+UP*y, normal*(r+.139)+UP*(y+.03),.038,.0,SILVER,6,.96)

func _carl_head(skin: Color) -> void:
	var hair := Color("301e1d")
	var lock := Color("533528")
	var stubble := Color("976951")
	var shadow := Color("b4795f")
	# Taper the temples into the cheekbones. The jaw has its own beard shadow.
	_shape(O, [[-.012,.085,.088,.074],[.031,.142,.142,.048],[.118,.178,.166,.026],[.15,.18,.176,.017],[.216,.175,.174,.012],[.303,.172,.181],[.367,.124,.138],[.39,.044,.044]],skin,16)
	_shape(O, [[-.027,.081,.084,.088],[.008,.132,.134,.06],[.061,.161,.148,.036],[.114,.175,.137,.017]],stubble,16)
	_orb(Vector3(0,.022,.176),Vector3(.072,.039,.027),Color("ae7759"),12)
	_shape(O, [[.091,.022,.018,.213],[.109,.037,.038,.211],[.129,.029,.041,.207],[.174,.019,.028,.187],[.21,.019,.018,.171],[.233,.009,.009,.151]],skin,12)
	_curve([Vector3(-.077,.044,.179),Vector3(-.028,.057,.201),Vector3(.023,.056,.202),Vector3(.072,.05,.18)],[.002,.006,.006,.002],Color("552927"),6)
	_curve([Vector3(-.032,.025,.199),Vector3(0,.026,.204),Vector3(.031,.025,.198)],[.002,.005,.001],Color("75432f"),7)
	for s: float in SIDES:
		var face := Basis(UP,.402*s)
		_orb(Vector3(.174*s,.134,0),Vector3(.039,.061,.032),skin,9)
		_orb(Vector3(.187*s,.14,.022),Vector3(.017,.036,.012),shadow,9)
		_curve([Vector3(.182*s,.171,.026),Vector3(.194*s,.166,.027),Vector3(.192*s,.144,.035),Vector3(.185*s,.127,.033)],[.006,.007,.005,.002],Color("935b46"),6)
		_orb(Vector3(.026*s,.11,.218),Vector3(.018,.013,.017),shadow,7)
		_orb(Vector3(.025*s,.104,.229),Vector3(.011,.006,.008),OXIDE,7)
		_curve([Vector3(.002*s,.082,.197),Vector3(.022*s,.08,.199),Vector3(.05*s,.074,.19),Vector3(.069*s,.065,.183),Vector3(.081*s,.047,.173)],[.003,.009,.01,.009,.003],stubble,8)
		_curve([Vector3(.041*s,.14,.19),Vector3(.083*s,.135,.171),Vector3(.136*s,.149,.133)],[.003,.005,.001],shadow,5)
		_curve([Vector3(.169*s,.231,.041),Vector3(.165*s,.141,.073),Vector3(.152*s,.081,.086),Vector3(.122*s,.042,.116)],[.023,.015,.01,.001],stubble,8)
		# Short broken marks taper out toward the cheekbones.
		for j in 18:
			var a := .56+j*.049
			var f := .13+.54*absf(sin(j*1.93+1.81))
			var low := Vector3(s*.13*sin(a),.008,.06+.132*cos(a))
			var high := Vector3(s*.16*sin(a),.061,.036+.147*cos(a))
			var p := low.lerp(high,f)
			_curve([p.lerp(low,.18),p,p.lerp(high,.24)],[0,.0019,0],Color("80543d"),4)
		_orb(Vector3(.076*s,.174,.17),Vector3(.059,.026,.014),shadow,10,0,0,face)
		_curve([Vector3(.021*s,.19,.192),Vector3(.041*s,.188,.198),Vector3(.083*s,.201,.18),Vector3(.105*s,.204,.166),Vector3(.142*s,.19,.124)],[.005,.014,.015,.012,.002],hair,8)
		_tube(Vector3(.019*s,.194,.193),Vector3(.023*s,.226,.182),.004,.001,shadow,5)
		# Distinct sideburns and swept locks follow the skull, clear of the ears.
		for j in 4:
			_curve([Vector3(.133*s,.297+j*.017,.075),Vector3(.174*s,.232+j*.027,.022-j*.019),Vector3(.165*s,.144+j*.021,.053-j*.045)],[.035,.03,.002],hair if j%2 else lock,6)
	_curve([Vector3(.076,.215,.169),Vector3(.101,.243,.15),Vector3(.121,.273,.127)],[.001,.003,.001],shadow,5)
	_curve([Vector3(-.082,.232,.161),Vector3(-.033,.228,.18),Vector3(.028,.229,.18),Vector3(.077,.235,.161)],[0,.0018,.0017,0],shadow,5)
	_shape(O, [[.065,.121,.084,-.09],[.168,.176,.161,-.052],[.302,.191,.191,-.017],[.392,.144,.151,-.018],[.419,.06,.062]],hair,14)
	# Closely cropped nape with irregular ends, then longer locks sweeping
	# forward and to one side from a part above the left temple.
	for j in range(-8,9):
		var a := j*.153
		var radial := Vector3(sin(a),0,-cos(a))
		var base := UP*(.323-.031*absf(a))+radial*.147
		var mid := UP*(.212+.031*sin(j*2.9))+radial*.178-FRONT*.021
		var end := UP*(.067+.039*absf(a)+.024*sin(j*3.71))+radial*.129-FRONT*.05
		var sweep := Vector3(cos(a),0,sin(a))
		_curve([base-sweep*.064,mid-sweep*.039,mid.lerp(end,.63)+radial*.022,end+sweep*.037],[.029,.023,.018,0],hair.lerp(lock,.14+.21*absf(sin(j*1.62))),8)
	for j in 10:
		var x := j*.032-.143
		var y := .384-absf(x)*.37+.009*sin(j*1.5)
		var root_lock := Vector3(.056+x*.54,y-.031,-.105)
		var crest := Vector3(x+.042,y+.013,.016)
		var bend := Vector3(x-.002,y+.001,.106-absf(x)*.17)
		var fall := Vector3(x-.052,y-.04,.185-absf(x-.047)*.42)
		var tip := Vector3(x-.072,y-.089-.026*cos(j*2.47),.212-absf(x-.067)*.42)
		if j>=8:
			crest.x-=.061
			bend.x-=.014
			fall.x+=.067
			tip.x+=.093
			tip.z-=.052
		var color := hair.lerp(lock,.69 if j%3 else .18)
		_curve([root_lock,crest,bend,fall,tip],[.041,.046,.041,.024,0],color,9)
		_curve([crest+UP*.042,bend+Vector3(-.009,.032,.014),fall+Vector3(-.007,.013,.02),tip],[.004,.008,.005,0],color.lightened(.103),6)
		_curve([root_lock-UP*.084,root_lock,root_lock+Vector3(-.041,.034,-.029),root_lock+Vector3(-.112,.031+.027*cos(j*2.4),-.055)],[.056,.047,.025,0],hair if j%2 else lock,7)
		if j%2:
			_curve([bend-UP*.05,crest+UP*.027,root_lock+UP*.052,root_lock+Vector3(-.093,.072+.024*sin(j*4.1),-.049)],[.025,.032,.023,0],color,7)
	_joint("eyes","head",UP*.166)
	for s: float in SIDES:
		var face := Basis(UP,.402*s)
		var center := Vector3(.075*s,0,.181)
		_orb(center,Vector3(.044,.014,.01),Color("dec6ae"),10,0,.045,face)
		_orb(center+Vector3(-.002*s,0,.009),Vector3(.016,.015,.006),Color("60432f"),10,0,0,face)
		_orb(center+Vector3(-.002*s,.001,.013),Vector3(.011,.012,.004),INK,10,0,0,face)
		_orb(center+Vector3(-.006,.005,.017),Vector3.ONE*.0038,Color.WHITE,6,0,.54)
		_curve([Vector3(.034*s,.005,.2),Vector3(.077*s,.014,.186),Vector3(.126*s,.011,.154)],[.002,.006,.002],hair,6)
	_joint("lip","head",Vector3(0,.046,.198))
	_orb(O,Vector3(.045,.009,.008),Color("b16b56"),9)
	_joint("mouth","head",Vector3(0,.056,.204))
	_shape(O,[[-.029,.018,.005],[-.022,.039,.007],[-.007,.046,.007],[0,.029,.005]],Color("411f1c"),9)
	_orb(Vector3(0,-.007,.005),Vector3(.036,.005,.004),Color("dbc3a9"),9)

func _humanoid() -> void:
	var guide := kind == "guide"
	var boss := kind == "boss"
	var heavy := boss or kind == "brute"
	var skin := Color("965338")
	if not guide:
		skin = Color("844037") if boss else (Color("71904b") if not heavy else Color("7c8846"))
	var cloth := Color("533e84") if guide else CRIMSON
	var boot := OXIDE if guide else INK
	var hip := .94 if guide else .79
	var thigh := .39 if guide else .32
	var waist := .216 if guide else (.35 if heavy else .27)
	var chest := .29 if guide else (.52 if heavy else .37)
	var shoulder := chest + (.044 if guide else .034)
	var breadth := chest*.66
	_joint("hip","",UP*hip)
	_orb(O, Vector3(waist,.19,waist*.8), INK)
	for s: float in SIDES:
		var suffix := "L" if s < 0 else "R"
		var width := .105 if guide else (.175 if heavy else .13)
		_joint("leg"+suffix,"hip",Vector3(s*waist*.59,0,0))
		_shape(O, [[-thigh-.045,width*.73,width*.8,.03],[-thigh*.64,width*.96,width,.014],[-.08,width*1.15,width*1.22],[.045,width,width]], MAIL if guide else OXIDE)
		_tube(UP*-.19,UP*-.14,width*1.12,width*1.18,LEATHER,8)
		_block(Vector3(s*width,-.16,.035), Vector3(.02,.06,.068), BRASS,.84)
		_joint("shin"+suffix,"leg"+suffix,Vector3(0,-thigh,.035))
		var shin := hip-thigh
		_shape(O, [[-shin+.079,width*.85,width,-.012],[-shin*.72,width*.8,width*.97,-.02],[-.105,width*1.15,width*1.2,-.02],[.01,width*.96,width*.99]], boot)
		_shape(O, [[-shin+.022,width*1.19,width*1.74,.056],[-shin+.091,width*1.2,width*1.8,.056],[-shin+.161,width*.83,width*.93]], boot, 8)
		_shape(O, [[-shin,width*1.21,width*1.78,.056],[-shin+.038,width*1.22,width*1.8,.056]], INK, 8)
		_tube(UP*-.105,UP*-.056,width*1.23,width*1.18,BRASS, 8,.63)
		if not guide:
			_shape(FRONT*width*.75, [[-shin*.71,width*.72,.04],[-.13,width,.081],[-.049,width,.072]], MAIL, 5, .86)
			_orb(FRONT*width, Vector3(width*1.03,width,.082), BRASS if boss else STEEL, 6,.78)
		if heavy:
			_tube(Vector3(0,0,width),Vector3(0,.05,width+.14),.067,.001,SHELL,6)

	_joint("body","hip",O)
	if guide:
		_shape(O,[[-.85,.46,.4],[-.77,.43,.39],[-.27,.325,.27],[.1,.205,.16]], cloth, 12)
		_shape(O,[[-.85,.464,.404],[-.81,.455,.404]], BRASS,12,.83)
		_shape(O,[[-.72,.18,.04,.351],[.14,.113,.04,.146]], TEAL,5)
	_shape(O, [[-.095,waist*1.22,waist*.91],[.055,waist,waist*.76],[.22,waist*.91,waist*.76],[.41,chest,breadth],[.554,chest*1.02,breadth*.92],[.632,chest*.62,breadth*.66]], cloth if guide else skin, 10)
	if not guide:
		# Layered, flared faulds sit under the belt. Gaps between legs remain open.
		for s: float in SIDES:
			for j in 3:
				_shape(Vector3(s*waist*(.89-j*.09),-.181+j*.067,0), [[-.04,waist*.52,.175],[.064,waist*.39,.14]], MAIL,7,.73)
		if heavy:
			_shape(O, [[-.41,.051,.016,.31,.052],[-.293,.179,.03,.29],[.12,.165,.045,.244]], CRIMSON, 5)
			_shape(O, [[-.32,.048,.016,.332],[-.287,.16,.016,.304],[.026,.10,.016,.284]], Color("611524"), 5)
		_shape(O, [[.171,waist*1.05,waist*.83],[.322,chest,breadth*1.12],[.527,chest*1.04,breadth*1.12],[.58,chest*.93,breadth]], MAIL, 10, .78)
		for j in 3:
			var w := lerpf(waist,chest,.12+j*.18)
			_shape(UP*(.141+.068*j), [[-.025,w*1.02,w*.81],[.057,w,w*.774]], MAIL if j%2==0 else STEEL, 9,.72)
		for s: float in SIDES:
			_tube(Vector3(0,.326,breadth*1.1),Vector3(s*chest*.83,.49,breadth*.76),.024,.036,BRASS,5,.79)
			_tube(Vector3(0,.357,breadth*1.12),Vector3(s*chest*.73,.511,breadth*.88),.009,.021,GOLD,5,.85)
	# Leather belt, metal buckle, traveller's pouch and a wax seal.
	_shape(O, [[.025,waist*1.15,waist*.93],[.131,waist*1.09,waist*.91]], LEATHER, 10)
	_block(Vector3(0,.076,waist*.913),Vector3(.141,.098,.041),GOLD,.92)
	_block(Vector3(.008,.076,waist*.96+.016),Vector3(.091,.057,.023),OXIDE)
	_block(Vector3(waist,.021,waist*.57),Vector3(.124,.175,.132),OXIDE,0,Basis(UP,.39))
	_orb(Vector3(waist+.022,.039,waist*.57+.063),Vector3.ONE*.019,GOLD,6,.9)
	if guide:
		_tube(UP*.49,UP*.737,.125,.092,skin)
		_shape(O, [[.507,.26,.169],[.559,.311,.221,-.02],[.687,.215,.226,-.051]], cloth,10)
		_shape(O, [[.553,.305,.181],[.621,.27,.235,-.01],[.664,.231,.208,-.047]], Color("b27fc3"), 10)
		_gem(Vector3(.048,.548,.209),.066,GOLD)
		for s: float in SIDES:
			_tube(Vector3(s*.054,.538,.198),Vector3(s*.223,.619,.12),.019,.016,GOLD,6,.88)
		# The cape is split into overlapping, individually hinged pennants.
		for s: float in SIDES:
			var suffix := "L" if s < 0 else "R"
			var dx := s*.08
			_joint("cape"+suffix,"body",Vector3(dx,.568,-.184))
			_shape(O, [[-.699,.19,.028,-.13,dx],[-.41,.179,.051,-.092,dx*.64],[-.16,.166,.052,-.062],[0,.168,.058]],cloth,6)
			_shape(O, [[-.665,.062,.019,-.149,dx*2.2],[-.3,.062,.023,-.135,dx*1.11],[0,.078,.023,-.049,dx*.67]],TEAL,6)
			_joint("hem"+suffix,"cape"+suffix,Vector3(dx,-.604,-.113))
			_shape(O, [[-.593,.002,.002,-.09,dx],[-.464,.089,.021,-.084,dx*1.44],[-.33,.175,.028,-.055,dx*.59],[0,.202,.04]],cloth,6)
			_shape(O, [[-.588,.005,.005,-.095,dx],[-.357,.034,.013,-.069,dx*2.36],[-.24,.041,.018,-.059,dx*2.13],[0,.046,.023,-.03,dx*1.36]],TEAL,5)
			_tube(Vector3(dx,-.59,-.1),Vector3(dx*2.54,-.326,-.072),.008,.017,BRASS,5,.8)
	elif boss:
		_furnace()
	else:
		_block(Vector3(0,.369,breadth*1.1),Vector3(.133,.57,.055),LEATHER,0,Basis(FRONT,.86))
		_gem(Vector3(-.097,.461,breadth*1.19),.081,CRIMSON)
		if kind == "goblin":
			_barrel(Vector3(0,.413,-.353))
	_arm_pair(shoulder, skin, cloth, heavy)
	_joint("head","body",Vector3(0,.638,.044 if guide else (.254 if boss else .223)))
	if guide:
		_guide_head(skin)
	elif boss:
		_boar()
	else:
		_goblin(skin,heavy)

func _arm_pair(shoulder: float, skin: Color, cloth: Color, heavy: bool) -> void:
	var guide := kind == "guide"
	for s: float in SIDES:
		var suffix := "L" if s < 0 else "R"
		var w := .158 if heavy else .11
		var upper := .408 if heavy else .32
		var lower := .384 if heavy else .331
		_joint("arm"+suffix, "body", Vector3(shoulder*s,.516,0))
		_shape(O,[[-upper-.05,w*.74,w*.78],[-upper*.56,w*1.08,w*1.12],[-.08,w*1.16,w*1.2],[.042,w,w]], cloth if guide else skin)
		_shape(UP*(-upper*.62), [[-.027,w*1.11,w*1.17],[.025,w*1.16,w*1.2]],BRASS,8,.7)
		if guide:
			_shape(O, [[-.217,.154,.149],[-.031,.16,.167],[.121,.081,.078]],cloth,8)
			_shape(O, [[-.225,.157,.152],[-.192,.157,.153]],GOLD,8,.7)
		else:
			var guard := w*(2.02 if s > 0 else 1.47)
			var color := STEEL if s > 0 else MAIL
			_shape(O, [[-.134,guard,guard],[-.091,guard*1.11,guard*1.09],[.077,guard*.89,guard*.96],[guard*.81,guard*.47,guard*.52],[guard*.89,0,0]], color, 8,.88)
			_shape(O, [[-.142,guard*1.06,guard*1.05],[-.101,guard*1.155,guard*1.14]],BRASS,8,.84)
			for j in 6:
				var a := TAU*j/6.0
				_orb(Vector3(sin(a)*guard,-.052,cos(a)*guard),Vector3.ONE*w*.19,GOLD,5,.93)
			if heavy:
				for j in range(-1,2):
					_tube(Vector3(s*.085,.108,j*.123),Vector3(s*.311,.43-absf(j)*.097,j*.233),.084,.0,SHELL)
		_joint("elbow"+suffix, "arm"+suffix, UP*-upper)
		_orb(O,Vector3(w,w,w)*.9,OXIDE)
		_shape(O,[[-lower,w*.71,w*.81],[-lower*.75,w,w],[-.083,w*1.13,w*1.14],[0,w*.87,w*.84]],cloth if guide else LEATHER)
		_shape(O,[[-lower*.84,w*1.04,w*1.07],[-.082,w*1.34,w*1.22]],MAIL,7,.76)
		for y: float in [-.098,-lower*.82]:
			_tube(UP*y, UP*(y+.037), w*1.2,w*1.24, BRASS,8,.88)
		_orb(UP*-lower, Vector3(w*1.13,w*1.21,w*1.29), OXIDE if heavy else skin)
		for j in 3:
			_orb(Vector3(-s*w*.32,-lower+w*(j-1)*.52,w*.809), Vector3(.048,.036,.038), LEATHER if heavy else skin,5)
		if s < 0:
			_joint("weapon","elbowL", UP*-lower)
			match kind:
				"boss": _blade()
				"brute": _mace()
				"goblin": _bomb()
				"guide": _staff()
		elif kind == "goblin":
			_block(Vector3(0,-lower-.279,.031),Vector3(.098,.701,.095),OXIDE)
			_block(Vector3(0,-lower-.56,.071),Vector3(.41,.25,.101),STEEL,.83,Basis(FRONT,.264))

func _blade() -> void:
	_tube(UP*-.319,UP*.368,.046,.046,OXIDE)
	for j in 7:
		_tube(UP*(-.247+j*.081),UP*(-.226+j*.081),.048,.05,BRASS,7,.73)
	_orb(UP*-.325, Vector3(.082,.123,.08),GOLD,6,.74)
	var w := .224
	var b := 1.48
	for s: float in SIDES:
		_curve([UP*.24, Vector3(s*w*1.31,.272,0),Vector3(s*w*1.89,.169,0),Vector3(s*w*2.43,.22,0)],[.081,.054,.048,0],BRASS,6,.88)
		_orb(Vector3(s*w*1.33,.268,0), Vector3.ONE*.057,GOLD,6,.81)
	var edge := FLAME
	_shape(O, [[.264,.079,.041],[.421,w,.071],[.821,w*.92,.064,0,w*.12],[b-.226,w*1.35,.048,0,w*.217],[b,.003,.01,0,-w*.78]],MAIL,6,.87)
	_shape(O, [[.318,.066,.064],[.458,w*.71,.089],[.821,w*.596,.084,0,w*.22],[b-.243,w*.921,.067,0,w*.28],[b-.059,.0,.014,0,-w*.64]],INK,6,.79)
	_shape(O, [[.357,.015,.018,0,-w*.779],[.453,.024,.022,0,-w],[.821,.025,.023,0,-w*.813],[b-.226,.024,.018,0,-w*1.141],[b,.003,.007,0,-w*.78]],edge,5,.4,1.93)
	_shape(O, [[.317,.035,.109],[.561,.022,.085],[b-.312,.0,.077,0,w*.34]],BRASS,5,.53,.19)
	_orb(UP*.263,Vector3(.111,.124,.091), BRASS,6,.87)
	for s: float in SIDES:
		_orb(Vector3(0,.267,s*.09),Vector3(.056,.067,.041),edge,6,0,1.87)
		for j in 4:
			_block(Vector3(.013,.552+j*.124,s*.073),Vector3(.048,.048,.018),edge,.4,Basis(FRONT,.827),1.33)
	for j in 4:
		_tube(Vector3(w,.55+j*.184,0),Vector3(w*1.876,.667+j*.184,0),.072,0,STEEL,5,.85)

func _mace() -> void:
	_tube(UP*-.198,UP*.96,.057,.087,LEATHER)
	_orb(UP*-.197,Vector3.ONE*.092,BRASS,6,.86)
	_shape(O, [[.62,.123,.123],[.712,.237,.237],[1.03,.233,.231],[1.09,.137,.137]],MAIL,7,.8)
	for y: float in [.72,1.01]:
		_tube(UP*y,UP*(y+.052),.245,.239,BRASS,7,.84)
	for j in 7:
		var dir := Vector3(sin(TAU*j/7),0,cos(TAU*j/7))
		_tube(UP*.89+dir*.18,UP*.955+dir*.464,.102,0,STEEL,6,.86)
	_tube(UP*1.046,UP*1.372,.115,0,SILVER,6,.88)

func _bomb() -> void:
	_tube(-UP*.109,UP*.341,.052,.064,LEATHER)
	_orb(UP*.306,Vector3.ONE*.216,MAIL,9,.85)
	_tube(UP*.276,UP*.349,.214,.213,BRASS,9,.81)
	_tube(UP*.481,UP*.551,.087,.078,BRASS,7,.7)
	_curve([UP*.54,UP*.615,Vector3(.084,.663,0)],[.021,.019,.017],INK)
	_orb(Vector3(.084,.674,0),Vector3.ONE*.069,FLAME,6,.13,2.54)
	_orb(Vector3(.084,.687,.026),Vector3.ONE*.04,GOLD,6,0,1.88)

func _barrel(p: Vector3) -> void:
	_shape(p,[[-.42,.219,.219],[0,.268,.268],[.42,.219,.219]],LEATHER,10)
	for y: float in [-.383,-.127,.161,.361]:
		var r := .232 if absf(y)>.2 else .263
		_tube(p+UP*y,p+UP*(y+.052),r,r,STEEL,10,.76)
	for j in 4:
		var loc := p+Vector3(cos(j*PI*.5)*.103,.383,sin(j*PI*.5)*.103)
		_tube(loc,loc+UP*(.152+.05*(j%2)),.068,.062,CRIMSON,7)
		_tube(loc+UP*.149,loc+UP*.229,.019,.008,GOLD,5,0,.78)

func _staff() -> void:
	_tube(UP*-1.16,UP*.95,.033,.046,LEATHER)
	for y: float in [-.928,.33,.77]:
		_tube(UP*y,UP*(y+.098),.056,.051,GOLD,8,.83)
	for s: float in SIDES:
		_curve([UP*.803,Vector3(.192*s,1.036,0),Vector3(.157*s,1.236,0),Vector3(.092*s,1.385,0)],[.036,.048,.029,0],BRASS,7,.79)
	_orb(UP*1.103,Vector3(.122,.167,.122),ICE,6,.22,1.43)

func _guide_head(skin: Color) -> void:
	var hair := Color("8d7e80")
	var highlight := Color("d2c6ac")
	_shape(O, [[.012,.081,.093,.063],[.083,.147,.145,.031],[.18,.184,.168,.024],[.32,.183,.186],[.39,.135,.123],[.433,.022,.025]],skin,12)
	_shape(O, [[.073,.05,.019,.166],[.088,.039,.021,.176],[.095,.014,.018,.181]], Color("8b3c37"),5)
	_shape(O, [[.117,.038,.033,.182],[.141,.022,.041,.189],[.218,.017,.016,.18]],skin,6)
	for s: float in SIDES:
		var face := Basis(UP, s*.356)
		_orb(Vector3(s*.073,.176,.173), Vector3(.042,.017,.012),INK,6,0,0,face)
		_orb(Vector3(s*.071,.175,.182), Vector3(.014,.013,.007),GOLD,6,0,.34,face)
		_tube(Vector3(.035*s,.201,.197),Vector3(.119*s,.222,.155),.013,.016,hair)
		_orb(Vector3(.167*s,.136,.012),Vector3(.042,.059,.039),skin)
		_orb(Vector3(.187*s,.065,.024),Vector3(.024,.056,.026),GOLD,6,.8)
	# Back bun and swept, layered locks keep the hair readable from overhead.
	_shape(O, [[.037,.171,.156,-.076],[.219,.215,.198,-.039],[.322,.22,.224,-.016],[.432,.154,.166,-.015],[.471,.042,.043]],hair,12)
	_orb(Vector3(0,.35,-.215), Vector3(.147,.136,.142),highlight)
	for s: float in SIDES:
		for j in 5:
			_curve([Vector3(-.026,.413,.041),Vector3(s*.142,.392,.064-.042*j),Vector3(s*.218,.308,.06-.04*j),Vector3(s*.208,.146-.013*j,.077-.064*j),Vector3(s*.171,.061-.027*j,.125-.071*j)],[.056,.074,.054,.045,0], highlight.lightened(.04*j) if j%2==0 else hair.lightened(.082),5)
		_curve([Vector3(-.04,.423,.034),Vector3(.091*s,.385,.158),Vector3(.179*s,.301,.169),Vector3(.165*s,.112,.186),Vector3(.20*s,.042,.196)],[.068,.076,.043,.028,0],highlight)
	_curve([Vector3(-.124,.367,-.09),Vector3(-.067,.452,.059),Vector3(.062,.392,.177),Vector3(.122,.308,.209),Vector3(.15,.24,.16)],[.023,.076,.079,.054,0],highlight.lightened(.084),7)
	_curve([Vector3(-.071,.423,.126),Vector3(-.125,.364,.174),Vector3(-.145,.287,.175),Vector3(-.204,.171,.115)],[.042,.078,.032,0],highlight,7)
	_gem(Vector3(0,.287,.205),.041,GOLD)
	for s: float in SIDES:
		_tube(Vector3(.14*s,.255,.151),Vector3(0,.285,.199),.014,.014,BRASS)

func _goblin(skin: Color, heavy: bool) -> void:
	_shape(O, [[-.103,.137,.133,.048],[-.046,.209,.206,.061],[.136,.269,.249],[.285,.21,.208],[.343,.094,.082]],skin,10)
	_orb(Vector3(0,-.027,.198),Vector3(.192,.106,.115),skin)
	_orb(Vector3(0,.002,.263),Vector3(.144,.036,.059),INK)
	for s: float in SIDES:
		var tip := Vector3(.586*s,.349,-.125)
		_shape(O, [[.015,.096,.069,-.01,.195*s],[.172,.161,.061,-.033,.323*s],[.251,.115,.048,-.066,.419*s],[.361,.0,.0,-.12,.56*s]], skin,6)
		_curve([Vector3(.212*s,.105,.03),Vector3(.322*s,.172,.023),tip*.936],[.023,.067,0], Color("955149"),5)
		_orb(Vector3(.369*s,.081,-.042),Vector3(.027,.069,.026),BRASS,6,.75)
		_orb(Vector3(.115*s,.107,.213),Vector3(.086,.066,.054), INK)
		_orb(Vector3(.115*s,.113,.247),Vector3(.055,.032,.037), Color("ff9522"),6,0,1.37,Basis(FRONT,.254*s))
		_tube(Vector3(.021*s,.147,.265),Vector3(.219*s,.201,.167),.035,.064,skin)
		_curve([Vector3(.127*s,-.063,.248),Vector3(.154*s,.021,.318),Vector3(.158*s,.115 if heavy else .071,.269)],[.046,.032,0],SHELL)
	_shape(O, [[.034,.061,.062,.316],[.086,.087,.081,.313],[.159,.039,.091,.234]], skin,7)
	_shape(O, [[.213,.289,.268],[.289,.278,.261],[.386,.202,.186],[.421,.086,.08]],MAIL,9,.84)
	_tube(UP*.194, UP*.246,.301,.295,BRASS,9,.91)
	if heavy:
		for j in 5:
			_tube(Vector3(0,.361,j*.09-.18), Vector3(0,.543,j*.131-.246),.068,0,CRIMSON,6)
	else:
		_tube(Vector3(0,.322,.16),Vector3(0,.322,.3),.107,.109,BRASS,8,.88)
		_orb(Vector3(0,.324,.297),Vector3(.076,.076,.026),GOLD,8,0,1.12)

func _furnace() -> void:
	_orb(Vector3(0,.364,.371),Vector3(.265,.261,.086),INK,10,.86)
	_orb(Vector3(0,.366,.41),Vector3(.229,.219,.062),FLAME,10,0,1.77)
	_orb(Vector3(0,.284,.461),Vector3(.127,.109,.028),GOLD,8,0,1.31)
	for j in range(-2,3):
		_block(Vector3(j*.088,.364,.49-absf(j)*.017),Vector3(.039,.497-absf(j)*.054,.045), MAIL,.7)
	for s: float in SIDES:
		var pipe := Vector3(.328*s,.593,-.289)
		_curve([Vector3(0,.211,-.182),pipe-Vector3(.115*s,.221,.056),pipe,pipe+Vector3(.111*s,.395,-.126)],[.128,.131,.127,.12],MAIL,8,.74)
		var end := pipe+Vector3(.111*s,.395,-.126)
		_tube(end-UP*.081,end,.142,.146,BRASS,8,.92)
		_tube(end,end+UP*.011,.109,.116,INK,8)
		_tube(end+UP*.012,end+UP*.014,.091,.092,FLAME,8,0,1.73)
		for j in 4:
			_tube(Vector3(s*(.184+j*.038),.46,-.18),Vector3(s*(.24+j*.079),.872,-.502),.122,0,CRIMSON,6)

func _boar() -> void:
	var hide := Color("864238")
	var snout := Color("ae594d")
	_shape(O, [[-.141,.144,.176,.117],[.001,.305,.31,.088],[.264,.346,.331],[.402,.25,.236],[.448,.105,.159]], hide,10)
	_orb(Vector3(0,.031,.344),Vector3(.229,.157,.206), hide)
	_orb(Vector3(0,-.053,.364),Vector3(.229,.07,.197), INK)
	_orb(Vector3(0,-.117,.353),Vector3(.212,.081,.184),hide)
	_shape(O, [[-.032,.133,.143,.373],[.053,.181,.163,.398],[.153,.147,.112,.324],[.266,.069,.051,.227]],snout,8)
	_orb(Vector3(0,.08,.526),Vector3(.167,.105,.077),snout)
	for s: float in SIDES:
		_orb(Vector3(s*.071,.085,.582),Vector3(.037,.05,.026),INK,6)
		_tube(Vector3(.238*s,.237,0),Vector3(.526*s,.463,-.112),.126,0,hide)
		_orb(Vector3(.196*s,.171,.276),Vector3(.094,.069,.071),INK)
		_orb(Vector3(.201*s,.164,.312),Vector3(.054,.039,.061),FLAME,6,0,2.42)
		_tube(Vector3(.085*s,.204,.338),Vector3(.328*s,.277,.177),.047,.076,MAIL,6,.8)
		_curve([Vector3(.173*s,-.096,.382),Vector3(.288*s,-.04,.534),Vector3(.356*s,.128,.567),Vector3(.337*s,.285,.541),Vector3(.287*s,.398,.47)],[.083,.081,.056,.029,0],SHELL,7)
		_tube(Vector3(.28*s,-.05,.529),Vector3(.311*s,.016,.546),.084,.08,BRASS,7,.89)
		for j in 4:
			_tube(Vector3(.237*s,.182-j*.067,.125),Vector3(.4*s,.016-j*.105,.254-j*.059),.098,0,HAIR,6)
		for j in 3:
			_tube(Vector3((.033+j*.044)*s,-.085,.528),Vector3((.031+j*.046)*s,-.024,.563),.023,0,SHELL)
		_block(Vector3(.262*s,.151,.119),Vector3(.116,.417,.213),MAIL,.72,Basis(RIGHT,.18))
		_tube(Vector3(.251*s,.393,-.093),Vector3(.489*s,.594,-.201),.109,0,GOLD,6,.8)
	_shape(O, [[.262,.368,.34],[.351,.351,.354],[.45,.216,.285],[.482,.121,.159]],MAIL,10,.83)
	_shape(O, [[.269,.381,.351],[.306,.383,.367]],BRASS,10,.9)
	_gem(Vector3(0,.341,.357),.109,FLAME)
	for j in 6:
		_curve([Vector3(0,.327,.23-j*.095),Vector3(0,.51,.164-j*.101),Vector3(0,.672-absf(j-2)*.018,.064-j*.155)],[.116,.091,0],CRIMSON.lightened(.039*(j%3)),6)

func _mongo() -> void:
	# Juvenile raptor from the inset on Princess Donut's reference sheet.
	var hide := Color("d19053")
	var cream := Color("ffe3b8")
	var band := Color("9d3941")
	var quill := Color("13879c")
	_joint("hip","",UP*.428)
	_joint("body","hip",O)
	_orb(Vector3(0,.018,.029),Vector3(.186,.183,.384),hide,10)
	_orb(Vector3(0,-.039,.128),Vector3(.156,.142,.294),cream)
	for j in 6:
		_tube(Vector3(0,.147,.264-j*.079),Vector3(0,.266-j*.014,.102-j*.086),.072,0,quill if j%2 else band)
	_curve([Vector3(0,.029,.201),Vector3(0,.168,.317),Vector3(0,.32,.36),Vector3(0,.437,.408)],[.154,.119,.107,.113],hide,9)
	_curve([Vector3(0,-.032,.238),Vector3(0,.127,.386),Vector3(0,.346,.431)],[.117,.091,.063],cream,8)
	_tube(Vector3(0,.217,.334),Vector3(0,.271,.353),.137,.136,OXIDE,9)
	_orb(Vector3(0,.196,.469),Vector3(.043,.052,.012),GOLD,8,.84)
	_joint("head","body",Vector3(0,.396,.413))
	_orb(O,Vector3(.173,.164,.194),hide,10)
	_shape(O, [[-.087,.099,.18,.129],[-.052,.129,.218,.142],[.041,.137,.196,.137],[.127,.061,.114,.017]],hide,9)
	_shape(O, [[-.104,.116,.204,.136],[-.082,.124,.219,.137]], INK,10)
	_joint("jaw","head",Vector3(0,-.073,.033))
	_orb(Vector3(0,-.045,.116),Vector3(.119,.044,.193),cream)
	_joint("crest","head",O)
	for s: float in SIDES:
		_orb(Vector3(.125*s,.038,.093),Vector3(.064,.064,.065),INK)
		_orb(Vector3(.152*s,.041,.119),Vector3(.044,.056,.044),GOLD,8,0,.41)
		_orb(Vector3(.178*s,.039,.142),Vector3(.019,.038,.017),INK)
		_orb(Vector3(.064*s,-.024,.31),Vector3(.025,.015,.017),OXIDE)
		_tube(Vector3(.109*s,.113,.148),Vector3(.163*s,.079,-.029),.034,.038,quill)
		for j in 6:
			var a := j*.338
			var base := Vector3(s*.087,.138*cos(a),-.111*sin(a))
			_curve([base,base+Vector3(s*.037,.081-.019*j,-.094),base+Vector3(s*.068,.107-.051*j,-.231)],[.059,.034,0], [quill,FLAME,band][j%3],5)
			_tube(Vector3(s*.109,-.09,.07+j*.04),Vector3(s*.112,-.133,.078+j*.039),.018,0,SHELL,5)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		_joint("leg"+suffix,"hip",Vector3(.139*s,.018,0))
		_orb(Vector3(0,-.069,.04), Vector3(.102,.157,.129),hide,8)
		for j in 3:
			_tube(Vector3(s*.084,-.149+j*.062,.097),Vector3(s*.102,-.117+j*.062,.017),.018,.022,quill,5)
		_curve([Vector3(0,-.017,.032),Vector3(0,-.15,.112),Vector3(0,-.289,-.042),Vector3(0,-.419,.039)],[.086,.068,.052,.029],hide)
		for j in range(-1,2):
			_tube(Vector3(0,-.41,.018),Vector3(j*.069,-.422,.154),.035,.023,hide)
			_tube(Vector3(j*.065,-.416,.144),Vector3(j*.081,-.447,.213),.029,0,INK)
		_curve([Vector3(-.026*s,-.384,.047),Vector3(-.068*s,-.341,.123),Vector3(-.073*s,-.377,.161)],[.024,.017,0],INK)
		_joint("arm"+suffix,"body",Vector3(.139*s,.042,.243))
		_curve([O,Vector3(.074*s,-.113,-.03),Vector3(.041*s,-.163,.117)],[.061,.042,.029],hide)
		for j in range(-1,2):
			_curve([Vector3(.042*s,-.148,.116),Vector3(.037*s+j*.026,-.209,.147),Vector3(.037*s+j*.037,-.233,.164),Vector3(.036*s+j*.036,-.257,.172)],[.021,.018,.013,0],OXIDE,5)
		for j in 3:
			_tube(Vector3(.047*s,-.125,j*.032),Vector3(.096*s,-.211,-.138+j*.045),.039,0,band if j%2 else quill)
	for j in 4:
		_joint("tail"+str(j),"body" if j==0 else "tail"+str(j-1),Vector3(0,.028,-.23) if j==0 else FRONT*-.217)
		var r := .118-.026*j
		_tube(O,FRONT*-.228,r,r-.026,hide)
		for k in 3:
			_tube(Vector3(0,r*.696,-.065*k),Vector3(0,r*.914+.058,-.168-k*.065),r*.39,0,quill if (j+k)%2 else band)
		if j==3:
			for k in range(-2,3):
				_tube(Vector3(0,0,-.096),Vector3(k*.053,.064,-.414+.052*absi(k)),.036,0,band if k%2 else quill)

func _raptor_pose(t: float, speed: float, running: float, inhale: float, ready: float, ext: float) -> void:
	body.rotation = Vector3(-.03*inhale+.173*speed-.219*ready+.51*ext,.113*running,.049*running)
	head.rotation = Vector3(-.093-.064*inhale-.18*speed+.13*ext,-.073*running+.115*sin(t*1.31+phase),.071*sin(t*3.08))
	rig.jaw.rotation.x = .061+.052*inhale+.584*ready+.18*ext
	rig.legL.rotation.x = running*.939+.062
	rig.legR.rotation.x = -running*.939+.062
	rig.armL.rotation.x = -running*.613-.094-ready*.32-ext*.842
	rig.armR.rotation.x = running*.613-.036-ready*.229-ext*.842
	for j in 4:
		var tail: Node3D = rig["tail"+str(j)]
		tail.rotation.y = .199*sin(t*4.1+phase-j*.941)
		tail.rotation.x = .117+.055*inhale-.102*speed-.181*ext

func _cat_anchor(side: float, fore: bool) -> Vector3:
	return Vector3(.122*side,-.048,.227 if fore else -.233)

func _donut_model() -> void:
	# Both outfits share an articulated rig and the unmodified joint meshes.
	# Keep the original builder available for studio capture and fresh builds.
	if _donut_asset == null:
		if not ResourceLoader.exists("res://assets/donut.res"):
			_donut()
			return
		_donut_asset = load("res://assets/donut.res")
	_refined = _donut_asset.get_meta(&"joints" if kind == "donut_early" else &"royal")
	for part in _donut_asset.get_meta(&"rig"):
		_joint(part[0], part[1], part[2])

func _donut() -> void:
	_soft_edges = true
	# Persian companion from the supplied character sheet. Warm tortoiseshell
	# patches extend out past the cheek ruff, making her markings legible at scale.
	var early := kind == "donut_early"
	var snow := Color("f5dfbd")
	var ginger := Color("c98449")
	var black := Color("382b2a")
	var peach := Color("d87762")
	var purple := Color("963ada")
	var plum := Color("662c73")
	var lilac := Color("c2a9e8")
	var charm := SILVER if early else GOLD
	_joint("hip","",UP*.372)
	_joint("body","hip",O)
	_orb(O,Vector3(.219,.223,.384),ginger)
	_orb(Vector3(.037,-.013,-.204),Vector3(.196,.216,.231),black)
	_orb(Vector3(0,-.033,.208),Vector3(.215,.246,.197),snow)
	if not early:
		# Overlapping scales on the crupper. Build each row on a curved section.
		_shape(O, [[-.122,.234,.307,-.152],[.043,.263,.357,-.143],[.184,.192,.312,-.139],[.232,.103,.257,-.128]],plum,12,.49)
		for j in 6:
			for i in range(-4,5):
				var a := i*.407 + (j%2)*.071
				var v := Vector3(.25*sin(a),.24*cos(a),.097-.09*j)
				var tint := lilac if (j+i)%2 else SILVER
				_orb(v,Vector3(.073,.026,.076),tint.darkened(.047*absi(i)),7,.76,0,Basis(FRONT,-a)*Basis(RIGHT,.21))
		for s: float in SIDES:
			_curve([Vector3(s*.232,.08,.117),Vector3(s*.262,-.042,.041),Vector3(s*.264,-.062,-.211),Vector3(s*.246,-.113,-.389)],[.019,.018,.017,.022],plum,7,.63)
			_curve([Vector3(s*.245,.052,.025),Vector3(s*.231,-.125,.011),Vector3(s*.16,-.194,.016)],[.025,.021,.017],plum,7,.32)
			_block(Vector3(.236*s,-.117,.015),Vector3(.018,.056,.069),SILVER,.84)
	_shape(O, [[.042,.229,.203,.195],[.101,.223,.228,.193],[.19,.218,.206,.192]],black,10)
	for s: float in SIDES:
		_curve([Vector3(0,.045,.449),Vector3(.13*s,.047,.411),Vector3(.211*s,.061,.314),Vector3(.22*s,.074,.17)],[.019,.021,.022,.023],Color("63405a") if early else BRASS,7,.49)
		for j in 6:
			var a := .26*j
			_orb(Vector3(.212*s*sin(a),.047+.012*j*.15,.232+.224*cos(a)),Vector3.ONE*.014,SILVER,7,.84,.21)
		for j in 5:
			var p := Vector3(.129*s,.044,.316-.049*j)
			var tone: Color = [snow,snow,ginger,black,ginger][j]
			_curve([p,p+Vector3(.056*s,-.105,.017),p+Vector3(.066*s,-.193-.014*(j%2),-.04)],[.086,.061,0],tone,7)
		for j in 3:
			var p := Vector3(.045*s*j,.035,.365-.011*j)
			_curve([p,p+Vector3(.025*s,-.139,-.019),p+Vector3(.042*s,-.258+.053*j,-.083)],[.074,.053,0],snow,7)
	if early:
		# Curled locks follow the spine and flank before the crupper.
		for j in 6:
			if j==1: _joint("pelt","body",O)
			for i in range(-4,5):
				var a := i*.422+j*.055
				var normal := Vector3(sin(a),cos(a),0)
				var p := normal*(.18-.01*absf(j-2))+FRONT*(.18-j*.085)
				var pigment: Color = [black,ginger,Color("603c2c"),Color("e5aa65")][(11+int(i*.75)+j%2+j/3)%4]
				_curve([p,p+normal*.052-FRONT*.068,p+normal*.071-FRONT*.153-UP*.042],[.073,.062,0],pigment,6)
		_joint("desperado","body",O)
		var plane := Basis(FRONT,.965)*Basis(RIGHT,-PI*.5)*Basis(FRONT,-1.29)
		_desperado(Vector3(-.208,.148,.100),plane,true)
		_joint("crupper","body",O)
		_fae_scale()
	_joint("charm","body",Vector3(0,.047,.455))
	_orb(Vector3(0,-.063,.011),Vector3(.014,.05,.014),charm,8,.79,.18)
	_tube(O,Vector3(0,-.04,.01),.009,.008,charm,6,.84)
	for s: float in SIDES:
		_orb(Vector3(.037*s,-.044,.014),Vector3(.026,.049,.014),charm,8,.78,.26,Basis(FRONT,-s*.814))
		_orb(Vector3(.027*s,-.092,.015),Vector3(.018,.032,.013),charm,8,.78,.24,Basis(FRONT,s*.616))
		_tube(Vector3(.009*s,-.069,.027),Vector3(.051*s,-.026,.027),.004,.002,STEEL if early else BRASS,5,.74)
	_joint("head","body",Vector3(0,.23,.288))
	_orb(O,Vector3(.292,.262,.241),ginger,14)
	_orb(Vector3(-.092,.034,.018),Vector3(.191,.214,.199),black,12)
	for s: float in SIDES:
		var dominant := black if s < 0 else ginger
		for j in 7:
			var p := Vector3(s*(.171+.047*sin(j*.48)),.112-j*.039,.028)
			var tone: Color = [dominant,ginger,black,dominant,ginger,Color("e7ac71"),snow][j]
			var tip := p+Vector3(s*(.122+.025*sin(j*3.)),.036-.017*j,-.036)
			_curve([p,p+Vector3(s*.064,-.031,.029),tip],[.087,.051,0],tone,8)
			# Sweep narrow locks over the broad cheek, following its curve.
			var start := p+Vector3(-.012*s,.009,.112)
			_curve([start,start+Vector3(.045*s,-.036,-.011),tip+Vector3(-.008*s,.003,.058)],[.028,.031,0],tone.lightened(.045),7)
			# Long wisps below the jaw complete the Persian ruff.
			var q := Vector3(s*(.036+j*.029),-.107,.135-.014*j)
			_curve([q,q+Vector3(s*.039,-.073,-.015),q+Vector3(s*.06,-.149+.01*j,-.039)],[.056,.033,0],snow if j<5 else ginger,7)
		for j in 3:
			var p := Vector3(s*(.042+.043*j),.103,.218-.02*j)
			_curve([p,p+Vector3(s*.018,.063,-.053),p+Vector3(s*.042,.122,-.14)],[.002,.023,.03],ginger if (s<0)==(j!=1) else black,6)
		_orb(Vector3(.115*s,.03,.196),Vector3(.079,.077,.033),dominant,12)
		_curve([Vector3(.051*s,.036,.235),Vector3(.112*s,.022,.232),Vector3(.173*s,.037,.213)],[.004,.006,.002],INK,6)
		_curve([Vector3(.044*s,.066,.219),Vector3(.082*s,.101,.211),Vector3(.132*s,.109,.185),Vector3(.201*s,.085,.143),Vector3(.252*s,.117,.092)],[.005,.012,.019,.016,.001],Color("efb975"),7)
		_curve([Vector3(.148*s,-.012,.224),Vector3(.201*s,.013,.183),Vector3(.229*s,.036,.16),Vector3(.303*s,.033,.094)],[.012,.022,.016,0],black,7)
		_curve([Vector3(.151*s,-.041,.206),Vector3(.212*s,-.026,.178),Vector3(.255*s,-.001,.146),Vector3(.316*s,-.006,.077)],[.008,.015,.013,0],Color("efb975"),7)
		if not early:
			var lens := Basis(UP,.314*s)*Basis(FRONT,.225*s)*Basis(RIGHT,-.183)
			var at := Vector3(.122*s,.155,.194)
			_orb(at,Vector3(.127,.074,.029),Color("f19d70"),9,.85,.21,lens)
			_orb(at+lens.z*.018,Vector3(.107,.059,.021),Color("522165"),9,.92,.13,lens)
			_orb(at+lens*Vector3(-.046,.022,.034),Vector3(.029,.012,.008),lilac,6,.4,.57,lens)
			_tube(at+lens.x*.118*s,Vector3(.266*s,.1,.014),.013,.009,BRASS,6,.81)
		_orb(Vector3(s*.079,-.071,.193),Vector3(.112,.085,.072),snow,11)
		_curve([Vector3(s*.013,-.044,.262),Vector3(.075*s,-.069,.268),Vector3(.152*s,-.063,.226)],[.004,.007,.001],Color("bb8056"),5)
		_curve([Vector3(0,-.06,.272),Vector3(.031*s,-.082,.267),Vector3(.098*s,-.104,.256)],[.007,.006,.001],Color("603f38"),5)
		for j in 4:
			var p := Vector3(s*(.071+.018*(j%2)),-.052-j*.014,.264)
			_orb(p,Vector3.ONE*.005,OXIDE,5)
			var end := Vector3(s*(.382-j*.014),-.019-j*.055,.273+.019*j)
			_curve([p,p.lerp(end,.31)+Vector3(0,.012,.021),p.lerp(end,.72)+Vector3(0,.012,.024),end],[.0034,.0026,.0017,.0003],snow,4,0,.19)
	_shape(O, [[-.078,.046,.034,.221],[.007,.053,.031,.224],[.094,.023,.017,.207],[.148,0,0,.174]],Color("df9953"),9)
	_shape(O, [[-.078,.041,.034,.223],[-.023,.048,.029,.23],[.027,.025,.018,.232],[.064,0,0,.211]],snow,8)
	_shape(O, [[-.049,.009,.014,.267],[-.005,.043,.026,.259],[.004,.032,.022,.253]],Color("bc665b"),7)
	_tube(Vector3(0,-.039,.277),Vector3(0,-.068,.273),.005,.006,OXIDE,6)
	for s: float in SIDES:
		_orb(Vector3(s*.021,-.017,.28),Vector3(.008,.005,.006),OXIDE,6)
	if not early:
		_tube(Vector3(-.042,.153,.239),Vector3(.042,.153,.239),.012,.012,GOLD,6,.87)
	# Open filigree, smoky side stones and a purple central drop.
	for j in range(-9,9):
		var a := j*.215
		var b := a+.215
		var v := Vector3(.172*sin(a),.222-.015*absf(a),.171*cos(a))
		var w := Vector3(.172*sin(b),.222-.015*absf(b),.171*cos(b))
		_tube(v,w,.015,.015,BRASS,8,.84)
		_tube(v+UP*.013,w+UP*.013,.01,.01,GOLD,8,.83,.25)
		_orb(v+Vector3(sin(a),.62,cos(a))*.012,Vector3.ONE*.009,SILVER,6,.65,.26)
	for j in range(-2,3):
		var a := j*.526
		var axis := Basis(UP,a)
		var rise := .146-.032*absi(j)
		var jewel := Color("48344c") if early and j!=0 else purple
		var base := axis*Vector3(0,.232-.013*absf(a),.167)
		for s: float in SIDES:
			_curve([base+axis.x*.045*s,base+axis*Vector3(.041*s,rise*.53,.022),base+axis*Vector3(.03*s,rise*.79,.039),base+axis*Vector3(0,rise,.048)],[.011,.008,.007,.006],GOLD,6,.81,.27)
			_curve([base+axis.z*.02,base+axis*Vector3(.031*s,rise*.31,.038),base+axis*Vector3(.024*s,rise*.61,.049),base+axis*Vector3(0,rise*.81,.053)],[.005,.005,.004,.004],BRASS,5,.87,.16)
		_orb(base+axis*Vector3(0,rise,.049),Vector3.ONE*(.016 if j!=0 else .021),SILVER,7,.84,.38)
		_orb(base+axis*Vector3(0,rise*.44,.03),Vector3(.026,rise*.32,.024),jewel,8,.28,.42)
		_orb(base+axis*Vector3(-.007,rise*.54,.05),Vector3.ONE*.008,lilac,6,.19,.63)
		_orb(base+axis.z*.015,Vector3.ONE*.012,SILVER,6,.82,.51)
	_joint("jaw","head",Vector3(0,-.106,.095))
	_orb(Vector3(0,-.03,.057),Vector3(.14,.079,.086),snow,11)
	_joint("mouth","head",Vector3(0,-.073,.253))
	_shape(O,[[-.089,.032,.009,-.027],[-.074,.063,.014,-.015],[-.031,.068,.013],[-.004,.013,.012]],Color("54232b"),10)
	_orb(Vector3(0,-.067,-.003),Vector3(.039,.013,.007),Color("c97871"),10)
	_joint("teeth","head",O)
	_orb(Vector3(0,-.136,.203),Vector3(.098,.066,.043),Color("54232b"),11)
	for side: float in SIDES:
		_tube(Vector3(.061*side,-.117,.237),Vector3(.057*side,-.185,.243),.017,.001,Color("fff3d5"),7)
	_joint("eyes","head",UP*.032)
	for s: float in SIDES:
		var face := Basis(UP,s*.28)
		var p := Vector3(s*.114,0,.213)
		_orb(p-FRONT*.013,Vector3(.076,.071,.037),Color("241719"),12,0,0,face)
		_orb(p,Vector3(.063,.061,.038),Color("b56a21"),14,.1,.18,face)
		_orb(p+Vector3(0,-.009,.012),Vector3(.054,.048,.033),Color("f5b637"),14,.1,.24,face)
		_orb(p+Vector3(-s*.002,.004,.027),Vector3(.032,.05,.026),Color("170e15"),12)
		_orb(p+Vector3(-.012,.024,.05),Vector3.ONE*.011,Color.WHITE,7,0,.67)
		_orb(p+Vector3(.011,.011,.052),Vector3.ONE*.005,Color.WHITE,6,0,.47)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		_joint("ear"+suffix,"head",Vector3(.169*s,.135,.013))
		_shape(O, [[-.044,.107,.08],[.074,.091,.054,.008,.036*s],[.185,.014,.015,-.018,.095*s],[.211,0,0,-.023,.103*s]],black,8)
		_shape(O, [[.002,.073,.021,.071,.029*s],[.069,.056,.023,.051,.047*s],[.17,0,0,-.003,.093*s]],peach,6)
		for i in 3:
			_tube(Vector3(.041*s,.03+i*.021,.079),Vector3((.098+i*.016)*s,.091+i*.009,.064),.012,0,snow,5)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		for j in 2:
			var limb := ("leg" if j==0 else "arm")+suffix
			_joint(limb,"hip",_cat_anchor(s,j==1))
			var pigment := black if (s<0)==(j==0) else ginger
			var bend := 1.0 if j==0 else -1.0
			_shape(O, [[-.259,.058,.058],[-.201,.064,.067,-.036*bend],[-.14,.074,.082,-.021*bend],[-.086,.086,.107,.012*bend],[.01,.111,.137,.029*bend],[.108,.086,.082]],pigment,10)
			_shape(O, [[-.244,.062,.064],[-.207,.067,.074,-.032*bend],[-.173,.071,.072,-.032*bend]],snow,9)
			for k in 3:
				var p := Vector3(s*.066,-.042*k,.042*bend)
				_curve([p,p+Vector3(.029*s,-.048,-.047),p+Vector3(.035*s,-.091,-.088)],[.046,.037,0],ginger if k==1 else black,6)
			if not early:
				if j==1 and s>0:
					_tube(UP*-.24,Vector3(0,-.207,.026),.076,.081,GOLD,10,.86,.19)
					for i in 8:
						_orb(Vector3(.078*sin(i*PI*.25),-.223,.013+.078*cos(i*PI*.25)),Vector3.ONE*.009,SILVER,6,.75,.34)
				if j==0 and s>0:
					for i in 9:
						_orb(Vector3(.073*sin(i*TAU/9),-.211,-.029+.073*cos(i*TAU/9)),Vector3.ONE*.021,LEATHER,7)
			_joint("paw"+limb,limb,UP*-.258)
			_shape(O,[[-.066,.063,.069,.028],[-.046,.079,.093,.022],[-.003,.077,.081,.013],[.038,.052,.052]],snow,10)
			for digit in 4:
				var toe := float(digit)-1.5
				var p := Vector3(.036*toe,-.034,.091-.015*absf(toe))
				_orb(p,Vector3(.026,.031,.041),snow,8)
				_orb(p+Vector3(0,-.026,.009),Vector3(.015,.008,.021),peach,7)
				if not early and j==1:
					_curve([p+FRONT*.029,p+FRONT*.057,p+Vector3(0,-.029,.068)],[.015,.012,0],purple,6,.52,.52)
			# The raised casting paw exposes a three-lobed palm pad.
			_orb(Vector3(0,-.064,.035),Vector3(.028,.006,.024),peach,8)
			for side: float in SIDES:
				_orb(Vector3(.021*side,-.064,.013),Vector3(.019,.006,.019),peach,7)
	_plume(black,ginger)

func _plume(black: Color, ginger: Color) -> void:
	# A dark core bridges the joints. Swept, overlapping guard hairs taper
	# to a loose hook, keeping the lighter patches grouped along the curl.
	var patches := [black,Color("734935"),ginger,Color("e5ae70"),Color("924f2c"),black,Color("5b4340"),FUR,black]
	for j in 4:
		_joint("tail"+str(j),"body" if j==0 else "tail"+str(j-1),Vector3(0,.042,-.336) if j==0 else UP*.208)
		var width: float = [.089,.125,.153,.124][j]
		_orb(UP*.084,Vector3(width,.172,width),[black,Color("864a32"),black,FUR][j],11)
		for i in 9:
			var a := i*TAU/9.+j*.32
			var radial := Vector3(sin(a),0,cos(a))
			var curl := Vector3(cos(a),0,-sin(a))
			var color: Color = patches[(i+2*j)%9]
			if j==3: color = color.lerp(black,.65)
			var p := radial*width*.66-UP*.013
			var q := radial*width*.93+UP*.083+curl*.014
			var r := radial*width*1.01+UP*.182+curl*.037
			var tip := radial*width*(.74+.093*sin(a*4.))+UP*(.291+.055*sin(i*4.1))+curl*.057
			if j==3:
				r += FRONT*.032-radial*.038
				tip = radial*.049+UP*(.237+.057*sin(i*4.1))+FRONT*.126+curl*.025
			_curve([p,q,r,tip],[width*.35,width*.416,width*.248,0],color,7)
			_curve([q+radial*width*.35,r+radial*width*.26,tip+radial*.031],[.014,.018,0],color.lightened(.098),5)

# Coordinates over the hindquarters. Angle zero lies along the spine.
# The short middle section leaves a notch for the base of the moving tail.
func _skirt(angle: float, distance: float, lift := 0.) -> Vector3:
	var side := smoothstep(1.05,1.9,absf(angle))
	var cut := 1.-smoothstep(.17,.92,absf(angle))
	var a := angle*(.959+.039*distance-.061*side*sin(PI*distance))
	var width := .253+.019*distance+.014*sin(PI*distance)-.024*smoothstep(.65,1.,distance)+lift
	var height := .265-.029*distance+lift
	var z := .016 - (.421-.164*cut)*distance
	var drop := .028*distance*distance + side*(.022+.024*sin(PI*distance))
	return Vector3(width*sin(a),height*cos(a)-drop,z)

func _fae_scale() -> void:
	# A rear-only skirt of hammered silver over purple edging. Each tile
	# curls out over the row behind it, with a dark seam and a silver lip.
	const TRIM := Color("663765")
	const UNDER := Color("3d314b")
	const ROWS := 6
	const COLS := 15
	const WIDTH := 3.8 / COLS
	var thread := Vector2(.31,.01)
	for j in ROWS:
		var v := float(j)/ROWS
		var v2 := float(j+1)/ROWS
		for i in COLS:
			var a := (i-COLS*.5)*WIDTH
			var b := a+WIDTH
			var q := _skirt(a,v)
			var w := _skirt(b,v)
			var e := _skirt(b,v2)
			var r := _skirt(a,v2)
			_tri(q,w,e,UNDER,thread)
			_tri(q,e,r,UNDER,thread)
			_tri(q,e,w,UNDER,thread)
			_tri(q,r,e,UNDER,thread)
			var center := (a+b)*.5
			var shade := .08+.37*smoothstep(.41,1.95,absf(center))+.053*sin(i*2.7+j*1.5)
			var paint := Color("d5dfed").lerp(Color("916eae"),shade)
			var boss := _skirt(center,v+.51/ROWS,.018)
			var border := [
				_skirt(a,v,.005),_skirt(b,v,.005),
				_skirt(b,v+.78/ROWS,.010),_skirt(center+.069,v2,.012),
				_skirt(center,v2+.027,.016),_skirt(center-.069,v2,.012),
				_skirt(a,v+.78/ROWS,.010)]
			for k in border.size():
				var left: Vector3 = border[k-1]
				var right: Vector3 = border[k]
				var rim := .89 if k in [3,4,5,6] else .95
				var l := boss.lerp(left,rim)
				var rr := boss.lerp(right,rim)
				_tri(boss,l,rr,paint,Vector2(.73,.084))
				_tri(left,right,rr,UNDER,thread)
				_tri(left,rr,l,UNDER,thread)
	for end: float in [0.,1.]:
		var path := []
		var widths := []
		for i in range(-15,16):
			path.append(_skirt(i*WIDTH*.5,end,.015))
			widths.append(.013)
		_curve(path,widths,TRIM,7,.46)
		for i in range(-7,8,2):
			_orb(_skirt(i*WIDTH,end,.027),Vector3.ONE*.008,SILVER,6,.79,.22)
	for s: float in SIDES:
		var path := []
		var widths := []
		for j in 13:
			path.append(_skirt(1.9*s,j/12.,.014))
			widths.append(.014)
		_curve(path,widths,TRIM,7,.44)
		for j in range(1,12,2):
			_orb(_skirt(1.9*s,j/12.,.027),Vector3.ONE*.008,SILVER,6,.8,.17)
		# Narrow belt and a silver frame buckle. Leave the belly unarmored.
		var start := _skirt(1.9*s,.035,.011)
		var buckle := Vector3(s*.247,-.138,.002)
		_curve([start,buckle,Vector3(s*.188,-.186,.006),Vector3(s*.141,-.196,.009)],[.017,.018,.017,.014],TRIM,7,.3)
		var frame := Basis(FRONT,-.55*s)
		for side: float in SIDES:
			_block(buckle+frame.y*.027*side,Vector3(.016,.009,.058),SILVER,.84,frame)
			_block(buckle+FRONT*.026*side,Vector3(.016,.057,.009),SILVER,.84,frame)
	# Short hinged panels swing clear of the rear legs. The main skirt
	# remains attached to the spine while these follow the stride.
	for s: float in SIDES:
		_joint("flapL" if s<0 else "flapR","crupper",Vector3(.236*s,-.113,-.255))
		var axis := Basis(UP,PI*.5*s)
		_shape(O,[[-.105,.004,.004,.006],[-.071,.077,.009,.01],[-.031,.109,.012],[.041,.102,.012,-.009]],TRIM,10,.38,0,axis)
		for j in 3:
			for i in range(j-2,3-j):
				var p := axis*Vector3(i*.035,-.01-j*.03,.012+j*.005)
				_shape(p,[[-.024,0,0,.004],[-.008,.02,.007],[.018,.021,.003,-.003]],UNDER,6,.44,0,axis)
				var color := SILVER.lerp(Color("8765a5"),.17+.17*absi(i))
				_shape(p+axis.z*.002,[[-.02,0,0,.004],[-.008,.018,.007],[.017,.02,.003,-.003]],color,6,.74,.09,axis)
		for point: Vector3 in [Vector3(-.083,-.048,.012),Vector3(0,-.095,.015),Vector3(.083,-.048,.012)]:
			_orb(axis*point,Vector3.ONE*.006,SILVER,6,.71,.11)

func _blink(t: float, focus: float) -> void:
	var beat := fposmod(t+phase,5.63)
	var closed := 1.-smoothstep(.008,.084,minf(absf(beat-.97),absf(beat-4.39)))
	rig.eyes.scale.y = lerpf(1.-.19*focus,.018,closed)
	rig.eyes.position.z = -.061*closed*closed

func _cat_pose(t: float, speed: float, running: float, inhale: float, ready: float, ext: float) -> void:
	body.position.y = 0.
	rig.jaw.rotation.x = 0.
	rig.mouth.visible = false
	rig.teeth.visible = false
	var cast := ready*.61+ext
	var scan := sin(t*1.39+phase)*(1.-speed)*(1.-ext)
	body.rotation = Vector3(-.03*inhale-.139*ready+.055*ext,.043*running,.053*running-.066*cast)
	head.rotation = Vector3(-.167-.03*inhale-.151*ready+.152*ext,-.091*running+.178*scan,.079*sin(t*1.79+phase)-.071*ready)
	_blink(t,ready)
	rig.charm.rotation = Vector3(-.16-.25*speed-.14*inhale,0,.388*running+.109*sin(4.9*t+phase))
	if rig.has("crupper") and rig.crupper.visible:
		rig.flapL.rotation = Vector3(.124*running,-.041,-.08*speed)
		rig.flapR.rotation = Vector3(-.124*running,.041,.08*speed)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var flick := pow(maxf(0.,cos(2.66*t+phase+s*1.67)),36.)
		rig["ear"+suffix].rotation = Vector3(-.145*speed-.35*cast-.163*flick,.271*scan*s,-s*(.31*flick+.194*ready))
		for j in 2:
			var id := ("leg" if j==0 else "arm")+suffix
			var limb: Node3D = rig[id]
			var paw: Node3D = rig["paw"+id]
			var cycle := stride+s*PI*.5+float(j)*2.63
			var swing := maxf(0,cos(cycle))*speed
			var reach := sin(cycle)*speed
			var pitch := -.49*reach + (.057 if j==0 else -.035)
			var roll := s*.069
			# The right paw sweeps up as she casts. Shift weight to the other three.
			if j==1 and s<0:
				pitch -= ready*1.09+ext*1.53
				roll -= cast*.362
			limb.rotation = Vector3(pitch,0,roll)
			var floor_y := .070-root.position.y
			var contact := floor_y+.088*swing*swing+.011*swing
			if j==1 and s<0:
				contact = lerpf(contact,-.031-.258*limb.basis.y.y,clampf(cast,0,1))
				contact += .033*ready
			var pivot := _cat_anchor(s,j==1)
			pivot.y = clampf(contact+.258*limb.basis.y.y,-.098,.043)
			limb.position = pivot
			paw.basis = limb.basis.transposed()*Basis(RIGHT,.317*swing+(.26*ready-1.46*ext if j==1 and s<0 else 0.))
	for j in 4:
		var tail: Node3D = rig["tail"+str(j)]
		tail.rotation.y = 0.
		tail.rotation.z = .227*sin(t*3.1+phase-j*.84)+[.082,.049,.242,.473][j]
		tail.rotation.x = [-1.04,.33,.532,.816][j]+.058*inhale-.229*speed+.09*ready

# Layer over pose(). The level owns travel and height, with the paws leaving
# the floor at .14, reaching the target at .49 and touching down at .84.
func donut_leap(progress: float, peak: float) -> void:
	if kind != "donut_early" and kind != "donut": return
	var p := clampf(progress,0.,1.)
	if p == 0. or p == 1.: return
	var power := smoothstep(.25,1.8,peak)
	var active := smoothstep(0.,.097,p)-smoothstep(.91,1.,p)
	var coil := smoothstep(0.,.106,p)-smoothstep(.106,.238,p)
	var land := smoothstep(.78,.887,p)-smoothstep(.887,1.,p)
	var spring := smoothstep(.1,.27,p)-smoothstep(.27,.53,p)
	var dive := smoothstep(.48,.72,p)-smoothstep(.72,.87,p)
	var reach := smoothstep(.21,.442,p)-smoothstep(.52,.745,p)
	var flight := smoothstep(.14,.325,p)-smoothstep(.657,.84,p)
	var charge := (.061+.011*power)*coil
	var compress := charge+(.044+.009*power)*land
	var tilt := (.37+.17*power)*(dive*.81-spring)-.036*coil+.076*land
	body.position.y = -compress
	body.rotation = body.rotation*(1.-active)+Vector3(tilt,-.085*reach,.078*reach-.054*dive)
	# Keep the eyes tracking the strike while the shoulders rotate underneath.
	head.rotation = head.rotation*(1.-active)+Vector3(-.133*active-.48*tilt+.14*coil+.085*land,.085*reach,-.094*reach)
	rig.eyes.scale.y = lerpf(rig.eyes.scale.y,1.-.23*reach-.67*land,active)
	rig.eyes.position.z *= 1.-active
	rig.charm.rotation.x = lerpf(rig.charm.rotation.x,-.18+.5*spring+.34*reach-.58*land,active)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var ear: Node3D = rig["ear"+suffix]
		ear.rotation += Vector3(-.58*flight-.26*land,.19*s*flight,-.27*s*flight)
		if rig.has("crupper") and rig.crupper.visible:
			rig["flap"+suffix].rotation += Vector3(.37*spring-.21*dive,0,s*(.19*flight+.11*land))
		for j in 2:
			var fore := j==1
			var id := ("arm" if fore else "leg")+suffix
			var limb: Node3D = rig[id]
			var paw: Node3D = rig["paw"+id]
			# Front feet reach first. The hocks follow through before swinging
			# forward under the belly to absorb the last of the landing.
			var lift := (smoothstep(.109,.251,p)-smoothstep(.67,.829,p)) if fore else (smoothstep(.166,.343,p)-smoothstep(.74,.874,p))
			var load := (-.48 if fore else .59)*coil+(-.56 if fore else .49)*land
			var swing := (-.92-.42*reach-.16*s*reach) if fore else (1.15-.17*s*reach-1.46*dive)
			var planted := limb.position-.258*limb.basis.y
			var pitch := lerpf(limb.rotation.x+load,swing+tilt,lift)
			var spread := s*(.069+.165*lift+.077*land)
			limb.rotation = Vector3(pitch,0,lerpf(limb.rotation.z,spread,active))
			var curl := (-.46*reach+.58*dive) if fore else 1.06-.72*dive
			var uncurl := 1.-smoothstep(.697,.833,p)
			var sole := Basis(RIGHT,curl*lift*uncurl)*Basis(UP,s*(.135*lift+.094*land))
			paw.basis = limb.basis.transposed()*sole
			# Solve backwards from the planted paw until it leaves the floor.
			# In the air the shoulders and hips follow the arch of the spine.
			var stretch := (.062 if fore else -.051)*reach
			var shoulder := body.transform*(_cat_anchor(s,fore)+FRONT*stretch)
			limb.position = (planted+.258*limb.basis.y).lerp(shoulder,lift)
			if not fore: limb.position.y += .024*(smoothstep(.785,.84,p)-smoothstep(.84,.887,p))
	# Unroll the plume from its base. The tip trails the hips into contact.
	for j in 4:
		var tail: Node3D = rig["tail"+str(j)]
		var delay := p-j*.024
		var stream := smoothstep(.082,.314,delay)-smoothstep(.637,.888,delay)
		var flick := smoothstep(.71,.846,delay)-smoothstep(.846,.923,delay)
		var angle := lerpf(tail.rotation.x,[-1.48,-.059,.072,.19][j],stream)
		if j==0: angle -= tilt
		tail.rotation = Vector3(angle+.16*flick,0,lerpf(tail.rotation.z,.138*sin(8.*delay),stream))

func bite(progress: float) -> void:
	if kind!="donut_early": return
	var p := clampf(progress,0.,1.)
	var snap := smoothstep(.56,.84,p)
	var leap := smoothstep(0.,.44,p)
	var reach := .75*leap+.25*sin(PI*p)
	var open := smoothstep(.09,.53,p)-snap
	root.rotation = Vector3(-.42*reach,-.09*leap,-.12*leap)
	body.rotation = Vector3(-.118*reach,.09*leap,.047*snap)
	head.rotation = Vector3(-.174-.18*open+.36*snap,.073*leap,-.174*snap)
	# The party controller supplies the horizontal pursuit. Keep the mouth
	# at the 1.42-unit contact point while the jaw closes.
	var rise := clampf(p/.78,0.,1.)
	var muzzle := root.basis*(body.transform*head.transform*Vector3(0,-.11,.248))
	root.position.y = lerpf(root.position.y,1.42-muzzle.y,rise*(2.-rise))+.087*sin(PI*rise)
	rig.jaw.rotation.x = open*.94
	rig.teeth.visible = open>.23
	rig.eyes.scale.y = .97-.35*leap-.46*snap
	rig.eyes.position.z = -.01*snap
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		rig["arm"+suffix].rotation = Vector3(-1.14*reach-.18*s*leap,0,s*.32*leap)
		rig["pawarm"+suffix].rotation.x = .25*leap+.71*snap
		rig["leg"+suffix].rotation = Vector3(.93*reach,.07*s,.145*s)
		rig["pawleg"+suffix].rotation.x = .63*leap
		rig["ear"+suffix].rotation = Vector3(-.78*leap,.25*s,-.34*s*leap)
	for i in 4:
		rig["tail"+str(i)].rotation = Vector3([-1.51,.032,.067,.21][i],0,.074*sin(i+p*PI))

func injured() -> void:
	if kind!="donut_early": return
	# Rest on the flank with the paws pulled in and just a little breathing.
	var breath := sin(4.1*last_t+phase)
	root.position = UP*.322
	root.rotation = Vector3(-.015,0.,-1.379)
	body.rotation = Vector3(.01*breath,-.002,.013*breath)
	head.rotation = Vector3(.092,-.087,-.149)
	rig.eyes.scale.y = .018
	rig.eyes.position.z = -.061
	rig.charm.rotation = Vector3(.078,.22,.36)
	rig.flapR.rotation = Vector3(0.,-.07,.21)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		rig["ear"+suffix].rotation = Vector3(-.7,.18*s,-.24*s)
		rig["arm"+suffix].position.y = -.049
		rig["arm"+suffix].rotation = Vector3(-.59-.28*s,-.13*s,.317 if s>0 else .027)
		rig["leg"+suffix].position.y = -.043
		rig["leg"+suffix].rotation = Vector3(-.09-.29*s,.18*s,.083 if s>0 else .033)
		rig["pawarm"+suffix].rotation = Vector3(.71,-.063*s,.053)
		rig["pawleg"+suffix].rotation = Vector3(.56,.062*s,-.081)
	for i in 4:
		rig["tail"+str(i)].rotation = Vector3([-1.61,-.37,-.36,-.31][i],[-.16,.132,.04,.02][i],[-.057,.042,.04,.018][i])

func _rat() -> void:
	var pink := Color("9e5858")
	_joint("hip","",UP*.325)
	_joint("body","hip",O)
	_shape(O,[[-.208,.185,.413,.048],[-.119,.271,.489],[.086,.292,.526,-.019],[.229,.225,.399,-.056],[.342,.125,.142,-.103]],FUR,10)
	_orb(Vector3(0,-.103,.154),Vector3(.213,.124,.36),Color("8a6960"))
	for s: float in SIDES:
		for j in 7:
			var p := Vector3(s*.133,.212,.234-j*.072)
			_tube(p,p+Vector3(.057*s,.16-.019*absf(j-3),-.239),.083,0,FUR.lightened(.073*(j%3)),5)
		for j in 3:
			var a := Vector3(s*.238,.139,.116-j*.064)
			_tube(a,a+Vector3(.041*s,-.179,-.125),.018,.006,CRIMSON,5)
	_joint("head","body",Vector3(0,.015,.321))
	_orb(Vector3(0,.052,.066),Vector3(.216,.204,.219),FUR)
	_curve([Vector3(0,.041,.054),Vector3(0,-.034,.257),Vector3(0,-.092,.423)],[.166,.12,.054],FUR.lightened(.098),8)
	_orb(Vector3(0,-.085,.42),Vector3(.069,.054,.068),INK)
	_orb(Vector3(0,-.109,.226),Vector3(.118,.068,.157), INK)
	_joint("jaw","head",Vector3(0,-.109,.166))
	_orb(Vector3(0,-.051,.091),Vector3(.109,.042,.135), FUR.lightened(.164))
	for s: float in SIDES:
		_tube(Vector3(.049*s,-.04,.151),Vector3(.05*s,-.004,.214),.022,0,SHELL,5)
	_joint("face","head",O)
	for s: float in SIDES:
		_orb(Vector3(.193*s,.188,.028),Vector3(.129,.149,.046), FUR)
		_orb(Vector3(.193*s,.188,.054),Vector3(.094,.115,.041), pink)
		_orb(Vector3(.127*s,.056,.218),Vector3.ONE*.061, INK,7)
		_orb(Vector3(.143*s,.058,.244),Vector3.ONE*.041,Color("ff3618"),7,0,1.96)
		_tube(Vector3(.057*s,.089,.252),Vector3(.192*s,.153,.117),.023,.046,FUR,5)
		_tube(Vector3(.036*s,-.101,.352),Vector3(.037*s,-.213,.381),.038,.013,SHELL)
		for j in 3:
			_tube(Vector3(.079*s,-.079,.338),Vector3((.341+j*.043)*s,-.166+.069*j,.28-j*.068),.006,0,SHELL,4)
	for s: float in SIDES:
		var suffix := "L" if s < 0 else "R"
		for i in 2:
			_joint(("leg" if i==0 else "arm")+suffix,"hip",Vector3(s*.194,0,-.216 if i==0 else .251))
			_orb(Vector3(0,-.096,0),Vector3(.122 if i==0 else .091,.151,.141 if i==0 else .103), FUR)
			_tube(Vector3(0,-.139,-.042),Vector3(0,-.301,.03),.067,.042,pink)
			for j in range(-1,2):
				_tube(Vector3(0,-.292,.019),Vector3(.069*j,-.321,.173),.035,.006,pink,5)
	var previous := "body"
	for j in 4:
		var next := "tail"+str(j)
		_joint(next, previous, Vector3(0,-.052,-.45) if j==0 else Vector3(0,0,-.294))
		_tube(O, Vector3(0,0,-.301), .06-.013*j,.047-.013*j,pink,7)
		previous = next

func _ease(p: float, a: float, b: float) -> float:
	return smoothstep(a,b,p)

func pose(t: float, speed_ratio: float, swing: float, hurt: float, dodge: float, dead: float) -> void:
	if hurt != last_hit:
		material.set_shader_parameter("hit", hurt)
		last_hit = hurt
	var dt := clampf(t-last_t,0,.068)
	last_t = t
	var rat := kind=="rat"
	var heavy := kind=="boss" or kind=="brute"
	var carl := kind=="hero" or kind=="carl_early"
	var cat := kind=="donut" or kind=="donut_early"
	var human := carl or kind=="guide"
	var speed := speed_ratio*(1-dead)
	var pace := 22.0 if rat else (8.0 if heavy else 12.4)
	if cat:
		pace = 19.
	elif carl:
		pace = 15.6
	stride = fmod(stride + dt*pace*(.45+speed*.55),TAU)
	var running := sin(stride)*speed
	var inhale := sin(3.9*t + phase)
	var wind := _ease(swing,.0,.27)
	var hit := _ease(swing,.277,.626)
	var recover := _ease(swing,.645,1.0)
	var ready := wind-hit
	var follow := hit-recover
	var ext := _ease(swing,.244,.47)-_ease(swing,.525,.91)
	var arc := follow-ready
	var roll := _ease(dodge,0,1)
	var tuck := sin(roll*PI)
	var dying := _ease(dead,.02,.82)
	var fire := _sling and (dodge<=0. or dodge>=1.) and dead<=0.
	var lift := .026*absf(running)+.021*speed*cos(2*stride+PI)
	var sway := running*.076
	var scale_factor := root.scale.y
	var offset := hip_height + scale_factor*(lift + inhale*.009-.085*tuck-.059*ext)
	if carl:
		offset = lerpf(.886+.005*inhale-.064*running*running-.047*ext,.966,tuck*tuck)
	elif cat:
		offset = hip_height+.005*inhale-.024*ready+.013*running*running-.012*ext
	root.position = UP * lerpf(offset,(.229 if rat else .274)*scale_factor,dying)
	root.rotation = Vector3(roll*TAU-.067*hurt-1.43*dying,0,sway*.34+dying*.387)
	if cat:
		_cat_pose(t,speed,running,inhale,ready,ext)
		return
	if kind=="mongo":
		_raptor_pose(t,speed,running,inhale,ready,ext)
		return
	if rat:
		body.rotation = Vector3(-.121*speed-.33*ready+.235*ext-.153*hurt,sway,.06*inhale)
		head.rotation = Vector3(-.064*inhale-.18*ext-.39*ready,-sway+.112*sin(t*2+phase),0)
		rig.jaw.rotation.x = .069+.045*inhale+.75*(wind-recover)
		rig.legL.rotation.x = running*.89+.15+dying
		rig.legR.rotation.x = -running*.89+.15+dying
		rig.armL.rotation.x = -running*.89-.1-ready*.72
		rig.armR.rotation.x = running*.89-.1-ready*.72
		for j in 4:
			var tail: Node3D = rig["tail"+str(j)]
			tail.rotation.y = sin(t*5+phase-j*1.02)*(.47+.12*speed)
			tail.rotation.x = (-.49 if j==0 else .24)+.055*inhale
		return
	body.rotation = Vector3((.066 if human else .183)+.016*inhale+.152*speed-.183*ready+.28*ext-.211*hurt+.415*tuck, .17*running+.767*arc+.128*(1-speed),-sway-.056*arc)
	if carl:
		_blink(t,clampf(ext+hurt,0,1))
		rig.mouth.visible = false
		rig.lip.position = Vector3(0,.046,.198)
		body.rotation.x -= .068*ext
		if kind=="carl_early":
			body.rotation.y = .127+.172*running-.565*ready+.666*ext+.239*follow
	head.rotation = Vector3(-.07-.051*speed-.034*inhale-.077*ext+.551*tuck-.277*dying, -body.rotation.y*.61+.073*sin(t*1.7+phase),-.035*inhale)
	if carl and tuck>.1:
		# The torso folds forward before the hips pass overhead. Follow the
		# head during inversion to keep the crown just clear of the floor.
		var skull := root.transform*body.transform*head.transform*Vector3(0,.187,.001)
		root.position.y += maxf(0.,.263-skull.y)
		# Lift through the leading knuckles and toes just before inversion.
		root.position.y += .083*smoothstep(.08,.19,roll)*(1.-smoothstep(.29,.51,roll))
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var leg: Node3D = rig["leg"+suffix]
		var shin: Node3D = rig["shin"+suffix]
		var arm: Node3D = rig["arm"+suffix]
		var elbow: Node3D = rig["elbow"+suffix]
		var step := running*s
		var flex := maxf(0,-cos(stride)*s)*speed
		leg.rotation = Vector3(-.152+step*.707-.316*flex+.093*s-.985*tuck+.241*arc*s, .172*s, s*(.15+.113*ext))
		shin.rotation = Vector3(.27+.727*flex+.885*tuck+.152*ext,0,0)
		if carl:
			_carl_step(s,suffix,leg,shin,speed,tuck,dying)
		var arm_z := (.254 if human else .437)+.033*inhale
		if s<0:
			arm.rotation = Vector3(-.286-.314*step-.602*ready-1.34*ext-.529*follow-1.09*tuck,arc*.726, -arm_z-.847*ready-.34*ext-.433*dying)
			elbow.rotation = Vector3(-.831+.206*speed-.921*ready+.422*ext-.228*tuck,0,0)
		else:
			arm.rotation = Vector3(-.119-step*.819-.574*ready+.729*follow-1.01*tuck, .162, arm_z+.441*(wind-recover)+.403*dying)
			elbow.rotation = Vector3(-.579-.28*speed-.449*tuck,0,0)
		if kind=="carl_early" and not fire:
			_box(s,arm,elbow,step,ready,ext,tuck,dying)
		if human:
			var cape: Node3D = rig["cape"+suffix]
			var hem: Node3D = rig["hem"+suffix]
			var wave := sin(t*6+phase+1.672*s)
			cape.rotation = Vector3(.133+.498*speed+.154*ext+.068*wave-.441*tuck-.675*dying,-.126*s-.141*arc,.048*s-.053*running)
			hem.rotation = Vector3(-.132+.172*wave+.107*speed,-.123*s-.112*running,.045*s+.086*wave)
			if carl:
				cape.rotation.x = lerpf(cape.rotation.x,-.64,tuck)
				hem.rotation.x = lerpf(hem.rotation.x,-.66,tuck)
				cape.rotation.z += .057*running
	if kind == "carl_early":
		rig.spear.visible = false
		rig.wrapL.visible = false
		rig.wrapR.visible = fire
		rig.support_hand.visible = not fire
		rig.sling.visible = fire
		rig.pinch.visible = fire
		_right_hand(wind-recover>.01 or tuck>.15)
		_bar_tuck = smoothstep(0.,.42,tuck)
		if fire:
			_fire_sling(swing,running,inhale,hurt)
			return
		if rig.gauntlet.visible:
			# Fast, damped lock into place. No scaling through the forearm.
			var snap := clampf((t-_snap_time)*8.,0.,1.)
			rig.gauntlet.position.y = .055*(1.-smoothstep(0.,.56,snap))-.014*sin(PI*snap)
		return
	if kind == "hero":
		rig.weapon.visible = tuck<.04
	var pitch := .378+.061*inhale+.64*ready-.56*follow+.126*ext+.427*tuck+.277*dying
	var yaw := -.984-.198*running-.402*ready+1.81*follow+.41*ext-.295*dying
	if kind == "guide":
		pitch = 1.558
		yaw = -.535
	if kind == "goblin":
		pitch += .622
	if heavy:
		pitch += .034+.371*ready
	# Aim the weapon independently in chest space while the hilt tracks the hand.
	rig.weapon.basis = (rig.armL.basis*rig.elbowL.basis).inverse()*Basis(UP,yaw)*Basis(RIGHT,PI*.5-pitch)*Basis(UP,-.612)

func _fire_sling(p: float, running: float, inhale: float, hurt: float) -> void:
	# Lift the gloved left hand and anchor the draw below the right eye.
	# The sling clears the stone on the same frame as main.gd's strike.
	var pull := smoothstep(.0,.249,p)
	var aim := pull*(1.-smoothstep(.465,.964,p))
	var loose := smoothstep(.299,SLING_RELEASE,p)
	var kick := smoothstep(SLING_RELEASE,.448,p)*(1.-smoothstep(.46,.69,p))
	var reload := smoothstep(.609,.97,p)
	var recoil := smoothstep(.301,.457,p)*(1.-smoothstep(.477,.834,p))
	var rest := 1.-aim
	var lift := .012*inhale+.048*running
	var turn := -.178-.699*aim+.041*running*rest
	body.rotation = Vector3(.094-.089*aim+.016*inhale-.103*hurt,turn,.017+.012*aim)
	head.rotation = Vector3(-.039+.024*aim-.029*inhale,-turn*.94,-.052*aim)
	var inverse := body.basis.transposed()
	var grip := Vector3(.025,.279+lift,.639).lerp(Vector3(-.161,.52,.81),aim)
	var tilt := Basis(UP,-.07*rest)*Basis(RIGHT,.149*rest)*Basis(FRONT,-.083*rest-.043*aim)
	var hold := Transform3D(tilt,grip)
	grip += Vector3(.013,-.031,.011)*kick
	tilt = tilt*Basis(RIGHT,.325*kick)
	_reach(rig.armR,rig.elbowR,inverse*grip,.369,Vector3(.49,-1.,-.31))
	# Keep the thumb at the top of the handle regardless of the elbow bend.
	var left := _sling_wrist(rig.armR,rig.elbowR,tilt.y)
	var y := left.y.slide(tilt.y).normalized()
	rig.wrapR.basis = left.transposed()*Basis(y.cross(tilt.y),y,tilt.y)
	var anchor: Vector3 = body.basis*(rig.armR.transform*rig.elbowR.transform*(Vector3.DOWN*.369))
	var frame := Transform3D(tilt,anchor)
	hold.origin += anchor-grip
	rig.sling.transform = frame
	var stretch := .133+.398*aim
	var snap := maxf(.0,p-SLING_RELEASE)
	var flutter := .099*sin(54.*snap)*exp(-13.*snap)
	var back := stretch*(1.-loose)+.133*reload-flutter
	rig.pouch.position = FORK-FRONT*back
	rig.stone.visible = p<SLING_RELEASE or p>=.94
	for band: Node3D in [rig.bandL,rig.bandR]:
		var end: Vector3 = rig.pouch.position+Vector3(.057*signf(band.position.x),0.,.004)
		var span := end-band.position
		var width := 1.-.38*clampf(back/.531,0.,1.)
		band.basis = Basis(UP*width,span,UP.cross(span).normalized()*width)
	# The hand continues backward independently when the pouch springs
	# forward. Bring the fingers back together only on the return stroke.
	var fingers := smoothstep(.289,.412,p)*(1.-smoothstep(.739,.968,p))
	var pinch := hold*(FORK-FRONT*(stretch+.078))
	pinch += Vector3(-.14,-.029,-.087)*recoil
	var orientation := Basis(UP,1.22-.47*aim-.164*recoil)*Basis(RIGHT,-.221-.053*aim)*Basis(FRONT,.173*recoil)
	var palm := pinch-orientation*PINCH
	_reach(rig.armL,rig.elbowL,inverse*palm,.369,inverse*Vector3(-.9,-.54+aim*.55,.08))
	var right := _sling_wrist(rig.armL,rig.elbowL,orientation.y)
	rig.pinch.basis = right.transposed()*orientation
	rig.thumb.rotation.y = .264*fingers
	rig.index.rotation.y = -.339*fingers

func _sling_wrist(arm: Node3D, elbow: Node3D, up: Vector3) -> Basis:
	var shoulder := body.basis*arm.basis
	var y := (shoulder*elbow.basis).y
	var z := up.slide(y).normalized()
	var wrist := Basis(y.cross(z),y,z)
	elbow.basis = shoulder.transposed()*wrist
	return wrist

func _carl_step(s: float, suffix: String, thigh: Node3D, shin: Node3D, speed: float, tuck: float, falling: float) -> void:
	var foot: Node3D = rig["foot"+suffix]
	var lift := maxf(0.,cos(stride)*s)*speed
	var z := s*(.31*sin(stride)*speed+.09*(1.-speed))
	var toe_pitch := lift*(.43-.26*sin(stride)*s)
	# Drive each ankle in floor space so torso lean and weight shifts don't
	# drag the supporting foot through the floor. Release the legs for rolls.
	var target := Vector3(s*.203,.068+.185*lift*lift+.178*sin(toe_pitch),z)
	var free := smoothstep(.013,.61,maxf(tuck,falling))
	var folded_thigh := thigh.basis.slerp(Basis(RIGHT,-1.73)*Basis(FRONT,s*.184),tuck)
	var folded_shin := shin.basis.slerp(Basis(RIGHT,2.1),tuck)
	if free<1.:
		_reach(thigh,shin,root.basis.transposed()*(target-root.position),.433,Vector3(.182*s,0,1))
		thigh.basis = thigh.basis.slerp(folded_thigh,free)
		shin.basis = shin.basis.slerp(folded_shin,free)
	var flat := Basis(UP,.164*s)*Basis(RIGHT,toe_pitch)
	foot.basis = ((root.basis*thigh.basis*shin.basis).transposed()*flat).slerp(Basis.IDENTITY,free)

func _box(s: float, arm: Node3D, elbow: Node3D, step: float, ready: float, ext: float, tuck: float, falling: float) -> void:
	# Load the right shoulder, drive the fist along +Z, keep the other hand up.
	var guard := Vector3(.334*s,.369+.079*s+.014*sin(3.9*last_t+phase+s),.391+.069*s-.13*step)
	if s<0:
		if rig.gauntlet.visible or _holding:
			var buzz := sin(32.*last_t)*maxf(.0,1.-(last_t-_snap_time)*5.) if rig.gauntlet.visible else 0.
			guard += Vector3(-.06,.089+.023*buzz,.077)
		guard += Vector3(-.082,-.09,-.175)*ready
		var line := body.basis.transposed()*FRONT
		guard = guard.lerp(arm.position+line*.696,ext)
	else:
		guard += Vector3(-.039,.058,.069)*ready+Vector3(-.093,.038,-.127)*ext
	guard = guard.lerp(Vector3(.226*s,.49,.289),tuck)
	guard = guard.lerp(Vector3(.56*s,-.093,.08),falling)
	_reach(arm,elbow,guard,.387,Vector3(.39*s,-1,-.28))

func _aim_down(direction: Vector3) -> Basis:
	var y := -direction.normalized()
	var z := RIGHT.cross(y).normalized()
	return Basis(y.cross(z),y,z)

# Fit elbows and knees to the actual handlebar and footpeg anchors in chopper.gd.
func _reach(upper: Node3D, lower: Node3D, end: Vector3, tip_length: float, pole: Vector3) -> void:
	var line := end - upper.position
	var reach := lower.position.length()
	# Avoid flipping a straight knee if a hit reaction displaces the hips.
	var dist := clampf(line.length(),absf(reach-tip_length)+.0001,reach+tip_length-.0001)
	line = line.normalized()*dist
	var along := (reach*reach + dist*dist - tip_length*tip_length)/(2*dist)
	var h := sqrt(maxf(0,reach*reach-along*along))
	var bend := line.normalized()*along + pole.slide(line.normalized()).normalized()*h
	var correction := atan2(lower.position.z,-lower.position.y)
	upper.basis = _aim_down(bend)*Basis(RIGHT,correction)
	lower.basis = upper.basis.transposed()*_aim_down(line-bend)

# Call after pose(). Swing is normalized time since wind-up, with the impact
# at .145/.39. Both palms ride the knurled sections of the loaded gym bar.
func hold_bar(swing: float) -> void:
	if kind!="carl_early": return
	var p := clampf(swing,0.,1.)
	var load_up := smoothstep(0.,.15,p)*(1.-smoothstep(.15,.351,p))
	var drive := smoothstep(.142,.408,p)*(1.-smoothstep(.47,.99,p))
	var breath := sin(last_t*3.9+phase)
	var turn := -.12-.481*load_up+1.031*drive
	var twist := Vector3(.144+.062*drive-.051*load_up+.012*breath,turn,-.024+.103*load_up-.069*drive)
	body.rotation = twist.lerp(body.rotation,_bar_tuck)
	head.rotation = Vector3(-.108,-.8*turn,.031*drive).lerp(head.rotation,_bar_tuck)
	var pivot := Vector3(.012-.081*load_up+.057*drive,.196+.245*load_up+.312*drive,.473-.041*load_up+.074*drive)
	var yaw := -.13-.129*load_up+.436*drive
	var cant := .071-.17*load_up+.132*drive
	var axis := (Basis(UP,yaw)*Basis(FRONT,cant)).x
	# Pull in to the chest on a roll so the weight plates clear the floor.
	pivot = pivot.lerp(Vector3(0,.317,.342),_bar_tuck)
	var level_axis := RIGHT.slide(body.global_basis.transposed()*UP).normalized()
	axis = axis.slerp(level_axis,_bar_tuck)
	_grip_pole(pivot-axis*.321,pivot+axis*.321,axis)

func _grip_pole(right: Vector3, left: Vector3, axis: Vector3) -> void:
	if _sling: _stow_sling()
	rig.bare_hand.visible = false
	rig.loose_hand.visible = false
	rig.support_hand.visible = false
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var arm: Node3D = rig["arm"+suffix]
		var elbow: Node3D = rig["elbow"+suffix]
		_reach(arm,elbow,right if s<0 else left,.369,Vector3(.35*s,-1.,-.3))
		# Turn the forearm about its own axis so the thumbs face each other.
		var wrist := arm.basis*elbow.basis
		var digits := (-axis*s).slide(wrist.y).normalized()
		elbow.basis = arm.basis.transposed()*Basis(wrist.y.cross(digits),wrist.y,digits)
		var wrap: Node3D = rig["wrap"+suffix]
		var y := wrist.y.slide(axis).normalized()
		wrap.basis = (arm.basis*elbow.basis).transposed()*Basis(y.cross(-axis*s),y,-axis*s)
		wrap.visible = true

func bar_grip() -> Transform3D:
	var right: Vector3 = rig.elbowL.global_transform*(Vector3.DOWN*.369)
	var left: Vector3 = rig.elbowR.global_transform*(Vector3.DOWN*.369)
	var axis := right.direction_to(left)
	var normal := body.global_basis.z.cross(axis).normalized()
	return Transform3D(Basis(axis,normal,axis.cross(normal)),(left+right)*.5)

# From the rear of the redoubt, brace both feet and thrust through the
# first lattice opening. As with hold_bar, the next pose() releases it.
func thrust_spear(swing: float) -> void:
	if kind!="carl_early": return
	var p := clampf(swing,0.,1.)
	var load_up := smoothstep(0.,.13,p)*(1.-smoothstep(.13,.33,p))
	var drive := smoothstep(.142,.386,p)*(1.-smoothstep(.466,.981,p))
	var lift := drive-.22*load_up
	root.position = Vector3(0.,.606+.092*lift,-.103+.14*lift)
	root.rotation = O
	body.rotation = Vector3(.137-.091*lift,.071-.103*lift,-.024+.064*lift)
	head.rotation = Vector3(-.284-.26*drive,-.361-.123*drive,.032)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var thigh: Node3D = rig["leg"+suffix]
		var shin: Node3D = rig["shin"+suffix]
		var ankle := Vector3(.334*s,.068,.052 if s>0 else -.402)
		_reach(thigh,shin,ankle-root.position,.433,Vector3(s*.44,0.,1.))
		rig["foot"+suffix].basis = (thigh.basis*shin.basis).transposed()*Basis(UP,.271*s)
		rig["cape"+suffix].rotation = Vector3(.521-.236*lift,-.169*s,.052*s)
		rig["hem"+suffix].rotation = Vector3(.225+.097*lift,-.096*s,.072*s)
	var slot := Vector3(-.302,1.166,.546)
	var axis := Vector3(-.47,.76,.448).normalized()
	var right := slot+axis*(-.224+.437*drive-.068*load_up)
	var left := right-axis*.438
	var chest := (root.transform*body.transform).affine_inverse()
	_grip_pole(chest*right,chest*left,chest.basis*axis)
	rig.spear.transform = Transform3D(_axis(axis),right-root.position)
	rig.spear.visible = true

func spear_tip() -> Vector3:
	return rig.spear.global_transform*(UP*1.119)

# The studio host positions each actor on the seat at cushion height.
# The next pose() restores standing legs, face, paw, cape and tail joints.
func interview(time: float, talking: bool) -> void:
	if kind!="carl_early" and kind!="donut_early": return
	if _sling: _stow_sling()
	var beat := time+phase
	var breath := sin(beat*2.84)
	var accent := sin(beat*4.07)*.5+.5
	var voice := clampf(.47+.36*sin(beat*19.1)+.26*sin(beat*28.5)+.15*cos(beat*9.3),0.,1.) if talking else 0.
	rig.mouth.visible = voice>.055
	rig.mouth.scale = Vector3(.87+.13*accent,maxf(.01,voice),1.)
	if kind=="donut_early":
		_sit_cat(beat,breath,accent,voice,talking)
		return
	rig.lip.position += Vector3(0,-.023*voice,.011*voice)
	var gesture := accent if talking else 0.
	root.position = Vector3(0,.158,.34)
	root.rotation = O
	body.rotation = Vector3(-.047+.021*breath+.092*gesture,-.066+.064*gesture,.014*breath)
	head.rotation = Vector3(.033+.051*gesture+.032*voice+.018*breath,.013+.091*sin(beat*1.3) if talking else .156+.149*accent,-.018+.036*breath)
	_right_hand(false)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var thigh: Node3D = rig["leg"+suffix]
		var shin: Node3D = rig["shin"+suffix]
		var arm: Node3D = rig["arm"+suffix]
		var elbow: Node3D = rig["elbow"+suffix]
		# Feet settle on the footrest .346 below the cushion.
		var toe_out := .148*s
		thigh.basis = Basis(UP,toe_out)*Basis(RIGHT,-PI*.5+.014)
		shin.basis = Basis(RIGHT,PI*.5-.138)
		rig["foot"+suffix].basis = (thigh.basis*shin.basis).transposed()*Basis(UP,toe_out)
		var rest := Vector3(.256*s,.227,.324)
		if s<0:
			rest += Vector3(-.192,.24,.203)*gesture
		_reach(arm,elbow,rest,.369,Vector3(.57*s,-1.,-.83))
		if s<0:
			elbow.basis = elbow.basis*Basis(UP,-.71*gesture)
		# Turn the trailing hem under the seat instead of through the couch.
		rig["cape"+suffix].rotation = Vector3(.131,-.055*s,.025*s)
		rig["hem"+suffix].rotation = Vector3(-1.842,-.213*s,.024*s)

func _sit_cat(beat: float, breath: float, accent: float, voice: float, talking: bool) -> void:
	root.position = Vector3(0,.312,-.017)
	root.rotation = O
	body.rotation = Vector3(-.305+.017*breath,.0,.008*breath)
	var glance := -.152+.118*sin(beat*1.4) if talking else -.49+.19*accent
	head.rotation = Vector3(.189+.041*breath+.076*voice,glance,-.087+.106*accent)
	rig.jaw.rotation.x = .595*voice
	rig.charm.rotation = Vector3(-.24,0.,.069*breath)
	rig.flapL.rotation = Vector3(.07,0.,.07)
	rig.flapR.rotation = Vector3(.07,0.,-.07)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		rig["ear"+suffix].rotation = Vector3(-.128*accent,.19*s,-.048*s)
		for id: String in ["leg"+suffix,"arm"+suffix]:
			var limb: Node3D = rig[id]
			var fore := id.begins_with("arm")
			limb.rotation = Vector3(-.163+.056*s if fore else -.947,.122*s,.074*s)
			limb.position.y = .07-root.position.y+.258*limb.basis.y.y
			rig["paw"+id].basis = limb.basis.transposed()*Basis(UP,s*.16)
	# The tail curls around her own flank without entering Carl's seat.
	var parent := body.basis
	for i in 4:
		var segment: Node3D = rig["tail"+str(i)]
		var y: Vector3 = [Vector3(-.86,-.241,.19),Vector3(-.69,.069,.75),Vector3(-.18,.074,.98),Vector3(.24,.038+.042*breath,.84)][i].normalized()
		var x := y.cross(UP).normalized()
		var frame := Basis(x,y,x.cross(y))
		segment.basis = parent.transposed()*frame
		parent = frame

func ride() -> void:
	if kind != "hero" and kind != "carl_early":
		return
	if kind == "carl_early":
		if _sling: _stow_sling()
		_right_hand(true)
	root.position = Vector3(0,.95,-.22)
	root.rotation = O
	body.rotation = Vector3(.294,0,0)
	head.rotation = Vector3(-.234,0,0)
	for s: float in SIDES:
		var suffix := "L" if s<0 else "R"
		var peg := Vector3(.448*s,.395,.313) - root.position
		var grip := Vector3(.541*s,1.46,.43) - root.position
		var leg: Node3D = rig["leg"+suffix]
		var shin: Node3D = rig["shin"+suffix]
		_reach(leg,shin,peg+UP*.066-Basis(UP,.12*s)*FRONT*.083,.433,Vector3(1.*s,.54,.091))
		rig["foot"+suffix].basis = (leg.basis*shin.basis).transposed()*Basis(UP,.12*s)
		_reach(rig["arm"+suffix],rig["elbow"+suffix],body.basis.transposed()*grip,.369,Vector3(.45*s,-1,0))
		rig["cape"+suffix].rotation.x = 1.014
		rig["hem"+suffix].rotation.x = -.179
	if kind == "hero":
		rig.weapon.visible = false
