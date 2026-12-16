## Port of tests/tipQueue.test.ts
extends TestCase
## TipQueue (godot/src/systems/green_zone/tip_queue.gd): every it() of "the Green Zone tips queue (one at a time, in
## order, never during the attack)" as a test_* method, then the fixture `hide_spot/tips` of
## scripts/godot/dump/hide_spot.dump.ts: the TS queue stepped by a script for seven [show, gap] (pushes, holds, dt of
## 1/60, 0, the DONE boundary and long steps; a pushed "" in the fourth), replayed here step by step: the tip shown
## (null or the text: a "" tip is not null), pending, and the private countdowns `left` and `gapLeft` exactly (only
## + and - make them).

const DT: float = 1.0 / 60.0
## toBeCloseTo(x, 1): |got - x| < 10^-1 / 2.
const CLOSE_1: float = 0.05

## Runs the queue for `seconds` (held while `held(t)`, never when `held` is empty), returning the spans each tip was
## shown ({"text", "from", "to"}).
func _run(q: TipQueue, seconds: float, held: Callable = Callable(), t0: float = 0.0) -> Array[Dictionary]:
	var spans: Array[Dictionary] = []
	var last: Variant = null
	var n: int = int(JsMath.round(seconds / DT))
	for k: int in n:
		var t: float = t0 + k * DT
		var h: bool = held.call(t) if held.is_valid() else false
		var shown: Variant = q.update(DT, h)
		if shown != null and shown == last:
			spans[spans.size() - 1]["to"] = t + DT
		elif shown != null:
			spans.push_back({"text": shown, "from": t, "to": t + DT})
		last = shown
	return spans

## `+(s.to - s.from).toFixed(3)`.
func _secs(s: Dictionary) -> float:
	return JsNumber.parse_decimal(JsMath.to_fixed(float(s["to"]) - float(s["from"]), 3))

