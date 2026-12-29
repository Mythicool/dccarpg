extends Control
const F=preload("res://scripts/floor.gd")
const SERIF=preload("res://assets/fonts/cinzel-Cinzelwght.ttf")
const SANS=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-Medium.ttf")
const BOLD=preload("res://assets/fonts/barlowcondensed-BarlowCondensed-SemiBold.ttf")
const CARL_REGION=Rect2(477,319,274,274)
const DONUT_REGION=Rect2(257,613,447,447)
const RICH=Color("f7db9d")
const GOLD=Color("c79954")
const BRASS=Color("806039")
const WHITE=Color("fcf4db")
const DIM=Color("c8c6b6")
const BLACK=Color("0b0b0e")
const EMERALD=Color("79f0ae")
const ORANGE=Color("ffb15d")
const VIOLET=Color("edacff")
const FX_COLOR=[WHITE,Color("7ee3ee"),ORANGE]
const KEYS=["LMB","RMB","2","SPACE","Q","I"]
const TITLES=["Brawling","Goblin Dynamite","Stomp","Evade","Healing Potion","Inventory"]
const HELP=["Hold F or click an enemy. Every third blow hits harder.","Aim at the ground. Blasts enemies within three metres.","Stun nearby mobs. Move off any dropped stickers.","Dodge in your direction of travel. Briefly invulnerable.","Recover half your health. Rest in a Safe Room to refill.","Inspect the party, gear, loot boxes and the event log."]
const INKS=[Color("faac52"),Color("ff702b"),Color("5ae4dc"),Color("73befe"),Color("ef4861"),Color("dda15c")]
const ICONS=["punch-blast","dynamite","quake-stomp","sprint","health-potion","knapsack"]
var g
var icons=[]
var buttons=[]
var vignette=ColorRect.new()
var carl_portrait:Texture2D
var donut_portrait:Texture2D

func _ready():
	# The reference sheets are optional and stay in the local project.
	if ResourceLoader.exists("res://assets/art/reference.png"):
		carl_portrait=load("res://assets/art/reference.png")
	if ResourceLoader.exists("res://assets/art/donut.png"):
		donut_portrait=load("res://assets/art/donut.png")
	for key in ICONS:
		var path="res://assets/art/"+key+".svg"
		icons.append(load(path) if ResourceLoader.exists(path) else null)
	var shader=Shader.new()
	shader.code="""
shader_type canvas_item;
uniform float blood=0.;
uniform float fog=0.;
float hash(vec2 uv) {
	vec3 q=fract(vec3(uv.xyx)*vec3(.1031,.11369,.13787));
	q+=dot(q,q.yzx+19.19);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 uv) {
	vec2 a=floor(uv);
	vec2 f=fract(uv);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1.,0.)),f.x),
		mix(hash(a+vec2(0.,1.)),hash(a+vec2(1.)),f.x),f.y);
}
void fragment(){
	vec2 p=abs(UV*2.-1.);
	float v=smoothstep(.38,1.48,length(p*vec2(.91,1.06)));
	float rim=pow(max(p.x,p.y),5.);
	COLOR=vec4(mix(vec3(.013,.01,.012),vec3(.48,.008,.006),blood),clamp(v*.60+rim*.13,0.,.83));
	if(fog>0.){
		vec2 st=UV*vec2(9.,5.);
		float n=.6*cloud(st+TIME*.31)+.3*cloud(st*2.21-TIME*.27)+.1*cloud(st*5.3);
		float a=fog*smoothstep(.19,.97,length(p*vec2(1.36,1.))+n*.29)*(.32+.63*n);
		COLOR=vec4(mix(COLOR.rgb,vec3(.65,.76,.83)+.16*n,clamp(a*1.8,0.,1.)),max(COLOR.a,a));
	}
}
"""
	var mat=ShaderMaterial.new()
	mat.shader=shader
	vignette.material=mat
	vignette.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.show_behind_parent=true

func txt(at:Vector2,s:String,sz:int=22,c:Color=WHITE,f:Font=SANS,center=false,shadow:=true):
	var pos=at
	if center: pos.x-=f.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x*.5
	if shadow: draw_string_outline(f,pos.round()+Vector2(0,1),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color(0,0,0,.76))
	draw_string(f,pos.round(),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func mid(x,y,s,sz=22,c=WHITE,f=SANS):
	txt(Vector2(x,y),s,sz,c,f,true)

func line(a:Vector2,b:Vector2,c:Color,w:=1.):
	draw_line(a,b,c,w,true)

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func diamond(at:Vector2,r:float,c:Color):
	draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r]),c)

func decor(x,y,w):
	line(Vector2(x-w/2.,y),Vector2(x+w/2.,y),BRASS)
	for k in [-1,1]:
		diamond(Vector2(x+k*w*.5,y),2.8,GOLD)
		diamond(Vector2(x+k*13,y),3,GOLD)
	diamond(Vector2(x,y),7,BRASS)
	diamond(Vector2(x,y),4,RICH)

func frame(r:Rect2,c:Color,stroke:=BRASS,cut:=6.):
	var a=r.position
	var b=r.end
	var p=PackedVector2Array([a+Vector2(cut,0),Vector2(b.x-cut,a.y),Vector2(b.x,a.y+cut),b-Vector2(0,cut),b-Vector2(cut,0),Vector2(a.x+cut,b.y),Vector2(a.x,b.y-cut),a+Vector2(0,cut)])
	draw_colored_polygon(p,c)
	p.append(p[0])
	draw_polyline(p,stroke,1.4,true)

func portrait(at:Vector2,r:float,texture:Texture2D,region:Rect2):
	draw_circle(at,r+4,BLACK,true,-1,true)
	if texture:
		var verts=PackedVector2Array()
		var tex=PackedVector2Array()
		for i in 64:
			var dir=Vector2.from_angle(TAU*i/64.)
			verts.append(at+dir*r)
			tex.append((region.get_center()+dir*region.size*.5)/texture.get_size())
		draw_polygon(verts,PackedColorArray([Color.WHITE]),tex,texture)
	else:
		var is_carl=region==CARL_REGION
		draw_circle(at,r,Color("47242b") if is_carl else Color("392748"),true,-1,true)
		mid(at.x,at.y+r*.4,"C" if is_carl else "D",roundi(r*1.1),RICH,SERIF)
	draw_arc(at,r,0,TAU,64,BRASS,4,true)
	draw_arc(at,r+2,0,TAU,64,RICH,1.25,true)
	draw_arc(at,r-2,0,TAU,64,BLACK,1.4,true)

func strip(x,y,w,h,fraction,c):
	box(x-2,y-2,w+4,h+4,BLACK)
	box(x-1,y-1,w+2,h+2,BRASS)
	box(x,y,w,h,Color("21171c"))
	var fill=clampf(fraction,0.,1.)*w
	box(x,y,fill,h,c)
	box(x,y,fill,1,Color(1,1,1,.43))
	box(x,y+h*.65,fill,h*.35,Color(0,0,0,.2))

func party():
	frame(Rect2(68,32,220,60),Color(.04,.038,.038,.83),Color("866341"))
	frame(Rect2(70,107,204,47),Color(.04,.038,.038,.78),Color("72573e"))
	portrait(Vector2(68,64),42,carl_portrait,CARL_REGION)
	portrait(Vector2(70,132),29,donut_portrait,DONUT_REGION)
	txt(Vector2(123,58),"Carl",24,WHITE,SERIF)
	txt(Vector2(213,57),"#4,122",17,DIM,SANS)
	strip(123,70,146,8,g.hp/g.maximum,Color("bb3040"))
	txt(Vector2(113,130),"Princess Donut",18,WHITE,SERIF)
	var down=g.stage==7 and g.training.step in [g.training.DOWN,g.training.FINISH]
	strip(114,140,143,4,.025 if down else g.training.mana/36. if g.stage==7 else g.second.mana/(26. if g.second.step==g.second.SCOUT else 36.) if g.stage==9 else 1.,Color("d13e4e") if down else Color("b582e0"))
	diamond(Vector2(68,101),16,BRASS)
	diamond(Vector2(68,101),14,BLACK)
	mid(68,107,str(g.level),17,RICH,BOLD)

func map_pos(p:Vector2)->Vector2:
	var v=p-g.p
	return Vector2(v.dot(F.RIGHT),-v.dot(F.UP))*4.62

func clipped(poly:PackedVector2Array) -> PackedVector2Array:
	var reach=minf(93.,g.east.sight()*4.62) if g.stage==6 and g.riding else 93.
	for i in 28:
		var n=Vector2.from_angle(TAU*i/28.)
		var out=PackedVector2Array()
		for j in poly.size():
			var a=poly[j-1]
			var b=poly[j]
			var da=a.dot(n)-reach
			var db=b.dot(n)-reach
			if (da<0)!=(db<0): out.append(a.lerp(b,da/(da-db)))
			if db<0: out.append(b)
		poly=out
		if poly.size()<3: break
	return poly

