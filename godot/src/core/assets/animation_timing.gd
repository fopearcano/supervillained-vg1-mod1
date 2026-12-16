## Port of src/core/assets/animationTiming.ts
class_name AnimationTiming
extends RefCounted


static func animation_duration(def: Manifest.AnimDef) -> float:
	return float(def.frames) / def.fps


## Frame for an elapsed time in seconds. The sprite viewer can loop one-shots for inspection.
## (`loop` defaults to the clip's own, as the TS's `loop = def.loop`: null takes it. The frame is an int: the TS's
## number is a whole frame for every finite time, -0 included, which shows as 0 in a texture name; for a NaN or
## infinite time the TS gives NaN, here whatever int() makes of it: no caller passes one.)
static func animation_frame(def: Manifest.AnimDef, seconds: float, loop: Variant = null) -> int:
	var looping: bool = def.loop if loop == null else bool(loop)
	var holds: PackedFloat64Array = def.frame_durations_ms
	if holds.is_empty():
		var frame: float = floorf(seconds * def.fps)
		return int(JsMath.rem(frame, float(def.frames))) if looping else int(JsMath.min(frame, float(def.frames - 1)))

	var elapsed_ms: float = seconds * 1000.0
	var elapsed: float = JsMath.rem(elapsed_ms, animation_duration(def) * 1000.0) if looping else elapsed_ms
	for frame: int in def.frames - 1:
		var hold: float = holds[frame]
		if elapsed < hold:
			return frame
		elapsed -= hold
	return def.frames - 1
