extends TestCase
## Godot-only (no TS test lays these screens out or runs them): the walk's overlays against the TS, from the fixtures
## walk_overlays/* (scripts/godot/dump/walk_overlays.dump.ts, made in the harness's Chromium on the booted game):
## - `screens`: BriefingScene (the keys' hint; touch with PUSH STICK, the left hand with TAP ON/OFF, HOLD), PauseScene
##   (with and without SKIP SCENE), GameOverScene and LevelEndScene (four results: alone, the story's CONTINUE with its
##   coins, a level 12 with NEXT and no coins, nothing at all) built on a Game and resized through the same views in
##   the same order, upright, short, sideways and upright again: every text's place, visibility, content, size and style
##   (scale, wrap width, line gap, alignment: GOOD BOY! and LEVEL N COMPLETE split on a tablet held sideways and put
##   back), every star's place, scale and texture, what the boxes and the panel paint (against PIXI's fill
##   instructions) and the menus' rows. Only + - * /, floor, ceil, Math.round and Math.max/min make these numbers:
##   exact (check_bits; a node's float32 position holds them exactly: whole or half pixels).
## - `level_end_runs`: the Level End stepped (dt 1/60, the input's update first, as Game steps): the figures one by
##   one, the stars popping with their textures and shrinking scales, onStar's calls, the bonuses, the score, NEW BEST's
##   blink and the menu; a 'confirm' press skips ahead (sideways and upright).
## - `game_over_run`: the title's jitter (Math.random, the harness's stream seeded as SvRandom.seed) and the menu's delay.
## - `briefing_run`: the prompt's blink and the presses (one too early, one taken).
## - `snap_runs`: "You've been supervillained" at three views and seeds: the logo's size, the burst (each spark's
##   sprite, tint, place, speed, life, spin and place among the others), then every step the stage's shaken place, the
##   logo's and the halo's scales and alphas, the flash and the end (after SV.HOLD, or a 'confirm' press once
##   SV.SKIP_AFTER is past; one too early), the sparks every 10 steps. The sparks' doubles (cos and sin) are compared
##   within 1e-6, as the traces compare continuous fields; a node's scale and alpha (float32) within 1e-6 too.
## - `input_runs`: each screen stepped with keys, taps and the Back button scripted step by step (the pause upright with
##   SKIP SCENE and sideways without, Game Over, the Level End alone and the story's held sideways, the briefing by
##   touch and by keys, the snap): every step the actions run so far, the menu's selection, its rows' labels (SOUND's
##   redrawn) and visibility, or the briefing's prompt and the snap's stage: which inputs each screen reads, when, and
##   what a press left in the queue (its ACTION_TTL) or a tap waiting for a hidden menu does once it shows.
## A Game is built headless outside the tree (Storage in a scratch folder), the textures registered as the game
## registers them; every scene's root is freed at the end.

const SCRATCH: String = "user://test-storage/walk-overlays/"
const DT: float = 1.0 / 60.0


func _init() -> void:
	# The stars and the sparkles, built as the game builds them.
	if not Textures.textures.has("star_0") or not Textures.textures.has("sparkle_0"):
		Build.build_global_textures("current")


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	return Game.new()


func _end(game: Game) -> void:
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


# --- Building the screens as the dump does ---------------------------------------------------------------------------

## The dump's `stats(score, extra)`.
static func _stats(score: float, extra: Dictionary = {}) -> Scoring.LevelStats:
	var s: Scoring.LevelStats = Scoring.new_stats(3)
	s.score = score
	s.pees = 7
	s.poops = 5
	s.treats = 23
	s.coins = 4
	s.marks = 0
	s.lives = 3
	s.time = 187.6
	s.bark_hits = 2
	for k: String in extra:
		s.set(k, extra[k])
	return s


static func _result(stats: Scoring.LevelStats, health: float, stars: float, time_bonus: float, star_bonus: float,
		total: float, new_best: bool, coins_total: Variant, has_next: bool, next_label: Variant) -> LevelEndScene.LevelResult:
	var r: LevelEndScene.LevelResult = LevelEndScene.LevelResult.new()
	r.stats = stats
	r.health = health
	r.stars = stars
	r.time_bonus = time_bonus
	r.star_bonus = star_bonus
	r.total = total
	r.new_best = new_best
	r.coins_total = coins_total
	r.has_next = has_next
	r.next_label = next_label
	return r


