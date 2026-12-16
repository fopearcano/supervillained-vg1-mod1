## New, no TS twin (docs/godot-port/FILES.md): the main scene's script (godot/main.tscn), shared by both editions. The TS
## has two entries, src/main.ts (the full game) and src/mainGreenZone.ts (the Green Zone test edition, Vite's mode
## `greenzone`, which never loads the full game's modules); here the run's options are read and the runners set up
## (Runner.before_boot: before the boot, as the TS harness prepares its page), then the entry of the build is loaded by
## its path and booted: main_green_zone.gd when the build is the edition (an export preset with the feature `greenzone`,
## or `--edition=greenzone`: Edition.is_greenzone()), main_game.gd (the port of main.ts) otherwise. It names neither
## entry's classes: a script loads every class it names, so the edition loads none of the full game's (its story
## included: godot/tests/unit/test_green_zone_edition.gd scans what it reaches).
extends Node2D

## The flow (the TS's `flow`): held by the main node as long as the game runs.
var flow: WalkFlow = null


func _ready() -> void:
	# The TS reads its options from the page's address after the boot; here the runners need them before it: a run of
	# its own storage, its window, its touch screen and its seed (Runner.before_boot), as the harness sets up its page
	# before the game's script runs.
	var args: Args = Args.parse()
	Runner.before_boot(args)
	var entry: GDScript = null
	if Edition.is_greenzone():
		entry = load("res://src/main_green_zone.gd") as GDScript
	else:
		entry = load("res://src/main_game.gd") as GDScript
	flow = entry.call("boot", self, args)
