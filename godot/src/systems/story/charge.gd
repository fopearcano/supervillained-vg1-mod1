## Port of src/systems/story/charge.ts
## 7.3, the charge of 17 July 1203 (content/campaign/chapters/ch7.gd): the rules, pure. Each
## battalion had "two of the most valiant men", and whatever they commanded was done (Clari 47):
## Pierre calls the pace, and Zampanò keeps level with him in the line, "so well ranged and close
## pressed that there was none so rash as to dare ride before another". His nerve fills while he is
## level and drains while he is out of step; for a moment after each call nothing is lost (he
## hears it, then answers it). While the Count of Flanders's battalion streams back to the camp,
## his horse wants to go with them: a pull toward the camp he has to ride against.
##
## Godot: the TS's `Pt` is SvProjection.Vec2; the interface LineCheck is the inner class `LineCheck`; ChargeCall
## ('walk' | 'hold' | 'gallop' | 'halt') and outOfStep's answer ('ahead' | 'behind' | 'aside', or null) are Strings with
## the TS text (null: level). Renamed (GDScript names): the parameters `call` (Object's) and `floor` (a global function)
## are `charge_call` and `floor_share`.
class_name Charge
extends RefCounted


# What Pierre calls: ride at a walk, hold where you are, at full speed, halt on the hillock.
# ChargeCall: 'walk' | 'hold' | 'gallop' | 'halt' (Strings).

class LineCheck:
	## Level with him: within `band` along the way they ride and `side` across it.
	var level: bool
	## How far ahead of him (along the way; negative behind).
	var ahead: float
	## How far beside him, across the way.
	var across: float

	func _init(p_level: bool, p_ahead: float, p_across: float) -> void:
		level = p_level
		ahead = p_ahead
		across = p_across


## Where Zampanò is in the line beside Pierre. `way` is the unit vector they ride along (toward the
## emperor).
static func line_check(me: SvProjection.Vec2, pierre: SvProjection.Vec2, way: SvProjection.Vec2, band: float,
		side: float) -> LineCheck:
	var dx: float = me.x - pierre.x
	var dy: float = me.y - pierre.y
	var ahead: float = dx * way.x + dy * way.y
	var across: float = absf(dx * way.y - dy * way.x)
	return LineCheck.new(absf(ahead) < band and across < side, ahead, across)


## What the notice says when he is out of step (null: level).
static func out_of_step(c: LineCheck, band: float) -> Variant:
	if c.level:
		return null
	if c.ahead >= band:
		return "ahead"
	if c.ahead <= -band:
		return "behind"
	return "aside"


## His nerve after a step: up by `gain` a second while level, down by `lose` a second out of step,
## unless a call came less than `react` seconds ago (then it only rises). Kept in 0..1.
static func nerve_step(nerve: float, level: bool, since_call: float, react: float, gain: float, lose: float,
		dt: float) -> float:
	var d: float = gain if level else (0.0 if since_call < react else -lose)
	return JsMath.max(0, JsMath.min(1, nerve + d * dt))


## How fast Pierre rides at a call (tiles/s).
static func call_speed(charge_call: String, walk: float, gallop: float) -> float:
	return walk if charge_call == "walk" else (gallop if charge_call == "gallop" else 0.0)


## The herd's pull on his horse (tiles/s, grid): toward the camp at `strength`, swaying a little
## from side to side as the horses stream past (`t` seconds, any clock). None at the camp itself.
static func herd_pull(me: SvProjection.Vec2, camp: SvProjection.Vec2, strength: float, t: float) -> SvProjection.Vec2:
	var dx: float = camp.x - me.x
	var dy: float = camp.y - me.y
	var d: float = JsMath.hypot(dx, dy)
	if d < 1e-6 or strength <= 0:
		return SvProjection.Vec2.new(0, 0)
	var ux: float = dx / d
	var uy: float = dy / d
	# A sway across the pull, a third of its strength, with a beat of its own.
	var sway: float = JsMath.sin(t * 2.3) * 0.33
	return SvProjection.Vec2.new((ux - uy * sway) * strength, (uy + ux * sway) * strength)


## Pierre drawing rein before the hillock: his speed as a share of the gallop, from 1 when `left`
## tiles remain is `draw` or more, down to `floor` as he arrives.
static func draw_rein(left: float, draw: float, floor_share: float) -> float:
	if left >= draw:
		return 1
	return JsMath.max(floor_share, left / draw)
