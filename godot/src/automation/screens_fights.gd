## New, no TS twin: the fights (the sword and shield, the cut-off, the dirty trick, the toll) and the cast scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
##
## The TS's names here: `window.__sv.top()` is the story scene on top (`_scene()`), its `current?.combat` the running
## walk's Combat (WalkStep._combat; `_combat_of`: a ResumeStep unwrapped only where the TS's `S` expression unwraps it),
## a foe's `foe.rush` / `foe.trick` / `foe.toll` CutOff.Rush, DirtyTrick.Trick, Toll.TollState (their `phase`, `t`,
## `lane` {from, to}, `spot`, `target`), `cb.pileSpots` Combat.pile_spots, `player.setPosition` set_grid_position,
## `world.snapCamera()` snap_camera(), `world.map.isWalkable` / `circleBlocked` is_walkable / circle_blocked,
## `actionMode` action_mode, `player.animator.key` the same, `game.input.usingTouch` / `gestureZone` / `lastGesture` /
## `buttons` using_touch / gesture_zone / last_gesture / buttons, `game.updateSettings` update_settings (the controls'
## `hand`); `__sv.step(n)` with the loop stopped is `r.sv_step(n)` (the runner's loop is always stopped: the TS's
## `game.loop.stop()` has nothing to do here); `localStorage.clear()` is the run's storage emptied (`_clear_storage`).
## A `console.log` of the TS is a `print` starting "screens: " (shot.sh shows those lines); the TS's numbers in a
## `JSON.stringify` go through JsJson.
extends ScreensPage



# --- shared: the page's clock, its scene, its walk's fight -----------------------------------------------------------



## The story scene on top (`window.__sv.top()` where the TS reads a story scene's members), or null.
func _scene() -> StoryScene:
	var t: SvScene = r.top()
	return t as StoryScene if t is StoryScene else null


## `page.evaluate(() => localStorage.clear())`: the page's storage emptied (Runner._clear_dir, the harness's clear()).
func _clear_storage() -> void:
	Runner._clear_dir(Storage.dir)


## `window.__sv.top().current?.combat` (`unwrap` false), or the TS's `S` expression's `cb` (`unwrap` true: the current
## step with its ResumeStep wrappers taken off, `c && c.combat`): the running walk's fight, null when the top is no story
## scene or the step is no walk (a step with no `combat`).
func _combat_of(unwrap: bool) -> Combat:
	var s: StoryScene = _scene()
	if s == null:
		return null
	var c: Step = s.current
	while unwrap and c != null and c.kind == "ResumeStep":
		c = (c as Step.ResumeStep).inner
	return (c as WalkStep)._combat if c is WalkStep else null


## The first foe of `cb` with a rush ("rush"), a trick ("trick") or a toll ("toll") (`cb.foes.find((a) => a.foe &&
## a.foe.<what>)`), or null.
static func _foe_with(cb: Combat, what: String) -> Actor:
	if cb == null:
		return null
	for a: Actor in cb.foes:
		if a.foe == null:
			continue
		if (what == "rush" and a.foe.rush != null) or (what == "trick" and a.foe.trick != null) \
				or (what == "toll" and a.foe.toll != null):
			return a
	return null


## `map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4)`: open ground for him.
static func _open_ground(map: GameMap, x: float, y: float) -> bool:
	return map.is_walkable(floori(x), floori(y)) and not map.circle_blocked(x, y, 0.4)


## `+x.toFixed(n)` as the TS's JSON writes it.
static func _fixed(x: float, n: int) -> float:
	return JsNumber.parse_decimal(JsMath.to_fixed(x, n))


## `{ x, y }` of a point, for a JSON line.
static func _xy(q: SvProjection.Vec2) -> Dictionary:
	return {"x": q.x, "y": q.y}