func minimap():
	var o=Vector2(1463,137)
	draw_circle(o,105,Color(.013,.019,.023,.91),true,-1,true)
	for i in F.ROOMS.size():
		var rect=F.ROOMS[i]
		if not rect.grow(21.).has_point(g.p): continue
		var poly=clipped(PackedVector2Array([map_pos(rect.position),map_pos(Vector2(rect.end.x,rect.position.y)),map_pos(rect.end),map_pos(Vector2(rect.position.x,rect.end.y))]))
		if poly.size()<3: continue
		for n in poly.size(): poly[n]+=o
		# The speed-dependent fog circle can graze a room corner. At screen
		# precision the clipped triangle then collapses into a point or line.
		if Geometry2D.triangulate_polygon(poly).is_empty(): continue
		var color=Color("225b4a") if i in [2,31,41,51,56,62,63] else (Color("55493b") if i in g.discovered else Color("29272a"))
		if g.second.road.raid.flight.active and i in [50,52,53,54]: color=Color("883640") if g.second.road.raid.flight.step<=g.second.road.raid.flight.ESCORT else Color("414058")
		draw_colored_polygon(poly,color)
		poly.append(poly[0])
		draw_polyline(poly,Color("997c57") if i in g.discovered else Color("584734"),1.2,true)
	for e in g.units:
		var q=map_pos(e.pos)
		if e.dying<=0 and q.length()<90 and F.region(e.pos) in g.discovered:
			diamond(o+q,3.5,WHITE if e.friend else Color("fa5140"))
	if g.stage==2 and g.district.section<0:
		for j in 5:
			var incoming=map_pos(Vector2(15.-minf(14.,g.fire_time*2.)+.65*j,sin(j*2.)*1.45))
			if incoming.length()<89: diamond(o+incoming,3.1,WHITE)
	if map_pos(F.GUIDE).length()<91: diamond(o+map_pos(F.GUIDE),5,EMERALD)
	if g.riding and g.stage==6:
		var radius=g.east.sight()*4.62
		for at in g.east.Works.LEAKS:
			var q=map_pos(at)
			if q.length()<radius:
				var span=map_pos(g.p+(Vector2.RIGHT if at.y>4 and at.y<48 else Vector2.DOWN)*2.4)
				line(o+(q-span).limit_length(radius),o+(q+span).limit_length(radius),Color("f36546"),3.)
		draw_arc(o,radius,0,TAU,64,Color("82cace"),1.8,true)
	if g.second.road.raid.active and g.second.road.raid.step==g.second.road.raid.EAST:
		for n in 52:
			var approach=Vector2(931,68)+Vector2.from_angle(n*2.4)*(maxf(4.,15.-g.second.road.raid.age*.35)+n%7)
			var dot=map_pos(approach)
			if dot.length()<90: diamond(o+dot,2.7,Color("f24a36"))
	var f=g.second.road.raid.flight
	if f.active:
		for i in range(f.cleared,5):
			var q=map_pos(f.World.BEDS[i])
			if q.length()<85:
				for j in 14: diamond(o+q+Vector2.from_angle(2.4*j)*(j*.8),2.4,ORANGE)
		if f.escape.active:
			var e=f.escape
			if e.next.active and e.next.fighting():
				var mark=map_pos(e.next.enemy)
				if mark.length()<88: diamond(o+mark,5,ORANGE)
			if e.visible_threat(): diamond(o+map_pos(e.surge).limit_length(86),7,VIOLET)
			if map_pos(e.HOLE).length()<87:
				draw_arc(o+map_pos(e.HOLE),14.,0.,TAU,24,RICH,2.5,true)
			if e.mounted():
				for bank in e.BANDS:
					var q=map_pos(bank)
					if q.length()<84: line(o+q+Vector2(6,-9),o+q+Vector2(-6,9),ORANGE,7.)
				for nest in e.road.clutch:
					var q=map_pos(Vector2(nest.position.x,nest.position.z))
					if q.length()<86: diamond(o+q,3,ORANGE)
		elif f.step>=f.PANIC: diamond(o+map_pos(Vector2(f.front,95)).limit_length(86),7,VIOLET)
		if f.step>=f.WINDOW:
			mid(1463,343,"Safe rooms close in",17,ORANGE,BOLD)
			mid(1463,365,F.clock_string(g.remaining-3600.),20,WHITE,BOLD)
	var goal=o+map_pos(g.goal()).limit_length(88)
	diamond(goal,9,GOLD)
	diamond(goal,6,BLACK)
	diamond(goal,4+sin(g.time*3),RICH)
	var v=map_pos(g.p+g.face).normalized()
	var z=v.orthogonal()
	draw_colored_polygon(PackedVector2Array([o+v*9,o-v*6+z*6,o-v*3,o-v*6-z*6]),WHITE)
	for radius in [97,101,104]:
		draw_arc(o,radius,0,TAU,96,GOLD if radius==101 else BRASS,1.4,true)
	for i in 32:
		var dir=Vector2.from_angle(TAU*i/32.)
		line(o+dir*98,o+dir*(107 if i%8==0 else 101),GOLD,1.5)
	diamond(o+map_pos(g.p+Vector2.UP).normalized()*101,11,BLACK)
	txt(o+map_pos(g.p+Vector2.UP).normalized()*101+Vector2(0,5),"N",15,RICH,BOLD,true)
	mid(1463,266,"FLOOR  02" if g.stage==9 else "FLOOR  01",18,RICH,SERIF)
	if g.stage==9:
		mid(1463,314,"Floor Two collapse" if g.second.first_closed else "Floor One collapse",17,ORANGE,BOLD)
		if not g.second.first_closed:
			diamond(Vector2(1520,67),6,EMERALD)
			mid(1463,339,"Stairs to Floor Three detected",17,EMERALD,BOLD)
	mid(1463,291,F.clock_string(g.remaining),20,WHITE,BOLD)

func globe(o:Vector2,c:Color,value:float,maximum:float,label:String):
	var pct=value/maximum
	draw_circle(o,66,BLACK,true,-1,true)
	for i in range(53,0,-1):
		var x=i/53.
		draw_circle(o+Vector2(0,4*(1.-x)),i,c.darkened(.17+.55*x),true,-1,true)
	var level=1.-pct*2.
	if level>-.999:
		var pts=PackedVector2Array()
		var a=acos(clampf(-level,-1.,1.))
		for i in 75:
			pts.append(o+Vector2.from_angle(-PI*.5-a+2*a*i/74.)*54.)
		draw_colored_polygon(pts,Color(.038,.034,.05,.96))
		var width=53*sqrt(maxf(0,1-level*level))
		line(o+Vector2(-width,level*53),o+Vector2(width,level*53),c.lightened(.38),1.9)
	for i in 5:
		draw_arc(o,54+i*2,0,TAU,80,[BLACK,BRASS,RICH,Color("3d3021"),GOLD][i],2,true)
	draw_arc(o,46,3.57,4.65,24,Color(1,.95,.87,.32),2.7,true)
	draw_arc(o,42,3.83,4.44,20,Color(1,.92,.76,.19),5,true)
	for i in 12:
		var dir=Vector2.from_angle(TAU*i/12.)
		diamond(o+dir*61,4.3 if i%3 else 7,BRASS)
		diamond(o+dir*61,2. if i%3 else 4,RICH)
	mid(o.x,o.y+6,"%d / %d"%[ceili(value),int(maximum)],22,WHITE,BOLD)
	mid(o.x,o.y+26,label,14,WHITE,BOLD)

func slot_rect(i):
	return Rect2(571+i*78,793,68,68)

func bar():
	var mx=get_local_mouse_position()
	frame(Rect2(491,786,618,99),Color("101015"),BRASS,15)
	frame(Rect2(500,790,600,90),Color("1c1a19"),Color("54432c"),15)
	for i in 6:
		var r=slot_rect(i)
		var c=INKS[i]
		var over=r.has_point(mx) and g.paused==""
		frame(r.grow(1),BLACK,RICH if over else GOLD)
		frame(r.grow(-3),c.darkened(.84),BRASS,3)
		for j in range(28,4,-2):
			draw_circle(r.get_center(),j,c.darkened(.36+.4*j/28.))
		if icons[i]:
			draw_texture_rect(icons[i],r.grow(-10),false,c.lightened(.64))
		var scouting=g.stage==9 and g.second.step==g.second.SCOUT
		if (scouting and g.second.road.blocked(i)) or (g.stage==8 and i<5 and g.borough.blocked(i)) or ((g.stage==0 or (g.stage==7 and g.training.in_gym())) and i==1) or (g.sleeve and i==2) or (g.riding and i<4):
			box(r.position.x+4,r.position.y+4,60,60,Color(0,0,0,.76))
			if g.riding and g.stage==6 and i in [0,3]:
				mid(r.get_center().x,833,("PILOT 5" if g.east.pilot()<5 else "BOOST") if i==0 else "BRAKE",18,EMERALD if (g.east.boost if i==0 else g.east.brake) else DIM,BOLD)
			elif g.riding and i in [1,2]: mid(r.get_center().x,833,"VENT" if i==1 else "HEAT",19,FX_COLOR[i],BOLD)
			else: mid(r.get_center().x,833,"—",20,DIM,BOLD)
		elif g.cd[i]>0:
			var height=60.*g.cd[i]/(15. if i==4 and g.stage==7 and g.training.in_gym() else g.ABILITY_TIMES[i])
			box(r.position.x+4,r.end.y-4-height,60,height,Color(0,0,0,.72))
			if i!=0: mid(r.get_center().x,835,"%.1f"%g.cd[i],21,WHITE,BOLD)
		if scouting and i==0 and g.second.road.sling():
			box(r.position.x+4,r.position.y+4,60,50,Color("38201c"))
			mid(r.get_center().x,831,"SLING",19,RICH,BOLD)
		var run=g.second.road.raid.flight.escape
		if run.active and not run.next.active and i<4 and not run.blocked(i):
			box(r.position.x+4,r.position.y+4,60,50,Color("463021"))
			mid(r.get_center().x,831,["PUSH","BOMB","OIL" if run.state==run.OIL else "BOLA","BAIL"][i],18,RICH,BOLD)
		elif scouting and i==1 and not g.second.road.blocked(i): mid(r.get_center().x,831,"JUG",19,WHITE,BOLD)
		if scouting and i==2:
			var flight=g.second.road.raid.flight
			if flight.active and flight.step in [flight.SPRINT,flight.CAST]:
				mid(r.get_center().x,831,"SHELL",18,EMERALD,BOLD)
		if i==4: mid(r.end.x-10,850,str(g.bottles),18,WHITE,BOLD)
		if i==5 and g.boxes>0:
			diamond(r.end-Vector2(5,59),12,BLACK)
			mid(r.end.x-5,808,str(g.boxes),17,RICH,BOLD)
		frame(Rect2(r.get_center().x-21,850,42,22),Color("151313"),BRASS,4)
		mid(r.get_center().x,867,"F" if run.active and i==0 else "1" if (g.riding or run.active) and i==1 else "V" if g.riding and g.stage==6 and i==0 else KEYS[i],15,WHITE,BOLD)
		if over:
			frame(Rect2(555,676,490,78),Color(.035,.033,.032,.97),GOLD)
			var tip=HELP[i]
			var label=TITLES[i]
			if scouting:
				if i==0 and g.second.road.sling():
					label="Slingshot"
					tip="Fire at the ceiling while guarding the west exit." if g.second.road.raid.active else "Shoot the raised target or nearest visible slinger."
				if i==1:
					label="Jug O’ Boom"
					tip="Throw when a gold circle appears in the passage." if g.second.road.raid.active else "Only available for the test burn. Keep clear."
				if g.second.road.blocked(i): tip="The Taint blocks healing." if i==4 else "Unavailable during this objective."
				var f=g.second.road.raid.flight
				if f.active:
					if i==1: tip="Ignite a full jug. Save the last one for the door."
					if i==2 and f.step>=f.PANIC:
						label="Protective Shell"
						tip="Cast near the door. Lasts 20 seconds. Recharges in 30 hours."
					if i==4 and f.blocked(4): tip="Reserve the last potion for the rescue."
					elif i<4 and f.blocked(i): tip="Unavailable during this objective."
					if f.escape.next.active and i<5:
						label=["Punch","Explosives","Stomp","Roll","Healing potion"][i]
						tip="Unavailable here." if f.blocked(i) else ["Hold F within reach of a rider or dingo.","","","Roll clear before the charge lands.","Recover half your health."][i]
					elif f.escape.active and i<5:
						label=["Throttle","Bomb Chicken","Chain bola or oil","Jump clear","Healing potion"][i]
						tip="Unavailable during this objective." if f.blocked(i) else f.escape.hint() if i<4 else "Recover half your health."
			if g.stage==0 and i==1: tip="Rory hands over the explosives after the trade."
			if g.stage==7 and g.training.in_gym() and i==1: tip="No clean angle for explosives in the gym."
			if g.stage==8 and i<5 and g.borough.blocked(i): tip="Unavailable here. Follow the objective at the left."
			if g.stage==8 and i==0 and g.borough.step==g.borough.THRUST:
				label="Upward thrust"
				tip="Hold F to drive the spear up through the lattice."
			if g.riding and i<4:
				label="Steam valves"
				tip="1   Vent pressure on a rattle.    2   Vent heat on a whistle."
				if g.stage==6 and i in [0,3]:
					label="Chopper Pilot"
					tip="Space toggles low speed. V toggles boost at Pilot 5."
			mid(800,706,label,22,RICH,SERIF)
			mid(800,735,tip,19,WHITE)
	strip(572,880,455,4,float(g.xp)/320.,Color("e9b65e"))
	globe(Vector2(490,820),Color("df1c33"),g.hp,g.maximum,"HEALTH")
	globe(Vector2(1110,820),Color("149cd5"),g.focus,100.,"STAMINA")

