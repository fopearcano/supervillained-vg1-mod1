## New, no TS twin (docs/godot-port/FILES.md, "New files with no TS twin"): the options of a run, standing for the
## TS's two sources of them: the page's query that main.ts reads (`?story=7.3&auto=1&skill=0.7`, the debug URLs of the
## root CLAUDE.md) and the command-line options of the Node scripts (scripts/screenshot.mjs, story-smoke.mjs,
## playtest.mjs: `--scenario`, `--out`, `--seed`, `--group`). Both are read from one query, JsLocation.search(): on the
## web the page's own (`?story=7.3`), elsewhere the user arguments after "--" written as one (`--story=7.3` is
## `story=7.3`; a flag with no value, `--auto`, counts as set: `auto=1`), read with JsUrl.search_param as the TS's
## `new URLSearchParams(location.search).get(name)`.
##
## Every option is a String, "" when absent (the TS reads an empty value as absent too: `if (params.get('story'))`);
## `param(name)` gives URLSearchParams.get's own answer (a String or null) where an empty value and none differ
## (main.ts: `Number(params.get('skill') ?? DEFAULT_POLICY.skill)`). Renamed: `--as` is `play_as` (`as` is a GDScript
## keyword), `--char` is `char_key` and `--seed` is `seed_value` (`char` and `seed` are Godot's global functions:
## shadowed_global_identifier). `landscape` and `list` are flags; `size` is the window `--size=WxH` imposes, (0, 0) when
## absent. A value that cannot be read (`--size=big`) is written in `errors`: the runner fails on it (Runner.start).
class_name Args
extends RefCounted

## The query these options were read from ("?runner=screens&scenario=options", or "" for none).
var search: String = ""

## `--runner=screens|smoke|walk` (later: playtest, trace, captures): the game-level runner to start (Runner.start); ""
## for a plain run of the game.
var runner: String = ""
## The screenshot runner's scenario (ScreensRunner.SCENARIOS).
var scenario: String = ""
## Where a runner writes: a .png path or a folder (screens), a report (playtest).
var out: String = ""
## `--seed=N` or `--seed=off` (the playtest's chance; the runner reads it).
var seed_value: String = ""
## `?story=7.3`: straight into a story sub-level.
var story: String = ""
## `?skip=game`: straight into the Green Zone walk, outside the story.
var skip: String = ""
## `?auto=1`: the autopilot plays the story (`skill`, `ending`, `choice`).
var auto: String = ""
var skill: String = ""
var ending: String = ""
var choice: String = ""
## `?as=sbrimbrulon|bagnaskiz`: the story's scenes played as that dog.
var play_as: String = ""
## `?art=new|current`, `?world=flat|curved|globe`, `?difficulty=squire|knight|crusader`: this visit's art bank, world
## look and difficulty, not saved (Settings.world_look_for and difficulty_for read the query themselves).
var art: String = ""
var world: String = ""
var difficulty: String = ""
## `?debug=sprites&char=<key>`: the sprite viewer.
var debug: String = ""
var char_key: String = ""
## `?level=N`: the Green Zone level `?skip=game` plays (main.ts).
var level: String = ""
## `--edition=greenzone`: the Green Zone test edition (Edition.is_greenzone reads the command line itself).
var edition: String = ""
## The smoke runner's group (`--group=menus-basic`); "" runs every group.
var group: String = ""
## The walk runner's stage (`--stage=venice`, `--stage=greenzone`: StageWalkScene) and its number of steps
## (`--steps=600`; "" for the runner's default).
var stage: String = ""
var steps: String = ""
## The trace runner's input events (`--inputs=<json>`: scripts/godot/ts_trace.mjs's format) and the Green Zone walk
## as the traced run (`--greenzone`: ts_trace.mjs's own flag, the walk alone as `?skip=game` opens it).
var inputs: String = ""
var greenzone: bool = false
## A phone held sideways (scripts/screenshot.mjs's SV_LANDSCAPE): shot.sh gives the window wider than tall (860x400
## unless --size says), and a runner's display counts as a touch screen (Runner.before_boot), so OPTIONS > LANDSCAPE
## lays the view out sideways; the runners read the view itself (`game.landscape`), not this flag.
var landscape: bool = false
## `--list`: the screens runner prints its scenarios and stops.
var list: bool = false
## `--capture=<id>`: the screens runner plays the pixel lock's capture `id` (automation/captures.gd) and saves every shot
## of it into the folder `--out` names (phase 15: npm run godot:lock); `--list-captures` prints the lock's list.
var capture: String = ""
var list_captures: bool = false
## The window size `--size=WxH` imposes (Game.window_override; headless Godot has no window of its own), (0, 0)
## when absent.
var size: Vector2i = Vector2i.ZERO
## Values that could not be read ("--size=big: not WxH").
var errors: PackedStringArray = PackedStringArray()


## The options of this run: the page's query on the web, the user arguments elsewhere (JsLocation.search()).
static func parse() -> Args:
	return from_search(JsLocation.search())


## The options a query holds (`"?runner=smoke&group=menus-basic"`): tests and the web read them this way.
static func from_search(p_search: String) -> Args:
	var a: Args = Args.new()
	a.search = p_search
	a.runner = a.text("runner")
	a.scenario = a.text("scenario")
	a.out = a.text("out")
	a.seed_value = a.text("seed")
	a.story = a.text("story")
	a.skip = a.text("skip")
	a.auto = a.text("auto")
	a.skill = a.text("skill")
	a.ending = a.text("ending")
	a.choice = a.text("choice")
	a.play_as = a.text("as")
	a.art = a.text("art")
	a.world = a.text("world")
	a.difficulty = a.text("difficulty")
	a.debug = a.text("debug")
	a.char_key = a.text("char")
	a.level = a.text("level")
	a.edition = a.text("edition")
	a.group = a.text("group")
	a.stage = a.text("stage")
	a.steps = a.text("steps")
	a.inputs = a.text("inputs")
	a.greenzone = a.flag("greenzone")
	a.landscape = a.flag("landscape")
	a.list = a.flag("list")
	a.capture = a.text("capture")
	a.list_captures = a.flag("list-captures")
	var size_text: String = a.text("size")
	if size_text != "":
		a.size = parse_size(size_text)
		if a.size == Vector2i.ZERO:
			a.errors.append("--size=%s: not WxH (two whole numbers above 0, e.g. 400x860)" % size_text)
	return a


## URLSearchParams.get(name): the first value of that name, or null when the query has none.
func param(p_name: String) -> Variant:
	return JsUrl.search_param(search, p_name)


## The value of `p_name`, "" when the query has none.
func text(p_name: String) -> String:
	var v: Variant = param(p_name)
	return v if v is String else ""


## Whether a flag is set: named with any value but "0" or "false" (`--landscape`, `?landscape`, `?landscape=1`).
func flag(p_name: String) -> bool:
	var v: Variant = param(p_name)
	return v is String and v != "0" and v != "false"


## "400x860" as a size; (0, 0) when it is not two whole numbers above 0 joined by an "x".
static func parse_size(s: String) -> Vector2i:
	var parts: PackedStringArray = s.split("x")
	if parts.size() != 2:
		return Vector2i.ZERO
	for p: String in parts:
		if p.is_empty() or p.length() > 6 or not p.is_valid_int() or p.begins_with("+") or p.begins_with("-"):
			return Vector2i.ZERO
	var w: int = parts[0].to_int()
	var h: int = parts[1].to_int()
	if w <= 0 or h <= 0:
		return Vector2i.ZERO
	return Vector2i(w, h)