# --- fight --------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `fight`: the touch controls in a fight (2.3's sparring among the squires): a swipe up (the
## sword), a swipe down (the shield), a squire's swing coming (the red ring), the switcher tapped (SWORD -> SHIELD), the
## left hand (the buttons and the gestures on the left, the joystick on the right): shots f-swipe-sword,
## f-swipe-shield, f-ring, f-switcher, f-left-hand.
func scenario_fight() -> bool:
	# The page at ?story=2.3; its storage cleared and the input told a finger was seen (usingTouch).
	if not open_game("?story=2.3"):
		return false
	_clear_storage()
	game.input.using_touch = true
	# skipTo('WalkStep', 4): the sparring walk.
	var st: Variant = skip_to("WalkStep", 4)
	print("screens: sparring: %s" % (JsJson.stringify((st as Dictionary)["player"]) if st != null else "null"))
	# (The skipped walks left him at the start: put him where the charge ends, among the squires.)
	var s: StoryScene = _scene()
	if s == null:
		return r.fail("screens: fight: no story scene to place Zampano in (%s; the TS throws)" % r.top_kind())
	s.player.set_grid_position(8.5, 10.5)
	s.world.snap_camera()
	wait(500)
	# Logical px -> page px (the canvas's rectangle: window_x / window_y), and the gesture zone as it is now (the TS's
	# evaluate returns a copy).
	var gz: InputTypes.Zone = game.input.gesture_zone
	var zone: InputTypes.Zone = InputTypes.Zone.new(gz.x, gz.y, gz.w, gz.h)
	# swipe(-1): up, the sword.
	_swipe(zone, -1)
	wait(60)
	if not await shot("f-swipe-sword"):
		return false
	var g: InputTypes.GestureEvent = game.input.last_gesture
	print("screens: gesture: %s" % (JsJson.stringify({"kind": g.kind, "x": g.x, "y": g.y, "seq": float(g.seq)})
		if g != null else "null"))
	wait(700)
	# swipe(1): down, the shield.
	_swipe(zone, 1)
	wait(150)
	if not await shot("f-swipe-shield"):
		return false
	# Wait for a squire's swing to come (the red ring filling under him): at most 40 looks, 60 ms apart.
	for k: int in 40:
		if _winding():
			break
		wait(60)
	if not await shot("f-ring"):
		return false
	# The switcher: SWORD -> SHIELD (a tap on the 'switch' button where it is now).
	var b: InputTypes.VirtualButton = game.input.buttons.get("switch")
	if b == null:
		return r.fail("screens: fight: the input has no 'switch' button (the TS's read of b.x throws)")
	var sw: Dictionary = {"x": b.x, "y": b.y, "enabled": b.enabled}
	tap(window_x(b.x), window_y(b.y))
	wait(250)
	var now: StoryScene = _scene()
	print("screens: switcher %s mode now %s" % [JsJson.stringify(sw), now.action_mode if now != null else "undefined"])
	if not await shot("f-switcher"):
		return false
	# Left hand: the buttons and the gestures move to the left, the joystick to the right.
	game.update_settings(func(x: Settings) -> void: x.controls.hand = "left")
	wait(400)
	if not await shot("f-left-hand"):
		return false
	var c: Combat = _combat_of(false)
	var state: Variant = null
	if c != null:
		var hps: Array = []
		for a: Actor in c.foes:
			hps.append(_fixed(a.foe.hp, 1) if a.foe != null else null)
		state = {"health": c.health, "routed": c.routed, "foes": hps}
	print("screens: fight state %s" % JsJson.stringify(state))
	close_page()
	return true


## fight's `swipe(dir)`: the mouse moved to the gesture zone (its middle across, 45% down), pressed, moved 70 px up
## (dir -1) or down (dir 1) in 4 moves, let go.
func _swipe(zone: InputTypes.Zone, dir: int) -> void:
	var x: float = window_x(zone.x + zone.w / 2)
	var y: float = window_y(zone.y + zone.h * 0.45)
	mouse_move(x, y)
	mouse_down()
	mouse_move(x, y + dir * 70, 4)
	mouse_up()


## `window.__sv.top().current?.combat?.foes.some((a) => a.foe && a.foe.windup > 0 && a.foe.windup < 0.3)`.
func _winding() -> bool:
	var c: Combat = _combat_of(false)
	if c == null:
		return false
	for a: Actor in c.foes:
		if a.foe != null and a.foe.windup > 0 and a.foe.windup < 0.3:
			return true
	return false


