extends RefCounted
## Chapter 41. Both sets use the same 18 × 14 footprint, with an open west
## entrance. Model state always comes from the story, including on restore.
var prep: Interior
var cabin: Interior

func kitchen(parent: Node3D, center: Vector3) -> Node3D:
	if not is_instance_valid(prep):
		prep = Interior.new()
		prep.name = "IndustrialKitchen"
		parent.add_child(prep)
		prep.position = center
		prep.setup_prep()
		prep.set_process(false)
	return prep

func trailer(parent: Node3D, center: Vector3) -> Node3D:
	if not is_instance_valid(cabin):
		cabin = Interior.new()
		cabin.name = "RentalBoat"
		parent.add_child(cabin)
		cabin.position = center
		cabin.setup_cabin()
		cabin.set_process(false)
	return cabin

func rewards(remaining: int) -> void:
	if is_instance_valid(prep):
		prep.silver.visible = remaining >= 2
		prep.gold.visible = remaining >= 1
		prep.second_gold.visible = remaining >= 1

func update(time: float, toast_count: int) -> void:
	if is_instance_valid(prep):
		if prep.previous_count == 2 and toast_count == 1:
			prep.pop_start = time
		prep.previous_count = toast_count
		prep.near_slice.visible = toast_count >= 2
		prep.far_slice.visible = toast_count >= 1
		# Plunger releases the remaining slice. Leave the base inside the slot.
		var phase := clampf((time-prep.pop_start)/.34,0.,1.)
		prep.far_slice.position.y = -.21*cos(phase*TAU)*(1.-phase) if toast_count==1 else 0.
		var t := fposmod(time*.85, 1.)
		prep.drip.position.y = -1.99*t*t
		prep.drip.visible = t < .98
	if is_instance_valid(cabin):
		cabin.meter.scale.y = .61+.21*sin(time*5.)+.12*sin(time*7.2)
		cabin.lamp.light_energy = 1.75+.25*sin(time*5.)

