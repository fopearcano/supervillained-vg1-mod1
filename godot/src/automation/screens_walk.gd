## New, no TS twin: the Green Zone walk's (M1 to M6, the joystick, the ambush) and OPTIONS > WORLD's scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
##
## The TS's `page.evaluate(() => ...)` bodies are written on the port's objects (`__sv.scene()` is the runner's
## `walk_scene()`, Sv.scene; `s.threats.catTimer` is Threats' `_cat_timer`); its `console.log` lines are printed as the
## TS prints them (JSON through JsJson). Where the TS logs and goes on, so does this; where it throws (a waitForFunction
## that times out, an evaluate reading past what is there), the scenario fails.
extends ScreensPage

## m6's phone: Playwright's `devices['Pixel 7']` (and `'Pixel 7 landscape'`): its viewport in CSS px and its device
## scale. Godot's window is in device px (Game.window_size: computeViewport gets a dpr of 1), so the phone's window is
## the viewport times the scale, floored as the TS's computeViewport floors `cssW * dpr`.
const PIXEL_7: Vector2i = Vector2i(412, 839)
const PIXEL_7_LANDSCAPE: Vector2i = Vector2i(863, 360)
const PIXEL_7_SCALE: float = 2.625





## `holdKeys(page, [code], ms)` for one key (a typed Array for ScreensPage.hold_keys).
func _hold(code: String, ms: int) -> void:
	var codes: Array[String] = [code]
	hold_keys(codes, ms)


## The walk's tree nearest Zampano (`s.map.props.filter((t) => t.kind === 'tree').sort(by distance)[0]`), null when the
## park has none (the TS reads `undefined.x` then: a TypeError).
func _nearest_tree(s: GameScene) -> GameMap.MapProp:
	var p: Zampano = s.player
	var trees: Array = []
	for t: GameMap.MapProp in s.map.props:
		if t.kind == "tree":
			trees.append(t)
	StableSort.sort(trees, func(a: GameMap.MapProp, b: GameMap.MapProp) -> float:
		return JsMath.hypot(a.x - p.gx, a.y - p.gy) - JsMath.hypot(b.x - p.gx, b.y - p.gy))
	return trees[0] if not trees.is_empty() else null


## The treat nearest Zampano (`[...s.rules.treats].sort(by distance)[0]`), null when none is left.
func _nearest_treat(s: GameScene) -> Items.Treat:
	var p: Zampano = s.player
	var near: Array = s.rules.treats.duplicate()
	StableSort.sort(near, func(a: Items.Treat, b: Items.Treat) -> float:
		return JsMath.hypot(a.gx - p.gx, a.gy - p.gy) - JsMath.hypot(b.gx - p.gx, b.gy - p.gy))
	return near[0] if not near.is_empty() else null


## The walk's scene, or a failure naming the scenario when there is none (the TS's evaluate would throw).
func _walk(what: String) -> GameScene:
	var s: GameScene = r.walk_scene()
	if s == null:
		r.fail("%s: no walk scene (%s)" % [what, r.top_kind()])
	return s


## OPTIONS > WORLD (a trial): the Green Zone walk, 3.4's walk and 7.1's walk in each WORLD look, each on a page of its
## own at `<query>&world=<look>`; the story's cards and lines skipped to the walk, so every look is shot at the same
## step; 1.5 s, then `__sv.world()` checked (logged when it is not the look asked for) and the shot world-<where>-<look>.
func scenario_world() -> bool:
	var spots: Array[Array] = [
		["walk", "?skip=game", ""],
		["3.4", "?story=3.4", "WalkStep"],
		["7.1", "?story=7.1", "WalkStep"],
	]
	for spot: Array in spots:
		var where: String = spot[0]
		var query: String = spot[1]
		var step_kind: String = spot[2]
		for look: String in ["flat", "curved", "globe"]:
			if not open_game("%s&world=%s" % [query, look]):
				return false
			# The story's cards and lines skipped to the walk, so every look is shot at the same step.
			if step_kind != "":
				skip_to(step_kind)
			wait(1500)
			var seen: Dictionary = Runner.sv().call("world")
			if seen.get("look") != look or seen.get("curved") != (look != "flat"):
				print("[world] %s %s: %s" % [where, look, JsJson.stringify(seen)])
			if not await shot("world-%s-%s" % [where, look]):
				return false
			close_page()
	return true


