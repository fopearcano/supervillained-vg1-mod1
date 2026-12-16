## Port of src/story/steps/dialogue.ts
## Script vocabulary: lines, the Professor's asides and choices.
##
## (A module: `class_name DialogueSteps`, its functions static (s.gd gives the factories `say`, `prof`, `ask` to the
## scripts); the TS classes SayStep and AskStep are the inner classes `DialogueSteps.SayStep` and
## `DialogueSteps.AskStep`, of those kinds. The TS interface Option is a Dictionary with the TS's keys, a key left out
## being the TS's undefined (docs/godot-port design note of phase 07, section 3): "label" (a String), "locked" (a String:
## the reason it is greyed), "effects" (an Effects Dictionary), "then" (an Array of Step), "saysInstead" (a String),
## "cost" (a number); `option_view` returns {"label": ...} plus "locked" only where the TS sets it (the fallback that
## opens every option sets "locked" to the option's own, null for the TS's undefined, as the TS's object literal holds
## the key). A say's options are a Dictionary {"remembered"?: bool, "fx"?: Effects}. The dialogue box's `show`, `hide`,
## `setChoices`, `updateChoices` are `show_line`, `hide_line`, `set_choices`, `update_choices` (its pick a float index,
## -1 for none). Renamed (GDScript names): `optionView` is `option_view`; the private members `t`, `phase`, `shownAt`,
## `views`, `forced`, `speaker`, `text`, `prompt`, `options`, `opts` are `_t`, `_phase`, `_shown_at`, `_views`,
## `_forced` (an int index), `_speaker`, `_text`, `_prompt`, `_options`, `_opts`. A number written into a text is JS's
## Number::toString (`_num`); `if (o.cost)` is JS's truthiness of a number (`_truthy_number`: absent, 0, -0 and NaN are
## false).)
class_name DialogueSteps
extends RefCounted


## Waits for a tap or a continue key (Input.consume_continue), after a short guard so a held key doesn't skip.
static func tapped(ctx: StoryScene, guard: float, t: float) -> bool:
	var input: SvInput = ctx.game.input
	var taps: bool = input.consume_taps().size() > 0
	var key: bool = input.consume_continue()
	return t > guard and (taps or key)


class SayStep extends Step:
	var _t: float = 0.0
	var _speaker: String
	var _text: String
	var _opts: Dictionary

	func _init(speaker: String, text: String, opts: Dictionary = {}) -> void:
		kind = "SayStep"
		_speaker = speaker
		_text = text
		_opts = opts

	func start(ctx: StoryScene) -> void:
		_t = 0.0
		ctx.dialogue.show_line(_speaker, _text)
		DialogueGestures.play_dialogue_gesture(Speakers.speaker_of(_speaker)["portrait"], ctx.actors.values())
		if bool(_opts.get("remembered", false)):
			ctx.apply({"remembered": _text})
		if _opts.get("fx") != null:
			ctx.apply(_opts["fx"])

	func update(dt: float, ctx: StoryScene) -> String:
		_t += dt
		if not DialogueSteps.tapped(ctx, 0.15, _t):
			return "running"
		if ctx.dialogue.typing:
			ctx.dialogue.finish()
			return "running"
		return "done"

	func stop(ctx: StoryScene) -> void:
		ctx.dialogue.hide_line()

	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		p.every(ctx, "say", Config.STORY.PILOT.CONFIRM_EVERY, "confirm")


## A dialogue line. `remembered`: the one line per scene that makes no sense (goes in the book).
static func say(speaker: String, text: String, opts: Dictionary = {}) -> Step:
	return SayStep.new(speaker, text, opts)


## The Professor, "a voice in the sky that comments in lecture asides".
static func prof(text: String) -> Step:
	return SayStep.new("professor", text)


## Label and lock state of an option given the current Sentiment.
static func option_view(o: Dictionary, state: Dictionary) -> Dictionary:
	var locked: Variant = o.get("locked")
	if locked != null and str(locked) != "":
		return {"label": o["label"], "locked": locked}
	var cost: Variant = o.get("cost")
	if not DialogueSteps._truthy_number(cost):
		return {"label": o["label"]}
	if CampaignRules.can_spend(state, "sentiment", float(cost)):
		return {"label": "%s  (-%s SENTIMENT)" % [str(o["label"]), DialogueSteps._num(float(cost))]}
	return {"label": o["label"], "locked": "TOO UNMOVED: NEEDS %s SENTIMENT" % DialogueSteps._num(float(cost))}


