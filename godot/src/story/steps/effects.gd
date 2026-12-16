## Port of src/story/steps/effects.ts
## Script vocabulary: sounds, shakes and flashes.
##
## (A module of step factories: `class_name EffectSteps`, its functions static (s.gd gives them to the scripts); each
## step is a `call` (ControlSteps.call_fn: kind "Object"). The sound's name is any String (the TS casts it to a sound
## key); the flash's colour a number (0xRRGGBB) as the TS has it.)
class_name EffectSteps
extends RefCounted


static func sound(sound_name: String) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.game.audio.play(sound_name))


static func shake(amount: float = 4) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.shake(amount))


static func flash(color: float = 0xffffff) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.flash(color))
