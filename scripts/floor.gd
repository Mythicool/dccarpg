extends RefCounted

const ROOMS = [
	Rect2(-7,-7,14,14), Rect2(-13,-2.5,6,5), Rect2(-82,-5,9,10),
	Rect2(7,-2.5,6,5), Rect2(13,-6,11,12), Rect2(-4.5,-14,9,7),
	Rect2(-9,-30,18,16), Rect2(-27,-7,14,14), Rect2(-45,-7,18,5),
	Rect2(-45,2,18,5), Rect2(-59,-7,14,14), Rect2(-73,-2.5,14,5),
	# Beyond the Safe Room. The cut skips the return through the galleries.
	Rect2(40,-4,30,8), Rect2(70,-4,42,8), Rect2(104,4,8,44),
	Rect2(100,48,16,16), Rect2(116,52,30,8), Rect2(146,48,14,16),
	Rect2(160,52,28,8), Rect2(188,48,14,16), Rect2(191,64,8,19),
	Rect2(185,83,20,16),
	# Retrace the signs, turn south through the warrens, then east to the gym.
	Rect2(240,51,28,10), Rect2(268,49,14,14), Rect2(282,47,22,18),
	Rect2(296,65,8,20), Rect2(292,85,20,16), Rect2(312,89,14,8),
	Rect2(326,84,22,18), Rect2(348,90,14,6), Rect2(362,83,26,20),
	Rect2(410,83,20,20),
	Rect2(460,86,50,14),Rect2(510,79,36,28),Rect2(546,90,20,6),Rect2(580,87,16,12),
	Rect2(700,88,20,10),Rect2(720,84,20,18),Rect2(740,88,18,10),
	Rect2(758,84,20,18),Rect2(778,88,18,10),Rect2(796,82,28,22),
	Rect2(850,83,20,20),Rect2(870,78,22,10),Rect2(892,78,15,30),
	Rect2(870,98,22,10),Rect2(907,89,13,8),Rect2(920,82,21,22),
	Rect2(927,78,7,4),Rect2(917,58,28,20),Rect2(945,65,42,6),Rect2(987,58,20,20),
	# Service spur, train yard, boundary passage and the disguised refuge.
	Rect2(959,71,8,19),Rect2(959,90,40,10),Rect2(999,90,62,10),
	Rect2(1061,94,2,2),Rect2(1063,87,24,16),
	# The long straight and the exposed landing at the foot of the run.
	Rect2(1120,89,80,12),Rect2(1200,89,80,12),Rect2(1280,89,58,12),Rect2(1338,82,36,26),
	# Past the lip, through the kobold patrols, then a separate rented trailer.
	Rect2(1374,90,36,10),Rect2(1410,88,18,14),Rect2(1450,88,18,14)
]
const TRAIN_BENDS=[Vector2(300,56),Vector2(300,93),Vector2(360,93),Vector2(367,93)]
const BENDS=[Vector2(108,0),Vector2(108,56),Vector2(195,56)]
const GUIDE = Vector2(-78,0)
const CACHE = Vector2(21,0)
const EXIT = Vector2(0,-28)
const GATE = Vector2(0,-13)
const FOUR = [Vector2(1,1),Vector2(-1,1),Vector2(1,-1),Vector2(-1,-1)]
const UP := Vector2(-0.5240974,-0.8516583)
const RIGHT := Vector2(0.8516583,-0.5240974)

static func world(p:Vector2, y:=0.0) -> Vector3:
	return Vector3(p.x,y,p.y)

static func region(p:Vector2) -> int:
	if p.x>=959. and p.y>=71. and (p.x<967. or p.y>=79.):
		for i in range(52,ROOMS.size()):
			if ROOMS[i].has_point(p): return i
		return -1
	var start:=36 if p.x>=700 else 32 if p.x>=460 else 22 if p.x>=240 else 12 if p.x>=40 else 0
	for i in range(start,ROOMS.size()):
		if ROOMS[i].has_point(p):
			return i
	return -1

static func legal(p:Vector2, radius:float, locked:bool, arena:bool) -> bool:
	if locked and p.y < -12.6: return false
	if arena and p.y > -14.4: return false
	for corner in FOUR:
		if region(p+corner*radius)<0: return false
	return true

static func walk(p:Vector2, motion:Vector2, radius:float, locked:bool, arena:bool) -> Vector2:
	var step := motion / maxf(1,ceilf(motion.length()/0.22))
	for n in maxi(1,ceili(motion.length()/0.22)):
		if legal(p+Vector2(step.x,0),radius,locked,arena): p.x+=step.x
		if legal(p+Vector2(0,step.y),radius,locked,arena): p.y+=step.y
	return p

static func clear_line(a:Vector2,b:Vector2,radius:=0.33) -> bool:
	var steps := ceili(a.distance_to(b)/0.32)
	for i in range(1,steps):
		if not legal(a.lerp(b,float(i)/steps),radius,false,false): return false
	return true

