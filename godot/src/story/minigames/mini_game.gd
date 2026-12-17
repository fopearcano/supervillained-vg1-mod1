## Port of src/story/minigames/miniGame.ts
## A self-contained skill game drawn in screen space over (or instead of) the stage: the beat
## games (4.1, 4.3), the boat (4.2), the ladders (5.2), the letter (5.4), the rumour (6.2), the tug
## (7.1, 7.7) and the flying bridge (7.7). Played by `mini()` (MiniGameStep, below), which lays it
## out, turns the walk's controls off, words its objective for the input in use, seeds its random
## numbers, holds its end on the board (a lost beat game: TRY AGAIN or GO ON), pays what the result
## earned and puts the stage back.
##
## Godot (docs/godot-port/reference/phase11-design-note.md): MiniGame is a RefCounted holding `root` (a Node2D), as the
## TS class holds a Container; `kind` is the TS class name each subclass sets in its `_init` (the report's
## `<Kind>:<result>` reads it where the TS reads `constructor.name`). MiniResult is a String ("running", "won", "lost").
## The TS's protected `w`, `h`, `onLayout` and `rng` are `w`, `h`, `on_layout()` and `rng()` (a method: the TS's
## `rng: () => number` field; a rule that takes `rnd: () => number` is handed the bound method `rng`); `rng()` draws
## SvRandom (the TS's Math.random) until `seed` is called. `ending` is a Dictionary {won, lost} with `rough` only when
## a game sets it (the TS's optional key). The optional `pilot?` and `end?` are no-ops here (MiniGameStep calls them
## where the TS's `?.()` would). MiniOptions is a Dictionary {won?, rough?, lost?} of Effects Dictionaries.
class_name MiniGame
extends RefCounted

## The TS class name (RhythmGame, BoatGame, LaddersGame, TugGame...): set by each subclass.
var kind: String = "MiniGame"
var root: Node2D = Node2D.new()
var w: float = 216
var h: float = 400
var time: float = 0
## The HUD objective, as a touch player reads it.
var objective: String = ""
## The same for a keyboard player; "" when the objective names no input (the same for both).
var key_objective: String = ""
## The line its end shows on the board for each result it can reach ("": the board is held
## without one). `rough`: a rough win (see tally) in the game's own words, alone on the yellow
## plate; unset, the plate shows the won line with what went wrong and A SMALLER REWARD under it.
## (A Dictionary {"won", "lost"}; "rough" only when a game sets it.)
var ending: Dictionary = {"won": "", "lost": ""}


## Where its end's banner stands, a banner `banner_h` tall: the plate's top (px), or null for across
## the board's middle (the default). A game whose board is what its end shows puts it beside that
## (the rumour: over its heading, above the paper with the whole offer). Asked again when the
## screen turns.
func banner_top(_banner_h: float) -> Variant:
	return null


## Seconds its end is held on the board (0: the scene goes on at once, as after the letter's answer).
var outro: float = Config.STORY.MINI.OUTRO
## Lost, it offers TRY AGAIN (a fresh game from its factory, as many times as the player likes)
## or GO ON (the lost result) under its end's banner: the beat games. Otherwise a loss is final
## (the tugs, lost by design).
var retry: bool = false
## Hide the iso stage behind the game.
var hides_stage: bool = false
## Keep the stage's player off its drawing while the game runs (Entity.off_stage): the board has
## its own Zampanò (the beat games). Put back when the step stops, however it stops.
var hides_player: bool = false
## Upright, the bottom of the story's notices over the board (px; 0: none, and always sideways):
## StoryScene.notices_bottom, set by MiniGameStep before every step and during the end's hold (the
## beat games' title steps aside under them).
var notices_bottom: float = 0
## The level's music held down while it runs (the beat games: the beat is their own click, not the track).
var hush_music: bool = false
## The player plays by touch (SvInput.using_touch, set by MiniGameStep before every step): the hints
## say where to tap; otherwise they name the keys.
var touch: bool = false
## The game's own random numbers (the TS's `rng`), seeded by MiniGameStep from one draw of Math.random
## when it starts: what a game draws does not move the rest of the scene. Read from start() on, never
## in a constructor (the factory runs before the seed). null: unseeded, `rng()` draws SvRandom.
var _rng: Rng = null


## The game's random number (the TS's `this.rng()`): its own seeded stream, or SvRandom until seeded.
func rng() -> float:
	return _rng.next() if _rng != null else SvRandom.random()


## Seeds the game's random numbers (MiniGameStep; the tests).
func seed(seed_value: float) -> void:
	_rng = Rng.new(seed_value)


func layout(p_w: float, p_h: float) -> void:
	w = p_w
	h = p_h
	on_layout()