func _draw():
	if not g or not g.hero: return
	buttons.clear()
	var flight=g.second.road.raid.flight
	if flight.talking():
		var caption=flight.Story.MEETING[flight.line]
		box(0,0,1600,84,BLACK)
		box(0,700,1600,200,Color(.014,.012,.019,.96))
		mid(800,51,"CHAPTER 36     /     THE TUTORIAL GUILD",21,RICH,SERIF)
		decor(800,702,830)
		mid(800,746,caption[0],22,EMERALD,BOLD)
		mid(800,788,caption[1],25,WHITE)
		mid(800,824,caption[2],25,WHITE)
		mid(800,872,"E    Continue          %02d   /   %02d          Esc    Skip"%[flight.line+1,flight.Story.MEETING.size()],18,DIM,BOLD)
		return
	if g.stage==8 and g.borough.trailer():
		trailer_hud()
		return
	if g.stage==6 and g.east.pulse>0:
		box(0,0,1600,78,BLACK)
		box(0,822,1600,78,BLACK)
		mid(800,51,"The outer gate",26,RICH,SERIF)
		mid(800,869,"Something is moving behind the wall.",23,WHITE)
		txt(Vector2(1440,869),"E   Skip",19,DIM,BOLD)
		return
	vignette.material.set_shader_parameter("blood",clampf(g.stagger*3.+(.3 if g.hp<35 else 0.),0.,1.))
	vignette.material.set_shader_parameter("fog",minf(1.,g.training.fog*2.) if g.stage==7 else minf(.7,flight.fog*.4))
	if g.stage==9 and g.second.headache>0.:
		var alpha=g.second.headache*(.12+.06*sin(g.time*3.6))
		box(0,0,1600,900,Color(.56,.13,.88,alpha))
	for e in g.units:
		if e.dying>0 or e.type=="boss": continue
		if not e.alert and e!=g.enemy and not e.friend: continue
		if e.fuse>0: continue
		var height={"grub":.65,"fat_grub":1.04,"dingo":1.3,"rat":.95,"thug":1.04,"goblin":1.9,"brute":2.5,"slime":1.08,"sticker":.65}.get(e.type,2.)+e.climb
		var at=g.screen(e.pos,height)
		if e.friend:
			diamond(at,5,EMERALD)
		else:
			if e==g.enemy: mid(at.x,at.y-10,"%s    Lv. %d"%[g.STATS[e.type][5],g.STATS[e.type][6]],18,WHITE,BOLD)
			strip(at.x-32,at.y,64,5,e.hp/e.maximum,Color("cb2f2f") if e.sick<=0 else Color("64cb39"))
	for bomb in g.blasts:
		if not bomb.pouch: continue
		var pouch=g.screen(bomb.pos,.48)
		mid(pouch.x,pouch.y,"%.1f"%maxf(.1,bomb.left),19,ORANGE,BOLD)
	for info in g.popups:
		var at=g.cam.unproject_position(info[0])
		mid(at.x,at.y-52*(.88-info[3]),info[1],24,Color(info[2],minf(1,info[3]*4)),BOLD)
	var pt=g.screen(g.goal(),1.9)
	var nearby_fight=(g.stage==2 and g.district.active or g.stage==6 and g.east.step in [g.east.RATS,g.east.AMBUSH]) and g.goal().distance_to(g.p)<6.
	if g.stage==9 and g.second.hunting() and g.goal().distance_to(g.p)<7.: nearby_fight=true
	if g.stage==9 and g.second.step==g.second.SCOUT and g.second.road.step in [g.second.road.PRACTICE,g.second.road.FIRE]: nearby_fight=true
	if g.second.road.raid.active and (g.second.road.raid.busy() or g.second.road.raid.step==g.second.road.raid.RUN): nearby_fight=true
	if g.stage==8 and (g.borough.step==g.borough.THRUST or g.borough.step==g.borough.SPLIT and g.goal().distance_to(g.p)<7.): nearby_fight=true
	if g.stage==7 and g.goal().distance_to(g.p)<7. and (g.training.hunting() or g.training.step in [g.training.SWING,g.training.GRAB,g.training.FINISH,g.training.DOWN]): nearby_fight=true
	if not g.arena and g.prompt()=="" and not nearby_fight and (not g.sleeve or g.goal().distance_to(g.p)>7.):
		var out=pt.x<114 or pt.x>1486 or pt.y<135 or pt.y>705
		if out:
			var dir=(pt-Vector2(800,450)).normalized()
			pt=Vector2(800,450)+dir*minf(650/maxf(.01,absf(dir.x)),238/maxf(.01,absf(dir.y)))
			draw_colored_polygon(PackedVector2Array([pt+dir*28,pt+dir*16+dir.orthogonal()*6,pt+dir*16-dir.orthogonal()*6]),RICH)
		if pt.y<300 and pt.x<365: pt.y=317
		if pt.y<306 and pt.x>1300: pt.y=320
		pt.y+=sin(g.time*3)*3
		diamond(pt,14,BLACK)
		diamond(pt,12,RICH)
		diamond(pt,8,BLACK)
		diamond(pt,5,GOLD)
		mid(pt.x,pt.y+35,"%d m"%maxi(1,roundi(g.goal().distance_to(g.p))),18,RICH,BOLD)
	party()
	minimap()
	if g.second.road.raid.active and g.second.road.raid.step==g.second.road.raid.BLAST:
		var flash=g.second.road.raid.age
		box(0,0,1600,900,Color(1.,.8,.52,.64*clampf(1.-flash/.88,0.,1.)))
		box(0,0,1600,900,Color(.028,.016,.016,smoothstep(.56,1.29,flash)))
	elif g.second.road.raid.active and g.second.road.raid.step>=g.second.road.raid.BIKE and g.second.road.raid.step<=g.second.road.raid.RUN:
		var raid=g.second.road.raid
		mid(800,47,"Krakaren Clone",27,WHITE,SERIF)
		mid(800,76,"NEIGHBORHOOD BOSS    /    LEVEL 10",17,RICH,BOLD)
		if raid.warning:
			strip(650,87,300,6,clampf(raid.danger/1.16,0.,1.),ORANGE)
			mid(800,113,"IMPACT",16,ORANGE,BOLD)
	elif g.arena and g.boss!=null:
		mid(800,49,"The Pork Commissioner",27,WHITE,SERIF)
		strip(535,63,530,12,g.boss.hp/g.boss.maximum,Color("bd2032"))
		mid(800,100,"BOROUGH BOSS     /     BONUS ENCOUNTER",17,RICH,BOLD)
	else:
		var regions=["The Main Artery","West Passage","Safe Room","Goblin Territory","Goblin Workshop","North Passage","Stairwell","Outer Gallery","Amber Walk","The Drains","Inner Gallery","West Culvert","The Rat Run","East Main","South Conduits","Restroom","East Gallery","Chilly Goat Crossing","Last Approach","T-Junction","The Warning","Meadow Lark Camp"]
		var zone=F.region(g.p)
		if flight.escape.active and flight.escape.state==flight.escape.FALL: zone=60
		var region=g.second.NAMES[zone-36] if zone>=36 else ["Moving Walls","The Speedbump","The Ramp","After Hours"][zone-32] if zone>=32 else g.training.REGIONS[zone-22] if zone>=22 else regions[maxi(0,zone)]
		if g.stage==6 and g.east.step==g.east.WATCH and g.p.y>83: region="The Drawbridge"
		mid(800,50,region,27,EMERALD if g.safe else WHITE,SERIF)
		decor(800,68,238)
		if g.stage!=7 or not g.training.step in [g.training.LOCKED,g.training.BAR,g.training.SWING,g.training.GRAB,g.training.FINISH]:
			mid(800,98,"WORLD DUNGEON    /    EARTH",16,RICH,BOLD)
	var chapter=g.borough.chapter() if g.stage==8 else g.training.chapter() if g.stage==7 else ["CH. 15     GOBLIN DIPLOMACY","CH. 17     THE CART BOMB","CH. 18     AFTERMATH","CH. 19     YOU MONSTER","BONUS     BOROUGH BOSS","BONUS     STAIRWELL","CH. 20     FRANK Q & MAGGIE MY"][mini(g.stage,6)]
	if g.stage==9:
		var s=g.second
		frame(Rect2(23,185,371,132 if s.headache>0 or s.step in [s.FEED,s.CLEAR] or s.road.taint>0 or g.boxes>0 else 105),Color(.032,.031,.042,.72),Color("5c4b35"))
		chapter="CH. 30     FLOOR TWO" if s.step<s.ARRIVAL else "CH. 31     FIRST-FLOOR COLLAPSE"
		txt(Vector2(59,271),s.hint(),18,EMERALD,BOLD)
		if s.step==s.SCOUT:
			chapter="CH. 32     THE CLURICHAUNS"
			var r=s.road
			if r.step in [r.RAISE,r.VOLLEY,r.STAND]: shortcut(792,"C","Second Chance" if r.step==r.RAISE else "Magic Missile","%d MP"%int(s.mana),VIOLET)
			if r.taint>0: txt(Vector2(59,305),"TAINT   %d:%02d    /    No healing"%[ceili(r.taint)/60,ceili(r.taint)%60],19,ORANGE,BOLD)
			if r.raid.active:
				var a=r.raid
				chapter=a.chapter()
				if flight.active: evacuation_hud(flight)
				if a.step==a.JUMP or a.step in [a.BIKE,a.MIX,a.BRACE,a.RAISE]:
					var spell="Puddle Jumper" if a.step==a.JUMP else "Second Chance" if a.step==a.RAISE else "Magic Missile"
					shortcut(792,"C",spell,"%d MP"%int(s.mana),VIOLET)
				if a.immunity>0:
					frame(Rect2(23,320,371,42),Color(.032,.031,.042,.8),Color("5c4b35"))
					txt(Vector2(59,347),"IMMUNE    %ds    /    BUZZED"%ceili(a.immunity),19,EMERALD,BOLD)
				if a.step==a.RUN:
					frame(Rect2(602,138,396,55),BLACK,BRASS)
					mid(800,164,"IN COVER" if g.p.distance_to(a.TABLE)<=2.05 else "GET BEHIND THE TABLE",21,EMERALD if g.p.distance_to(a.TABLE)<=2.05 else ORANGE,BOLD)
					strip(613,177,374,6,clampf(1.-a.age/4.2,0.,1.),ORANGE)
		elif not g.safe: shortcut(792,"C","Magic Missile   5","%d MP"%int(s.mana),VIOLET)
		if s.step in [s.FEED,s.CLEAR]: txt(Vector2(59,305),"%d cleared    •    %d fed"%[s.cleaned,s.fed],19,ORANGE,BOLD)
		if s.headache>0: txt(Vector2(59,305),"PSIONIC PRESSURE    /    CARL",19,VIOLET,BOLD)
	if g.stage==8: borough_hud()
	if g.stage==7: training_hud()
	if g.stage==4 and not g.raptor.visible: chapter="CH. 19     YOU MONSTER"
	if g.stage==1 and g.task==0: chapter="CH. 16     THE COPPER CHOPPER"
	if g.stage==2 and g.district.section>=0: chapter="CH. 19     ROT STICKERS"
	if g.riding and g.stage==2: chapter="REMIX     COPPER CHOPPER"
	if g.stage==6:
		if g.east.step==g.east.FIND: chapter="CH. 20     THREE SKULLS"
		if g.east.step>=g.east.TURN: chapter="CH. 21     EAST ALONG THE I-5"
		if g.east.step>=g.east.CAMP: chapter="CH. 22     THE ELDERCARE CRAWLERS"
		txt(Vector2(59,271),g.east.hint(),18,EMERALD,BOLD)
	diamond(Vector2(40,209),9,GOLD)
	diamond(Vector2(40,209),6,BLACK)
	diamond(Vector2(40,209),3,RICH)
	txt(Vector2(59,215),chapter,19,RICH,BOLD)
	txt(Vector2(59,244),g.objective(),22,WHITE,SANS)
	if g.stage==0: txt(Vector2(59,269),"Hold F to punch    /    Watch for acid" if g.sleeve else "Goblin Pass active    •    White dots are friendly",18,EMERALD,SANS)
	if g.stage==2 and g.district.section<0:
		txt(Vector2(59,271),"V   Stow chopper" if g.riding else "V   Ride chopper   /   Optional remix",19,ORANGE,BOLD)
	elif g.stage==2:
		var sub="SPACE   Roll     •     F   Crush a latch"
		if g.district.section==1 and not g.district.active: sub="Amber    /    Ground       •       Green    /    Ceiling"
		if g.district.section==3: sub="All three swarms cleared"
		txt(Vector2(59,271),sub,18,EMERALD,BOLD)
	if g.stage==2 and g.district.section==1 and not g.district.active:
		for side in [-1,1]:
			var route=g.screen(Vector2(-27,4.5*side),.9)
			var color=ORANGE if side<0 else EMERALD
			if Rect2(115,164,1180,550).has_point(route):
				frame(Rect2(route.x-62,route.y-21,124,34),Color(.04,.038,.047,.9),color)
				mid(route.x,route.y+2,"GROUND" if side<0 else "CEILING",17,color,BOLD)
	if (g.stage==2 or (g.stage==6 and not g.safe)) and not g.riding:
		shortcut(735,"3","Iron Skin",("%ds"%ceili(g.iron)) if g.iron>0 else ("%d doses"%g.doses),FX_COLOR[1])
	if not g.sleeve and not g.riding and not g.safe and (g.stage<7 or (g.stage==8 and g.borough.step==g.borough.SPLIT)): shortcut(792,"C","Donut’s volley","Ready" if g.volley<=0 else "%.1fs"%g.volley,VIOLET)
	if g.safe and g.boxes>0: txt(Vector2(59,303 if g.stage>=7 else 273),"%d unopened loot %s"%[g.boxes,"box" if g.boxes==1 else "boxes"],19,EMERALD,SANS)
	var fuse=0.
	var count=0
	for e in g.units:
		if e.dying==0 and e.fuse>0:
			fuse=maxf(fuse,e.fuse)
			count+=1
	if g.riding and not (g.stage==6 and g.prompt()!="" and g.engine_warning==0):
		frame(Rect2(540,126,520,84),Color(.05,.03,.026,.93),GOLD)
		var label="COPPER CHOPPER"
		if g.stage==6:
			var mode="BRAKE" if g.east.brake else ("BOOST" if g.east.boost else "CRUISE")
			label="PILOT %d    /    %s    /    MAP %d m"%[g.east.pilot(),mode,roundi(g.east.sight())]
			if g.stalled>0: label="BOILER STALLED"
		mid(800,159,[label,"RATTLE    /    VENT PRESSURE","WHISTLE    /    VENT HEAT"][g.engine_warning],23,FX_COLOR[g.engine_warning],BOLD)
		mid(800,191,"1   Pressure     •     2   Heat     •     Space   Brake     •     V   Boost" if g.stage==6 else "1    Pressure           •           2    Heat           •           V    Stow",20,WHITE,BOLD)
	elif fuse>0:
		mid(800,163,"%d ATTACHED    /    %.1f s"%[count,ceilf((3.-fuse)*10.)/10.],27,Color("ff836c"),BOLD)
		strip(650,181,300,7,1.-fuse/3.,Color("ed4322"))
		mid(800,214,"F   Crush one      /      SPACE   Shed and roll      /      2   Stomp",20,WHITE,BOLD)
	elif g.notices.size()>0:
		var n=g.notices[0]
		var x=800
		var y=151
		frame(Rect2(x-340,y-31,680,73),Color(.02,.016,.02,.82),Color("796043"),10)
		mid(x,y-4,n[0],19,n[2],BOLD)
		mid(x,y+23,n[1],20,WHITE,SANS)
	if g.prompt()!="":
		var title="[ E ]     "+g.prompt()
		var w=BOLD.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+54
		frame(Rect2(800-w/2,675,w,50),Color(.038,.035,.035,.93),RICH)
		mid(800,708,title,23,RICH,BOLD)
	elif not g.started:
		mid(800,741,"WASD  Move       •       Hold F  Brawl       •       Space  Roll       •       E  Interact       •       I  Inventory",21,WHITE,SANS)
	bar()
	txt(Vector2(33,860),"F1   Controls",19,DIM,BOLD)
	txt(Vector2(33,883),"Esc   Pause",18,DIM,SANS)
	if g.muted: mid(1514,861,"M   Muted",19,DIM,BOLD)
	if g.paused!="": overlay()

