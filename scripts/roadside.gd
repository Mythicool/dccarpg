extends Node3D
## Static roadside scenery. +Z is the visible face, +X is east.
const INK := Color("181d23")
const STEEL := Color("758087")
const RUST := Color("af6038")
const BRASS := Color("e7ad57")
const ENAMEL := Color("eee9d6")
const ICE := Color("a2e9ff")
const LIME := Color("eaff72")
const TEAL := Color("51ffdd")
const LEATHER := Color("864627")
static var _models: Dictionary = {}
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _idx := PackedInt32Array()
var _rng := RandomNumberGenerator.new()
var _frame := Transform3D.IDENTITY

func setup(kind:String) -> void:
	if not _models.has(kind):
		_rng.seed = 50121
		match kind:
			"rest": _rest()
			"graffiti": _graffiti()
			"goat": _goat()
			_:
				push_error("Unknown roadside model " + kind)
				return
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = _v
		data[Mesh.ARRAY_NORMAL] = _n
		data[Mesh.ARRAY_COLOR] = _c
		data[Mesh.ARRAY_TEX_UV] = _uv
		data[Mesh.ARRAY_INDEX] = _idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/stone.gdshader")
		mesh.surface_set_material(0,mat)
		if kind == "goat":
			_ground_contact(mesh)
		_models[kind] = mesh
		_v.clear()
		_n.clear()
		_uv.clear()
		_c.clear()
		_idx.clear()
	var obj := MeshInstance3D.new()
	obj.mesh = _models[kind]
	obj.name = kind.capitalize()
	add_child(obj)
	if kind == "rest":
		var bulb := OmniLight3D.new()
		bulb.position = Vector3(-.4,2.32,.56)
		bulb.light_color = Color("96ffde")
		bulb.light_energy = 1.7
		bulb.omni_range = 3.75
		bulb.light_specular = .52
		add_child(bulb)

func _ground_contact(mesh:ArrayMesh) -> void:
	# Feather the contact shadows across uneven paving, even without a torch.
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)
	for patch:Vector4 in [Vector4(-.1,.03,.98,.57),Vector4(.7,.19,.41,.45),
			Vector4(-.584,.7,.46,.387),Vector4(.31,.691,.409,.388)]:
		var center := Vector3(patch.x,.023,patch.y)
		for i in 16:
			st.set_color(Color(.014,.018,.021,.92))
			st.add_vertex(center)
			st.set_color(Color(.014,.018,.021,0))
			for j in [i,i+1]:
				var a:float = j*TAU/16.
				st.add_vertex(center+Vector3(cos(a)*patch.z,0,sin(a)*patch.w))
	st.commit(mesh)

func _shade(color:Color,spread:=.08) -> Color:
	var k := _rng.randf_range(1.-spread,1.+spread)
	return Color(color.r*k,color.g*k,color.b*k)

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,tone:Color,m:=0.,glow:=0.) -> void:
	var normal := (_frame.basis * (b-a).cross(c-a)).normalized()
	var base := _v.size()
	for p:Vector3 in [a,b,c,d]:
		_v.append(_frame * p)
		_n.append(normal)
		_c.append(tone)
		_uv.append(Vector2(m,glow))
	_idx.append_array(PackedInt32Array([base,base+2,base+1]))
	if c!=d:
		_idx.append_array(PackedInt32Array([base,base+3,base+2]))

func _block(p:Vector3,s:Vector3,color:Color,m:=0.,glow:=0.) -> void:
	var x := Vector3.RIGHT*s.x*.5
	var y := Vector3.UP*s.y*.5
	var z := Vector3.BACK*s.z*.5
	for sign in [-1.,1.]:
		var a:Vector3 = x*sign
		var b:Vector3 = y*sign
		var c:Vector3 = z*sign
		_face(p+a-b-c,p+a+b-c,p+a+b+c,p+a-b+c,color,m,glow)
		_face(p+b-c-a,p+b+c-a,p+b+c+a,p+b-c+a,color,m,glow)
		_face(p+c-a-b,p+c+a-b,p+c+a+b,p+c-a+b,color,m,glow)

