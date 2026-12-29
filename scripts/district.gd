extends RefCounted
# Three clearings, with a tactical choice of approach to the second one.
const F=preload("res://scripts/floor.gd")
const START=Vector2(-14.2,0)
const REACH=[-15.,-28.,-47.]
const NAMES=["Outer gallery","Divided passage","Inner gallery"]
var g
var section:=-1
var pack:=0
var lane:=0
var active:=false
var enemies:=[]
var gates:=[]
var chitter:=0.
var crushed:=0
var shed:=0
var detonated:=0

func setup(game):
	g=game
	for points in [[Vector2(-13,0)], [Vector2(-27,-4.5),Vector2(-27,4.5)],
			[Vector2(-45,-4.5),Vector2(-45,4.5)], [Vector2(-59,0)]]:
		var bars=[]
		for pos in points:
			var gate=g.fx.portcullis(5.)
			gate.rotation.y=PI*.5
			gate.position=F.world(pos)
			gate.scale.y=.62
			bars.append(gate)
		gates.append(bars)

func set_progress(index:int):
	section=index
	for i in gates.size():
		for gate in gates[i]: gate.visible=i>section

func limit(pos:Vector2)->Vector2:
	if section<3:
		var stop:float=[-12.55,-26.55,-44.55,-58.55][section+1]
		pos.x=maxf(pos.x,stop)
	return pos

func packs()->Array:
	if section==0: return [4,5]
	if section==1: return [7,7] if lane<0 else [4,5,5]
	return [6,7,8]

func goal()->Vector2:
	if active:
		var best=null
		for e in enemies:
			if e.dying>0: continue
			if best==null or e.pos.distance_to(g.p)<best.pos.distance_to(g.p): best=e
		if best!=null: return best.pos
	match section:
		-1: return START
		0: return Vector2(-19,0)
		1: return Vector2(-31,4.5 if g.p.y>0 else -4.5)
		2: return Vector2(-51,0)
		_: return F.GUIDE

func objective()->String:
	if active: return "Clear the swarm    •    %d / %d"%[pack,packs().size()]
	return ["Enter the outer gallery","Choose either passage","Cross the inner gallery","Reach the Safe Room"][section]

func tick(dt):
	if section<0 or section==3: return
	enemies=enemies.filter(func(e): return e.dying<=0)
	if not active:
		if g.p.x>REACH[section]: return
		active=true
		if section==1:
			lane=1 if g.p.y>0 else -1
			g.queue_log("PARTY CHAT   /   DONUT","THEY’RE ON THE CEILING, CARL!" if lane>0 else "THEY’RE PACKED TOGETHER. LET ME TAKE THE FRONT.")
		release_pack()
	elif enemies.is_empty():
		if pack<packs().size():
			release_pack()
		else:
			active=false
			g.fx.sound("open")
			g.fx.wave(g.p,2.2,g.GREEN)
			pack=0
			set_progress(section+1)
			g.notices.clear()
			if section==1:
				g.notice("PARTY CHAT    /    DONUT","AMBER HAS A CROWD. GREEN HAS THINGS ON THE CEILING.",g.LILAC,3.2)
			elif section==2:
				g.notice("INNER GALLERY","Save a stomp for the last rush. Use C to call a volley.",g.GOLD,2.7)
			else:
				g.notice("PASSAGE CLEAR","The Safe Room lies to the west.",g.GREEN)
			return
	chitter-=dt
	if chitter<=0 and not enemies.is_empty():
		chitter=randf_range(.44,.85)
		g.fx.sound("click",-20,randf_range(1.64,2.))

