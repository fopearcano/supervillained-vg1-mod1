## Port of src/systems/player/needs.ts
class_name Needs
extends RefCounted
## Zampanò's bodily needs. Pure logic, no rendering: hunger, digestion, bladder and energy.
##
## (The TS module's classes are the inner classes `Needs.Hunger`, `Needs.Digestion`, `Needs.Bladder`, `Needs.Energy`,
## its functions `Needs.is_hungry` and `Needs.poop_offset`. The string unions are Strings: an Activity is "idle",
## "walk" or "run"; a DigestionEvent "warning", "poop" or "" (the TS's null); an EnergyEvent "empty", "ready" or ""
## (null). The TS getters are read-only properties. Renamed: Bladder's `max` is `max_charges` (a GDScript global
## function); its private `regen` and `drinkCooldown` are `_regen` and `_drink_cooldown`.)


## Hungry (the bar blinks, EAT TREATS!, slower stamina recovery): HUNGER.HUNGRY_TIME moving from starving.
static func is_hungry(hunger: float) -> bool:
	return hunger <= Config.HUNGER.LOW_WARNING


class Hunger extends RefCounted:
	var value: float = Config.HUNGER.START

	## Drains hunger. Returns true when it just reached zero (starving).
	func update(dt: float, activity: String) -> bool:
		if value <= 0:
			return false
		var rate: float = Config.HUNGER.DRAIN_RUN if activity == "run" else (Config.HUNGER.DRAIN_WALK if activity == "walk" else Config.HUNGER.DRAIN_IDLE)
		value = JsMath.max(0.0, value - rate * dt)
		return value == 0.0

	func feed(amount: float) -> void:
		value = JsMath.min(Config.HUNGER.MAX, value + amount)

	func lose(amount: float) -> bool:
		if value <= 0:
			return false
		value = JsMath.max(0.0, value - amount)
		return value == 0.0

	var fraction: float:
		get:
			return value / Config.HUNGER.MAX

	var hungry: bool:
		get:
			return Needs.is_hungry(value)


## Hidden digestion meter: treats fill it; when full a warning starts, and when the warning
## expires Zampanò poops (the caller may postpone the poop while he is busy).
class Digestion extends RefCounted:
	var meter: float = 0.0
	var warning: bool = false
	var warning_left: float = 0.0
	## The warning has expired and a poop is due as soon as possible.
	var due: bool = false

	func add(amount: float) -> String:
		if warning or due:
			meter = JsMath.min(Config.DIGESTION.MAX * 2, meter + amount)
			return ""
		meter += amount
		if meter >= Config.DIGESTION.MAX:
			warning = true
			warning_left = Config.DIGESTION.WARNING_TIME
			return "warning"
		return ""

	func update(dt: float) -> String:
		if not warning:
			return ""
		warning_left -= dt
		if warning_left <= 0:
			warning = false
			due = true
			return "poop"
		return ""

	## A meter put back full (the story keeps only the meter between stages and scenes,
	## systems/campaign/belly.gd) starts its warning again, as reaching full does.
	func resume() -> String:
		if warning or due or meter < Config.DIGESTION.MAX:
			return ""
		warning = true
		warning_left = Config.DIGESTION.WARNING_TIME
		return "warning"

	## Call when the poop actually happened. Overflow carries over to the next one.
	func done() -> String:
		due = false
		meter = JsMath.max(0.0, meter - Config.DIGESTION.MAX)
		if meter >= Config.DIGESTION.MAX:
			warning = true
			warning_left = Config.DIGESTION.WARNING_TIME
			return "warning"
		return ""


## Where a poop lands from where he stands, moving (vx, vy): DIGESTION.BEHIND behind him on each
## axis (standing still, behind and to the left on screen). The Green Zone and the story's walks.
static func poop_offset(vx: float, vy: float) -> SvProjection.Vec2:
	# `vx || 0.0001`: 0, -0 and NaN take the 0.0001.
	var sx: float = vx if vx != 0.0 and not is_nan(vx) else 0.0001
	var sy: float = vy if vy != 0.0 and not is_nan(vy) else 0.0001
	return SvProjection.Vec2.new(-JsMath.sign(sx) * Config.DIGESTION.BEHIND, -JsMath.sign(sy) * Config.DIGESTION.BEHIND)


## Pee charges that regenerate slowly and refill instantly when drinking.
class Bladder extends RefCounted:
	var charges: float = Config.BLADDER.START_CHARGES
	## The TS `max` (a GDScript global function).
	var max_charges: float = Config.BLADDER.MAX_CHARGES
	var _regen: float = 0.0
	var _drink_cooldown: float = 0.0

	func update(dt: float) -> void:
		if _drink_cooldown > 0:
			_drink_cooldown -= dt
		if charges >= max_charges:
			_regen = 0.0
			return
		_regen += dt
		if _regen >= Config.BLADDER.REGEN_TIME:
			_regen -= Config.BLADDER.REGEN_TIME
			charges += 1

	var can_pee: bool:
		get:
			return charges > 0

	func use() -> bool:
		if charges <= 0:
			return false
		charges -= 1
		return true

	## Progress (0..1) toward the next regenerated charge.
	var regen_fraction: float:
		get:
			return 0.0 if charges >= max_charges else _regen / Config.BLADDER.REGEN_TIME

	var can_drink: bool:
		get:
			return charges < max_charges and _drink_cooldown <= 0

	func drink() -> bool:
		if not can_drink:
			return false
		charges = max_charges
		_regen = 0.0
		_drink_cooldown = Config.BLADDER.DRINK_COOLDOWN
		return true


## Energy for running: spent while running, recovered while walking or standing. When it hits
## zero Zampanò is tired and can't run until it is back to ENERGY.MIN_TO_RUN.
class Energy extends RefCounted:
	var value: float = Config.ENERGY.MAX
	## Emptied: running stays off until the meter recovers to ENERGY.MIN_TO_RUN.
	var exhausted: bool = false
	## Recovery multiplier (the arcade halves it while Zampanò is hungry).
	var recovery: float = 1.0

	func update(dt: float, activity: String) -> String:
		if activity == "run":
			value = JsMath.max(0.0, value - Config.ENERGY.DRAIN_RUN * dt)
			if value == 0.0 and not exhausted:
				exhausted = true
				return "empty"
			return ""
		var rate: float = (Config.ENERGY.RECOVER_WALK if activity == "walk" else Config.ENERGY.RECOVER_IDLE) * recovery
		value = JsMath.min(Config.ENERGY.MAX, value + rate * dt)
		if exhausted and value >= Config.ENERGY.MIN_TO_RUN:
			exhausted = false
			return "ready"
		return ""

	var can_run: bool:
		get:
			return not exhausted and value > 0

	var fraction: float:
		get:
			return value / Config.ENERGY.MAX

	func refill() -> void:
		value = Config.ENERGY.MAX
		exhausted = false