# Tapered shafts, bent pipes, horns, and the folded legs on the goat.
func _rod(a:Vector3,b:Vector3,r:float,t:float,color:Color,m:=0.,glow:=0.,steps:=8) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z)<.94 else Vector3.UP).normalized()
	var v := axis.cross(u)
	for i in steps:
		var rad := TAU*i/steps
		var p := u*cos(rad) + v*sin(rad)
		rad += TAU/steps
		var q := u*cos(rad) + v*sin(rad)
		if t > 0.:
			_face(a+p*r,a+q*r,b+q*t,b+p*t,color,m,glow)
			_face(b,b+p*t,b+q*t,b+q*t,color,m,glow)
		else:
			_face(a+p*r,a+q*r,b,b,color,m,glow)
		_face(a,a+q*r,a+p*r,a+p*r,color,m,glow)

# Spin the profile around Y. Used for glazed stoneware, rolled lips and fleece.
func _lathe(at:Vector3,profile:Array,stretch:Vector3,color:Color,m:float,glow:=0.,sides:=16) -> void:
	for j in range(1,profile.size()):
		var p:Vector2 = profile[j-1]
		var q:Vector2 = profile[j]
		for i in sides:
			var a := TAU*i/sides
			var b := TAU*(i+1)/sides
			var lo := Vector3(cos(a),0,sin(a))
			var hi := Vector3(cos(b),0,sin(b))
			_face(at+stretch*(lo*p.x+Vector3.UP*p.y),at+stretch*(lo*q.x+Vector3.UP*q.y),
				at+stretch*(hi*q.x+Vector3.UP*q.y),at+stretch*(hi*p.x+Vector3.UP*p.y),color,m,glow)

func _oval(p:Vector3,scale:Vector3,color:Color,glow:=0.,m:=-3.) -> void:
	_lathe(p,[Vector2(.025,-1),Vector2(.79,-.64),Vector2(1,0),Vector2(.79,.64),Vector2(.025,1)],scale,color,m,glow,10)

func _brush(path:Array,width:float,tint:Color,z:float,glow:float) -> void:
	for i in range(1,path.size()):
		var a:Vector2 = path[i-1]
		var b:Vector2 = path[i]
		var delta := (b-a).normalized()
		var n := Vector3(-delta.y,delta.x,0)*width*.5
		var p := Vector3(a.x,a.y,z) - Vector3(delta.x,delta.y,0)*width*.29
		var q := Vector3(b.x,b.y,z) + Vector3(delta.x,delta.y,0)*width*.29
		_face(p-n,q-n,q+n,p+n,tint,-1.,glow)

