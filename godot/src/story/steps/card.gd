## Port of src/story/steps/card.ts
## Script vocabulary: cards (big centred texts).
##
## (A module: `class_name CardSteps`, its factory static (s.gd gives it to the scripts); the TS class CardStep is
## the inner class `CardSteps.CardStep`, kind "CardStep". The TS interface CardOptions is a Dictionary with the TS's
## keys, a key left out being the TS's undefined: "color" (a String), "seconds", "dim" (numbers), "sound" (a String),
## "flash" (a bool), "above" (a String: a small line shown above the big text). A CardTiming is the inner class
## `CardTiming.Timing` (story/steps/card_timing.gd). The CardLayer's `show` and `hide` are `show_card` and `hide_card`,
## `showTap` is `show_tap`. The private members `t`, `timing`, `big`, `small`, `opts` are `_t`, `_timing`, `_big`,
## `_small`, `_opts`.)
class_name CardSteps
extends RefCounted


class CardStep extends Step:
	var _t: float = 0.0
	## How long it stays up and whether it shows TAP (from its text: card_timing), set at start.
	var _timing: CardTiming.Timing = CardTiming.Timing.new(null, true)
	var _big: String
	var _small: String
	var _opts: Dictionary

	func _init(big: String, small: String, opts: Dictionary) -> void:
		kind = "CardStep"
		_big = big
		_small = small
		_opts = opts

	func start(ctx: StoryScene) -> void:
		_t = 0.0
		var color: Variant = _opts.get("color")
		var dim: Variant = _opts.get("dim")
		var above: Variant = _opts.get("above")
		ctx.cards.show_card(_big, _small, str(color) if color != null else Config.C.yellow, float(dim) if dim != null else 0.55,
			str(above) if above != null else "")
		_timing = CardTiming.card_timing(_big, _small, _opts.get("seconds"))
		ctx.cards.show_tap = _timing.show_tap
		if bool(_opts.get("flash", false)):
			ctx.flash()
		var sound: Variant = _opts.get("sound")
		if sound != null and str(sound) != "":
			ctx.game.audio.play(str(sound))

	func update(dt: float, ctx: StoryScene) -> String:
		_t += dt
		var seconds: Variant = _timing.seconds
		if seconds != null:
			return "done" if _t >= float(seconds) or DialogueSteps.tapped(ctx, 0.4, _t) else "running"
		return "done" if DialogueSteps.tapped(ctx, 0.4, _t) else "running"

	func stop(ctx: StoryScene) -> void:
		ctx.cards.hide_card()

	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		if _t > 0.45:
			p.every(ctx, "card", Config.STORY.PILOT.CONFIRM_EVERY, "confirm")


## Big centered text. Without `seconds` it waits for a tap; with it, it closes by itself, after
## the time it takes to read it if that is longer (card_timing: STORY.CARD_READ).
static func card(big: String, small: String = "", opts: Dictionary = {}) -> Step:
	return CardStep.new(big, small, opts)
