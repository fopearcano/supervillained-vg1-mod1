## New, no TS twin: the page vocabulary of scripts/screenshot.mjs (and of scripts/capture_environment_screens.mjs and
## scripts/captureExitLandmarks.mjs) for the screens runner's scenario helpers (phase 15): each helper,
## `godot/src/automation/screens_<area>.gd`, extends this class and plays the TS scenarios of its area
## (ScreensRunner.TS_SCENARIOS names them), recipe for recipe, through these helpers:
## - the page: `open_game(query)` (the TS's `openGame(browser, query)`: a fresh page, its storage empty, at that query,
##   then 300 ms), `close_page()` (nothing: the next `open_game` starts afresh), `wait(ms)` (a wall-clock wait as steps,
##   60 a second, the leftover carried), `until(pred, ms, what)` (page.waitForFunction: `pred` asked before every
##   step, at most that many ms of steps);
## - the input, as the TS's page gives it: `tap(cx, cy)` (page.touchscreen.tap at a window point: CSS px, the window
##   being the TS's viewport), `tap_middle()`, `middle_at()`, `thumb_at()`, `tap_game(lx, ly)` (a tap at a logical
##   point), the mouse (`mouse_move(cx, cy, steps)`, `mouse_down()`, `mouse_up()`, `mouse_click(cx, cy)`), the keyboard
##   (`key_down(code)`, `key_up(code)`, `key_press(code)`, `hold_keys(codes, ms)`: KeyboardEvent.codes, through the
##   game's own keyboard as a real key reaches it, Game._input -> SvInput.handle_event), `advance(n, gap)` (Space n
##   times);
## - the story: `story_state()` (`__sv.top().debugState?.() ?? constructor.name`), `skip_to(kind, nth)` (140 ms between
##   skips, at most 60), `joystick_walk(goal, ms, near)` (the touch joystick steered by the mouse toward a marker or a
##   grid point, 400 ms a leg);
## - the shot: `shot(name)` (ScreensRunner.shot: the logical view saved as `<name>.png` in the scenario's folder).
## Real-time recipes become stepped ones: every `wait(ms)` is steps at 60 a second, a `waitForFunction` is asked before
## every step. The TS's pages draw unseeded random numbers in real time, so its screenshots are the reference by eye
## (the port's side-by-side sheets), not pixel for pixel; a Godot run is seeded (Runner) and gives the same images every time.
class_name ScreensPage
extends RefCounted

## The runner playing the scenario (its game, steps, shots and failures).
var r: ScreensRunner
var game: Game
## How many pages this run has opened (the boot's title is the first page's when a recipe opens the title first).
var pages: int = 0
## The leftover of `wait` (ms times 60), carried from one wait to the next.
var _wait_units: int = 0
## The mouse's place (window px) and whether its left button is down (page.mouse).
var mouse_x: float = 0.0
var mouse_y: float = 0.0
var mouse_pressed: bool = false


func _init(p_runner: ScreensRunner) -> void:
	r = p_runner
	game = p_runner.game


