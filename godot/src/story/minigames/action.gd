## Port of src/story/minigames/action.ts
## The action games: the siege ladders (5.2), the tug of war (7.1, 7.7) and the skiff (4.2). Each plays its rules
## (godot/src/systems/story/{ladders,tug,boat}.gd) on its own board (godot/src/ui/minigames/{ladders,tug,boat}_view.gd),
## read from the keys and from a finger where it goes down (SvInput.consume_presses).
##
## Godot (docs/godot-port/reference/phase11-design-note.md): the module's exported classes are the inner classes
## `ActionGames.LaddersGame`, `ActionGames.TugGame` and `ActionGames.BoatGame` (each `extends MiniGame`, `kind` its TS
## class name); the module's functions and constants are statics of `ActionGames` (`pressed` is `_pressed`,
## `laddersRoughLine` `ladders_rough_line`, `boatRoughLine` `boat_rough_line`). The TS interfaces LaddersOptions
## {rungs, objective, won}, TugOptions {objective, label {touch, keys}, lost, friend} and BoatOptions {objective, won,
## mate?} are Dictionaries with the TS's keys (an absent `mate` the TS's undefined); the games' privates are
## `_`-prefixed (`o` is `_o`, `view` `_view`, `cfg` `_cfg`, `s` `_s`, `wall` `_wall`, `hudBottom` `_hud_bottom`,
## `read` `_read`, `layoutNow` `_layout_now`, `tell` `_tell`). A config the TS takes as STORY.X itself is the rules'
## `tuned()` (a fresh Dictionary of Config.STORY.X's numbers). The views' `draw` is `paint` (CanvasItem owns `draw`);
## `this.rng` handed to the ladders' rules is the bound method `rng`.
class_name ActionGames
extends RefCounted


## The action games' main press, from the keys: Space / Enter, J / X, UP / W (one call, so a key
## that queues two of them, or two keys in the same step, count once). Taps are read by each game as
## presses (SvInput.consume_presses: the finger going down, like a game button).
static func _pressed(ctx: StoryScene) -> bool:
	return ctx.game.input.consume_any(["action", "pee", "confirm", "up"])


## The masonry the ladders' wall takes when the stage has no palette of its own (base, ink, light).
const PLAIN_WALL: Array[String] = ["#8a7660", "#4b3630", "#c8ad88"]


# ---------------------------------------------------------------------------- ladders

# LaddersOptions (a Dictionary): `rungs`, the rungs to the top of the wall; `objective`, the HUD objective (it names no
# input: the board's own line does, for touch or the keys); `won`, the line on the board when he is up.

## The ladders' notices (one line beside the meters held sideways: at most 32 letters).
const LADDERS_NOTICES: Dictionary = {"stone": "STONE!"}


## What made a climb rough, under the end's line (at most 18 letters: MiniTally.line; rough is 2 or more).
static func ladders_rough_line(hits: float) -> String:
	return "%s STONES TAKEN" % ActionGames._num(hits)


