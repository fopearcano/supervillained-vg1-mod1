## New, no TS twin of its own (docs/godot-port/phases/09-story-flow.md, step C): the Godot side of scripts/playtest.mjs,
## `--runner=playtest [--skill=0.7] [--ending=knight|alpha] [--choice=first|last|random] [--difficulty=squire|knight|
## crusader] [--seed=N|off] [--from=1.1] [--to=X.Y] [--max=420] [--action-min=150] [--out=<report.md>] [--save=<f.json>]`
## (npm run godot:playtest): the story autopilot plays the campaign through the same inputs a person uses, and the
## report says per sub-level how long it took, how often it had to restart, how the mini-games went, the meters and the
## forage, in the TS's format (the same headers, columns and rules, each number written as the TS writes it).
##
## Booted and stepped as playtest.mjs boots and steps the TS game in its harness: the run's storage emptied and SvRandom
## seeded (`--seed`, 1 by default, `off` for the clock: Runner.before_boot, the harness's openStepped), the title at boot
## (playtest.mjs's page is opened at `?auto=1&skill=...` without `story=`; `--difficulty` is the page's `&difficulty=`,
## which Game reads at boot), the real-time loop stopped (Runner); then `localStorage.clear()` (the run's storage
## emptied), `debugReset()`, `debugPlay(from)`, and batches of PLAYTEST_BATCH steps, each step checked as the TS checks
## it (a walk on top without its controls is a page error at the end: the 2.3 bug), and at each batch's end the time
## cap (the scene on top past `--max` seconds of its clock and not finished: `debugSkipCurrent`), the "done" test (the
## log has the ending, or `--to`'s sub-level), the progress line. The TS settles its loads at a batch's end; Godot
## loads at once, so nothing happens there. The autopilot is the page's `?auto=1&skill=${SKILL}&ending=..&choice=..`
## (main.ts's policy: `MainGame.autopilot_policy` reads the same query values), set on the story before `debugPlay`.
##
## The report's "Page errors" are the errors logged from the boot to the end (Runner's ErrorCounter: Godot has no page
## errors) and the textures missed (the TS counts a "missing texture" console line as one), plus the walks run without
## their controls; "Math.random draws" is SvRandom.draws. Exit code 1 (the TS's): a sub-level not finished, a page error,
## or no ending and no `--to`; any error logged fails the run too (Runner). `--save` writes the game's saved data as the
## harness's savedData (every item of the run's storage under its TS key "supervillained:<name>", parsed, in key order)
## as `JSON.stringify(data, null, 2)` plus a line break.
##
## Godot-only: playtest.mjs gives up after 25 minutes of wall clock; so does this. And until phase 14 the campaign ends
## after the ported levels (StoryFlow goes back to the story's menu, Chapters.all_ported): when the story's menu is on
## top under the autopilot before the run is done, nothing more will happen, so the loop stops there (the report says
## no ending: exit code 1 without `--to`).
class_name PlaytestRunner
extends Runner

## playtest.mjs's STEPS: 10 s of game time per call.
const PLAYTEST_BATCH: int = 600
## playtest.mjs gives up after this many seconds of wall clock.
const WALL_LIMIT_MS: int = 25 * 60 * 1000


