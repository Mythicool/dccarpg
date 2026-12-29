extends RefCounted
## Big Shot Chicken. Room-local collision, independent of the concealed west door.
const BLOCKS = [
	Rect2(-11.7,-7.85,23.4,3.5),
	Rect2(-10.5,4.25,11.4,2.5),
	Rect2(5.6,3.25,2.8,1.5)
]
var room: DiningRoom

func build(parent: Node3D) -> Node3D:
	if is_instance_valid(room): return room
	room = DiningRoom.new()
	room.name = "BigShotChicken"
	parent.add_child(room)
	room.setup()
	room.set_process(false)
	set_clock(116. * 3600)
	return room

func set_clock(seconds: float) -> void:
	if not is_instance_valid(room): return
	var hours := ceili(maxf(0.,seconds)/3600.)
	if room.shown_hour == hours: return
	room.shown_hour = hours
	room.timer_label.text = "%dD  %02dH" % [floori(hours/24.),hours%24]

func set_weights(placed:bool)->void:
	room.weights_title.visible=placed
	room.weights_box.visible=placed

# Use the same batched mesh writer, light attenuation and surfaces as the guild.
class DiningRoom extends "res://scripts/world.gd":
	var weights_title:Label3D
	var weights_box:MeshInstance3D
	const TYPE = preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
	const CHERRY = Color("c62430")
	const WINE = Color("691827")
	const INK = Color("182531")
	const BALTIC = Color("0d464e")
	const AQUA = Color("4fc2b4")
	const PAPER = Color("ffead1")
	const YOLK = Color("ffb532")
	const GLOW = Color("fff2bd")
	const ALLOY = Color("afc1c5")
	const SIDES = [-1.,1.]

	func setup() -> void:
		rng.seed = 3839
		material.shader = STONE
		_inlay()
		_batch("Checkerboard")
		_kitchen(-7.5,true)
		_batch("FriedChicken")
		_kitchen(7.5,false)
		_batch("Drinks")
		_broadcast()
		_batch("Recap")
		for j in 3:
			_booth(j)
		_batch("Banquettes")
		_weights()
		_batch("FreeWeights")
		weights_box=get_child(-1)
		_point(Vector3(-8.7,3.3,2.1),GLOW,7.4,9.)
		_point(Vector3(-1.4,3.4,3.5),Color("ffc78b"),6.1,8.)
		_point(Vector3(6.8,2.7,3.4),GLOW,7.1,7.)

	func _type(value: String,at: Vector3,size: float,tint: Color) -> Label3D:
		var label := _print_panel(value,at,size,tint)
		label.font = TYPE
		return label

	func _inlay() -> void:
		# Leave a stone aisle between the two strips of worn linoleum.
		for side: float in SIDES:
			var x0 := -11.5
			var count := 46 if side<0 else 27
			for row in 2:
				for col in count:
					var p := Vector3(x0+.25+col*.5,.012,(3.56+row*.5)*side)
					var color := _jitter(INK if (row+col)%2==0 else CHALK,.086)
					_box(p,Vector3(.497,.013,.497),color,VINYL,.12)
			for z in [3.22,4.39]:
				_box(Vector3(x0+count*.25,.014,z*side),Vector3(count*.5,.013,.084),CHERRY,VINYL,.26)
		_box(Vector3(-4.75,.012,5.57),Vector3(13.5,.015,2.48),BALTIC,VINYL,.12)
		_box(Vector3(-10.08,.014,0),Vector3(3.58,.018,3.17),WINE,LINEN,.07)
		for side: float in SIDES:
			_box(Vector3(-10.08,.026,1.45*side),Vector3(3.39,.009,.055),YOLK,LINEN,.26)
		for i in 13:
			_box(Vector3(-10.08,.027,(i-6)*.213),Vector3(3.25,.01,.098),CLOTH,LINEN,.19)

	func _kitchen(x: float,food: bool) -> void:
		var base := _place(x,-7.6)
		space = base
		_box(Vector3(0,1.68,0),Vector3(8,3.36,.38),BALTIC,ENAMEL)
		for i in 16:
			for j in 3:
				_box(Vector3((i-7.5)*.491,1.27+j*.37,.192),Vector3(.48,.356,.054),_jitter(MILK,.071),ENAMEL,.12)
		_box(Vector3(0,.56,.52),Vector3(7.9,1.12,1.16),ALLOY,.6)
		# A lightbox and scalloped two-tone canopy.
		space *= Transform3D(Basis(Vector3.RIGHT,-.34),Vector3(0,2.89,.38))
		_box(Vector3.ZERO,Vector3(8.,1.28,.32),INK,.6)
		_box(Vector3(0,0,.17),Vector3(7.88,1.16,.054),CHERRY if food else TEAL,ENAMEL,.41)
		_type("BIG  SHOT  CHICKEN" if food else "COLD  DRINKS",Vector3(0,0,.229),.787,GLOW)
		for s: float in SIDES:
			for j in 5:
				var a := Vector3(s*(3.05+.141*j),.04,.21)
				_bar(a+Vector3(.091*s,.148,0),a-Vector3(.091*s,.148,0),.07,YOLK)
			_box(Vector3(0,s*.536,.212),Vector3(7.82,.042,.054),YOLK,ENAMEL,.86)
		for i in 16:
			var tint := PAPER if i%2==1 else (CHERRY if food else AQUA)
			space = base*_place((i-7.5)*.5,0)
			space *= Transform3D(Basis(Vector3.RIGHT,.34),Vector3(0,2.19,.717))
			_box(Vector3.ZERO,Vector3(.495,.073,1.04),tint,VINYL,.31)
			space = base*_place((i-7.5)*.5,1.211)
			_box(Vector3(0,1.92,0),Vector3(.496,.197,.081),tint,VINYL,.27)
			_box(Vector3(0,1.813,0),Vector3(.41,.076,.084),tint,VINYL,.22)
			if i%2==0:
				_drum(Vector3(0,1.75,.036),.046,.071,.095,8,GLOW,ENAMEL,1.4)
		_hotplate(base,food)
		space = base*_place(0,2.593)
		_box(Vector3(0,.49,0),Vector3(7.93,.97,1.02),WINE if food else BALTIC,VINYL)
		for j in 32:
			_box(Vector3((j-15.5)*.246,.532,.504),Vector3(.226,.719,.095),_jitter(CHERRY if food else TEAL),VINYL,.32)
		for y in [.096,.85]:
			_box(Vector3(0,y,.545),Vector3(7.89,.048,.041),ALLOY,.82,.31)
		_box(Vector3(0,.977,0),Vector3(8.24,.14,1.251),ALLOY,.62)
		_box(Vector3(0,1.063,0),Vector3(8.16,.041,1.204),PAPER,ENAMEL,.21)
		_box(Vector3(0,.993,.625),Vector3(8.2,.041,.021),YOLK if food else MINT,ENAMEL,.94)
		var counter := space*_place(0,0,0,1.084)
		for i in 4:
			space = counter*_place((i-2)*1.13,.087,rng.randf_range(-.11,.11))
			_box(Vector3(0,.016,0),Vector3(.88,.032,.67),CLOTH if food else INK,VINYL)
			_box(Vector3(0,.036,0),Vector3(.795,.013,.587),PAPER,LINEN)
			if food: _bucket()
			else:
				_cup()
				space *= _place(.224,.098)
				_cup()
		space = counter*_place(2.78,0,.31)
		_box(Vector3(0,.114,0),Vector3(.878,.228,.681),INK,.66)
		_box(Vector3(0,.31,-.136),Vector3(.753,.269,.363),ALLOY,.49)
		_box(Vector3(0,.32,.063),Vector3(.621,.189,.062),BLACK,ENAMEL)
		for j in 6:
			_box(Vector3((j-2.5)*.093,.314,.099),Vector3(.051,.107,.021),MINT,ENAMEL,.86)
		for j in 8:
			_box(Vector3((j-3.5)*.092,.243,.188),Vector3(.074,.042,.103),CHERRY if j==7 else PAPER,VINYL,.11)
		space = base
		_point(Vector3(0,3.62,3.57),GLOW if food else MINT,5.7,8.)

	func _hotplate(back: Transform3D,food: bool) -> void:
		# Recessed service equipment behind the pickup ledge.
		for j in 3:
			space = back*_place(-2.37+j*2.15,.72,0,1.123)
			_box(Vector3(0,.052,0),Vector3(1.96,.113,.84),IRON,.73)
			_box(Vector3(0,.321,-.35),Vector3(1.962,.611,.14),INK,ENAMEL)
			for s: float in SIDES:
				_box(Vector3(s*.94,.329,0),Vector3(.073,.48,.81),ALLOY,.71)
			if food:
				_box(Vector3(0,.568,0),Vector3(1.91,.075,.81),IRON,.63)
				_box(Vector3(0,.52,.383),Vector3(1.731,.056,.051),YOLK,ENAMEL,1.11)
				for k in 8:
					var p := Vector3((k-3.5)*.213,.103,rng.randf_range(-.14,.18))
					_drum(p,.102,.077,rng.randf_range(.092,.22),7,_jitter(YOLK),VINYL,.4)
			else:
				for k in 4:
					var x := (k-1.5)*.43
					var flavor: Color = [AQUA,CHERRY,YOLK,PAPER][k]
					_box(Vector3(x,.5,.037),Vector3(.41,.251,.543),flavor,ENAMEL,.59)
					_drum(Vector3(x,.289,.169),.062,.083,.092,8,BLACK,ENAMEL)
					_box(Vector3(x,.157,.128),Vector3(.279,.084,.415),ALLOY,.51)
		space = back*_place(3.087,.619,0,1.122)
		for k in 7:
			_box(Vector3(0,.038+k*.089,0),Vector3(.83,.072,.673),CLOTH if food else AQUA,VINYL,.2)
		_point(Vector3(-3.088,.48,.91),YOLK if food else MINT,1.7,4.66)

	func _cup() -> void:
		_drum(Vector3.UP*.043,.084,.117,.318,10,AQUA,VINYL,.21)
		_drum(Vector3.UP*.19,.106,.11,.059,10,PAPER,LINEN,.18)
		_drum(Vector3.UP*.361,.126,.111,.027,10,PAPER,VINYL)
		_bar(Vector3.UP*.38,Vector3(.062,.591,-.011),.022,CHERRY)

	func _bucket() -> void:
		_drum(Vector3.UP*.042,.204,.298,.367,16,CHERRY,ENAMEL,.21)
		for i in range(0,16,2):
			var a := PI*i/8.
			_quad(_spoke(a,.301,.409),_spoke(a+PI/8.,.301,.409),_spoke(a+PI/8.,.207,.042),_spoke(a,.207,.042),PAPER,LINEN,.29)
		_drum(Vector3.UP*.401,.309,.307,.026,16,PAPER,ENAMEL,.19)
		var start := space
		for i in 5:
			space = start*_place(0,0,i*TAU/5.)*Transform3D(Basis(Vector3.RIGHT,.49),Vector3(0,.422,.108))
			_drum(Vector3.ZERO,.115,.117,.124,7,_jitter(EMBER),VINYL,.28)
			_drum(Vector3.UP*.124,.117,.034,.111,7,YOLK,VINYL,.3)
			_drum(Vector3.UP*.235,.022,.036,.054,7,MILK)

	func _broadcast() -> void:
		space = _place(0,-6.15)
		_box(Vector3(0,.47,0),Vector3(5.47,.91,1.27),INK,.68)
		for i in 33:
			_box(Vector3((i-16)*.155,.51,.659),Vector3(.089,.53,.091),ALLOY,.66,.12)
		_point(Vector3(.51,2.7,2.1),MINT,4.7,7.)
		space *= Transform3D(Basis(Vector3.UP,.157)*Basis(Vector3.RIGHT,-.562),Vector3(0,1.91,0))
		_box(Vector3.ZERO,Vector3(5.84,2.92,.48),ALLOY,.74)
		_box(Vector3(0,0,.185),Vector3(5.78,2.827,.185),INK,ENAMEL)
		_box(Vector3(0,0,.271),Vector3(5.47,2.54,.058),Color("0a2935"),ENAMEL,.38)
		_box(Vector3(.0,.23,.305),Vector3(5.25,.028,.014),AQUA,ENAMEL,1.32)
		_box(Vector3(-.28,-.501,.305),Vector3(.023,1.18,.014),AQUA,ENAMEL,.89)
		_type("R E C A P",Vector3(0,.8,.323),.82,PAPER)
		for s: float in SIDES:
			for j in 10:
				var h := .124+.53*absf(sin(j*.784))
				_box(Vector3((1.42+j*.126)*s,.763,.308),Vector3(.076,h,.018),AQUA,ENAMEL,.92)
		_type("COLLAPSE",Vector3(-1.448,-.119,.323),.389,YOLK)
		_type("CRAWLERS",Vector3(1.153,-.119,.323),.389,MINT)
		timer_label = _type("",Vector3(-1.448,-.74,.323),.665,GLOW)
		_type("1,033,992",Vector3(1.153,-.74,.323),.665,PAPER)

	func _booth(index: int) -> void:
		var base := _place(-8.6+index*3.8,5.49)
		for side: float in SIDES:
			space = base*_place(1.351*side,0,PI if side>0 else 0.)
			_box(Vector3(0,.218,0),Vector3(.771,.436,2.192),INK,ENAMEL)
			_box(Vector3(0,.498,0),Vector3(.86,.209,2.296),WINE,VINYL)
			_box(Vector3(0,.545,0),Vector3(.872,.139,2.303),CHERRY,VINYL,.21)
			_box(Vector3(-.313,.918,0),Vector3(.219,1.018,2.292),CHERRY,VINYL,.19)
			for j in 10:
				_box(Vector3(-.167,.941,(j-4.5)*.219),Vector3(.148,.707,.202),_jitter(CHERRY,.054),VINYL,.153)
			_box(Vector3(-.28,1.398,0),Vector3(.317,.12,2.262),PAPER,VINYL,.21)
			_box(Vector3(-.28,1.464,0),Vector3(.209,.059,2.219),CHERRY,VINYL,.21)
			for t: float in SIDES:
				_box(Vector3(0,.461,1.151*t),Vector3(.849,.039,.016),ALLOY,.57,.48)
				_box(Vector3(-.32,.963,1.151*t),Vector3(.111,.837,.016),WINE,VINYL,.39)
			_box(Vector3(.39,.19,0),Vector3(.048,.103,2.201),ALLOY,.74,.17)
		space = base
		for s: float in SIDES:
			_drum(Vector3(0,.019,.662*s),.257,.201,.075,12,IRON,.67)
			_drum(Vector3(0,.094,.662*s),.072,.072,.752,8,ALLOY,.76)
		_box(Vector3(0,.835,0),Vector3(1.263,.084,2.156),ALLOY,.72,.15)
		_box(Vector3(0,.89,0),Vector3(1.237,.043,2.133),PAPER,ENAMEL,.16)
		space = base*_place(0,-.692,0,.915)
		_box(Vector3(0,.107,0),Vector3(.59,.213,.057),INK,.68)
		for s: float in SIDES:
			var tint := YOLK if s>0 else CHERRY
			_drum(Vector3(.126*s,0,.131),.066,.073,.219,8,tint,VINYL,.21)
			_drum(Vector3(.126*s,.219,.131),.073,.022,.116,8,tint,VINYL,.21)
		if index==1:
			# A throw left behind. Its lower edge folds down over the booth.
			space = base*_place(1.267,.18)
			for i in 12:
				var z := (i-6)*.094
				var hue := PAPER if i in [1,3,9] else AQUA
				_box(Vector3(.069,.639,z),Vector3(.859,.047,.091),hue,LINEN,.29)
				_box(Vector3(-.353,.533,z),Vector3(.038,.239,.091),hue,LINEN,.27)
				_box(Vector3(-.173,.399,z),Vector3(.389,.046,.091),hue,LINEN,.27)
			return
		space = base*_place(-.117,.394,.38,.88)
		_cup()
		space *= _place(.28,-.236)
		_box(Vector3(0,.038,0),Vector3(.334,.024,.419),CHALK,LINEN)

	func _weights() -> void:
		space = _place(7.,4.)
		_box(Vector3(0,.122,0),Vector3(2.652,.217,1.281),WOOD)
		for s: float in SIDES:
			for j in 3:
				_box(Vector3(0,.263+j*.173,s*.617),Vector3(2.629,.158,.078),_jitter(OAK),ENAMEL,.18)
				_box(Vector3(s*1.289,.263+j*.173,0),Vector3(.076,.159,1.263),_jitter(OAK),ENAMEL,.18)
			for t: float in SIDES:
				_box(Vector3(s*1.182,.373,t*.62),Vector3(.135,.691,.128),ALLOY,.79,.11)
				for y in [.153,.556]:
					_box(Vector3(s*1.182,y,t*.689),Vector3(.056,.056,.021),BRASS,.64,.28)
			for j in 3:
				var p := Vector3(s*.927,.231+j*.158,0)
				_drum(p,.311,.311,.157,12,INK,.56,.26)
				_drum(p+Vector3.UP*.053,.313,.313,.063,12,CLOTH,VINYL,.41)
				if j==2: _drum(p+Vector3.UP*.158,.097,.097,.011,10,ALLOY,.77)
		_box(Vector3(0,.426,.666),Vector3(1.612,.286,.034),PAPER,LINEN,.28)
		weights_title=_type("FREE  WEIGHTS",Vector3(0,.423,.692),.234,INK)
		# Two octagonal weights on the bottom of the box support the top one.
		for j in 3:
			var at := Vector3(0,.474 if j<2 else .855,(j-.5)*.518 if j<2 else 0.)
			space = _place(7.,4.)*Transform3D(Basis(Vector3.BACK,-PI*.5),at)
			_drum(Vector3.DOWN*.579,.055,.055,1.158,10,ALLOY,.75,.29)
			for s: float in SIDES:
				_drum(Vector3.UP*(.414*s-.116),.24,.24,.232,8,IRON,.59,.13)
				_drum(Vector3.UP*(.414*s-.039),.244,.244,.078,8,YOLK,.51,.36)