func farewell_hud(c):
	var label=""
	var ratio=0.
	var tone=EMERALD
	if c.fighting():
		var at=g.screen(c.enemy,2.42 if c.mounted else 1.63)
		var hp=c.health/(72. if c.mounted else 60.)
		if Rect2(128,152,1344,576).has_point(at):
			mid(at.x,at.y-11,"Kobold Rider" if c.mounted else "Danger Dingo",19,WHITE,BOLD)
			strip(at.x-56,at.y,112,6,hp,Color("e34937"))
		shortcut(792,"C","Magic Missile","%d MP"%int(g.second.mana),VIOLET)
		if c.wind>0.:
			label="LANCE    /    %.1f s"%c.wind if c.mounted else "LUNGE    /    %.1f s"%c.wind
			ratio=c.wind/c.anticipation()
			tone=ORANGE
	elif c.state in [c.FIRST,c.ASH] and g.p.x>=1310.:
		label="CLEARING THE PATH     /     %d MIN"%int(30.*(c.state+(1.-c.burning/1.65 if c.burning>0. else 0.)))
		ratio=(c.state+(1.-c.burning/1.65 if c.burning>0. else 0.))*.5
		tone=ORANGE
	elif c.state in [c.MEET,c.BARRY,c.LEAVE]:
		label="MEADOW LARK    /    36 RESIDENTS"
		ratio=c.age/3. if c.state==c.MEET else 1.-c.age/4.8 if c.state==c.LEAVE else 1.
	elif c.state==c.BENEFITS and c.age<2.45:
		label="DONUT     /     RACIAL BENEFITS"
		tone=VIOLET
		ratio=1.-c.age/2.45
	elif c.state in [c.TOAST,c.SHARE]:
		label="MANA TOAST    /    %d OF 2 STORED"%c.loot.toast
		ratio=c.loot.toast*.5
		tone=VIOLET
	elif c.transit>0.:
		box(0,0,1600,900,Color(.3,.64,.82,smoothstep(1.3,.02,c.transit)*.6))
	if label!="":
		frame(Rect2(23,298,371,72),Color(.03,.025,.04,.94),tone)
		txt(Vector2(48,329),label,18,WHITE,BOLD)
		strip(48,346,320,8,clampf(ratio,0.,1.),tone)