## 5.2, the siege ladders (the rules: systems/story/ladders.gd; the screen:
## ui/minigames/ladders_view.gd): three ladders against Zara's wall. A press (a tap in the middle,
## Space / Enter, UP) climbs a rung, at most one every CLIMB_GAP (a quicker one waits its turn);
## LEFT / RIGHT, or a tap on either side, changes ladder. Stones come down, faster near the top; a
## hit slides him down whole rungs. It cannot be lost; a climb that took more than
## STORY.LADDERS.CLEAN stones is rough (tally).
class LaddersGame extends MiniGame:
	## Made in start(), dressed as the dog played (ctx.costume).
	var _view: LaddersView = null
	var _cfg: Dictionary = Ladders.tuned()
	var _s: Ladders.LaddersState
	## What the board takes from the scene, kept for redraw(): the chapter's masonry and the HUD's lowest line (upright
	## the band comes down to it).
	var _wall: Array = ActionGames.PLAIN_WALL
	var _hud_bottom: float = 0
	## (readonly) LaddersOptions.
	var _o: Dictionary

	func _init(o: Dictionary) -> void:
		kind = "LaddersGame"
		_o = o
		hides_stage = true
		objective = o["objective"]
		ending["won"] = o["won"]
		_s = Ladders.new_ladders(float(o["rungs"]), _cfg)

	func start(ctx: StoryScene) -> void:
		# OPTIONS > DIFFICULTY: the time to the first stone and between the next ones.
		_cfg = Ladders.ladders_config(Ladders.tuned(),
			float((Config.DIFFICULTY.LEVELS[ctx.game.difficulty] as Dictionary)["LADDERS_SPAWN"]))
		_s = Ladders.new_ladders(float(_o["rungs"]), _cfg)
		_view = LaddersView.new(ctx.costume(Costumes.dream_skin()))
		root.add_child(_view)
		_read(ctx)

	## What it reads from the scene: it hides the world, so it carries the chapter's masonry palette into it.
	func _read(ctx: StoryScene) -> void:
		# (ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? PLAIN_WALL)
		var wd: World = ctx.world
		var wall: Variant = wd.palette.get("wall") if wd != null else null
		if wall == null:
			wall = wd.palette.get("stone") if wd != null else null
		_wall = wall if wall != null else ActionGames.PLAIN_WALL
		# The HUD's lowest line, or the meters' column on the right if it reaches lower (upright at 216 wide
		# the objective ends above the third meter, and the right ladder's warning would touch it).
		_hud_bottom = JsMath.max(ctx.hud.bottom, StoryHudLayout.SIDEWAYS_HUD.METERS_BOTTOM)

	func _layout_now() -> Sideways.LaddersLayout:
		if Display.is_landscape(w, h):
			return Sideways.ladders_sideways(w, h)
		return Sideways.ladders_upright(w, h, _hud_bottom)

	func update(dt: float, ctx: StoryScene) -> String:
		var input: SvInput = ctx.game.input
		_read(ctx)
		# A press in the middle climbs; on either side it changes ladder.
		var climb: bool = ActionGames._pressed(ctx)
		var moves: float = 0.0
		for t: InputTypes.Tap in input.consume_presses():
			if t.x < w * Sideways.LADDER_SIDE:
				moves -= 1.0
			elif t.x > w * (1.0 - Sideways.LADDER_SIDE):
				moves += 1.0
			else:
				climb = true
		if input.consume("left"):
			moves -= 1.0
		if input.consume("right"):
			moves += 1.0
		for e: String in Ladders.step_ladders(_s, Ladders.LaddersInput.new(climb, moves), dt, rng, _cfg):
			if e == "climb":
				ctx.game.audio.play("click", {"volume": 0.4, "rate": 1.0 + JsMath.rem(_s.rung, 4.0) * 0.1})
			else:
				ctx.game.audio.play("hurt")
				ctx.notice(ActionGames.LADDERS_NOTICES["stone"], Config.C.red)
		redraw()
		return "won" if Ladders.ladders_won(_s) else "running"

	## Its measure, the one its objective names (AVOID THE STONES): the stones taken.
	func tally() -> MiniGrade.MiniTally:
		return MiniGrade.MiniTally.new(_s.hits, Config.STORY.LADDERS.CLEAN, ActionGames.ladders_rough_line(_s.hits))

	func redraw() -> void:
		var s: Ladders.LaddersState = _s
		if _view != null:
			_view.paint(LaddersView.LaddersFrame.new(w, h, _layout_now(), _wall, s.rung, s.rungs,
				Ladders.ladders_height(s, _cfg), s.lane, s.hit_t, s.stones, touch, time))

	## Autopilot: climb at a human tapping rate, dodge to a clear ladder. At skill 1 it taps faster
	## than the climb's pace (LADDER_TAPS 6 a second, CLIMB_GAP five rungs): the kept press holds it
	## to the pace.
	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		const P := Config.STORY.PILOT
		var s: Ladders.LaddersState = _s
		var height: float = Ladders.ladders_height(s, _cfg)
		# LADDER_LOOKAHEAD is in upright px: the same reach in rungs whatever the layout.
		var look: float = P.LADDER_LOOKAHEAD / Sideways.LADDER_STEP
		var threat: Callable = func(lane: float) -> bool:
			for f: Ladders.Stone in s.stones:
				if f.lane == lane and (f.warn > 0.0 or (f.r > height and f.r < height + look)):
					return true
			return false
		if threat.call(s.lane):
			var options: Array[float] = []
			for l: float in [s.lane - 1.0, s.lane + 1.0]:
				if l >= 0.0 and l < Ladders.LADDER_LANES and not threat.call(l):
					options.append(l)
			var far: Array[float] = []
			for l: float in [0.0, 1.0, 2.0]:
				if not threat.call(l):
					far.append(l)
			# (options[0] ?? far[0])
			var goal: Variant = options[0] if not options.is_empty() else (far[0] if not far.is_empty() else null)
			if goal != null and p.tick("ladder-move", P.LADDER_MOVE + (1.0 - p.policy.skill) * P.LADDER_MOVE_SLOW):
				p.press(ctx, "left" if float(goal) < s.lane else "right")
		var rate: float = P.LADDER_TAPS * (P.LADDER_PACE + P.LADDER_PACE_SKILL * p.policy.skill)
		if p.tick("ladder-climb", 1.0 / rate):
			p.press(ctx, "up")