func _graffiti() -> void:
	# A broken paving stone tipped toward the road.
	_frame = Transform3D(Basis(Vector3.RIGHT,-.48),Vector3(0,.89,-.07))
	var edge := [Vector2(-2,-.68),Vector2(-1.76,-.81),Vector2(1.74,-.81),
		Vector2(1.98,-.56),Vector2(2.07,.34),Vector2(1.8,.63),Vector2(1.25,.62),
		Vector2(1.18,.55),Vector2(1.09,.73),Vector2(-1.54,.8),Vector2(-1.92,.48)]
	for i in edge.size():
		var a := Vector3(edge[i].x,edge[i].y,.2)
		var b := Vector3(edge[(i+1)%edge.size()].x,edge[(i+1)%edge.size()].y,.2)
		var c := Vector3(b.x*1.035,b.y*1.06,.12)
		var d := Vector3(a.x*1.035,a.y*1.06,.12)
		var depth := Vector3.FORWARD*.35
		_face(Vector3(0,0,.2),a,b,b,Color("737886"),0.,.103)
		_face(a,d,c,b,_shade(Color("999b97"),.21),0.,.102)
		_face(d,d+depth,c+depth,c,_shade(Color("555962")))
		_face(Vector3(0,0,-.23),c+depth,d+depth,d+depth,Color("383a41"))
	for line in [[Vector2(1.18,.55),Vector2(1.05,.33),Vector2(1.09,.15)],
			[Vector2(1.05,.33),Vector2(.82,.28)],
			[Vector2(-1.54,.79),Vector2(-1.37,.44),Vector2(-1.51,.1)],
			[Vector2(-1.29,-.81),Vector2(-1.17,-.57),Vector2(-.83,-.56),Vector2(-.77,-.34)]]:
		_brush(line,.028,INK,.201,0.)
	var glyphs := [
		[Vector2(-1.41,.4),Vector2(-1.64,.46),Vector2(-1.76,.23),Vector2(-1.47,.07),Vector2(-1.54,-.16),Vector2(-1.85,-.1)],
		[Vector2(-1.31,.46),Vector2(-.93,.48)],[Vector2(-1.12,.45),Vector2(-1.2,-.16)],
		[Vector2(-.98,-.13),Vector2(-.72,.49),Vector2(-.56,-.14)],[Vector2(-.91,.04),Vector2(-.63,.02)],
		[Vector2(-.34,.47),Vector2(-.43,-.13)],
		[Vector2(-.21,-.13),Vector2(-.13,.47),Vector2(.1,.44),Vector2(.14,.24),Vector2(-.13,.15),Vector2(.1,-.15)],
		[Vector2(.61,.39),Vector2(.4,.46),Vector2(.27,.25),Vector2(.56,.1),Vector2(.5,-.13),Vector2(.23,-.1)]]
	var arrow := [[Vector2(.78,.07),Vector2(1.8,.11)],[Vector2(1.38,.43),Vector2(1.82,.11),Vector2(1.26,-.31)]]
	for i in 2:
		var tint := Color("455430") if i==0 else LIME
		for line in glyphs:
			_brush(line,.161 if i==0 else .089,tint,.203+.004*i,.91*i)
		for line in arrow:
			_brush(line,.235 if i==0 else .152,tint,.203+.004*i,.91*i)
	var point := Vector3(1.948,.115,.208)
	_face(Vector3(1.779,.011,.208),point,Vector3(1.794,.22,.208),Vector3(1.794,.22,.208),LIME,-1.,.91)
	_brush([Vector2(-1.81,-.38),Vector2(.71,-.25)],.05,LIME,.206,.83)
	for x:float in [-1.59,-1.19,-.58,-.52,-.23,.23,.25,.49,1.35,1.46]:
		_brush([Vector2(x,-.13),Vector2(x-.02,_rng.randf_range(-.6,-.25))],_rng.randf_range(.013,.031),LIME,.209,.59)
	for i in 116:
		var x := _rng.randf_range(-1.86,1.82)
		var y := _rng.randf_range(-.5,.55)
		var p := Vector3(x,y,.211)
		var r := _rng.randf_range(.003,.016)
		_face(p-Vector3.RIGHT*r,p+Vector3.RIGHT*r,p+Vector3.UP*r*1.7,p+Vector3.UP*r*1.7,LIME,-1.,.73)
	_frame = Transform3D.IDENTITY
	for i in 27:
		var r := _rng.randf_range(.02,.115)
		var p := Vector3(_rng.randf_range(-2.,2.),.016,.54)
		_rod(p,p+Vector3(_rng.randf_range(-.02,.02),r*1.3,0),r,r*.7,_shade(STEEL,.35),0.,0.,5)

