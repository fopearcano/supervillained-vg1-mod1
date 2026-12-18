## New, no TS twin: the mini-games' boards, the sprite viewer, every chapter's stage (capture_environment_screens.mjs) and the exit thresholds (captureExitLandmarks.mjs) scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
##
## The TS's names here: `window.__sv.top()` is r.top() (a story scene's `current` its running step, `current.game` the
## MiniGameStep's game, `current.choice` its RetryChoice, `game.buttons` a word game's ButtonList.ListButtons, `game.s` /
## `game.cfg` the flying bridge's FlyingBridge.BridgeState and tuning, `crossT` cross_t, `debugState()` debug_state(),
## `debugSkip()` debug_skip(), `mapKey` map_key, `marker(m)` marker(m), `world.level.markers` World.level.markers,
## `world.entities` the same, an entity's `kind` its `get("kind")` (only props have one), `player.setPosition`
## set_grid_position, `world.snapCamera()` snap_camera(), `world.map.isWalkable` is_walkable); `window.__sv.scene()` is
## Sv.scene (`Runner.sv().call("scene")`: the walk's GameScene, its `map.exit`, `teleport`, `player.face`, `levelDef`
## level_def); `window.__sv.art()` Sv.art (EnvironmentArt.environment_diagnostics); `window.__sv.step(n)` r.sv_step(n)
## (n steps, one render); `localStorage.clear()` the run's storage emptied (Runner._clear_dir). A `console.log` of the TS
## is a `print` starting "screens: " (shot.sh shows those lines); the TS's JSON through JsJson.
##
## The TS's pages render every frame, as ScreensPage.wait does (a render after every step), so the render clocks (the
## camera's look-ahead, the occlusion fades, the views' blinks) move as on the page. The two stage scripts
## (environments, exits) open their pages with a bare `goto` (no openGame and its 300 ms): `_goto` opens the page as
## open_game does and drops that wait. Every page gets a fresh Input (ScreensPage._fresh_storage), and every shot of
## these four scenarios comes SHOT_LAG_STEPS steps after its call, as Playwright's screenshot lands on the running page
## (`shot`; measured on these boards and stages: the other helpers' waits were matched to the TS's shots without it).
extends ScreensPage

## The characters of the TS's `sprites` scenario, in its order (`?debug=sprites&char=<c>`, shots sprites-<c>).
const SPRITE_CHARACTERS: Array[String] = [
	"zampano", "zampanoCross", "zampanoKnight", "bagnaskiz", "sbrimbrulon", "jack", "watson", "confusione", "cat",
]

## scripts/capture_environment_screens.mjs's `captures`, in its order: [story sub-level, the stage it shows, file name,
## where Zampano stands (grid gx, gy, a walkable tile of the stage, the camera snapped on him) or null].
const ENV_CAPTURES: Array[Array] = [
	["1.1", "neighborhood", "ch01-neighborhood", null],
	["1.2", "study", "ch01-study", null],
	["2.1", "jerusalem", "ch02-jerusalem", null],
	["2.2", "fair", "ch02-fair", null],
	["2.3", "road", "ch02-road", null],
	["3.1", "venice", "ch03-venice", null],
	["3.2", "lido", "ch03-lido", null],
	["3.3", "stMarks", "ch03-stMarks", null],
	# The Piazza: the Basilica's front (SAN MARCO), its bell tower, the Ospizio Orseolo.
	["3.1", "venice", "ch03-venice-piazza", [11.5, 55.5]],
	# The Molo: the Doge's palace over the quay, the galleys moored in front.
	["3.1", "venice", "ch03-venice-molo", [20.5, 50.5]],
	# San Nicolo on the Lido: the abbey's front (ABBEY), its cloister, its bell tower.
	["3.2", "lido", "ch03-lido-sanNicolo", [18.5, 26.5]],
	# The camp: a banner (FLAG, in its pennant's colour), the council's tent, the tents, the landing.
	["3.2", "lido", "ch03-lido-camp", [46.5, 27.5]],
	# Saint Mark's apse at the top of stMarks: APSE under its eaves, below the HUD.
	["3.3", "stMarks", "ch03-stMarks-apse", [13.5, 4.5]],
	# The Arsenale's gate at the top of venice, as far up as the camera goes (CAMERA.STORY_TOP_REACH).
	["3.1", "venice", "ch03-venice-arsenale", [6.5, 9.5]],
	["4.1", "ship", "ch04-ship", null],
	["5.1", "zara", "ch05-zara", null],
	["6.1", "winter", "ch06-winter", null],
	["6.3", "island", "ch06-island", null],
	["7.1", "city", "ch07-city", null],
	["7.2", "field", "ch07-field", null],
	["7.6", "palace", "ch07-palace", null],
	["7.7", "breach", "ch07-breach", null],
	["8.1", "shattered", "ch08-shattered", null],
	["8.2", "study", "ch08-study", null],
	["8.3", "neighborhood", "ch08-neighborhood", null],
]
## The banks the environment script shoots, in its order (`BANKS` with no argument).
const ENV_BANKS: Array[String] = ["current", "new"]

