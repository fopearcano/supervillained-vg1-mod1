## Port of src/systems/greenZone/scoring.ts
## The Green Zone's score: zone health to stars, the end-of-level penalty and bonuses, the running totals of an attempt
## (`LevelStats`) and the HUD's number text (`String(x).padStart(n, '0')` is `JsNumber.to_str(x).lpad(n, "0")`: the
## same for a one-character fill).
class_name Scoring
extends RefCounted

## Zone health -> stars (0..5, in half-star steps).
static func stars_from_health(health: float) -> float:
	var t: float = (health - Config.ZONE.HEALTH_ZERO_STARS) / (Config.ZONE.HEALTH_FULL_STARS - Config.ZONE.HEALTH_ZERO_STARS)
	var raw: float = JsMath.max(0.0, JsMath.min(1.0, t)) * 5.0
	# Floor to half stars (a small epsilon so 100% health shows 5 full stars).
	return floorf(raw * 2.0 + 1e-6) / 2.0

## End-of-level health: penalty when PEES < POOPS.
static func final_health(health: float, pees: float, poops: float) -> float:
	var deficit: float = JsMath.max(0.0, poops - pees)
	return JsMath.max(0.0, health - deficit * Config.ZONE.PEE_DEFICIT_PENALTY)

static func time_bonus(time_seconds: float, par_time: float) -> float:
	return JsMath.max(0.0, floorf(par_time - time_seconds)) * Config.SCORE.TIME_BONUS_PER_SECOND

static func star_bonus(stars: float) -> float:
	return JsMath.round(stars * Config.SCORE.STAR_BONUS)

## Running totals of a level attempt (the TS interface LevelStats; `barkHits` is `bark_hits`).
class LevelStats extends RefCounted:
	var score: float = 0.0
	var pees: float = 0.0
	var poops: float = 0.0
	var treats: float = 0.0
	var coins: float = 0.0
	var marks: float = 0.0
	var lives: float = 0.0
	## Seconds, counting up (includes penalties).
	var time: float = 0.0
	var bark_hits: float = 0.0

	## The object as the TS holds it: its keys in the TS's order (the traces, debugState).
	func entries() -> Dictionary:
		return {"score": score, "pees": pees, "poops": poops, "treats": treats, "coins": coins, "marks": marks,
			"lives": lives, "time": time, "barkHits": bark_hits}

static func new_stats(lives: float) -> LevelStats:
	var s: LevelStats = LevelStats.new()
	s.score = 0.0
	s.pees = 0.0
	s.poops = 0.0
	s.treats = 0.0
	s.coins = 0.0
	s.marks = 0.0
	s.lives = lives
	s.time = 0.0
	s.bark_hits = 0.0
	return s

static func format_time(seconds: float) -> String:
	var s: float = JsMath.max(0.0, floorf(seconds))
	var m: float = floorf(s / 60.0)
	return "%s:%s" % [JsNumber.to_str(m).lpad(2, "0"), JsNumber.to_str(JsMath.rem(s, 60.0)).lpad(2, "0")]

static func format_score(score: float) -> String:
	return JsNumber.to_str(JsMath.max(0.0, floorf(score))).lpad(4, "0")
