extends RefCounted
## Mounted patrol. The caller owns movement, facing, combat and contact shadows.
## All of the tack, including the rider, comes off in the unseated state.

const Dingo := preload("res://scripts/scavengers.gd")
const SCALE := 1.15
const GRIP := Vector3(.389,1.025,.15)
static var _rider_mesh: ArrayMesh
static var _lance_mesh: ArrayMesh
static var _shader: Shader
var _body: Node3D
var _dog: Dingo
var _saddle: Node3D
var _lance: MeshInstance3D
var _paint: ShaderMaterial

func build(parent: Node3D) -> Node3D:
	if is_instance_valid(_body): return _body
	_body = Node3D.new()
	_body.name = "Outrider"
	parent.add_child(_body)
	_dog = Dingo.new()
	_dog.name = "Danger Dingo"
	_body.add_child(_dog)
	_dog.setup("dingo")
	_dog.scale = Vector3.ONE*SCALE
	if not _shader:
		_shader = Shader.new()
		_shader.code = PAINT
		var sculpt := Sculpt.new()
		_rider_mesh = sculpt.rider_mesh()
		_lance_mesh = sculpt.lance_mesh()
		sculpt.free()
	_paint = ShaderMaterial.new()
	_paint.shader = _shader
	_saddle = _part("Kobold Rider",_rider_mesh,_dog)
	_lance = _part("Lance",_lance_mesh,_saddle)
	_lance.position = GRIP
	pose(0.,false,0.,true)
	return _body

