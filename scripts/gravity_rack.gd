extends Node3D
## Trailer deck at y=0, hitch at +Z. All motion follows the owner's simulation clock.
const KINDS := ["uno","jar","shredder","last"]
const CAPACITY := 3 # The fourth bundle is carried and placed by hand.
const RELEASE := .16
const SETTLE := .48
const EXIT := Vector3(0,.06,-1.74)
const SEAT := Vector3(0,1.051,1.036)
const PITCH := .53
const SIDES := [-1.,1.]
var muzzle: Node3D
var perch: Node3D
var _loads: Array[MeshInstance3D] = []
var _discs: MeshInstance3D
var _wheels: MeshInstance3D
var _catch: MeshInstance3D
var _spent := 0
var _age := SETTLE

func setup() -> void:
	if muzzle: return
	muzzle = _socket("Muzzle",EXIT)
	perch = _socket("Perch",SEAT)
	var forge := Forge.new()
	forge.material.shader = forge.STONE
	forge.rng.seed = 4017
	add_child(forge.frame())
	_discs = forge.weights()
	_wheels = forge.pulleys()
	_catch = forge.latch()
	add_child(_discs)
	add_child(_wheels)
	add_child(_catch)
	for kind in KINDS:
		var load_mesh := forge.round_mesh(kind)
		add_child(load_mesh)
		_loads.append(load_mesh)
	forge.free()
	_pose()

func _socket(label: String, at: Vector3) -> Node3D:
	var marker := Marker3D.new()
	marker.name = label
	marker.position = at
	add_child(marker)
	return marker

## Caller owns the detached instance. Radius .22, origin at center, -X roll toward -Z.
func payload(kind: String) -> Node3D:
	var i := KINDS.find(kind)
	if i < 0 or not muzzle: return null
	var copy := MeshInstance3D.new()
	copy.name = kind
	copy.mesh = _loads[i].mesh
	copy.material_override = _loads[i].material_override
	return copy

func set_spent(count: int) -> void:
	_spent = clampi(count,0,CAPACITY)
	_age = SETTLE
	if muzzle: _pose()

func fire(kind: String) -> void:
	var i := KINDS.find(kind)
	if i < _spent or not muzzle: return
	if i == CAPACITY:
		set_spent(CAPACITY)
		return
	_spent = i+1
	_age = 0.
	_pose()

func tick(delta: float) -> void:
	if _age >= SETTLE: return
	_age = minf(SETTLE,_age+maxf(delta,0.))
	_pose()

func _slot(index: float) -> Vector3:
	var z := -.92+index*PITCH
	return Vector3(0,.352+(z+1.22)*.175,z)

func _pose() -> void:
	# The latch kicks away first. Each plate stack descends by one notch and
	# the next load coasts up to the stop with a little rubber rebound.
	var kick := smoothstep(0.,.057,_age)*(1.-smoothstep(.16,.255,_age))
	var drop := smoothstep(.012,.205,_age)
	var feed := smoothstep(.108,.356,_age)
	var ring := maxf(0.,_age-.356)
	var rebound := sin(ring*PI/.124)*(1.-ring/.124)
	var index := _spent-1.+drop
	_discs.position.y = .64-.12*index-.022*rebound
	_wheels.position = Vector3(0,.338,-.974)
	_wheels.rotation.x = -.86*index-.1*rebound
	_catch.position = Vector3(0,.163,-1.193)
	_catch.rotation.x = -2.43*kick
	for i in _loads.size():
		var ball := _loads[i]
		var rolling := i == _spent-1 and _age < RELEASE
		ball.visible = rolling or (i >= _spent and i < CAPACITY)
		if rolling:
			var t := _age/RELEASE
			var travel := .54*t+.46*t*t
			ball.position = _slot(0.).lerp(EXIT,travel)
			ball.position.y += .067*sin(PI*travel)
			ball.rotation.x = -travel*4.07
		elif ball.visible:
			ball.position = _slot(i-_spent+1.-feed)
			ball.position.z -= .039*rebound
			ball.rotation.x = -.21*sin(feed*TAU)+.11*rebound

