extends "res://scripts/level_two.gd"
## Separate batches for the long patrol road and the two enclosed sets.
const Galley=preload("res://scripts/galley.gd")
const Column=preload("res://scripts/column.gd")
const Mount=preload("res://scripts/outrider.gd")
const KITCHEN=Vector2(1419.,95.)
const TRAILER=Vector2(1459.,95.)
const RUST=Color("98422d")
const SEA=Color("216268")
const BRIGHT=Color("ffe6ac")
var rooms=Galley.new()
var convoy=Column.new()
var train=Node3D.new()
var mount=Mount.new()
var animal:Node3D
var ashes=[]
var telegraph
var flames=Node3D.new()


func setup_route(ch):
	material.shader=STONE
	rng.seed=4136
	add_child(flames)
	for i in 10:
		var flare=ShaderMaterial.new()
		flare.shader=FIRE
		flare.set_shader_parameter("phase",1.73*i)
		flare.set_shader_parameter("hue",Color("ff480e"))
		var quad=QuadMesh.new()
		quad.size=Vector2(1.35,rng.randf_range(1.75,2.63))
		ch.g.fx.geo(flames,quad,flare,_spoke(2.4*i,.34*sqrt(i),quad.size.y*.52))
	var flame_light=OmniLight3D.new()
	flame_light.position=Vector3.UP*1.62
	flame_light.light_color=Color("ff852d")
	flame_light.light_energy=5.6
	flame_light.omni_range=4.7
	flames.add_child(flame_light)
	add_child(train)
	convoy.build(train)
	animal=mount.build(self)
	animal.hide()
	for i in [12,13]:
		var nest=ch.e.road.clutch[i]
		space=_place(nest.position.x,nest.position.z)
		for j in 24:
			var p=Vector3(rng.randfn(0.,.58),.068+rng.randf()*.012,rng.randfn(0.,.46))
			var r=rng.randf_range(.23,.66)
			_drum(p,r,r*.78,.04,8,Color("2b2630"))
			_box(p+Vector3.UP*.065,Vector3(.24,.06,.05),EMBER,.15,.55)
		_batch("Burned cells")
		ashes.append(get_child(-1))
	for i in 3:
		var x=1374.+i*12.
		tiles(Rect2(x,90,12,10))
		_batch("Patrol tiles")
		blocks(x,90.,12.,0.,true)
		blocks(x+12.,100.,12.,PI,false)
		space=_place(x,90.)
		for side in [1.,9.]:
			_box(Vector3(6.,.039,side),Vector3(12,.052,1.28),SEA,.26)
			for s in [-1.,1.]:
				_box(Vector3(6.,.076,side+s*.5),Vector3(12,.045,.08),BRASS,.52)
			for j in 24:
				_bar(Vector3(j*.5,.082,side-.32),Vector3(j*.5+.26,.082,side+.32),.07,RUST)
		for x0 in [1.,7.]:
			_box(Vector3(x0,1.95,.35),Vector3(1.6,2.8,.09),RUST,.16)
			_bar(Vector3(x0-1.,3.34,.47),Vector3(x0+1.,3.34,.47),.11,BRASS,.66)
			for s in [-1.,1.]:
				_bar(Vector3(x0+s*.63,2.64,.44),Vector3(x0,1.22,.44),.11,BRIGHT)
				_bar(Vector3(x0+s*.46,2.89,.44),Vector3(x0+s*.17,2.07,.44),.069,BRIGHT)
			_drum(Vector3(x0,0.,.36),.51,.38,.76,8,IRON,.48)
			_drum(Vector3(x0,.68,.36),.47,.48,.15,8,BRASS,.48)
			_drum(Vector3(x0,.83,.36),.34,.25,.18,8,EMBER,.07,.7)
			_point(Vector3(x0,1.3,.91),Color("ffb369"),3.2,6.)
		_box(Vector3(4.,1.87,.28),Vector3(3.5,1.,.18),COBALT,.27)
		_print_panel(["PATROL   I","PATROL   II","REFUGE   ›"][i],Vector3(4.,1.92,.4),.39,BRIGHT)
		_batch("Quarter standards")
	for center in [KITCHEN,TRAILER]:
		var x=center.x
		tiles(Rect2(x-9,88,18,14))
		_batch("Room tiles")
		blocks(x-9,88,18,0,true)
		blocks(x+9,102,18,PI,false)
		blocks(x+9,88,14,-PI*.5,false)
		if center==TRAILER: blocks(x-9,102,14,PI*.5,true)
		else:
			for z in [93.,102.]: blocks(x-9,z,5,PI*.5,true)
			for z in [90.,97.]: blocks(x-9,z,3,-PI*.5,false)
			space=_place(x-9,95.)
			for side in [-1.,1.]:
				_box(Vector3(0.,1.5,side*2.08),Vector3(.5,3.,.22),SEA,.66)
				_box(Vector3(0.,1.5,side*1.94),Vector3(.43,2.94,.08),JADE,.26,.87)
			_box(Vector3(0,.045,0),Vector3(.6,.03,3.84),SEA,.58)
			_point(Vector3(.3,2.4,0),JADE,3.,6.)
			_batch("Sanctuary")
	rooms.kitchen(self,F.world(KITCHEN))
	rooms.trailer(self,F.world(TRAILER))
	telegraph=ch.g.fx.ring(Vector2(1380.,95.),1.75,Color("ff3522"),.38,true)
	telegraph.hide()
	beacon=_point(Vector3(1345.,3.,95.),BRIGHT,3.4,7.8)

func draw_at(c):
	for i in 2:
		var burned=c.state>i
		ashes[i].visible=burned
		c.e.road.clutch[12+i].sleeping.visible=not burned
	c.e.road.east_gate.visible=c.state<c.ROUND
	flames.visible=c.burning>0.
	if flames.visible:
		flames.position=F.world(c.nest(),.05)
		flames.scale=Vector3.ONE*maxf(.01,smoothstep(0.,.37,c.burning)*smoothstep(0.,.32,1.65-c.burning))
	train.visible=c.state in [c.MEET,c.BARRY,c.LEAVE]
	if train.visible:
		convoy.update(clampf(c.age/3.,0.,1.) if c.state==c.MEET else 1.,clampf(c.age/4.8,0.,1.) if c.state==c.LEAVE else 0.)
	animal.visible=c.fighting()
	telegraph.visible=animal.visible and c.wind>0.
	if animal.visible:
		animal.position=F.world(c.enemy)
		animal.rotation.y=atan2(c.heading.x,c.heading.y)
		mount.pose(c.g.time,c.running,clampf(1.-c.wind/c.anticipation(),0.,1.) if c.wind>0. else float(c.leaping>0.),c.mounted)
		if telegraph.visible: telegraph.position=F.world(c.target,.114)
	rooms.update(c.g.time,2-c.loot.toast)
	rooms.rewards(2-c.loot.tool-c.loot.table)
