## New, no TS twin (docs/godot-port/FILES.md, "New files with no TS twin"): the script vocabulary in one place, what the
## TS chapters import from story/steps/* (and later story/walk, story/minigames, story/band) as free functions. Every
## step factory is a static function of the same name and parameters, with the TS's defaults, calling its port: `say`,
## `prof`, `ask` (story/steps/dialogue.gd), `card` (card.gd), `call_fn` (the TS `call`: every Object has `call`), `fx`,
## `wait`, `branch`, `objective` (control.gd), `sound`, `shake`, `flash` (effects.gd), `stage`, `actor`, `behave`,
## `remove`, `move`, `move_async`, `face`, `skin`, `emote` (stage.gd), `carry`, `drop_carried` (carry.gd), `walk` (story/walk/walk_step.gd,
## phase 08); `mini` (story/minigames/mini_game.gd, phase 11), written the same way (band.ts's `bandSpot` and `bandWalk`,
## phase 11, are helpers, not factories: below). The TS shapes
## are those of the ported modules: an Option, an Effects, a CardOptions, StageOptions, a Behavior and a stage's actors
## are Dictionaries with the TS's keys; a Point a SvProjection.Vec2 (a TS `string | Point` a Variant); a step list an
## Array[Step]; a TS function argument a Callable taking the same parameters. An optional TS parameter with no default
## is a Variant null for the TS's undefined (`actor`'s `behavior` and `face_dir`). The chapters (phase 08 on) make
## their steps through these, never through the modules; what a script calls at run time inside a `call_fn` (the TS's
## putOnHeadGear, takeOffHeadGear, setCarried...) is no factory and stays on its module (HeadGearSteps, CarrySteps).
## `class_name S` (the phase's plan: `S.say(...)`): the four locals that were named `S` (core/assets/build.gd's twice, the
## TS's `const S = SPRITES`, now `SPR`; tests/unit/test_green_zone_edition.gd's, now `SPR`; test_visor_slit.gd's and
## test_showcase.gd's consts, now `SLIT` and `SHOW`) were renamed, since shadowed_global_identifier is an error here.
##
## THE RECORDING MODE (phase 07, step F; the records' format: docs/godot-port/reference/skeleton-format.md): the
## chapters' test (tests/unit/test_chapter_scripts.gd) builds every sub-level's script between `begin_recording()` and
## `end_recording()`, as the TS dump (scripts/godot/dump/campaign.vitest.dump.ts) builds it with the factory modules
## mocked. While it is on, every factory records its call instead of making its step: `{"t": <token>, "f": <the TS
## factory's name>, "a": <every parameter, in the TS order, defaults filled>}`, each argument encoded when the call is
## made (`encode`), and returns a token (`S.Token`, a Step holding `t`; t counts the factory calls of the build from 0)
## where the step would go. Off (the default, and always in play) it costs one null check per factory call. The rules
## for what later phases add here and beside it:
## - A FACTORY (an exported TS function of src/story/ returning a Step built from its arguments alone; the dump's list:
##   the ones above, `walk` (story/walk/walkStep.ts, phase 08) and `mini` (story/minigames/miniGame.ts, phase 11)) is a
##   static function of S whose first lines are `if _recorder != null:` / `return record("<TS name>", [<every
##   parameter, in order>])`, as every factory below: the TS name (`call` for `call_fn`, `moveAsync`, `dropCarried`),
##   every parameter even when the caller passed none (the GDScript defaults are the TS's, so `card("X")` records
##   `["X", "", {}]`), an optional TS parameter with no default as its null (the fixtures' "<undefined>").
## - A HELPER (an exported function of src/content/campaign/chapters/helpers.ts, errand.ts or src/story/band.ts: the
##   chapters' content, ported with them; `bandWalk` and `bandSpot` too) is not mocked: the TS records a NOTE of each
##   call made while a script is built, before what it calls. Its port's first line is
##   `if S.is_recording(): S.note("<TS name>", [<every parameter, in order, defaults filled>])` (followLeader,
##   lullWalk, errand, blockGap, sounder, bandSpot, bandWalk... under their TS names), then it runs as in play, its
##   factory calls recorded. A helper whose port is a Step class where the TS returns a factory's step (rule 7:
##   `followLeader`, `lullWalk`, `bandWalk` return `walk(...)`) returns, while recording, what the TS returns: the
##   token of that factory call, made with the same arguments at the same moment.
## - A script builds its steps through S only (a step made by a module directly, or a Step class built by hand,
##   records as `{"<obj>": <its kind>}` and fails the comparison); a dictionary keeps the TS literal's key order (JS's
##   `{...a, ...b}` is `a.merged(b, true)`); a Point is a SvProjection.Vec2 (recorded as `{"x", "y"}`).
class_name S
extends RefCounted