## scripts/captureExitLandmarks.mjs's `scenes`, in its order: [sub-level, style, marker, the entity kind (the exit
## landmark's two pieces unless named)].
const EXIT_SCENES: Array[Array] = [
	["1.1", "ivy", "6", "exitLandmark"],
	["1.4", "garden-wicket", "8", "wicket"],
	["2.1", "jerusalem-gate", "1", "gate"],
	["3.4", "gangplank", "7", "exitLandmark"],
	["5.5", "storehouse", "3", "exitLandmark"],
	["5.5", "winter-camp", "4", "exitLandmark"],
	["7.2", "camp", "2", "exitLandmark"],
	["7.5", "courtyard", "9", "exitLandmark"],
	["7.6", "palace", "S", "exitLandmark"],
	["7.7", "breach", "2", "exitLandmark"],
	["7.7", "broken-gate", "1", "exitLandmark"],
	["8.1", "shattered", "E", "exitLandmark"],
]

## Set by `_goto`: the next wait (open_game's 300 ms) is dropped.
var _drop_wait: bool = false


# --- shared: the page's clock, its scene ----------------------------------------------------------------------------------

## ScreensPage.wait (a render after every step), dropped once after `_goto` (a bare page.goto: openGame's 300 ms is
## not waited).
func wait(ms: int) -> void:
	if _drop_wait:
		_drop_wait = false
		return
	super.wait(ms)


## The stage scripts' page: `browser.newPage(...)`, `page.goto(<query>)` and its waitForFunction (`__sv.top()`, the exit
## script's `__sv.scene()?.map`): open_game's fresh page at `query` without openGame's 300 ms and no step. The scripts'
## first look sees the story before any update (on the TS's page the first evaluate after the waitForFunction reads
## 1.1 at time 0, its stage step current). False (and a failure) when the page did not open.
func _goto(query: String) -> bool:
	_drop_wait = true
	var ok: bool = open_game(query)
	_drop_wait = false
	return ok


## The page's first animation frame once its scene is built, which comes between a stage script's first evaluate and
## its second: building a story stage (or the park) takes more than a tenth of a second, all of it counted as elapsed,
## so the loop catches up LOOP.MAX_STEPS updates at once (one render after them). On the TS's page 1.1 reads time 0 at
## the exit script's first look and 0.15 s one skip and 90 ms later, past the opening card: its 1.1-ivy.png shows the
## bucket on and the visor down; the environment script's art check comes before it and its stage check after it, so
## 1.1's and 8.2's opening cards (up at the story's second update) are hidden on its PNGs.
func _first_frame() -> void:
	r.sv_step(int(Config.LOOP.MAX_STEPS))


## page.waitForFunction(pred, { timeout: ms }) inside a try whose catch logs and goes on: `pred` asked before every step
## (Playwright polls on every animation frame), at most `ms` of steps, a render after each; false (no failure counted:
## the scenario logs it and goes on) when it never held.
func _wait_for(pred: Callable, ms: int) -> bool:
	var max_steps: int = floori(ms * 60 / 1000.0)
	for k: int in max_steps + 1:
		if pred.call():
			return true
		if k < max_steps:
			r.sv_step(1)
	return false