# ---------------------------------------------------------------------------- tug of war

# TugOptions (a Dictionary): `objective`; `label` {touch, keys}, the caption over the board for a touch player and for
# the keys (the keys' no wider than 22 letters: the narrowest view upright); `lost`, the line on the board when he gets
# away (the game is meant to be lost); `friend`, who is pulled ahead of Zampanò ('confusioneKnight': Confusione into the
# breach, in his mail as on the stage; 'prince': the prince's boat).

## Press against a pull that keeps growing; meant to be lost (the rules: systems/story/tug.gd; the
## board: ui/minigames/tug_view.gd). Every press (a tap anywhere, Space / Enter, UP) pulls back.
## 7.7: Zampanò holds Aleaume (Confusione) by the foot and he wriggles free. 7.1: rowing the prince
## along the walls while the shouting sends the boat back.
class TugGame extends MiniGame:
	## Made in start(), dressed as the dog played (ctx.costume).
	var _view: TugView = null
	var _s: Tug.TugState = Tug.new_tug()
	## (readonly) TugOptions.
	var _o: Dictionary

	func _init(o: Dictionary) -> void:
		kind = "TugGame"
		_o = o
		hides_stage = true
		objective = o["objective"]
		ending["lost"] = o["lost"]

	func start(ctx: StoryScene) -> void:
		_s = Tug.new_tug()
		_view = TugView.new(ctx.costume(Costumes.dream_skin()), _o["label"], _o["friend"])
		root.add_child(_view)

	func update(dt: float, ctx: StoryScene) -> String:
		var pulls: float = ctx.game.input.consume_presses().size()
		if ActionGames._pressed(ctx):
			pulls += 1.0
		Tug.step_tug(_s, pulls, dt, Tug.tuned())
		# (if (pulls): a count, never NaN.)
		if pulls != 0.0:
			ctx.game.audio.play("click", {"volume": 0.4})
		redraw()
		return "lost" if Tug.tug_lost(_s) else "running"

	func redraw() -> void:
		var s: Tug.TugState = _s
		if _view != null:
			_view.paint(w, h, s.pos, s.t, s.t - s.last_pull, touch)

	## Autopilot: mash as fast as a person can (it is still meant to be lost).
	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		p.every(ctx, "tug", 1.0 / Config.STORY.PILOT.TUG_TAPS, "confirm")


# ---------------------------------------------------------------------------- the boat

# BoatOptions (a Dictionary): `objective`; `won`, the line on the board when the skiff is alongside; `mate` (optional),
# who rides in the bow minding the bucket, as the script names him (dressed for the dream as on the stage).

## The boat's notices (one line beside the meters held sideways: at most 32 letters).
const BOAT_NOTICES: Dictionary = {"splash": "TOO FAST: WATER IN THE BOAT", "swamped": "SWAMPED! HALF THE WAY LOST"}


## What made a crossing rough, under the end's line (at most 18 letters: MiniTally.line).
static func boat_rough_line(swamps: float) -> String:
	return "SWAMPED ONCE" if swamps == 1.0 else ("SWAMPED TWICE" if swamps == 2.0 else "SWAMPED %s TIMES" % ActionGames._num(swamps))


