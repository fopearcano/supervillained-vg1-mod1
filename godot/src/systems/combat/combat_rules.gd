## Port of src/systems/combat/index.ts
## Fight rules, pure (tested): who is in the sword's arc, what a blow or a bark does to a foe,
## a foe's swing (wind-up, blow, cooldown), whether the shield blocks it. Nobody dies: a foe with
## no HP left is routed (runs off). The scene side is story/walk/combat.ts.
##
## (The TS module's functions are the static functions of `CombatRules` (the class_name settled in FILES.md: the module
## is an index.ts); its interface `Foe` is the inner class `CombatRules.Foe`, `maxHp` renamed `max_hp`, `windupTime`
## `windup_time`; its optional `rush`, `trick` and `toll` are null when absent (the TS's undefined). damageFoe's and
## stepFoe's results are Strings with the TS text; a DifficultyLevel is its Dictionary in Config.DIFFICULTY.LEVELS.)
class_name CombatRules
extends RefCounted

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
	## A foe who cuts across (FightDef.cutOff, systems/combat/cutOff.ts): the run-up, the run, winded.
	var rush: CutOff.Rush = null
	## A foe who plays a dirty trick (FightDef.trick, systems/combat/dirtyTrick.ts): the trot, the squat.
	var trick: DirtyTrick.Trick = null
	## A foe who takes a toll (FightDef.toll, systems/combat/toll.ts): the trot, the take.
	var toll: Toll.TollState = null

static func new_foe(hp: float = Config.COMBAT.FOE.HP, windup_time: float = Config.COMBAT.FOE.WINDUP) -> Foe:
	var f: Foe = Foe.new()
	f.hp = hp
	f.max_hp = hp
	f.stun = 0.0
	f.cooldown = Config.COMBAT.FOE.COOLDOWN * 0.5
	f.windup = 0.0
	f.windup_time = windup_time
	f.routed = false
	return f

## A fight's hearts at a difficulty level (config/difficulty.ts): its HEALTH plus the level's
## HEARTS, never cut below DIFFICULTY.MIN_HEARTS (a fight that starts with fewer keeps them all).
## Pure (tested).
static func hearts_for(health: float, level: Dictionary) -> float:
	var hearts: float = level["HEARTS"]
	if hearts >= 0:
		return health + hearts
	return JsMath.max(JsMath.min(health, Config.DIFFICULTY.MIN_HEARTS), health + hearts)

## Is the target within `range` of the origin and within `halfAngle` of the facing (fx, fy)?
## Anything nearly on top of the origin counts as in front.
## (`range` is `reach` here: a parameter may not shadow Godot's global `range`.)
static func in_arc(ox: float, oy: float, fx: float, fy: float, tx: float, ty: float, reach: float, half_angle: float) -> bool:
	var dx: float = tx - ox
	var dy: float = ty - oy
	var d: float = JsMath.hypot(dx, dy)
	if d > reach:
		return false
	if d < 0.3:
		return true
	var h: float = JsMath.hypot(fx, fy)
	var fl: float = h if h != 0.0 and not is_nan(h) else 1.0
	return (dx * fx + dy * fy) / (d * fl) >= JsMath.cos(half_angle)

## A sword blow lands: HP down, the swing interrupted and its cooldown spent, staggered for `stun`
## (it replaces what was left: the blow uses up the opening it was struck in).
## A bark (`interrupt: false`) wounds and staggers, but a swing already coming still comes.
## Returns "hit", "routed" or "none".
static func damage_foe(f: Foe, damage: float, stun: float, interrupt: bool = true) -> String:
	if f.routed:
		return "none"
	f.hp = JsMath.max(0.0, f.hp - damage)
	if interrupt:
		f.stun = stun
		f.windup = 0.0
		f.cooldown = Config.COMBAT.FOE.COOLDOWN - Config.COMBAT.FOE.RECOVER
	elif f.windup <= 0:
		f.stun = JsMath.max(f.stun, stun)
	if f.hp <= 1e-6:
		f.routed = true
		return "routed"
	return "hit"

## Staggered without damage (a shield bash, a blocked blow): the swing is lost, not the recovery.
static func stagger_foe(f: Foe, stun: float) -> void:
	if f.routed:
		return
	f.stun = JsMath.max(f.stun, stun)
	f.windup = 0.0
	f.cooldown = JsMath.max(f.cooldown, Config.COMBAT.FOE.COOLDOWN - Config.COMBAT.FOE.RECOVER)

## One step of a foe's swing, `dist` tiles from Zampanò: 'windup' when it raises its arm,
## 'strike' when the blow comes down (the caller checks reach and the shield); else 'none'.
static func step_foe(f: Foe, dt: float, dist: float) -> String:
	if f.routed:
		return "none"
	f.cooldown = JsMath.max(0.0, f.cooldown - dt)
	if f.stun > 0:
		f.stun = JsMath.max(0.0, f.stun - dt)
		f.windup = 0.0
		return "none"
	if f.windup > 0:
		f.windup -= dt
		if f.windup > 0:
			return "none"
		f.windup = 0.0
		f.cooldown = Config.COMBAT.FOE.COOLDOWN
		return "strike"
	if dist <= Config.COMBAT.FOE.ATTACK_RANGE and f.cooldown <= 0:
		f.windup = f.windup_time
		return "windup"
	return "none"

## Open to a sword blow: staggered, mid-swing (the blow interrupts it), just after a swing, or
## winded after a missed cut-off. A foe who parries (FightDef.parry) takes no damage from the
## sword otherwise.
static func is_open(f: Foe) -> bool:
	if f.routed:
		return false
	return (f.stun > 0 or f.windup > 0 or f.cooldown > Config.COMBAT.FOE.COOLDOWN - Config.COMBAT.FOE.RECOVER
			or (f.rush != null and f.rush.phase == "winded"))

## Does the raised shield (facing fx, fy) take a blow coming from (ax, ay)?
static func shield_blocks(px: float, py: float, fx: float, fy: float, ax: float, ay: float) -> bool:
	return in_arc(px, py, fx, fy, ax, ay, INF, Config.COMBAT.SHIELD.HALF_ARC)
