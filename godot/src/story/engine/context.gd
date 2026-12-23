## Port of src/story/engine/context.ts
## What a StoryScene is given and how a stage is set (the TS interfaces of context.ts).
##
## (docs/godot-port design note of phase 07, section 4. The TS interface StoryHooks is this base class, its methods
## no-ops: the flow (phase 09), the runners and the tests subclass it and override them. The TS interface
## StageOptions is a Dictionary with the TS's keys, a key left out being the TS's undefined (StoryScene.set_stage,
## StoryStage.set_stage and the steps' `S.stage` take it so):
##   "skin": "plain" | "dream";
##   "skinKey": a PlayableCharacterKey (String): the explicit player-ready dog skin; existing chapters keep Zampanò's
##     costumes;
##   "at": where Zampanò starts: a marker (String) or a point (SvProjection.Vec2); default S;
##   "face": a Dir8 (String);
##   "tiles": Godot-only (2.1): a scene's own tiles over the stage's, [i, j, legend symbol] each; the map file stays as it is.)
class_name StoryHooks
extends RefCounted


## All steps done: the sub-level is complete.
func on_finished(_scene: StoryScene) -> void:
	pass


func on_menu(_scene: StoryScene) -> void:
	pass