## The story scene on top (`window.__sv.top()` where the TS reads a story scene's members), or null.
func _scene() -> StoryScene:
	var t: SvScene = r.top()
	return t as StoryScene if t is StoryScene else null


## `window.__sv.top().current?.game`: the running step's game (a MiniGameStep's), or null.
func _game_now() -> MiniGame:
	var s: StoryScene = _scene()
	if s == null:
		return null
	var c: Step = s.current
	return (c as MiniGame.MiniGameStep).game if c is MiniGame.MiniGameStep else null


## Whether the top scene is a story scene with `debugSkip`, skipped on when it is (the stage scripts' `skipped`).
func _skip_top() -> bool:
	var t: SvScene = r.top()
	if t == null or not t.has_method("debug_skip"):
		return false
	t.call("debug_skip")
	return true


## `page.screenshot(...)` as the TS's page lives it: the page runs on while Playwright takes the picture, and the frame
## it captures is drawn SHOT_LAG_STEPS steps after the call (a render after each), as the page's own clock reads it (a
## scratch Playwright probe: 7.5's walk at 0.65 s before the call and 0.70 s after it, the parade's clock 1.80 then
## 1.867). Measured against fresh TS captures of these four scenarios (the TS scripts run into a scratch folder), lags of
## 0, 2, 4 and 6 steps: 4 is the TS's moment (mg-ladders, whose wall scrolls on after a stone: 36%, 50%, 98.7%, 38%
## of the pixels identical; the stages' camera, whose view moves its last pixel 2 or 3 steps after the 350 ms of the
## environment script: its shots 39-78% at 0, 94-99% at 4 (but ch03-venice and ch07-city, 81-89%); exits/7.7-breach 80%
## at 0, 98% at 4). Every shot of these four scenarios goes through it (ScreensPage.shot is the stepped harness's: no
## clock moves; the other helpers shoot so).
const SHOT_LAG_STEPS: int = 4


func shot(shot_name: String) -> bool:
	for k: int in SHOT_LAG_STEPS:
		r.sv_step(1)
	return await super.shot(shot_name)


## The errors logged so far in the run (the page's `pageerror` and console errors the stage scripts collect).
static func _errors_logged() -> int:
	return Runner._counter.errors.size() if Runner._counter != null else 0