## The dump's RESULTS: [level number, result].
static func _results(build: String) -> Array:
	match build:
		"alone":
			return [1.0, _result(_stats(1234.5), 0.874, 3.5, 120, 350, 1704, true, null, false, "CONTINUE")]
		"story":
			return [1.0, _result(_stats(87, {"coins": 12.0, "time": 59.99}), 0.335, 1, 0, 100, 187, false, 41.0, true,
				"CONTINUE")]
		"next":
			return [12.0, _result(_stats(0, {"pees": 0.0, "poops": 0.0, "treats": 0.0, "coins": 0.0, "time": 3600.0}), 1, 5,
				99999, 500, 100499, true, 0.0, true, null)]
		"none":
			return [3.0, _result(_stats(5), 0, 0, 3, 0, 8, false, null, false, null)]
	return []


static func _level_end(game: Game, build: String) -> LevelEndScene:
	var lr: Array = _results(build)
	var noop: Callable = func() -> void: pass
	return LevelEndScene.new(game, {"number": lr[0]}, lr[1], {"next": noop, "retry": noop, "quit": noop})


## A fresh SvInput on the game, its touch fields set (the dump's `new Input()` with usingTouch, leftHanded, runMode).
static func _input(game: Game, touch: bool = false, left: bool = false, run: String = "stick") -> SvInput:
	var input: SvInput = SvInput.new()
	input.using_touch = touch
	input.left_handed = left
	input.run_mode = run
	game.input = input
	return input


static func _pause(game: Game, skip: bool) -> PauseScene:
	_input(game)
	var noop: Callable = func() -> void: pass
	return PauseScene.new(game, {
		"toggle_sound": noop,
		"muted": func() -> bool: return false,
		"music": func() -> float: return 0.7,
		"cycle_music": noop,
		"sounds": func() -> float: return 0.4,
		"cycle_sounds": noop,
		"resume": noop,
		"restart": noop,
		"controls": noop,
		"quit": noop,
		"skip": noop if skip else Callable(),
	})


func _build(game: Game, name: String) -> Overlay:
	var noop: Callable = func() -> void: pass
	match name:
		"briefing-keys":
			_input(game)
			return BriefingScene.new(game, noop)
		"briefing-stick":
			_input(game, true, false, "stick")
			return BriefingScene.new(game, noop)
		"briefing-left-toggle":
			_input(game, true, true, "toggle")
			return BriefingScene.new(game, noop)
		"briefing-hold":
			_input(game, true, false, "hold")
			return BriefingScene.new(game, noop)
		"pause":
			return _pause(game, false)
		"pause-skip":
			return _pause(game, true)
		"game_over":
			_input(game)
			return GameOverScene.new(game, _stats(4321.9), {"retry": noop, "quit": noop})
	if name.begins_with("level_end-"):
		_input(game)
		return _level_end(game, name.substr("level_end-".length()))
	check(false, "no screen %s" % name)
	return null


# --- What a screen shows -----------------------------------------------------------------------------------------------

static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for span: Dictionary in t.content:
		out += str(span["text"])
	return out


## [x, y, visible, text, textWidth, textHeight, scale, maxWidth, lineGap, align].
func _check_text(t: PixelText, want: Array, what: String) -> void:
	check_bits(t.position.x, want[0], "%s: x" % what)
	check_bits(t.position.y, want[1], "%s: y" % what)
	check_eq(t.visible, want[2], "%s: visible" % what)
	check_eq(_text_of(t), want[3], "%s: text" % what)
	check_bits(t.text_width, want[4], "%s: text width" % what)
	check_bits(t.text_height, want[5], "%s: text height" % what)
	check_bits(float(t.style["scale"]), want[6], "%s: scale" % what)
	check_bits(float(t.style["max_width"]), want[7], "%s: max width" % what)
	check_bits(float(t.style["line_gap"]), want[8], "%s: line gap" % what)
	check_eq(t.style["align"], want[9], "%s: align" % what)