func release_pack():
	var n:int=packs()[pack]
	pack+=1
	chitter=0
	var center:=Vector2([-20.,-36.,-52.][section],lane*4.5 if section==1 else 0.)
	var width:=8. if section==1 else 6.
	var depth:=2. if section==1 else 6.
	for i in n:
		var t:=float(i+.5)/n
		var wall:bool=(section==0 and i<2) or (section==1 and lane>0 and i%2==0) or (section==2 and i%3==0)
		var ceiling:bool=not wall and ((section==1 and lane>0) or (section==2 and i%3==1) or (section==0 and pack==2 and i==3))
		var pos:=center+Vector2(-width+randf_range(.2,1.7),lerpf(-depth,depth,t))
		if wall:
			pos=center+Vector2(lerpf(-width,width,t),-depth-(.1 if section==1 else .58))
		elif ceiling:
			var lead:Vector2=g.p+g.face*randf_range(.3,2.7)+Vector2.from_angle(t*TAU)*1.6
			pos=lead.clamp(center-Vector2(width,depth),center+Vector2(width,depth))
		elif pack>1 and i%2==1:
			pos.x=center.x+width-.65
		var e=g.spawn("sticker",pos)
		e.alert=true
		e.climb=randf_range(1.6,2.62) if wall else (3.7 if ceiling else 0.)
		e.ceiling=ceiling
		e.chill=.08+(i%4)*.165
		e.speed=randf_range(4.4,6.2)
		e.obj.position=F.world(pos,e.climb)
		if ceiling: e.warning=g.fx.ring(pos,.95,g.RED,.24,true)
		enemies.append(e)

func nearest_latch():
	var first=null
	for e in g.units:
		if e.type=="sticker" and e.fuse>0. and e.dying==0. and (first==null or e.fuse>first.fuse):
			first=e
	return first

func drop(e):
	shed+=1
	# The fuse runs on in the discarded pouch. Leave its marked radius.
	g.trap(g.p,1.65,maxf(.04,3.-e.fuse),26.,true)
	e.dying=.01
	e.fuse=0.
	g.fx.sound("click",-9,1.4)

func animate(e,dt:float):
	var obj=e.obj
	e.stun=maxf(0.,e.stun-dt)
	e.flash=maxf(0.,e.flash-dt)
	e.chill=maxf(0.,e.chill-dt)
	if not g.started or g.safe:
		e.alert=false
		e.fuse=0.
		return
	if g.p.distance_to(e.pos)<9.: e.alert=true
	if e.fuse>0:
		e.fuse+=dt
		e.pos=g.p
		var side:=Vector2.from_angle(e.origin.x+e.origin.y*2.)
		obj.position=F.world(g.p+side*.36,.84+.25*side.y)
		obj.rotation=Vector3(PI*.5,atan2(side.x,side.y),0.)
		if e.fuse>=3.:
			g.blast(g.p,1.56)
			detonated+=1
			e.dying=.01
			e.fuse=0.
			g.hurt(42.)
			g.popup(g.p,"TAKE DOWN RESISTED",g.GREEN,2.8)
		elif g.dash>0: drop(e)
	elif e.climb>0:
		# Local +Y points away from the surface, +Z in the direction of travel.
		obj.rotation=Vector3(PI if e.ceiling else PI*.5,0,0)
		if e.chill==0.:
			e.climb=move_toward(e.climb,0.,dt*(4. if e.ceiling else 1.65))
			if not e.ceiling:
				var dx=clampf(g.p.x-e.pos.x,-1.,1.)*dt*1.6
				e.pos.x=clampf(e.pos.x+dx,e.origin.x-1.,e.origin.x+1.)
		obj.position=F.world(e.pos,e.climb)
		if e.climb==0:
			obj.rotation.x=0.
			if is_instance_valid(e.warning):
				e.warning.queue_free()
				e.warning=null
				g.fx.wave(e.pos,.95,g.RED,.25)
	elif e.alert and e.stun==0. and e.chill==0.:
		var direction=e.pos.direction_to(F.route(e.pos,g.p))
		for other in enemies:
			if other==e or other.fuse>0 or other.climb>0: continue
			var sep:Vector2=e.pos-other.pos
			if sep.length_squared()<.56: direction+=sep.normalized()*(.75-sep.length())*1.3
		e.pos=F.walk(e.pos,direction.limit_length()*dt*e.speed,.23,true,false)
		g.turn(obj,direction,dt)
		if e.pos.distance_to(g.p)<.84 and g.shield<=0 and g.dash==0:
			e.fuse=.00001
			g.fx.sound("click",-5,1.7)
			g.fx.burst(F.world(g.p,1.),g.RED,5,.5)
	if e.fuse==0 and e.climb==0:
		if e.force.length()>.05:
			e.pos=F.walk(e.pos,e.force*dt,.23,true,false)
			e.force=e.force.move_toward(Vector2.ZERO,dt*28.)
		obj.position=F.world(e.pos)
		obj.rotation.x=0.
	obj.pose(g.time,1. if e.alert and e.stun<=0 else 0.,e.fuse/3.,e.flash*5,0.,0.)
