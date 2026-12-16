## New, no TS twin (docs/godot-port/FILES.md, "New files with no TS twin"; godot/CLAUDE.md, rule 16).
## The one edition switch: the Green Zone test edition (the TS builds it as Vite's mode `greenzone`, its own entry
## mainGreenZone.ts) or the full game. An export preset of the edition carries the custom feature `greenzone`; a
## preset's features are not active when the project runs from the command line, so the runners pass
## `--edition=greenzone` (after "--"). Every edition branch reads this helper, never OS.has_feature directly.
class_name Edition
extends RefCounted

## Whether this run is the Green Zone test edition.
static func is_greenzone() -> bool:
	return OS.has_feature("greenzone") or OS.get_cmdline_user_args().has("--edition=greenzone")