func run() -> bool:
	var story: StoryFlow = _story()
	if story == null:
		return fail("playtest: no story (Sv.story: the full game's entry makes it)")
	# The flags as playtest.mjs reads them (`args[k]` undefined when absent; Number() as JS's).
	var skill_num: float = JsJson.string_to_number(_flag("skill", "0.7"))
	var ending: String = "alpha" if args.ending == "alpha" else "knight"
	var choice: String = args.choice if ["first", "last", "random"].has(args.choice) else "first"
	var difficulty: String = args.difficulty if ["squire", "knight", "crusader"].has(args.difficulty) else "knight"
	var from: String = _flag("from", "1.1")
	var to: String = _flag("to", "")
	var out_path: String = args.out
	var save_path: String = _flag("save", "")
	var seed_text: String = "off" if args.seed_value == "off" \
		else str(JsMath.u32(JsJson.string_to_number(args.seed_value if args.seed_value != "" else "1")))
	var max_seconds: float = JsJson.string_to_number(_flag("max", "420"))
	var action_min: float = JsJson.string_to_number(_flag("action-min", "150"))
	# The page's `?auto=1&skill=${SKILL}&ending=..&choice=..` read by main.ts (MainGame.autopilot_policy).
	var page_skill: float = JsMath.max(0, JsMath.min(1, skill_num)) if is_finite(skill_num) \
		else Autopilot.DEFAULT_POLICY.skill
	story.autopilot = Autopilot.PilotPolicy.new(choice, page_skill, ending, Autopilot.DEFAULT_POLICY.seed_value)
	var errors: Array[String] = []
	# The page's start: localStorage.clear(), the loop stopped (Runner), debugReset(), debugPlay(from).
	Runner._clear_dir(Storage.dir)
	story.debug_reset()
	story.debug_play(from)
	var t0: int = Time.get_ticks_msec()
	var no_controls: Array[String] = []
	var last: String = ""
	while true:
		for k: int in PLAYTEST_BATCH:
			sv().call("step", 1)
			var s: SvScene = sv().call("top")
			if s is StoryScene:
				var sc: StoryScene = s
				var inner: Step = sc.current
				while inner != null and inner.kind == "ResumeStep":
					inner = (inner as Step.ResumeStep).inner
				if inner != null and inner.kind == "WalkStep" and not sc.controls_wanted:
					var seen: String = "%s (%s)" % [sc.debug_state()["sub"], sc.current.kind]
					if not no_controls.has(seen):
						no_controls.append(seen)
		var top_scene: SvScene = sv().call("top")
		var d: Variant = (top_scene as StoryScene).debug_state() if top_scene is StoryScene else null
		if d != null and float(d["time"]) > max_seconds and not d["finished"]:
			story.debug_skip_current()
		var done: bool = false
		for e: Dictionary in story.play_log:
			if e["id"] == "ending" or (to != "" and e["id"] == to):
				done = true
		var now: String = "%s %ss %s" % [d["sub"], JsJson.number_text(float(d["time"])), d["step"]] if d != null \
			else (top_scene.kind if top_scene != null else "none")
		if now != last:
			last = now
			print("%d done · %s" % [story.play_log.size(), now])
		# The TS's settle: Godot has nothing left to load.
		await tree_of().process_frame
		if done:
			break
		# Godot-only (see the header): the ported levels are over and the story's menu waits.
		if not Chapters.all_ported() and top_scene is StoryMenuScene:
			print("playtest: the story's menu after the ported levels (Chapters.all_ported is false): stopped")
			break
		if Time.get_ticks_msec() - t0 > WALL_LIMIT_MS:
			return fail("playtest took more than 25 minutes")
	if not no_controls.is_empty():
		errors.append("a walk ran without its controls: %s" % ", ".join(no_controls))
	var report: Dictionary = PlaytestRunner.build_report(story.play_log, StoryFlow.story_ids(), {
		"skill": skill_num, "choice": choice, "ending": ending, "seed": seed_text, "difficulty": difficulty,
		"actionMin": action_min, "draws": SvRandom.draws, "errors": _page_errors(errors), "to": to,
	})
	var text: String = report["text"]
	print(text)
	var page_errors: Array[String] = report["errors"]
	if not page_errors.is_empty():
		print("Page errors:\n" + "\n".join(PlaytestRunner._unique(page_errors).slice(0, 20)))
	if out_path != "":
		var f: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
		if f == null:
			return fail("playtest: cannot write %s" % out_path)
		f.store_string(text)
		f.close()
	if save_path != "":
		var sf: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
		if sf == null:
			return fail("playtest: cannot write %s" % save_path)
		sf.store_string(PlaytestRunner.pretty(PlaytestRunner.saved_data(), "") + "\n")
		sf.close()
	return bool(report["ok"])


## A flag's text (`args[k] ?? fallback`): the query's value, or `fallback` when the flag is absent.
func _flag(name: String, fallback: String) -> String:
	var v: Variant = args.param(name)
	return v as String if v != null else fallback


## The story (Sv.story: the flow's StoryFlow), or null.
func _story() -> StoryFlow:
	var s: Variant = sv().get("story") if sv() != null else null
	return s as StoryFlow if s is StoryFlow else null


## The page errors (see the header): the run's own (`extra`), the errors logged since the boot, the textures missed.
func _page_errors(extra: Array[String]) -> Array[String]:
	var out: Array[String] = []
	if Runner._counter != null:
		out.append_array(Runner._counter.errors)
	for name: String in Textures.textures.missing():
		out.append("missing texture: %s" % name)
	out.append_array(extra)
	return out