# --- minigames ------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `minigames`: the mini-games' boards, each on its sub-level's page skipped on to its mini-game:
## the beat games (4.1 the parade, 4.3 the rowing), the parade lost (TRY AGAIN), 4.2's boat rough and won, 5.2's ladders,
## 5.4's letter and its answer, 6.2's rumour (placed, won, rough), 7.1's and 7.7's tugs, 7.7's flying bridge (swinging,
## dropped, held). Shots mg-<name>.
func scenario_minigames() -> bool:
	# The beat games (STORY.PARADE.BPM 72, STORY.ROWING.BPM 64): beats 0 to 2 struck with Space a hair before each beat,
	# then the shot as the fourth comes down (a banner, 3/12, the cues).
	for spec: Array in [["4.1", "parade", 72.0], ["4.3", "rowing", 64.0]]:
		var id: String = spec[0]
		var bpm: float = spec[2]
		if not _open_mini(id):
			return false
		# try { ... } catch { log }: a clock that never comes round ends the presses.
		for k: int in 3:
			var at: float = float(k * 60) / bpm - 0.02
			if not _wait_for(func() -> bool: return _game_time() >= at, 15000):
				print("screens: [minigames] %s: the beat game's clock never came round" % id)
				break
			key_press("Space")
		wait(150)
		if not await _mg_shot(spec[1]):
			return false
		close_page()
	# 4.1 lost (nothing pressed): its banner, then TRY AGAIN and GO ON under it, the highlight shown.
	if not _open_mini("4.1"):
		return false
	if _wait_for(_choice_live, 25000):
		key_press("ArrowDown")
	else:
		print("screens: [minigames] 4.1: the parade never offered TRY AGAIN")
	wait(150)
	if not await _mg_shot("parade-retry"):
		return false
	close_page()
	# 4.2 mashed until the skiff swamps, then rowed alongside: the rough end's yellow banner.
	if not _open_mini("4.2"):
		return false
	for k: int in 12:
		key_press("Space")
		wait(100)
	wait(1300)
	var k2: int = 0
	while k2 < 25 and not _rough():
		key_press("Space")
		wait(520)
		k2 += 1
	if not _rough():
		print("screens: [minigames] 4.2: no rough crossing")
	wait(300)
	if not await _mg_shot("boat-rough"):
		return false
	close_page()
	# 4.2 rowed: five strokes, then two close together.
	if not _open_mini("4.2"):
		return false
	for k: int in 5:
		key_press("Space")
		wait(520)
	key_press("Space")
	wait(60)
	key_press("Space")
	wait(200)
	if not await _mg_shot("boat"):
		return false
	close_page()
	# 5.2's ladders: nine rungs up.
	if not _open_mini("5.2"):
		return false
	for k: int in 9:
		key_press("ArrowUp")
		wait(160)
	wait(900)
	if not await _mg_shot("ladders"):
		return false
	close_page()
	# 5.4's letter.
	if not _open_mini("5.4"):
		return false
	wait(500)
	# A word changed with a tap, then the highlight shown with the keys.
	if not _tap_button("slot1"):
		return false
	wait(200)
	key_press("ArrowDown")
	wait(300)
	if not await _mg_shot("letter"):
		return false
	if not _tap_button("send"):
		return false
	wait(600)
	if not await _mg_shot("letter-answer"):
		return false
	close_page()
	# 6.2's rumour.
	if not _open_mini("6.2"):
		return false
	wait(7800)
	# The first two pieces placed with taps, then a wrong one (it blinks red, a red line in the heading's place).
	for id: String in ["0", "1", "3"]:
		if not _tap_button(id):
			return false
		wait(250)
	key_press("ArrowDown")
	wait(300)
	if not await _mg_shot("rumour"):
		return false
	var g: MiniGame = _game_now()
	var placed: Variant = g.get("placed") if g != null else null
	print("screens: rumour %s" % (JsJson.stringify(placed) if placed != null else "undefined"))
	# The rest in order: the whole offer held on the board (STORY.MINI.OUTRO s), its line over the heading's place: one
	# slip, still clean (THE WHOLE OFFER, a green plate).
	for id: String in ["2", "3", "4", "5"]:
		if not _tap_button(id):
			return false
		wait(250)
	if not await _mg_shot("rumour-won"):
		return false
	close_page()
	# Two slips (two pieces out of turn), then all six in order: a rough end, IN ORDER, AT LAST on a yellow plate in the
	# same place.
	if not _open_mini("6.2"):
		return false
	wait(7800)
	for id: String in ["4", "5", "0", "1", "2", "3", "4", "5"]:
		if not _tap_button(id):
			return false
		wait(250)
	if not await _mg_shot("rumour-rough"):
		return false
	close_page()
	# 7.7's tug comes after the flying bridge, its second mini-game.
	for spec: Array in [["7.1", "tug-row", 1], ["7.7", "tug", 2]]:
		if not _open_mini(spec[0], int(spec[2])):
			return false
		for k: int in 8:
			key_press("Space")
			wait(140)
		if not await _mg_shot(spec[1]):
			return false
		close_page()
	# 7.7 the flying bridge: the ship swinging under the tower (no input yet: the keys' wording); then a finger down in
	# the middle when a drop bites (as story-smoke.mjs's keys check aims it), the bridge bitten; then held with fingers
	# on the sides while the men go over.
	if not _open_mini("7.7"):
		return false
	var w: float = game.width
	var h: float = game.height
	wait(1500)
	if not await _mg_shot("bridge"):
		return false
	var b: Variant = _bridge()
	var k3: int = 0
	while k3 < 800 and b != null and (b as Dictionary)["phase"] == "drop":
		if (b as Dictionary)["good"] and float((b as Dictionary)["lock"]) <= 0.0:
			_tap_game(w / 2, h - 19)
		wait(20)
		b = _bridge()
		k3 += 1
	wait(250)
	if not await _mg_shot("bridge-drop"):
		return false
	# Held: a finger on the side the needle must go to, until a man is halfway over (the second).
	b = _bridge()
	var k4: int = 0
	while k4 < 400 and b != null and (b as Dictionary)["phase"] == "hold" \
			and not (float((b as Dictionary)["crossed"]) >= 1.0 and float((b as Dictionary)["crossing"]) >= 0.45):
		var needle: float = (b as Dictionary)["needle"]
		if absf(needle) > 0.12:
			_tap_game(16.0 if needle > 0.0 else w - 16, h - 19)
		wait(20)
		b = _bridge()
		k4 += 1
	print("screens: bridge %s" % JsJson.stringify(b))
	if not await _mg_shot("bridge-hold"):
		return false
	close_page()
	return true


