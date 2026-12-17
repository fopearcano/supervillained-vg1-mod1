## Port of src/systems/story/ladders.ts
## 5.2, the assault on Zara by ladder (the ladder and the stones are ADAPTATION): the rules of the
## siege ladders, pure. Three ladders against the wall; Zampanò climbs one rung a press, at most one
## every CLIMB_GAP s (a press made sooner is kept for when the gap ends: one at most, none during a
## hit), changes ladder, and the stones thrown down from the parapet slide him down whole rungs. The
## stones come faster higher up (SPAWN at the foot to SPAWN_TOP at the top). Heights are in rungs
## (rung 0 at the ladder's foot), never in screen px, and the rules read nothing of the board: a
## stone starts FALL_FROM rungs over him on every screen and rung, because no layout shows more than
## FALL_FROM - CLEAR rungs over him (ui/minigames/sideways.gd, LADDER_ROOM), so it takes as long to
## reach him upright as held sideways, low or high on the wall, and a phone turned mid-climb moves
## nothing. It cannot be lost; the stones taken are its measure (`hits`: LaddersGame.tally).
## The game glue: story/minigames/action.gd (ActionGames.LaddersGame); the screen: ui/minigames/ladders_view.gd.
##
## Godot: the TS interface LaddersConfig is a Dictionary with the TS's keys (FIRST_SPAWN, SPAWN, SPAWN_TOP, SPAWN_LO,
## SPAWN_SPAN, CLIMB_GAP, WARN, FALL_FROM, CLEAR, STONE_SPEED, HIT_ABOVE, HIT_REACH, HIT_TIME, SLIDE_TIME, SLIDE_RUNGS,
## CLEAN, as STORY.LADDERS has them): `tuned()` (Godot-only) gives Config.STORY.LADDERS's; the interfaces Stone,
## LaddersState and LaddersInput are the inner classes `Stone`, `LaddersState` (`slideFrom`, `hitT`, `climbT`,
## `spawnT` are `slide_from`, `hit_t`, `climb_t`, `spawn_t`) and `LaddersInput`; the events (LaddersEvent) are Strings
## with the TS text; `rnd: () => number` is a Callable taking nothing and giving a float (called twice a stone, in the
## TS order: its gap, then its ladder). Every number is a float (lanes, rungs and counts too); `splice(k, 1)` is
## `remove_at(k)`.
class_name Ladders
extends RefCounted


## The ladders against the wall (lanes 0..LADDER_LANES - 1, left to right; he starts on the middle one).
const LADDER_LANES: float = 3.0


## The numbers STORY.LADDERS holds, as a fresh Dictionary with String keys (Godot-only: the TS passes STORY.LADDERS
## itself).
static func tuned() -> Dictionary:
	var out: Dictionary = {}
	var map: Dictionary = (Config.STORY.LADDERS as GDScript).get_script_constant_map()
	for k: Variant in map:
		out[String(k)] = map[k]
	return out


## The tuned numbers with a difficulty's spawn factor: the first stone and every next one later (squire) or sooner (crusader).
static func ladders_config(base: Dictionary, spawn: float) -> Dictionary:
	return base.merged({
		"FIRST_SPAWN": float(base["FIRST_SPAWN"]) * spawn,
		"SPAWN": float(base["SPAWN"]) * spawn,
		"SPAWN_TOP": float(base["SPAWN_TOP"]) * spawn,
	}, true)


## A stone coming down a ladder.
class Stone:
	extends RefCounted
	var lane: float
	## Its height on the wall (rungs).
	var r: float
	## Seconds it still waits on the parapet (its warning blinks over the ladder) before it falls.
	var warn: float

	func _init(p_lane: float, p_r: float, p_warn: float) -> void:
		lane = p_lane
		r = p_r
		warn = p_warn


class LaddersState:
	extends RefCounted
	## The rungs to the top.
	var rungs: float
	var lane: float
	## The rungs climbed: always whole.
	var rung: float
	## Seconds left of a slide after a hit, and the rung it started from (he is drawn on the way down).
	var slide: float
	var slide_from: float
	## Seconds he cannot be hit (or climb) after a hit.
	var hit_t: float
	## Seconds before he can climb the next rung.
	var climb_t: float
	## A press made before CLIMB_GAP ran out, kept for when it does (one at most; a hit drops it).
	var queued: bool
	## Seconds to the next stone.
	var spawn_t: float
	var stones: Array[Stone] = []
	## The stones taken this climb (the rewards' measure: LaddersGame.tally).
	var hits: float


static func new_ladders(rungs: float, cfg: Dictionary) -> LaddersState:
	var s: LaddersState = LaddersState.new()
	s.rungs = rungs
	s.lane = 1.0
	s.rung = 0.0
	s.slide = 0.0
	s.slide_from = 0.0
	s.hit_t = 0.0
	s.climb_t = 0.0
	s.queued = false
	s.spawn_t = float(cfg["FIRST_SPAWN"])
	s.stones = []
	s.hits = 0.0
	return s


