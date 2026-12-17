## Port of src/systems/story/tug.ts
## The tug (7.1 rowing the young Alexios along the walls, 7.7 Aleaume's foot at the breach), pure:
## a pull that grows every second against presses that each win a little back. Meant to be lost
## (7.1: the shouting sends the boat back; 7.7: Aleaume wriggles free, the deed is his).
## The game glue: story/minigames/action.gd (ActionGames.TugGame); the screen: ui/minigames/tug_view.gd.
##
## Godot: the TS interface TugConfig is a Dictionary with the TS's keys (BASE, GROW, PULL, MIN): `tuned()` (Godot-only)
## gives Config.STORY.TUG's; the interface TugState is the inner class `TugState` (`lastPull` is `last_pull`).
class_name Tug
extends RefCounted


## The numbers STORY.TUG holds, as a fresh Dictionary with String keys (Godot-only: the TS passes STORY.TUG itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.TUG as GDScript).get_script_constant_map()
	for k: Variant in map:
		out[String(k)] = map[k]
	return out


class TugState:
	extends RefCounted
	## Seconds since it started.
	var t: float = 0.0
	## How far the friend has pulled away (1: free, the game lost; down to MIN held back).
	var pos: float = 0.0
	## When the last press was (s; -1: none yet).
	var last_pull: float = -1.0


static func new_tug() -> TugState:
	return TugState.new()


## One step with `pulls` presses: the pull against him grows (BASE + GROW a second), each press wins PULL back.
static func step_tug(s: TugState, pulls: float, dt: float, cfg: Dictionary) -> void:
	s.t += dt
	var force: float = float(cfg["BASE"]) + s.t * float(cfg["GROW"])
	s.pos += force * dt - pulls * float(cfg["PULL"])
	s.pos = JsMath.max(float(cfg["MIN"]), JsMath.min(1.0, s.pos))
	# (if (pulls): a number other than 0 and NaN.)
	if pulls != 0.0 and not is_nan(pulls):
		s.last_pull = s.t


static func tug_lost(s: TugState) -> bool:
	return s.pos >= 1.0