func _check_fills(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.fills.size(), want.size(), "%s: fills" % what)
	for k: int in mini(g.fills.size(), want.size()):
		var f: SvGraphics.Fill = g.fills[k]
		var w: Array = want[k]
		check_bits(f.color, w[0], "%s: fill %d colour" % [what, k])
		check_bits(f.alpha, w[1], "%s: fill %d alpha" % [what, k])
		var rects: Array = w[2]
		check_eq(f.shapes.size(), rects.size(), "%s: fill %d rects" % [what, k])
		for j: int in mini(f.shapes.size(), rects.size()):
			var r: SvGraphics.RectShape = f.shapes[j]
			var rw: Array = rects[j]
			var got: Array[float] = [r.x, r.y, r.w, r.h]
			for i: int in 4:
				check_bits(got[i], rw[i], "%s: fill %d rect %d [%d]" % [what, k, j, i])


## [visible, [[boxX, boxY, boxW, boxH, label, color, textX, textY], ...]].
func _check_menu(menu: Menu, want: Array, what: String) -> void:
	check_eq(menu.root.visible, want[0], "%s: menu visible" % what)
	var rows: Array = want[1]
	check_eq(menu.rows.size(), rows.size(), "%s: rows" % what)
	for k: int in mini(menu.rows.size(), rows.size()):
		var r: SvMenuButton = menu.rows[k]
		var w: Array = rows[k]
		var row: String = "%s, row %d" % [what, k]
		check_bits(r.box_x, w[0], "%s: boxX" % row)
		check_bits(r.box_y, w[1], "%s: boxY" % row)
		check_bits(r.box_w, w[2], "%s: boxW" % row)
		check_bits(r.box_h, w[3], "%s: boxH" % row)
		check_eq(_text_of(r.text), w[4], "%s: label" % row)
		check_eq(r.text.style["color"], w[5], "%s: colour" % row)
		check_bits(r.text.position.x, w[6], "%s: label x" % row)
		check_bits(r.text.position.y, w[7], "%s: label y" % row)


## Which star texture a Level End star shows (0, 1, 2), -1 for another.
static func _star_variant(tex: Textures.Tex) -> int:
	for v: int in 3:
		if tex == Textures.textures.get_tex(Manifest.sprite_name("star", v)):
			return v
	return -1


func _check_parts(kind: String, scene: Overlay, parts: Dictionary, at: String) -> void:
	match kind:
		"briefing":
			var b: BriefingScene = scene
			_check_fills(b.panel, parts["panel"], "%s: panel" % at)
			_check_text(b.text, parts["text"], "%s: text" % at)
			_check_text(b.prompt, parts["prompt"], "%s: prompt" % at)
			_check_text(b.hint, parts["hint"], "%s: hint" % at)
		"pause":
			var p: PauseScene = scene
			_check_fills(p.box, parts["box"], "%s: box" % at)
			_check_text(p.title, parts["title"], "%s: title" % at)
			_check_menu(p.menu, parts["menu"], at)
		"game_over":
			var g: GameOverScene = scene
			_check_text(g.title, parts["title"], "%s: title" % at)
			_check_text(g.msg, parts["msg"], "%s: msg" % at)
			_check_text(g.score, parts["score"], "%s: score" % at)
			_check_menu(g.menu, parts["menu"], at)
		"level_end":
			var e: LevelEndScene = scene
			_check_fills(e.box, parts["box"], "%s: box" % at)
			_check_text(e.title, parts["title"], "%s: title" % at)
			_check_text(e.subtitle, parts["subtitle"], "%s: subtitle" % at)
			var lines: Array = parts["lines"]
			check_eq(e.lines.size(), lines.size(), "%s: lines" % at)
			for k: int in mini(e.lines.size(), lines.size()):
				_check_text(e.lines[k], lines[k], "%s: line %d" % [at, k])
			var stars: Array = parts["stars"]
			check_eq(e.stars.size(), stars.size(), "%s: stars" % at)
			for k: int in mini(e.stars.size(), stars.size()):
				var s: Array = stars[k]
				check_bits(e.stars[k].position.x, s[0], "%s: star %d x" % [at, k])
				check_bits(e.stars[k].position.y, s[1], "%s: star %d y" % [at, k])
				check_bits(e.star_scales[k], s[2], "%s: star %d scale" % [at, k])
				check_bits(e.stars[k].scale.x, s[2], "%s: star %d node scale" % [at, k])
				check_eq(_star_variant(e.star_textures[k]), int(s[3]), "%s: star %d texture" % [at, k])
			_check_text(e.bonus, parts["bonus"], "%s: bonus" % at)
			_check_text(e.total, parts["total"], "%s: total" % at)
			_check_text(e.best, parts["best"], "%s: best" % at)
			_check_menu(e.menu, parts["menu"], at)
		_:
			check(false, "a part kind %s" % kind)