## M1: walking up the path, then standing behind a tree (occlusion fade).
func scenario_m1() -> bool:
	if not open_game("?skip=game"):
		return false
	_hold("KeyW", 1500)
	_hold("KeyD", 400)
	wait(400)
	if not await shot("m1-walk"):
		return false
	# Behind a tree near the start.
	var s: GameScene = _walk("m1")
	if s == null:
		return false
	var tree: GameMap.MapProp = _nearest_tree(s)
	if tree == null:
		return r.fail("m1: the park has no tree")
	s.teleport(tree.x - 0.62, tree.y - 0.62)
	s.player.face("NW")
	wait(700)
	if not await shot("m1-behind-tree"):
		return false
	print(JsJson.stringify(r.walk_scene().debug_state()))
	close_page()
	return true


## M2: HUD, treats, digestion warning, poop on the path, pee cleaning.
func scenario_m2() -> bool:
	if not open_game("?skip=game"):
		return false
	_hold("KeyW", 900)
	wait(300)
	if not await shot("m2-hud"):
		return false
	# Eat the nearest treats until the digestion warning starts (a poop every ~29 treats).
	for k: int in 60:
		var s: GameScene = _walk("m2")
		if s == null:
			return false
		var warned: bool = false
		if s.rules.digestion.warning:
			warned = true
		else:
			var t: Items.Treat = _nearest_treat(s)
			if t == null:
				return r.fail("m2: no treat left to eat before the digestion warning")
			s.teleport(t.gx + 0.05, t.gy + 0.05)
		if warned:
			break
		wait(450 if k < 4 else 150)
	wait(300)
	# Stand on the path while the warning runs out → heavy poop.
	var scene: GameScene = _walk("m2")
	if scene == null:
		return false
	var m: GameMap = scene.map
	var p: Zampano = scene.player
	var best_i: int = -1
	var best_j: int = -1
	var best_d: float = 0.0
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) == 2:  # 2: Ground.PATH, as the TS writes it
				var d: float = JsMath.hypot(i + 0.5 - p.gx, j + 0.5 - p.gy)
				if best_i < 0 or d < best_d:
					best_i = i
					best_j = j
					best_d = d
	if best_i < 0:
		return r.fail("m2: the park has no path")
	scene.teleport(best_i + 0.5, best_j + 0.5)
	wait(1200)
	if not await shot("m2-warning"):
		return false
	wait(2300)
	if not await shot("m2-poop"):
		return false
	print("after poop ", JsJson.stringify(r.walk_scene().debug_state()))
	wait(1200)
	key_press("Space")
	wait(450)
	if not await shot("m2-pee"):
		return false
	wait(900)
	print("after pee ", JsJson.stringify(r.walk_scene().debug_state()))
	close_page()
	return true