func escape_hud(e):
	if e.next.active:
		farewell_hud(e.next)
		return
	var label=""
	var ratio=0.
	var color=VIOLET
	if e.state==e.WATCH:
		label="DOOR TEST     /     %.1f s"%e.age
		ratio=e.age/e.RETURN_TIME
	elif e.mounted():
		label="BOILER    %d%%      /      %d m TO DROP"%[int(e.heat*100.),maxi(0,ceili(e.HOLE.x-g.p.x))]
		color=ORANGE if e.heat>=.75 else EMERALD
		ratio=e.heat
		frame(Rect2(23,375,371,44),BLACK,BRASS)
		var steer="W / S    Steer       •       Gap %d m"%ceili(e.gap) if e.state<e.BREACH else "Ruptured   •   Don’t slow down"
		txt(Vector2(49,403),steer,19,WHITE,BOLD)
	elif e.state==e.LURE:
		label="ELEMENTAL     /     %.1f s"%maxf(0.,7.-e.age)
		ratio=1.-e.age/7.
	elif e.state in [e.CAST,e.FUSE]:
		label="PUDDLE JUMPER     /     %.1f s"%e.delay
		ratio=e.delay/e.DELAY
		if e.state==e.CAST:
			mid(800,648,"1    PLACE BOMB     /     %.1f s"%maxf(0.,e.delay-3.),21,ORANGE,BOLD)
	if label!="":
		frame(Rect2(23,298,371,72),Color(.03,.025,.04,.94),color)
		txt(Vector2(48,329),label,18,WHITE,BOLD)
		strip(48,346,320,8,clampf(ratio,0.,1.),color)
	if e.state in [e.SPARK,e.LURE,e.RADIO]:
		shortcut(792,"C","Magic Missile" if e.state==e.SPARK else "Contact Brandon" if e.state==e.RADIO else "Puddle Jumper","%d MP"%int(g.second.mana),VIOLET)
	if e.mounted() and e.state not in [e.BROOD,e.GRAVITY] and not (e.state==e.BOLA and e.blocked(2)):
		var hint=e.hint()
		var w=BOLD.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+52
		frame(Rect2(800-w/2.,676,w,48),Color(.04,.03,.025,.92),GOLD)
		mid(800,708,hint,23,RICH,BOLD)

func evacuation_hud(f):
	if f.escape.active:
		escape_hud(f.escape)
		return
	if f.step in [f.CALL,f.PANIC]:
		shortcut(792,"C","Message Brandon" if f.step==f.CALL else "Confusing Fog","Ready",VIOLET)
	if f.step in [f.CLEAR,f.ESCORT] and f.cleared<5:
		frame(Rect2(23,298,371,67),Color(.03,.03,.035,.86),BRASS)
		txt(Vector2(48,326),"LANES    %d / 5      •      %d FULL JUGS"%[f.cleared,f.a.full],18,RICH,BOLD)
		strip(48,340,320,8,f.density,ORANGE)
	if f.step>=f.PANIC and f.step<=f.SEAL:
		frame(Rect2(23,298,371,74),Color(.03,.025,.04,.9),VIOLET)
		var state="RAGE ELEMENTAL     /     LV. 93"
		var value=clampf((g.p.x-f.front)/12.,0.,1.)
		if f.step==f.CAST:
			state="CAST NOW     /     %.1f s"%maxf(0.,4.8-f.age)
			value=1.-f.age/4.8
		elif f.step in [f.HOLD,f.FLIP,f.RESCUE,f.CARRY]:
			state="PROTECTIVE SHELL     /     %.1f s"%f.shell
			value=f.shell/20.
		elif f.step==f.SEAL:
			state="CLOSE THE DOOR"
			value=(1062.-f.front)/8.
		txt(Vector2(48,329),state,19,WHITE,BOLD)
		strip(48,346,320,8,clampf(value,0.,1.),EMERALD if f.shell>0 and f.step<f.RETURN else VIOLET)
		if f.step==f.HOLD:
			frame(Rect2(614,130,372,56),BLACK,GOLD)
			mid(800,163,"UNLOADING    /    %d%%"%int(f.age*100./5.8),21,WHITE,BOLD)
	if f.step==f.MAP and g.paused=="":
		frame(Rect2(634,129,332,94),BLACK,BRASS)
		mid(800,155,"PUPA STAGE    /    < 10 HOURS",18,RICH,BOLD)
		for n in 15: diamond(Vector2(674+18*n,188+6*sin(n*2.35)),6,ORANGE)

func ledger(f):
	var a=f.a
	var inv=f.inventory
	var rows=[
		["EQUIPMENT","BigBoi Boxers   •   Cursed     /     Bracer of Grull"],
		["SKILLS","Aiming 4    •    Slingshot 3    •    Explosives 7    •    Second Chance 4"],
		["PROTECTIVE SHELL",F.clock_string(f.cooldown) if f.cooldown>0 else "Ready    /    20 seconds"],
		["PUDDLE JUMPER",F.clock_string(a.jump_cd) if a.jump_cd>0 else "Ready"],
		["ALCHEMY","%d full jugs    •    %d empty    •    %d laminak    •    %d gold"%[a.full,inv.empties,a.material_count,a.gold]],
		["SUPPLIES","Healing potions ×%d    •    Fog ×%d    •    Dingo pelts ×%d"%[g.bottles+inv.reserve,inv.fog,g.second.pelt]],
		["SALVAGE","Alchemy table   •   Neighborhood map   •   Weights "+("deployed" if inv.weights else "packed")],
		["SCRATCH TICKETS","Dungeon Gold Rush    /    Fireball or Custard?" if inv.tickets else "None"]]
	if f.escape.active:
		var e=f.escape
		if e.next.active:
			var kit=e.next.loot
			rows[1]=["DONUT","Mana Toast ×%d"%kit.toast+("     •     Spike Module     •     Alarm Module" if kit.spike else "     •     Magic Missile     •     Second Chance 4")]
			rows[6]=["WORKBENCH","Gorgon Marital Aid" if kit.tool else "Chopper lost     •     Two bomb awards pending"]
			if kit.table: rows[6][1]+="   •   Sapper’s Table   •   Proximity Triggers ×10"
		elif e.lost_bike(): rows[6]=["SALVAGE","Chopper and trailer lost   •   %d achievements"%e.achievement_count]
		elif e.state>=e.READY: rows[6]=["BOMB CHICKEN","%d on the ramp   •   Last bomb in inventory   •   No sidecar"%(3-e.spent())]
	for i in rows.size():
		var y=307+i*46
		if i%2==0: box(406,y-26,790,42,Color(.17,.15,.15,.63))
		txt(Vector2(425,y),rows[i][0],17,RICH,BOLD)
		txt(Vector2(634,y),rows[i][1],20,WHITE)
	btn(545,708,"Party log     [ C ]",1,225)
	btn(800,708,"Equipment     [ V ]",2,225)
	btn(1055,708,"Resume     [ I ]",0,225)

func borough_hud():
	var b=g.borough
	txt(Vector2(59,271),b.hint(),18,EMERALD,BOLD)
	if b.racing() or b.step==b.THRUST:
		frame(Rect2(39,304,310,79),Color(.027,.021,.057,.92),BRASS)
		var racing=b.racing()
		mid(194,336,("IMPACT IN    %.1f s"%b.left) if racing else "LEVEL 15    /    BALL OF SWINE",22,ORANGE if b.left<10 and racing else VIOLET,BOLD)
		strip(64,352,260,7,b.left/46. if racing else 1.-b.hits/20.,Color("ce5489"))
		if not racing: shortcut(792,"C","Magic Missile","Refill" if b.rest>0 else "%d MP"%int(b.mana),VIOLET)
	if b.step==b.SPLIT:
		txt(Vector2(59,303),"Group %d of 3    /    %d left"%[b.wave,g.units.size()],19,VIOLET,BOLD)
	if b.field:
		frame(Rect2(1330,314,254,64),Color(.04,.04,.049,.88),BRASS)
		mid(1457,338,"BOROUGH FIELD GUIDE",18,RICH,BOLD)
		mid(1457,363,"Axebeaks    /    Levels 2–5",19,WHITE)