func _rest() -> void:
	# Cutaway public lavatory. Teal glazed tiles give way to crumbling masonry.
	_block(Vector3(0,1.34,-.89),Vector3(4.78,2.65,.54),Color("3d4142"))
	_block(Vector3(0,.045,.015),Vector3(4.78,.09,2.28),Color("384040"))
	var jade := Color("368878")
	for i in 12:
		var x := (i-5.5)*.38
		for j in 6:
			var col := ENAMEL if j>2 else jade
			if j==3:
				col = Color("1f4646")
			if not (i in [0,1,7,8,11] and j==i%6):
				_block(Vector3(x,.295+.38*j,-.587),Vector3(.366,.367,.085),_shade(col,.18),-.72)
			var floor_color := Color("bcc0ab") if (i+j)%2==0 else Color("555855")
			_block(Vector3(x,.099,j*.37-.88),Vector3(.369,.028,.36),_shade(floor_color,.25))
	for side:float in [-1.,1.]:
		for j in 7:
			for k in (3 if j<2 else 2 if j<5 else 1):
				_block(Vector3(2.278*side,.2+j*.382,k*.686-.79),Vector3(.386,.365,.662),_shade(STEEL,.25))
	_block(Vector3(0,2.718,-.731),Vector3(4.85,.11,.84),STEEL)
	# Vent, pipe riser and two bands of leaking oxide.
	for j in 8:
		_block(Vector3(-1.54,1.82+.062*j,-.49),Vector3(.77,.043,.1),INK if j%2 else STEEL,.64)
	for x:float in [-1.87,1.88]:
		_rod(Vector3(x,.1,-.308),Vector3(x,2.7,-.308),.082,.082,RUST,.7)
		for y:float in [.22,1.03,2.36]:
			_rod(Vector3(x,y,-.308),Vector3(x,y+.105,-.308),.116,.116,STEEL,.71)
	for i in 22:
		var x := _rng.randf_range(-2.06,2.06)
		var top := .487 + .38*_rng.randi_range(0,3)
		var h := _rng.randf_range(.09,.48)
		_block(Vector3(x,top-h/2,-.54),Vector3(_rng.randf_range(.018,.07),h,.014),_shade(Color("455b3b"),.24))
	# Porcelain toilet with a rolled seat, open throat and standing water.
	var seat := Vector3(-.53,.12,.398)
	_lathe(seat,[Vector2(.28,0),Vector2(.293,.06),Vector2(.225,.14),Vector2(.195,.26),
		Vector2(.36,.43),Vector2(.388,.567),Vector2(.35,.604),Vector2(.281,.57),
		Vector2(.171,.346)],Vector3(1,1,1.32),ENAMEL,-1.)
	_lathe(seat,[Vector2(.364,.598),Vector2(.38,.625),Vector2(.358,.665),Vector2(.271,.665),
		Vector2(.265,.607)],Vector3(1,1,1.32),Color("263337"),-2.)
	_rod(seat+Vector3.UP*.37,seat+Vector3.UP*.416,.232,.232,Color("42655e"),.16,.02,18)
	_block(Vector3(-.53,.68,-.221),Vector3(.8,1.12,.43),ENAMEL,-1.)
	_block(Vector3(-.53,1.27,-.221),Vector3(.858,.097,.486),Color("c7c6b4"),-1.)
	_block(Vector3(-.25,1.096,.031),Vector3(.222,.068,.101),STEEL,.96)
	for x:float in [-.74,-.32]:
		_block(Vector3(x,.759,-.01),Vector3(.115,.09,.18),STEEL,.94)
	# Sink with a copper tap, tarnished mirror and loose paper.
	_block(Vector3(1.12,1.717,-.49),Vector3(.914,.969,.114),INK,.69)
	_block(Vector3(1.12,1.717,-.415),Vector3(.814,.87,.04),Color("90babc"),.84,.185)
	for diagonal in [.0,.115]:
		_brush([Vector2(.736,1.591+diagonal),Vector2(1.137,2.025+diagonal)],.045 if diagonal==0. else .013,Color("c9ebf9"),-.389,.22)
	for crack in [[Vector2(1.456,1.29),Vector2(1.34,1.512),Vector2(1.395,1.56),Vector2(1.18,1.78)],
			[Vector2(1.35,1.53),Vector2(1.504,1.673)],[Vector2(1.369,1.56),Vector2(1.107,1.53)]]:
		_brush(crack,.015,INK,-.387,.02)
	_rod(Vector3(1.12,.105,.02),Vector3(1.12,.87,.02),.092,.092,STEEL,.62)
	_lathe(Vector3(1.12,.79,-.076),[Vector2(.214,0),Vector2(.415,.165),Vector2(.46,.216),
		Vector2(.389,.25),Vector2(.14,.12)],Vector3(1.24,1,.94),ENAMEL,-1.)
	_rod(Vector3(1.12,.91,-.076),Vector3(1.12,.92,-.076),.179,.18,INK,.67)
	_rod(Vector3(1.12,.92,-.076),Vector3(1.12,.924,-.076),.104,.104,STEEL,.73)
	for i in 5:
		var drain := Vector3(1.12+.064*cos(TAU*i/5.),.925,-.076+.064*sin(TAU*i/5.))
		_rod(drain,drain+Vector3.UP*.003,.017,.017,INK,.46,0.,6)
	_rod(Vector3(1.12,.97,-.33),Vector3(1.12,1.21,-.33),.043,.043,BRASS,.83)
	_rod(Vector3(1.12,1.187,-.33),Vector3(1.12,1.187,-.117),.04,.04,BRASS,.83)
	_rod(Vector3(-1.62,.984,-.346),Vector3(-1.3,.984,-.346),.144,.144,ENAMEL,-3.,.05,14)
	_block(Vector3(-1.46,.795,-.202),Vector3(.306,.34,.011),ENAMEL,-3.)
	_rod(Vector3(-1.568,.12,.27),Vector3(-1.568,.304,.27),.175,.069,Color("9a3323"),-2.)
	_rod(Vector3(-1.568,.293,.27),Vector3(-1.39,1.166,.38),.036,.036,Color("dba773"))
	# Runoff stains, paper scraps, and an old floor grate.
	for i in 14:
		var p := Vector3(_rng.randf_range(-1.9,-1.16),.115+.0006*i,_rng.randf_range(-.12,.648))
		var r := _rng.randf_range(.035,.176)
		_rod(p,p+Vector3.UP*.002,r,r,_shade(Color("525535"),.23),.1,0.,7)
	_block(Vector3(.199,.12,.439),Vector3(.396,.017,.517),INK,.5)
	for i in 8:
		_block(Vector3(.2,.134,.207+.067*i),Vector3(.372,.014,.032),_shade(STEEL,.28),.75)
	for i in 8:
		_frame = Transform3D(Basis(Vector3.UP,_rng.randf_range(-.8,.8)),Vector3(_rng.randf_range(.4,1.6),.128+.002*i,_rng.randf_range(.539,.89)))
		_block(Vector3.ZERO,Vector3(.193,.005,.272),_shade(ENAMEL,.23),-3.)
	# Backlit WC plaque, canted up to keep both letters visible from the road.
	_frame = Transform3D(Basis(Vector3.RIGHT,-.45),Vector3(-.41,2.343,-.218))
	_block(Vector3.ZERO,Vector3(1.703,.873,.194),BRASS,.77)
	_block(Vector3(0,0,.102),Vector3(1.612,.784,.044),INK,-1.)
	_brush([Vector2(-.665,.244),Vector2(-.51,-.241),Vector2(-.359,.041),Vector2(-.194,-.241),Vector2(-.062,.244)],.091,TEAL,.13,1.46)
	_brush([Vector2(.612,.177),Vector2(.437,.26),Vector2(.158,.142),Vector2(.16,-.135),Vector2(.404,-.25),Vector2(.618,-.17)],.098,TEAL,.13,1.46)
	_block(Vector3(0,-.44,.037),Vector3(1.331,.056,.106),TEAL,-1.,1.73)