## `openMini(id, nth)`: the page at `?story=<id>`, its storage cleared, skipped on to its `nth` mini-game (a miss is
## logged, as the TS logs "no mini-game reached", and the recipe goes on). False (and a failure) only when the page did
## not open (the TS's openGame throws).
func _open_mini(id: String, nth: int = 1) -> bool:
	if not open_game("?story=" + id):
		return false
	Runner._clear_dir(Storage.dir)
	var st: Variant = skip_to("MiniGameStep", nth)
	if st == null:
		print("screens: [minigames] %s: no mini-game reached" % id)
	return true


## The minigames' `shot(page, name)`: mg-<name>.
func _mg_shot(shot_name: String) -> bool:
	return await shot("mg-" + shot_name)


## `window.__sv.top().current?.game?.time ?? -99`.
func _game_time() -> float:
	var g: MiniGame = _game_now()
	return g.time if g != null else -99.0


## `window.__sv.top().current?.choice?.live`: a lost game's TRY AGAIN / GO ON taking a pick.
func _choice_live() -> bool:
	var s: StoryScene = _scene()
	if s == null or not s.current is MiniGame.MiniGameStep:
		return false
	var choice: RetryChoice = (s.current as MiniGame.MiniGameStep).choice
	return choice != null and choice.live


## The boat's `rough()`: `window.__sv.top().debugState?.().metrics.minis.includes('BoatGame:won(rough)') ?? false`.
func _rough() -> bool:
	var s: StoryScene = _scene()
	if s == null:
		return false
	var minis: Array = (s.debug_state()["metrics"] as Dictionary)["minis"]
	return minis.has("BoatGame:won(rough)")


## `buttons(page)` then `.find((b) => b.id === id)` and, when found, `tapGame` at its middle: the running word game's
## button `id` tapped. False (and a failure) when the running step has no game with buttons (the TS's evaluate throws
## on `current.game.buttons.map`); a game without that button is left alone, as the TS's `if (b)`.
## One step first: the page's round trips before the tap (`buttons()`'s evaluate, tapGame's own) make each tap land a
## little after the scenario's wait in real time. Stepped without it, a tap 250 ms after a piece placed lands on the last
## step of the rumour's guard (STORY.CHOICE_GUARD 0.25 s: 15 steps leave 4.9e-17 of it) and is dropped, where the TS's
## PNGs show it taken (mg-rumour: two pieces placed; the stepped TS twin, ts_shots.mjs, drops it too).
func _tap_button(id: String) -> bool:
	r.sv_step(1)
	var g: MiniGame = _game_now()
	var list: Variant = g.get("buttons") if g != null else null
	if not list is Array:
		return r.fail("screens: minigames: no game with buttons running (%s; the TS's buttons() throws)" % r.top_kind())
	for b: ButtonList.ListButton in list:
		if b.id == id:
			_tap_game(b.x + b.w / 2, b.y + b.h / 2)
			break
	return true


