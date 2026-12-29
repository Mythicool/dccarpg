extends "res://tools/regression.gd"
## Reuse the complete campaign suite with Donut's own scratch checkpoint,
## so another level test running on this machine cannot race its readback.
func game():
	var g = super.game()
	g.SAVE = ProjectSettings.globalize_path("res://tools/temp/donut/regression.json")
	return g