# --- the page -----------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs's `openGame(browser, query)`: a page of its own (Playwright's browser.newPage: a fresh context,
## so no saved settings, records or story) at `query` ("", "?skip=game", "?story=1.1", "?story=2.1&as=sbrimbrulon",
## "?debug=sprites&char=jack", with `&art=`, `&world=`, `&difficulty=`, `&level=` as main.ts reads them; the run's own
## `--art`, `--world`, `--difficulty` stand for SV_ART's `withArt` where the query names none), then 300 ms. The first
## page of a run at the title is the boot's own (main_game.gd booted it on a fresh storage, on the run's stream);
## every other page empties the storage, applies fresh settings, the art bank, the WORLD look and the difficulty, resets
## the story's campaign, seeds the run's stream again and starts as main.ts starts that query. False (and a failure)
## when it did not open.
func open_game(query: String = "") -> bool:
	pages += 1
	var q: String = query if query.begins_with("?") or query == "" else "?" + query
	var story_id: String = _param(q, "story")
	var skip: String = _param(q, "skip")
	var debug: String = _param(q, "debug")
	var reuse: bool = pages == 1 and story_id == "" and skip == "" and debug == "" and _param(q, "art") == "" \
		and _param(q, "world") == "" and _param(q, "difficulty") == "" and r.top_kind() == "TitleScene"
	if not reuse:
		_fresh_storage(q)
		var f: WalkFlow = r.flow()
		var story: Variant = r.game_story()
		if story != null:
			# A new page's StoryFlow (main.ts): the campaign its empty storage holds (CampaignSave.load_campaign: a new
			# one, not saved), no log, the autopilot of `?auto=` (main.ts: DEFAULT_POLICY with the query's skill, ending
			# and choice) or none, and Zampano unless `?as=` names one of PLAY_AS.
			var page_args: Args = Args.from_search(q)
			(story as Object).set("state", CampaignSave.load_campaign())
			((story as Object).get("play_log") as Array).clear()
			(story as Object).set("autopilot", MainGame.autopilot_policy(page_args) if page_args.auto != "" else null)
			(story as Object).set("play_as", _param(q, "as") if Manifest.PLAY_AS.has(_param(q, "as")) else "zampano")
		r.reseed()
		if debug == "sprites":
			var key: String = _param(q, "char")
			var viewer: SpriteViewerScene = DebugMenuScene.sprite_viewer(game, key if key != "" else "zampano")
			if viewer == null:
				return r.fail("no sprite viewer for %s" % q)
			game.scenes.replace_all(viewer)
		elif skip == "game":
			var level: String = _param(q, "level")
			f.play(float(level.to_int()) if level.is_valid_int() and level.to_int() > 0 else 1.0)
		elif story_id != "":
			var bridge: Node = Runner.sv()
			if bridge == null or bridge.call("play_story", story_id) == null:
				return r.fail("no story scene for %s (%s)" % [q, r.top_kind()])
		else:
			f.to_title()
			r.step(1)
	wait(300)
	return true


## page.close(): nothing to do (the next open_game starts from a fresh storage).
func close_page() -> void:
	pass


## The query's value of `name` ("" when absent), URLSearchParams.get as main.ts reads it.
static func _param(q: String, p_name: String) -> String:
	var v: Variant = JsUrl.search_param(q, p_name)
	return v if v is String else ""


## A fresh context's storage and settings, with the page's art bank, WORLD look and difficulty (the query's, else the
## run's `--art`, `--world`, `--difficulty`, else the fresh settings'), and the page's own input: the run keeps one
## SvInput across its pages, so nothing held or queued is carried over and no finger has been seen yet (`using_touch`
## false until the page's first touch: a page after taps would show the touch wording, ROW! (TAP), where a new page
## shows the keys', ROW! (SPACE)).
func _fresh_storage(q: String) -> void:
	Runner._clear_dir(Storage.dir)
	var fresh: Settings = Settings.load_settings()
	game.settings = fresh
	game.update_settings(func(_st: Settings) -> void: pass)
	var art: String = _param(q, "art") if _param(q, "art") != "" else r.args.art
	var world: String = _param(q, "world") if _param(q, "world") != "" else r.args.world
	var difficulty: String = _param(q, "difficulty") if _param(q, "difficulty") != "" else r.args.difficulty
	game.set_world_look(world if ["flat", "curved", "globe"].has(world) else fresh.world)
	game.set_difficulty(difficulty if ["squire", "knight", "crusader"].has(difficulty) else fresh.difficulty)
	# chosen_art_bank reads a query (`?art=current`), as the boot hands it the page's.
	var bank: String = EnvironmentArt.chosen_art_bank(fresh.new_art, "?art=" + art if ["new", "current"].has(art) else "")
	if EnvironmentArt.environment_art_bank() != bank:
		EnvironmentArt.preload_environment_art(bank)
	game.input.release_all()
	game.input.clear_pending()
	game.input.using_touch = false


## A wall-clock wait as the TS's page lives it: steps at 60 a second, the leftover carried, and a render after EVERY
## step (the page draws every frame), where the stepped harness (ScreensRunner.wait_ms, the lock's recipes) renders once
## per batch of 60. The render clocks (the occlusion fade, `fade += (target - fade) * frameDt * RATE`; the camera's
## look-ahead; the HUD's tweens and blinks; a gesture's streak) move one frame per render: batched, a tree Zampano walked
## behind 700 ms ago would not have faded yet. open_game's 300 ms and skip_to's 140 ms go through it too.
func wait(ms: int) -> void:
	_wait_units += ms * 60
	var n: int = floori(_wait_units / 1000.0)
	_wait_units -= n * 1000
	for k: int in n:
		r.sv_step(1)