## The minigames' `tapGame(page, x, y)`: a point of the game's screen (logical px) tapped wherever the canvas sits in the
## window (its rectangle's left and top, `k` its width over the game's), rounded to whole window px.
func _tap_game(x: float, y: float) -> void:
	var k: float = game.view.css_width / game.width
	tap(JsMath.round(game.view.css_left + x * k), JsMath.round(game.view.css_top + y * k))


## The minigames' `bridge(page)`: the flying bridge's state and whether a drop now bites (a little early: the tap lands
## a step or two later), or null when the running game is no BridgeGame: {phase, lock, needle, crossed, crossing (crossT
## over CROSS_EACH), good}.
func _bridge() -> Variant:
	var g: MiniGame = _game_now()
	if g == null or g.kind != "BridgeGame":
		return null
	var bg: BridgeGame = g as BridgeGame
	var b: FlyingBridge.BridgeState = bg.s
	var cfg: Dictionary = bg.cfg
	var x: float = JsMath.sin(float(cfg["SWING_RATE"]) * b.t) * float(cfg["SWING"])
	var lift: float = (1 + JsMath.sin(float(cfg["SWELL_RATE"]) * b.t - PI / 2)) / 2
	# cfg.OPENINGS.map((o, k) => ({ o, k })).sort((p, q) => |p.o - x| - |q.o - x|)[0]
	var openings: Array = cfg["OPENINGS"]
	var near_list: Array = []
	for k: int in openings.size():
		near_list.append({"o": float(openings[k]), "k": float(k)})
	StableSort.sort(near_list, func(p: Dictionary, q: Dictionary) -> float:
		return absf(float(p["o"]) - x) - absf(float(q["o"]) - x))
	var near: Dictionary = near_list[0]
	var good: bool = lift >= float(cfg["CREST"]) + 0.02 and float(near["k"]) != b.axe \
		and absf(x - float(near["o"])) < float(cfg["BITE_X"]) * 0.5
	return {"phase": b.phase, "lock": b.lock, "needle": b.needle, "crossed": b.crossed,
		"crossing": b.cross_t / float(cfg["CROSS_EACH"]), "good": good}


# --- sprites ----------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `sprites`: sprite sheets of every character with delivered art (the debug viewer), one page
## each at `?debug=sprites&char=<c>`: shots sprites-<c>. openGame's 300 ms and the shot's lag are the viewer's clock at
## the shot (22 steps): the TS's own clock there is not steady (a scratch probe read 25 steps after the 300 ms on a page
## opened alone, while the scenario's sideways sprites-cat.png is Godot's image at 14 to 17 steps, pixel for pixel). The
## other characters' cells are drawn scaled down, which PIXI and Godot sample differently (about 9% of the pixels differ
## at the same step, against the stepped TS twin too).
func scenario_sprites() -> bool:
	for c: String in SPRITE_CHARACTERS:
		if not open_game("?debug=sprites&char=" + c):
			return false
		if not await shot("sprites-" + c):
			return false
		close_page()
	return true


# --- environments -------------------------------------------------------------------------------------------------------

## scripts/capture_environment_screens.mjs whole (no argument: both banks, every capture): for each bank, each capture's
## page at `?story=<id>&art=<bank>`, the bank checked (all 15 zones decoded), skipped on (90 ms apart, at most 100 times)
## until its stage is up, dialogue and cards hidden, Zampano placed where the capture says (the camera snapped on him),
## 350 ms, the shot `<bank>/<label>` (environments/<bank>/<label>.png). A capture that fails is logged and the others go
## on; the run fails at the end if any did (the TS's exit code 1).
func scenario_environments() -> bool:
	var failed: Array[String] = []
	for bank: String in ENV_BANKS:
		for c: Array in ENV_CAPTURES:
			var story: String = c[0]
			var label: String = c[2]
			# The page's errors (`pageerror`, console errors) fail the capture.
			var errors_before: int = _errors_logged()
			var problem: String = await _capture_environment(bank, c)
			if problem == "" and _errors_logged() > errors_before:
				problem = "errors logged (%d)" % (_errors_logged() - errors_before)
			if problem == "":
				print("screens: %s/%s: ok" % [bank, label])
			else:
				failed.append("%s/%s" % [bank, label])
				print("screens: %s/%s (%s): FAILED %s" % [bank, label, story, problem])
			close_page()
	if not failed.is_empty():
		return r.fail("screens: environments: %s FAILED" % ", ".join(failed))
	return true