## (The TS's protected onLayout.)
func on_layout() -> void:
	pass


## Lays the game out again if the screen changed size since (the phone turned: OPTIONS > LANDSCAPE).
func fit(p_w: float, p_h: float) -> void:
	if p_w != w or p_h != h:
		layout(p_w, p_h)


## Draws the game as it stands: at the end of every update, when it starts (so its first frame is
## not empty) and after the screen turned while it was paused (StoryScene.resize).
func redraw() -> void:
	pass


## How a won game went, for a game that cannot be lost (the boat; the ladders, the rumour and the
## bridge count theirs too): its mistakes against its clean count (STORY.<GAME>.CLEAN), and a line
## of at most 18 letters saying what went wrong. More mistakes than the clean count is a rough win:
## mini()'s `rough`, a smaller reward. null (the default) measures nothing: every win is clean.
## Asked once, when it is won.
func tally() -> MiniGrade.MiniTally:
	return null


## (Abstract in the TS.)
func start(_ctx: StoryScene) -> void:
	push_error("MiniGame.start: abstract")


## (Abstract in the TS.) "running", "won" or "lost".
func update(_dt: float, _ctx: StoryScene) -> String:
	push_error("MiniGame.update: abstract")
	return "running"


## Autopilot strategy: press the inputs a decent player would (see story/pilot/autopilot.gd). (The TS's optional
## `pilot?`: none here.)
func pilot(_dt: float, _ctx: StoryScene, _p: Autopilot) -> void:
	pass


## The game is over or torn down (TRY AGAIN, the pause's RESTART, SKIP, QUIT): undo what it changed off its board.
## (The TS's optional `end?`: nothing here.)
func end(_ctx: StoryScene) -> void:
	pass


## this.root.destroy({ children: true }): out of its parent now, freed with its children at the end of the frame.
func destroy() -> void:
	if root == null or not is_instance_valid(root):
		return
	var parent: Node = root.get_parent()
	if parent != null:
		parent.remove_child(root)
	root.queue_free()


## Godot-only: a game made and never destroyed (a factory's game dropped, a test's) frees its root with it, unless a
## parent holds it or it is queued already (the TS's collector takes it).
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	if root != null and is_instance_valid(root) and root.get_parent() == null and not root.is_queued_for_deletion():
		root.free()


## The objective a game shows for the input in use.
static func objective_for(g: MiniGame, touch_in: bool) -> String:
	return g.objective if touch_in or g.key_objective == "" else g.key_objective


## Under a rough win's line on its banner, after what went wrong.
const ROUGH_NOTE: String = "A SMALLER REWARD"


