## Port of src/story/minigames/bridge.ts
## 7.7's flying bridge played: the glue between its rules (systems/story/flying_bridge.gd, FlyingBridge) and its board
## (ui/minigames/bridge_view.gd, BridgeView): the presses and the keys read, the sounds and notices for what happened,
## the frame the board is drawn from, its tally and the autopilot.
##
## Godot (docs/godot-port/reference/phase12-design-note.md): BridgeGame extends MiniGame, `kind` "BridgeGame". The
## module's `BRIDGE_NOTICES` (the TS `as const` object) is a const Dictionary {"bite", "over" (three Strings),
## "lashed"}; `bridgeRoughLine` is `bridge_rough_line` (its `${n}` through `_num`: JsJson.number_text, NaN and the
## infinities by name as a template writes them). The TS's private `cfg` and `s` are PUBLIC `cfg` (a BridgeConfig: a
## Dictionary with STORY.BRIDGE's keys, FlyingBridge.tuned()) and `s` (FlyingBridge.BridgeState): the scripts read them
## (docs/SCRIPT-CONTRACT.md, section 7); the other privates are `_`-prefixed (`view` is `_view`, `shout` `_shout`,
## `shoutT` `_shout_t`, `shouts` `_shouts`, `skin` `_skin`, `wall` `_wall`, `lean` `_lean`, `leanT` `_lean_t`,
## `clearTop` `_clear_top`, `tell` `_tell`); the TS's local `const s = this.s` is `st` (the member is `s`). The TS's
## `cfg = STORY.BRIDGE` (the config itself) is `FlyingBridge.tuned()`
## (a fresh Dictionary of its numbers). The view's `draw` is `paint` (CanvasItem owns `draw`), handed a
## `BridgeView.BridgeFrame`; `this.rng` handed to step_bridge is the bound method `rng`. `Math.sign` is `JsMath.sign`;
## `Math.max(0, ...)` is `JsMath.max`; `Math.abs` `absf`. `this.cfg.OPENINGS[k]!` past the list (an empty OPENINGS)
## is NaN in the arithmetic, as JS makes the undefined (`_opening`).
class_name BridgeGame
extends MiniGame


## Its notices. Over the board, held sideways, a notice shows only on one line beside the meters,
## so each keeps to 32 letters (the 341-wide tablet under a two-line objective; a test checks).
## `over`: what the men going over do, one line each (Clari 74); the rest are "folk a plenty".
## A missed drop and a tear make none: the bar's middle says why while its wait runs
## (ui/minigames/bridge_view.gd BRIDGE_WAIT).
const BRIDGE_NOTICES: Dictionary = {
	"bite": "THE BRIDGE BITES! HOLD HER THERE",
	"over": ["ANDREW OF DUREBOISE IS IN", "THE OTHER KNIGHT COMES IN", "AND AFTER HIM, FOLK A PLENTY"],
	"lashed": "THEY LASH THE SHIP TO THE TOWER",
}
const N := BRIDGE_NOTICES


## What made a bridge rough, under the end's line (more than STORY.BRIDGE.CLEAN mistakes; at most 18 letters: MiniTally.line).
static func bridge_rough_line(n: float) -> String:
	return "MISSED TWICE" if n == 2.0 else "MISSED %s TIMES" % BridgeGame._num(n)


## A JS `${n}` of a number: JsJson.number_text, NaN and the infinities by name.
static func _num(x: float) -> String:
	return JsNumber.to_str(x) if is_nan(x) or is_inf(x) else JsJson.number_text(x)


