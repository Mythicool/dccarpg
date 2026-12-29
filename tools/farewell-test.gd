extends "res://tools/training-test.gd"

const Driver=preload("res://tools/farewell-driver.gd")
const Chapter=preload("res://scripts/farewell.gd")
const SOURCE="res://tools/temp/escape-test-checks.json"
var scratch:String
var old_path:String
var source_bytes:PackedByteArray

func store_bytes(path:String,data:PackedByteArray):
	var file=FileAccess.open(path,FileAccess.WRITE)
	file.store_buffer(data)
	file.close()

func run():
	visual=DisplayServer.get_name()!="headless"
	seed(4136)
	if not FileAccess.file_exists(SOURCE):
		push_error("Run tools/escape-test.gd for the Chapter 40 fixture first.")
		quit(1)
		return
	scratch=ProjectSettings.globalize_path("res://tools/temp/ch41-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(scratch)
	old_path=scratch.path_join("first_floor_v10.json")
	source_bytes=FileAccess.get_file_as_bytes(SOURCE)
	store_bytes(old_path,source_bytes)
	# A lower version in the same directory must not win the R search.
	store_bytes(scratch.path_join("first_floor_v9.json"),"{}".to_utf8_buffer())
	await journey(true)
	if not visual and failures==0:
		await journey(false)
		await restores()
	check("Original and imported v10 bytes preserved",FileAccess.get_file_as_bytes(old_path)==source_bytes and FileAccess.get_file_as_bytes(SOURCE)==source_bytes)
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)

func clocks()->Array:
	var raid=g.second.road.raid
	return [g.remaining,raid.jump_cd,raid.flight.cooldown,g.time]

func time_used(before:Array,skip:float)->bool:
	var now=clocks()
	for i in 3:
		if absf(before[i]-now[i]-(now[3]-before[3])-skip)>.005: return false
	return true

func snapshot(c,imported:bool):
	var raw=JSON.parse_string(FileAccess.get_file_as_string(g.SAVE))
	var f=raw.second.road.raid.flight
	var child=f.escape.farewell
	var n=c.state
	check("Save "+c.task(),g.valid_save(raw) and g.valid_save(g.retry_data) and child.state==n and Vector2(f.x,f.z)==c.e.landing)
	if imported: saves[n]=raw

