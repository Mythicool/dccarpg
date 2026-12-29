extends "res://tools/training-test.gd"

# Exercise the actual menu when both previous portable releases have a save.
# Prefer the fixture from the v10 verification run. On a clean checkout the
# Chapter 40 suite writes the same checkpoint format before this script runs.
func run():
	var base=ProjectSettings.globalize_path("res://tools/temp")
	var source=base.path_join("verified-stairs-v10.json")
	if not FileAccess.file_exists(source): source=base.path_join("escape-test-checks.json")
	print("Migration fixture ",source.get_file())
	var scratch=base.path_join("migration-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(scratch)!=OK:
		push_error("Cannot create migration test directory")
		quit(1)
		return
	var v9=scratch.path_join("first_floor_v9.json")
	var v10=scratch.path_join("first_floor_v10.json")
	var v11=scratch.path_join("first_floor_v11.json")
	var prior=base.path_join("flight-test-checks.json")
	if DirAccess.copy_absolute(prior,v9)!=OK or DirAccess.copy_absolute(source,v10)!=OK:
		push_error("Generate Chapter 39 and 40 fixtures before the migration test")
		quit(1)
		return
	var old9=FileAccess.get_file_as_bytes(v9)
	var old10=FileAccess.get_file_as_bytes(v10)
	var data=JSON.parse_string(old10.get_string_from_utf8())
	g=game()
	g.SAVE=v11
	g.panel("start")
	check("Both legacy saves are valid",g.valid_save(data) and g.valid_save(JSON.parse_string(old9.get_string_from_utf8())))
	key(KEY_R)
	check("R prefers v10 over v9",g.previous()==v10 and g.paused=="stairs_clear" and g.stage==9)
	if failures or not FileAccess.file_exists(v11):
		push_error("Import did not write the expected v11 checkpoint")
		quit(1)
		return
	var before=data.second.road.raid
	var landing=Vector2(before.flight.x,before.flight.z)
	var migrated=JSON.parse_string(FileAccess.get_file_as_string(v11))
	check("Converted checkpoint passes validation",g.valid_save(migrated))
	for pass_index in 2:
		if pass_index:
			g.queue_free()
			await process_frame
			g=game()
			g.SAVE=v11
			g.clear_units()
			g.retry_data=migrated
			g.restore()
		var name="Reload" if pass_index else "Import"
		var a=g.second.road.raid
		var f=a.flight
		var e=f.escape
		check(name+" lands at the original jump point",g.paused=="stairs_clear" and g.p==landing and e.landing==landing and e.state==e.END)
		check(name+" retains tickets and achievements",f.inventory.tickets==2 and e.achievement_count==2 and f.inventory.weights==0)
		check(name+" retains HP, mana and supplies",g.hp==data.second.road.hp and is_equal_approx(g.second.mana,data.second.mana) and g.bottles==data.second.bottles and a.full==before.full and a.gold==before.gold and a.material_count==before.material)
		check(name+" retains all three timers",is_equal_approx(g.remaining,data.remaining) and is_equal_approx(a.jump_cd,before.jump) and is_equal_approx(f.cooldown,before.flight.cooldown))
		check(name+" grants no credit",g.level==11 and g.opened==data.opened and g.boxes==data.boxes and g.kills==data.kills and g.xp==data.xp)
	check("Both older files are unchanged",FileAccess.get_file_as_bytes(v10)==old10 and FileAccess.get_file_as_bytes(v9)==old9)
	g.queue_free()
	await process_frame
	print("RESULT ",count," tests, ",failures," failures")
	quit(1 if failures else 0)
