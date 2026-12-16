## STUB until phase 08
class_name CombatRules
extends RefCounted
## (src/systems/combat/index.ts, its FILES.md row: the port of phase 08.)
## Fight rules, pure (tested): who is in the sword's arc, what a blow or a bark does to a foe,
## a foe's swing (wind-up, blow, cooldown), whether the shield blocks it. Nobody dies: a foe with
## no HP left is routed (runs off). The scene side is story/walk/combat.ts.
##
## Stub (docs/godot-port/FILES.md, "Stubs"): only the TS interface `Foe`, as the inner class `CombatRules.Foe`, with the
## members entities/actor.gd reads (`stun`, `windup`, `routed`) and the rest of its plain fields; no foe exists before
## phase 08, which ports the rules (`newFoe`, `damageFoe`, `stepFoe`, ...) and the optional `rush`, `trick`, `toll`.
## Renamed: `maxHp` is `max_hp`, `windupTime` is `windup_time`.

## A fighter's state (the TS interface Foe).
class Foe extends RefCounted:
	var hp: float = 0.0
	var max_hp: float = 0.0
	## Seconds left staggered (no moving, no swinging).
	var stun: float = 0.0
	## Seconds before the next swing may start.
	var cooldown: float = 0.0
	## Seconds left of a raised arm (0 = not swinging).
	var windup: float = 0.0
	## How long his arm is raised before the blow (COMBAT.FOE.WINDUP, by the difficulty).
	var windup_time: float = 0.0
	var routed: bool = false
