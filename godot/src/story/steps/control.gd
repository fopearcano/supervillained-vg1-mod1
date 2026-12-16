## Port of src/story/steps/control.ts
## Script vocabulary: plain calls, effects on the campaign, waits, branches and objectives.
##
## (A module of step factories: `class_name ControlSteps`, its functions static; the scripts reach them through s.gd
## (S). The steps the TS builds as object literals are the inner classes `CallStep` and `WaitStep`, of
## kind "Object" (Step's default: docs/godot-port design note of phase 07, section 3); `wait`'s `let t`, which its
## start and update share, is the WaitStep's member `t` (godot/CLAUDE.md, rule 7). Renamed: `call` is `call_fn` (every
## Object has `call`; the skeleton records it as "call"). An Effects and the campaign state are Dictionaries with the
## TS's keys; a TS function argument is a Callable taking the same parameters (`fn`: (ctx: StoryScene) -> void, `cond`:
## (s: Dictionary) -> bool); a step list is an Array[Step].)
class_name ControlSteps
extends RefCounted


## `call`'s object literal: runs `fn` once at its start, done at its first update.
class CallStep extends Step:
	var fn: Callable

	func _init(p_fn: Callable) -> void:
		fn = p_fn

	func start(ctx: StoryScene) -> void:
		fn.call(ctx)

	func update(_dt: float, _ctx: StoryScene) -> String:
		return "done"


## `wait`'s object literal: done once `seconds` have gone by since its start.
class WaitStep extends Step:
	var seconds: float
	## The TS closure's `let t`.
	var t: float = 0.0

	func _init(p_seconds: float) -> void:
		seconds = p_seconds

	func start(_ctx: StoryScene) -> void:
		t = 0.0

	func update(dt: float, _ctx: StoryScene) -> String:
		t += dt
		return "done" if t >= seconds else "running"


## Runs a function once and moves on.
static func call_fn(fn: Callable) -> Step:
	return CallStep.new(fn)


## Applies campaign effects (meters, book, flags, unlocks).
static func fx(effects: Dictionary) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.apply(effects))


static func wait(seconds: float) -> Step:
	return WaitStep.new(seconds)


## Runs one of two step lists depending on the campaign state (decided when reached).
static func branch(cond: Callable, yes: Array[Step], no: Array[Step] = []) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.insert(yes if cond.call(ctx.state) else no))


## Objective text in the HUD.
static func objective(text: String) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.hud.set_objective(text))