## M3: title → NEW GAME → the Green Zone card → briefing → walk → pause → level end; then game over.
func scenario_m3() -> bool:
	if not open_game(""):
		return false
	Storage.remove(CampaignSave.KEY)
	r.flow().to_title()
	wait(1500)
	if not await shot("m3-title"):
		return false
	key_press("Enter")  # NEW GAME
	# (The TS waits 150 ms; its real-time shot lands later, past the transition's midpoint (FX.TRANSITION_TIME 0.45 s:
	# the card swapped in at 0.225 s), and shows the card under the glitch with no flash (the glitch's peak under 0.6:
	# past 0.315 s) and the glitch still on (before 0.45 s). 150 ms of steps is still the title: 350 ms (21 steps) is the
	# TS image's moment; the 200 ms come off the next wait, so the card's own shot stays 1.8 s after NEW GAME. The
	# glitch is on the canvas (Game.present), not in the logical view: _shot_through_transition.)
	wait(350)
	if not await _shot_through_transition("m3-glitch-transition"):
		return false
	wait(1450)
	if not await shot("m3-walk-card"):  # the one Green Zone card (level 1)
		return false
	# A finger, as on the phone: the Briefing words its hints for touch (Input.usingTouch).
	tap_middle()
	wait(1400)
	if not await shot("m3-briefing"):
		return false
	tap_middle()
	wait(500)
	# (The TS holds W 500 ms; in the browser the key up reaches the game a frame after the 500 ms, and its image shows
	# TREATS 1 and SCORE 0050 under the pause: the first treat ahead eaten. 30 steps leave him 0.1 tile short of it (the
	# treat 0.65 away, PICKUP_RADIUS 0.55), eaten only after the pause; 31 steps (517 ms) are the TS image's walk.)
	_hold("KeyW", 517)
	key_press("Escape")
	wait(400)
	if not await shot("m3-pause"):
		return false
	key_press("Escape")
	wait(300)
	# Jump to the exit.
	var s: GameScene = _walk("m3")
	if s == null:
		return false
	s.rules.stats.coins = 10
	s.teleport(s.map.exit.x + 1.2, s.map.exit.y + 1.2)
	_hold("KeyW", 700)
	# "You've been supervillained" snaps in before the score.
	if not until(func() -> bool: return r.top_kind() == "SupervillainedScene", 15000, "m3: the snap"):
		return false
	# (The TS waits 60 ms; its real-time shot lands later (its snap also starts its clock only once its picture is in:
	# SupervillainedScene returns while `art === undefined`, tryLoadTexture loading it asynchronously in the browser;
	# Godot loads it at once). Its image shows the white flash almost gone (FLASH_TIME 0.3 s: a faint haze left) and the
	# sparks just out of the logo's edge; at 60 ms the flash covers everything, as the lock's stepped gz-snap shows 4
	# steps in. The haze left is the TS image's 13 steps in (its mean brightness 94.0, Godot's 94.6 there, 105.6 a step
	# before and 83.7 a step after; 89.5 % of the pixels within 8 of the TS's, 0.6 % at 15 steps): 217 ms (13 steps)
	# here. The next wait as the TS's.)
	wait(217)
	if not await shot("m3-supervillained-snap"):
		return false
	wait(700)
	if not await shot("m3-supervillained"):
		return false
	if not until(func() -> bool: return r.top_kind() == "LevelEndScene", 15000, "m3: the level end"):
		return false
	wait(4200)
	if not await shot("m3-level-end"):
		return false
	print("top after exit: ", r.top_kind())
	# RETRY asks first (NO selected); Escape says no and shows the Level End again.
	var rows: PackedStringArray = Runner.row_labels(r.top_menu())
	for k: int in range(rows.find("RETRY")):
		key_press("ArrowDown")
	key_press("Enter")
	wait(500)
	if not await shot("m3-retry-ask"):
		return false
	print("RETRY asks: ", r.top_kind())
	key_press("Escape")
	wait(300)
	print("after Escape: ", r.top_kind())
	# Retry, then starve twice → game over.
	key_press("ArrowDown")
	key_press("ArrowUp")
	r.flow().restart()
	wait(900)
	for k: int in 2:
		var walk: GameScene = _walk("m3")
		if walk == null:
			return false
		walk.player.invulnerable = 0
		walk.rules.hunger.value = 0.01
		wait(900)
	wait(1800)
	if not await shot("m3-game-over"):
		return false
	print("top after starving: ", r.top_kind())
	print("records: ", _item("records"), " coins: ", _item("coins"))
	close_page()
	return true


