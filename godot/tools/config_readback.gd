extends SceneTree
## The headless pass of `npm run godot:dump` (scripts/godot/dump/run.mjs; docs/godot-port/phases/01-foundations.md,
## step A): loads the generated Config (godot/src/config/config.gd) and compares every leaf with the config fixture's
## bits. Prints, between READBACK_BEGIN and READBACK_END, {"differ": [the paths of the doubles Godot read to other
## bits], "errors": [any other difference]}; run.mjs adds the "differ" paths to scripts/godot/config_quotients.json,
## which config.gd then writes as exact quotients. Needs an import first (the class_name cache).
##   godot --headless --path godot --import && godot --headless --path godot -s res://tools/config_readback.gd

func _init() -> void:
	quit(2)
	var differ: Array[String] = []
	var errors: Array[String] = []
	var fixture: Variant = Fixtures.load("config/config")
	var config: GDScript = load("res://src/config/config.gd")
	if fixture == null or config == null:
		errors.append("the config fixture or config.gd did not load")
	else:
		for d: Dictionary in ConfigWalk.diff(fixture, config):
			if d["kind"] == "bits":
				differ.append(d["path"])
			else:
				errors.append("%s %s: want %s, got %s" % [d["kind"], d["path"], d["want"], d["got"]])
	print("READBACK_BEGIN")
	print(JSON.stringify({"differ": differ, "errors": errors}))
	print("READBACK_END")
	quit(0)