func test_the_overlays_laid_out_as_the_ts_lays_them_out() -> void:
	var game: Game = _begin()
	var f: Dictionary = Fixtures.load("walk_overlays/screens")
	var screens: Array = f["screens"]
	check_eq(screens.size(), 11, "screens in the fixture")
	var frames: int = 0
	for c: Dictionary in screens:
		var name: String = c["name"]
		var kind: String = c["kind"]
		var scene: Overlay = _build(game, name)
		if scene == null:
			continue
		check_eq(scene.kind, {"briefing": "BriefingScene", "pause": "PauseScene", "game_over": "GameOverScene",
			"level_end": "LevelEndScene"}[kind], name)
		for fr: Dictionary in c["frames"]:
			scene.resize(fr["w"], fr["h"])
			frames += 1
			_check_parts(kind, scene, fr["parts"], "%s at %s x %s" % [name, fr["w"], fr["h"]])
		scene.root.free()
	check(frames >= 150, "only %d frames" % frames)
	_end(game)


# --- Runs ---------------------------------------------------------------------------------------------------------------

func test_level_end_runs_as_the_ts_runs_them() -> void:
	var game: Game = _begin()
	var runs: Array = Fixtures.load("walk_overlays/level_end_runs")
	check_eq(runs.size(), 4, "runs")
	for run: Dictionary in runs:
		var build: String = run["build"]
		var view: Array = run["view"]
		var confirm_at: Variant = run["confirmAt"]
		var input: SvInput = _input(game)
		var scene: LevelEndScene = _level_end(game, build)
		var state: Dictionary = {"step": 0, "calls": []}
		scene.on_star = func(k: float) -> void: (state["calls"] as Array).append([float(state["step"]), k])
		scene.resize(view[0], view[1])
		var steps: Array = run["steps"]
		var bad: int = 0
		for step: int in steps.size():
			state["step"] = step
			if confirm_at != null and step == int(confirm_at):
				input.trigger("confirm")
			input.update(DT)
			scene.update(DT)
			var want: Array = steps[step]
			var lines: String = ""
			for l: PixelText in scene.lines:
				lines += "1" if l.visible else "0"
			var stars: Array = []
			for k: int in scene.stars.size():
				stars.append([float(_star_variant(scene.star_textures[k])), scene.star_scales[k]])
			var got: Array = [lines, stars, scene.bonus.visible, scene.total.visible, scene.best.visible,
				scene.menu.root.visible]
			var same: bool = got[0] == want[0] and got[2] == want[2] and got[3] == want[3] and got[4] == want[4] \
				and got[5] == want[5]
			var want_stars: Array = want[1]
			for k: int in 5:
				var ws: Array = want_stars[k]
				var gs: Array = stars[k]
				same = same and float(gs[0]) == float(ws[0]) and JsNumber.raw(float(gs[1])) == JsNumber.raw(float(ws[1]))
				same = same and JsNumber.raw(scene.stars[k].scale.x) == JsNumber.raw(float(JsMath.fround(float(ws[1]))))
			if not same:
				bad += 1
				if bad <= 3:
					check_eq(str(got), str(want), "%s, step %d" % [build, step])
		check_eq(bad, 0, "%s: steps" % build)
		check_eq(str(state["calls"]), str(run["stars"]), "%s: onStar's calls" % build)
		scene.on_star = Callable()
		scene.root.free()
	_end(game)


func test_game_over_s_jitter_and_menu_as_the_ts_runs_them() -> void:
	var game: Game = _begin()
	var run: Dictionary = Fixtures.load("walk_overlays/game_over_run")
	var input: SvInput = _input(game)
	SvRandom.seed(run["seed"])
	var noop: Callable = func() -> void: pass
	var scene: GameOverScene = GameOverScene.new(game, _stats(10), {"retry": noop, "quit": noop})
	scene.resize(216, 400)
	var steps: Array = run["steps"]
	check_eq(steps.size(), int(run["n"]), "steps")
	var jitters: int = 0
	for k: int in steps.size():
		input.update(DT)
		scene.update(DT)
		var want: Array = steps[k]
		check_bits(scene.title.position.x, want[0], "step %d: the title's x" % k)
		check_eq(scene.menu.root.visible, want[1], "step %d: the menu" % k)
		if float(want[0]) != 108:
			jitters += 1
	check(jitters > 5, "the run jitters (%d)" % jitters)
	scene.root.free()
	_end(game)


