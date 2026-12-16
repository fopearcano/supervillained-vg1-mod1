## New, no TS twin (docs/godot-port/README.md, section 6, tier 2; phases/05-green-zone-play.md, step E): the Godot side
## of the traces, `--runner=trace --greenzone [--inputs=<json>] [--steps=N] --out=<jsonl>`: one JSON line per fixed step
## in the format of scripts/godot/ts_trace.mjs, so scripts/godot/trace_diff.mjs can compare the two step by step
## (npm run godot:trace: scripts/godot/trace.sh runs both sides and the diff).
##
## Booted and stepped as ts_trace.mjs boots and steps the TS game: the run's storage emptied and SvRandom seeded with 1
## (Runner.before_boot, the harness's openStepped), the walk alone as the first scene (trace.sh passes --skip=game: main.gd opens it as the TS's
## ?skip=game: GameScene.play_alone, standing for WalkFlow.play until phase 06), the real-time loop stopped (Runner);
## then batches of TRACE_BATCH steps: before each step its input events (applied to the game's SvInput as the page's
## `__trace.apply`: `override` null or {x, y[, run, guard]}, `trigger`, `pushTap`), the step (`Sv.step(1)`: one logic step
## and one render), the step's line. At a batch's end the TS lets its asynchronous loads land (`settle`); Godot loads
## at once, so nothing happens there (a TS texture or sound arriving at a batch boundary that changes a decision is a
## difference to record: the phase file, step E). Story traces (`--story=X.Y`) come with phase 07.
##
## A line: step, scene (the top scene's kind), draws (SvRandom.draws: the harness's `__harness.draws`), kind (null: no
## story step), gx, gy, time; a GameScene adds its debugState() fields unrounded and flattened as ts_trace.mjs's
## `greenZone` writes them (facing, playerState, health, stars, hunger, charges, progress, state, stats, treatsLeft,
## attack, pug, ambush, cats, balls). The continuous fields (gx, gy, time, health, hunger, progress, the stats' time) are
## written as "d:<16 hex digits>" bits, even when whole; every other field as plain JSON (JsJson: numbers as JS writes
## them). Any other top scene writes step, scene, draws, kind null and gx, gy, time null.
class_name TraceRunner
extends Runner

## ts_trace.mjs's batch (its BATCH: 10 s of game time per page call; Runner.BATCH is the harness's step batch).
const TRACE_BATCH: int = 600
## Steps when `--steps` is not given (ts_trace.mjs's default).
const DEFAULT_STEPS: int = 3600


func run() -> bool:
	if args.story != "":
		return fail("trace: the story's traces come with phase 07 (--story=%s)" % args.story)
	if not args.greenzone:
		return fail("trace: give --greenzone")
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
		done += n
		# The TS's settle at the batch's end: Godot has nothing left to load.
		await tree_of().process_frame
	out.close()
	print("trace: greenzone, %d steps -> %s (%d draws)" % [steps, args.out, SvRandom.draws])
	return true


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
