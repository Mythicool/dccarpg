extends "res://scripts/world.gd"
## Floor two tutorial guild. The west doorway spans z = -3 to +3.
## Keep the east side free for boxes and the visitor.
const GUILD_FONT = preload("res://assets/fonts/cinzel-Cinzelwght.ttf")
const WALNUT = Color("4a2724")
const CHERRY = Color("81432e")
const HONEY = Color("c57b42")
const SAND = Color("ad9783")
const GILT = Color("ffcf76")
const NAVY = Color("153542")
const LEAF = Color("387b77")
const WINE = Color("792137")
const VERMILION = Color("c13e3c")
const PARCHMENT = Color("ffdd98")
const LAMP = Color("ffe4a6")
const BINDINGS = [CLOTH,WOOD,TEAL,WINE,NAVY,HONEY,OXIDE,CHERRY]
const SIDES = [-1.,1.]

func build() -> void:
	if material.shader: return
	material.shader = STONE
	rng.seed = 3502
	_parquet()
	_batch("Guild floor")
	_carpet()
	_batch("Woven compass")
	_panels(-10,-10,20,0.,true)
	_panels(-10,-3,7,PI/2.,true)
	_panels(-10,10,7,PI/2.,true)
	_panels(10,-10,20,-PI/2.,false)
	_panels(10,10,20,PI,false)
	_batch("Wainscot")
	for s: float in SIDES:
		for x in [4.74,7.94]:
			_case(s*x,-9.56,0.)
		_case(-9.56,6.23*s,PI/2.)
		_batch("Left stacks" if s<0 else "Right stacks")
		space = _place(-9.77,s*3.38)
		_lantern(MINT)
		_point(Vector3(.46,2.,0),MINT,3.8,4.9)
		_batch("Safe light")
	_sign()
	_batch("Guild name")
	_desk()
	_batch("Reception")
	_point(Vector3(0,3.3,-2.5),LAMP,5.7,8.2)
	_point(Vector3(0,4.1,4.3),LAMP,4.4,9.1)
	_point(Vector3(5,3.7,1.6),MINT,2.7,7.5)
	_point(Vector3(-5,3.1,0),BRASS,4.3,7.8)

func _parquet() -> void:
	_box(Vector3(0,-.192,0),Vector3(20,.36,20),WALNUT)
	# Alternate oak panels surrounded by a one-unit border of dressed stone.
	for i in 9:
		for j in 9:
			space = _place((i-4)*2,(j-4)*2,PI*.5*((i+j)%2))
			for k in 5:
				var hue := _jitter(Color("aa7351"),.111)
				_box(Vector3(0,-.021,(k-2)*.4),Vector3(1.985,.059,.392),hue,ENAMEL)
	for i in 4:
		space = _place(0,0,i*PI*.5)
		for j in 19:
			_box(Vector3(j-9.5,-.033,-9.5),Vector3(.983,.089,.985),_jitter(SAND))
		_box(Vector3(0,.012,-9.02),Vector3(18.2,.013,.068),OLD_GOLD,.56,.15)
		_box(Vector3(0,.012,-8.9),Vector3(17.84,.013,.031),WALNUT)

