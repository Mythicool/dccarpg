extends "res://tools/training-test.gd"
# Use the production R, J, E and Esc paths. No release file is used as a fixture.
var local_dir:String
var v8:String
var v11:String

func scratch_game():
	g=game()
	g.SAVE=v11

func save_fixture(bytes:PackedByteArray):
	var stream=FileAccess.open(v8,FileAccess.WRITE)
	stream.store_buffer(bytes)
	stream.close()

func reload_scratch():
	var state=JSON.parse_string(FileAccess.get_file_as_string(v11))
	g.queue_free()
	await process_frame
	scratch_game()
	check("Portable v11 checkpoint passes boot validation",g.valid_save(state))
	g.clear_units()
	g.retry_data=state
	g.restore()

func balances():
	var raid=g.second.road.raid
	return [g.level,g.opened,g.boxes,raid.armor,raid.material_count,raid.full,raid.gold,g.bottles]

func run():
	local_dir=ProjectSettings.globalize_path("res://tools/temp/flight-input-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	DirAccess.make_dir_recursive_absolute(local_dir)
	v8=local_dir.path_join("first_floor_v8.json")
	v11=local_dir.path_join("first_floor_v11.json")
	var source=FileAccess.get_file_as_bytes("res://tools/temp/piper-test-checks.json")
	if source.is_empty():
		push_error("Run piper-test.gd first to generate the v8 visitor fixture.")
		quit(1)
		return
	var fixture=JSON.parse_string(source.get_string_from_utf8())
	if fixture.second.road.raid.has("flight"):
		push_error("Expected a v8 visitor fixture. Chapter 36 has already begun in this file.")
		quit(1)
		return
	save_fixture(source)
	scratch_game()
	g.panel("start")
	key(KEY_R)
	var a=g.second.road.raid
	var f=a.flight
	check("R finds v8 and resumes visitor",g.previous()==v8 and g.paused=="visitor" and a.active and not f.active and a.step==a.VISIT)
	check("No reward duplication on import",balances()==[11,int(fixture.opened),0,1,1,58,50,int(fixture.second.bottles)])
	check("Prior cooldown and health survive",is_equal_approx(a.jump_cd,fixture.second.road.raid.jump) and g.hp==fixture.second.road.hp)
	var original=balances()
	key(KEY_ESCAPE)
	check("Dismiss leaves the guild safe",g.paused=="" and g.safe and not f.active)
	for i in 32:
		if g.prompt()!="": break
		g.click_move=g.goal()
		g._process(.04)
	key(KEY_E)
	check("E at the puddle reopens visitor",g.paused=="visitor" and not f.active and balances()==original)
	key(KEY_E)
	check("Meeting starts once",f.talking() and f.line==0 and g.paused=="" and balances()==original)
	var pos=g.p
	for code in [KEY_I,KEY_TAB,KEY_F1,KEY_1,KEY_2,KEY_C,KEY_F,KEY_Q]: key(code)
	g.click_move=f.DOORWAY
	g._process(.04)
	check("Meeting blocks walking, menus and attacks",g.p==pos and f.line==0 and g.paused=="" and g.swing==0 and balances()==original)
	key(KEY_E)
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=true
	ev.position=Vector2(70,62)
	g._input(ev)
	check("Portrait click advances dialogue only",g.paused=="" and f.talking() and f.line==2)
	for n in range(2,f.Story.MEETING.size()): key(KEY_ENTER)
	check("Dialogue returns control at the door objective",f.step==f.DOOR and not f.talking() and g.paused=="" and g.safe and balances()==original)
	key(KEY_I)
	check("Inventory works when the HUD returns",g.paused=="bag")
	key(KEY_I)
	var remaining=a.jump_cd
	var ledger=f.inventory.duplicate(true)
	var logs=g.logbook.size()
	await reload_scratch()
	a=g.second.road.raid
	f=a.flight
	check("New scene resumes after the meeting",g.paused=="" and f.active and f.step==f.DOOR and not a.water.visible and g.logbook.size()==logs)
	check("No inventory or clock changes on reload",balances()==original and f.inventory==ledger and is_equal_approx(a.jump_cd,remaining))
	check("Original v8 bytes unchanged",FileAccess.get_file_as_bytes(v8)==source)
	g.queue_free()
	await process_frame
	scratch_game()
	g.panel("start")
	key(KEY_J)
	f=g.second.road.raid.flight
	check("J starts at the visitor with chapter gear",g.paused=="visitor" and balances()==[11,13,0,1,1,58,50,2])
	key(KEY_E)
	key(KEY_ESCAPE)
	check("Esc skips only dialogue",g.paused=="" and f.step==f.DOOR and f.active and g.logbook.size()==3)
	g.queue_free()
	await process_frame
	# A separate folder keeps the imported fixture immutable for the whole test.
	v8=local_dir.path_join("empty/first_floor_v8.json")
	v11=local_dir.path_join("empty/first_floor_v11.json")
	DirAccess.make_dir_recursive_absolute(v8.get_base_dir())
	fixture.second.bottles=0
	var empty_bytes=JSON.stringify(fixture).to_utf8_buffer()
	save_fixture(empty_bytes)
	scratch_game()
	g.panel("start")
	key(KEY_R)
	key(KEY_E)
	f=g.second.road.raid.flight
	check("Depleted party gets one rescue dose only",f.talking() and g.bottles==0 and f.inventory.reserve==1)
	await reload_scratch()
	f=g.second.road.raid.flight
	check("Meeting reload does not duplicate the dose",f.talking() and g.bottles==0 and f.inventory.reserve==1)
	key(KEY_ESCAPE)
	g.hp=g.maximum-60.
	key(KEY_Q)
	check("Q cannot consume the rescue dose",g.bottles==0 and f.inventory.reserve==1 and g.hp==g.maximum-60. and FileAccess.get_file_as_bytes(v8)==empty_bytes)
	g.queue_free()
	await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)