# --- cutoff -------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `cutoff`: Jack's cut-off (systems/combat/cut_off.gd) in the 4.1 errand, flat and in the
## curved world: the red lane filling in his run-up, the dash down it, and Jack winded after a miss (Zampano put out of
## the lane in the run-up): shots cutoff-<world>-lane, cutoff-<world>-run, cutoff-<world>-winded.
func scenario_cutoff() -> bool:
	for world: String in ["flat", "curved"]:
		if not open_game("?story=4.1&world=%s" % world):
			return false
		_clear_storage()
		skip_to("WalkStep")
		# Stand 3.3 tiles from Jack on open ground, somewhere he can cut across.
		var placed: Variant = _cutoff_place()
		if placed is bool:
			return false
		print("screens: cutoff %s: Zampano at %s" % [world, JsJson.stringify(placed)])
		var half: Dictionary = _jack_until(func(j: Dictionary) -> bool: return j["phase"] == "windup" and float(j["t"]) < 0.5)
		print("screens: cutoff %s: run-up %s" % [world, JsJson.stringify({"phase": half["phase"], "lane": half["lane"]})
			if not half.is_empty() else "null"])
		if not await shot("cutoff-%s-lane" % world):
			return false
		# Step out of the lane while it fills: he dashes past into nothing.
		if not half.is_empty() and not _step_out_of_lane(half["lane"]):
			return false
		var dash: Dictionary = _jack_until(func(j: Dictionary) -> bool: return j["phase"] == "run")
		print("screens: cutoff %s: run %s" % [world, JsJson.stringify({"x": _fixed(float(dash["x"]), 2),
			"y": _fixed(float(dash["y"]), 2)}) if not dash.is_empty() else "null"])
		wait(150)
		if not await shot("cutoff-%s-run" % world):
			return false
		var winded: Dictionary = _jack_until(func(j: Dictionary) -> bool: return j["phase"] == "winded", 200)
		print("screens: cutoff %s: winded %s" % [world, not winded.is_empty()])
		wait(300)
		if not await shot("cutoff-%s-winded" % world):
			return false
		var c: Combat = _combat_of(false)
		print("screens: cutoff %s: fight %s" % [world, JsJson.stringify({"health": c.health, "routed": c.routed})
			if c != null else "null"])
		close_page()
	return true


## cutoff's `jack()`: the foe with a rush in the running walk's fight (`current?.combat`), as {x, y, phase, t, lane}
## (lane {from: {x, y}, to: {x, y}} or null: the TS's evaluate returns a copy); {} (the TS's null) when there is none.
func _jack() -> Dictionary:
	var a: Actor = _foe_with(_combat_of(false), "rush")
	if a == null:
		return {}
	var k: CutOff.Rush = a.foe.rush
	var lane: Variant = null
	if k.lane != null:
		lane = {"from": _xy(k.lane.from), "to": _xy(k.lane.to)}
	return {"x": a.gx, "y": a.gy, "phase": k.phase, "t": k.t, "lane": lane}


## cutoff's `until(ok, tries)`: Jack's state once `ok` holds of it, 40 ms between looks, at most `tries` looks; {} (the
## TS's null) when it never did.
func _jack_until(ok: Callable, tries: int = 120) -> Dictionary:
	for k: int in tries:
		var j: Dictionary = _jack()
		if not j.is_empty() and ok.call(j):
			return j
		wait(40)
	return {}


## cutoff's `place()`: Zampano 3.3 tiles from Jack, at the first of 16 bearings on open ground (the camera snapped on
## him): {x, y}, or null when no bearing was open; false (and a failure) when there is no walk with Jack in it (the
## TS's `s.current.combat.foes.find(...)` and `a.gx` throw).
func _cutoff_place() -> Variant:
	var s: StoryScene = _scene()
	var a: Actor = _foe_with(_combat_of(false), "rush")
	if s == null or a == null:
		return r.fail("screens: cutoff: no walk with Jack's cut-off in it (%s; the TS throws)" % r.top_kind())
	var map: GameMap = s.world.map
	for k: int in 16:
		var ang: float = (float(k) / 16) * PI * 2
		var x: float = a.gx + JsMath.cos(ang) * 3.3
		var y: float = a.gy + JsMath.sin(ang) * 3.3
		if _open_ground(map, x, y):
			s.player.set_grid_position(x, y)
			s.world.snap_camera()
			return {"x": x, "y": y}
	return null


## cutoff's step out of the lane `l` ({from, to}): Zampano 1.6 tiles across it, on the first side (left, then right)
## that is open ground: true. False (and a failure) where the TS's evaluate throws: no story scene on top (`s.player`)
## or no lane (`l.to.x` of null).
func _step_out_of_lane(l: Variant) -> bool:
	var s: StoryScene = _scene()
	if s == null or l == null:
		return r.fail("screens: cutoff: no %s to step out of (%s; the TS throws)" % ["lane" if s != null else "story scene",
			r.top_kind()])
	var lane: Dictionary = l
	var p: Zampano = s.player
	var dx: float = float(lane["to"]["x"]) - float(lane["from"]["x"])
	var dy: float = float(lane["to"]["y"]) - float(lane["from"]["y"])
	var length: float = JsMath.hypot(dx, dy)
	if length == 0.0 or is_nan(length):
		length = 1
	var map: GameMap = s.world.map
	for k: float in [1.0, -1.0]:
		var x: float = p.gx - (dy / length) * 1.6 * k
		var y: float = p.gy + (dx / length) * 1.6 * k
		if _open_ground(map, x, y):
			p.set_grid_position(x, y)
			return true
	return true