func _carpet() -> void:
	# Continue the oxblood runners and gold rings from the first guild.
	space = _place(0,.5)
	_box(Vector3(0,.021,0),Vector3(6.6,.021,12.8),WINE,LINEN,.096)
	for s: float in SIDES:
		for i in 3:
			var trim: Color = [OLD_GOLD,NAVY,GILT][i]
			var w: float = [.063,.231,.036][i]
			_box(Vector3(s*(3.17-i*.184),.034,0),Vector3(w,.009,12.32-i*.37),trim,LINEN,.18)
			_box(Vector3(0,.034,s*(6.21-i*.184)),Vector3(6.395-i*.37,.009,w),trim,LINEN,.18)
		for i in 50:
			_box(Vector3((i-24.5)*.129,.022,s*6.47),Vector3(.077,.014,rng.randf_range(.16,.24)),CHALK,LINEN)
		var base := space
		for i in 26:
			space = base*_place(s*2.989,(i-12.5)*.435,PI*.25)
			_box(Vector3(0,.044,0),Vector3(.132,.008,.132),GILT,LINEN,.16)
		for i in 13:
			space = base*_place((i-6)*.435,s*6.03,PI*.25)
			_box(Vector3(0,.044,0),Vector3(.132,.008,.132),GILT,LINEN,.16)
		# Taper the pattern at either end of the long runner.
		for i in range(-2,3):
			space = base*_place(i*.87,s*4.47,PI*.25)
			var span := .82-.219*absf(i)
			_box(Vector3(0,.037,0),Vector3(span,.008,span),OLD_GOLD,LINEN,.107)
			_box(Vector3(0,.044,0),Vector3(span-.106,.006,span-.106),NAVY,LINEN)
			_box(Vector3(0,.05,0),Vector3(span*.39,.005,span*.39),CLOTH,LINEN,.14)
		space = base
	_ring(2.51,2.57,.043,72,.018,GILT,LINEN,.12)
	_ring(2.23,2.49,.043,72,.01,NAVY,LINEN)
	_ring(2.16,2.21,.043,72,.012,BRASS,LINEN,.15)
	_ring(.0,.77,.047,8,0.,NAVY,LINEN)
	_ring(.49,.56,.051,16,0.,GILT,LINEN,.23)
	for i in 8:
		space = _place(0,.5,i*PI*.25)
		var tip := Vector3(0,.049,2.08 if i%2==0 else 1.58)
		var a := Vector3(0,.049,.65)
		for s: float in SIDES:
			var b := Vector3(s*.37,.049,.95)
			if s<0.: _quad(a,b,tip,tip,OLD_GOLD,LINEN,.12)
			else: _quad(a,tip,b,b,GILT,LINEN,.18)
		for j in 4:
			_box(_spoke(j*PI/16,2.35,.048),Vector3(.074,.01,.074),GILT,LINEN,.18)

func _panels(x: float,z: float,w: float,yaw: float,tall: bool) -> void:
	space = _place(x,z,yaw)
	var h := 3.81 if tall else .58
	_box(Vector3(w*.5,h*.5-.12,-.235),Vector3(w,h+.24,.46),NAVY,ENAMEL)
	for j in int(w):
		_box(Vector3(.5+j,.287,.016),Vector3(.91,.463,.091),_jitter(TEAL),ENAMEL)
		_box(Vector3(.5+j,.292,.06),Vector3(.773,.27,.028),NAVY,ENAMEL)
		if tall:
			for k in 6:
				_box(Vector3(.5+j,.95+k*.499,.026),Vector3(.989,.485,.126),_jitter(SAND),VINYL)
	for y: float in [.087,h]:
		_box(Vector3(w*.5,y,-.137),Vector3(w,.13,.665),WALNUT,ENAMEL)
		_box(Vector3(w*.5,y+.023,.193),Vector3(w,.044,.023),OLD_GOLD,.62,.146)
	_box(Vector3(w*.5,h+.085,-.114),Vector3(w,.056,.71),CHERRY,ENAMEL)

func _case(x: float,z: float,yaw: float) -> void:
	space = _place(x,z,yaw)
	_box(Vector3(0,1.71,-.234),Vector3(3.13,3.42,.173),WALNUT,ENAMEL)
	for s: float in SIDES:
		_box(Vector3(s*1.45,1.71,0),Vector3(.191,3.41,.68),CHERRY,ENAMEL)
		_box(Vector3(s*1.45,1.71,.34),Vector3(.051,3.43,.061),OLD_GOLD,.5,.14)
	for i in 6:
		var y := .18+i*.615
		_box(Vector3(0,y,0),Vector3(3.141,.117,.779),CHERRY,ENAMEL)
		_box(Vector3(0,y,.387),Vector3(3.14,.038,.027),HONEY,ENAMEL)
		if i==5: continue
		var start := -1.34
		while start<1.221:
			var w := minf(1.34-start,rng.randf_range(.119,.271))
			var h := rng.randf_range(.327,.481)
			var origin := Vector3(start+w*.5,y+.059,rng.randf_range(.087,.139))
			_box(origin+Vector3.UP*h*.5,Vector3(w-.012,h,.422),BINDINGS[rng.randi()%8],LINEN,.098)
			# A gilt band and paper head edge on each binding.
			_box(origin+Vector3(0,h*.74,.213),Vector3(w-.027,.034,.015),BRASS,.39,.16)
			_box(origin+Vector3(0,h,-.022),Vector3(w-.046,.012,.354),CHALK,LINEN)
			start+=w
	_box(Vector3(0,3.41,.028),Vector3(3.19,.128,.902),HONEY,ENAMEL)