func trailer_hud():
	# The production trailer drops the crawl HUD. Keep only non-diegetic
	# subtitles, contextual controls and the standard pause menu.
	vignette.material.set_shader_parameter("blood",0.)
	vignette.material.set_shader_parameter("fog",0.)
	box(0,0,1600,72,BLACK)
	box(0,820,1600,80,BLACK)
	if g.borough.on_air:
		var b=g.borough
		var caption=b.SHOTS[b.replay][b.segment]
		mid(800,47,"Dungeon Crawler After Hours",26,RICH,SERIF)
		mid(800,849,caption[0],19,VIOLET,BOLD)
		mid(800,882,caption[1],24,WHITE)
		txt(Vector2(1360,48),"E   Next     •     Esc   Skip",18,DIM)
		return
	mid(800,48,"After Hours",27,RICH,SERIF)
	mid(800,868,g.objective(),23,WHITE)
	txt(Vector2(38,868),"Esc   Pause",19,DIM)
	if g.prompt()!="": btn(800,704,"[ E ]    "+g.prompt(),0,355,true)
	if not g.notices.is_empty():
		var msg=g.notices[0]
		frame(Rect2(450,108,700,84),Color(.02,.02,.04,.88),BRASS)
		mid(800,139,msg[0],20,msg[2],BOLD)
		mid(800,171,msg[1],22,WHITE)
	if g.borough.fade>0: box(0,0,1600,900,Color(1,1,1,g.borough.fade))
	if g.paused!="": overlay()

func training_hud():
	var t=g.training
	txt(Vector2(59,271),t.hint(),18,EMERALD,BOLD)
	if t.step in [t.LOCKED,t.BAR,t.SWING,t.GRAB,t.FINISH]:
		mid(800,91,"THE JUICER    /    LEVEL 9",17,RICH,BOLD)
		strip(584,102,432,8,t.boss_hp/960.,Color("bd2032"))
		if t.step<t.GRAB: shortcut(735,"3","Confusing Fog","%.1fs"%t.fog if t.fog>0 else "%d left"%t.scrolls,FX_COLOR[1])
	elif t.step<t.GUARD and t.rank==5:
		shortcut(735,"3","Missile power","3 MP" if t.fast else "6 MP",FX_COLOR[1])
	if t.step<t.DOWN and t.step!=t.FINISH:
		shortcut(792,"C","Neck bite" if t.step==t.GRAB else "Magic Missile    %d"%t.rank,"Jump!" if t.step==t.GRAB else "Refill" if t.sipping>0 else "%d MP"%int(t.mana),VIOLET)
	if t.step==t.DOWN:
		mid(800,641,"DONUT   /   CRITICAL",20,Color("ff827e"),BOLD)
		strip(650,652,300,6,1.-t.delay/10.,ORANGE)
	if t.step>=t.CLENCH:
		shortcut(792,"F","Grull    /    +3 STR","Active" if g.hero.rig.gauntlet.visible else "%.1fs"%maxf(0.,2.-t.charge),RICH)

func shortcut(y,key,label,state,c):
	frame(Rect2(30,y-27,261,44),Color(.04,.038,.047,.9),BRASS)
	mid(54,y+2,key,20,c,BOLD)
	txt(Vector2(80,y+2),label,19,WHITE,BOLD)
	mid(243,y+2,state,18,c,BOLD)

func click(pos:Vector2):
	if g.paused!="":
		for b in buttons:
			if b[0].has_point(pos):
				g.menu_action(b[1])
				break
		return true
	if g.stage==8 and g.borough.trailer():
		if pos.y>820 and pos.x<190: g.panel("pause")
		elif g.prompt()!="" and Rect2(618,676,364,58).has_point(pos): g.interaction()
		else: return false
		return true
	if g.stage==7 and Rect2(30,708,261,44).has_point(pos):
		g.training.special()
		return true
	if not g.riding and g.stage in [2,6] and Rect2(30,708,261,44).has_point(pos):
		g.drink_iron()
		return true
	if not g.riding and not g.sleeve and Rect2(30,765,261,44).has_point(pos):
		g.command_donut()
		return true
	for i in 6:
		if slot_rect(i).grow(4).has_point(pos):
			g.cast(i)
			return true
	if pos.x<158 and pos.y>827:
		g.panel("help" if pos.y<866 else "pause")
		return true
	if pos.x<292 and pos.y<163:
		g.panel("bag")
		return true
	if g.prompt()!="" and Rect2(560,666,480,64).has_point(pos):
		g.interaction()
		return true
	return false

func btn(x,y,title,index,w:=252,lit:=false):
	var r=Rect2(x-w/2.,y-24,w,48)
	var over=r.has_point(get_local_mouse_position())
	frame(r,Color("6b4520") if over or lit else Color("201d1b"),RICH if over or lit else BRASS)
	mid(x,y+7,title,21,WHITE if over or lit else RICH,BOLD)
	buttons.append([r,index])