# --- trick --------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `trick`: Watson's dirty trick (systems/combat/dirty_trick.gd) in the 4.3 errand, flat, curved
## and on the globe: the orange ring at the spot as he sets off (go), filling as he squats, the pile left alone with its
## ring, Zampano stepping in it (YUCK!), and a bark in the squat (stopped). Played by steps with the loop stopped
## (`__sv.step(n)`: r.sv_step): shots trick-<world>-go, -squat, -pile, -yuck, -stopped.
func scenario_trick() -> bool:
	for world: String in ["flat", "curved", "globe"]:
		if not open_game("?story=4.3&world=%s" % world):
			return false
		# localStorage.clear(); the loop stopped (it always is under the runner).
		_clear_storage()
		r.sv_step(30)
		# Skipped on (6 steps after each skip) until the walk has Watson's trick, at most 120 times.
		var k0: int = 0
		while k0 < 120 and _watson().is_empty():
			var s0: StoryScene = _scene()
			if s0 != null:
				s0.debug_skip()
			r.sv_step(6)
			k0 += 1
		var off: Variant = _trick_set_off()
		if off == null:
			return false
		print("screens: trick %s: sets off %s" % [world, off])
		r.sv_step(18)
		if not await shot("trick-%s-go" % world):
			return false
		var sq: Dictionary = _watson_until(func(j: Dictionary) -> bool: return j["phase"] == "squat" and float(j["t"]) < 0.8)
		print("screens: trick %s: squat %s" % [world, JsJson.stringify(_xy(sq["spot"])) if not sq.is_empty() else "null"])
		if not await shot("trick-%s-squat" % world):
			return false
		var dropped: Dictionary = _watson_until(func(j: Dictionary) -> bool: return (j["piles"] as Array).size() > 0)
		r.sv_step(20)
		if not await shot("trick-%s-pile" % world):
			return false
		if not dropped.is_empty():
			# Into the pile from a tile off (no more swings from him meanwhile).
			var pile: SvProjection.Vec2 = (dropped["piles"] as Array)[0]
			# A tile off until his "OOPS, MAN." has gone (TRICK.LINE_GAP), then in.
			if not _trick_put(pile.x + 1, pile.y + 0):
				return false
			r.sv_step(60)
			if not _trick_put(pile.x + 0.3, pile.y + 0):
				return false
			r.sv_step(6)
			if not await shot("trick-%s-yuck" % world):
				return false
			# A bark in the next squat: Zampano back at the start, Watson's trick clock and cooldown run down.
			var ctx: Dictionary = _trick_ctx("trick %s: the next squat" % world)
			if ctx.is_empty():
				return false
			var at: SvProjection.Vec2 = (ctx["s"] as StoryScene).marker("S")
			(ctx["p"] as Zampano).set_grid_position(at.x, at.y)
			var w: Actor = ctx["w"]
			w.foe.trick.t = 0
			w.foe.cooldown = 0
			r.sv_step(4)
			if _trick_set_off() == null:
				return false
			var again: Dictionary = _watson_until(func(j: Dictionary) -> bool: return j["phase"] == "squat")
			if not again.is_empty():
				var ctx2: Dictionary = _trick_ctx("trick %s: the bark" % world)
				if ctx2.is_empty():
					return false
				var w2: Actor = ctx2["w"]
				var kt: DirtyTrick.Trick = w2.foe.trick
				var dx: float = w2.gx - kt.target.x
				var dy: float = w2.gy - kt.target.y
				var l: float = JsMath.hypot(dx, dy)
				if l == 0.0 or is_nan(l):
					l = 1
				(ctx2["p"] as Zampano).set_grid_position(w2.gx + (dx / l) * 1.2, w2.gy + (dy / l) * 1.2)
				game.input.trigger("bark")
				r.sv_step(8)
			var now: Dictionary = _watson()
			print("screens: trick %s: stopped %s" % [world, _watson_json(now)])
			if not await shot("trick-%s-stopped" % world):
				return false
		close_page()
	return true


