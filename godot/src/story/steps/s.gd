## New, no TS twin (docs/godot-port/FILES.md, "New files with no TS twin"): the script vocabulary in one place, what the
## TS chapters import from story/steps/* (and later story/walk, story/minigames, story/band) as free functions. Every
## step factory is a static function of the same name and parameters, with the TS's defaults, calling its port: `say`,
## `prof`, `ask` (story/steps/dialogue.gd), `card` (card.gd), `call_fn` (the TS `call`: every Object has `call`), `fx`,
## `wait`, `branch`, `objective` (control.gd), `sound`, `shake`, `flash` (effects.gd), `stage`, `actor`, `behave`,
## `remove`, `move`, `move_async`, `face`, `skin`, `emote` (stage.gd), `carry`, `drop_carried` (carry.gd). `walk`
## (phase 08), `mini` (phase 10) and the band's (phase 11) come with their modules, written the same way. The TS shapes
## are those of the ported modules: an Option, an Effects, a CardOptions, StageOptions, a Behavior and a stage's actors
## are Dictionaries with the TS's keys; a Point a SvProjection.Vec2 (a TS `string | Point` a Variant); a step list an
## Array[Step]; a TS function argument a Callable taking the same parameters. An optional TS parameter with no default
## is a Variant null for the TS's undefined (`actor`'s `behavior` and `face_dir`). The chapters (phase 08 on) make
## their steps through these, never through the modules; what a script calls at run time inside a `call_fn` (the TS's
## putOnHeadGear, takeOffHeadGear, setCarried...) is no factory and stays on its module (HeadGearSteps, CarrySteps).
## The skeleton test's recording mode (phase 07, step F) records each call here.
## `class_name S` (the phase's plan: `S.say(...)`): the four locals that were named `S` (core/assets/build.gd's twice, the
## TS's `const S = SPRITES`, now `SPR`; tests/unit/test_green_zone_edition.gd's, now `SPR`; test_visor_slit.gd's and
## test_showcase.gd's consts, now `SLIT` and `SHOW`) were renamed, since shadowed_global_identifier is an error here.
class_name S
extends RefCounted


# ------------------------------------------------------------------ dialogue (story/steps/dialogue.gd)

## A dialogue line. `remembered`: the one line per scene that makes no sense (goes in the book).
## (`opts`: {"remembered"?: bool, "fx"?: Effects}.)
static func say(speaker: String, text: String, opts: Dictionary = {}) -> Step:
	return DialogueSteps.say(speaker, text, opts)


## The Professor, "a voice in the sky that comments in lecture asides".
static func prof(text: String) -> Step:
	return DialogueSteps.prof(text)


## A choice: the speaker's prompt, then the options (Zampanò says the picked one). (`options`: Option Dictionaries.)
static func ask(speaker: String, prompt: String, options: Array) -> Step:
	return DialogueSteps.ask(speaker, prompt, options)


# ------------------------------------------------------------------ cards (story/steps/card.gd)

## Big centered text. Without `seconds` it waits for a tap; with it, it closes by itself, after
## the time it takes to read it if that is longer. (`opts`: CardOptions.)
static func card(big: String, small: String = "", opts: Dictionary = {}) -> Step:
	return CardSteps.card(big, small, opts)


# ------------------------------------------------------------------ control (story/steps/control.gd)

## Runs a function once and moves on (the TS `call`). (`fn`: (ctx: StoryScene) -> void.)
static func call_fn(fn: Callable) -> Step:
	return ControlSteps.call_fn(fn)


## Applies campaign effects (meters, book, flags, unlocks).
static func fx(effects: Dictionary) -> Step:
	return ControlSteps.fx(effects)


static func wait(seconds: float) -> Step:
	return ControlSteps.wait(seconds)


## Runs one of two step lists depending on the campaign state (decided when reached). (`cond`: (s: Dictionary) ->
## bool.)
static func branch(cond: Callable, yes: Array[Step], no: Array[Step] = []) -> Step:
	return ControlSteps.branch(cond, yes, no)


## Objective text in the HUD.
static func objective(text: String) -> Step:
	return ControlSteps.objective(text)


# ------------------------------------------------------------------ effects (story/steps/effects.gd)

static func sound(sound_name: String) -> Step:
	return EffectSteps.sound(sound_name)


static func shake(amount: float = 4) -> Step:
	return EffectSteps.shake(amount)


static func flash(color: float = 0xffffff) -> Step:
	return EffectSteps.flash(color)


# ------------------------------------------------------------------ the stage (story/steps/stage.gd)

## Builds the stage (map) and places actors. (`actors`: {"name", "who", "at", "face"?, "behavior"?} Dictionaries;
## `opts`: StageOptions.)
static func stage(map: String, actors: Array = [], opts: Dictionary = {}) -> Step:
	return StageSteps.stage(map, actors, opts)


static func actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face_dir: Variant = null) -> Step:
	return StageSteps.actor(actor_name, who, at, behavior, face_dir)


static func behave(actor_name: String, behavior: Dictionary) -> Step:
	return StageSteps.behave(actor_name, behavior)


static func remove(actor_name: String) -> Step:
	return StageSteps.remove(actor_name)


## Moves an actor (or Zampanò with name 'zampano') to a marker and waits until it arrives.
static func move(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	return StageSteps.move(actor_name, to, speed, run)


## Moves without waiting (fire and forget).
static func move_async(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	return StageSteps.move_async(actor_name, to, speed, run)


static func face(actor_name: String, dir: String) -> Step:
	return StageSteps.face(actor_name, dir)


## Changes the controller's dog skin. This does not author a new playable campaign section.
static func skin(key: String) -> Step:
	return StageSteps.skin(key)


## (`anim`: "bark" or "hurt".)
static func emote(actor_name: String, anim: String = "bark") -> Step:
	return StageSteps.emote(actor_name, anim)


# ------------------------------------------------------------------ carrying (story/steps/carry.gd)

## He picks it up: the label shows above him until `drop_carried()` (or the stage changes).
static func carry(text: String) -> Step:
	return CarrySteps.carry(text)


static func drop_carried() -> Step:
	return CarrySteps.drop_carried()
