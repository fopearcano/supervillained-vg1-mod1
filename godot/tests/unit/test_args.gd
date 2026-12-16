extends TestCase
## Args (godot/src/automation/args.gd), Godot-only (no TS twin): the options of a run read from one query, the page's
## on the web or the user arguments written as one (JsLocation.from_args), with URLSearchParams' rules (JsUrl).


func _from_args(list: Array[String]) -> Args:
	return Args.from_search(JsLocation.from_args(PackedStringArray(list)))


func test_nothing_set() -> void:
	var a: Args = Args.from_search("")
	check_eq(a.runner, "", "runner")
	check_eq(a.scenario, "", "scenario")
	check_eq(a.stage, "", "stage")
	check_eq(a.steps, "", "steps")
	check_eq(a.story, "", "story")
	check_eq(a.landscape, false, "landscape")
	check_eq(a.list, false, "list")
	check_eq(a.size, Vector2i.ZERO, "size")
	check(a.errors.is_empty(), "no errors")
	check_eq(a.param("story"), null, "param of a name not given is null")


func test_command_line_values_and_flags() -> void:
	var a: Args = _from_args(["--runner=screens", "--scenario=options-landscape", "--out=/tmp/x y/options.png",
		"--seed=7", "--story=7.3", "--skip=game", "--auto", "--skill=0.7", "--ending=alpha", "--choice=random",
		"--art=new", "--world=globe", "--difficulty=crusader", "--debug=sprites", "--char=bagnaskiz", "--level=1",
		"--edition=greenzone", "--group=menus-basic", "--landscape", "--size=860x400", "--list", "--stage=stMarks",
		"--steps=1200"])
	check_eq(a.runner, "screens", "runner")
	check_eq(a.scenario, "options-landscape", "scenario")
	check_eq(a.out, "/tmp/x y/options.png", "out keeps its space and slashes")
	check_eq(a.seed_value, "7", "seed")
	check_eq(a.story, "7.3", "story")
	check_eq(a.skip, "game", "skip")
	check_eq(a.auto, "1", "a bare --auto counts as set (auto=1)")
	check_eq(a.skill, "0.7", "skill")
	check_eq(a.ending, "alpha", "ending")
	check_eq(a.choice, "random", "choice")
	check_eq(a.art, "new", "art")
	check_eq(a.world, "globe", "world")
	check_eq(a.difficulty, "crusader", "difficulty")
	check_eq(a.debug, "sprites", "debug")
	check_eq(a.char_key, "bagnaskiz", "char")
	check_eq(a.level, "1", "level")
	check_eq(a.edition, "greenzone", "edition")
	check_eq(a.group, "menus-basic", "group")
	check_eq(a.stage, "stMarks", "stage (the key as it is)")
	check_eq(a.steps, "1200", "steps")
	check_eq(a.landscape, true, "landscape")
	check_eq(a.list, true, "list")
	check_eq(a.size, Vector2i(860, 400), "size")
	check(a.errors.is_empty(), "no errors")


func test_as_is_play_as() -> void:
	check_eq(_from_args(["--as=sbrimbrulon"]).play_as, "sbrimbrulon", "--as")
	check_eq(Args.from_search("?as=bagnaskiz").play_as, "bagnaskiz", "?as=")


func test_the_query_form() -> void:
	# The web: the page's own query, with the TS's names and URLSearchParams' decoding.
	var a: Args = Args.from_search("?story=7.3&auto=1&skill=0.7&ending=knight&choice=first&world=curved&out=a+b%2Fc")
	check_eq(a.story, "7.3", "story")
	check_eq(a.auto, "1", "auto")
	check_eq(a.skill, "0.7", "skill")
	check_eq(a.ending, "knight", "ending")
	check_eq(a.choice, "first", "choice")
	check_eq(a.world, "curved", "world")
	check_eq(a.out, "a b/c", "+ is a space, %2F a slash")
	check_eq(a.search, "?story=7.3&auto=1&skill=0.7&ending=knight&choice=first&world=curved&out=a+b%2Fc", "search kept")
	# The first value of a name wins, as URLSearchParams.get.
	check_eq(Args.from_search("?story=2.1&story=3.1").story, "2.1", "first match")
	# An empty value reads as "" (the TS's `if (params.get('story'))` treats it as absent); param() tells it from none.
	var e: Args = Args.from_search("?story=&skill")
	check_eq(e.story, "", "empty story")
	check_eq(e.param("story"), "", "param gives the empty value")
	check_eq(e.param("skill"), "", "a name without = has the value \"\"")
	check_eq(e.param("auto"), null, "a name not given is null")


func test_flags() -> void:
	check_eq(Args.from_search("?landscape").landscape, true, "a flag with no value counts as set")
	check_eq(Args.from_search("?landscape=1").landscape, true, "=1")
	check_eq(Args.from_search("?landscape=0").landscape, false, "=0 is off")
	check_eq(Args.from_search("?landscape=false").landscape, false, "=false is off")
	check_eq(_from_args(["--list"]).list, true, "--list")


func test_size() -> void:
	check_eq(_from_args(["--size=400x860"]).size, Vector2i(400, 860), "400x860")
	check_eq(Args.parse_size("1x1"), Vector2i(1, 1), "1x1")
	for bad: String in ["big", "400", "400x", "x860", "400x860x2", "0x860", "400x0", "-400x860", "+400x860", "4.5x860",
			"400X860", "1234567x8"]:
		check_eq(Args.parse_size(bad), Vector2i.ZERO, bad)
	var a: Args = _from_args(["--size=big"])
	check_eq(a.size, Vector2i.ZERO, "a bad --size is no size")
	check_eq(a.errors.size(), 1, "and an error the runner fails on")


func test_other_arguments_are_skipped() -> void:
	# Only --name[=value] arguments count (JsLocation.from_args).
	var a: Args = Args.from_search(JsLocation.from_args(PackedStringArray(["story=1.1", "-x", "--", "--runner=smoke"])))
	check_eq(a.story, "", "a bare name=value is not an option")
	check_eq(a.runner, "smoke", "--runner")