## The TS's `S` expression for the trick: {s, cb, w, p} (the scene on top, its walk's fight with ResumeSteps unwrapped,
## the foe with a trick, the player); {} (and a failure naming `what`) when there is no such foe (the TS's read of
## `w.gx` throws).
func _trick_ctx(what: String) -> Dictionary:
	var s: StoryScene = _scene()
	var cb: Combat = _combat_of(true)
	var w: Actor = _foe_with(cb, "trick")
	if s == null or w == null:
		r.fail("screens: %s: no walk with Watson's trick in it (%s; the TS throws)" % [what, r.top_kind()])
		return {}
	return {"s": s, "cb": cb, "w": w, "p": s.player}


## trick's `watson()`: {x, y, phase, t, spot, target, piles} of the foe with a trick (`piles`: cb.pileSpots, a copy),
## {} (the TS's null) when there is none.
func _watson() -> Dictionary:
	var cb: Combat = _combat_of(true)
	var w: Actor = _foe_with(cb, "trick")
	if w == null:
		return {}
	var k: DirtyTrick.Trick = w.foe.trick
	return {"x": w.gx, "y": w.gy, "phase": k.phase, "t": k.t, "spot": SvProjection.Vec2.new(k.spot.x, k.spot.y),
		"target": SvProjection.Vec2.new(k.target.x, k.target.y), "piles": cb.pile_spots}


## `JSON.stringify(watson())`, for the log.
static func _watson_json(j: Dictionary) -> String:
	if j.is_empty():
		return "null"
	var piles: Array = []
	for q: SvProjection.Vec2 in j["piles"]:
		piles.append(_xy(q))
	return JsJson.stringify({"x": j["x"], "y": j["y"], "phase": j["phase"], "t": j["t"], "spot": _xy(j["spot"]),
		"target": _xy(j["target"]), "piles": piles})


## trick's `until(ok, n)`: Watson's state once `ok` holds of it, a step at a time, at most `n` looks; {} (the TS's
## null) when it never did.
func _watson_until(ok: Callable, n: int = 300) -> Dictionary:
	for k: int in n:
		var j: Dictionary = _watson()
		if not j.is_empty() and ok.call(j):
			return j
		r.sv_step(1)
	return {}


## trick's `setOff()`: Zampano 3.6 tiles off Watson, at the first of 16 bearings on open ground that sets him off
## ('go' within 36 steps): true, false when none did; null (and a failure) when there is no walk with Watson's trick
## (the TS's read of `w.gx` throws).
func _trick_set_off() -> Variant:
	for k: int in 16:
		var ctx: Dictionary = _trick_ctx("trick: setOff")
		if ctx.is_empty():
			return null
		var s: StoryScene = ctx["s"]
		var w: Actor = ctx["w"]
		var map: GameMap = s.world.map
		var a: float = (float(k) / 16) * PI * 2
		var x: float = w.gx + JsMath.cos(a) * 3.6
		var y: float = w.gy + JsMath.sin(a) * 3.6
		if not _open_ground(map, x, y):
			continue
		(ctx["p"] as Zampano).set_grid_position(x, y)
		s.world.snap_camera()
		if not _watson_until(func(j: Dictionary) -> bool: return j["phase"] == "go", 36).is_empty():
			return true
	return false


## trick's `put(dx, dy)` at the pile's (x + dx, y + dy): Watson's cooldown run up (no more swings), Zampano there, the
## camera snapped on him. False (and a failure) when there is no walk with Watson's trick.
func _trick_put(x: float, y: float) -> bool:
	var ctx: Dictionary = _trick_ctx("trick: put")
	if ctx.is_empty():
		return false
	(ctx["w"] as Actor).foe.cooldown = 1.0e9
	(ctx["p"] as Zampano).set_grid_position(x, y)
	(ctx["s"] as StoryScene).world.snap_camera()
	return true


# --- toll ---------------------------------------------------------------------------------------------------------------

## The toll's shots (the TS's SHOTS): [sub-level, shot]; their `ready` is `_toll_ready` (take, crowned; the TS's
## `ready` of 'go' is never read: that shot is taken 12 steps after the set-off).
const TOLL_SHOTS: Array[Array] = [["6.1", "take"], ["2.2", "go"], ["7.9", "crowned"]]