func overlay():
	box(0,0,1600,900,Color(.004,.008,.012,.68))
	frame(Rect2(358,127,884,648),Color("100f11"),GOLD,17)
	frame(Rect2(367,136,866,630),Color("161517"),Color("554331"),13)
	for i in [-1,1]:
		for j in [-1,1]:
			diamond(Vector2(800+427*i,451+308*j),7,GOLD)
	var page=g.paused
	if g.stage==9 and (page in g.second.PAGES or page in g.second.road.PAGES or page in g.second.road.raid.PAGES or page in g.second.road.raid.flight.Story.PAGES):
		training_page(page)
		return
	if g.stage==8 and page in g.borough.PAGES:
		training_page(page)
		return
	if page=="start":
		mid(800,185,"DUNGEON CRAWLER CARL     /     FLOORS ONE & TWO",18,RICH,BOLD)
		mid(800,243,"The Royal Court",40,WHITE,SERIF)
		decor(800,274,430)
		portrait(Vector2(726,369),64,carl_portrait,CARL_REGION)
		portrait(Vector2(874,369),64,donut_portrait,DONUT_REGION)
		mid(800,488,"From the warrens to the goodbye at the stairs",24,WHITE)
		mid(800,525,"Chapters 23–41    •    Chapter 23 uses a completed v3 camp save when available.",20,DIM)
		if FileAccess.file_exists(g.previous()):
			btn(618,598,"Chapter 23    [ E ]",5,334,true)
			btn(982,598,"Resume previous save    [ R ]",8,334)
		else: btn(800,598,"Chapter 23     /     Troglodytes     [ E ]",5,455,true)
		for i in 9:
			btn(444+89*i,693,["15  Esc","20  N","26  G","30  L","32  U","33  P","36  J","40  K","41  H"][i],[-1,4,7,9,10,11,12,13,14][i],82,i==8)
		return
	if g.stage==7 and page in g.training.PAGES:
		training_page(page)
		return
	var title={"bag":"The Royal Court","help":"Controls","trade":"Goblin Copper Chopper","pause":"Game paused","log":"Party log","won":"Stairwell reached","lost":"Crawler lost","chapter":"The Desperado Pass","loot":"Safe Room",
		"evidence":"Three skulls","freeze":"Naughty","trap":"A rat’s inventory","paint":"Fresh paint","warning":"The spiral","watch":"Behind the gate","camp":"Meadow Lark","residents":"The evacuation","protection":"The locked gate","ending":"Forty hours"}[page]
	mid(800,181,"DUNGEON CRAWLER CARL     /     SECOND FLOOR" if g.stage==9 else "DUNGEON CRAWLER CARL     /     FIRST FLOOR",18,RICH,BOLD)
	mid(800,232,title,38,WHITE,SERIF)
	decor(800,259,455)
	match page:
		"evidence","freeze","trap","paint","warning","watch","camp","residents","protection","ending":
			east_page(page)
		"bag":
			if g.second.road.raid.flight.active and not g.appraised:
				ledger(g.second.road.raid.flight)
				return
			portrait(Vector2(499,350),63,carl_portrait,CARL_REGION)
			portrait(Vector2(875,350),63,donut_portrait,DONUT_REGION)
			txt(Vector2(589,328),"Carl",25,RICH,SERIF)
			txt(Vector2(589,361),"Human   /   #4,122",22,WHITE)
			txt(Vector2(589,391),"Level %d    •    %d / 320 XP"%[g.level,g.xp],21,DIM)
			txt(Vector2(960,328),"Princess Donut",22,RICH,SERIF)
			txt(Vector2(960,361),"Party leader   /   #4,119",22,WHITE)
			txt(Vector2(960,391),"Magic Missile   •   Sepsis",21,DIM)
			var carl=["Nightgaunt Cloak of Stoutness","Trollskin Shirt    •    Blocks Take Down","Right glove and sleeve" if g.sleeve else "Right glove and sleeve    /    Dissolved"]
			var donut=["Crown of the Sepsis Whore","Talisman of the Slate Butterfly","Charisma   %d"%[37 if g.stage<2 else 39]]
			if g.stage>=4:
				carl=["Desperado Pass   •   12 Constitution","Trollskin Shirt   •   Blocks Take Down","Determine Value   /   Level 1"]
				if g.stage==6: carl[1]="Spiked kneepads   •   Roll into thugs"
				donut=["Desperado Pass   •   +2 Dexterity","Fae Scale Crupper","Minion Army   /   Needs 50 mana"]
			if g.stage==7:
				carl=["Strength   9    •    Constitution   12","Nightgaunt cloak   /   Tongue poison","Spiked kneepads    •    Desperado Pass"]
				donut=["Strength   18    •    Fae Scale Crupper","Magic Missile   %d    •    %d mana"%[g.training.rank,int(g.training.mana)],"Minion Army    /    Needs 50 mana"]
				if g.training.step>=g.training.CLENCH:
					carl=["Grull   /   +3 STR in fist mode","Dexterity +1    •    Iron Punch +2","Powerful Strike +1    •    Stun 2%"]
					donut=["Dexterity bracelet    •    Dodge 4","Puddle Jumper    /    20 mana","12 Heal scrolls    •    Strength 18"]
			if g.stage>=8:
				carl=["Grull   /   +3 STR in fist mode","Dexterity +1    •    Iron Punch +2","Powerful Strike +1    •    Stun 2%"]
				donut=["Charisma 41    •    Dexterity bracelet","Puddle Jumper    /    20 mana","12 Heal scrolls    •    Strength 18"]
			if g.stage==9 and g.second.step>=g.second.BOOK:
				carl[1]="Pugilism 10    •    Pedicure Kit"
				carl[2]="Goo-Inator 3000    /    Workbench only"
				if g.second.step>=g.second.ARRIVAL: donut[2]="Second Chance    /    Necromancy"
				var a=g.second.road.raid
				if a.active:
					carl[1]="Slingshot 3    •    Aiming 4" if a.step>=a.SPOILS else "Pugilism 10    •    Slingshot 3"
					if a.armor: carl[2]="BigBoi Boxers    /    Protective Shell"
					donut[1]="Puddle Jumper    /    %d min"%ceili(a.jump_cd/60.) if a.jump_cd>0 else "Puddle Jumper    /    20 mana"
					donut[2]="Second Chance 4    •    %d MP"%int(g.second.mana)
			for i in 3:
				txt(Vector2(452,446+32*i),carl[i],21,WHITE)
				txt(Vector2(837,446+32*i),donut[i],21,WHITE)
			decor(800,539,654)
			mid(800,581,"%d sealed %s      /      %d coal      /      %d Iron Skin      /      %d healing potions"%[g.boxes,"box" if g.boxes==1 else "boxes",g.coal,g.doses,g.bottles],22,RICH)
			var detail="Goblin Pass   /   Two bags of dungeon meth to trade."
			if g.stage>=1: detail="Copper Chopper   /   %s      •      %d bomb parts"%["In inventory" if not g.bike.visible else "Deployed",g.scrap]
			if g.stage>=4 and g.appraised: detail="Most valuable unequipped item    /    Tome of Wisp Armor"
			if g.stage==7 and not g.appraised: detail="100 Bloodlust shuriken    /    Determine Value potion    /    Gym equipment" if g.training.step>=g.training.CLENCH else "%d Scrolls of Confusing Fog    /    Copper Chopper in inventory"%g.training.scrolls
			if g.stage==8: detail="Borough Field Guide    •    Pig Harness    •    Ruby necklace" if g.borough.field else "Bloodlust spike strips    •    Modular redoubt    •    Gym equipment"
			if g.stage==9:
				detail="Borough Field Guide    •    Pig Harness    •    Ruby necklace"
				if g.second.step>g.second.TRACE: detail="Grub hemolymph    •    %d dingo pelts    •    Borough Field Guide"%g.second.pelt
				if g.second.step==g.second.SCOUT and g.second.road.step>=g.second.road.RAISE: detail="Slingshot    •    Rev-Up leaflet    •    Moonshine" if g.second.road.step<g.second.road.LOOK else "Slingshot 3    •    Second Chance 4    •    Jug O’ Boom ×2"
				var a=g.second.road.raid
				if a.active:
					detail="Jug O’ Boom ×%d    •    1 hobgoblin detonator"%maxi(0,3-g.second.road.spent)
					if a.gold: detail="50 gold    •    Laminak ×%d    •    Full jugs ×%d    •    %s"%[a.material_count,a.full,"Neighborhood map" if a.step>=a.EAST else "Last detonator" if a.step<a.RUN else "No detonators"]
			mid(800,625,detail,21,DIM)
			btn(545,708,"Party log     [ C ]",1,225)
			if g.stage>=4: btn(800,708,"Supplies     [ V ]" if g.appraised else "Appraise     [ V ]",2,225)
			btn(1055,708,"Resume     [ I ]",0,225)
		"log":
			for i in mini(5,g.logbook.size()-g.log_page*5):
				var n=g.logbook[i+g.log_page*5]
				txt(Vector2(427,309+i*72),n[0],19,GOLD,BOLD)
				txt(Vector2(427,337+i*72),n[1],21,WHITE,SANS)
			if g.log_page>0: btn(520,709,"Newer    [ ← ]",2,184)
			if g.logbook.size()>(g.log_page+1)*5: btn(1080,709,"Older    [ → ]",3,184)
			btn(800,709,"Back to inventory",0)
		"help":
			var rows=[
				["WASD    /    LEFT CLICK","Walk or hold click to follow. Mouse wheel zooms."],
				["HOLD F    /    CLICK MOB","Brawl. Crush a latched sticker before it explodes."],
				["RIGHT CLICK    /    1","Throw dynamite at the pointer. Costs 25 stamina."],
				["2    /    R","Stomp. Shed stickers, then get out of the circles."],
				["3    /    C","Iron Skin for two   /   Call Donut’s missile volley."],
				["V    /    1    /    2","Boost at Pilot 5   /   Vent pressure   /   Vent heat." if g.stage==6 else "Remix ride   /   Vent pressure   /   Vent heat."],
				["SPACE    /    Q","Evade an attack   /   Use a healing potion."],
				["E    /    I","Interact   /   Inspect party, supplies and loot."],
				["M    /    F11    /    ESC","Toggle audio   /   Fullscreen   /   Pause."]]
			if g.stage==7:
				rows[4]=["3    /    C","Switch missile power or cast fog in the gym. C calls Donut."]
				rows[5]=["F    /    C","Swing the barbell. Call Donut when Carl can’t move."]
			if g.stage==8:
				rows[1]=["HOLD F","Stab from under the ramp. Brawl after the walls retract."]
				rows[2]=["E","Deploy spike strips, stow the cart, build the fort."]
				rows[4]=["C","Call for a missile while the formation is trapped."]
				rows[5]=["SPACE","Roll through the gap in a moving wall."]
			if g.stage==9:
				rows[1]=["HOLD F","Keep a fist closed for two seconds to engage Grull."]
				rows[3]=["2    /    E","Stomp nearby remains or destroy one at a time."]
				rows[4]=["C","Signal Donut. Her shots use three or six mana."]
				rows[5]=["SPACE","Dodge a lunge or a Mind Horror pulse."]
				if g.second.step==g.second.SCOUT:
					rows[1]=["F","Punch up close or shoot when the sling is equipped."]
					rows[3]=["1","Test the jug on the bodies. Keep your distance."]
					rows[4]=["C","Magic Missile or Second Chance during practice."]
					rows[5]=["SPACE","Dodge stones. The Taint blocks all healing."]
					if g.second.road.raid.active:
						rows[1]=["F","Fire the sling while covering the exit."]
						rows[3]=["1","Throw once for each gold circle in the corridor."]
						rows[4]=["C","Jump, fire Magic Missile or raise the courier."]
						rows[5]=["SPACE","Dodge the red circles. Run to the table for cover."]
						if g.second.road.raid.flight.active:
							rows[1]=["F   /   2","Crush a path or stomp the nearest group of grubs."]
							rows[2]=["1","Burn a lane or throw the last jug from the doorway."]
							rows[3]=["C","Contact Brandon or use Confusing Fog."]
							rows[4]=["2    /    E","Raise Protective Shell by the narrow door."]
							rows[5]=["SPACE    /    Q","Evade a strike or use a spare healing potion."]
							if g.second.road.raid.flight.escape.next.active:
								rows[1]=["E","Run the clear stretch or use the marked object."]
								rows[2]=["HOLD F","Punch the rider first, then the dingo."]
								rows[3]=["C","Magic Missile costs three mana. Get within range."]
								rows[4]=["SPACE    /    Q","Roll clear of the red circle or drink a potion."]
								rows[5]=["I    /    V","Inspect the ledger or switch to equipment."]
							elif g.second.road.raid.flight.escape.active:
								rows[1]=["W   /   S","Steer across the hall. Click to aim for a lane."]
								rows[2]=["1","Release a bomb, fire the remote or place the last one."]
								rows[3]=["2","Throw the chain, then oil the stairwell approach."]
								rows[4]=["C","Light the fuse, start the jump or radio Brandon."]
								rows[5]=["F   /   SPACE","Push through the breach. Jump clear at the stairs."]
			for i in rows.size():
				txt(Vector2(445,301+38*i),rows[i][0],20,RICH,BOLD)
				txt(Vector2(700,301+38*i),rows[i][1],22,WHITE)
			mid(800,645,"Space toggles low speed on the chopper. On foot, roll into a spear carrier to strike." if g.stage==6 else "The gold diamond tracks your goal. A green room is safe. Red circles warn of attacks.",20,DIM)
			btn(800,710,"Resume",0)
		"pause":
			mid(800,315,g.objective(),24,WHITE)
			btn(800,390,"Resume",0,300,true)
			btn(800,457,"Controls",1,300)
			btn(800,524,"Restart from Chapter 15",2,300)
			btn(800,591,"Exit game",3,300)
			if g.stage==0:
				btn(430,682,"20    [ N ]",4,132)
				btn(578,682,"23    [ T ]",5,132,true)
				btn(726,682,"26    [ G ]",7,132)
				btn(874,682,"30    [ L ]",9,132)
				btn(1022,682,"32    [ U ]",10,132)
				btn(1170,682,"33    [ P ]",11,132)
			else: mid(800,693,"Progress saves at milestones. Restarting clears this version’s checkpoint.",20,DIM)
		"trade":
			portrait(Vector2(800,350),66,donut_portrait,DONUT_REGION)
			mid(800,467,"CHAPTERS 15–16     /     GOBLIN PASS",19,RICH,BOLD)
			mid(800,515,"Your tattoo gets you through the door. Donut negotiates with the shamankas.",23,WHITE)
			mid(800,555,"They want two bags of meth and a lead on where to get more.",23,WHITE)
			mid(800,616,"In return, you get a steam chopper with a sidecar, coal and explosives.",22,RICH)
			btn(649,706,"Leave",1)
			btn(950,706,"Make the trade     [ E ]",0,270,true)
		"loot","chapter":
			if page=="chapter":
				mid(800,314,"BOOK ONE     /     CHAPTER 19 COMPLETE",21,RICH,BOLD)
				mid(800,351,"The blast killed the chieftain. The room also held goblin families.",23,WHITE)
				mid(800,386,"Both get the Desperado Pass. Donut gets scale armor and a Minion Army tome.",21,DIM)
				mid(800,418,"Carl gains 2 Constitution and Determine Value. Use V in your inventory to appraise.",20,RICH)
			else:
				mid(800,320,"RESTED     /     HEALTH AND POTIONS RESTORED",20,EMERALD,BOLD)
				mid(800,369,"%d boxes opened so far. Your party has rested."%g.opened,23,WHITE)
			mid(800,468,"Original bonus arena    /    Choose a perk",22,RICH,SERIF)
			for i in 3:
				var name=["Impact","Shrapnel","Royal"][i]
				var x=552+i*248
				btn(x,533,"%d    %s"%[i+1,name],i+1,218,g.mod==name)
				mid(x,594,["+28% brawling","+38% bomb damage","+45% Magic Missile"][i],20,WHITE)
			if page=="chapter":
				btn(542,695,"Stay here     [ Esc ]",5,204)
				btn(776,695,"Mongo arena     [ B ]",6,226)
				btn(1040,695,"Chapter 20     [ E ]",0,255,true)
			else: btn(800,700,"Return     [ E ]",0,320,true)
		"lost","won":
			var won=page=="won"
			portrait(Vector2(800,369),77,donut_portrait if won else carl_portrait,DONUT_REGION if won else CARL_REGION)
			mid(800,512,("You enter stasis until the floor collapses." if g.remaining>21600 else "You descend ahead of the other crawlers.") if won else "The floor collapsed." if g.remaining<=0 else "The Royal Court has fallen.",26,RICH)
			mid(800,578,"Level %d      •      %d kills      •      %d loot boxes opened"%[g.level,g.kills,g.opened],24,WHITE)
			if not won and not g.retry_data.is_empty():
				btn(647,695,"Retry checkpoint",0,270,true)
				btn(952,695,"Restart from Chapter 15",1,270)
			else: btn(800,695,"Restart from Chapter 15     [ E ]",0,300,true)