## One capture of the environment script (its `try` body): "" when shot, else why it failed (the TS's thrown message).
func _capture_environment(bank: String, c: Array) -> String:
	var story: String = c[0]
	var expected_map: String = c[1]
	var label: String = c[2]
	var at: Variant = c[3]
	if not _goto("?story=%s&art=%s" % [story, bank]):
		return "the page did not open"
	# The bank asked for is the one shown, with all its zones decoded.
	var bridge: Node = Runner.sv()
	var art: Dictionary = bridge.call("art") if bridge != null else {}
	if art.get("bank") != bank:
		return "art bank %s, expected %s" % [art.get("bank"), bank]
	var zones: Array = art.get("loadedZones", [])
	if zones.size() != 15:
		return "%d/15 zones decoded: %s" % [zones.size(), "; ".join(PackedStringArray(art.get("warnings", [])))]
	# (The page's first frame: _first_frame.)
	_first_frame()
	var actual: Variant = null
	for attempt: int in 100:
		var t: SvScene = r.top()
		actual = t.get("map_key") if t != null else null
		if actual == expected_map:
			break
		if not _skip_top():
			break
		wait(90)
	if actual != expected_map:
		return "expected stage %s, got %s" % [expected_map, actual]
	var s: StoryScene = _scene()
	if s == null:
		return "no story scene (%s)" % r.top_kind()
	s.dialogue.visible = false
	s.cards.visible = false
	if at != null:
		var gx: float = float((at as Array)[0])
		var gy: float = float((at as Array)[1])
		if not s.world.map.is_walkable(floori(gx), floori(gy)):
			return "(%s, %s) is not walkable on %s" % [JsNumber.to_str(gx), JsNumber.to_str(gy), expected_map]
		s.player.set_grid_position(gx, gy)
		s.world.snap_camera()
	wait(350)
	if not await shot("%s/%s" % [bank, label]):
		return "the shot was not saved"
	return ""


# --- exits ------------------------------------------------------------------------------------------------------------------

## scripts/captureExitLandmarks.mjs whole: the Green Zone's park gate (1.0-park), then (the full game) every story walk
## whose goal is a physical threshold, Zampano just short of it (`<id>-<style>`). The bank is the run's (`--art=new`,
## SV_ART=new: exits-new/), current otherwise. A capture that fails ends the run (the TS's top-level catch).
func scenario_exits() -> bool:
	var bank: String = "new" if r.args.art == "new" else "current"
	if not await _capture_park(bank):
		return false
	if not Edition.is_greenzone():
		for sc: Array in EXIT_SCENES:
			if not await _capture_story(bank, sc[0], sc[1], sc[2], sc[3]):
				return false
	return true


## `capturePark`: the walk at `?skip=game&art=<bank>`, its gate's two pieces checked at the exit's anchor, Zampano put
## 1.4 tiles past it on both axes facing N, 300 fixed steps (past the opening banner), 500 ms, the shot 1.0-park.
func _capture_park(bank: String) -> bool:
	var errors_before: int = _errors_logged()
	if not _goto("?skip=game&art=" + bank):
		return false
	var bridge: Node = Runner.sv()
	var sv_scene: Variant = bridge.call("scene") if bridge != null else null
	if not sv_scene is GameScene or (sv_scene as GameScene).map == null:
		return r.fail("screens: exits: no walk at ?skip=game (%s)" % r.top_kind())
	# (The edition plays its level again: `flow.play(scene.levelDef.number)`.)
	if Edition.is_greenzone():
		r.flow().play(float((sv_scene as GameScene).level_def["number"]))
		sv_scene = bridge.call("scene")
	var scene: GameScene = sv_scene as GameScene
	var leaf: Array[Entity] = []
	for e: Entity in scene.world.entities:
		if e.get("kind") == "exitLandmark":
			leaf.append(e)
	var apart: bool = false
	for e: Entity in leaf:
		if e.gx != scene.map.exit.x or e.gy != scene.map.exit.y:
			apart = true
	if leaf.size() != 2 or apart:
		return r.fail("screens: exits: Park exit gate pieces do not share the exit anchor")
	scene.teleport(scene.map.exit.x + 1.4, scene.map.exit.y + 1.4)
	scene.player.face("N")
	# Past the opening banner (GREEN ZONE UNDER ATTACK), in fixed steps.
	r.sv_step(300)
	# (The page's first frame: _first_frame.)
	_first_frame()
	wait(500)
	if not await shot("1.0-park"):
		return false
	if _errors_logged() > errors_before:
		return r.fail("screens: exits: 1.0: errors logged")
	close_page()
	print("screens: 1.0 park: ok")
	return true