## What `mini()` does with the result (MiniOptions, a Dictionary {won?, rough?, lost?} of Effects Dictionaries): the
## meters each result moves (shown as notices, saved with the scene). They are applied as the end's hold on the board
## is over (MINI.OUTRO; at once for a game with none), so their notices never print over the board, or sooner if the
## step is stopped (SKIP SCENE; RESTART and QUIT, whose attempt is dropped).
## - `won`: a win (a clean one, for a game that keeps a tally).
## - `rough`: a win whose tally passes the game's clean count: less than `won`, never nothing (the chapters give half,
##   rounded up); `won` when unset.
## - `lost`: a loss; for a game with `retry`, applied only when GO ON is picked.
##
## The TS's module-private class MiniGameStep (`mini()` makes it). Godot: `kind` "MiniGameStep", `play` "mini"; the
## TS's privates `game`, `banner`, `choice` are public (the scripts read them: docs/SCRIPT-CONTRACT.md, section 7), the
## others `_`-prefixed (`_factory`, `_phase` ("play", "outro" or "choice": the TS's Phase), `_tries`, `_outro_t`,
## `_pending` (an Effects Dictionary or null), `_worded_for` (null, true or false), `_hidden` (the stage's Zampanò or
## null), `_begin`, `_word`, `_finish`, `_lose`, `_choose`, `_show_banner`, `_anchor`, `_clear`). `ctx.noticesBottom ??
## 0` is `ctx.notices_bottom` (a float: the scene's getter never gives null; the `??` served the TS test's fake scene).
## The banner's `place` is a lambda holding the game (as the TS's arrow does): the banner is the step's, the game holds
## neither, so no cycle. `this.banner?.destroy({ children: true })` is the node out of its parent now and
## `queue_free()`d.
class MiniGameStep extends Step:
	## The game running (scripts/story-smoke.mjs reads it as `current.game`): a new one after TRY AGAIN.
	var game: MiniGame = null
	var banner: ResultBanner = null
	## A lost game's TRY AGAIN / GO ON (scripts read it as `current.choice`), or null.
	var choice: RetryChoice = null
	## The game playing; its end held on the board; or a lost game waiting on TRY AGAIN / GO ON.
	var _phase: String = "play"
	## Games started: the first and each TRY AGAIN (the autopilot tries again once).
	var _tries: int = 0
	## Seconds left of the end held on the board (phase "outro").
	var _outro_t: float = 0
	## What the result earned, held back until the end's hold is over (a lost game waiting: what GO ON applies). (An
	## Effects Dictionary or null.)
	var _pending: Variant = null
	## The input the objective was last worded for (null: not shown yet).
	var _worded_for: Variant = null
	## The stage's player kept off its drawing for a game with `hides_player`, until the step stops.
	var _hidden: Zampano = null
	## (readonly) () -> MiniGame.
	var _factory: Callable
	## What each result earns (tests/campaign.test.ts reads it: mini_options_of). (readonly)
	var options: Dictionary

	func _init(p_factory: Callable, p_options: Dictionary) -> void:
		kind = "MiniGameStep"
		play = "mini"
		_factory = p_factory
		options = p_options

	func start(ctx: StoryScene) -> void:
		_tries = 0
		_pending = null
		_begin(ctx)

	## A game from the factory, started (the step's start and each TRY AGAIN): one draw of Math.random seeds it.
	func _begin(ctx: StoryScene) -> void:
		var g: MiniGame = _factory.call()
		game = g
		_phase = "play"
		_outro_t = 0
		_worded_for = null
		_tries += 1
		g.seed(floorf(SvRandom.random() * 4294967296.0))
		g.touch = ctx.game.input.using_touch
		g.layout(ctx.w, ctx.h)
		ctx.game_layer.add_child(g.root)
		ctx.stage_layer.visible = not g.hides_stage
		ctx.set_controls(false)
		_word(ctx, g)
		g.notices_bottom = ctx.notices_bottom
		# (The same on TRY AGAIN: a fresh game from the same factory hides him again.)
		var wd: World = ctx.world
		var p: Zampano = wd.player if wd != null else null
		if g.hides_player and p != null:
			p.off_stage = true
			_hidden = p
		g.start(ctx)
		g.redraw()

	## The objective, worded again when the input in use changes (a keyboard player touches the screen).
	func _word(ctx: StoryScene, g: MiniGame) -> void:
		var touch: bool = ctx.game.input.using_touch
		if _worded_for is bool and touch == _worded_for:
			return
		_worded_for = touch
		var text: String = MiniGame.objective_for(g, touch)
		if text != "":
			ctx.hud.set_objective(text)

	func update(dt: float, ctx: StoryScene) -> String:
		var g: MiniGame = game
		if _phase == "outro":
			# The end held on the board: nothing plays; what is pressed meanwhile is dropped with the step.
			# The board drawn again only when the notices over it change (the beat games' title).
			var nb: float = ctx.notices_bottom
			if nb != g.notices_bottom:
				g.notices_bottom = nb
				g.redraw()
			_outro_t -= dt
			if _outro_t > 0:
				return "running"
			settle(ctx)
			return "done"
		if _phase == "choice":
			return _choose(dt, ctx, g)
		g.fit(ctx.w, ctx.h)
		g.touch = ctx.game.input.using_touch
		_word(ctx, g)
		if g.hush_music:
			ctx.hush_music(Config.STORY.MINI.HUSH_HOLD)
		g.notices_bottom = ctx.notices_bottom
		g.time += dt
		var r: String = g.update(dt, ctx)
		if r == "running":
			return "running"
		return _lose(ctx, g) if r == "lost" and g.retry else _finish(ctx, g, r)

	## The game ended (a loss with no retry is final): graded, reported, held on the board with its line.
	func _finish(ctx: StoryScene, g: MiniGame, r: String) -> String:
		var t: MiniGrade.MiniTally = g.tally() if r == "won" else null
		var grade: String = MiniGrade.mini_grade(t)
		var rough: MiniGrade.MiniTally = t if grade == "rough" else null
		(ctx.metrics["minis"] as Array).append(g.kind + ":" + r + ("(rough)" if rough != null else ""))
		_pending = MiniGrade.mini_reward(options, r, grade)
		if g.outro <= 0:
			settle(ctx)
			return "done"
		_phase = "outro"
		_outro_t = g.outro
		ctx.game.audio.play("star" if r == "won" else "empty")
		var own_line: Variant = g.ending.get("rough")
		var own: String = own_line if rough != null and own_line is String and own_line != "" else ""
		var line: String = own if own != "" else str(g.ending[r])
		var tone: String = "lost" if r == "lost" else ("rough" if rough != null else "won")
		if line != "":
			_show_banner(ctx, g, line, tone, "%s\n%s" % [rough.line, MiniGame.ROUGH_NOTE] if rough != null and own == "" else "")
		return "running"

	## A game with a retry lost: its banner, then TRY AGAIN / GO ON under it. Nothing is applied before GO ON.
	func _lose(ctx: StoryScene, g: MiniGame) -> String:
		(ctx.metrics["minis"] as Array).append(g.kind + ":lost")
		ctx.game.audio.play("empty")
		if str(g.ending["lost"]) != "":
			_show_banner(ctx, g, g.ending["lost"], "lost", "")
		_pending = options.get("lost")
		var c: RetryChoice = RetryChoice.new()
		c.layout(ctx.w, ctx.h, _anchor(ctx.w, ctx.h))
		ctx.game_layer.add_child(c.view)
		choice = c
		_phase = "choice"
		return "running"

	## TRY AGAIN: a fresh game from the factory (its count-in); GO ON: the lost result, and the scene goes on.
	func _choose(dt: float, ctx: StoryScene, g: MiniGame) -> String:
		# The music stays down through the choice and between tries.
		if g.hush_music:
			ctx.hush_music(Config.STORY.MINI.HUSH_HOLD)
		var pick: Variant = choice.update(dt, ctx.game.input)
		if pick == null:
			return "running"
		ctx.game.audio.play("click")
		if pick == "on":
			settle(ctx)
			return "done"
		_pending = null
		_clear(ctx)
		ctx.game.input.clear_pending()
		_begin(ctx)
		return "running"

	## What the result earned, applied now and once: as the end's hold is over, at GO ON, or when the
	## scene is committed as it stands (SKIP SCENE: StoryScene.settle) or the step is stopped. A lost
	## game waiting on TRY AGAIN / GO ON is taken as GO ON.
	func settle(ctx: StoryScene) -> void:
		var fx: Variant = _pending
		_pending = null
		if fx != null:
			ctx.apply(fx)

	## The end's line on its plate, where the game wants it.
	func _show_banner(ctx: StoryScene, g: MiniGame, text: String, tone: String, sub: String) -> void:
		var b: ResultBanner = ResultBanner.new()
		var place: Callable = func(bh: float) -> Variant: return g.banner_top(bh)
		b.show_result(text, tone, ctx.w, ctx.h, place, sub)
		ctx.game_layer.add_child(b)
		banner = b

	## The plate the retry buttons stand by (a lost game with no line: a sliver across the middle).
	func _anchor(w: float, h: float) -> Depth.Rect:
		return banner.rect if banner != null else ResultBanner.banner_rect(w, h, 0, 0)

	## The screen turned (OPTIONS > LANDSCAPE), maybe under the pause: the board laid out and drawn again.
	func resize(w: float, h: float, _ctx: StoryScene) -> void:
		var g: MiniGame = game
		if g == null:
			return
		g.fit(w, h)
		g.redraw()
		if banner != null:
			banner.layout(w, h)
		if choice != null:
			choice.layout(w, h, _anchor(w, h))

	func pilot(dt: float, ctx: StoryScene, p: Autopilot) -> void:
		if _phase == "choice":
			# The first loss of the game: TRY AGAIN; the next: GO ON (so it never loops).
			if choice != null:
				choice.pilot(ctx, p, MiniGrade.retry_pick(float(_tries), Config.STORY.PILOT.MINI_RETRIES))
			return
		if _phase == "outro":
			return
		if game != null:
			game.pilot(dt, ctx, p)

	## The step ends (or the scene is torn down): what the result earned is applied if it was still
	## held back, the stage is back (with its player, if the game kept him off it) and the game's
	## objective goes from the HUD (the next step's own, if it has one, replaces it).
	func stop(ctx: StoryScene) -> void:
		settle(ctx)
		ctx.stage_layer.visible = true
		if _hidden != null:
			_hidden.off_stage = false
			_hidden = null
		ctx.hud.set_objective("")
		_clear(ctx)

	## The board, its banner and its buttons taken down; the game told to undo what it changed.
	func _clear(ctx: StoryScene) -> void:
		if choice != null:
			choice.destroy()
		choice = null
		if banner != null:
			var parent: Node = banner.get_parent()
			if parent != null:
				parent.remove_child(banner)
			banner.queue_free()
		banner = null
		if game != null:
			game.end(ctx)
			game.destroy()
		game = null


## A mini-game as a step of a scene's script: `mini(func() -> MiniGame: return ActionGames.BoatGame.new({...}),
## {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}})`. (Scripts call it through `S.mini`.)
static func mini(factory: Callable, opts: Dictionary = {}) -> Step:
	return MiniGameStep.new(factory, opts)


## What a `mini()` step's results earn, or null for any other step (tests/campaign.test.ts).
static func mini_options_of(step: Step) -> Variant:
	return (step as MiniGameStep).options if step is MiniGameStep else null
