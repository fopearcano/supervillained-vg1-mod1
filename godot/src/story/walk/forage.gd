## STUB until phase 08
## Port of src/story/walk/forage.ts (docs/godot-port/FILES.md, "Stubs": what story/engine/story_scene.gd's debug_state
## reads until phase 08 ports the forage): no forage is ever running on a scene here, so `peek` gives null (the TS's
## undefined: `Forage.peek(this)?.debugState() ?? null` is null) and `debug_state` is never reached.
class_name Forage
extends RefCounted


## The forage running on `scene`, or null (none before phase 08).
static func peek(_scene: StoryScene) -> Forage:
	return null


## Debug summary for automation (phase 08).
func debug_state() -> Variant:
	return null