## playtest.mjs's report from the story's log (`log`), the story's ids (`all_ids`: `__sv.storyIds()`) and the run's
## options (`o`: skill (the number), choice, ending, seed (its text, "off" for none), difficulty, actionMin, draws,
## errors (the page errors so far), to): {"text": the report, "errors": the page errors (the short levels added),
## "ok": playtest.mjs's exit code 0}. Every number written as the TS writes it (`toFixed`, `${x}`).
static func build_report(log_entries: Array[Dictionary], all_ids: Array[String], o: Dictionary) -> Dictionary:
	var errors: Array[String] = []
	errors.assign(o["errors"])
	var action_min: float = o["actionMin"]
	var rows: Array[String] = []
	var fails: int = 0
	var warns: int = 0
	var total: float = 0.0
	# Per level: scenes played, skipped, seconds, walk and mini-game seconds (a Map: insertion order).
	var levels: Dictionary = {}
	# The foraging before the scene (each entry holds the totals after it).
	var fed: Dictionary = {"treats": 0.0, "poops": 0.0, "shooed": 0.0, "kit": 0.0}
	for e: Dictionary in log_entries:
		if e["id"] == "ending":
			continue
		if e.get("greenZone", false):
			rows.append("| %s | - | - | - | - | - | - | - | - | - | the Green Zone walk: not autoplayed (npm run screens covers it) |" % e["id"])
			continue
		var m: Dictionary = e["metrics"] if e["metrics"] != null else {"restarts": 0.0, "caught": 0.0, "nerveBroken": 0.0,
			"ran": 0.0, "minis": [], "walkTime": 0.0, "miniTime": 0.0}
		var id: String = e["id"]
		var lv: String = id.split(".")[0]
		var lvl: Dictionary = levels.get(lv, {"ids": [], "skipped": 0, "time": 0.0, "walk": 0.0, "mini": 0.0})
		(lvl["ids"] as Array).append(id)
		if e.get("skipped", false):
			lvl["skipped"] = int(lvl["skipped"]) + 1
		lvl["time"] = float(lvl["time"]) + float(e["time"])
		lvl["walk"] = float(lvl["walk"]) + float(m["walkTime"])
		lvl["mini"] = float(lvl["mini"]) + float(m["miniTime"])
		levels[lv] = lvl
		var flags: Array[String] = []
		if e.get("skipped", false):
			flags.append("FAIL: not finished")
		if float(m["restarts"]) >= 3:
			flags.append("%s restarts" % JsJson.number_text(float(m["restarts"])))
		if float(e["time"]) > 240:
			flags.append("long")
		if e.get("skipped", false):
			fails += 1
		elif not flags.is_empty():
			warns += 1
		total += float(e["time"])
		var minis: Array[String] = []
		for x: Variant in m["minis"]:
			minis.append(TraceRunner.without_first(str(x), "Game"))
		var met: Dictionary = e["meters"]
		var f: Dictionary = e["forage"] if e.get("forage") != null else fed
		var ate: String = "%s/%s/%s%s" % [_n(float(f["treats"]) - float(fed["treats"])),
			_n(float(f["poops"]) - float(fed["poops"])), _n(float(f["shooed"]) - float(fed["shooed"])),
			" +KIT" if float(f["kit"]) > float(fed["kit"]) else ""]
		fed = f
		var mini_text: String = " ".join(minis)
		rows.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s/%s/%s/%s | %s | %s |" % [id,
			JsMath.to_fixed(float(e["time"]), 0), JsMath.to_fixed(float(m["walkTime"]), 0),
			JsMath.to_fixed(float(m["miniTime"]), 0), _n(float(m["restarts"])), _n(float(m["caught"])),
			_n(float(m["nerveBroken"])), mini_text if mini_text != "" else "-", _n(float(met["sentiment"])),
			_n(float(met["supervillained"])), _n(float(met["grace"])), _n(float(met["standing"])), ate,
			", ".join(flags) if not flags.is_empty() else "ok"])
	# Each level played whole (from its first scene) must hold the Green Zone walk's action time.
	var level_rows: Array[String] = []
	var short: int = 0
	for lv: String in levels:
		var lvl: Dictionary = levels[lv]
		var ids: Array = lvl["ids"]
		var whole: bool = true
		for id: String in all_ids:
			if id.split(".")[0] == lv and id != "1.0" and not ids.has(id):
				whole = false
		var action: float = float(lvl["walk"]) + float(lvl["mini"])
		var checked: bool = whole and lv != "1" and action_min > 0
		var note: String = "not played whole" if not whole \
			else ("holds the Green Zone walk (1.0), not autoplayed" if lv == "1" \
				else ("SHORT: under %s s of action" % _n(action_min) if action < action_min else "ok"))
		if checked and action < action_min:
			short += 1
		level_rows.append("| %s | %d | %s | %s | %s | %s | %s |" % [lv, ids.size(), JsMath.to_fixed(float(lvl["time"]), 0),
			JsMath.to_fixed(float(lvl["walk"]), 0), JsMath.to_fixed(float(lvl["mini"]), 0), JsMath.to_fixed(action, 0), note])
	if short > 0:
		errors.append("%d level(s) with less action than the Green Zone walk (--action-min %s)" % [short, _n(action_min)])
	var ending_entry: Dictionary = {}
	for e: Dictionary in log_entries:
		if e["id"] == "ending":
			ending_entry = e
			break
	var difficulty: String = o["difficulty"]
	var seed_text: String = o["seed"]
	var lines: Array[String] = [
		"# Playtest report",
		"",
		"Autopilot: skill %s, choices \"%s\", ending policy \"%s\", seed %s%s. Generated by `npm run playtest`." % [
			_n(float(o["skill"])), o["choice"], o["ending"], seed_text,
			"" if difficulty == "knight" else ", difficulty %s" % difficulty.to_upper()],
		"Game time %s min over %d sub-levels. Ending reached: %s." % [JsMath.to_fixed(total / 60, 1), rows.size(),
			str(ending_entry["ending"]).to_upper() if not ending_entry.is_empty() else "no"],
		"Sub-levels not finished: %d. Flagged: %d. Page errors: %d.%s" % [fails, warns, errors.size(),
			"" if seed_text == "off" else " Math.random draws: %d." % int(o["draws"])],
		"Foraging: %s treats eaten, %s poops, %s bullies barked off the treats; the knight's kit %s/12." % [
			_n(float(fed["treats"])), _n(float(fed["poops"])), _n(float(fed["shooed"])), _n(float(fed["kit"]))],
		"",
		"Levels: scenes, game seconds, seconds in walks, in mini-games, and the action time (walks + mini-games), which a level played whole must hold at %s s or more (the Green Zone walk's two to three minutes)." % _n(action_min),
		"",
		"| Level | Scenes | s | Walk s | Mini s | Action s | Notes |",
		"|-------|--------|---|--------|--------|----------|-------|",
	]
	lines.append_array(level_rows)
	lines.append_array([
		"",
		"Columns: game seconds; seconds in walks; in mini-games; restarts of a walk (caught, nerve broken, fell back, knocked down); times caught or hit in a fight; nerve broken; mini-game results; meters after (Sentiment/Supervillained/Grace/Standing); foraging in the scene (treats eaten/poops/bullies barked off, +KIT: a piece of the knight's kit found).",
		"",
		"| Sub | s | Walk | Mini | Restarts | Caught | Nerve | Mini-games | Meters | Forage | Notes |",
		"|-----|---|------|------|----------|--------|-------|------------|--------|--------|-------|",
	])
	lines.append_array(rows)
	lines.append("")
	var ok: bool = fails == 0 and errors.is_empty() and (not ending_entry.is_empty() or str(o["to"]) != "")
	return {"text": "\n".join(lines), "errors": errors, "ok": ok}