class AskStep extends Step:
	## "typing" | "choosing"
	var _phase: String = "typing"
	var _t: float = 0.0
	## When the choices appeared (step time).
	var _shown_at: float = 0.0
	## {"label", "locked"?} per option.
	var _views: Array = []
	## Autopilot's pick, applied on the next update.
	var _forced: int = -1
	var _speaker: String
	var _prompt: String
	var _options: Array

	func _init(speaker: String, prompt: String, options: Array) -> void:
		kind = "AskStep"
		_speaker = speaker
		_prompt = prompt
		_options = options

	func start(ctx: StoryScene) -> void:
		_t = 0.0
		_phase = "typing"
		ctx.dialogue.show_line(_speaker, _prompt)
		DialogueGestures.play_dialogue_gesture(Speakers.speaker_of(_speaker)["portrait"], ctx.actors.values())

	func resume(ctx: StoryScene) -> void:
		start(ctx)

	func update(dt: float, ctx: StoryScene) -> String:
		_t += dt
		if _phase == "typing":
			# Every press now belongs to the prompt (it finishes the typing): read even once the line is
			# shown, so none is left over to pick a choice the player has not seen yet.
			if DialogueSteps.tapped(ctx, 0.15, _t) and ctx.dialogue.typing:
				ctx.dialogue.finish()
			if not ctx.dialogue.typing and _t > 0.3:
				_phase = "choosing"
				_shown_at = _t
				_views = []
				for o: Dictionary in _options:
					_views.append(DialogueSteps.option_view(o, ctx.state))
				# Never a dead end: if every option is out of reach, the costly ones open up.
				var every_locked: bool = true
				for v: Dictionary in _views:
					if not DialogueSteps._truthy_text(v.get("locked")):
						every_locked = false
						break
				if every_locked:
					_views = []
					for o: Dictionary in _options:
						_views.append({"label": o["label"], "locked": o.get("locked")})
				ctx.dialogue.set_choices(_views)
			return "running"
		if _t - _shown_at < Config.STORY.CHOICE_GUARD:
			# The options have only just appeared: a press now was meant for the line before.
			DialogueSteps.tapped(ctx, 0, _t)
			return "running"
		var pick: float = ctx.dialogue.update_choices(ctx.game.input)
		if _forced >= 0:
			pick = _forced
			_forced = -1
		if pick < 0:
			return "running"
		var o: Dictionary = _options[int(pick)]
		ctx.game.audio.play("click")
		var lock: Variant = (_views[int(pick)] as Dictionary).get("locked") if int(pick) < _views.size() else null
		if DialogueSteps._truthy_text(lock):
			ctx.notice(str(lock), Config.C.red)
			return "running"
		var cost: Variant = o.get("cost")
		if DialogueSteps._truthy_number(cost) and CampaignRules.spend(ctx.state, "sentiment", float(cost)):
			ctx.notice("-%s SENTIMENT" % DialogueSteps._num(float(cost)), Config.C.red)
		(ctx.metrics["choices"] as Array).push_back(o["label"])
		if o.get("effects") != null:
			ctx.apply(o["effects"])
		var follow: Array[Step] = []
		var says_instead: Variant = o.get("saysInstead")
		follow.push_back(DialogueSteps.say("zampano", str(says_instead) if says_instead != null else str(o["label"])))
		if o.get("then") != null:
			follow.append_array(o["then"])
		ctx.insert(follow)
		return "done"

	func stop(ctx: StoryScene) -> void:
		ctx.dialogue.hide_line()

	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		if _phase == "typing":
			p.every(ctx, "say", Config.STORY.PILOT.CONFIRM_EVERY, "confirm")
			return
		if _forced >= 0 or not p.tick("ask", 0.4):
			return
		# this.views.map((v, k) => (v.locked ? -1 : k)).filter((k) => k >= 0)
		var open: Array[int] = []
		for k: int in _views.size():
			if not DialogueSteps._truthy_text((_views[k] as Dictionary).get("locked")):
				open.push_back(k)
		if open.size():
			_forced = open[p.pick_for(_prompt, open.size())]


## A choice: the speaker's prompt, then the options (Zampanò says the picked one).
static func ask(speaker: String, prompt: String, options: Array) -> Step:
	return AskStep.new(speaker, prompt, options)


## JS's truthiness of an optional text (`if (v.locked)`): absent, null and "" are false.
static func _truthy_text(v: Variant) -> bool:
	return v != null and str(v) != ""


## JS's truthiness of an optional number (`if (o.cost)`, `!o.cost`): absent, null, 0, -0 and NaN are false.
static func _truthy_number(v: Variant) -> bool:
	if not (v is float or v is int):
		return v != null
	return float(v) != 0.0 and not is_nan(float(v))


## String(x) of a number (a template literal's): JS's Number::toString (JsJson.number_text; NaN and the infinities by
## name).
static func _num(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return JsNumber.to_str(x)
	return JsJson.number_text(x)
