extends TestCase
## Godot-only (no TS test lays these screens out): the story menu (StoryMenuScene), a level's screen
## (StoryChapterScene) and the story pause (StoryPauseScene), godot/src/ui/screens/story/, against the TS from the
## fixtures story_menus/* (scripts/godot/dump/story_menus.dump.ts, made in the harness's Chromium on the booted game):
## each screen built as the dump builds it (the story menu over the TS's eight levels, StoryChaptersFixture, with six
## campaign states and StoryFlow's unlocked rule; every level's screen and a made-up level 9 whose scenes reach every
## way a label is cut, in three states; the pause with and without SKIP SCENE, muted or not, four text speeds) and
## resized through the same views in the same order: every PixelText (spans, position, pivot, size, canvas, style),
## every row (box, label, colour, label position), the columns, and what the Graphics hold (the background and its
## stars, the dim, the retro box: fills, colours, alphas, rects), and the root's children in drawing order (`order`);
## then the scripted runs (keys, taps, updates and Back: what each action did, the sounds played, the selection, the
## labels). Only + - * /, %, floor, ceil, Math.round, Math.max/min make these numbers: every one is exact (bits). Plus
## each row's action called directly (locked rows play "empty"), and Back, Escape and MENU on each screen, and the
## 0.3 s before a menu takes input.

const SCRATCH: String = "user://test-storage/story-menus/"
const DT: float = 1.0 / 60.0
const SPEEDS: Array[String] = ["SLOW", "NORMAL", "FAST", "INSTANT"]


## The AudioEngine with its `play` calls written into a log (the dump's audio: "sound:<name>", nothing played).
class SoundLog extends AudioEngine:
	var log_to: Array

	func _init(s: Settings, p_log: Array) -> void:
		super(s)
		log_to = p_log

	func play(sound_name: String, _opts: Dictionary = {}) -> Voice:
		log_to.append("sound:" + sound_name)
		return null


var _sounds: SoundLog = null
var _audio_was: AudioEngine = null


func _begin(log_to: Array) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = SoundLog.new(game.settings, log_to)
	game.audio = _sounds
	game.input = SvInput.new()
	return game


func _end(game: Game) -> void:
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
	game.free()
	Game.window_override = Vector2i.ZERO
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)

# --- What the screens show, as the dump writes it ---------------------------------------------------------------------

static func _content(t: PixelText) -> Array:
	var out: Array = []
	for span: Dictionary in t.content:
		out.append([str(span["text"]), span.get("color")])
	return out


static func _text(t: PixelText) -> Array:
	var st: Dictionary = t.style
	return [
		_content(t), t.position.x, t.position.y, t.pivot_x, t.pivot_y, t.text_width, t.text_height,
		t.canvas_width, t.canvas_height,
		[st["color"], float(st["scale"]), float(st["max_width"]), st["align"], float(st["line_gap"]), st["outline"],
			st["shadow"], st["glow"], float(st["glow_alpha"])],
	]


