## Port of src/core/input/gestures.ts
## The right-hand gestures: what a CONTROLS setting stands for, and the swipe and double-tap rules. Pure (tested).
##
## A gesture binding is the Settings string ("off", "action", "bark", "sword", "shield", "switch", "run"); a
## GestureAction is an action String, "runToggle", or "" for the TS null. The TS `{ x, y, at }` of the last tap is
## `Gestures.TapAt`.
class_name Gestures
extends RefCounted

## A tap and when it happened (seconds, event clock): the TS `{ x: number; y: number; at: number }`.
class TapAt extends RefCounted:
	var x: float
	var y: float
	var at: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_at: float = 0.0) -> void:
		x = p_x
		y = p_y
		at = p_at

## The input action a gesture setting stands for ("" for the TS null; also for a string that is no binding, where the
## TS switch falls through to undefined).
static func binding_action(b: String) -> String:
	match b:
		"off":
			return ""
		"action":
			return "action"
		"bark":
			return "bark"
		"sword":
			return "strike"
		"shield":
			return "guard"
		"switch":
			return "switch"
		"run":
			return "runToggle"
	return ""

## A swipe? Mostly vertical, long enough and quick enough. Pure (tested). "swipeUp", "swipeDown", or "" (the TS null).
static func classify_swipe(dx: float, dy: float, seconds: float) -> String:
	if seconds > Config.INPUT.SWIPE_MAX_TIME:
		return ""
	if absf(dy) < Config.INPUT.SWIPE_MIN:
		return ""
	if absf(dy) < absf(dx) * Config.INPUT.SWIPE_RATIO:
		return ""
	return "swipeUp" if dy < 0.0 else "swipeDown"

## Is a press at (x, y, time) the second tap of a double tap after `prev` (the last tap)? Pure (tested).
static func is_double_tap(prev: TapAt, x: float, y: float, at: float) -> bool:
	if prev == null:
		return false
	var dt: float = at - prev.at
	return (dt >= 0.0 and dt <= Config.INPUT.DOUBLE_TAP_TIME
		and JsMath.hypot(x - prev.x, y - prev.y) <= Config.INPUT.DOUBLE_TAP_DIST)