func test_the_briefing_s_prompt_and_presses_as_the_ts_runs_them() -> void:
	var game: Game = _begin()
	var run: Dictionary = Fixtures.load("walk_overlays/briefing_run")
	var input: SvInput = _input(game, true)
	var goes: Array[int] = [0]
	var scene: BriefingScene = BriefingScene.new(game, func() -> void: goes[0] += 1)
	scene.resize(216, 400)
	var presses: Array = run["presses"]
	var steps: Array = run["steps"]
	for k: int in steps.size():
		if presses.has(float(k)):
			input.trigger("confirm")
		input.update(DT)
		scene.update(DT)
		var want: Array = steps[k]
		check_eq(scene.prompt.visible, want[0], "step %d: the prompt" % k)
		check_eq(goes[0], int(want[1]), "step %d: the presses taken" % k)
	scene.root.free()
	_end(game)


func test_the_snap_as_the_ts_runs_it() -> void:
	var game: Game = _begin()
	var runs: Array = Fixtures.load("walk_overlays/snap_runs")
	check_eq(runs.size(), 3, "runs")
	var variants: Array[String] = [Manifest.sprite_name("star", 0), Manifest.sprite_name("star", 1),
		Manifest.sprite_name("star", 2), Manifest.sprite_name("sparkle")]
	for run: Dictionary in runs:
		var view: Array = run["view"]
		var at: String = "%s x %s" % [view[0], view[1]]
		var confirm_at: Variant = run["confirmAt"]
		var input: SvInput = _input(game)
		var done: Array[int] = [0]
		var scene: SupervillainedScene = SupervillainedScene.new(game, func() -> void: done[0] += 1)
		check_eq(scene.kind, "SupervillainedScene")
		check(scene.pauses_below, "pauses the scenes below")
		check(scene.art != null, "the logo loaded")
		scene.resize(view[0], view[1])
		var logo: Array = run["logo"]
		check_eq([float(scene.logo.texture.get_width()), float(scene.logo.texture.get_height())], logo, "%s: the logo's size" % at)
		SvRandom.seed(run["seed"])
		var steps: Array = run["steps"]
		var sparks: Array = run["sparks"]
		var next_sparks: int = 0
		var bad: int = 0
		for k: int in steps.size():
			if confirm_at != null and k == int(confirm_at):
				input.trigger("confirm")
			input.update(DT)
			scene.update(DT)
			if k == 0:
				_check_burst(scene, run["burst"], variants, at)
			var want: Array = steps[k]
			var ok: bool = scene.stage.position.x == float(want[0]) and scene.stage.position.y == float(want[1]) \
				and scene.stage.visible == want[2] and absf(scene.logo.scale.x - float(want[3])) <= 1e-6 \
				and absf(scene.glow.scale.x - float(want[4])) <= 1e-6 and absf(scene.glow.modulate.a - float(want[5])) <= 1e-6 \
				and absf(scene.flash.modulate.a - float(want[6])) <= 1e-6 and done[0] == int(want[7])
			if not ok:
				bad += 1
				if bad <= 3:
					check_eq(str([scene.stage.position.x, scene.stage.position.y, scene.stage.visible, scene.logo.scale.x,
						scene.glow.scale.x, scene.glow.modulate.a, scene.flash.modulate.a, done[0]]), str(want),
						"%s, step %d" % [at, k])
			if next_sparks < sparks.size() and int((sparks[next_sparks] as Array)[0]) == k:
				_check_sparks(scene, (sparks[next_sparks] as Array)[1], "%s, step %d" % [at, k])
				next_sparks += 1
		check_eq(bad, 0, "%s: steps" % at)
		check_eq(next_sparks, sparks.size(), "%s: every sparks record reached" % at)
		scene.exit()
		check(scene.glow_blur.materials.is_empty(), "%s: exit destroys the halo's blur" % at)
		scene.root.free()
	_end(game)