## A shot (ScreensRunner.shot: the logical view) taken while the glitch transition runs, saved again as the page shows
## it: the TS's `page.screenshot` takes the whole page, the stage under its GlitchFilter, whereas the port's glitch is
## the material of Game.present (the canvas), outside the logical view the runner saves. The window's frame just drawn,
## the canvas's rectangle cut out and brought down to the logical size (the glitch shader works in logical pixels:
## every scale x scale block is one logical pixel), written over the runner's file. Without a transition running, the
## runner's shot as it is.
func _shot_through_transition(shot_name: String) -> bool:
	if not await shot(shot_name):
		return false
	var path: String = r.out_path(shot_name)
	if not game.transition.busy or path == "":
		return true
	var window: Image = Runner.tree_of().root.get_texture().get_image()
	var v: Display.SvViewport = game.view
	var box: Rect2i = Rect2i(floori(v.css_left), floori(v.css_top), floori(v.css_width), floori(v.css_height))
	if not Rect2i(Vector2i.ZERO, window.get_size()).encloses(box):
		return r.fail("%s: the canvas %s is not inside the window %s" % [shot_name, box, window.get_size()])
	var page: Image = window.get_region(box)
	page.resize(floori(v.width), floori(v.height), Image.INTERPOLATE_NEAREST)
	page.convert(Image.FORMAT_RGB8)
	var err: Error = page.save_png(path)
	print("shot %s through the transition (the canvas, %dx%d) -> %s" % [shot_name, page.get_width(), page.get_height(), path])
	if err != OK:
		return r.fail("%s could not be written (error %d)" % [path, err])
	return true


## `localStorage.getItem('supervillained:<key>')` as the TS logs it: the stored JSON text, or null.
static func _item(key: String) -> String:
	var v: Variant = Storage.get_value(key, null)
	return JsJson.stringify(v) if v != null else "null"