func east_page(page:String):
	var r=g.east
	var cards={
		"evidence":["FRANK Q    /    LEVEL 8    /    CRAWLER KILLER × 3",
			"He says his partner died and Rebecca Wong shot him first.",
			"His fingers keep tapping. His cookie just paid out 9.8 XP.",
			"Rebecca had an apple core from a tutorial guild.",
			"Which clue proves a party member is still alive?"],
		"freeze":["SAFE ROOM    /    FIRST VIOLATION",
			"The missing 0.2 XP went to a living party member.",
			"Carl warns Donut in chat, then turns his back to draw them out.",
			"Maggie My fires from hiding. Frank aims at Donut. Both freeze.",
			"Leave now. Neither of you needs a Crawler Killer skull."],
		"trap":["EXPLOSIVES HANDLING    /    LEVEL 5",
			"The inventory opens both ways. The fuses keep burning inside.",
			"Carl can leave a lit smoke bomb and dynamite for anyone looting the rat.",
			"Or leave it empty and fight through the rats on the road.",
			"The trap follows the book. Skipping it is an alternate encounter."],
		"paint":["WET SPRAY PAINT    /    STAIRS TO THE EAST",
			"The arrow promises other people and a way down.",
			"Someone’s picked the Chilly Goats clean. All of them.",
			"Donut can check the bodies for the names of the killers.",
			"Follow the evidence on foot or risk riding blind."],
		"warning":["FLOOR TWO    /    STAIRWELL DETECTED",
			"Somebody painted a warning right across the path.",
			"Going deeper into the spiral could activate a borough boss.",
			"Carl thought the stairs were supposed to be clear this early.",
			"Stow the chopper. Look through the gate before taking another step."],
		"watch":["THE WALLS SHAKE    /    A RUSH OF AIR",
			"Something pink rolls past the opening, filling the entire corridor.",
			"The sound is like a train. The smell is considerably worse.",
			"Beyond the drawbridge the passages curve back around each other.",
			"You hear people talking by the tents."],
		"camp":["CHAPTER 22    /    WENATCHEE",
			"Brandon, Chris, Yolanda and Imani are looking after the residents.",
			"Agatha is here too. The stairwell lies at the center of the maze.",
			"“THERE ARE A LOT OF PEOPLE HERE, CARL.”",
			"Ask about the residents and the gate before you commit."],
		"residents":["MEADOW LARK ELDERCARE    /    BRANDON’S ACCOUNT",
			"A fire put the residents outside just before the collapse.",
			"The dungeon healed ailments. It didn’t turn back the years.",
			"Some chose to stay in a Safe Room. About thirty-three are here.",
			"Scouts who went looking for another route never made it back."],
		"protection":["BOROUGH BOSS    /    THE WATCH",
			"From here, everyone can see into the maze.",
			"Nothing fired through the gate can touch whatever’s rolling inside.",
			"Once the fight starts, nobody outside can come to the rescue.",
			"The team will have to enter together."],
		"ending":["FIRST FLOOR    /    CHAPTER 22 COMPLETE",
			"The residents need a way down. The four staff can’t clear it alone.",
			"Train first. Watch episode three. Come back and fight together.",
			"The gate stays open. The boss is still inside.",
			"Checkpoint saved    •    Cover the trail before you leave to train"]
	}
	var lines=cards[page]
	mid(800,322,lines[0],22,RICH,BOLD)
	for i in 3: mid(800,392+i*48,lines[i+1],24,VIOLET if page=="camp" and i==2 else WHITE)
	decor(800,543,322)
	mid(800,592,lines[4],21,EMERALD if page=="ending" else RICH,BOLD)
	match page:
		"evidence":
			btn(545,693,"1    Three skulls",1,224)
			btn(800,693,"2    Cookie payout",2,224)
			btn(1055,693,"3    Apple core",3,224)
		"freeze":
			mid(800,634,"Donut spots the split too." if r.clue==2 else "Donut points out the split. Remember your own cookies?",20,VIOLET)
			btn(800,699,"Head for the exit     [ E ]",0,306,true)
		"trap","paint":
			btn(632,694,"Leave it empty     [ V ]" if page=="trap" else "Ride past     [ V ]",1,283)
			btn(968,694,"Set the trap     [ E ]" if page=="trap" else "Check the trail     [ E ]",0,283,true)
		"camp":
			btn(542,690,"1    Residents"+("    •" if r.topics&1 else ""),1,212,r.topics&1!=0)
			btn(786,690,"2    Gate"+("    •" if r.topics&2 else ""),2,212,r.topics&2!=0)
			if r.topics==3: btn(1040,690,"Make a plan     [ E ]",0,237,true)
		"ending":
			btn(550,696,"Save and exit",1,200)
			btn(794,696,"Stay here    [ Esc ]",-1,227)
			btn(1044,696,"Chapter 23    [ E ]",0,230,true)
		_: btn(800,694,"Continue     [ E ]",0,280,true)

func training_page(page:String):
	var f=g.second.road.raid.flight
	var lines=f.Story.PAGES[page] if f.active and page in f.Story.PAGES else g.second.road.raid.PAGES[page] if g.stage==9 and page in g.second.road.raid.PAGES else g.second.road.PAGES[page] if g.stage==9 and page in g.second.road.PAGES else g.second.PAGES[page] if g.stage==9 else g.borough.PAGES[page] if g.stage==8 else g.training.PAGES[page]
	mid(800,181,"SECOND FLOOR    /    EARTH" if g.stage==9 else g.borough.chapter() if g.stage==8 else "DUNGEON CRAWLER CARL     /     FIRST FLOOR",18,RICH,BOLD)
	mid(800,232,lines[0],37,WHITE,SERIF)
	decor(800,259,455)
	mid(800,322,lines[1],21,RICH,BOLD)
	for i in 3: mid(800,392+i*48,lines[i+2],23,WHITE)
	decor(800,543,322)
	mid(800,592,lines[5],21,EMERALD,BOLD)
	if page=="lesson":
		btn(545,693,"1    His wrists",1,220)
		btn(800,693,"2    Neck vein",2,220)
		btn(1055,693,"3    His ankles",3,220)
	elif page=="show":
		btn(620,694,"1    Carl’s montage",1,305)
		btn(980,694,"2    Donut’s promise",2,305)
	else:
		var label={"glass":"Enter together","rescue":"Help her up","boxes":"Equip the bracer","ready":"Chapter 26","bump":"Run","return":"Chapter 30    /    Floor Two","forward":"Chapter 32    /    Scout","guards":"Hold position"}.get(page,"Continue")
		if page=="guards": label="Chapter 33    /    Ambush"
		if page=="visitor": label="Chapter 36    /    Zev"
		if page=="workshop": label="Chapter 40    /    Ride"
		if page=="stairs_clear": label="Chapter 41    /    Return"
		if page=="mechanic41": label="Open silver"
		if page=="sapper41": label="Open both"
		if page=="cold_open": label="Stay in the trailer"
		btn(800,694,label+"     [ E ]",0,320,true)