## scripts/screenshot.mjs `toll`: Bagnaskiz's toll (systems/combat/toll.gd) in the dream errands, flat, curved and on
## the globe: 6.1 mid-take (the violet ring half full, his paw over the store), 2.2 on his way (the ring and the tether
## from his feet), 7.9 crowned mid-take. Played by steps with the loop stopped (`__sv.step(n)`: r.sv_step): shots
## toll-<id>-<shot>[-<world>] (no suffix flat).
func scenario_toll() -> bool:
	for world: String in ["flat", "curved", "globe"]:
		for spec: Array in TOLL_SHOTS:
			var id: String = spec[0]
			var shot_kind: String = spec[1]
			if not open_game("?story=%s&world=%s" % [id, world]):
				return false
			# localStorage.clear(); the loop stopped (it always is under the runner).
			_clear_storage()
			r.sv_step(30)
			# Skipped on (6 steps after each skip) until the walk has Bagnaskiz's toll, at most 120 times.
			var k0: int = 0
			while k0 < 120 and _bag().is_empty():
				var s0: StoryScene = _scene()
				if s0 != null:
					s0.debug_skip()
				r.sv_step(6)
				k0 += 1
			# Zampano 3 tiles off Bagnaskiz, at the first bearing that sets him off (his clock run down).
			var off: bool = false
			var k: int = 0
			while k < 16 and not off:
				var placed: Variant = _toll_place(k)
				if placed == null:
					return false
				off = placed and not _bag_until(func(b: Dictionary) -> bool: return b["phase"] == "go", 36).is_empty()
				k += 1
			if shot_kind == "go":
				r.sv_step(12)
			var b: Dictionary = _bag() if shot_kind == "go" else _bag_until(_toll_ready)
			print("screens: toll %s %s: %s %s %s" % [id, world, shot_kind, off, JsJson.stringify({"phase": b["phase"],
				"t": _fixed(float(b["t"]), 2)}) if not b.is_empty() else "null"])
			if not await shot("toll-%s-%s%s" % [id, shot_kind, "" if world == "flat" else "-" + world]):
				return false
			close_page()
	return true


## The `ready` of the toll's shots that wait for one (`take` and `crowned`: mid-take, `b.phase === 'take' && b.t < 0.75`).
func _toll_ready(b: Dictionary) -> bool:
	return b["phase"] == "take" and float(b["t"]) < 0.75


## toll's `bag()`: {x, y, phase, t, target} of the foe with a toll (the TS's `S` expression: ResumeSteps unwrapped), {}
## (the TS's null) when there is none.
func _bag() -> Dictionary:
	var w: Actor = _foe_with(_combat_of(true), "toll")
	if w == null:
		return {}
	var k: Toll.TollState = w.foe.toll
	return {"x": w.gx, "y": w.gy, "phase": k.phase, "t": k.t, "target": SvProjection.Vec2.new(k.target.x, k.target.y)}


## toll's `until(ok, n)`: Bagnaskiz's state once `ok` holds of it, a step at a time, at most `n` looks; {} (the TS's
## null) when it never did.
func _bag_until(ok: Callable, n: int = 300) -> Dictionary:
	for k: int in n:
		var b: Dictionary = _bag()
		if not b.is_empty() and ok.call(b):
			return b
		r.sv_step(1)
	return {}


## The toll's placing at bearing `k` (of 16): Zampano 3 tiles off Bagnaskiz on open ground, Bagnaskiz's clock run down
## (`w.foe.toll.t = 0`), the camera snapped on Zampano: true; false when that bearing is not open ground; null (and a
## failure) when there is no walk with Bagnaskiz's toll (the TS's read of `w.gx` throws).
func _toll_place(k: int) -> Variant:
	var s: StoryScene = _scene()
	var w: Actor = _foe_with(_combat_of(true), "toll")
	if s == null or w == null:
		r.fail("screens: toll: no walk with Bagnaskiz's toll in it (%s; the TS throws)" % r.top_kind())
		return null
	var map: GameMap = s.world.map
	var a: float = (float(k) / 16) * PI * 2
	var x: float = w.gx + JsMath.cos(a) * 3
	var y: float = w.gy + JsMath.sin(a) * 3
	if not _open_ground(map, x, y):
		return false
	w.foe.toll.t = 0
	s.player.set_grid_position(x, y)
	s.world.snap_camera()
	return true


# --- the fire of 7.5 ----------------------------------------------------------------------------------------------------