## M4: scripted "under attack" with Bagnaskiz, barking him away, a cat and a magnet ball.
func scenario_m4() -> bool:
	if not open_game("?skip=game"):
		return false
	# Jump past 70% of the walk → scripted attack. (The band's ambush at the middle is its own
	# scenario, `ambush`: here it is skipped, as when he has already passed it.)
	var s: GameScene = _walk("m4")
	if s == null:
		return false
	if s.ambush != null:
		s.ambush.skip()
	var m: GameMap = s.map
	var d0: float = m.exit_distance[m.index(m.start_tile.i, m.start_tile.j)]
	var best_i: int = -1
	var best_j: int = -1
	var best_err: float = 0.0
	for j: int in m.height:
		for i: int in m.width:
			if m.ground_at(i, j) != 2:
				continue
			var d: float = m.exit_distance[m.index(i, j)]
			var err: float = absf(d - d0 * 0.28)
			if best_i < 0 or err < best_err:
				best_i = i
				best_j = j
				best_err = err
	if best_i < 0:
		return r.fail("m4: the park has no path")
	s.teleport(best_i + 0.5, best_j + 0.5)
	# (The TS waits 900 ms; its real-time page runs slow right after the jump (the new part of the park drawn: frames
	# dropped, its walk clock still at 00:00 at the shot), and both its images (upright and sideways) show the three
	# POLLUTION SURGE! popups risen as Godot's are 800 ms in, the GREEN ZONE / UNDER ATTACK title in an off beat of its
	# 7 Hz flash. At 900 ms of steps the popups are gone and the title is on (the lock's stepped gz-attack-title shows the
	# same at 54 steps): 800 ms (48 steps); the 100 ms go to the next wait, so m4-attack stays 4.4 s after the jump.)
	wait(800)
	if not await shot("m4-attack-title"):
		return false
	wait(3600)
	if not await shot("m4-attack"):
		return false
	print("attack ", JsJson.stringify(r.walk_scene().debug_state()))
	# Bark three times at Bagnaskiz from close range.
	for k: int in 3:
		s = _walk("m4")
		if s == null:
			return false
		var pug: Critters.Bagnaskiz = s.threats.pug
		if pug != null:
			m = s.map
			for o: Array in ScreensRunner.BARK_OFFSETS:
				var dx: float = o[0]
				var dy: float = o[1]
				if m.is_walkable(floori(pug.gx + dx), floori(pug.gy + dy)):
					s.teleport(pug.gx + dx, pug.gy + dy)
					break
			Runner.sv().call("face_toward", pug.gx, pug.gy)
		key_press("KeyJ")
		# (The TS waits 120 ms after the third bark; its real-time shot lands after the bark wave has reached the pug
		# (Threats: a hit lands distance / BARK.WAVE_SPEED later, about 0.16 s at 1.4 tiles) and shows HIT 3/3 and BYE
		# PUG! +400, the pug fleeing. 120 ms of steps is before the hit (HIT 2/3 still up, as the lock's stepped gz-bark
		# shows at 7 steps): 250 ms (15 steps); the 130 ms come off the next wait, the log after the barks at the TS's
		# 920 ms.)
		wait(250 if k == 2 else 700)
		if k == 2 and not await shot("m4-bark"):
			return false
	wait(670)
	print("after barks ", JsJson.stringify(r.walk_scene().debug_state()["pug"]))
	# Heal the zone so the attack can end, then a cat and a ball.
	s = _walk("m4")
	if s == null:
		return false
	# (The map's dirt read afresh at each tile: a packed array is a value, clean() changes the map's own.)
	for k: int in s.map.dirt.size():
		if s.map.dirt[k] > 0:
			s.map.clean((k % s.map.width) + 0.5, floori(float(k) / float(s.map.width)) + 0.5, 0.1)
	wait(2500)
	print("healed ", JsJson.stringify(r.walk_scene().debug_state()["attack"]))
	s = _walk("m4")
	if s == null:
		return false
	s.threats._cat_timer = 0
	s.threats._ball_timer = 0
	wait(1200)
	if not await shot("m4-cat-ball"):
		return false
	var spawned: Dictionary = r.walk_scene().debug_state()
	print("spawned ", JsJson.stringify({"cats": spawned["cats"], "balls": spawned["balls"]}))
	# Walk into the ball's magnet.
	s = _walk("m4")
	if s == null:
		return false
	if not s.threats.balls.is_empty():
		var b: Critters.Ball = s.threats.balls[0]
		s.teleport(b.gx + 2.2, b.gy + 0.2)
	wait(1500)
	var after: Dictionary = r.walk_scene().debug_state()
	print("ball ", JsJson.stringify({"state": (after["player"] as Dictionary)["state"],
		"time": (after["stats"] as Dictionary)["time"], "balls": after["balls"]}))
	# (The TS shoots at once after the log; its real-time shot lands later (the log's round trip and the capture), and
	# both its images (upright and sideways) show him coming back with the ball (facing SE) and the DISTRACTED! +5s
	# popup gone. Here he grabs the ball 0.5 s after the jump, the fetch (BALL.FETCH_TIME 2 s) turns back at 1.5 s with
	# the popup still up, and from 1.6 s he comes back without it: 200 ms (12 steps) more, the log kept at 1.5 s.)
	wait(200)
	if not await shot("m4-fetch"):
		return false
	close_page()
	return true