## 4.2: ease a skiff alongside a ship (the horse transport, with hay and water for the horses; the
## rules: systems/story/boat.gd; the scene, drawn in place of the stage: ui/minigames/boat_view.gd).
## Each stroke (a tap anywhere, Space / Enter, UP) brings the skiff closer; strokes too close
## together slosh water in, and a full boat swamps: half the way lost while the mate bails it out.
## It cannot be lost; a crossing that swamped more than STORY.BOAT.CLEAN times is rough (tally).
class BoatGame extends MiniGame:
	## Made in start(), dressed as the dog played (ctx.costume).
	var _view: BoatView = null
	var _cfg: Dictionary = Boat.tuned()
	var _s: Boat.BoatState = Boat.new_boat()
	## (readonly) BoatOptions.
	var _o: Dictionary

	func _init(o: Dictionary) -> void:
		kind = "BoatGame"
		_o = o
		hides_stage = true
		objective = o["objective"]
		ending["won"] = o["won"]

	func start(ctx: StoryScene) -> void:
		# OPTIONS > DIFFICULTY: the water a stroke too soon puts in.
		_cfg = Boat.boat_config(Boat.tuned(), float((Config.DIFFICULTY.LEVELS[ctx.game.difficulty] as Dictionary)["BOAT_SPLASH"]))
		_s = Boat.new_boat()
		# Dressed as the stage dresses him, so the sheet the stage loaded for his figure is the one drawn.
		var mate_key: Variant = _o.get("mate")
		var mate: Variant = ctx.dress(mate_key) if mate_key != null and str(mate_key) != "" else null
		_view = BoatView.new(ctx.costume(Costumes.dream_skin()), mate)
		root.add_child(_view)

	func update(dt: float, ctx: StoryScene) -> String:
		var strokes: float = ctx.game.input.consume_presses().size()
		if ActionGames._pressed(ctx):
			strokes += 1.0
		for e: String in Boat.step_boat(_s, strokes, dt, _cfg):
			_tell(e, ctx)
		redraw()
		return "won" if Boat.boat_won(_s) else "running"

	## Its measure, the one its objective names (WITHOUT SWAMPING IT): the times it swamped.
	func tally() -> MiniGrade.MiniTally:
		return MiniGrade.MiniTally.new(_s.swamps, Config.STORY.BOAT.CLEAN, ActionGames.boat_rough_line(_s.swamps))

	## Sounds and notices for what happened this step.
	func _tell(e: String, ctx: StoryScene) -> void:
		var audio: AudioEngine = ctx.game.audio
		match e:
			"stroke":
				audio.play("click", {"volume": 0.5})
			"splash":
				audio.play("splash", {"volume": 0.5})
				ctx.notice(ActionGames.BOAT_NOTICES["splash"], Config.C.orange)
			"swamped":
				# (No ctx.shake: the boat hides the stage, whose camera it would shake.)
				ctx.notice(ActionGames.BOAT_NOTICES["swamped"], Config.C.red)
				audio.play("hurt")
			"afloat":
				# Bailed out: strokes count again.
				audio.play("click", {"volume": 0.4, "rate": 1.3})

	func redraw() -> void:
		var s: Boat.BoatState = _s
		if _view != null:
			_view.paint(BoatView.BoatFrame.new(w, h, s.progress, Boat.boat_water_shown(s, _cfg), s.swamped_t > 0.0,
				Boat.boat_ready(s, _cfg), s.t - s.last_stroke, s.t, touch))

	## Autopilot: steady strokes, a little too eager when unskilled.
	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		const P := Config.STORY.PILOT
		var gap: float = Config.STORY.BOAT.MIN_GAP * (P.BOAT_PACE + p.policy.skill * P.BOAT_PACE_SKILL)
		p.every(ctx, "boat", gap * P.BOAT_EAGER_GAP if p.random() < P.BOAT_EAGER * (1.0 - p.policy.skill) else gap, "confirm")


## A JS template's text of a number (`${x}`): JsJson.number_text, with NaN and the infinities by name as JS writes them.
static func _num(x: float) -> String:
	return JsNumber.to_str(x) if is_nan(x) or is_inf(x) else JsJson.number_text(x)
