extends TestCase
## Port of tests/resumeStep.test.ts: Step.ResumeStep (godot/src/story/engine/step.gd) over a step that counts how often
## it was resumed; the scene is never read (the TS's `{} as StoryScene`: null here).


## A step that counts how often it was resumed.
class Counting extends Step:
	var resumed: int = 0

	func update(_dt: float, _ctx: StoryScene) -> String:
		return "running"

	func resume(_ctx: StoryScene) -> void:
		resumed += 1


## Godot-only: a step writing down every call it gets.
class Recording extends Step:
	var calls: Array = []

	func start(_ctx: StoryScene) -> void:
		calls.append("start")

	func update(dt: float, _ctx: StoryScene) -> String:
		calls.append(["update", dt])
		return "running"

	func stop(_ctx: StoryScene) -> void:
		calls.append("stop")

	func settle(_ctx: StoryScene) -> void:
		calls.append("settle")

	func resume(_ctx: StoryScene) -> void:
		calls.append("resume")

	func resize(w: float, h: float, _ctx: StoryScene) -> void:
		calls.append(["resize", w, h])

	func pilot(dt: float, _ctx: StoryScene, p: Autopilot) -> void:
		calls.append(["pilot", dt, p != null])


const CTX: StoryScene = null


func test_resumes_the_suspended_step_when_it_starts() -> void:
	var walk: Counting = Counting.new()
	Step.ResumeStep.new(walk).start(CTX)
	check_eq(walk.resumed, 1)


func test_a_step_interrupted_twice_still_resumes_the_controls_come_back() -> void:
	var walk: Counting = Counting.new()
	var once: Step.ResumeStep = Step.ResumeStep.new(walk)
	once.start(CTX)
	# The second card interrupts while the walk runs inside its ResumeStep.
	var twice: Step.ResumeStep = Step.ResumeStep.new(once)
	check(twice.inner == walk, "a wrapper around a wrapper wraps the step itself")
	twice.start(CTX)
	var thrice: Step.ResumeStep = Step.ResumeStep.new(twice)
	thrice.start(CTX)
	check_eq(walk.resumed, 3)


func test_passes_resume_on_should_a_wrapper_ever_be_resumed_itself() -> void:
	var walk: Counting = Counting.new()
	Step.ResumeStep.new(walk).resume(CTX)
	check_eq(walk.resumed, 1)


## Godot-only: the wrapper's kind, its `play` (the inner step's, read each time), and the calls it passes on.
func test_the_wrapper_reads_the_inner_steps_play_and_passes_every_call_on() -> void:
	var walk: Counting = Counting.new()
	walk.play = "walk"
	var r: Step.ResumeStep = Step.ResumeStep.new(walk)
	check_eq(r.kind, "ResumeStep")
	check_eq(walk.kind, "Object", "a step's kind is the TS object literal's by default")
	check_eq(r.play, "walk")
	walk.play = "mini"
	check_eq(r.play, "mini")
	check_eq(Step.ResumeStep.new(Counting.new()).play, "", "no play: the TS undefined")
	check_eq(r.update(1.0 / 60.0, CTX), "running")
	check_eq(Step.new().update(1.0 / 60.0, CTX), "done", "the base step is done at once")


## Godot-only: every call of the wrapper reaches the step it wraps (its start is the step's resume, never its start).
func test_the_wrapper_passes_each_call_on_to_the_step() -> void:
	var step: Recording = Recording.new()
	var r: Step.ResumeStep = Step.ResumeStep.new(Step.ResumeStep.new(step))
	var p: Autopilot = Autopilot.new()
	r.start(CTX)
	r.resume(CTX)
	check_eq(r.update(0.5, CTX), "running")
	r.pilot(0.25, CTX, p)
	r.resize(480, 220, CTX)
	r.settle(CTX)
	r.stop(CTX)
	check_eq(step.calls, ["resume", "resume", ["update", 0.5], ["pilot", 0.25, true], ["resize", 480.0, 220.0], "settle", "stop"])