func _lantern(glass: Color) -> void:
	_drum(Vector3.ZERO,.329,.268,.26,8,WALNUT,ENAMEL)
	_drum(Vector3.UP*.26,.193,.142,1.19,8,TEAL,ENAMEL)
	for y: float in [.242,1.31,1.47,2.29]:
		_drum(Vector3.UP*y,.241,.241,.074,8,BRASS,.53)
	_drum(Vector3.UP*1.543,.192,.237,.747,8,glass,ENAMEL,1.21)
	for i in 4:
		var a := PI*.5*i
		_bar(_spoke(a,.195,1.51),_spoke(a,.241,2.31),.04,WALNUT)
	_drum(Vector3.UP*2.364,.299,.052,.24,8,OLD_GOLD,.53)

func _sign() -> void:
	space = _place(0,-9.69)
	_box(Vector3(0,2.12,0),Vector3(5.69,1.45,.34),WALNUT,ENAMEL)
	_box(Vector3(0,2.12,.17),Vector3(5.45,1.25,.068),OLD_GOLD,.49,.18)
	_box(Vector3(0,2.12,.209),Vector3(5.34,1.142,.051),NAVY,ENAMEL)
	var signboard := _print_panel("Tutorial Guild",Vector3(0,2.11,.247),.539,GILT)
	signboard.font = GUILD_FONT
	for s: float in SIDES:
		space = _place(2.83*s,-9.36)
		_lantern(LAMP)
		_point(Vector3(0,2.46,.74),LAMP,3.2,5.8)
		space = _place(s*6.3,-8.36)
		_point(Vector3(0,3.1,.47),BRASS,3.6,5.9)

func _desk() -> void:
	space = _place(0,-4.)
	var base := space
	_box(Vector3(0,.53,0),Vector3(4.95,.958,1.215),WALNUT,ENAMEL)
	_box(Vector3(0,.131,0),Vector3(5.08,.165,1.333),CHERRY,ENAMEL)
	_box(Vector3(0,.991,0),Vector3(5.07,.174,1.371),CHERRY,ENAMEL)
	_box(Vector3(0,1.07,0),Vector3(5.14,.052,1.43),OLD_GOLD,.73,.18)
	_box(Vector3(0,1.132,0),Vector3(5.2,.086,1.5),HONEY,ENAMEL)
	_box(Vector3(0,1.185,.015),Vector3(2.53,.017,1.25),OLD_GOLD,.47)
	_box(Vector3(0,1.196,.015),Vector3(2.473,.013,1.2),NAVY,LINEN)
	for i in 3:
		var center := Vector3((i-1)*1.56,.552,.62)
		_box(center,Vector3(1.405,.591,.026),OLD_GOLD,.56)
		_box(center+Vector3.BACK*.022,Vector3(1.333,.518,.027),TEAL,ENAMEL)
		_box(center+Vector3.BACK*.042,Vector3(1.196,.381,.029),NAVY,ENAMEL)
		for s: float in SIDES:
			var peak := center+Vector3(.0,.146*s,.062)
			_bar(peak,center+Vector3(.231,0,.062),.028,BRASS,.62)
			_bar(peak,center+Vector3(-.231,0,.062),.028,BRASS,.62)
	for x in [-2.34,-.78,.78,2.34]:
		_box(Vector3(x,.554,.61),Vector3(.123,.768,.168),CHERRY,ENAMEL)
		for y in [.26,.846]:
			_box(Vector3(x,y,.612),Vector3(.176,.089,.19),BRASS,.6)
	space = base*_place(-.21,.049,-.102,1.205)
	_ledger()
	space = base*_place(.89,-.24,.15,1.207)
	_inkpot()
	for i in 4:
		space = base*_place(-1.729,.05,rng.randf_range(-.23,.23),1.175+i*.116)
		for y: float in [.009,.106]:
			_box(Vector3(0,y,0),Vector3(.687,.018,.878),BINDINGS[i],LINEN)
		_box(Vector3(0,.057,0),Vector3(.662,.077,.841),CHALK,LINEN)
		_box(Vector3(-.327,.057,0),Vector3(.055,.109,.87),BINDINGS[i],LINEN)
	_box(Vector3(0,.118,0),Vector3(.42,.009,.576),OLD_GOLD,.52,.2)
	_box(Vector3(0,.123,0),Vector3(.37,.007,.521),CLOTH,LINEN)
	space = base*_place(1.864,-.197,.18,1.175)
	# A fluted brass lamp with a green glass shade.
	_drum(Vector3.ZERO,.286,.219,.079,12,BRASS,.62)
	_drum(Vector3.UP*.079,.156,.068,.185,12,OLD_GOLD,.51)
	_drum(Vector3.UP*.264,.043,.049,.438,10,BRASS,.66)
	_drum(Vector3.UP*.581,.186,.17,.149,12,LAMP,ENAMEL,1.2)
	_drum(Vector3.UP*.684,.399,.383,.052,12,GILT,.45,.39)
	_drum(Vector3.UP*.736,.388,.209,.246,12,LEAF,ENAMEL,.68)
	for i in 6:
		var angle := i*PI/3.
		_bar(_spoke(angle,.386,.736),_spoke(angle,.21,.98),.014,OLD_GOLD,.6)
	_drum(Vector3.UP*.982,.214,.089,.072,12,OLD_GOLD,.67)
	_drum(Vector3.UP*1.054,.056,.004,.069,8,GILT,.53)
	_point(Vector3(0,.627,.109),LAMP,1.78,3.1)