## `${x}` of a number (JsJson.number_text: JS's Number::toString).
static func _n(x: float) -> String:
	return JsJson.number_text(x)


## `[...new Set(list)]`.
static func _unique(list: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for s: String in list:
		if not out.has(s):
			out.append(s)
	return out


## The harness's savedData: every item of the run's storage under its TS key ("supervillained:<name>"), parsed (a text
## that is no JSON kept as the text), in key order.
static func saved_data() -> Dictionary:
	var keys: Array[String] = []
	if DirAccess.dir_exists_absolute(Storage.dir):
		for f: String in DirAccess.get_files_at(Storage.dir):
			if f.ends_with(".json"):
				keys.append(f.trim_suffix(".json"))
	# The harness sorts the "supervillained:<name>" keys by localeCompare: the game's names are lower-case ASCII.
	StableSort.sort(keys, func(a: String, b: String) -> float: return -1.0 if a < b else (1.0 if a > b else 0.0))
	var out: Dictionary = {}
	for k: String in keys:
		var text: String = FileAccess.get_file_as_string(Storage.path_of(k))
		var v: Variant = JsJson.parse(text)
		out["supervillained:" + k] = text if JsJson.failed(v) else v
	return out


## `JSON.stringify(v, null, 2)` from `indent` (the containers' lines indented two more spaces per level; an empty array
## or object as `[]` or `{}`; every leaf as JsJson.stringify writes it).
static func pretty(v: Variant, indent: String) -> String:
	var inner: String = indent + "  "
	if v is Dictionary:
		var d: Dictionary = v
		if d.is_empty():
			return "{}"
		var parts: Array[String] = []
		for k: Variant in d:
			parts.append(inner + JsJson.stringify(str(k)) + ": " + PlaytestRunner.pretty(d[k], inner))
		return "{\n" + ",\n".join(parts) + "\n" + indent + "}"
	if v is Array:
		var a: Array = v
		if a.is_empty():
			return "[]"
		var items: Array[String] = []
		for x: Variant in a:
			items.append(inner + PlaytestRunner.pretty(x, inner))
		return "[\n" + ",\n".join(items) + "\n" + indent + "]"
	return JsJson.stringify(v)
