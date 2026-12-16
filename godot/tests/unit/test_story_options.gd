extends TestCase
## Port of tests/storyOptions.test.ts: the story's OPTIONS rows (godot/src/ui/screens/story/story_options.gd), ported in
## phase 06 with the full game's OPTIONS (the walk half of core/flow/flow.gd).


func test_difficulty_names_every_level_and_fits_an_options_button() -> void:
	var labels: Array[String] = []
	for d: String in Config.DIFFICULTIES:
		labels.append(StoryOptions.DIFFICULTY_LABELS[d])
	check_eq(labels, ["SQUIRE (EASY)", "KNIGHT (MEDIUM)", "CRUSADER (HARD)"] as Array[String], "the labels")
	for l: String in labels:
		check(l.length() <= 18, "%s fits (18 letters)" % l)


func test_the_difficulty_row_reads_the_level_in_use_and_cycles_it_above_text() -> void:
	var d: Dictionary = {"v": "knight"}
	var more: Dictionary = StoryOptions.story_options({
		"difficulty": func() -> String: return d["v"],
		"cycle_difficulty": func() -> void: d["v"] = "crusader",
		"text_speed": func() -> String: return "NORMAL",
		"cycle_text_speed": func() -> void: pass,
		"levels": func() -> void: pass,
		"book": func() -> void: pass,
	})
	var settings: Array = more["settings"]
	var row: Menu.MenuItem = settings[0]
	var text: Menu.MenuItem = settings[1]
	var label: Callable = func() -> String: return (row.label as Callable).call() if row.label is Callable else String(row.label)
	check_eq(label.call(), "KNIGHT (MEDIUM)", "the level in use")
	row.action.call()
	check_eq(label.call(), "CRUSADER (HARD)", "cycled")
	check_eq((text.label as Callable).call() if text.label is Callable else String(text.label), "TEXT: NORMAL", "TEXT below it")
	var screens: Array = more["screens"]
	check_eq([(screens[0] as Menu.MenuItem).label, (screens[1] as Menu.MenuItem).label], ["LEVELS (REPLAY)", "WONDERS BOOK"],
		"LEVELS and the BOOK under CONTROLS")
