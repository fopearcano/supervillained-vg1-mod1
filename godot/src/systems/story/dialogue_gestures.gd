## Port of src/systems/story/dialogueGestures.ts
## A speaking gesture for the one on stage whose line shows (tested in godot/tests/unit/test_dialogue_gestures.gd).
##
## (A module with no class: `class_name DialogueGestures`, its function static. The set HUMAN_GESTURE_KEYS is a
## Dictionary used as a set. The interface DialogueGestureTarget is what `Actor` has (godot/src/entities/actor.gd), read
## by name: `who` (String), `alive` (bool), `behavior` (a Dictionary with "kind"), `animator` (null or an object with
## `anim`: Entity.CharacterAnimator) and `play_action(anim)`; the test's fakes have the same members. The TS
## `Iterable` of targets is an Array (the scene passes `actors.values()`). Renamed (GDScript names):
## `playDialogueGesture` is the static `DialogueGestures.play_dialogue_gesture`, `playAction` is `play_action`.)
class_name DialogueGestures
extends RefCounted

## The delivered human cast uses the legacy bark slot for a speaking/role gesture.
const HUMAN_GESTURE_KEYS: Dictionary = {
	"professor": true, "niketas": true, "fulk": true, "clerk": true, "abbot": true, "envoy": true, "bishop": true,
	"cook": true, "sailmaker": true, "prince": true, "householdWoman": true, "knight": true, "pilgrim": true,
	"venetian": true, "greek": true,
}


## Match the portrait identity, not the actor's scene-local name (e.g. bishop/legate).
## Off-stage voices, moving actors and actions already in progress are left alone.
## Actor.play_action supplies the authored clip duration; no dialogue timer changes it.
## `portrait`: a String or null.
static func play_dialogue_gesture(portrait: Variant, actors: Array) -> bool:
	if portrait == null or str(portrait) == "" or not HUMAN_GESTURE_KEYS.has(str(portrait)):  # `!portrait`: null or ""
		return false
	var key: String = str(portrait)
	for actor: Variant in actors:
		if not actor.alive or str(actor.who) != key or str((actor.behavior as Dictionary).get("kind")) != "idle":
			continue
		# `actor.animator?.anim`: undefined without an animator ("" here: neither 'idle' nor 'sit').
		var anim: String = "" if actor.animator == null else str(actor.animator.anim)
		if anim != "idle" and anim != "sit":
			continue
		actor.play_action("bark")
		return true
	return false
