## Port of src/systems/greenZone/lives.ts
## The lives chosen on the title (Green Zone walk): more lives, less speed. Pure (godot/tests/unit/test_lives.gd).
class_name Lives
extends RefCounted

## Lives chosen on the title, kept within START..MAX.
static func clamp_lives(n: float) -> float:
	return maxf(Config.LIVES.START, minf(Config.LIVES.MAX, JsMath.round(n))) if is_finite(n) else Config.LIVES.START

## The next value of the title's counter: one more life, back to START after MAX.
static func next_lives(n: float, step: float = 1.0) -> float:
	var span: float = Config.LIVES.MAX - Config.LIVES.START + 1.0
	return Config.LIVES.START + JsMath.rem(JsMath.rem(clamp_lives(n) - Config.LIVES.START + step, span) + span, span)

## His speed in the Green Zone walk with this many lives: each one above START costs SPEED_COST.
static func lives_speed(n: float) -> float:
	return 1.0 - (clamp_lives(n) - Config.LIVES.START) * Config.LIVES.SPEED_COST