func _goat() -> void:
	var fur := Color("bfd8e2")
	var white := Color("eeeedd")
	var grey := Color("7599b0")
	var slate := Color("424452")
	# Frost on the paving and short, faceted ice spikes at contact points.
	for i in 42:
		var p := Vector3(_rng.randf_range(-.91,.96),.011,_rng.randf_range(-.52,.82))
		var r := _rng.randf_range(.023,.108)
		_rod(p,p+Vector3.UP*_rng.randf_range(.007,.029),r,r*.48,_shade(grey),-.95,.24,5)
	for ox:float in [-.77,.22]:
		for side:float in [-1.,1.]:
			var root := Vector3(ox,.307+.103*side,.144)
			var knee := Vector3(ox-.036+.117*side,.157+.053*side,.526+.084*side)
			var fetlock := Vector3(ox+.141+.17*side,.086,.786+.098*side)
			var hoof := fetlock+Vector3(.133,0,.06)
			_rod(root,knee,.129,.085,fur,-3.,.108)
			_oval(knee,Vector3(.095,.094,.097),grey)
			_rod(knee,fetlock,.072,.048,grey,-3.,.091)
			_rod(fetlock,hoof,.077,.076,slate,-1.)
			for toe:float in [-1.,1.]:
				_rod(hoof+Vector3(-.039,0,.033*toe),hoof+Vector3(.043,0,.052*toe),.046,.041,INK,-1.,0.,5)
	_oval(Vector3(-.18,.338,.04),Vector3(.723,.314,.373),fur,.18)
	_oval(Vector3(-.684,.337,.04),Vector3(.256,.279,.315),fur,.187)
	_rod(Vector3(-.84,.346,-.07),Vector3(-1.064,.39,-.273),.124,.015,white,-3.)
	# Tufts along the underside, throat and hocks.
	for i in 16:
		var p := Vector3(-.81+.069*i,.409+_rng.randf_range(-.03,.03),.281)
		_rod(p,p+Vector3(-.103,-.135,_rng.randf_range(.092,.198)),.09,0.,_shade(white),-3.,.165,5)
	_rod(Vector3(.112,.379,.006),Vector3(.566,.34,.082),.332,.235,fur,-3.,.163,12)
	for i in 12:
		var dir := Vector3(0,cos(TAU*i/12.),sin(TAU*i/12.))
		var at := Vector3(.42,.344,.044)
		_rod(at+dir*.168,at+dir*.319-Vector3.RIGHT*.216,.123,.012,_shade(white),-3.,.175,6)
	# Head rolled to one side, closed eye and goat beard.
	_oval(Vector3(.654,.254,.119),Vector3(.262,.238,.248),fur,.218)
	_rod(Vector3(.704,.217,.161),Vector3(.965,.14,.366),.176,.104,white,-3.,.17,10)
	_oval(Vector3(.978,.14,.376),Vector3(.086,.091,.098),slate)
	_rod(Vector3(.713,.347,.334),Vector3(.843,.356,.266),.016,.014,INK,-2.)
	_rod(Vector3(.748,.397,.306),Vector3(.808,.408,.254),.036,.012,grey,-3.)
	for i in 6:
		_rod(Vector3(.839,.117,.336),Vector3(.687+.029*i,.06,.526+_rng.randf_range(-.03,.05)),.056,0.,white,-3.,.1,6)
	for side:float in [-1.,1.]:
		var ear := Vector3(.593,.306,.082+side*.145)
		var tip := ear+Vector3(-.153,-.078,side*.284)
		_rod(ear,tip,.087,.009,grey,-3.,.073,6)
		_rod(ear+Vector3.UP*.038,tip+Vector3.UP*.01,.059,.004,Color("d99b89"),-3.,.054,6)
		_horn(side)
	# A harness bends around the flank, attached at the brass buckles.
	for x:float in [-.492,-.158]:
		var path := [Vector3(x,.634,.118),Vector3(x,.565,.324),Vector3(x,.404,.434),Vector3(x,.185,.369)]
		var dx := Vector3.RIGHT*.034
		for i in range(1,path.size()):
			var a:Vector3 = path[i-1]
			var b:Vector3 = path[i]
			_face(a-dx,b-dx,b+dx,a+dx,LEATHER,-3.,.164)
		_block(path[2],Vector3(.089,.07,.029),BRASS,.73,.179)
	# Open leather pannier. Its cut straps dangle off the empty rim.
	_frame = Transform3D(Basis(Vector3.RIGHT,-.19),Vector3(-.329,.567,-.077))
	var saddle := Color("98452b")
	_block(Vector3.ZERO,Vector3(.691,.132,.499),saddle,-3.)
	_block(Vector3(0,.07,0),Vector3(.524,.058,.361),INK,-3.)
	for side:float in [-1.,1.]:
		_block(Vector3(.281*side,.131,0),Vector3(.054,.175,.427),LEATHER,-3.)
		_block(Vector3(0,.131,.197*side),Vector3(.546,.175,.045),LEATHER,-3.,.119)
		_block(Vector3(0,.231,.19*side),Vector3(.602,.035,.043),Color("d68e55"),-3.,.21)
		_block(Vector3(.168*side,.095,.225),Vector3(.069,.219,.023),saddle,-3.)
		_block(Vector3(.168*side,.112,.245),Vector3(.092,.071,.016),BRASS,.81,.27)
		_block(Vector3(.168*side,.114,.255),Vector3(.062,.042,.016),INK,-3.)
	for i in 11:
		_block(Vector3(-.26+.052*i,.193,.223),Vector3(.022,.013,.006),BRASS,.37)
	_frame *= Transform3D(Basis(Vector3.RIGHT,.66),Vector3(0,.005,-.368))
	_block(Vector3.ZERO,Vector3(.604,.042,.428),saddle,-3.)
	for side:float in [-1.,1.]:
		_block(Vector3(.148*side,0,-.202),Vector3(.071,.058,.318),LEATHER,-3.)
		_block(Vector3(.148*side,.035,-.324),Vector3(.037,.009,.037),BRASS,.81)
	_frame = Transform3D.IDENTITY
	for p:Vector3 in [Vector3(-.905,.031,.267),Vector3(.617,.031,-.299),Vector3(-.53,.039,-.472),Vector3(.078,.035,.639)]:
		for j in 5:
			var base := p+Vector3(_rng.randf_range(-.126,.126),0,_rng.randf_range(-.126,.126))
			_rod(base,base+Vector3(_rng.randf_range(-.085,.085),_rng.randf_range(.082,.287),_rng.randf_range(-.075,.075)),.056,0.,_shade(ICE),-.95,.39,5)

func _horn(side:float) -> void:
	# Mirrored crescents. Each segment overlaps its neighbour to form a ridge.
	var prev := Vector3.ZERO
	for i in 15:
		var t := i/14.
		var a := -.48 + t*3.36
		var p := Vector3(.435+.283*cos(a),.562+.367*sin(a)+side*.065,.113+(t*.225+.111)*side-t*.14)
		if i>0:
			var radius := .106*pow(1.-t,.68)
			var col := Color("635456").lerp(Color("ffe0b6"),pow(t,.68))
			_rod(prev,p,radius+.021,radius,col,-1.,.224,9)
		prev = p

