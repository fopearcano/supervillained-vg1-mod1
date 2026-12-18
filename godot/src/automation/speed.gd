## New, no TS twin (docs/godot-port/phases/13-level-7.md, step D): the story's speed runner, `--runner=speed
## --story=X.Y --auto=1 [--skill= --ending= --choice= --difficulty= --seed= --max=] [--steps=N]`: the sub-level started
## as the trace runner starts it (TraceRunner: the storage emptied, a fresh campaign, the autopilot, `debugPlay`, the
## playtest's time cap at every TRACE_BATCH steps; the run goes on into the next sub-levels as the playtest's does),
## then N steps, one logic step and one frame per frame of the tree (as the walk runner, automation/walk.gd), timing:
## - per logic step, `Game._step` (the input, the scene stack: the story's step, the autopilot, the walk, the actors,
##   the World's step, the HUD's update);
## - per frame, `Game._frame` (the scenes' render: the World's sync, cull and painter's sort, the HUD, the controls);
## - the whole frame of the tree (wall time from one frame to the next: with a renderer, Godot drawing it too).
## Mean, 95th percentile and worst per sub-level and for the run (the first frame of each stage apart: its build is
## the scene's, timed with the step that staged it), and the steps whose logic plus frame passed SLOW_MS (the phase's
## limit), with their sub-level. The output is the measure only: the run plays exactly as the trace's (the same draws),
## so a speed-up can be checked against the traces. Headless, or under Xvfb as the walk runner (its header).
class_name SpeedRunner
extends TraceRunner

## A step whose logic plus frame passes this (ms) is listed (the phase's limit: a city frame under 8 ms).
const SLOW_MS: float = 8.0


func run() -> bool:
	if args.story == "":
		return fail("speed: give --story=X.Y")
	var steps: int = DEFAULT_STEPS
	if args.steps != "":
		steps = args.steps.to_int()
		if steps < 1 or str(steps) != args.steps:
			return fail("speed: --steps=%s is not a whole number above 0" % args.steps)
	var max_seconds: float = DEFAULT_MAX_SECONDS
	var asked: Variant = args.param("max")
	if asked != null:
		max_seconds = JsJson.string_to_number(asked as String)
	if not _start_story():
		return false
	var tree: SceneTree = Runner.tree_of()
	var dt: float = Config.LOOP.STEP
	# Per sub-level: [logic usec], [frame usec], [whole usec], the slow steps.
	var order: Array[String] = []
	var logic: Dictionary = {}
	var frame: Dictionary = {}
	var whole: Dictionary = {}
	var slow: PackedStringArray = PackedStringArray()
	var all_logic: PackedInt64Array = PackedInt64Array()
	var all_frame: PackedInt64Array = PackedInt64Array()
	var all_whole: PackedInt64Array = PackedInt64Array()
	var last_stage: Variant = null
	await tree.process_frame
	var last: int = Time.get_ticks_usec()
	for k: int in range(1, steps + 1):
		var t0: int = Time.get_ticks_usec()
		game._step(dt)
		var t1: int = Time.get_ticks_usec()
		game._frame(1.0, dt)
		var t2: int = Time.get_ticks_usec()
		var top: SvScene = sv().call("top")
		var sub: String = "-"
		var stage: Variant = null
		if top is StoryScene:
			var d: Dictionary = (top as StoryScene).debug_state()
			sub = str(d.get("sub", "-")) if d.get("sub") != null else "-"
			stage = (top as StoryScene).world
		if not logic.has(sub):
			order.append(sub)
			logic[sub] = PackedInt64Array()
			frame[sub] = PackedInt64Array()
			whole[sub] = PackedInt64Array()
		# A new stage's first frame is its build's (the apron's cover, every chunk drawn once): apart.
		var first: bool = stage != null and not is_same(stage, last_stage)
		last_stage = stage
		# (Packed arrays are values: each one taken out, appended to and put back.)
		if not first:
			var lg: PackedInt64Array = logic[sub]
			lg.append(t1 - t0)
			logic[sub] = lg
			var fr: PackedInt64Array = frame[sub]
			fr.append(t2 - t1)
			frame[sub] = fr
			all_logic.append(t1 - t0)
			all_frame.append(t2 - t1)
			if t2 - t0 > SLOW_MS * 1000.0:
				slow.append("%d %s %s (%.1f + %.1f ms)" % [k, sub, _step_kind(top), (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
		else:
			slow.append("%d %s first frame of a stage (%.1f + %.1f ms, not counted)" % [k, sub, (t1 - t0) / 1000.0,
				(t2 - t1) / 1000.0])
		if k % TRACE_BATCH == 0:
			_time_cap(max_seconds)
		await tree.process_frame
		var now: int = Time.get_ticks_usec()
		if not first:
			var wh: PackedInt64Array = whole[sub]
			wh.append(now - last)
			whole[sub] = wh
			all_whole.append(now - last)
		last = now
	print("speed %s: %d steps, view %sx%s, bank %s, world %s, %s" % [args.story, steps, JsNumber.to_str(game.width),
		JsNumber.to_str(game.height), EnvironmentArt.environment_art_bank(), game.world_look, DisplayServer.get_name()])
	for sub: String in order:
		var n: int = (logic[sub] as PackedInt64Array).size()
		print("  %s (%d steps): logic %s | frame %s | whole %s" % [sub, n, WalkRunner.summary(logic[sub]),
			WalkRunner.summary(frame[sub]), WalkRunner.summary(whole[sub])])
	print("  all: logic %s | frame %s | whole %s" % [WalkRunner.summary(all_logic), WalkRunner.summary(all_frame),
		WalkRunner.summary(all_whole)])
	var counted: int = 0
	for s: String in Array(slow):
		if not s.ends_with("not counted)"):
			counted += 1
	print("  steps over %.0f ms (logic + frame): %d of %d%s" % [SLOW_MS, counted, all_logic.size(),
		(":\n    " + "\n    ".join(slow.slice(0, 40))) if not slow.is_empty() else ""])
	print("  draws %d" % SvRandom.draws)
	var missing: PackedStringArray = Textures.textures.missing()
	check(missing.is_empty(), "no texture missing (%s)" % (", ".join(missing) if not missing.is_empty() else "none"))
	return true


## The running story step's kind on top (the trace's `kind`), or the top scene's kind.
func _step_kind(top: SvScene) -> String:
	if top is StoryScene:
		var d: Dictionary = (top as StoryScene).debug_state()
		return "%s/%s" % [top.kind, str(d.get("step", "-"))]
	return top.kind if top != null else "-"