# Direct steering when visible, otherwise follow the portals between rooms.
# Commit to the current fork until the player emerges on the other side.
static func route(a:Vector2,b:Vector2) -> Vector2:
	if a.x>=945. and b.x>=945.:
		if clear_line(a,b,.39): return b
		var hinges=[Vector2(986,68),Vector2(963,68),Vector2(963,95),Vector2(1060,95),Vector2(1064,95)]
		var index=func(v:Vector2):
			if v.y<78. and v.x>967.: return 0 if v.x>=987. else 1
			if v.y<90.: return 2
			return 3 if v.x<1061. else 4 if v.x<1063. else 5
		var src=index.call(a)
		var dst=index.call(b)
		if src!=dst:
			var next:Vector2=hinges[src if src<dst else src-1]
			if src==2: next=hinges[2 if dst>2 else 1]
			if src==3 and dst<3: next=hinges[2]
			if a.distance_to(next)<.5:
				for i in range(hinges.size()):
					var j=i if src>dst else hinges.size()-1-i
					if a.distance_to(hinges[j])>.5 and clear_line(a,hinges[j],.39): return hinges[j]
			return next
		return b
	if a.x>=850.:
		if clear_line(a,b,.39): return b
		# Approach the breach and both ends of the east passage squarely.
		if minf(a.y,b.y)<82.:
			if a.y>78. or b.y>78.:
				if a.y>=82.: return Vector2(930.5,83.5)
				if a.y<=78.: return Vector2(930.5,76.5)
				return Vector2(930.5,76.5 if b.y<78. else 83.5)
			if a.x<945.: return Vector2(944.,68.)
			if a.x>=987.: return Vector2(988.,68.)
			return Vector2(943. if b.x<945. else 989.,68.)
		if a.x>=920. and b.x<920.: return Vector2(921.,93.)
		if b.x>=920. and a.x<920.: return Vector2(921.,93.) if a.x>=907. else Vector2(901,93)
		var lane=83. if b.y<93. else 103.
		if a.x<870. and b.x>=870.: return Vector2(867,85. if lane==83. else 101.)
		if a.x>907. and b.x<907.: return Vector2(901,93)
		if a.x>=892. and b.x>=907.: return Vector2(901,93)
		if a.x>=892. and b.x<892.: return Vector2(898,lane)
		if b.x<870. and (a.y<88. or a.y>98.): return Vector2(868,85 if a.y<88. else 101)
		return Vector2(898,83 if a.y<93. else 103)
	if a.x>=700.:
		if a.x>=796. and b.x>=796.:
			if absf(a.x-810.)>3.67 and b.y<91.7: return Vector2(810.,93.)
			if absf(b.x-810.)>3.67 and a.y<91.7: return Vector2(810.,93.)
		if clear_line(a,b,.4): return b
		return Vector2(a.x,93.) if absf(a.y-93.)>.3 else Vector2(b.x,93.)
	if clear_line(a,b,.38): return b
	if a.x>=460:
		if a.x>=580: return b
		return Vector2(538,93) if maxf(a.x,b.x)>546 else Vector2(516,93)
	if a.x>=240:
		var back:=region(a)>region(b)
		var next_point:=b
		for i in TRAIN_BENDS.size():
			var bend:Vector2=TRAIN_BENDS[-1-i if back else i]
			var delta:float=(bend.x+bend.y-a.x-a.y)*(-1 if back else 1)
			if delta<.1 or not clear_line(a,bend,.41): continue
			next_point=bend
			if clear_line(bend,b,.38): break
		return next_point
	if a.x>=40:
		# Choose the furthest visible bend in the direction of travel. A click
		# across an inside corner must not steer the sidecar into the wall.
		var forward:=region(a)<=region(b)
		var next_point:=b
		for j in 3:
			var corner:Vector2=BENDS[j if forward else 2-j]
			if (corner.x+corner.y-a.x-a.y)*(1 if forward else -1)<.45: continue
			if (corner.x+corner.y-b.x-b.y)*(1 if forward else -1)>8.: continue
			if clear_line(a,corner,.48): next_point=corner
		return next_point
	# Opposite sides of the divider can share an x coordinate. Return to
	# the open east junction before crossing, even while the west gate is shut.
	if b.x<=-27 and b.x>=-45 and a.x>=-45 and a.x<-25.:
		if a.x<-26.2 and a.y*b.y<0: return Vector2(-25.6,signf(a.y)*4.5)
		if a.x>=-26.2: return Vector2(-25.6,signf(b.y)*4.5)
	if a.y<-7 and a.x>=-9:
		if a.y<-14 and b.y>=-14: return Vector2(0,-13)
		return Vector2(0,-6) if b.y>=-7 else Vector2(0,-15)
	if b.y<-7 and absf(a.x)<6: return Vector2(0,-8)
	var lane:=4.5 if (a.y if a.x<=-27 and a.x>=-45 else b.y)>0. else -4.5
	var east:=b.x>a.x
	var portals:=[Vector2(-74,0),Vector2(-58,0),Vector2(-46,lane),Vector2(-26,lane),
		Vector2(-14,0),Vector2(-6,0),Vector2(6,0),Vector2(14,0)]
	if not east: portals.reverse()
	for point:Vector2 in portals:
		if (point.x-a.x)*(1 if east else -1)<.4:
			if absf(point.x-a.x)<.42 and absf(point.y-a.y)>.5 and point.x==-26 and b.x<-27: return point
			continue
		if (point.x-b.x)*(1 if east else -1)>1.: break
		if clear_line(a,point,.38): return point
		# Align with a narrow doorway instead of walking into its jamb.
		return Vector2(a.x,point.y)
	return b

static func screen_dir(v:Vector2) -> Vector2:
	return Vector2(v.dot(RIGHT),-v.dot(UP)*0.723).normalized()

static func clock_string(remaining:float) -> String:
	var t:=maxi(0,ceili(remaining))
	return "%dd %02dh %02dm %02ds" % [int(t/86400.0),int(t/3600.0)%24,int(t/60.0)%60,t%60]