## The Green Zone: Bagnaskiz's band waiting half way, their voices, NOW!, the fright, the mess.
func scenario_ambush() -> bool:
	if not open_game("?skip=game"):
		return false
	wait(1200)
	# On the road at about 38 % of the walk: voices from off-screen, at the sides of the view.
	var s: GameScene = _walk("ambush")
	if s == null:
		return false
	s.teleport(58.9, 57.5)
	for k: int in 16:
		wait(250)
		if r.voices_heard():
			break
	if not await shot("g-ambush-voices"):
		return false
	# 47 %: nobody in sight on the road ahead; only their voices.
	r.walk_scene().teleport(51.1, 48.6)
	# (The TS waits 2400 ms; its real-time shot lands later (the voices shot's capture and the jump's round trip come
	# first), and both its images show the road with no line over it: the PEE (SPACE) TO CLEAN IT! tip (FX.TIP_TIME 3 s,
	# up at the voices shot) run out, their next voice not yet in. Here the tip runs out between 2.5 and 2.6 s after this
	# jump and the next voice comes at 2.7 s: 2600 ms (156 steps). W goes down after it, as the TS's after its late shot.)
	wait(2600)
	if not await shot("g-ambush-waiting"):
		return false
	# Up the road to the middle: the big NOW!, and the band rushing in from the sides.
	key_down("KeyW")
	var k_now: int = 0
	while k_now < 40 and r.ambush_phase() == "voices":
		wait(50)
		k_now += 1
	key_up("KeyW")
	wait(200)
	if not await shot("g-ambush-now"):
		return false
	# (The TS waits 250 ms; its real-time shot lands later (the NOW! shot's capture first), and its current image (the
	# upright one) shows the band at him and his fright begun: the "! !" over him, greyed. Here that comes 300 ms after
	# the NOW! shot, the band as the TS image has them at 400 ms: 400 ms (24 steps). The fright's loop waits for its
	# phase as the TS's does.)
	wait(400)
	if not await shot("g-ambush-rush"):
		return false
	var k_scare: int = 0
	while k_scare < 40 and r.ambush_phase() != "scare":
		wait(50)
		k_scare += 1
	wait(1300)
	if not await shot("g-ambush-scare"):
		return false
	var k_done: int = 0
	while k_done < 120 and r.ambush_phase() != "done":
		wait(50)
		k_done += 1
	wait(400)
	if not await shot("g-ambush-after"):
		return false
	s = _walk("ambush")
	if s == null:
		return false
	var st: Dictionary = s.debug_state()
	st["bandPoops"] = float(s.rules.poops.size())
	st["ownPoops"] = s.rules.stats.poops
	print("ambush ", JsJson.stringify(st))
	# He barks back (the owner): a new walk to the fright, and a bark at once: WOOF!, his colour
	# back, the one it reached pushed off with a YIP!. Played by steps with the loop stopped
	# (the runner holds the loop: `sv.step(1)` is one logic step and one render).
	r.flow().play(1)
	wait(900)
	s = _walk("ambush")
	if s == null:
		return false
	if s.ambush == null:
		return r.fail("ambush: the walk has no ambush to bark back at")
	var input: SvInput = game.input
	s.teleport(51.1, 48.6)
	input.override = SvInput.Override.new(0, -0.7)
	var k_jump: int = 0
	while k_jump < 600 and s.ambush.director.phase != "jump":
		r.sv_step(1)
		k_jump += 1
	input.override = null
	var k_fright: int = 0
	while k_fright < 300 and s.ambush.director.phase != "scare":
		r.sv_step(1)
		k_fright += 1
	r.sv_step(20)
	input.trigger("bark")
	r.sv_step(10)
	print("barkback ", JsJson.stringify({"player": s.player.state, "cut": s.ambush.director.cut_by}))
	if not await shot("g-ambush-barkback"):
		return false
	close_page()
	return true


## M5: juice — treat popup + geometric particles, marking a tree, running dust, audio on.
func scenario_m5() -> bool:
	if not open_game(""):
		return false
	Storage.remove(CampaignSave.KEY)
	r.flow().to_title()
	wait(1300)
	key_press("Enter")  # NEW GAME (also unlocks audio)
	wait(1400)
	# A click a little below the middle: (200, 500) upright, in proportion sideways (in the window).
	var at: PackedFloat64Array = middle_at()
	mouse_click(at[0], at[1])  # the Green Zone card
	wait(1400)
	at = middle_at()
	mouse_click(at[0], at[1])  # briefing → play
	wait(400)
	key_down("ShiftLeft")
	_hold("KeyW", 900)
	key_up("ShiftLeft")
	var s: GameScene = _walk("m5")
	if s == null:
		return false
	var t: Items.Treat = _nearest_treat(s)
	if t == null:
		return r.fail("m5: no treat in the park")
	s.teleport(t.gx + 0.05, t.gy + 0.05)
	wait(160)
	if not await shot("m5-treat"):
		return false
	wait(900)
	s = _walk("m5")
	if s == null:
		return false
	var tree: GameMap.MapProp = _nearest_tree(s)
	if tree == null:
		return r.fail("m5: the park has no tree")
	s.teleport(tree.x + 0.7, tree.y + 0.3)
	wait(200)
	key_press("Space")
	wait(380)
	if not await shot("m5-marking"):
		return false
	var d: Dictionary = r.walk_scene().debug_state()
	print("m5 ", JsJson.stringify({"score": (d["stats"] as Dictionary)["score"], "marks": (d["stats"] as Dictionary)["marks"],
		"audio": game.audio.is_ready()}))
	close_page()
	return true