## The burst after the first step: [variant, tint, x, y, vx, vy, life, spin, index among the sparks' sprites] each.
func _check_burst(scene: SupervillainedScene, burst: Array, variants: Array[String], at: String) -> void:
	var list: Array[SupervillainedScene.Spark] = scene.sparks.sparks
	check_eq(list.size(), burst.size(), "%s: sparks" % at)
	for k: int in mini(list.size(), burst.size()):
		var p: SupervillainedScene.Spark = list[k]
		var w: Array = burst[k]
		var what: String = "%s: spark %d" % [at, k]
		var variant: int = -1
		for v: int in variants.size():
			if p.s.texture == Textures.textures.get_tex(variants[v]).texture:
				variant = v
		check_eq(variant, int(w[0]), "%s: texture" % what)
		check_eq(float(p.s.self_modulate.to_rgba32() >> 8), float(w[1]), "%s: tint" % what)
		check_near(p.x, w[2], "%s: x" % what)
		check_near(p.y, w[3], "%s: y" % what)
		check_near(p.vx, w[4], "%s: vx" % what)
		check_near(p.vy, w[5], "%s: vy" % what)
		check_bits(p.life, w[6], "%s: life" % what)
		check_bits(p.spin, w[7], "%s: spin" % what)
		check_eq(scene.sparks.get_children().find(p.s), int(w[8]), "%s: place among the sprites" % what)


## The sparks every SPARK_EVERY steps: [x, y, rotation, alpha, visible] each (doubles within 1e-6).
func _check_sparks(scene: SupervillainedScene, want: Array, at: String) -> void:
	var list: Array[SupervillainedScene.Spark] = scene.sparks.sparks
	check_eq(list.size(), want.size(), "%s: sparks" % at)
	var bad: int = 0
	for k: int in mini(list.size(), want.size()):
		var p: SupervillainedScene.Spark = list[k]
		var w: Array = want[k]
		var ok: bool = absf(p.x - float(w[0])) <= 1e-6 and absf(p.y - float(w[1])) <= 1e-6 \
			and absf(p.rot - float(w[2])) <= 1e-6 and absf(p.s.modulate.a - float(w[3])) <= 1e-6 and p.s.visible == w[4]
		if not ok:
			bad += 1
			if bad <= 2:
				check_eq(str([p.x, p.y, p.rot, p.s.modulate.a, p.s.visible]), str(w), "%s: spark %d" % [at, k])
	check_eq(bad, 0, "%s: sparks off" % at)


# --- Input runs: presses, taps and the Back button --------------------------------------------------------------------

## The calls the pause run counts, in the fixture's order (the dump's PAUSE_CALLS); the levels its sound rows read.
const PAUSE_CALLS: Array[String] = ["resume", "restart", "skip", "controls", "quit", "toggleSound", "cycleMusic",
	"cycleSounds"]
const MUSIC_LEVELS: Array[float] = [0.7, 1.0, 0.0]
const SOUNDS_LEVELS: Array[float] = [0.4, 0.0, 1.0]


## The dump's `counter`: calls counted per action (a Dictionary the actions' lambdas share by reference, never the
## Calls itself), written comma-separated in the order of `keys`.
class Calls:
	extends RefCounted
	var keys: Array[String]
	var calls: Dictionary[String, int] = {}

	func _init(p_keys: Array[String]) -> void:
		keys = p_keys
		for k: String in keys:
			calls[k] = 0

	func count(k: String) -> Callable:
		var c: Dictionary[String, int] = calls
		return func() -> void: c[k] += 1

	func text() -> String:
		var parts: PackedStringArray = []
		for k: String in keys:
			parts.append(str(calls[k]))
		return ",".join(parts)


static func _labels_of(menu: Menu) -> String:
	var parts: PackedStringArray = []
	for r: SvMenuButton in menu.rows:
		parts.append(_text_of(r.text))
	return "|".join(parts)


## The dump's `runPresses`: before each step its presses (the actions triggered in order, a tap, the scene's back()),
## then the input's update and the scene's; `row` after each step.
static func _run_presses(input: SvInput, scene: SvScene, presses: Array, n: int, row: Callable) -> Array:
	var out: Array = []
	for k: int in n:
		for p: Dictionary in presses:
			if int(p["step"]) != k:
				continue
			for a: Variant in p.get("keys", []):
				input.trigger(str(a))
			if p.has("tap"):
				var tap: Array = p["tap"]
				input.push_tap(float(tap[0]), float(tap[1]))
			if p.get("back", false):
				scene.back()
		input.update(DT)
		scene.update(DT)
		out.append(row.call())
	return out