## Where he is on the ladder (rungs): his rung, or on the way down from where a stone hit him.
static func ladders_height(s: LaddersState, cfg: Dictionary) -> float:
	return s.rung + (s.slide_from - s.rung) * (s.slide / float(cfg["SLIDE_TIME"])) if s.slide > 0.0 else s.rung


## The seconds between stones while he is on rung `s.rung`: SPAWN at the foot to SPAWN_TOP at the top,
## in step with the whole rungs climbed (a stone that drops him brings them a little slower again).
static func ladders_spawn_gap(s: LaddersState, cfg: Dictionary) -> float:
	var spawn: float = float(cfg["SPAWN"])
	return spawn + (float(cfg["SPAWN_TOP"]) - spawn) * JsMath.min(1.0, s.rung / s.rungs)


## What the player did this step (the rules take nothing from the board).
class LaddersInput:
	extends RefCounted
	var climb: bool
	## Ladders to move over: negative to the left, positive to the right.
	var moves: float

	func _init(p_climb: bool = false, p_moves: float = 0.0) -> void:
		climb = p_climb
		moves = p_moves


# LaddersEvent: 'climb' | 'hit' (Strings).

## One step: his presses, the stones that come and fall, a hit. Returns what happened (for sounds and notices).
static func step_ladders(s: LaddersState, input: LaddersInput, dt: float, rnd: Callable, cfg: Dictionary) -> Array[String]:
	var events: Array[String] = []
	# Where he was before this step: a climb lifts him a whole rung, more than a stone's reach, so a
	# stone is checked over the whole way it and he went this step (he never climbs through one).
	var was: float = ladders_height(s, cfg)
	# (if (input.moves): a number other than 0 and NaN.)
	if input.moves != 0.0 and not is_nan(input.moves):
		s.lane = JsMath.max(0.0, JsMath.min(LADDER_LANES - 1.0, s.lane + input.moves))
	s.climb_t -= dt
	# A press counts when he can climb at all (not while a hit reels him); one made before CLIMB_GAP
	# ran out waits for it, so a thumb faster than the pace climbs at the pace, never slower.
	if input.climb and s.hit_t <= 0.0 and s.slide <= 0.0:
		s.queued = true
	if s.queued and s.hit_t <= 0.0 and s.slide <= 0.0 and s.climb_t <= 0.0:
		s.climb_t = float(cfg["CLIMB_GAP"])
		s.rung += 1.0
		s.queued = false
		events.push_back("climb")
	if s.slide > 0.0:
		s.slide = JsMath.max(0.0, s.slide - dt)
	s.hit_t -= dt
	var height: float = ladders_height(s, cfg)

	s.spawn_t -= dt
	if s.spawn_t <= 0.0:
		s.spawn_t = ladders_spawn_gap(s, cfg) * (float(cfg["SPAWN_LO"]) + float(rnd.call()) * float(cfg["SPAWN_SPAN"]))
		s.stones.push_back(Stone.new(floorf(float(rnd.call()) * LADDER_LANES), height + float(cfg["FALL_FROM"]), float(cfg["WARN"])))
	var hit_above: float = float(cfg["HIT_ABOVE"])
	var hit_reach: float = float(cfg["HIT_REACH"])
	var k: int = s.stones.size() - 1
	while k >= 0:
		var f: Stone = s.stones[k]
		if f.warn > 0.0:
			f.warn -= dt
			k -= 1
			continue
		# How far it is over the place it hits him (HIT_ABOVE over his rung), before and after this step.
		var before: float = f.r - was - hit_above
		f.r -= dt * float(cfg["STONE_SPEED"])
		var after: float = f.r - height - hit_above
		if f.lane == s.lane and s.hit_t <= 0.0 and JsMath.min(before, after) < hit_reach and JsMath.max(before, after) > -hit_reach:
			# Hit: down SLIDE_RUNGS whole rungs (drawn sliding over SLIDE_TIME), so he stands on a rung again.
			s.hit_t = float(cfg["HIT_TIME"])
			s.slide_from = height
			s.rung = JsMath.max(0.0, s.rung - float(cfg["SLIDE_RUNGS"]))
			s.slide = float(cfg["SLIDE_TIME"])
			s.hits += 1.0
			s.queued = false
			events.push_back("hit")
			s.stones.remove_at(k)
			k -= 1
			continue
		# A stone that missed falls on as far below him as it came from, off every board, and is gone.
		if f.r < height - float(cfg["FALL_FROM"]):
			s.stones.remove_at(k)
		k -= 1
	return events


static func ladders_won(s: LaddersState) -> bool:
	return s.rung >= s.rungs