## page.waitForFunction(pred, { timeout: ms }): `pred` asked before every step, at most `ms` of steps; false (and a
## failure naming `what`) when it never held.
func until(pred: Callable, ms: int, what: String) -> bool:
	return r.until_step(pred, what, floori(ms * 60 / 1000.0))


# --- the input ------------------------------------------------------------------------------------------------------------

## page.touchscreen.tap(cx, cy): a finger down and up at a window point (CSS px of the TS's viewport: the window here).
func tap(cx: float, cy: float) -> void:
	for down: bool in [true, false]:
		var e: InputEventScreenTouch = InputEventScreenTouch.new()
		e.index = 0
		e.pressed = down
		e.position = Vector2(cx, cy)
		game.input.handle_event(e, game.time)


## A tap at a logical point of the game's view (the window point the canvas shows it at).
func tap_game(lx: float, ly: float) -> void:
	tap(window_x(lx), window_y(ly))


## The window point (px) of a logical one: the canvas's rectangle (`rect.left + (lx / g.width) * rect.width`).
func window_x(lx: float) -> float:
	return game.view.css_left + (lx / game.width) * game.view.css_width


func window_y(ly: float) -> float:
	return game.view.css_top + (ly / game.height) * game.view.css_height


## The window's size (the TS's `page.viewportSize()`).
func viewport() -> Vector2i:
	return Game.window_size()


## page.setViewportSize({ width, height }): the window the game lays itself out in (Game.window_override), and the
## game told (Game.resize, as a real window's resize event does). The shot keeps the logical view at its new size.
func set_viewport_size(w: int, h: int) -> void:
	Game.window_override = Vector2i(w, h)
	game.resize()


## `middleAt(page)`: (200, 500) upright; sideways the same place in proportion.
func middle_at() -> PackedFloat64Array:
	var v: Vector2i = viewport()
	if v.x > v.y:
		return PackedFloat64Array([JsMath.round(v.x / 2.0), JsMath.round(v.y * 500.0 / 860.0)])
	return PackedFloat64Array([200.0, 500.0])


## `tapMiddle(page)`.
func tap_middle() -> void:
	var at: PackedFloat64Array = middle_at()
	tap(at[0], at[1])


## `thumbAt(page)`: (110, 640) upright; sideways the same place in proportion.
func thumb_at() -> PackedFloat64Array:
	var v: Vector2i = viewport()
	if v.x > v.y:
		return PackedFloat64Array([JsMath.round(v.x * 110.0 / 400.0), JsMath.round(v.y * 640.0 / 860.0)])
	return PackedFloat64Array([110.0, 640.0])


## page.mouse.move(cx, cy, { steps }): `steps` moves from where the mouse is to (cx, cy), in equal parts.
func mouse_move(cx: float, cy: float, steps: int = 1) -> void:
	var x0: float = mouse_x
	var y0: float = mouse_y
	for k: int in range(1, steps + 1):
		mouse_x = x0 + (cx - x0) * k / steps
		mouse_y = y0 + (cy - y0) * k / steps
		var e: InputEventMouseMotion = InputEventMouseMotion.new()
		e.position = Vector2(mouse_x, mouse_y)
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if mouse_pressed else 0
		game.input.handle_event(e, game.time)


## page.mouse.down() / up(): the left button at the mouse's place.
func mouse_down() -> void:
	mouse_pressed = true
	_mouse_button(true)


func mouse_up() -> void:
	mouse_pressed = false
	_mouse_button(false)


