## New, no TS twin (docs/godot-port/README.md, section 6, tier 2; phases/05-green-zone-play.md, step E): the Godot side
## of the traces, `--runner=trace --greenzone|--story=X.Y [--inputs=<json>] [--steps=N] --out=<jsonl>`: one JSON line
## per fixed step in the format of scripts/godot/ts_trace.mjs, so scripts/godot/trace_diff.mjs can compare the two step
## by step (npm run godot:trace: scripts/godot/trace.sh runs both sides and the diff).
##
## Booted and stepped as ts_trace.mjs boots and steps the TS game: the run's storage emptied and SvRandom seeded with 1
## (Runner.before_boot, the harness's openStepped), the walk alone as the first scene (trace.sh passes --skip=game: main.gd opens it as the TS's
## ?skip=game: the flow's `play`, WalkFlow.play), the real-time loop stopped (Runner);
## then batches of TRACE_BATCH steps: before each step its input events (applied to the game's SvInput as the page's
## `__trace.apply`: `override` null or {x, y[, run, guard]}, `trigger`, `pushTap`), the step (`Sv.step(1)`: one logic step
## and one render), the step's line. At a batch's end the TS lets its asynchronous loads land (`settle`); Godot loads
## at once, so nothing happens there (a TS texture or sound arriving at a batch boundary that changes a decision is a
## difference to record: the phase file, step E).
##
## Phase 07, a sub-level: `--runner=trace --story=X.Y --auto=1 [--skill= --ending= --choice= --difficulty= --seed=
## --max=] [--steps=N] --out=<jsonl>` (trace.sh passes them), as ts_trace.mjs runs one as the playtest does: the page is
## opened at `?auto=1&skill=...` with no `story=` (the boot builds the title: main_game.gd does not play the trace's
## `--story` at boot), then the run's storage emptied (`localStorage.clear()`), `debugReset()`, `debugPlay(id)` (the
## story, StoryPlay until StoryFlow comes in 09); then the batches, and at each batch's end, after its lines, the
## playtest's time cap: the scene on top past `--max` seconds of its clock (420 by default) and not finished is given up
## (`debugSkipCurrent`). The run goes on into the next sub-level as the playtest's does (under the autopilot the
## sub-levels chain at a glitch's midpoint). `--story=UI` traces DEBUG > STORY UI's development sub-level
## (StoryPlay.debug_play): the Godot side alone (the TS's ids have no UI), the runner's proof while no chapter was
## ported (07); from 08 `--story=1.1` traces level 1 on both sides.
##
## A line: step, scene (the top scene's kind), draws (SvRandom.draws: the harness's `__harness.draws`), kind (null: no
## story step), gx, gy, time; a GameScene adds its debugState() fields unrounded and flattened as ts_trace.mjs's
## `greenZone` writes them (facing, playerState, health, stars, hunger, charges, progress, state, stats, treatsLeft,
## attack, pug, ambush, cats, balls). The continuous fields (gx, gy, time, health, hunger, progress, the stats' time) are
## written as "d:<16 hex digits>" bits, even when whole; every other field as plain JSON (JsJson: numbers as JS writes
## them). A StoryScene adds, in ts_trace.mjs's `story` order: kind (the running step's `kind`: "ResumeStep" for a step
## resumed after a cut-in, "Object" for the steps the TS makes as plain objects, null when none runs), sub (its
## sub-level's id), gx, gy (the player, null without a stage), time, meters, flags (this attempt's), metrics (restarts,
## caught, nerveBroken, ran, walkTime, miniTime), minis (as the playtest report writes them: the first "Game" taken out,
## "Boat:won"), finished, and while a walk runs (the WalkStep, or resumed; phase 08) walk (collected, time, nerve,
## thirst; read from the step's `w` by name: the walk is phase 08's). Any other top scene writes step, scene, draws, kind
## null and gx, gy, time null.
class_name TraceRunner
extends Runner

## ts_trace.mjs's batch (its BATCH: 10 s of game time per page call; Runner.BATCH is the harness's step batch).
const TRACE_BATCH: int = 600
## Steps when `--steps` is not given (ts_trace.mjs's default).
const DEFAULT_STEPS: int = 3600
## The playtest's time cap per sub-level (ts_trace.mjs's MAX_SUB_SECONDS, `--max`).
const DEFAULT_MAX_SECONDS: float = 420
## Every NaN as the canonical one, as ts_trace.mjs's `bits` writes it.
const NAN_BITS: String = "d:7ff8000000000000"