class Interior extends "res://scripts/world.gd":
	const FONT = preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
	const SIDES = [-1.,1.]
	const INK = Color("13212d")
	const ALLOY = Color("8398a1")
	const FROST = Color("c2dce1")
	const JAFFA = Color("ff813d")
	const EGG = Color("ffeaab")
	const SEA = Color("235473")
	const ICE = Color("73e4ff")
	const OXBLOOD = Color("8b3241")
	const GREY = Color("4a6570")
	var near_slice: MeshInstance3D
	var far_slice: MeshInstance3D
	var silver: MeshInstance3D
	var gold: MeshInstance3D
	var second_gold: MeshInstance3D
	var drip: MeshInstance3D
	var meter: MeshInstance3D
	var lamp: OmniLight3D
	var previous_count := -1
	var pop_start := -INF

	func setup_prep() -> void:
		rng.seed = 4101
		material.shader = STONE
		_pass()
		_batch("KitchenPass")
		_wash()
		_batch("WetRoom")
		_drum(Vector3(-6,2.27,-5.17),.042,.008,.11,7,ICE,ENAMEL,.63)
		_batch("LastDrop")
		drip = get_child(-1)
		_toaster()
		_batch("Toaster")
		near_slice = _toast(1.)
		far_slice = _toast(-1.)
		silver = _case(2.16,false)
		gold = _case(3.72,true)
		second_gold = gold.duplicate()
		second_gold.name = "CompanionSapperBox"
		second_gold.position.x = 1.51
		add_child(second_gold)
		_bench()
		_batch("GroomingBench")
		_point(Vector3(-5.3,3.8,-3.5),ICE,4.4,6.)
		_point(Vector3(-1.6,3.4,-3.9),EGG,5.6,6.2)
		_point(Vector3(3.8,3.6,-3.7),MILK,6.3,6.7)
		_point(Vector3(5.9,2.6,.3),EGG,4.3,6.)
		_point(Vector3(-1.,3.5,3.6),MINT,4.,8.)

	func _sign(caption: String, at: Vector3, height: float, col: Color) -> void:
		var label := _print_panel(caption,at,height,col)
		label.font = FONT

	func _pass() -> void:
		_box(Vector3(1.1,1.7,-6.53),Vector3(10.5,3.4,.36),GREY,ENAMEL)
		for x in 26:
			for y in 5:
				var tint := TEAL if y==3 else MILK
				_box(Vector3(-3.9+x*.4,1.2+y*.32,-6.32),Vector3(.387,.308,.061),_jitter(tint,.08),ENAMEL,.12)
		# Continuous stainless work surface, with the warming oven between drawers.
		_box(Vector3(1.1,.51,-5.27),Vector3(10.4,.96,1.88),GREY,.7)
		_box(Vector3(1.1,1.,-5.27),Vector3(10.52,.1,2.03),ALLOY,.78,.13)
		_box(Vector3(1.1,1.,-4.243),Vector3(10.51,.044,.031),FROST,.61,.25)
		for i in 8:
			var x := -3.45+i*1.3
			if i==3:
				_box(Vector3(x,.536,-4.29),Vector3(1.26,.88,.12),INK,.74)
				_box(Vector3(x,.386,-4.218),Vector3(1.08,.46,.05),BLACK,VINYL)
				_box(Vector3(x,.685,-4.155),Vector3(1.18,.064,.11),FROST,.78)
				for k in 4:
					_box(Vector3(x-.43+k*.28,.839,-4.202),Vector3(.14,.13,.109),JAFFA if k==3 else ALLOY,.53,.32)
				for s:float in SIDES:
					space = _place(x,-5.23+s*.403)
					_drum(Vector3.UP*1.053,.365,.38,.035,20,INK,.66)
					for k in 3: _ring(.085+k*.091,.133+k*.091,1.094,20,.009,STEEL,.69)
				space = Transform3D.IDENTITY
			else:
				for j in 3:
					_box(Vector3(x,.266+.28*j,-4.311),Vector3(1.274,.258,.144),_jitter(ALLOY,.07),.68)
					_box(Vector3(x,.302+.28*j,-4.212),Vector3(.65,.071,.063),INK,.85)
		# Hood ducts, grease filters, task lights and a rail of skillets.
		for x in [-2.,2.95]:
			_box(Vector3(x,3.26,-6.1),Vector3(1.56,.7,.8),GREY,.72)
			_box(Vector3(x,2.917,-5.977),Vector3(4.56,.42,.965),ALLOY,.68)
			for k in 21:
				_box(Vector3(x-2.+k*.2,2.922,-5.488),Vector3(.142,.17,.046),INK,.33)
			_box(Vector3(x,2.689,-5.55),Vector3(4.31,.067,.177),EGG,ENAMEL,1.6)
		_box(Vector3(1.,2.28,-6.084),Vector3(3.54,.067,.092),INK,.81)
		for i in 4:
			var x := -.26+.77*i
			_bar(Vector3(x,2.32,-6.04),Vector3(x,1.715,-5.96),.076,INK,.68)
			space = Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(x,1.68,-6.068))
			_drum(Vector3.ZERO,.247,.291,.145,16,ALLOY if i%2 else OAK,.7)
			_drum(Vector3.UP*.147,.245,.246,.009,16,IRON,.69)
		space = Transform3D.IDENTITY
		# A drained trough and rubber grates keep the walkable aisle clear.
		for x in [-2.,3.]:
			_box(Vector3(x,.039,-3.),Vector3(3.24,.017,1.62),TEAL,VINYL,.12)
			for k in 19:
				_box(Vector3(x+(k-9)*.158,.05,-3.),Vector3(.07,.01,1.39),INK,VINYL,.15)
		_box(Vector3(.1,.034,3.85),Vector3(12.1,.012,.55),INK,.75)
		for i in 90:
			_box(Vector3(-5.88+i*.134,.044,3.85),Vector3(.092,.014,.54),ALLOY,.66,.14)
		for i in 3:
			var x := -5.8+4.38*i
			_box(Vector3(x,.45,5.99),Vector3(4.22,.88,1.38),GREY,.57)
			_box(Vector3(x,.918,5.99),Vector3(4.31,.08,1.48),ALLOY,.73)
			for j in 2:
				var dx := x-.995+j*1.99
				_box(Vector3(dx,.973,5.99),Vector3(1.84,.052,1.24),FROST,.65)
				_box(Vector3(dx,1.001,5.99),Vector3(1.7,.03,1.1),INK,.66)
				for k in 6:
					_box(Vector3(dx-.635+.254*k,1.027,5.99),Vector3(.1,.036,.955),GREY,.8)

	func _wash() -> void:
		space = _place(-6,-5.)
		_box(Vector3(0,1.59,-1.28),Vector3(3.3,3.18,.26),TEAL,ENAMEL)
		_box(Vector3(0,.108,-.04),Vector3(3.19,.178,2.22),FROST,ENAMEL)
		for i in 7:
			for j in 5:
				_box(Vector3((i-3)*.43,.19,(j-2)*.417-.04),Vector3(.418,.048,.395),_jitter(ALLOY,.1),ENAMEL)
		# The drawn-back curtain leaves the dripping shower visible from above.
		_bar(Vector3(-1.47,2.81,-1.22),Vector3(-1.47,2.81,.84),.071,ALLOY,.8)
		for j in 11:
			var x := -1.46+.059*(j%2)
			_box(Vector3(x,1.46,.779-j*.136),Vector3(.139,2.46,.138),MILK if j%2 else ALLOY,LINEN,.22)
			_box(Vector3(x,2.72,.779-j*.136),Vector3(.059,.218,.06),IRON,.66)
		_bar(Vector3(0,.69,-1.07),Vector3(0,2.59,-1.07),.095,FROST,.81)
		_bar(Vector3(0,2.58,-1.07),Vector3(0,2.58,-.17),.102,FROST,.75)
		_drum(Vector3(0,2.343,-.17),.288,.066,.258,16,ALLOY,.76)
		_drum(Vector3(0,2.329,-.17),.292,.292,.062,16,FROST,.66)
		for s:float in SIDES:
			_box(Vector3(s*.27,1.24,-1.04),Vector3(.22,.22,.174),ICE if s<0 else JAFFA,ENAMEL,.36)
		_bar(Vector3(.58,1.8,-1.01),Vector3(1.43,1.8,-1.01),.076,ALLOY,.8)
		_box(Vector3(1.,1.287,-.911),Vector3(.64,1.066,.115),MILK,LINEN,.18)
		for k in 2:
			_box(Vector3(1.,.854+.096*k,-.85),Vector3(.646,.038,.025),JAFFA,LINEN,.15)
		space = _place(-6,-5.17).scaled_local(Vector3(1.36,1.,.83))
		_drum(Vector3.UP*.22,.62,.637,.012,19,SEA,VINYL,.13)
		_ring(.282,.305,.238,18,.028,ICE,ENAMEL,.41)
		_ring(.413,.425,.239,18,.091,FROST,ENAMEL,.34)
		for i in 5:
			var s := -1. if i%2 else 1.
			space = _place(-6.38+.32*i+.17*s,-3.72+.415*i,-.39+.16*s).scaled_local(Vector3(.65,1.,1.))
			_drum(Vector3.UP*.04,.185,.2,.012,11,SEA,VINYL,.055)
			_drum(Vector3(0,.04,-.228),.097,.102,.011,9,SEA,VINYL,.08)
			for k in 4:
				_drum(Vector3((k-1.5)*.101,.04,.22),.036,.043,.012,7,SEA,VINYL,.09)

	func _toaster() -> void:
		space = _place(-2.,-4.98,0.,1.05)
		_box(Vector3(0,.06,0),Vector3(1.25,.12,.79),INK,.64)
		_box(Vector3(0,.343,0),Vector3(1.38,.487,.845),ALLOY,.82,.21)
		_box(Vector3(0,.586,0),Vector3(1.31,.093,.799),GREY,.74,.14)
		for s:float in SIDES:
			_box(Vector3(0,.634,.184*s),Vector3(1.087,.022,.21),BLACK,.73)
			for k:float in SIDES:
				_box(Vector3(0,.665,.184*s+.124*k),Vector3(1.16,.066,.043),FROST,.68,.33)
				_box(Vector3(.558*k,.665,.184*s),Vector3(.044,.066,.217),FROST,.68,.33)
				_box(Vector3(0,.648,.184*s+.076*k),Vector3(1.034,.012,.022),JAFFA,ENAMEL,.92)
		_box(Vector3(.706,.358,0),Vector3(.04,.386,.093),INK,.72)
		_box(Vector3(.823,.454,0),Vector3(.278,.095,.132),FROST,.67,.12)
		_box(Vector3(.949,.454,0),Vector3(.176,.138,.291),INK,.67)
		_box(Vector3(.949,.53,0),Vector3(.125,.024,.206),JAFFA,ENAMEL,.97)
		_box(Vector3(.411,.259,.436),Vector3(.126,.083,.044),JAFFA,ENAMEL,1.24)
		for i in 5:
			_box(Vector3(-.517+i*.089,.242,.427),Vector3(.036,.137,.027),GREY,.65)
		space = Transform3D(Basis(Vector3.RIGHT,-.45),Vector3(-2.,3.071,-5.377))
		_box(Vector3.ZERO,Vector3(2.98,.661,.131),INK,ENAMEL)
		_sign("MANA  TOAST",Vector3(0,.012,.082),.424,EGG)
		space = Transform3D.IDENTITY

	func _toast(side: float) -> MeshInstance3D:
		space = _place(-2.,-4.98+side*.184,0.,1.691)
		var a := Vector3(-.46,-.121,0)
		var b := Vector3(.46,-.121,0)
		var c := Vector3(-side*.242,.504-.09*side,0)
		var lift := Vector3.BACK*.052
		var mid := (a+b+c)/3.
		for s:float in SIDES:
			var off := lift*s
			_quad(a+off,b+off,c+off,c+off,Color("ab581b"),LINEN,.26)
			var aa := a.lerp(mid,.21)+off*1.06
			var bb := b.lerp(mid,.21)+off*1.06
			var cc := c.lerp(mid,.21)+off*1.06
			_quad(aa,bb,cc,cc,Color("251d20"),LINEN)
			var end := a if s<0 else b
			_quad(end-lift,end+lift,c+lift,c-lift,Color("5f311f"),LINEN)
		_batch("ToastNear" if side>0 else "ToastFar")
		return get_child(-1)

	func _case(x: float, is_gold: bool) -> MeshInstance3D:
		var metal := BRASS if is_gold else FROST
		var tint := OLD_GOLD if is_gold else ALLOY
		space = _place(x,-4.99,-.105 if is_gold else .094,1.052)
		_box(Vector3(0,.239,0),Vector3(1.184,.478,.824),tint,.65,.19)
		_box(Vector3(0,.481,0),Vector3(1.219,.078,.876),INK,.73)
		_box(Vector3(0,.596,0),Vector3(1.198,.17,.863),metal,.68,.31)
		_box(Vector3(0,.684,0),Vector3(1.154,.018,.817),tint,.69,.29)
		for s:float in SIDES:
			_box(Vector3(s*.416,.363,0),Vector3(.126,.714,.908),metal,.72,.27)
			_box(Vector3(s*.416,.369,.464),Vector3(.048,.371,.031),INK,.69)
		_box(Vector3(0,.45,.469),Vector3(.277,.237,.082),metal,.72,.27)
		_box(Vector3(0,.45,.514),Vector3(.062,.127,.02),INK)
		_ring(.172,.231,.704,8,.041,INK,.61)
		_box(Vector3(0,.706,0),Vector3(.141,.027,.156),EGG if is_gold else MINT,ENAMEL,.77)
		_batch("SapperBox" if is_gold else "MechanicBox")
		return get_child(-1)

	func _bench() -> void:
		space = _place(7.25,0.,-PI*.5)
		_box(Vector3(0,.302,0),Vector3(4.55,.534,1.73),OAK,.31)
		_box(Vector3(0,.609,0),Vector3(4.64,.121,1.82),BRASS,.61)
		for i in 3:
			_box(Vector3((i-1)*1.49,.774,0),Vector3(1.46,.24,1.699),OXBLOOD,LINEN,.22)
		# A towel and a wooden paddle brush, bristle side up.
		_box(Vector3(0,.926,0),Vector3(1.29,.065,1.323),MILK,LINEN,.2)
		for s:float in SIDES:
			_box(Vector3(0,.966,.519*s),Vector3(1.24,.024,.047),TEAL,LINEN)
		space *= _place(.179,.094,.64,.96)
		_box(Vector3(-.329,.074,0),Vector3(.658,.139,.125),WOOD,.21)
		_box(Vector3(.148,.084,0),Vector3(.573,.16,.374),OAK,.31)
		for i in 7:
			for j in 4:
				_box(Vector3(-.078+i*.074,.195,(j-1.5)*.082),Vector3(.035,.106,.042),INK,.59)

	func setup_cabin() -> void:
		rng.seed = 4102
		material.shader = STONE
		_hull()
		_batch("WatertightCabin")
		_deck_marks()
		_batch("CompassMat")
		_rig()
		_batch("ProductionRig")
		# Local origin at the meter's center so it pulses in both directions.
		for k in 33:
			var strength := .144+.786*pow(sin(float(k)*.65),2.)*sin((k+1)*PI/34.)
			_box(Vector3((k-16)*.126,0,0),Vector3(.084,strength,.024),JAFFA if k==16 else ICE,ENAMEL,1.22)
		_batch("Signal")
		meter = get_child(-1)
		meter.transform = Transform3D(Basis(Vector3.RIGHT,-.23),Vector3(0,2.15,-5.72))
		lamp = _point(Vector3(0,2.39,-4.57),ICE,3.5,5.)
		for s:float in SIDES:
			_point(Vector3(s*5.,3.3,-3.16),ICE,5.6,7.7)
			_point(Vector3(s*4.,2.8,3.48),FROST,3.7,6.9)

	func _hull() -> void:
		_box(Vector3(0,1.825,-6.47),Vector3(17.47,3.65,.39),INK,.58)
		for i in 13:
			var x := (i-6)*1.315
			_box(Vector3(x,1.795,-6.234),Vector3(1.272,3.52,.126),_jitter(SEA),.58,.17)
			for y in [.25,3.36]:
				_box(Vector3(x,y,-6.146),Vector3(1.319,.155,.149),ALLOY,.72)
				for s:float in SIDES:
					_box(Vector3(x+s*.478,y,-6.044),Vector3(.112,.107,.102),INK,.7)
		for x in [-6.74,-4.39,4.39,6.74]:
			space = Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(x,2.04,-6.21))
			_drum(Vector3.ZERO,1.047,.998,.208,32,INK,.65)
			_ring(.793,.968,.217,32,.004,ALLOY,.78,.18)
			_drum(Vector3.UP*.212,.795,.795,.021,32,Color("356594"),VINYL,.44)
			_ring(.733,.795,.242,32,.012,ICE,ENAMEL,.73)
			for i in 12:
				_drum(_spoke(TAU*i/12.,.89,.224),.06,.043,.054,6,INK,.67)
			for j in 5:
				var z := -.095+j*.126
				var w := sqrt(.707*.707-z*z)
				_box(Vector3(0,.245,z),Vector3(2.*w,.017,.085),SEA if j%2 else ICE,VINYL,.36)
			space = _place(x,-5.163)
			_box(Vector3(0,.39,0),Vector3(2.16,.75,1.39),INK,.6)
			_box(Vector3(0,.82,0),Vector3(2.206,.15,1.438),GREY,.61)
			for s:float in SIDES:
				_box(Vector3(s*.8,.42,0),Vector3(.153,.846,1.438),ALLOY,.72)
			_box(Vector3(0,.536,.716),Vector3(.452,.142,.061),FROST,.73)
		# Low foreground rail with compact life rings. No high geometry
		# between the orthographic camera and an interaction.
		space = Transform3D.IDENTITY
		_box(Vector3(0,.315,6.22),Vector3(17.49,.614,.33),SEA,.46)
		_box(Vector3(0,.669,6.22),Vector3(17.53,.11,.405),ALLOY,.73)
		for i in 9:
			_box(Vector3((i-4)*2.,.493,6.22),Vector3(.153,.983,.375),INK,.65)
		for s:float in SIDES:
			space = _place(s*5.11,5.81)
			_box(Vector3(0,.427,0),Vector3(2.2,.843,1.63),GREY,.58)
			for j in 16:
				var a := j*TAU/16.
				var b := (j+1)*TAU/16.
				var tint := FROST if j%4==0 else JAFFA
				_quad(_spoke(a,.45,1.045),_spoke(b,.45,1.045),_spoke(b,.734,1.045),_spoke(a,.734,1.045),tint,VINYL,.26)
				for r in [.45,.734]:
					_quad(_spoke(a,r,.849),_spoke(b,r,.849),_spoke(b,r,1.045),_spoke(a,r,1.045),tint,VINYL,.17)
		space = _place(7.41,.15,-PI*.5)
		_box(Vector3(0,.331,0),Vector3(6.31,.617,1.94),INK,.66)
		for i in 4:
			_box(Vector3((i-1.5)*1.52,.73,0),Vector3(1.497,.253,1.882),SEA,VINYL,.25)
			_box(Vector3((i-1.5)*1.52,.981,-.761),Vector3(1.497,.696,.417),GREY,VINYL,.18)

	func _deck_marks() -> void:
		space = _place(0,.7)
		_drum(Vector3.UP*.031,3.55,3.55,.015,64,INK,VINYL,.14)
		_ring(3.31,3.48,.052,64,.011,FROST,VINYL,.31)
		_ring(2.62,2.68,.054,48,.012,ICE,VINYL,.52)
		_ring(1.54,1.68,.056,48,.012,SEA,VINYL,.35)
		for i in 32:
			var a := i*TAU/32.
			var tint := JAFFA if i==0 else FROST if i%4==0 else SEA
			space = _place(0,.7,-a)
			_box(Vector3(3.,.057,0),Vector3(.406 if i%4==0 else .221,.012,.082),tint,ENAMEL,.36)
			if i%4: continue
			var tip := Vector3(2.54 if i%8==0 else 1.78,.061,0)
			var hub := Vector3(.26,.061,0)
			var corner := Vector3(.65,.061,.277)
			_quad(hub,corner,tip,tip,tint,VINYL,.21)
			_quad(hub,tip,corner-Vector3.BACK*.554,corner-Vector3.BACK*.554,GREY,VINYL,.24)
		_drum(Vector3.UP*.068,.329,.329,.009,16,SEA,VINYL,.26)

	func _rig() -> void:
		space = Transform3D(Basis(Vector3.RIGHT,-.23),Vector3(0,2.15,-5.72))
		_box(Vector3(0,0,-.224),Vector3(6.22,2.85,.315),ALLOY,.64)
		_box(Vector3(0,0,-.096),Vector3(6.01,2.63,.13),INK,ENAMEL,.14)
		_sign("SENEGAL   PRODUCTION   SYSTEMS,   UNLIMITED",Vector3(0,.833,-.013),.304,FROST)
		_sign("STANDBY",Vector3(0,-.812,-.013),.413,JAFFA)
		for s:float in SIDES:
			_box(Vector3(0,.589*s,-.021),Vector3(5.23,.026,.022),SEA,ENAMEL,.79)
			_box(Vector3(2.853*s,0,-.018),Vector3(.083,2.167,.028),ICE,ENAMEL,.65)
		# A separate portable projector on a folding tripod.
		space = _place(2.21,-4.53,.38)
		for j in 3:
			var foot := _spoke(TAU*j/3.,.653,.079)
			_bar(foot,Vector3.UP*1.523,.105,ALLOY,.86)
			_bar(foot.lerp(Vector3.UP*1.523,.411),Vector3.UP*.475,.069,INK,.66)
			_drum(foot-Vector3.UP*.044,.131,.084,.138,8,INK,.69)
		_drum(Vector3.UP*1.353,.222,.248,.187,12,GREY,.66)
		_box(Vector3(0,1.861,0),Vector3(.779,.68,.811),INK,.6)
		_box(Vector3(0,2.223,0),Vector3(.803,.124,.854),GREY,.72)
		_box(Vector3(0,2.313,0),Vector3(.281,.063,.183),JAFFA,ENAMEL,1.1)
		space *= Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(0,1.862,.38))
		_drum(Vector3.ZERO,.298,.276,.274,20,ALLOY,.69)
		_drum(Vector3.UP*.271,.24,.214,.081,20,INK,.67)
		_drum(Vector3.UP*.349,.187,.159,.034,20,ICE,ENAMEL,1.29)