func _texts(spans: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in spans:
		out.push_back(s["text"])
	return out

func _close(got: float, want: float, msg: String) -> void:
	check(absf(got - want) < CLOSE_1, "%s: %s close to %s" % [msg, got, want])

func test_shows_one_tip_for_its_time_then_nothing() -> void:
	var q: TipQueue = TipQueue.new(3.0, 0.25)
	q.push("POOP IN A BUSH!")
	var spans: Array[Dictionary] = _run(q, 6.0)
	check_eq(_texts(spans), ["POOP IN A BUSH!"] as Array[String])
	if spans.size() > 0:
		_close(_secs(spans[0]), 3.0, "its time")
	check_eq(q.pending, 0)

func test_keeps_a_tip_that_comes_while_another_shows_for_after_it_a_gap_apart() -> void:
	var q: TipQueue = TipQueue.new(3.0, 0.25)
	q.push("POOP IN A BUSH!")
	var first: Array[Dictionary] = _run(q, 1.0)
	q.push("PEE (SPACE) TO CLEAN IT!")
	var rest: Array[Dictionary] = _run(q, 8.0, func(_t: float) -> bool: return false, 1.0)
	var spans: Array[Dictionary] = first.duplicate()
	spans.append_array(rest)
	# The first span continues across the two runs.
	check_eq(spans[0]["text"], "POOP IN A BUSH!")
	# (The TS reads rest[0] and rest[1] without checking the count: only a guard here.)
	check(rest.size() >= 2, "at least two spans after the first second (%d)" % rest.size())
	if rest.size() < 2:
		return
	check_eq(rest[0]["text"], "POOP IN A BUSH!")
	_close(float(rest[0]["to"]), 3.0, "the first ends at 3 s")
	check_eq(rest[1]["text"], "PEE (SPACE) TO CLEAN IT!")
	_close(_secs(rest[1]), 3.0, "the second's time")
	_close(float(rest[1]["from"]) - float(rest[0]["to"]), 0.25, "the gap")

func test_shows_four_tips_that_come_together_in_the_order_they_came_each_for_its_whole_time() -> void:
	var q: TipQueue = TipQueue.new(Config.FX.TIP_TIME, Config.FX.TIP_GAP)
	var tips: Array[String] = ["PEE TO CLEAN IT!", "POOP IN A BUSH!", "DRINK TO REFILL PEE!", "EAT TREATS!"]
	for t: String in tips:
		q.push(t)
	var spans: Array[Dictionary] = _run(q, 4.0 * (Config.FX.TIP_TIME + Config.FX.TIP_GAP) + 1.0)
	check_eq(_texts(spans), tips)
	for s: Dictionary in spans:
		_close(_secs(s), Config.FX.TIP_TIME, s["text"])

func test_holds_a_tip_that_comes_during_the_attack_until_the_attack_and_zone_saved_is_over() -> void:
	var q: TipQueue = TipQueue.new(3.0, 0.25)
	var held: Callable = func(t: float) -> bool: return t < 5
	_run(q, 1.0, held)
	q.push("DRINK TO REFILL PEE!")
	var spans: Array[Dictionary] = _run(q, 9.0, held, 1.0)
	check_eq(spans.size(), 1)
	if spans.size() != 1:
		return
	check(float(spans[0]["from"]) >= 5 - 1e-9, "from %s >= 5" % spans[0]["from"])
	_close(_secs(spans[0]), 3.0, "its time")

func test_shows_a_tip_the_attack_cut_short_again_whole_after_it() -> void:
	var q: TipQueue = TipQueue.new(3.0, 0.25)
	q.push("PEE TO CLEAN IT!")
	var held: Callable = func(t: float) -> bool: return t >= 1 and t < 4
	var spans: Array[Dictionary] = _run(q, 9.0, held)
	check_eq(_texts(spans), ["PEE TO CLEAN IT!", "PEE TO CLEAN IT!"] as Array[String])
	if spans.size() != 2:
		return
	_close(_secs(spans[0]), 1.0, "cut short")
	_close(float(spans[1]["from"]), 4.0, "again at 4 s")
	_close(_secs(spans[1]), 3.0, "whole")

func test_shows_nothing_and_spends_nothing_while_held() -> void:
	var q: TipQueue = TipQueue.new(3.0, 0.25)
	q.push("EAT TREATS!")
	check_eq(_run(q, 30.0, func(_t: float) -> bool: return true), [] as Array[Dictionary])
	check_eq(q.pending, 1)

# Once BACKLOG 1b.1 (DECISIONS.md, the open bugs fixed). The scene (core/flow/green_zone/green_zone_scene.gd `tip`)
# counts a one-time tip as given when it queues it, and remembers that only for the walk: its set and the banner's
# queue belong to the GameScene, and every walk (the title's park, PLAY, RETRY, RESTART) is a new GameScene
# (walk_flow.gd `new_game_scene`); nothing is saved. Reaching the exit stops the threats, so an attack on at the exit
# never sends attackEnd: the banner holds its line to the end of the walk.
func test_never_shows_a_tip_queued_during_an_attack_that_lasts_to_the_exit_and_never_spends_it_either() -> void:
	var q: TipQueue = TipQueue.new(Config.FX.TIP_TIME, Config.FX.TIP_GAP)
	var walk_ends: float = 20.0
	# The attack from 2 s to the end of the walk; the tip comes at 5 s.
	var held: Callable = func(t: float) -> bool: return t >= 2
	_run(q, 5.0, held)
	q.push("PEE TO CLEAN IT!")
	check_eq(_run(q, walk_ends - 5, held, 5.0), [] as Array[Dictionary])
	check_eq(q.pending, 1)
	# The next walk is a new scene, with a new queue and none of its tips given yet: the tip is
	# queued again when its moment comes, and shows whole.
	var next: TipQueue = TipQueue.new(Config.FX.TIP_TIME, Config.FX.TIP_GAP)
	next.push("PEE TO CLEAN IT!")
	var spans: Array[Dictionary] = _run(next, Config.FX.TIP_TIME + 1.0)
	check_eq(_texts(spans), ["PEE TO CLEAN IT!"] as Array[String])
	if spans.size() > 0:
		_close(_secs(spans[0]), Config.FX.TIP_TIME, "whole")

# --- Not in the TS test: the fixture `hide_spot/tips` --------------------------------------------------------------

## The TS queue's script replayed step by step: [dt, held, pushed, shown, pending, left, gapLeft] per step.
func test_fixture_scripted_queues_step_by_step() -> void:
	var queues: Array = Fixtures.load("hide_spot/tips")
	check_eq(queues.size(), 7)
	var empty_shown: int = 0
	for n: int in queues.size():
		var spec: Dictionary = queues[n]
		var q: TipQueue = TipQueue.new(Fixtures.num(spec["show"]), Fixtures.num(spec["gap"]))
		var steps: Array = spec["steps"]
		check_eq(steps.size(), 800)
		for k: int in steps.size():
			var row: Array = steps[k]
			for t: Variant in row[2]:
				q.push(t)
			var shown: Variant = q.update(Fixtures.num(row[0]), int(row[1]) == 1)
			var at: String = "queue %d step %d" % [n, k]
			# null and "" differ: the type first, then the text.
			if typeof(shown) != typeof(row[3]) or shown != row[3]:
				check(false, "%s: shown %s, expected %s" % [at, var_to_str(shown), var_to_str(row[3])])
				break
			if shown is String and shown == "":
				empty_shown += 1
			var before: int = failures.size()
			check_eq(q.pending, int(row[4]), at)
			check_bits(q._left, Fixtures.num(row[5]), at + " left")
			check_bits(q._gap_left, Fixtures.num(row[6]), at + " gapLeft")
			if failures.size() > before:
				break
	check(empty_shown > 0, "a pushed \"\" shows as a tip (not null)")

## Not in the TS test: a pushed "" is a tip (its text ""), not null, as in the TS.
func test_an_empty_tip_is_a_tip() -> void:
	var q: TipQueue = TipQueue.new(1.0, 0.0)
	q.push("")
	check_eq(q.pending, 1)
	var shown: Variant = q.update(DT, false)
	check(shown is String and shown == "", "shown %s" % var_to_str(shown))
	check_eq(q.pending, 1)
	check(q.update(DT, true) == null, "held: null")