## The build being recorded, or null (play).
static var _recorder: Recorder = null


## A factory's stand-in for its step while recording: the token `t` (written "<ref:t>" where it is passed on). It is
## never run (a step that does nothing).
class Token extends Step:
	var t: int

	func _init(p_t: int) -> void:
		t = p_t
		kind = "Token"


## The records of one build (the TS dump's `state.recs` and `state.count`).
class Recorder extends RefCounted:
	var records: Array = []
	var count: int = 0


# ------------------------------------------------------------------ the walk (story/walk/walk_step.gd)

## The dream walk: Zampanò moves freely on the stage toward an objective (reach, collect, stealth, pace, thirst,
## scramble, fire...). (`def`: a WalkDef Dictionary, story/walk/walk_step.gd's header.)
static func walk(def: Dictionary) -> Step:
	if _recorder != null:
		return record("walk", [def])
	return WalkStep.walk(def)


# ------------------------------------------------------------------ mini-games (story/minigames/mini_game.gd)

## A mini-game as a step of a scene's script: `S.mini(func() -> MiniGame: return RhythmGame.parade(), {"won": {...},
## "lost": {...}})`. (`factory`: () -> MiniGame, called at the step's start and at each TRY AGAIN; `opts`: MiniOptions,
## a Dictionary {won?, rough?, lost?} of Effects Dictionaries.)
static func mini(factory: Callable, opts: Dictionary = {}) -> Step:
	if _recorder != null:
		return record("mini", [factory, opts])
	return MiniGame.mini(factory, opts)


# ------------------------------------------------------------------ dialogue (story/steps/dialogue.gd)

## A dialogue line. `remembered`: the one line per scene that makes no sense (goes in the book).
## (`opts`: {"remembered"?: bool, "fx"?: Effects}.)
static func say(speaker: String, text: String, opts: Dictionary = {}) -> Step:
	if _recorder != null:
		return record("say", [speaker, text, opts])
	return DialogueSteps.say(speaker, text, opts)


## The Professor, "a voice in the sky that comments in lecture asides".
static func prof(text: String) -> Step:
	if _recorder != null:
		return record("prof", [text])
	return DialogueSteps.prof(text)


## A choice: the speaker's prompt, then the options (Zampanò says the picked one). (`options`: Option Dictionaries.)
static func ask(speaker: String, prompt: String, options: Array) -> Step:
	if _recorder != null:
		return record("ask", [speaker, prompt, options])
	return DialogueSteps.ask(speaker, prompt, options)


# ------------------------------------------------------------------ cards (story/steps/card.gd)

## Big centered text. Without `seconds` it waits for a tap; with it, it closes by itself, after
## the time it takes to read it if that is longer. (`opts`: CardOptions.)
static func card(big: String, small: String = "", opts: Dictionary = {}) -> Step:
	if _recorder != null:
		return record("card", [big, small, opts])
	return CardSteps.card(big, small, opts)


# ------------------------------------------------------------------ control (story/steps/control.gd)

## Runs a function once and moves on (the TS `call`). (`fn`: (ctx: StoryScene) -> void.)
static func call_fn(fn: Callable) -> Step:
	if _recorder != null:
		return record("call", [fn])
	return ControlSteps.call_fn(fn)


## Applies campaign effects (meters, book, flags, unlocks).
static func fx(effects: Dictionary) -> Step:
	if _recorder != null:
		return record("fx", [effects])
	return ControlSteps.fx(effects)


static func wait(seconds: float) -> Step:
	if _recorder != null:
		return record("wait", [seconds])
	return ControlSteps.wait(seconds)


## Runs one of two step lists depending on the campaign state (decided when reached). (`cond`: (s: Dictionary) ->
## bool.)
static func branch(cond: Callable, yes: Array[Step], no: Array[Step] = []) -> Step:
	if _recorder != null:
		return record("branch", [cond, yes, no])
	return ControlSteps.branch(cond, yes, no)


## Objective text in the HUD.
static func objective(text: String) -> Step:
	if _recorder != null:
		return record("objective", [text])
	return ControlSteps.objective(text)


# ------------------------------------------------------------------ effects (story/steps/effects.gd)

static func sound(sound_name: String) -> Step:
	if _recorder != null:
		return record("sound", [sound_name])
	return EffectSteps.sound(sound_name)


static func shake(amount: float = 4) -> Step:
	if _recorder != null:
		return record("shake", [amount])
	return EffectSteps.shake(amount)


static func flash(color: float = 0xffffff) -> Step:
	if _recorder != null:
		return record("flash", [color])
	return EffectSteps.flash(color)