func run() -> bool:
	var story_mode: bool = args.story != ""
	if story_mode == args.greenzone:
		return fail("trace: give --story=X.Y or --greenzone")
	if args.out == "":
		return fail("trace: --out=<path of the .jsonl> is missing")
	var steps: int = DEFAULT_STEPS
	if args.steps != "":
		steps = args.steps.to_int()
		if steps < 1 or str(steps) != args.steps:
			return fail("trace: --steps=%s is not a whole number of steps, 1 or more" % args.steps)
	var events: Array = []
	if args.inputs != "":
		var text: String = FileAccess.get_file_as_string(args.inputs)
		if text == "":
			return fail("trace: cannot read --inputs=%s" % args.inputs)
		var parsed: Variant = JsJson.parse(text)
		if not parsed is Array:
			return fail("trace: --inputs must hold a JSON array of events")
		events = parsed
	var max_seconds: float = DEFAULT_MAX_SECONDS
	if story_mode:
		# `Number(argv.max ?? 420)` (JsJson.string_to_number: NaN never caps, as in the TS).
		var asked: Variant = args.param("max")
		if asked != null:
			max_seconds = JsJson.string_to_number(asked as String)
		if not _start_story():
			return false
	else:
		var top: SvScene = sv().call("top")
		if top == null or top.kind != "GameScene":
			return fail("trace: the walk is not the first scene (%s): main.gd starts it with --skip=game" % (top.kind if top != null else "none"))
	var out: FileAccess = FileAccess.open(args.out, FileAccess.WRITE)
	if out == null:
		return fail("trace: cannot write %s" % args.out)
	var input: SvInput = game.input
	var done: int = 0
	while done < steps:
		var n: int = mini(TRACE_BATCH, steps - done)
		for k: int in range(1, n + 1):
			var step_no: int = done + k
			for e: Variant in events:
				var ev: Dictionary = e
				if int(ev["step"]) == step_no:
					_apply(input, ev)
			sv().call("step", 1)
			out.store_line(JsJson.stringify(line(step_no)))
		# The playtest's time cap, at the batch's end.
		if story_mode:
			_time_cap(max_seconds)
		done += n
		# The TS's settle at the batch's end: Godot has nothing left to load.
		await tree_of().process_frame
	out.close()
	print("trace: %s, %d steps -> %s (%d draws)" % [args.story if story_mode else "greenzone", steps, args.out,
		SvRandom.draws])
	return true


## The story's start as ts_trace.mjs makes it (see the header): the sub-level among the story's ids (or UI), the
## autopilot on (`--auto=1`, the page's `?auto=1`), the storage emptied, a fresh campaign, the sub-level played.
func _start_story() -> bool:
	var story: StoryPlay = _story()
	if story == null:
		return fail("trace: no story (Sv.story: the full game's entry makes it)")
	var ids: Array[String] = StoryPlay.story_ids()
	if not ids.has(args.story) and args.story != StoryPlay.STORY_UI_ID:
		return fail("trace: no sub-level %s (%s)" % [args.story, " ".join(ids) if not ids.is_empty() else "none ported yet"])
	if story.autopilot == null:
		return fail("trace: a sub-level is traced under the autopilot: --auto=1 (trace.sh passes it)")
	Runner._clear_dir(Storage.dir)
	story.debug_reset()
	story.debug_play(args.story)
	return true


## The playtest's time cap: the story scene on top past `max_seconds` of its clock and not finished is given up
## (`debugSkipCurrent`: counted as skipped, the run goes on).
func _time_cap(max_seconds: float) -> void:
	var t: SvScene = sv().call("top")
	if not t is StoryScene:
		return
	var d: Dictionary = (t as StoryScene).debug_state()
	if float(d["time"]) > max_seconds and not d["finished"]:
		_story().debug_skip_current()


## The story (Sv.story: StoryPlay until StoryFlow comes in 09), or null.
func _story() -> StoryPlay:
	var s: Variant = sv().get("story") if sv() != null else null
	return s as StoryPlay if s is StoryPlay else null


## The page's `__trace.apply(e)`: the input event on the game's SvInput.
static func _apply(input: SvInput, e: Dictionary) -> void:
	if e.has("override"):
		var o: Variant = e["override"]
		if o == null:
			input.override = null
		else:
			var d: Dictionary = o
			var ov: SvInput.Override = SvInput.Override.new()
			ov.x = float(d["x"])
			ov.y = float(d["y"])
			if d.has("run"):
				ov.run = bool(d["run"])
			if d.has("guard"):
				ov.guard = bool(d["guard"])
			input.override = ov
	if e.has("trigger"):
		input.trigger(String(e["trigger"]))
	if e.has("pushTap"):
		var at: Array = e["pushTap"]
		input.push_tap(float(at[0]), float(at[1]))