## 7.5's three chests across the palace: the start (c7-chests-start), the garden (c7-chests-garden), out by the gate
## (c7-chests-gate), the last set down (c7-chests-last), by the harbour (c7-chests-harbour), the Doge by his galley (c7-chests-doge).
func scenario_chests() -> bool:
	if not open_game("?story=7.5"):
		return false
	skip_to("WalkStep", 1)
	wait(1200)
	if not await shot("c7-chests-start"):
		return false
	# [the way, how long to wait at its end (a chest's card), the shot]
	var legs: Array[Array] = [
		[[[12.2, 12.5]], 200, "c7-chests-garden"],
		[[[10.5, 15.5]], 5000, ""],
		[[[15.4, 16.5], [15.4, 27.5], [14.0, 29.0]], 200, "c7-chests-gate"],
		[[[10.5, 29.5]], 5000, "c7-chests-last"],
		[[[15.4, 27.5], [15.4, 11.5], [17.8, 10.0]], 200, "c7-chests-harbour"],
		[[[19.5, 9.5]], 5000, "c7-chests-doge"],
	]
	for leg: Array in legs:
		for q: Array in leg[0]:
			joystick_walk(q, 9000, 0.6)
		wait(int(leg[1]))
		if str(leg[2]) != "" and not await shot(str(leg[2])):
			return false
	close_page()
	return true


## 7.6's way out: the carpet shut before him (c7-axes-shut), the side door (c7-axes-door), the axe-men stepping in as he passes (c7-axes-garden,
## c7-axes-hall), the last stretch to the door (c7-axes-out), and stopped by a hand (c7-axes-stopped).
func scenario_axes() -> bool:
	for stopped: bool in [false, true]:
		if not open_game("?story=7.6"):
			return false
		# In first (the walk out is over at once for one who still stands at the door), then the lines skipped.
		skip_to("WalkStep")
		joystick_walk("4", 9000, 1.0)
		wait(300)
		skip_to("WalkStep")
		wait(700)
		if stopped:
			joystick_walk([7.5, 12.0], 1500, 0.4)
			if not await shot("c7-axes-stopped"):
				return false
			close_page()
			continue
		if not await shot("c7-axes-shut"):
			return false
		# [the way, the shot at its end]
		var legs: Array[Array] = [
			[[[14.4, 4.6]], "c7-axes-door"], [[[16.4, 5.8], [17.0, 8.8], [18.6, 12.8]], "c7-axes-garden"],
			[[[18.5, 21.1]], "c7-axes-hall"],
			[[[18.3, 22.8], [19.1, 24.2], [18.0, 26.4], [15.9, 27.8], [12.4, 28.2]], "c7-axes-out"],
		]
		for leg: Array in legs:
			# Through the garden by hand: the stick's long steps meet the axe-men there.
			if leg[1] == "c7-axes-hall":
				(r.top() as StoryScene).player.set_grid_position(18.6, 18.6)
			for q: Array in leg[0]:
				joystick_walk(q, 6000, 0.6)
			if not await shot(str(leg[1])):
				return false
		close_page()
	return true


## 7.2's bolts: the first rings under the banner (c7-bolts-banner), the bolts coming down (c7-bolts-fall), out of the banner's cover for a
## treat (c7-bolts-out); then the way back: the run to the tents (c7-bolts-run), the tents (c7-bolts-tents), the road that burns
## (c7-bolts-road) and the lower road (c7-bolts-low).
func scenario_bolts() -> bool:
	if not open_game("?story=7.2"):
		return false
	skip_to("WalkStep")
	var scene: StoryScene = r.top() as StoryScene
	var doge: Actor = scene.actor("doge")
	_behind(doge, 26.6)
	if not until(func() -> bool: return scene.hud.get("_mode") != null, 6000, "the first volley"):
		return false
	wait(700)
	if not await shot("c7-bolts-banner"):
		return false
	wait(800)
	if not await shot("c7-bolts-fall"):
		return false
	_behind(doge, 19.4)
	joystick_walk([11.8, 17.4], 2600, 0.5)
	wait(400)
	if not await shot("c7-bolts-out"):
		return false
	scene.debug_skip()
	skip_to("WalkStep")
	scene.debug_skip()
	skip_to("WalkStep")
	# [the way, the shot at its end]
	var legs: Array[Array] = [
		[[[9.6, 9.6], [12.6, 11.2]], "c7-bolts-run"], [[[16.6, 12.0], [19.4, 14.6], [19.4, 17.6]], "c7-bolts-tents"],
		[[[18.6, 24.8]], "c7-bolts-low"], [[[9.4, 25.4]], "c7-bolts-road"],
	]
	for leg: Array in legs:
		for q: Array in leg[0]:
			joystick_walk(q, 6000, 0.6)
		if not await shot(str(leg[1])):
			return false
	close_page()
	return true


