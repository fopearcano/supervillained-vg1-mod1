extends TestCase
## Godot-only (the TS tests miniGrade.ts through tests/minigameFrame.test.ts, whose twin is test_minigame_frame.gd):
## MiniGrade (godot/src/systems/story/mini_grade.gd) against the TS's tables, fixture `mini_grade/tables`
## (scripts/godot/dump/minigame_rules.dump.ts, area minigame_rules): miniGrade over no tally and tallies of mistakes x
## clean counts (NaN among them), miniReward over every presence of `won`, `rough`, `lost` (and explicit nulls, empty
## effects) x both results x both grades (an absent key or null: the TS's undefined and null alike; the result null for
## undefined), retryPick over tries x retries (NaN among them).


func test_mini_grade_is_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/mini_grade/tables")
	var rows: Array = f["grade"]
	check_eq(rows.size(), 1 + 7 * 4, "rows")
	for row: Array in rows:
		var t: MiniGrade.MiniTally = null
		if row[0] != null:
			t = MiniGrade.MiniTally.new(row[0][0], row[0][1], "ROUGH")
		check_eq(MiniGrade.mini_grade(t), row[1], str(row[0]))


func test_mini_reward_is_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/mini_grade/tables")
	var rows: Array = f["reward"]
	check_eq(rows.size(), 11 * 4, "rows")
	for row: Array in rows:
		var o: Dictionary = row[0]
		var got: Variant = MiniGrade.mini_reward(o, row[1], row[2])
		check_eq(got, row[3], "%s %s %s" % [str(o), row[1], row[2]])
		# The very effects the options hold (not a copy).
		if got != null:
			var key: String = "lost" if row[1] == "lost" else ("rough" if row[2] == "rough" and o.get("rough") != null else "won")
			check(is_same(got, o[key]), "%s %s %s: o.%s itself" % [str(o), row[1], row[2], key])


func test_retry_pick_is_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/mini_grade/tables")
	var rows: Array = f["retry"]
	check_eq(rows.size(), 6 * 4, "rows")
	for row: Array in rows:
		check_eq(MiniGrade.retry_pick(row[0], row[1]), row[2], "%s, %s" % [row[0], row[1]])


func test_the_autopilot_retries_mini_retries_times_then_goes_on() -> void:
	var retries: float = Config.STORY.PILOT.MINI_RETRIES
	check_eq(MiniGrade.retry_pick(1.0, retries), "retry")
	check_eq(MiniGrade.retry_pick(retries, retries), "retry")
	check_eq(MiniGrade.retry_pick(retries + 1.0, retries), "on")
	# No tally: every win clean; a tally at its clean count still clean, one more rough.
	check_eq(MiniGrade.mini_grade(null), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(1.0, 1.0, "")), "clean")
	check_eq(MiniGrade.mini_grade(MiniGrade.MiniTally.new(2.0, 1.0, "")), "rough")