## The page's `__trace.line(step)`.
func line(step_no: int) -> Dictionary:
	var s: SvScene = sv().call("top")
	var base: Dictionary = {"step": step_no, "scene": s.kind if s != null else null, "draws": SvRandom.draws}
	if s is StoryScene:
		return story_line(s as StoryScene, base)
	if s is GameScene:
		return green_zone(s as GameScene, base)
	base["kind"] = null
	base["gx"] = null
	base["gy"] = null
	base["time"] = null
	return base


## ts_trace.mjs's `greenZone(s, base)`: its debugState() unrounded and flattened, in the same key order.
static func green_zone(s: GameScene, base: Dictionary) -> Dictionary:
	var st: Scoring.LevelStats = s.rules.stats
	var stats: Dictionary = {}
	var entries: Dictionary = st.entries()
	for k: String in entries:
		stats[k] = JsNumber.bits(float(entries[k])) if k == "time" else entries[k]
	var line_out: Dictionary = base.duplicate()
	line_out["kind"] = null
	line_out["gx"] = JsNumber.bits(s.player.gx)
	line_out["gy"] = JsNumber.bits(s.player.gy)
	line_out["time"] = JsNumber.bits(st.time)
	line_out["facing"] = s.player.facing
	line_out["playerState"] = s.player.state
	line_out["health"] = JsNumber.bits(s.map.health())
	line_out["stars"] = s.rules.stars
	line_out["hunger"] = JsNumber.bits(s.rules.hunger.value)
	line_out["charges"] = s.rules.bladder.charges
	line_out["progress"] = JsNumber.bits(s.map.progress_at(s.player.gx, s.player.gy))
	line_out["state"] = s.rules.state
	line_out["stats"] = stats
	line_out["treatsLeft"] = s.rules.treats.size()
	line_out["attack"] = s.threats.director.state
	var pug: Critters.Bagnaskiz = s.threats.pug
	line_out["pug"] = {"state": pug.state, "hits": pug.hits} if pug != null else null
	line_out["ambush"] = s.ambush.director.phase if s.ambush != null else null
	line_out["cats"] = s.threats.cats.size()
	line_out["balls"] = s.threats.balls.size()
	return line_out


## ts_trace.mjs's `story(s, base)`: the story scene's fields, in the same key order (see the header).
static func story_line(s: StoryScene, base: Dictionary) -> Dictionary:
	var p: Zampano = s.world.player if s.world != null else null
	var m: Dictionary = s.metrics
	var inner: Step = s.current
	while inner != null and inner.kind == "ResumeStep":
		inner = (inner as Step.ResumeStep).inner
	var line_out: Dictionary = base.duplicate()
	line_out["kind"] = s.current.kind if s.current != null else null
	line_out["sub"] = s.sub.id
	line_out["gx"] = TraceRunner.bits(p.gx) if p != null else null
	line_out["gy"] = TraceRunner.bits(p.gy) if p != null else null
	line_out["time"] = TraceRunner.bits(s.time)
	line_out["meters"] = (s.state["meters"] as Dictionary).duplicate()
	line_out["flags"] = (s.state["flags"] as Dictionary).duplicate()
	line_out["metrics"] = {"restarts": m["restarts"], "caught": m["caught"], "nerveBroken": m["nerveBroken"],
		"ran": m["ran"], "walkTime": TraceRunner.bits(float(m["walkTime"])),
		"miniTime": TraceRunner.bits(float(m["miniTime"]))}
	var minis: Array = []
	for x: Variant in m["minis"]:
		minis.append(TraceRunner.without_first(str(x), "Game"))
	line_out["minis"] = minis
	line_out["finished"] = s.debug_state()["finished"]
	if inner != null and inner.kind == "WalkStep" and inner.get("w") != null:
		var w: Object = inner.get("w")
		line_out["walk"] = {"collected": w.get("collected"), "time": TraceRunner.bits(float(w.get("time"))),
			"nerve": TraceRunner.bits(float(w.get("nerve"))), "thirst": TraceRunner.bits(float(w.get("thirst")))}
	return line_out


## ts_trace.mjs's `bits(x)`: "d:<16 hex digits>", every NaN the canonical one.
static func bits(x: float) -> String:
	return NAN_BITS if is_nan(x) else JsNumber.bits(x)


## JS's `text.replace(what, "")` with a string pattern: the first occurrence alone taken out.
static func without_first(text: String, what: String) -> String:
	var at: int = text.find(what)
	return text if at < 0 else text.substr(0, at) + text.substr(at + what.length())