## Close behind the banner until it has come up to `gy`.
func _behind(doge: Actor, gy: float) -> void:
	for k: int in 60:
		if doge.gy <= gy:
			return
		joystick_walk([doge.gx + 0.4, doge.gy + 1.2], 400, 0.4)
		wait(200)


## 7.5's way home through the fire: the learned street burning before them (c7-fire-street), the middle one too
## (c7-fire-too), the pointer to the next street (c7-fire-pointer), the fires of the way round, west and under the walls
## (c7-fire-west, c7-fire-walls), and the gate from below (c7-fire-home).
func scenario_fire() -> bool:
	if not open_game("?story=7.5"):
		return false
	skip_to("WalkStep", 2)
	wait(5000)
	var legs: Array[Array] = [
		[[60.5, 42.5]], [[56.5, 42.0], [51.6, 41.0], "c7-fire-street"], [[56.0, 43.6], [55.8, 46.2], "c7-fire-too"],
		[[55.5, 43.0], [49.5, 38.4], [44.5, 38.4], "c7-fire-pointer"], [[39.0, 41.0], [33.5, 44.0], [33.8, 50.0], "c7-fire-west"],
		[[33.8, 53.5], [34.5, 56.6], "c7-fire-walls"], [[38.5, 56.6], [40.5, 57.5], [41.5, 58.5], [43.5, 58.5], [46.0, 56.5], [46.0, 52.5], "c7-fire-home"],
	]
	for leg: Array in legs:
		for q: Variant in leg:
			if q is String:
				if not await shot(str(q)):
					return false
				continue
			joystick_walk(q, 9000, 1.0)
	close_page()
	return true


# --- cast ---------------------------------------------------------------------------------------------------------------

## scripts/screenshot.mjs `cast`: the pixel cast and Bagnaskiz's eight directions: the sprite viewer for a few keys
## (s-<key>), and story scenes with the new faces (2.2 Fulk and the pilgrims, 7.3 the emperor and the axe-men, 7.8
## Niketas's doorway, 7.7 Aleaume and Jack in arms at the breach: c2-fulk, c7-emperor, c7-doorway, c7-breach), plus
## 2.3 played as Sbrimbrulon (?as=): c2-as-sbrimbrulon.
func scenario_cast() -> bool:
	var delivered: Array[String] = ["jack", "jackKnight", "watson", "watsonKnight", "santina", "santinaKnight",
		"confusione", "confusioneKnight"]
	var keys: Array[String] = ["bagnaskiz", "bagnaskizEmperor", "bagnaskizMarshal", "niketas"]
	keys.append_array(delivered)
	for key: String in keys:
		if not open_game("?debug=sprites&char=%s" % key):
			return false
		wait(900)
		if not await shot("s-%s" % key):
			return false
		close_page()
	var scenes: Array[Array] = [
		["2.2", "SayStep", 1, "c2-fulk"],
		["7.3", "SayStep", 2, "c7-emperor"],
		["7.8", "WalkStep", 2, "c7-doorway"],
		# Aleaume and Jack in arms at the breach.
		["7.7", "SayStep", 2, "c7-breach"],
	]
	for spec: Array in scenes:
		if not open_game("?story=%s" % spec[0]):
			return false
		_clear_storage()
		skip_to(spec[1], int(spec[2]))
		wait(1600)
		if not await shot(spec[3]):
			return false
		close_page()
	if not open_game("?story=2.3&as=sbrimbrulon"):
		return false
	skip_to("WalkStep", 4)
	var s: StoryScene = _scene()
	if s == null:
		return r.fail("screens: cast: no story scene to place Zampano in (%s; the TS throws)" % r.top_kind())
	s.player.set_grid_position(8.5, 10.5)
	s.world.snap_camera()
	wait(1500)
	key_press("KeyU")
	wait(80)
	if not await shot("c2-as-sbrimbrulon"):
		return false
	var now: StoryScene = _scene()
	if now == null:
		return r.fail("screens: cast: no story scene to read (%s; the TS throws)" % r.top_kind())
	print("screens: as sbrimbrulon: %s" % JsJson.stringify({"skin": now.player.animator.key, "knighted": now.knighted}))
	close_page()
	return true