func journey(imported:bool):
	g=game()
	var destination=g.SAVE
	g.SAVE=scratch.path_join("first_floor_v11.json" if imported else "shortcut.json")
	g.panel("start")
	if visual: await capture("41-01-start")
	key(KEY_R if imported else KEY_H)
	var a=g.second.road.raid
	var f=a.flight
	var e=f.escape
	var c=e.next
	check("R imports stairs" if imported else "H opens stairs",g.paused=="stairs_clear" and e.state==e.END and not c.active and e.achievement_count==2 and g.level==11)
	if imported:
		var old=JSON.parse_string(source_bytes.get_string_from_utf8())
		var origin=old.second.road.raid.flight
		check("Newest save and landing",g.previous()==old_path and g.p==Vector2(origin.x,origin.z) and g.hp==old.second.road.hp and g.opened==old.opened and g.kills==old.kills)
	var original=[g.level,g.xp,g.boxes,a.gold,a.full,a.material_count,f.inventory.tickets]
	var opened=g.opened
	var kills=g.kills
	key(KEY_ESCAPE)
	check("Dismiss all-clear",g.paused=="" and not c.active)
	key(KEY_E)
	check("Review all-clear",g.paused=="stairs_clear" and not c.active)
	key(KEY_E)
	check("Return to hall once",c.active and c.state==c.FIRST and g.p==e.landing and e.achievement_count==2 and not e.visible_threat() and not e.road.tow.visible)
	if not c.active:
		g.queue_free()
		await process_frame
		return
	var first=clocks()
	var skipped=0.
	var prev=-1
	var start=0
	var seen=[]
	var uses=[0,0,0]
	var burned=0
	var charge=false
	var unseated=false
	for t in 3800:
		if c.state!=prev:
			prev=c.state
			start=t
			seen.append(prev)
			print("STEP ",prev," ",c.task()," p=",g.p," hp=",g.hp," t=",snapped(g.time,.01))
			if prev!=c.LEAVE: snapshot(c,imported)
			else: check("Departure is transient",g.retry_data.second.road.raid.flight.escape.farewell.state==c.BARRY)
			if prev in [c.FIRST,c.ASH,c.MEET]:
				var alive=e.road.clutch.filter(func(m): return m.sleeping.visible).size()
				check("Burn clock %d and nests"%prev,alive==3-prev and time_used(first,skipped+1800.*prev))
			if prev==c.ROUND:
				check("Residents departed, party stays on Two",not c.world.train.visible and not e.road.east_gate.visible and g.stage==9 and g.kills==kills)
			if prev==c.BENEFITS: check("Two riders and two mounts",g.kills==kills+4 and not c.world.animal.visible and not c.world.telegraph.visible)
			if prev==c.TOAST: check("Kitchen sanctuary",g.safe and g.F.region(g.p)==62)
			if prev==c.SHARE: check("One serving",c.loot.toast==1)
			if prev==c.SHOWER: check("Both servings stored",c.loot.toast==2 and c.loot.triggers==0)
			if prev==c.GOLD: check("Silver only",c.loot.tool==1 and not c.loot.table and g.opened==opened+1 and e.achievement_count==2)
			if prev==c.TRANSIT:
				check("Both gold boxes",g.opened==opened+3 and c.loot.table==1 and c.loot.triggers==10 and c.loot.spike==1 and c.loot.alarm==1)
				key(KEY_I)
				check("New ledger opens",g.paused=="bag")
				if visual: await capture("41-12-ledger")
				key(KEY_I)
			if prev==c.TRAILER: check("Transfer to production trailer",g.F.region(g.p)==63 and g.safe)
		if g.dead>0. or t-start>1050:
			print("STALL ",c.task()," p=",g.p," goal=",g.goal()," age=",c.age," hp=",g.hp," paused=",g.paused)
			break
		if visual: await views(c)
		if g.paused=="cold_open": break
		if g.paused!="":
			if g.paused in ["mechanic41","sapper41"]:
				var page=g.paused
				var old_open=g.opened
				key(KEY_ESCAPE)
				key(KEY_E)
				check("Preview "+page+" is free",g.paused==page and old_open==g.opened)
			key(KEY_E)
			continue
		if not c.locked(): g.click_move=g.goal()
		if c.fighting():
			if c.wind>0. and c.world.telegraph.visible: charge=true
			if not c.mounted and not c.world.mount._saddle.visible: unseated=true
			if not imported and c.wind>0. and c.wind<.25 and g.cd[3]<=0.:
				key(KEY_SPACE)
				if g.dash>0.: uses[2]+=1
			elif t%(5 if imported else 9)==0:
				if g.hp<.45*g.maximum: key(KEY_Q)
				if imported and g.p.distance_to(c.enemy)<=10.:
					var mana=g.second.mana
					key(KEY_C)
					if g.second.mana<mana: uses[1]+=1
				if g.p.distance_to(c.enemy)<=2.45 and c.strike<=0.:
					key(KEY_F)
					if c.strike>0.: uses[0]+=1
		elif g.prompt()!="" and t%5==0:
			if c.state==c.FIRST and g.p.x<1310.:
				if imported:
					skipped=g.p.distance_to(Vector2(1317.,95.))/4.97
					key(KEY_E)
					check("Run ahead spends travel time",g.p==Vector2(1317.,95.) and time_used(first,skipped))
			else:
				key(KEY_E)
				if c.burning>0.:
					burned+=1
					key(KEY_E)
					check("Burn input locks",c.locked() and c.burning>0. and g.paused=="")
		g._process(.04)
		if t%60==0: await process_frame
	check("Visited the full route",seen==range(c.END+1) and Driver.complete(g))
	check("Walked or skipped as requested",skipped>20. if imported else skipped==0. and g.time>25.)
	check("Two half hours plus travel on all three clocks",burned==2 and time_used(first,skipped+3600.))
	check("Both combat phases",charge and unseated and uses[0]>0 and (uses[1]>0 if imported else uses[1]==0 and uses[2]>0))
	check("Inventory and prior achievements unchanged",e.achievement_count==2 and original==[g.level,g.xp,g.boxes,a.gold,a.full,a.material_count,f.inventory.tickets] and g.opened==opened+3)
	if g.paused=="cold_open":
		var final_bytes=FileAccess.get_file_as_bytes(g.SAVE)
		key(KEY_E)
		key(KEY_E)
		check("Reopening the booking does not repeat rewards",Driver.complete(g) and g.opened==opened+3 and FileAccess.get_file_as_bytes(g.SAVE)==final_bytes)
		if imported and failures==0: store_bytes(destination,final_bytes)
	if visual: check("Fourteen key views",shots.size()==14)
	print("SUMMARY imported=",imported," hp=",g.hp," time=",g.time," hits/missiles/rolls=",uses," snapshots=",saves.size())
	g.queue_free()
	await process_frame