# Bake seven rack meshes plus the hand-placed bundle using the room geometry writer.
# Only the two weight stacks, pulleys, latch and individual loads need pivots.
class Forge extends "res://scripts/world.gd":
	const CHERRY := Color("c62430")
	const WINE := Color("791d28")
	const INK := Color("182531")
	const AQUA := Color("4fc2b4")
	const PAPER := Color("ffead1")
	const YOLK := Color("ffb532")
	const ALLOY := Color("afc1c5")
	const RED := Color("ff3723")
	const VIOLET := Color("b361ff")
	const COPPER := Color("c16b37")
	const HALO := Color("fff080")

	func finish(label: String) -> MeshInstance3D:
		_batch(label)
		var mesh := get_child(-1) as MeshInstance3D
		remove_child(mesh)
		return mesh

	func pipe(a: Vector3,b: Vector3,r: float,col: Color,glow:=.14) -> void:
		var prev := space
		space *= Transform3D(Basis(Quaternion(Vector3.UP,a.direction_to(b))),a)
		_drum(Vector3.ZERO,r,r,a.distance_to(b),8,col,.62,glow)
		space = prev

	# A lathe strip instead of stacked capped cylinders. Also closes the
	# underside on projectiles when they turn over in the air.
	func strip(r0: float,h0: float,r1: float,h1: float,col: Color,glow:=.1,edges:=16) -> void:
		for j in edges:
			var a := TAU*j/edges
			var b := TAU*(j+1)/edges
			_quad(_spoke(a,r1,h1),_spoke(b,r1,h1),_spoke(b,r0,h0),_spoke(a,r0,h0),col,.41,glow)

	func frame() -> MeshInstance3D:
		# Old booth cushioning, checkerboard trim and a pair of welded handrails.
		space = _place(0,1.036)
		_box(Vector3(0,.865,0),Vector3(.97,.087,.513),INK,.63)
		_box(Vector3(0,.94,0),Vector3(.946,.083,.50),WINE,VINYL,.17)
		_box(Vector3(0,.973,0),Vector3(.951,.022,.503),PAPER,VINYL,.36)
		for i in 5:
			_box(Vector3((i-2)*.179,1.01,0),Vector3(.174,.082,.46),CHERRY,VINYL,.27)
		_box(Vector3(0,1.06,.215),Vector3(.961,.214,.112),WINE,VINYL,.18)
		_box(Vector3(0,1.162,.215),Vector3(.966,.046,.119),CHERRY,VINYL,.34)
		space = Transform3D.IDENTITY
		for s: float in SIDES:
			var x := s*.438
			_box(Vector3(x,.419,1.11),Vector3(.092,.838,.093),INK,.6)
			_bar(Vector3(x,.046,.511),Vector3(x,.786,1.11),.063,ALLOY,.67)
			_box(Vector3(s*.592,.04,-.01),Vector3(.442,.08,2.47),WINE,.65,.12)
			_box(Vector3(s*.782,.084,-.028),Vector3(.038,.028,2.414),COPPER,.68,.27)
			pipe(Vector3(x,.087,-1.16),Vector3(x,.38,-.974),.04,ALLOY)
			pipe(Vector3(x,.087,-.637),Vector3(x,.38,-.974),.04,ALLOY)
			pipe(Vector3(x,.338,-.974),Vector3(.845*s,.338,-.974),.054,ALLOY)
			var post := Vector3(.656*s,.074,.734)
			_drum(post,.238,.207,.077,12,INK,.68,.18)
			_drum(post,.036,.036,1.047,10,ALLOY,.76,.29)
			_drum(post+Vector3.UP*1.023,.082,.07,.068,8,YOLK,.63,.46)
			pipe(post+Vector3.UP*1.016,Vector3(x,.883,1.107),.038,ALLOY)
			# Paired side cabinets support the inclined track.
			_box(Vector3(.573*s,.206,-.115),Vector3(.356,.243,1.041),INK,.65)
			space = Transform3D(Basis(Vector3.UP,s*PI*.5)*Basis(Vector3.RIGHT,-.91),Vector3(.658*s,.341,-.113))
			signboard()
			space = Transform3D.IDENTITY
		track()
		return finish("MOAB")

	func track() -> void:
		# Two slopes meet at the trailer sill. A reclaimed steel tray overhangs
		# the tail, with flared rails and yellow exit chevrons.
		for segment in 2:
			var tail := segment==1
			var start := Vector3(0,.132,-1.22)
			var end := Vector3(0,-.16,-1.74) if tail else Vector3(0,.524,1.02)
			var tilt := atan((end.y-start.y)/(end.z-start.z))
			var length := start.distance_to(end)
			space = Transform3D(Basis(Vector3.RIGHT,-tilt),(start+end)*.5)
			_box(Vector3(0,-.041,0),Vector3(.782,.076,length),ALLOY if tail else STEEL,.63,.17)
			_box(Vector3(0,-.007,0),Vector3(.539,.014,length),INK,.52,.11)
			for s: float in SIDES:
				_box(Vector3(.343*s,.052,0),Vector3(.088,.139,length),CHERRY,.43,.33)
				_box(Vector3(.343*s,.123,0),Vector3(.091,.015,length),YOLK,.64,.55)
				_box(Vector3(.126*s,.014,0),Vector3(.048,.038,length),ALLOY,.82,.31)
				if tail:
					for j in 3:
						var z := -.191+.176*j
						_bar(Vector3(0,.019,z-.052),Vector3(.228*s,.019,z+.054),.042,YOLK,.4)
				else:
					for j in 12:
						_box(Vector3(.343*s,.134,-1.045+j*.181),Vector3(.094,.011,.085),INK,.4)
			space = Transform3D.IDENTITY
		pipe(Vector3(-.413,.096,-1.237),Vector3(.413,.096,-1.237),.042,COPPER)

	# Hand-drawn block lettering in the mesh so the plate can tilt with the rig.
	func signboard() -> void:
		_box(Vector3.ZERO,Vector3(1.065,.463,.075),CHERRY,ENAMEL,.29)
		_box(Vector3(0,0,.041),Vector3(1.016,.411,.016),INK,ENAMEL,.13)
		for s: float in SIDES:
			_box(Vector3(0,.179*s,.053),Vector3(.955,.016,.012),YOLK,.64,.5)
			for k: float in SIDES:
				_box(Vector3(s*.476,k*.127,.055),Vector3(.035,.035,.011),ALLOY,.78,.26)
		var letters := [
			[[0,0,0,5],[0,5,1.55,2.43],[1.55,2.43,3.1,5],[3.1,5,3.1,0]],
			[[0,.62,0,4.38],[0,4.38,.62,5],[.62,5,2.48,5],[2.48,5,3.1,4.38],[3.1,4.38,3.1,.62],[3.1,.62,2.48,0],[2.48,0,.62,0],[.62,0,0,.62]],
			[[0,0,1.3,5],[1.3,5,1.8,5],[1.8,5,3.1,0],[.45,1.76,2.65,1.76]],
			[[0,0,0,5],[0,5,2.38,5],[2.38,5,3,4.35],[3,4.35,3,3.2],[3,3.2,2.26,2.55],[0,2.55,2.26,2.55],[2.26,2.55,3.1,1.9],[3.1,1.9,3.1,.62],[3.1,.62,2.49,0],[2.49,0,0,0]]
		]
		for i in letters.size():
			var base := Vector3(-.412+.221*i,-.123,.058)
			for stroke in letters[i]:
				var a := base+Vector3(stroke[0],stroke[1],0)*.049
				var b := base+Vector3(stroke[2],stroke[3],0)*.049
				var along := a.direction_to(b)
				var across := Vector3.BACK.cross(along)*.021
				a -= along*.014
				b += along*.014
				_quad(a-across,b-across,b+across,a+across,PAPER,ENAMEL,.84)

	func weights() -> MeshInstance3D:
		for s: float in SIDES:
			for j in 3:
				space = _place(.656*s,.734,0,.124*j)
				strip(.042,0,.211,0,INK)
				strip(.211,0,.246,.019,IRON)
				strip(.246,.019,.246,.045,INK)
				strip(.247,.045,.247,.086,CHERRY if j!=1 else YOLK,.39)
				strip(.246,.086,.246,.1,INK)
				strip(.246,.1,.217,.121,IRON)
				strip(.217,.121,.043,.121,INK)
			_ring(.177,.21,.122,16,.035,YOLK,.55,.41)
			_ring(.046,.094,.123,12,.0,ALLOY,.73,.27)
			for j in 3:
				space = _place(.656*s,.734,TAU*j/3,.37)
				_box(Vector3(.132,0,0),Vector3(.044,.009,.077),BLACK,VINYL)
		return finish("FreeWeights")

	func pulleys() -> MeshInstance3D:
		for s: float in SIDES:
			var axle := Transform3D(Basis(Vector3.BACK,-s*PI*.5),Vector3(.663*s,0,0))
			space = axle
			strip(.205,-.081,.261,-.081,INK)
			strip(.261,-.081,.292,-.063,COPPER,.35)
			strip(.292,-.063,.292,.046,INK)
			strip(.292,.046,.282,.086,CHERRY,.53)
			strip(.282,.086,.202,.086,COPPER,.33)
			strip(.202,.086,.205,-.081,IRON)
			_ring(.235,.264,.088,16,.058,YOLK,.56,.67)
			for j in 5:
				space = axle*_place(0,0,j*TAU/5)
				_box(Vector3(.135,0,0),Vector3(.171,.093,.046),ALLOY,.65,.28)
			_drum(Vector3.DOWN*.091,.108,.099,.196,10,WINE,.61,.18)
			_drum(Vector3.UP*.107,.077,.07,.053,6,YOLK,.58,.49)
		return finish("FeedWheels")

	func latch() -> MeshInstance3D:
		for s: float in SIDES:
			_bar(Vector3(.239*s,0,0),Vector3(.239*s,.207,0),.039,ALLOY,.69)
		_box(Vector3(0,.191,0),Vector3(.561,.068,.061),WINE,.41)
		for i in 4:
			_box(Vector3((i-1.5)*.133,.191,0),Vector3(.079,.074,.067),YOLK,.43,.52)
		return finish("Stop")

	func round_mesh(kind: String) -> MeshInstance3D:
		match kind:
			"uno": uno()
			"jar": jar()
			"shredder": shredder()
			"last": bundle()
		return finish(kind)

	func uno() -> void:
		# Turquoise enamel shell and a tilted aerial with a ruby pilot light.
		strip(0,-.22,.115,-.186,INK)
		strip(.115,-.186,.185,-.115,INK)
		strip(.185,-.115,.217,-.045,INK)
		strip(.217,-.045,.222,.006,AQUA,1.17)
		strip(.222,.006,.216,.052,INK)
		strip(.216,.052,.175,.134,AQUA,.5)
		strip(.175,.134,.124,.18,AQUA,.73)
		strip(.124,.18,0,.18,INK)
		_ring(.104,.119,.183,16,0.,JADE,.48,.82)
		_box(Vector3(0,.187,0),Vector3(.035,.012,.139),PAPER,ENAMEL,.99)
		_box(Vector3(0,.187,.061),Vector3(.092,.012,.024),PAPER,ENAMEL,.99)
		_box(Vector3(-.026,.187,-.052),Vector3(.043,.012,.029),PAPER,ENAMEL,.99)
		pipe(Vector3(.095,.118,.042),Vector3(.185,.241,.082),.012,ALLOY)
		_drum(Vector3(.185,.217,.082),.028,.026,.051,8,RED,.31,1.22)

	func jar() -> void:
		# Squat amber flask with a crimped neck and a bright meniscus.
		strip(0,-.219,.147,-.219,COPPER)
		strip(.147,-.219,.191,-.173,BRASS,.43)
		strip(.191,-.173,.197,.055,EMBER,.89)
		strip(.197,.055,.197,.089,HALO,.97)
		strip(.197,.089,.108,.144,YOLK,.64)
		strip(.108,.144,.108,.184,OLD_GOLD,.37)
		strip(.108,.184,.13,.184,BRASS,.69)
		strip(.13,.184,.13,.216,INK,.23)
		strip(.13,.216,0,.216,PAPER,.51)
		_ring(.045,.108,.219,12,.023,CHERRY,.5,.47)
		for h: float in [-.126,.013]:
			_drum(Vector3.UP*h,.202,.202,.025,16,WINE,.53,.16)
		for s: float in SIDES:
			pipe(Vector3(.169*s,.087,0),Vector3(.12*s,.185,0),.017,ALLOY)
			pipe(Vector3(.169*s,.087,0),Vector3(.189*s,-.135,0),.017,ALLOY)
			_box(Vector3(.078*s,-.034,.18),Vector3(.029,.114,.021),HALO,ENAMEL,.96)

	func shredder() -> void:
		strip(0,-.219,.127,-.147,INK)
		strip(.127,-.147,.179,-.058,VIOLET,.88)
		strip(.179,-.058,.179,.047,INK)
		strip(.179,.047,.135,.148,VIOLET,1.09)
		strip(.135,.148,.066,.203,INK)
		strip(.066,.203,0,.203,VIOLET,1.58)
		for row in 2:
			var y := row*.101-.056
			for j in 9:
				var a := (j+row*.5)*TAU/9
				var p := _spoke(a,.152,y)
				var tip := _spoke(a+.065,.256,y+.032)
				var q := _spoke(a+.64,.154,y)
				var edge := Vector3.DOWN*.057
				_quad(p,q,tip,tip,ALLOY,.82,.41)
				_quad(q,q+edge,tip+edge,tip,VIOLET,.74,1.06)
				_quad(p,tip,tip+edge,p+edge,PAPER,.69,.44)
				_quad(p+edge,tip+edge,q+edge,q+edge,IRON,.67,.31)
		_ring(.077,.121,.164,9,.087,PAPER,.62,.67)

	func bundle() -> void:
		# A separate, hand-placed bundle. The exposed paper ends and two
		# bright bands distinguish it from the three objects on the conveyor.
		space = Transform3D(Basis(Vector3.BACK,-PI*.5),Vector3.ZERO)
		strip(0,-.237,.106,-.237,INK)
		strip(.106,-.237,.106,.237,INK)
		strip(.106,.237,0,.237,INK)
		for i in 8:
			var p := _spoke(i*TAU/8.,.159)
			_drum(p+Vector3.DOWN*.202,.061,.061,.404,8,RED if i%2==0 else CHERRY,.22,.59)
			for s: float in SIDES:
				_drum(p+Vector3.UP*(s*.202-.006),.051,.05,.012,8,PAPER,.21,.46)
				_drum(p+Vector3.UP*(s*.208-.006),.027,.026,.012,8,WINE,.36,.18)
		for h: float in [-.098,.098]:
			strip(.198,h-.04,.224,h-.029,BRASS,.41)
			strip(.224,h-.029,.224,h+.029,INK)
			strip(.224,h+.029,.198,h+.04,BRASS,.41)
			strip(.226,h-.013,.226,h+.013,YOLK,.7)
		_box(Vector3(.18,0,0),Vector3(.08,.139,.136),WINE,.42,.22)
		_box(Vector3(.225,0,0),Vector3(.013,.072,.074),RED,ENAMEL,1.6)