# ------------------------------------------------------------------ the stage (story/steps/stage.gd)

## Builds the stage (map) and places actors. (`actors`: {"name", "who", "at", "face"?, "behavior"?} Dictionaries;
## `opts`: StageOptions.)
static func stage(map: String, actors: Array = [], opts: Dictionary = {}) -> Step:
	if _recorder != null:
		return record("stage", [map, actors, opts])
	return StageSteps.stage(map, actors, opts)


static func actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face_dir: Variant = null) -> Step:
	if _recorder != null:
		return record("actor", [actor_name, who, at, behavior, face_dir])
	return StageSteps.actor(actor_name, who, at, behavior, face_dir)


static func behave(actor_name: String, behavior: Dictionary) -> Step:
	if _recorder != null:
		return record("behave", [actor_name, behavior])
	return StageSteps.behave(actor_name, behavior)


static func remove(actor_name: String) -> Step:
	if _recorder != null:
		return record("remove", [actor_name])
	return StageSteps.remove(actor_name)


## Moves an actor (or Zampanò with name 'zampano') to a marker and waits until it arrives.
static func move(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	if _recorder != null:
		return record("move", [actor_name, to, speed, run])
	return StageSteps.move(actor_name, to, speed, run)


## Moves without waiting (fire and forget).
static func move_async(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	if _recorder != null:
		return record("moveAsync", [actor_name, to, speed, run])
	return StageSteps.move_async(actor_name, to, speed, run)


static func face(actor_name: String, dir: String) -> Step:
	if _recorder != null:
		return record("face", [actor_name, dir])
	return StageSteps.face(actor_name, dir)


## Changes the controller's dog skin. This does not author a new playable campaign section.
static func skin(key: String) -> Step:
	if _recorder != null:
		return record("skin", [key])
	return StageSteps.skin(key)


## (`anim`: "bark" or "hurt".)
static func emote(actor_name: String, anim: String = "bark") -> Step:
	if _recorder != null:
		return record("emote", [actor_name, anim])
	return StageSteps.emote(actor_name, anim)


# ------------------------------------------------------------------ carrying (story/steps/carry.gd)

## He picks it up: the label shows above him until `drop_carried()` (or the stage changes).
static func carry(text: String) -> Step:
	if _recorder != null:
		return record("carry", [text])
	return CarrySteps.carry(text)


static func drop_carried() -> Step:
	if _recorder != null:
		return record("dropCarried", [])
	return CarrySteps.drop_carried()


# ------------------------------------------------------------------ the recording mode (the skeleton test)

## Starts recording a build (the TS dump's `R.begin()`): the factories record their calls and return tokens.
static func begin_recording() -> void:
	_recorder = Recorder.new()


## Stops recording (the TS dump's `R.end()`) and gives the build's records, in the order the calls were made.
static func end_recording() -> Array:
	if _recorder == null:
		push_error("S.end_recording: not recording")
		return []
	var records: Array = _recorder.records
	_recorder = null
	return records


## Whether a build is being recorded (a helper's note checks it first: `if S.is_recording(): S.note(...)`).
static func is_recording() -> bool:
	return _recorder != null


## A factory's call while recording: `{"t", "f", "a"}` with its arguments encoded now, and its token (S's factories
## call it; a test may stand a factory of a later phase in with it).
static func record(factory: String, args: Array) -> Step:
	if _recorder == null:
		push_error("S.record: not recording (%s)" % factory)
		return Token.new(-1)
	var a: Array = []
	for v: Variant in args:
		a.append(encode(v))
	var t: int = _recorder.count
	_recorder.count += 1
	_recorder.records.append({"t": t, "f": factory, "a": a})
	return Token.new(t)


## A helper's call while recording: `{"h", "a"}` (no token). Nothing when not recording.
static func note(helper: String, args: Array) -> void:
	if _recorder == null:
		return
	var a: Array = []
	for v: Variant in args:
		a.append(encode(v))
	_recorder.records.append({"h": helper, "a": a})


## The largest safe integer (Number.MAX_SAFE_INTEGER, 2^53 - 1).
const _MAX_SAFE: float = 9007199254740991


## A value as the records write it (skeleton-format.md, "Encoding"; the TS dump's `enc`): a String as it is (a
## StringName as its text), a bool, null (the TS's undefined and null alike: the comparison takes the fixtures'
## "<undefined>" for it), a number as a float when it is a safe integer and not -0, else "d:<16 hex digits>" (its bits,
## NaN canonical), a token "<ref:t>", a Callable "<fn:<key>>" as a dictionary's value and "<fn>" anywhere else (an
## empty `Callable()`, GDScript's "no function", as null: the TS's undefined), an Array (or a packed array) its elements
## in order, a Dictionary its keys in order, a SvProjection.Vec2 `{"x", "y"}`, any other object `{"<obj>": <its kind,
## class name or Godot class>, ...its script variables}`. `key`: the dictionary key the value belongs to (null: an
## argument or an array's element). A text that looks like a marker, a key that is not a String or is integer-like, a
## cycle, or a value of another type logs an error (the TS dump stops there).
static func encode(v: Variant, key: Variant = null) -> Variant:
	return _encode(v, key, [])


static func _encode(v: Variant, key: Variant, open: Array) -> Variant:
	match typeof(v):
		TYPE_NIL:
			return null
		TYPE_BOOL:
			return v
		TYPE_INT:
			return _encode_number(float(v))
		TYPE_FLOAT:
			return _encode_number(v)
		TYPE_STRING, TYPE_STRING_NAME:
			var s: String = str(v)
			if _looks_like_marker(s):
				push_error("S.encode: the text \"%s\" looks like a marker" % s)
			return s
		TYPE_CALLABLE:
			if (v as Callable).is_null():
				return null
			return "<fn>" if key == null else "<fn:%s>" % str(key)
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_INT64_ARRAY:
			if _is_open(v, open):
				push_error("S.encode: a cycle")
				return null
			open.append(v)
			var list: Array = []
			for x: Variant in v:
				list.append(_encode(x, null, open))
			open.pop_back()
			return list
		TYPE_DICTIONARY:
			if _is_open(v, open):
				push_error("S.encode: a cycle")
				return null
			open.append(v)
			var src: Dictionary = v
			var out: Dictionary = {}
			for k: Variant in src:
				if not (k is String or k is StringName):
					push_error("S.encode: the key %s is not a String" % str(k))
					continue
				var ks: String = str(k)
				if _integer_like(ks):
					push_error("S.encode: the integer-like key %s (JS lists those first)" % ks)
				out[ks] = _encode(src[k], ks, open)
			open.pop_back()
			return out
		TYPE_OBJECT:
			var o: Object = v
			if o == null:
				return null
			if o is Token:
				return "<ref:%d>" % (o as Token).t
			if o is SvProjection.Vec2:
				var p: SvProjection.Vec2 = o
				return {"x": _encode_number(p.x), "y": _encode_number(p.y)}
			if _is_open(o, open):
				push_error("S.encode: a cycle")
				return null
			open.append(o)
			var fields: Dictionary = {"<obj>": _object_name(o)}
			for prop: Dictionary in o.get_property_list():
				if int(prop["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
					var field: String = str(prop["name"])
					fields[field] = _encode(o.get(field), field, open)
			open.pop_back()
			return fields
	push_error("S.encode: a %s cannot be recorded" % type_string(typeof(v)))
	return null


## A number: a JSON number when it is a safe integer and not -0 (Number.isSafeInteger), else its bits (`_lib.ts` `d`).
static func _encode_number(x: float) -> Variant:
	if is_nan(x):
		return "d:7ff8000000000000"
	if x == floorf(x) and absf(x) <= _MAX_SAFE and not (x == 0.0 and JsNumber.raw(x) != 0):
		return x
	return JsNumber.bits(x)


## Whether a text would read as a marker (the dump's MARKER: "<fn", "<ref:", "<obj", "<undefined>" at the start, or
## "d:" and 16 lowercase hex digits).
static func _looks_like_marker(s: String) -> bool:
	if s.begins_with("<fn") or s.begins_with("<ref:") or s.begins_with("<obj") or s.begins_with("<undefined>"):
		return true
	if s.length() != 18 or not s.begins_with("d:"):
		return false
	for c: String in s.substr(2):
		if not ((c >= "0" and c <= "9") or (c >= "a" and c <= "f")):
			return false
	return true


## The dump's integer-like key (/^(0|[1-9][0-9]*)$/).
static func _integer_like(k: String) -> bool:
	if k.is_empty() or (k.length() > 1 and k.begins_with("0")):
		return false
	for c: String in k:
		if c < "0" or c > "9":
			return false
	return true


static func _is_open(v: Variant, open: Array) -> bool:
	for o: Variant in open:
		if is_same(o, v):
			return true
	return false


## An object's name for `{"<obj>": ...}`: a step's kind (the TS constructor name), else its global class name, else
## Godot's class.
static func _object_name(o: Object) -> String:
	if o is Step:
		return (o as Step).kind
	var scr: Script = o.get_script()
	if scr != null and scr.get_global_name() != &"":
		return str(scr.get_global_name())
	return o.get_class()