func views(c):
	if c.burning>.15 and c.burning<.7: await capture("41-02-burn")
	if c.state==c.MEET and c.age>=3. and g.prompt()!="": await capture("41-03-carts")
	if g.paused=="barry": await capture("41-04-barry")
	if c.state==c.LEAVE and c.age>1.62: await capture("41-05-departure")
	if c.fighting():
		if c.mounted and c.wind>0. and c.wind<.57 and c.world.telegraph.visible: await capture("41-06-warning")
		if not c.mounted and c.rest>.04 and c.rest<.28: await capture("41-07-unseated")
	if g.paused=="benefits": await capture("41-08-benefits")
	if c.state==c.TOAST and g.prompt()!="": await capture("41-09-kitchen")
	if g.paused=="override41": await capture("41-10-mukta")
	if g.paused=="sapper41": await capture("41-11-reward")
	if c.state==c.TRAILER and c.age>.32: await capture("41-13-trailer")
	if g.paused=="cold_open": await capture("41-14-booking")

func restores():
	check("Twenty stable checkpoints",saves.size()==Chapter.END and not saves.has(Chapter.LEAVE))
	for n in saves:
		g=game()
		g.SAVE=scratch.path_join("restore.json")
		g.clear_units()
		g.retry_data=saves[n].duplicate(true)
		g.restore()
		g.pose_all(0.)
		var d=saves[n]
		var raid=d.second.road.raid
		var f=raid.flight
		var local=f.escape.farewell
		var e=g.second.road.raid.flight.escape
		var c=e.next
		check("Restore "+c.task(),c.active and n==c.state and g.p==Vector2(local.x,local.z) and e.landing==Vector2(f.x,f.z) and g.hp==d.second.road.hp and g.kills==d.kills and g.opened==d.opened)
		# JSON numbers return as floats. Compare amounts directly instead of
		# using the type-sensitive equality of the whole dictionary.
		var inventory_ok=c.loot.size()==local.loot.size()
		for item in c.loot:
			if c.loot[item]!=local.loot.get(item): inventory_ok=false
		check("Inventory "+str(n),inventory_ok and e.f.inventory.tickets==2 and e.achievement_count==2)
		check("Clocks "+str(n),absf(g.remaining-d.remaining)<.001 and absf(g.second.road.raid.jump_cd-raid.jump)<.001 and absf(e.f.cooldown-f.cooldown)<.001)
		check("Mana "+str(n),absf(g.second.mana-d.second.mana)<.001)
		var prep=c.world.rooms.prep
		check("Scene "+str(n),c.world.train.visible==(n in [c.MEET,c.BARRY]) and c.world.animal.visible==c.fighting() and prep.near_slice.visible==(n<=c.TOAST) and prep.far_slice.visible==(n<=c.SHARE) and prep.silver.visible==(n<=c.SILVER) and prep.gold.visible==(n<=c.GOLD) and g.safe==(n>=c.TOAST))
		if n==c.LANCE:
			g.started=true
			for t in 950:
				if g.paused=="lost": break
				if c.attacks==0: g.click_move=c.enemy
				else: g.click_move=null
				g._process(.05)
			check("Passive patrol death keeps recoverable checkpoint",g.paused=="lost" and c.attacks>0 and g.retry_data==d)
		if n==c.END:
			check("Final restore",Driver.complete(g))
			bad_saves()
		g.queue_free()
		await process_frame

func bad_saves():
	for spec in [[Chapter.FIRST,"x",1209.],[Chapter.BARRY,"state",Chapter.LEAVE],
			[Chapter.TOAST,"state",Chapter.SHARE],[Chapter.TRAILER,"x",1416.],
			[Chapter.END,"state",20.5],[Chapter.END,"z",INF],[Chapter.END,"loot",{}]]:
		var broken=saves[spec[0]].duplicate(true)
		broken.second.road.raid.flight.escape.farewell[spec[1]]=spec[2]
		check("Reject altered %s at %d"%[spec[1],spec[0]],not g.valid_save(broken))
	for item in ["triggers","toast","tool","table","alarm","spike","unexpected"]:
		var broken=saves[Chapter.END].duplicate(true)
		broken.second.road.raid.flight.escape.farewell.loot[item]=99
		check("Reject inflated "+item,not g.valid_save(broken))
	var old=saves[Chapter.FIRST].duplicate(true)
	old.second.road.raid.flight.escape.state=g.second.road.raid.flight.escape.RADIO
	check("Reject continuation before Brandon",not g.valid_save(old))