func _part(label: String, mesh: ArrayMesh, parent: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	parent.add_child(part)
	part.mesh = mesh
	part.material_override = _paint
	part.extra_cull_margin = .16
	return part

func pose(time: float, running: bool, windup: float, mounted: bool) -> void:
	var tension := clampf(windup,0.,1.)
	_dog.pose(time,float(running),.35*tension,0.,0.,0.)
	_saddle.visible = mounted
	if not mounted: return
	# Follow the torso vertex displacement in Scavengers.COAT. The trot has a
	# different phase for each animal, including the two on the same patrol.
	var gait: Vector4 = _dog._mat.get_shader_parameter("gait")
	var brace := smoothstep(0.,1.,tension)
	_saddle.position = Vector3(.031*gait.x,.017*gait.z+.032*absf(gait.x)-.093*brace,-.117*brace)
	var pitch := lerpf(.67,1.665,brace) + .045*gait.y*(1.-brace)
	# Carry the spear outboard to keep the face visible from the front.
	_lance.basis = Basis(Vector3.BACK,-.25*(1.-brace))*Basis(Vector3.RIGHT,pitch)
	_paint.set_shader_parameter("brace",brace)
	_paint.set_shader_parameter("flutter",sin(time*8.1)*.042+gait.x*.091)

const PAINT := """
shader_type spatial;
uniform float brace;
uniform float flutter;
void vertex() {
	// Free ends of the scarf and lance ribbons.
	VERTEX.x += mod(UV.x,2.)*UV.y*UV.y*flutter;
	// Lean the chest into the charge while keeping both hands at their grips.
	if (UV.x<1.5) {
		float a = .19*brace*smoothstep(1.025,1.17,VERTEX.y);
		mat2 lean = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 pivot = vec2(1.025,.15);
		VERTEX.yz = lean*(VERTEX.yz-pivot)+pivot;
		NORMAL.yz = lean*NORMAL.yz;
	}
}
void fragment() {
	vec3 dye = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) dye = pow(dye,vec3(2.2));
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.6);
	ALBEDO = dye;
	ROUGHNESS = .83-.53*UV2.x;
	METALLIC = .38*UV2.x;
	EMISSION = dye*(.085+UV2.y)+rim*vec3(.13,.21,.25)
		+ vec3(.88,.155,.012)*brace*(.17+UV2.y*2.2);
}
"""

class Sculpt extends "res://scripts/mob_mesh.gd":
	const INK := Color("201b2d")
	const OXIDE := Color("17404a")
	const HIDE := Color("278686")
	const SCALE_EDGE := Color("8ad8bc")
	const BONE := Color("ffe5b9")
	const OCHRE := Color("b4612b")
	const BRASS := Color("ffbf53")
	const LEATHER := Color("583040")
	const LEG_PAD := Color("631d35")
	const RED := Color("b71c41")
	const POPPY := Color("ff5734")
	const STEEL := Color("8698b0")

	func rider_mesh() -> ArrayMesh:
		_begin_mesh()
		# Quilted saddle, rolled cantle and a striped tail curling over the rump.
		_part(0)
		_sweep([Vector3(0,.63,-.32),Vector3(0,.67,-.24),Vector3(0,.675,.08),Vector3(0,.64,.19)],
			[Vector2(.18,.108),Vector2(.205,.1),Vector2(.22,.091),Vector2(.193,.099)],
			[BRASS,LEATHER,LEG_PAD,BRASS],12)
		_sweep([Vector3(0,.8,-.12),Vector3(-.04,.8,-.3),Vector3(-.15,.765,-.45),
				Vector3(-.25,.65,-.57),Vector3(-.315,.555,-.67),Vector3(-.35,.54,-.79),Vector3(-.36,.595,-.87)],
			[.094,.082,.076,.067,.044,.032,.002],[OXIDE,HIDE,OXIDE,SCALE_EDGE,HIDE,OXIDE,SCALE_EDGE],9)
		# A deep breastplate leaving the teal upper arms and thighs exposed.
		_part(0,.52)
		_sweep([Vector3(0,.72,-.073),Vector3(0,.84,-.066),Vector3(0,.895,-.061),
				Vector3(0,1.01,-.042),Vector3(0,1.136,-.015),Vector3(0,1.19,-.012)],
			[.097,Vector2(.148,.116),Vector2(.14,.122),Vector2(.178,.14),Vector2(.199,.131),.115],
			[INK,LEATHER,BRASS,OXIDE,STEEL,INK],11)
		_oval(Vector3(0,1.005,.104),Vector3(.061,.076,.022),BRASS)
		_oval(Vector3(0,1.005,.124),Vector3(.032,.039,.017),RED)
		for s in [-1.,1.]:
			_limbs(s)
		# Handhold in front of the saddle.
		_part(0,.54)
		_sweep([Vector3(-.181,.655,.177),Vector3(-.13,.87,.236),Vector3(-.026,.867,.236),
				Vector3(.099,.762,.202)],[.031,.026,.033,.022],[LEATHER,BRASS,BRASS,LEATHER],7)
		_head()
		# Knotted scarf with two independently tapered flying ends.
		_part(0,.1)
		_oval(Vector3(0,1.181,-.006),Vector3(.212,.086,.183),RED,12,6)
		_oval(Vector3(-.135,1.189,-.115),Vector3(.081,.081,.091),POPPY)
		_part(1,.1)
		for i in 2:
			_sweep([Vector3(-.13,1.193,-.125),Vector3(-.168,1.241-.065*i,-.3),
					Vector3(-.192,1.185-.104*i,-.48),Vector3(-.28+.12*i,1.246-.15*i,-.69+.09*i)],
				[Vector2(.052,.023),Vector2(.085,.02),Vector2(.063,.014),.003],
				[RED,POPPY,RED,POPPY],6,[0.,.3,.71,1.])
		return _end_mesh()

	func _limbs(s: float) -> void:
		_part(0)
		var knee := Vector3(s*.247,.674,.059)
		var foot := Vector3(s*.225,.441,-.075)
		_sweep([Vector3(s*.065,.815,-.082),Vector3(s*.185,.762,-.012),knee,knee-Y*.062,foot],
			[.082,.095,.082,.069,.052],[OXIDE,HIDE,SCALE_EDGE,LEATHER,INK],8)
		_oval(foot+Z*.044,Vector3(.071,.062,.119),LEATHER)
		_part(0,.78)
		_oval(knee+X*s*.043,Vector3(.052,.08,.085),BRASS)
		_oval(knee+X*s*.085,Vector3(.023,.041,.044),INK)
		_sweep([foot+Z*.115-X*s*.062,foot+Z*.115-Y*.055,foot+Z*.115+X*s*.063],
			[.015,.018,.015],BRASS,6)
		# One fist holds the lance. The other braces on the pommel.
		var hand := GRIP if s>0 else Vector3(-.13,.87,.236)
		var elbow := Vector3(s*.279,.993,-.055)
		_part(0)
		_sweep([Vector3(s*.137,1.113,-.012),Vector3(s*.225,1.075,-.026),elbow,
				elbow.lerp(hand,.43),elbow.lerp(hand,.8),hand],
			[.079,.078,.062,.063,.059,.051],[HIDE,SCALE_EDGE,HIDE,LEATHER,BRASS,OXIDE],8)
		_oval(hand,Vector3(.067,.076,.074),HIDE)
		for i in 3:
			_oval(hand+Vector3(.041*s,-.031+.032*i,.035),Vector3(.027,.018,.036),SCALE_EDGE,6,4)
		_part(0,.81)
		var cap := Vector3(.212*s,1.117,-.014)
		_sweep([cap-Y*.05,cap-Y*.031,cap+Y*.012,cap+Y*.081],
			[.113,.12,.108,.044],[OCHRE,BRASS,OXIDE,STEEL],9)
		_oval(cap+Z*.106,Vector3.ONE*.026,BRASS,6,4)

	func _head() -> void:
		_part(0)
		_oval(Vector3(0,1.363,.006),Vector3(.212,.202,.2),HIDE,13,8)
		# Broad snout, pale throat, dark mouth and tusks.
		_sweep([Vector3(0,1.293,.038),Vector3(0,1.288,.19),Vector3(0,1.318,.323)],
			[.105,Vector2(.135,.08),Vector2(.112,.048)],[OXIDE,SCALE_EDGE,BONE],10)
		_oval(Vector3(0,1.343,.243),Vector3(.14,.036,.115),INK)
		_sweep([Vector3(0,1.379,.098),Vector3(0,1.388,.225),Vector3(0,1.379,.329),Vector3(0,1.384,.367)],
			[.108,Vector2(.129,.071),Vector2(.144,.074),Vector2(.117,.047)],[OXIDE,HIDE,SCALE_EDGE,HIDE],10)
		for s in [-1.,1.]:
			_part(0)
			_oval(Vector3(s*.078,1.414,.351),Vector3(.031,.021,.023),INK,7,4)
			_sweep([Vector3(s*.113,1.303,.295),Vector3(s*.137,1.334,.309),Vector3(s*.139,1.39,.29)],
				[.021,.019,.001],BONE,7)
			# Finned cheek and swept, banded horn.
			_sweep([Vector3(s*.127,1.402,-.014),Vector3(s*.238,1.42,-.081),Vector3(s*.358,1.492,-.176)],
				[.078,Vector2(.091,.041),.002],[OXIDE,HIDE,SCALE_EDGE],8,[],Y)
			_sweep([Vector3(s*.129,1.501,-.025),Vector3(s*.181,1.55,-.09),
					Vector3(s*.21,1.581,-.134),Vector3(s*.232,1.657,-.191),Vector3(s*.218,1.721,-.221)],
				[.073,.062,.048,.031,.002],[INK,OCHRE,BONE,BONE,BRASS],8)
			var eye := Vector3(s*.128,1.438,.166)
			_oval(eye,Vector3(.073,.07,.057),INK,10,6)
			_part(0,.15,.91)
			_oval(eye+Z*.03,Vector3(.051,.047,.035),BRASS,9,5)
			_part(0)
			_oval(eye+Z*.06,Vector3(.012,.04,.011),INK,6,4)
			_sweep([eye+Vector3(-s*.068,.015,.031),eye+Vector3(.013*s,.058,.032),
					eye+Vector3(s*.095,.101,-.062)],[.027,.039,.004],[OXIDE,SCALE_EDGE,HIDE],8,[],Y)
		# Ridged crest gives the rider a readable silhouette from overhead.
		_part(0,.51)
		for i in 4:
			var p := Vector3(0,1.503-.009*i,.107-.084*i)
			_sweep([p,p+Y*.075-Z*.018,p+Y*(.104+.024*i)-Z*.112],
				[.062,.05,.003],[RED,POPPY,BRASS],7)

	func lance_mesh() -> ArrayMesh:
		_begin_mesh()
		_part(2,.34)
		_sweep([Y*-.56,Y*-.49,Y*-.42,Y*.564,Y*.623,Y*.795],
			[.021,.048,.027,.029,.047,.034],[BRASS,OCHRE,LEATHER,LEATHER,OCHRE,BRASS],8)
		_part(2,.83)
		_sweep([Y*.082,Y*.17,Y*.195,Y*.201],[.035,.088,.086,.031],[INK,OCHRE,BRASS,INK],9)
		_sweep([Y*.757,Y*.814,Y*.893,Y*1.194],[.037,Vector2(.074,.042),
			Vector2(.088,.049),.002],[OXIDE,STEEL,BONE,STEEL],4)
		_part(2,.61,.87)
		_sweep([Y*.797,Y*.874,Y*1.165],[.018,Vector2(.029,.056),.001],[POPPY,BRASS,BONE],5)
		# Two contrasting, double-sided panels. The split still reads when the
		# lance is horizontal and the red warning washes across the mount.
		var notch := Vector3(.27,.508,-.064)
		_flag([Y*.77,Y*.638,notch,Vector3(.538,.633,-.164)],BRASS,BONE)
		_flag([Y*.638,Y*.508,Vector3(.463,.238,-.097),notch],OXIDE,HIDE)
		return _end_mesh()

	func _flag(corners: Array, start: Color, tip: Color) -> void:
		_part(3,.04,.16)
		for face in [[0,1,2,3],[3,2,1,0]]:
			for i in face:
				_st.set_uv(Vector2(3.,0. if i<2 else 1.))
				_st.set_color(start if i<2 else tip)
				_st.add_vertex(corners[i])
			_face(_offset,_offset+1,_offset+2)
			_face(_offset,_offset+2,_offset+3)
			_offset += 4