## 7.7, Monday 12 April 1204: the flying bridge of the Bishop of Soissons' ship (the rules:
## systems/story/flying_bridge.gd; the screen: ui/minigames/bridge_view.gd). Drop it on the tower
## (a finger down anywhere, ACTION, Space / Enter / J / X, UP) when its end is high against an
## opening the axe-man does not hold; then hold her there (LEFT / RIGHT, or a finger down on the
## sides) while the men go over. Fingers count where they go down, as the keys do (presses);
## those in its first STORY.CHOICE_GUARD s were meant for the card before it and drop nothing. A
## miss shows on the bar (why, and its wait running out), and misses in a row wait longer: mashing
## the drop costs time. It cannot be lost: a miss or a bridge torn loose only costs time; more than
## STORY.BRIDGE.CLEAN of them make it rough (tally). Its end is held on the board.
var _view: BridgeView = BridgeView.new()
## Read by scripts/story-smoke.mjs (keys) and scripts/screenshot.mjs (minigames) as `cfg` and `s`.
var cfg: Dictionary = FlyingBridge.tuned()
var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(FlyingBridge.tuned())
var _shout: String = ""
var _shout_t: float = 0
var _shouts: float = 0
## Who is at the ropes: Zampano's dream costume, for whoever is played (start).
var _skin: String = Costumes.dream_skin()
## The masonry palette of the scene's stage (start).
var _wall: Array = ["#8a7660", "#4b3630", "#c8ad88"]
## The rope he hauled last (-1 left, 1 right) and how long he still turns toward it.
var _lean: float = 0
var _lean_t: float = 0
## Upright, the story's notices end above this line (StoryScene.notices_bottom, read every step).
var _clear_top: float = 0


func _init() -> void:
	kind = "BridgeGame"
	hides_stage = true
	objective = "DROP THE BRIDGE ON THE TOWER, THEN HOLD HER THERE"
	ending["won"] = "THE BRIDGE HOLDS"
	root.add_child(_view)


func start(ctx: StoryScene) -> void:
	cfg = FlyingBridge.bridge_config(FlyingBridge.tuned(),
		float((Config.DIFFICULTY.LEVELS[ctx.game.difficulty] as Dictionary)["BRIDGE_WINDOW"]))
	s = FlyingBridge.new_bridge(cfg)
	_skin = ctx.costume(Costumes.dream_skin())
	_view.wear(_skin)
	# (ctx.world?.palette.wall ?? ctx.world?.palette.stone ?? this.wall)
	var wd: World = ctx.world
	var wall: Variant = wd.palette.get("wall") if wd != null else null
	if wall == null:
		wall = wd.palette.get("stone") if wd != null else null
	_wall = wall if wall != null else _wall


func update(dt: float, ctx: StoryScene) -> String:
	var input: SvInput = ctx.game.input
	var st: FlyingBridge.BridgeState = s
	var drop: bool = input.consume_any(["action", "pee", "confirm", "up"])
	var haul: float = 0.0
	if input.consume("left"):
		haul -= 1.0
	if input.consume("right"):
		haul += 1.0
	for t: InputTypes.Tap in input.consume_presses():
		if st.phase == "drop":
			drop = true
		elif t.x < w * Sideways.LADDER_SIDE:
			haul -= 1.0
		elif t.x > w * (1.0 - Sideways.LADDER_SIDE):
			haul += 1.0
	# A press in its first moment was meant for the card before it (a double tap): read, dropped.
	if st.t < Config.STORY.CHOICE_GUARD:
		drop = false
	# Held, nothing drops; before the drop the ropes have nothing to haul (no click either).
	if st.phase == "hold":
		drop = false
	else:
		haul = 0.0
	for e: String in FlyingBridge.step_bridge(st, FlyingBridge.BridgeInput.new(drop, haul), dt, rng, cfg):
		_tell(e, ctx)
	if haul != 0.0:
		ctx.game.audio.play("click", {"volume": 0.3, "rate": 0.9 if haul < 0.0 else 1.1})
		_lean = JsMath.sign(haul)
		_lean_t = Config.STORY.BRIDGE.HAUL_LEAN
	else:
		_lean_t = JsMath.max(0.0, _lean_t - dt)
		if _lean_t == 0.0:
			_lean = 0.0
	_shout_t = JsMath.max(0.0, _shout_t - dt)
	_clear_top = ctx.notices_bottom
	redraw()
	return "won" if FlyingBridge.bridge_won(st, cfg) else "running"


func redraw() -> void:
	var st: FlyingBridge.BridgeState = s
	var tip: FlyingBridge.Tip = FlyingBridge.tip_at(st.t, cfg)
	_view.paint(BridgeView.BridgeFrame.new(
		w,
		h,
		_wall,
		_skin,
		touch,
		st.phase,
		st.t,
		tip.x,
		tip.lift,
		tip.at_tower,
		cfg["OPENINGS"],
		st.axe,
		st.bit,
		st.lock,
		st.cause,
		st.streak,
		float(cfg["AXE_RECOIL"]) + float(cfg["MASH_MAX"]),
		st.needle,
		float(cfg["NEEDLE_MAX"]),
		float(cfg["BAND"]),
		float(cfg["TEAR"]),
		st.crossed,
		float(cfg["CROSSERS"]),
		st.cross_t / float(cfg["CROSS_EACH"]),
		_lean,
		_shout,
		_shout_t,
		_clear_top
	))