## `captureStory(id, style, marker, kind)`: the page at `?story=<id>&art=<bank>`, skipped on (90 ms apart, at most 120
## times) until the marker's landmark is up (the exit landmark's two pieces within 0.1 of it, or a `kind` prop within 5),
## Zampano put 1.2 tiles past the nearest such entity on both axes (the camera snapped on him), the dialogue and the
## cards not drawn whatever they show next (PIXI `renderable = false`: CanvasItem.visibility_layer 0, which hides a node
## and its children whatever `visible` says; showing a line or a card sets `visible`), 450 ms, the shot `<id>-<style>`.
func _capture_story(bank: String, id: String, style: String, marker: String, kind: String) -> bool:
	var errors_before: int = _errors_logged()
	if not _goto("?story=%s&art=%s" % [id, bank]):
		return false
	var found: bool = false
	for k: int in 120:
		found = _landmark_up(marker, kind)
		if k == 0:
			# (The page's first frame: _first_frame.)
			_first_frame()
		if found:
			break
		if not _skip_top():
			break
		wait(90)
	if not found:
		return r.fail("screens: exits: %s: %s landmark did not appear" % [id, style])
	var scene: StoryScene = _scene()
	var at: SvProjection.Vec2 = scene.marker(marker)
	var of_kind: Array = []
	for e: Entity in scene.world.entities:
		if e.get("kind") == kind:
			of_kind.append(e)
	StableSort.sort(of_kind, func(a: Entity, b: Entity) -> float:
		return JsMath.hypot(a.gx - at.x, a.gy - at.y) - JsMath.hypot(b.gx - at.x, b.gy - at.y))
	var landmark: Entity = of_kind[0]
	scene.player.set_grid_position(landmark.gx + 1.2, landmark.gy + 1.2)
	scene.world.snap_camera()
	# Not drawn, whatever they show next (showing a line or a card sets `visible`, not this): 7.5's FIRE! card opens
	# once the walk has run 0.6 s.
	scene.dialogue.visibility_layer = 0
	scene.cards.visibility_layer = 0
	wait(450)
	if not await shot("%s-%s" % [id, style]):
		return false
	if _errors_logged() > errors_before:
		return r.fail("screens: exits: %s: errors logged" % id)
	close_page()
	print("screens: %s %s: ok" % [id, style])
	return true


## The story capture's `found`: the top scene's stage has the marker (S and E always), and `kind` entities near it (the
## exit landmark's two pieces within 0.1, else one within 5).
func _landmark_up(marker: String, kind: String) -> bool:
	var t: SvScene = r.top()
	var w: Variant = t.get("world") if t is StoryScene else null
	if not w is World or (w as World).level == null:
		return false
	var markers: Dictionary = (w as World).level.markers
	if marker != "S" and marker != "E" and not markers.has(marker):
		return false
	var at: SvProjection.Vec2 = (t as StoryScene).marker(marker)
	var radius: float = 0.1 if kind == "exitLandmark" else 5.0
	var matches: int = 0
	for e: Entity in (w as World).entities:
		if e.get("kind") == kind and JsMath.hypot(e.gx - at.x, e.gy - at.y) < radius:
			matches += 1
	return matches >= (2 if kind == "exitLandmark" else 1)