## A recorded row and the fixture's are the same: numbers by value (JSON's are floats), strings and booleans exactly.
static func _same_row(got: Array, want: Array) -> bool:
	if got.size() != want.size():
		return false
	for i: int in got.size():
		var g: Variant = got[i]
		var w: Variant = want[i]
		if g is float or g is int:
			if not (w is float or w is int) or float(g) != float(w):
				return false
		elif typeof(g) != typeof(w) or g != w:
			return false
	return true


func test_the_overlays_take_presses_taps_and_back_as_the_ts_does() -> void:
	var game: Game = _begin()
	var runs: Array = Fixtures.load("walk_overlays/input_runs")
	check_eq(runs.size(), 8, "runs")
	for run: Dictionary in runs:
		var screen: String = run["screen"]
		var build: String = run["build"]
		var view: Array = run["view"]
		var at: String = "%s %s at %s x %s" % [screen, build, view[0], view[1]]
		var input: SvInput = _input(game, screen == "briefing" and build == "touch")
		var c: Calls
		var scene: SvScene
		var row: Callable
		match screen:
			"pause":
				c = Calls.new(PAUSE_CALLS)
				var cc: Dictionary[String, int] = c.calls
				var pause: PauseScene = PauseScene.new(game, {
					"toggle_sound": c.count("toggleSound"),
					"muted": func() -> bool: return cc["toggleSound"] % 2 == 1,
					"music": func() -> float: return MUSIC_LEVELS[cc["cycleMusic"] % 3],
					"cycle_music": c.count("cycleMusic"),
					"sounds": func() -> float: return SOUNDS_LEVELS[cc["cycleSounds"] % 3],
					"cycle_sounds": c.count("cycleSounds"),
					"resume": c.count("resume"),
					"restart": c.count("restart"),
					"controls": c.count("controls"),
					"quit": c.count("quit"),
					"skip": c.count("skip") if build == "skip" else Callable(),
				})
				scene = pause
				var m: Menu = pause.menu
				row = func() -> Array: return [c.text(), m.selected, _labels_of(m), m.root.visible]
			"game_over":
				c = Calls.new(["retry", "quit"] as Array[String])
				var over: GameOverScene = GameOverScene.new(game, _stats(10), {"retry": c.count("retry"), "quit": c.count("quit")})
				scene = over
				var m: Menu = over.menu
				row = func() -> Array: return [c.text(), m.selected, _labels_of(m), m.root.visible]
				# The title's jitter draws (the dump seeds its stream with 11); nothing the run records reads them.
				SvRandom.seed(11)
			"level_end":
				c = Calls.new(["next", "retry", "quit"] as Array[String])
				var lr: Array = _results(build)
				var end: LevelEndScene = LevelEndScene.new(game, {"number": lr[0]}, lr[1], {"next": c.count("next"),
					"retry": c.count("retry"), "quit": c.count("quit")})
				scene = end
				var m: Menu = end.menu
				row = func() -> Array: return [c.text(), m.selected, _labels_of(m), m.root.visible]
			"briefing":
				c = Calls.new(["go"] as Array[String])
				var brief: BriefingScene = BriefingScene.new(game, c.count("go"))
				scene = brief
				var prompt: PixelText = brief.prompt
				row = func() -> Array: return [c.text(), prompt.visible]
			"snap":
				c = Calls.new(["done"] as Array[String])
				var snap: SupervillainedScene = SupervillainedScene.new(game, c.count("done"))
				scene = snap
				var stage: Node2D = snap.stage
				row = func() -> Array: return [c.text(), stage.visible]
			_:
				check(false, "a screen %s" % screen)
				continue
		scene.resize(view[0], view[1])
		if screen == "snap":
			# The dump seeds after the resize (the art's layout); no draw happens before the first update.
			SvRandom.seed(12)
		var got: Array = _run_presses(input, scene, run["presses"], int(run["n"]), row)
		var steps: Array = run["steps"]
		check_eq(got.size(), steps.size(), "%s: steps" % at)
		var bad: int = 0
		for k: int in mini(got.size(), steps.size()):
			if not _same_row(got[k], steps[k]):
				bad += 1
				if bad <= 3:
					check_eq(str(got[k]), str(steps[k]), "%s, step %d" % [at, k])
		check_eq(bad, 0, "%s: steps off" % at)
		scene.exit()
		scene.root.free()
	_end(game)
