extends SceneTree
const Floor=preload("res://scripts/floor.gd")
const Flight=preload("res://scripts/flight.gd")
var failures:=0
var count:=0

func _initialize():
	for start in [Vector2(963,79),Vector2(963,96),Vector2(970,91),Vector2(983,91),Vector2(987,94),Vector2(971,97)]:
		run_path(Flight.LINK,start,985.,3)
	for start in [Vector2(970,91),Vector2(980,91),Vector2(987,94),Vector2(973,96.8)]:
		run_path(Flight.ESCORT,start,985.,3)
	for start in [Vector2(1003,91),Vector2(1019,91),Vector2(1021,95),Vector2(1005,97),Vector2(999.5,94)]:
		run_path(Flight.TAIL,start,1020.,5)
	for start in [Flight.ELLE,Vector2(1055.4,96.4),Vector2(1052.5,97.3),Vector2(1054,99.3)]:
		run_path(Flight.CARRY,start,1060.,5)
	print("RESULT ",count," paths, ",failures," failures")
	quit(1 if failures>0 else 0)

func run_path(phase:int,start:Vector2,nose:float,cleared:int):
	count+=1
	var f=Flight.new()
	f.step=phase
	f.g={"p":start}
	f.cleared=cleared
	f.nose=nose
	var dest=f.goal()
	for tick in 300:
		var pos:Vector2=f.g.p
		if f.prompt()!="" or (phase==f.ESCORT and pos.distance_to(dest)<3.1):
			print("PASS ",f.task()," from ",start," reached ",pos," in ",tick," steps")
			return
		var target=f.route(pos,dest)
		var next=f.limit(Floor.walk(pos,pos.direction_to(target)*.04*4.97,.34,false,false))
		if not Floor.legal(next,.34,false,false): break
		f.g.p=next
		if phase==f.ESCORT:
			f.nose=maxf(f.nose,move_toward(f.nose,minf(dest.x-2.7,next.x+.6),.04*4.4))
	failures+=1
	print("FAIL ",f.task()," from ",start," stopped ",f.g.p," goal ",dest," nav ",f.route(f.g.p,dest)," nose ",f.nose)
