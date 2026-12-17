## Port of src/systems/story/boat.ts
## 4.2, easing a skiff of hay and water alongside a horse transport (an invented connective scene),
## pure: every stroke brings it closer, strokes too close together slosh water in, and a full boat
## swamps (part of the way lost, and a while bailing before a stroke counts again). It cannot be
## lost; a crossing that swamped earns less (its tally: `swamps`). The game glue:
## story/minigames/action.gd (ActionGames.BoatGame); the screen: ui/minigames/boat_view.gd.
##
## Godot: the TS interface BoatConfig is a Dictionary with the TS's keys (STROKE, MIN_GAP, SPLASH, DRAIN, SWAMP_LOSS,
## SWAMP_TIME, and CLEAN where STORY.BOAT has it): `tuned()` (Godot-only) gives Config.STORY.BOAT's; the interface
## BoatState is the inner class `BoatState` (`lastStroke`, `swampedT` are `last_stroke`, `swamped_t`); the events
## (BoatEvent) are Strings with the TS text. Every number is a float (the swamps too).
class_name Boat
extends RefCounted


## The numbers STORY.BOAT holds, as a fresh Dictionary with String keys (Godot-only: the TS passes STORY.BOAT itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.BOAT as GDScript).get_script_constant_map()
	for k: Variant in map:
		out[String(k)] = map[k]
	return out


## The tuned numbers with a difficulty's splash factor: less water a stroke too soon (squire), more (crusader).
static func boat_config(base: Dictionary, splash: float) -> Dictionary:
	return base.merged({"SPLASH": float(base["SPLASH"]) * splash}, true)


class BoatState:
	extends RefCounted
	## Seconds since it started.
	var t: float = 0.0
	## The way to the transport (0..1: alongside).
	var progress: float = 0.0
	## The water in the boat (0..1: it swamps).
	var water: float = 0.0
	## When the last stroke was (s).
	var last_stroke: float = -9.0
	## Seconds of bailing left after a swamp (strokes do not count meanwhile).
	var swamped_t: float = 0.0
	## Times it swamped: the crossing's tally (more than STORY.BOAT.CLEAN is a rough crossing: BoatGame.tally).
	var swamps: float = 0.0


static func new_boat() -> BoatState:
	return BoatState.new()


# BoatEvent: 'stroke' (closer), 'splash' (too soon, water in), 'swamped' (a full boat), 'afloat' (bailed out, strokes
# count again): Strings.

## One step with `strokes` presses (several in one step count once). Returns what happened.
static func step_boat(s: BoatState, strokes: float, dt: float, cfg: Dictionary) -> Array[String]:
	var events: Array[String] = []
	s.t += dt
	var bailing: bool = s.swamped_t > 0.0
	s.swamped_t -= dt
	if bailing and s.swamped_t <= 0.0:
		events.push_back("afloat")
	if strokes > 0.0 and s.swamped_t <= 0.0:
		if s.t - s.last_stroke < float(cfg["MIN_GAP"]):
			s.water += float(cfg["SPLASH"])
			events.push_back("splash")
		else:
			s.progress = JsMath.min(1.0, s.progress + float(cfg["STROKE"]))
			events.push_back("stroke")
		s.last_stroke = s.t
	s.water = JsMath.max(0.0, s.water - float(cfg["DRAIN"]) * dt)
	if s.water >= 1.0:
		s.water = 0.0
		s.progress = JsMath.max(0.0, s.progress - float(cfg["SWAMP_LOSS"]))
		s.swamped_t = float(cfg["SWAMP_TIME"])
		s.swamps += 1.0
		events.push_back("swamped")
	return events


static func boat_won(s: BoatState) -> bool:
	return s.progress >= 1.0


## A stroke now would count (not bailing, and MIN_GAP since the last one): the board shows the oar ready.
static func boat_ready(s: BoatState, cfg: Dictionary) -> bool:
	return s.swamped_t <= 0.0 and s.t - s.last_stroke >= float(cfg["MIN_GAP"])


## The water to draw: while bailing, what is left of the boatful being bailed out; else the water in it.
static func boat_water_shown(s: BoatState, cfg: Dictionary) -> float:
	return s.swamped_t / float(cfg["SWAMP_TIME"]) if s.swamped_t > 0.0 else s.water
