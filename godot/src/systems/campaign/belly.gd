## Port of src/systems/campaign/belly.ts
## What the treats did (pure, tested): treats stay the collectible in the dream too, a dog dreaming
## of food, with the Green Zone's digestion (systems/player/needs.gd). The save keeps the treats he
## has eaten, the poops and the bullies barked off them (the Wonders Book counts them), and the
## digestion meter, so his belly goes on from one scene to the next as it would through a day.
## Outside the story's choices, meters, quotas and ending, like the band and the kit.
##
## A Belly is a Dictionary, as the save holds it (floats): {
##   "treats": Treats eaten in the story's walks (the Green Zone walk keeps its own count).
##   "poops": Poops, the same way.
##   "shooed": Bullies in costume he barked off his treats (the dream's walks).
##   "digestion": The digestion meter carried over (0 up to twice DIGESTION.MAX, as `Digestion` holds it).
## }
class_name Belly
extends RefCounted

static func new_belly() -> Dictionary:
	return {"treats": 0.0, "poops": 0.0, "shooed": 0.0, "digestion": 0.0}

## A whole count, 0 or more; anything else is 0.
static func count(v: Variant) -> float:
	return floorf(float(v)) if _finite_number(v) and float(v) > 0.0 else 0.0

## A belly as a save holds it, made safe: whole counts, the meter within what `Digestion` holds.
## Anything else (missing, damaged, a save from before the treats) is an empty belly.
static func clean_belly(raw: Variant) -> Dictionary:
	# `raw && typeof raw === 'object'`: an array too, whose fields are undefined.
	var r: Dictionary = raw if raw is Dictionary else {}
	var d: float = float(r["digestion"]) if _finite_number(r.get("digestion")) else 0.0
	return {"treats": count(r.get("treats")), "poops": count(r.get("poops")), "shooed": count(r.get("shooed")),
		"digestion": JsMath.max(0.0, JsMath.min(Config.DIGESTION.MAX * 2.0, d))}

## `typeof v === 'number' && Number.isFinite(v)`.
static func _finite_number(v: Variant) -> bool:
	return (typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT) and is_finite(float(v))
