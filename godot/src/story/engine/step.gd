## Port of src/story/engine/step.ts
## One beat of a sub-level script: a dialogue line, a choice, a card, a walk objective, a
## mini-game... Steps run one after another inside a StoryScene.
##
## (The TS interface Step is this base class (docs/godot-port design note of phase 07, section 3): its optional methods
## (`stop?`, `settle?`, `resume?`, `resize?`, `pilot?`) are no-ops here, which is what calling an absent optional method
## (`step.stop?.(ctx)`) does in the TS; `update` returns "running" or "done" (the TS StepStatus), "done" in the base. A
## step overrides the methods it has. `kind` is the TS class name (godot/CLAUDE.md, rule 13: the traces and the reports
## read it where the TS read `constructor.name`): "Object" for a step the TS builds as an object literal (call, fx,
## wait, branch, stage...), the default here; a class sets its own (`SayStep`, `CardStep`, `ResumeStep`...). `play` is
## "walk", "mini" or "" (the TS undefined); it reads `_play_kind()`, which ResumeStep overrides (the TS getter reading
## its inner step's). The TS class ResumeStep is the inner class `Step.ResumeStep`.)
class_name Step
extends RefCounted

## The TS class name of the step ("Object" for an object literal of the TS).
var kind: String = "Object"

## Gameplay: a walk or a mini-game ("walk" | "mini"). Its seconds count as the scene's action time (the playtest
## report's walk and mini-game columns); lines, cards and waits leave it unset ("").
var play: String:
	get:
		return _play_kind()
	set(v):
		_play = v
var _play: String = ""


## What `play` reads (ResumeStep: its inner step's).
func _play_kind() -> String:
	return _play


func start(_ctx: StoryScene) -> void:
	pass


## "running" or "done" (the TS StepStatus).
func update(_dt: float, _ctx: StoryScene) -> String:
	return "done"


## Called when the step ends (or the scene is torn down while it runs).
func stop(_ctx: StoryScene) -> void:
	pass


## The scene is committed as it stands (SKIP SCENE: StoryScene.settle), before it is torn down:
## what the step holds back for later is applied now (a mini-game's result, held through its end
## on the board).
func settle(_ctx: StoryScene) -> void:
	pass


## Called when the step resumes after an interruption (see StoryScene.interrupt).
func resume(_ctx: StoryScene) -> void:
	pass


## The screen changed size while the step runs (the phone turned: OPTIONS > LANDSCAPE), maybe
## under the pause, where the step is not updated: a mini-game lays its board out again.
func resize(_w: float, _h: float, _ctx: StoryScene) -> void:
	pass


## Automated playtests: play this step through the inputs (see story/pilot/autopilot.gd).
func pilot(_dt: float, _ctx: StoryScene, _p: Autopilot) -> void:
	pass


## Wraps a suspended step so it continues after the interrupting steps. A step interrupted again
## while it resumes is wrapped once, not twice: a wrapper around a wrapper would not pass `resume`
## on, and the walk's controls (joystick, buttons) would stay off after the second card or line of
## the same walk (2.3: the second pickup).
class ResumeStep extends Step:
	## The suspended step itself (never another ResumeStep). (readonly)
	var inner: Step

	func _init(p_inner: Step) -> void:
		kind = "ResumeStep"
		inner = (p_inner as ResumeStep).inner if p_inner is ResumeStep else p_inner

	func start(ctx: StoryScene) -> void:
		inner.resume(ctx)

	func resume(ctx: StoryScene) -> void:
		inner.resume(ctx)

	func update(dt: float, ctx: StoryScene) -> String:
		return inner.update(dt, ctx)

	func stop(ctx: StoryScene) -> void:
		inner.stop(ctx)

	func settle(ctx: StoryScene) -> void:
		inner.settle(ctx)

	func resize(w: float, h: float, ctx: StoryScene) -> void:
		inner.resize(w, h, ctx)

	func pilot(dt: float, ctx: StoryScene, p: Autopilot) -> void:
		inner.pilot(dt, ctx, p)

	func _play_kind() -> String:
		return inner.play