## M6: the app on a phone-sized screen (Pixel 7 emulation): title and gameplay. The TS opens a context of the Pixel 7
## (held sideways under SV_LANDSCAPE) at the game's address, no query, and waits for `__sv`: here the boot's own page
## (its title), its window made the phone's (set_viewport_size: the viewport in device px, Godot's window being in device
## px), then the TS's 1.3 s.
func scenario_m6() -> bool:
	var css: Vector2i = PIXEL_7_LANDSCAPE if r.args.landscape else PIXEL_7
	set_viewport_size(floori(css.x * PIXEL_7_SCALE), floori(css.y * PIXEL_7_SCALE))
	if r.top_kind() != "TitleScene":
		return r.fail("m6: the game did not boot on its title (%s)" % r.top_kind())
	# (The TS's freshly booted page lags in real time: its upright image caught the title's intro (the menu not yet
	# shown: TitleScene's `time > 0.5`), its sideways one (an older run) the title settled. The TS's 1.3 s here.)
	wait(1300)
	if not await shot("m6-phone-title"):
		return false
	# NEW GAME, the Green Zone card, the briefing: then the phone's back button pauses the walk.
	var story: Variant = r.game_story()
	if story == null:
		return r.fail("m6: no story (__sv.flow.story)")
	(story as Object).call("new_game")
	for ms: int in [1000, 1400]:
		wait(ms)
		_phone_tap_middle(css)
	wait(700)
	r.flow().back()
	wait(400)
	if not await shot("m6-phone-back-pause"):
		return false
	print("top after back: ", r.top_kind(), " view ", JsJson.stringify([game.width, game.height, game.view.scale]))
	close_page()
	return true


## `tapMiddle(page)` on the phone: middleAt of its CSS viewport ((200, 500) upright, in proportion sideways), tapped at
## the device px the window is in.
func _phone_tap_middle(css: Vector2i) -> void:
	var cx: float = 200.0
	var cy: float = 500.0
	if css.x > css.y:
		cx = JsMath.round(css.x / 2.0)
		cy = JsMath.round(css.y * 500.0 / 860.0)
	tap(cx * PIXEL_7_SCALE, cy * PIXEL_7_SCALE)


## M1: the floating touch joystick (mouse-driven pointer events).
func scenario_joystick() -> bool:
	if not open_game("?skip=game"):
		return false
	var s: GameScene = _walk("joystick")
	if s == null:
		return false
	var before: Dictionary = s.debug_state()
	var at: PackedFloat64Array = thumb_at()
	var jx: float = at[0]
	var jy: float = at[1]
	mouse_move(jx, jy)
	mouse_down()
	mouse_move(jx + 40, jy - 50, 5)
	# (The TS waits 1200 ms; its real-time shot lands later (the page's first capture), and its image shows him running
	# about two tiles further up than 1200 ms of steps take him: the view as Godot's 1500 ms in (60.6 % of the pixels
	# identical to the TS's, 39.9 % at 1200 ms, 59.8 % at 1550): 1500 ms (90 steps).)
	wait(1500)
	if not await shot("m1-joystick"):
		return false
	mouse_up()
	var after: Dictionary = r.walk_scene().debug_state()
	print("joystick moved from ", JsJson.stringify(before["player"]), " to ", JsJson.stringify(after["player"]))
	close_page()
	return true