func _ledger() -> void:
	var binding := space
	for s: float in SIDES:
		_box(Vector3(.332*s,.023,0),Vector3(.66,.044,.974),WINE,LINEN)
		_box(Vector3(.319*s,.073,0),Vector3(.632,.061,.913),CHALK,LINEN)
		# Curved leaves rise from the gutter and roll down at the fore edge.
		var fold := Vector3(.01*s,.113,0)
		var margin := Vector3.BACK*.459
		for i in 8:
			var u := (i+1)*.125
			var edge := Vector3((.01+u*.626)*s,.112+.068*sin(PI*u),0)
			space = binding
			if s>0: _quad(fold-margin,fold+margin,edge+margin,edge-margin,PARCHMENT,LINEN,.166)
			else: _quad(edge-margin,edge+margin,fold+margin,fold-margin,PARCHMENT,LINEN,.166)
			if i>0 and i<7:
				space *= Transform3D(Basis(Vector3.BACK,atan((edge.y-fold.y)/(edge.x-fold.x))),(fold+edge)*.5)
				for j in 11:
					if j==7 or i==6 and j%4==3: continue
					var ink := VERMILION if j==0 or i==1 and j<3 else WALNUT
					var width := rng.randf_range(.035,.079)
					_box(Vector3(0,.005,(j-5)*.064),Vector3(width,.006,.024 if j==0 else .011),ink,LINEN)
			fold = edge
	space = binding
	_box(Vector3(0,.124,.084),Vector3(.04,.014,1.037),VERMILION,LINEN)
	_bar(Vector3(0,.122,.604),Vector3(0,.031,.622),.031,VERMILION)

func _inkpot() -> void:
	_drum(Vector3.ZERO,.105,.145,.127,8,NAVY,ENAMEL)
	_drum(Vector3.UP*.127,.145,.076,.064,8,LEAF,ENAMEL)
	_drum(Vector3.UP*.191,.082,.082,.041,8,BRASS,.53)
	_drum(Vector3.UP*.232,.057,.057,.008,8,BLACK,ENAMEL)
	var stem := Vector3(.321,.79,-.203)
	var base := Vector3.UP*.234
	_bar(base,base+stem,.017,GILT,.38)
	for s: float in SIDES:
		var vane := base+stem*.297
		var shaft := vane
		for i in 12:
			var u := (i+1)/12.
			var p := base+stem*(.297+u*.703)
			var width := sin(PI*pow(u,.863))*.102
			if (s<0 and i in [1,5]) or (s>0 and i==3): width *= .66
			var tip := p+Vector3(.89*s,.44-.32*s,-.04)*width
			var ivory := MILK if s>0 else CHALK
			if s<0.: _quad(shaft,p,tip,vane,ivory,LINEN,.329)
			else: _quad(shaft,vane,tip,p,ivory,LINEN,.427)
			shaft = p
			vane = tip