static func _label(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


static func _rows(menu: Menu) -> Array:
	var out: Array = []
	for r: SvMenuButton in menu.rows:
		out.append([r.box_x, r.box_y, r.box_w, r.box_h, _label(r.text), r.text.style["color"], r.text.position.x,
			r.text.position.y])
	return out


static func _labels(menu: Menu) -> Array:
	var out: Array = []
	for r: SvMenuButton in menu.rows:
		out.append(_label(r.text))
	return out


static func _fills(g: SvGraphics) -> Array:
	var out: Array = []
	for f: SvGraphics.Fill in g.fills:
		var rects: Array = []
		for s: SvGraphics.Shape in f.shapes:
			var r: SvGraphics.RectShape = s
			rects.append([r.x, r.y, r.w, r.h])
		out.append([f.color, f.alpha, rects])
	return out


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN
## equals any NaN), the rest exactly.
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, JsNumber.to_str(a), JsNumber.to_str(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""

# --- The campaign states and the actions, as the dump makes them -------------------------------------------------------

static func _state(completed: Array, meters: Array, coins: float) -> Dictionary:
	var state: Dictionary = CampaignRules.new_campaign()
	var done: Array = []
	for id: Variant in completed:
		done.append(str(id))
	state["completed"] = done
	var m: Dictionary = state["meters"]
	m["sentiment"] = float(meters[0])
	m["grace"] = float(meters[1])
	m["supervillained"] = float(meters[2])
	state["coins"] = coins
	return state


## Level 1 is always open; a later level opens when the previous one is complete (StoryFlow.unlocked, over `chapters`).
static func _unlocked(chapters: Array[CampaignTypes.ChapterDef], state: Dictionary) -> Callable:
	var fn: Callable = func(ch: CampaignTypes.ChapterDef) -> bool:
		if ch.number == 1:
			return true
		var prev: CampaignTypes.ChapterDef = StoryChaptersFixture.chapter(chapters, ch.number - 1)
		if prev == null:
			return false
		for s: CampaignTypes.SubLevelDef in prev.sub_levels:
			if not CampaignRules.is_complete(state, s.id):
				return false
		return true
	return fn


static func _menu_actions(chapters: Array[CampaignTypes.ChapterDef], state: Dictionary, log_to: Array) -> Dictionary:
	return {
		"play": func(ch: CampaignTypes.ChapterDef) -> void: log_to.append("play:%d" % ch.number),
		"cont": func() -> void: log_to.append("cont"),
		"book": func() -> void: log_to.append("book"),
		"back": func() -> void: log_to.append("back"),
		"unlocked": _unlocked(chapters, state),
	}


static func _chapter_actions(log_to: Array) -> Dictionary:
	return {
		"play": func(sub: CampaignTypes.SubLevelDef) -> void: log_to.append("play:" + sub.id),
		"back": func() -> void: log_to.append("back"),
	}


## The pause's actions: names into `log_to`, `muted` flipped by `sound`, the label stepped by `text_speed`.
static func _pause_actions(log_to: Array, skip: bool, muted: bool, label: String) -> Dictionary:
	var s: Dictionary = {"muted": muted, "speed": SPEEDS.find(label)}
	var actions: Dictionary = {
		"resume": func() -> void: log_to.append("resume"),
		"restart": func() -> void: log_to.append("restart"),
		"book": func() -> void: log_to.append("book"),
		"muted": func() -> bool: return s["muted"],
		"text_speed_label": func() -> String: return SPEEDS[int(s["speed"])],
		"controls": func() -> void: log_to.append("controls"),
		"menu": func() -> void: log_to.append("menu"),
	}
	var sound: Callable = func() -> void:
		log_to.append("sound")
		s["muted"] = not s["muted"]
	var text_speed: Callable = func() -> void:
		log_to.append("textSpeed")
		s["speed"] = (int(s["speed"]) + 1) % SPEEDS.size()
	actions["sound"] = sound
	actions["text_speed"] = text_speed
	if skip:
		actions["skip"] = func() -> void: log_to.append("skip")
	return actions


## Level 9 of the dump (made up): its title and its scenes' titles.
static func _synthetic(raw: Dictionary) -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = StoryChaptersFixture.chapters()[0]
	ch.number = int(raw["number"])
	ch.title = str(raw["title"])
	ch.menu_title = null
	var subs: Array[CampaignTypes.SubLevelDef] = []
	for s: Array in raw["subLevels"]:
		subs.append(CampaignTypes.SubLevelDef.new(str(s[0]), str(s[1]), "", "ADAPTATION"))
	ch.sub_levels = subs
	return ch


## The root's children in drawing order, each by the name of the scene's member it is (the dump's `orderOf`).
static func _order(root: Node2D, parts: Dictionary) -> Array:
	var out: Array = []
	for c: Node in root.get_children():
		var found: String = "?"
		for k: String in parts:
			if parts[k] == c:
				found = k
				break
		out.append(found)
	return out


func _check_frame(got: Dictionary, want: Dictionary, gfx: Array, what: String) -> bool:
	for key: String in got.keys():
		var g: Variant = got[key]
		var w: Variant = want.get(key)
		if key in ["bg", "dim", "box"]:
			w = gfx[int(w)]
		var d: String = _diff(g, w, "%s at %s x %s: %s" % [what, JsNumber.to_str(want["w"]), JsNumber.to_str(want["h"]), key])
		if d != "":
			check(false, d)
			return false
	return true

# --- The screens laid out ----------------------------------------------------------------------------------------------

func test_the_story_menu_laid_out_as_the_ts_lays_it_out() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var f: Dictionary = Fixtures.load("story_menus/menu")
	var gfx: Array = Fixtures.load("story_menus/gfx")
	var chapters: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	check_eq(chapters.size(), 8, "the TS's eight levels")
	var states: Dictionary = {}
	for s: Dictionary in f["states"]:
		states[s["name"]] = s
	var frames: int = 0
	var bad: int = 0
	for screen: Dictionary in f["screens"]:
		var s: Dictionary = states[screen["state"]]
		var state: Dictionary = _state(s["completed"], s["meters"], s["coins"])
		var scene: StoryMenuScene = StoryMenuScene.new(game, state, chapters, _menu_actions(chapters, state, log_to))
		check_eq(scene.kind, "StoryMenuScene")
		check(scene.pauses_below, "it pauses what is below it")
		check_eq(_order(scene.root, {"bg": scene.bg, "title": scene.title, "sub": scene.sub, "meters": scene.meters,
			"menu": scene.menu.root}), screen["order"], "menu (%s): the drawing order" % screen["state"])
		for want: Dictionary in screen["frames"]:
			scene.resize(want["w"], want["h"])
			frames += 1
			var got: Dictionary = {
				"title": _text(scene.title), "sub": _text(scene.sub), "meters": _text(scene.meters),
				"rows": _rows(scene.menu), "columns": scene.menu.columns, "bg": _fills(scene.bg),
			}
			if not _check_frame(got, want, gfx, "menu (%s)" % screen["state"]):
				bad += 1
				if bad > 5:
					break
		scene.root.free()
	check(frames >= 100, "only %d frames" % frames)
	check_eq(log_to, [], "nothing run while laid out")
	_end(game)


func test_a_level_s_screen_laid_out_as_the_ts_lays_it_out() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var f: Dictionary = Fixtures.load("story_menus/chapter")
	var gfx: Array = Fixtures.load("story_menus/gfx")
	var all: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	all.append(_synthetic(f["synthetic"]))
	var frames: int = 0
	var screens: int = 0
	var bad: int = 0
	for screen: Dictionary in f["screens"]:
		var ch: CampaignTypes.ChapterDef = StoryChaptersFixture.chapter(all, int(screen["chapter"]))
		var state: Dictionary = CampaignRules.new_campaign()
		var done: Array = []
		for id: Variant in screen["completed"]:
			done.append(str(id))
		state["completed"] = done
		var scene: StoryChapterScene = StoryChapterScene.new(game, state, ch, _chapter_actions(log_to))
		check_eq(scene.kind, "StoryChapterScene")
		check(scene.pauses_below, "it pauses what is below it")
		check_eq(_order(scene.root, {"bg": scene.bg, "title": scene.title, "note": scene.note, "menu": scene.menu.root}),
			screen["order"], "level %d (%s): the drawing order" % [ch.number, screen["state"]])
		screens += 1
		for want: Dictionary in screen["frames"]:
			scene.resize(want["w"], want["h"])
			frames += 1
			var got: Dictionary = {
				"title": _text(scene.title), "note": _text(scene.note), "rows": _rows(scene.menu),
				"columns": scene.menu.columns, "bg": _fills(scene.bg),
			}
			if not _check_frame(got, want, gfx, "level %d (%s)" % [ch.number, screen["state"]]):
				bad += 1
				if bad > 5:
					break
		scene.root.free()
	check_eq(screens, 27, "nine levels, three states")
	check(frames >= 250, "only %d frames" % frames)
	check_eq(log_to, [], "nothing run while laid out")
	_end(game)


func test_the_story_pause_laid_out_as_the_ts_lays_it_out() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var f: Dictionary = Fixtures.load("story_menus/pause")
	var gfx: Array = Fixtures.load("story_menus/gfx")
	var configs: Array = f["configs"]
	var frames: int = 0
	var bad: int = 0
	for screen: Dictionary in f["screens"]:
		var c: Array = configs[int(screen["config"])]
		var scene: StoryPauseScene = StoryPauseScene.new(game, _pause_actions(log_to, c[0], c[1], c[2]))
		check_eq(scene.kind, "StoryPauseScene")
		check(scene.pauses_below, "it pauses what is below it")
		check_eq(_order(scene.root, {"dim": scene.dim, "box": scene.box, "title": scene.title, "menu": scene.menu.root}),
			screen["order"], "pause %s: the drawing order" % str(c))
		for want: Dictionary in screen["frames"]:
			scene.resize(want["w"], want["h"])
			frames += 1
			var got: Dictionary = {
				"title": _text(scene.title), "rows": _rows(scene.menu), "columns": scene.menu.columns,
				"dim": _fills(scene.dim), "box": _fills(scene.box),
			}
			if not _check_frame(got, want, gfx, "pause %s" % str(c)):
				bad += 1
				if bad > 5:
					break
		scene.root.free()
	check(frames >= 100, "only %d frames" % frames)
	check_eq(log_to, [], "nothing run while laid out")
	_end(game)

# --- Scripted runs: keys, taps, updates, Back ------------------------------------------------------------------------

func test_the_scripted_runs_do_what_the_ts_does() -> void:
	var runs: Array = Fixtures.load("story_menus/runs")
	var menu_states: Dictionary = {}
	for s: Dictionary in Fixtures.load("story_menus/menu")["states"]:
		menu_states[s["name"]] = s
	var chapters: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	check_eq(runs.size(), 5, "runs")
	for k: int in runs.size():
		var run: Dictionary = runs[k]
		var log_to: Array = []
		var game: Game = _begin(log_to)
		var setup: Dictionary = run["setup"]
		var scene: SvScene
		var menu: Menu
		match str(run["screen"]):
			"menu":
				var s: Dictionary = menu_states[setup["state"]]
				var state: Dictionary = _state(s["completed"], s["meters"], s["coins"])
				var m: StoryMenuScene = StoryMenuScene.new(game, state, chapters, _menu_actions(chapters, state, log_to))
				scene = m
				menu = m.menu
			"chapter":
				var state: Dictionary = CampaignRules.new_campaign()
				var done: Array = []
				for id: Variant in setup["completed"]:
					done.append(str(id))
				state["completed"] = done
				var c: StoryChapterScene = StoryChapterScene.new(game, state,
					StoryChaptersFixture.chapter(chapters, int(setup["chapter"])), _chapter_actions(log_to))
				scene = c
				menu = c.menu
			"pause":
				var p: StoryPauseScene = StoryPauseScene.new(game, _pause_actions(log_to, setup["skip"], setup["muted"],
					setup["label"]))
				scene = p
				menu = p.menu
		var ops: Array = run["ops"]
		var states: Array = run["states"]
		for i: int in ops.size():
			var op: Array = ops[i]
			log_to.clear()
			match str(op[0]):
				"resize":
					scene.resize(op[1], op[2])
				"key":
					game.input.trigger(op[1])
				"update":
					game.input.update(DT)
					scene.update(DT)
				"tap":
					game.input.push_tap(op[1], op[2])
				"back":
					scene.back()
			var got: Array = [log_to.duplicate(), menu.selected, _labels(menu)]
			var d: String = _diff(got, states[i], "run %d (%s), op %d %s" % [k, run["screen"], i, str(op)])
			if d != "":
				check(false, d)
				break
		scene.root.free()
		_end(game)

# --- Each row's action, called directly --------------------------------------------------------------------------------

func test_every_row_of_the_story_menu_runs_its_action_and_a_locked_level_plays_empty() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var chapters: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	for s: Dictionary in Fixtures.load("story_menus/menu")["states"]:
		var state: Dictionary = _state(s["completed"], s["meters"], s["coins"])
		var scene: StoryMenuScene = StoryMenuScene.new(game, state, chapters, _menu_actions(chapters, state, log_to))
		var want: Array[String] = []
		if (s["completed"] as Array).size() > 0:
			want.append("cont")
		var unlocked: Callable = _unlocked(chapters, state)
		for ch: CampaignTypes.ChapterDef in chapters:
			want.append("play:%d" % ch.number if unlocked.call(ch) else "sound:empty")
		want.append_array(["book", "back"] as Array[String])
		var got: Array[String] = []
		for r: SvMenuButton in scene.menu.rows:
			log_to.clear()
			r.item.action.call()
			check_eq(log_to.size(), 1, "%s: one call" % _label(r.text))
			got.append(str(log_to[0]) if log_to.size() > 0 else "")
		check_eq(got, want, "state %s" % s["name"])
		scene.root.free()
	_end(game)


func test_every_row_of_a_level_s_screen_runs_its_action_and_a_locked_scene_plays_empty() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	for ch: CampaignTypes.ChapterDef in StoryChaptersFixture.chapters():
		for done_every: int in [0, 1, 2]:
			# 0: nothing done; 1: every scene but the last; 2: every other scene, from the first.
			var state: Dictionary = CampaignRules.new_campaign()
			var completed: Array = []
			for k: int in ch.sub_levels.size():
				if (done_every == 1 and k < ch.sub_levels.size() - 1) or (done_every == 2 and k % 2 == 0):
					completed.append(ch.sub_levels[k].id)
			state["completed"] = completed
			var scene: StoryChapterScene = StoryChapterScene.new(game, state, ch, _chapter_actions(log_to))
			var want: Array[String] = []
			var first_open: bool = true
			for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
				var done: bool = completed.has(sub.id)
				var open: bool = done or first_open
				if not done:
					first_open = false
				want.append("play:" + sub.id if open else "sound:empty")
			want.append("back")
			var got: Array[String] = []
			for r: SvMenuButton in scene.menu.rows:
				log_to.clear()
				r.item.action.call()
				got.append(str(log_to[0]) if log_to.size() == 1 else str(log_to))
			check_eq(got, want, "level %d, case %d" % [ch.number, done_every])
			scene.root.free()
	_end(game)


func test_every_row_of_the_story_pause_runs_its_action_sound_and_text_refresh_their_labels() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	for skip: bool in [true, false]:
		var scene: StoryPauseScene = StoryPauseScene.new(game, _pause_actions(log_to, skip, false, "NORMAL"))
		var want: Array[String] = ["resume", "restart", "skip", "book", "sound", "textSpeed", "controls", "menu"]
		if not skip:
			want.remove_at(2)
		var got: Array[String] = []
		for r: SvMenuButton in scene.menu.rows:
			log_to.clear()
			r.item.action.call()
			got.append(str(log_to[0]) if log_to.size() == 1 else str(log_to))
		check_eq(got, want, "skip %s" % skip)
		# SOUND and TEXT ran once each: their labels were refreshed.
		check_eq(_labels(scene.menu).slice(4 if skip else 3, 6 if skip else 5), ["SOUND: OFF", "TEXT: FAST"],
			"the labels after SOUND and TEXT")
		scene.root.free()
	_end(game)

# --- Back, Escape, MENU and the 0.3 s ---------------------------------------------------------------------------------

func test_back_escape_and_menu_on_each_screen_and_the_menus_wait_0_3_s() -> void:
	var log_to: Array = []
	var game: Game = _begin(log_to)
	var chapters: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	var state: Dictionary = CampaignRules.new_campaign()
	var input: SvInput = game.input
	# The story menu: Back and Escape ('back') go back; MENU does nothing; a pick waits 0.3 s.
	var m: StoryMenuScene = StoryMenuScene.new(game, state, chapters, _menu_actions(chapters, state, log_to))
	m.resize(216, 400)
	m.back()
	check_eq(log_to, ["back"], "menu: Back")
	log_to.clear()
	input.trigger("back")
	input.update(DT)
	m.update(DT)
	check_eq(log_to, ["back"], "menu: Escape")
	log_to.clear()
	input.trigger("menu")
	input.update(DT)
	m.update(DT)
	check_eq(log_to, [], "menu: MENU does nothing")
	# Taps wait in the queue until the menu takes input (time over 0.3 s: 18 steps of 1/60 are not over it).
	input.consume("menu")
	input.push_tap(108, 77)
	for k: int in 15:
		input.update(DT)
		m.update(DT)
	check_eq(log_to, [], "menu: nothing before 0.3 s")
	input.update(DT)
	m.update(DT)
	check_eq(log_to, [], "menu: the 18th step's time is not over 0.3")
	input.update(DT)
	m.update(DT)
	check_eq(log_to, ["play:1"], "menu: the tap on level 1 once the time is over 0.3 s")
	m.root.free()
	# A level's screen: Back, Escape and MENU go back.
	log_to.clear()
	var c: StoryChapterScene = StoryChapterScene.new(game, state, chapters[0], _chapter_actions(log_to))
	c.resize(216, 400)
	c.back()
	for action: String in ["back", "menu"]:
		input.trigger(action)
		input.update(DT)
		c.update(DT)
	check_eq(log_to, ["back", "back", "back"], "chapter: Back, Escape, MENU")
	c.root.free()
	# The story pause: Back, Escape and MENU resume; no wait before a pick.
	log_to.clear()
	var p: StoryPauseScene = StoryPauseScene.new(game, _pause_actions(log_to, true, false, "NORMAL"))
	p.resize(216, 400)
	p.back()
	for action: String in ["back", "menu"]:
		input.trigger(action)
		input.update(DT)
		p.update(DT)
	input.trigger("confirm")
	input.update(DT)
	p.update(DT)
	check_eq(log_to, ["resume", "resume", "resume", "resume"], "pause: Back, Escape, MENU and RESUME at once")
	p.root.free()
	_end(game)