func _mouse_button(down: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = Vector2(mouse_x, mouse_y)
	game.input.handle_event(e, game.time)


## page.mouse.click(cx, cy): moved there, down, up.
func mouse_click(cx: float, cy: float) -> void:
	mouse_move(cx, cy)
	mouse_down()
	mouse_up()


## page.keyboard.down(code) / up(code): a KeyboardEvent.code through the game's own keyboard (an InputEventKey of that
## physical key, SvInput.handle_event, as Game._input hands a real key on).
func key_down(code: String) -> void:
	_key(code, true)


func key_up(code: String) -> void:
	_key(code, false)


## page.keyboard.press(code): down and up.
func key_press(code: String) -> void:
	key_down(code)
	key_up(code)


## `holdKeys(page, keys, ms)`: every key down, `ms` of steps, every key up.
func hold_keys(codes: Array[String], ms: int) -> void:
	for c: String in codes:
		key_down(c)
	wait(ms)
	for c: String in codes:
		key_up(c)


## `advance(page, n, gap)`: Space pressed `n` times, `gap` ms after each.
func advance(n: int = 1, gap: int = 350) -> void:
	for k: int in n:
		key_press("Space")
		wait(gap)


func _key(code: String, down: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	var at: Array = ScreensPage.physical_key(code)
	if at.is_empty():
		push_error("screens: no key for the code %s" % code)
		return
	e.physical_keycode = at[0]
	e.keycode = at[0]
	e.location = at[1]
	e.pressed = down
	game.input.handle_event(e, game.time)


## The Godot key of a KeyboardEvent.code: [physical keycode, location], [] when none (KeyboardDevice.code_of backwards).
static func physical_key(code: String) -> Array:
	if code.length() == 4 and code.begins_with("Key"):
		return [OS.find_keycode_from_string(code.substr(3)), KEY_LOCATION_UNSPECIFIED]
	if code.length() == 6 and code.begins_with("Digit"):
		return [KEY_0 + code.unicode_at(5) - 48, KEY_LOCATION_UNSPECIFIED]
	for sided: int in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]:
		if KeyboardDevice.code_of(sided, KEY_LOCATION_LEFT) == code:
			return [sided, KEY_LOCATION_LEFT]
		if KeyboardDevice.code_of(sided, KEY_LOCATION_RIGHT) == code:
			return [sided, KEY_LOCATION_RIGHT]
	for k: int in KeyboardDevice._CODES:
		if KeyboardDevice._CODES[k] == code:
			return [k, KEY_LOCATION_UNSPECIFIED]
	return []


# --- the story --------------------------------------------------------------------------------------------------------------

## `storyState(page)`: the story scene's debug state, or the top scene's kind (a String) when it has none.
func story_state() -> Variant:
	var t: SvScene = r.top()
	if t is StoryScene:
		return (t as StoryScene).debug_state()
	return r.top_kind()


## scripts/screenshot.mjs's `skipTo(page, kind, nth)`: until the story scene's running step is `kind` for the `nth` time,
## the scene skips on and 140 ms go by, at most 60 times; its debug state, or null when it was not reached (the TS
## returns null: the scenario logs it and goes on).
func skip_to(kind: String, nth: int = 1) -> Variant:
	var seen: int = 0
	for k: int in 60:
		var t: SvScene = r.top()
		if not t is StoryScene:
			return null
		var st: Dictionary = (t as StoryScene).debug_state()
		if st.get("step") == kind:
			seen += 1
			if seen >= nth:
				return st
		(t as StoryScene).debug_skip()
		wait(140)
	return null


## scripts/screenshot.mjs's `joystickWalk(page, marker, ms, near)`: the touch joystick held by the mouse at thumbAt and
## steered toward `goal` (a marker of the stage, a String, or a grid point [x, y]) at walking pace (25 px off its
## centre), 400 ms a leg, for `ms`; with `near`, it stops as soon as he is that close.
func joystick_walk(goal: Variant, ms: int, near: float = 0.0) -> void:
	var gx: float
	var gy: float
	var s: StoryScene = r.top() as StoryScene
	if goal is String:
		var m: SvProjection.Vec2 = s.marker(goal)
		gx = m.x
		gy = m.y
	else:
		gx = float((goal as Array)[0])
		gy = float((goal as Array)[1])
	var at: PackedFloat64Array = thumb_at()
	mouse_move(at[0], at[1])
	mouse_down()
	var t: int = 0
	while t < ms:
		var p: Dictionary = (r.top() as StoryScene).debug_state()["player"]
		var dx: float = gx - float(p["gx"])
		var dy: float = gy - float(p["gy"])
		if near != 0.0 and JsMath.hypot(dx, dy) < near:
			break
		var sx: float = dx - dy
		var sy: float = (dx + dy) / 2
		var l: float = JsMath.hypot(sx, sy)
		if l == 0.0:
			l = 1.0
		mouse_move(at[0] + (sx / l) * 25, at[1] + (sy / l) * 25, 2)
		wait(400)
		t += 400
	mouse_up()


# --- the shot -----------------------------------------------------------------------------------------------------------------

## The scenario's screenshot `name` (`page.screenshot({ path: `${OUT}/${name}.png` })`): ScreensRunner.shot, the logical
## view as a PNG in the scenario's folder. False when it could not be saved.
func shot(shot_name: String) -> bool:
	return await r.shot(shot_name)