## Its measure: the drops that missed and the tears (bridge_mistakes), against STORY.BRIDGE.CLEAN.
func tally() -> MiniGrade.MiniTally:
	var n: float = FlyingBridge.bridge_mistakes(s)
	return MiniGrade.MiniTally.new(n, Config.STORY.BRIDGE.CLEAN, BridgeGame.bridge_rough_line(n))


## Notices and sounds for what happened this step (a miss and a tear: sounds only, the bar says why).
func _tell(e: String, ctx: StoryScene) -> void:
	var audio: AudioEngine = ctx.game.audio
	match e:
		"axe-moved":
			# Mourtzouphlos, on his hillock, sends his men where the need is greatest (Clari 74).
			var was: float = _shouts
			_shouts += 1.0
			_shout = "COME HITHER!" if JsMath.rem(was, 2.0) != 0.0 else "GO THITHER!"
			_shout_t = Config.STORY.BRIDGE.SHOUT_TIME
		"bite":
			audio.play("hit")
			ctx.notice(N["bite"], Config.C.cyan)
		"air", "stone", "axe":
			# A miss in a row (mashed): the beat games' dull sound, as STEADY! shows on the bar.
			if s.streak >= 2.0:
				audio.play("empty", {"volume": 0.5})
			elif e == "stone":
				audio.play("click", {"volume": 0.5, "rate": 0.6})
			elif e == "axe":
				audio.play("hurt")
		"gust":
			audio.play("click", {"volume": 0.25, "rate": 0.5})
		"crossed":
			audio.play("coin", {"volume": 0.5})
			# Andrew, the other knight, then "folk a plenty" once: no notice for each of them.
			if s.crossed <= float((N["over"] as Array).size()):
				ctx.notice((N["over"] as Array)[int(s.crossed) - 1], Config.C.yellow)
		"tore":
			audio.play("hurt")
		"lashed":
			# No coin: the end's star (MiniGameStep, the same step) is the last man's sound.
			ctx.notice(N["lashed"], Config.C.cyan)


## `this.cfg.OPENINGS[k]!`: the opening `k`, NaN past the list (the TS's undefined in the arithmetic).
func _opening(k: float) -> float:
	var openings: Array = cfg["OPENINGS"]
	return float(openings[int(k)]) if k >= 0.0 and k < float(openings.size()) else NAN


## Autopilot: drop when the end is high against a free opening (nearer its middle the better he
## plays, now and then too soon); held, haul against the needle at a human rate.
func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
	var st: FlyingBridge.BridgeState = s
	var skill: float = p.policy.skill
	const P := Config.STORY.PILOT
	if st.phase == "drop":
		if st.lock > 0.0 or not p.tick("bridge-look", P.BRIDGE_LOOK):
			return
		var tip: FlyingBridge.Tip = FlyingBridge.tip_at(st.t, cfg)
		var k: float = FlyingBridge.nearest_opening(tip.x, cfg["OPENINGS"])
		var aim: float = float(cfg["BITE_X"]) * (P.BRIDGE_AIM + P.BRIDGE_AIM_UNSKILLED * (1.0 - skill))
		var good: bool = tip.at_tower and k != st.axe and absf(tip.x - _opening(k)) < aim
		var rash: bool = tip.at_tower and p.random() < P.BRIDGE_RASH * (1.0 - skill)
		if (good and FlyingBridge.drop_at(st, cfg) == "bite") or rash:
			p.press(ctx, "action")
		return
	var thr: float = float(cfg["BAND"]) * (P.BRIDGE_HOLD + P.BRIDGE_HOLD_UNSKILLED * (1.0 - skill))
	if absf(st.needle) < thr:
		return
	if p.tick("bridge-haul", P.BRIDGE_HAUL * (1.0 + P.BRIDGE_HAUL_UNSKILLED * (1.0 - skill))):
		p.press(ctx, "left" if st.needle > 0.0 else "right")
