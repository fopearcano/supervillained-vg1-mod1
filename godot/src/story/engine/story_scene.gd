## Port of src/story/engine/storyScene.ts
## Runs one sub-level's script over an isometric stage (or a mini-game). It is the Scene the flows
## push and the `ctx` every step and script gets: it owns the layers, the HUD, the dialogue box,
## the cards and the touch controls, and delegates the step queue (engine/runner), the stage
## (engine/stage), the controls a step wants (engine/controls) and the effects (engine/effects).
##
## (docs/godot-port design note of phase 07, section 4. `class_name StoryScene`, kind "StoryScene", an SvScene; its
## helpers (StoryRunner, StoryStage, StoryControls, StoryEffects) hold it through a WeakRef, and so do the showcase's
## view (`Showcase.ShowcaseView`'s lambdas read the scene through one) and the dialogue's `portrait_for` (the bound
## method `portrait_of`: a bound-method Callable holds no reference). The campaign state, an Effects, StageOptions,
## a Behavior and `metrics` are Dictionaries with the TS's keys (`metrics`: restarts, caught, nerveBroken, ran,
## minis, choices, walkTime, miniTime; numbers as floats, the lists plain Arrays of Strings, as debugState returns
## it); a Point is a SvProjection.Vec2, a TS `string | Point` a Variant; Who, Dir8, CharacterKey, PlayAs, MapKey,
## ActionMode and VisorStyle are Strings (`map_key` "" for the TS null); a step list is an Array[Step]. The TS getters
## and setters are properties (`world`, `map_key`, `actors`, `player`, `knighted`, `play_as`, `controls_wanted`,
## `action_modes`, `action_mode`, `notices_bottom`, `visor`, `visor_style`, `fog`, `bleach`); the TS's private getter
## `current` is the read-only property `current` (the runners read it, as scripts/playtest.mjs reads the TS's). The
## timers of `later` are the inner class `StoryScene.Later`, sorted with StableSort by `at`. A TS throw (a missing
## marker...) is the helper's push_error (story/engine/stage.gd). Renamed (GDScript names): the TS camelCase members
## are snake_case (`stageLayer` is `stage_layer`, `screenOverlay` `screen_overlay`, `sayOver` `say_over`, ...); the
## private `stage`, `notices`, `runner`, `hushT`, `timers`, `controlModes`, `effects`, `hooks`, `next`, `headAt` are
## `_stage`, `_notices`, `_runner`, `_hush_t`, `_timers`, `_control_modes`, `_effects`, `_hooks`, `_next`, `_head_at`;
## ScreenOverlay's `draw` is `paint`. `debugState()` returns a Dictionary with the TS's keys in the TS's order (`step`
## the running step's `kind`, `+x.toFixed(2)` as JsNumber.parse_decimal(JsMath.to_fixed(x, 2))).
##
## Godot-only: `exit` also drops the `later` timers (a script's closure may hold the scene: memory only, nothing runs
## after `exit` either way); `render` has the bleached layers follow the camera after World.render
## (StoryEffects.follow_bleach).)
class_name StoryScene
extends SvScene

## One call waiting on the scene's clock (`later`).
class Later extends RefCounted:
	var at: float
	var run: Callable

	func _init(p_at: float, p_run: Callable) -> void:
		at = p_at
		run = p_run


## (readonly)
var stage_layer: Node2D = Node2D.new()
## (readonly)
var game_layer: Node2D = Node2D.new()
## (readonly)
var ui_layer: Node2D = Node2D.new()
## (readonly)
var world_fx: Node2D = Node2D.new()
## (readonly)
var hud: StoryHud
## (readonly)
var dialogue: DialogueBox = DialogueBox.new()
## (readonly)
var cards: CardLayer = CardLayer.new()
## A thing seen close up over the walk (the plunder of 7.9). (readonly)
var showcase: Showcase
## (readonly)
var controls: TouchControls
## (readonly)
var particles: Particles = Particles.new()
## (readonly)
var popups: Popups = Popups.new()
## The visor's bands (1.1's bucket, 2.1's helm), then the fog and flash: first in ui_layer. (readonly)
var screen_overlay: ScreenOverlay = ScreenOverlay.new()
## The World built from a story map, its markers and the script's characters.
var _stage: StoryStage
## Screen-space change notices (+5 SENTIMENT...).
var _notices: NoticeStack
## The step queue: the running step, the ones to come, the ones cutting in.
var _runner: StoryRunner
var w: float = 216
var h: float = 400
var time: float = 0.0
## Seconds the scene has been paused by a modal (used by steps for timers).
var locked: bool = false
## True when the scene was restarted from the pause menu: the feeling fades again on the fresh
## copy of the campaign (core/state/campaign_save.gd begin_attempt), without its notice a second time.
var restarted: bool = false
## Automated playtest driver (null in normal play).
var pilot: Autopilot = null
## Seconds left of hush_music.
var _hush_t: float = 0.0
## Calls waiting on the scene's clock (`later`), in no order; gone with the scene.
var _timers: Array[Later] = []
## Playtest counters: how often the player had to start a walk or mini-game again, and the
## seconds spent playing (in walks, in mini-games: the action time, lines and cards apart). (readonly)
var metrics: Dictionary = {"restarts": 0.0, "caught": 0.0, "nerveBroken": 0.0, "ran": 0.0, "minis": [], "choices": [],
	"walkTime": 0.0, "miniTime": 0.0}
## What the joystick and the buttons do now, and what the step wanted (kept through a pause).
var _control_modes: StoryControls
## Flash, visor, fog, bleach, shake: built last, so its bleach filter is made when it was.
var _effects: StoryEffects
## (readonly)
var game: Game
## This attempt's copy of the campaign (StoryFlow commits it when the scene is finished). (readonly)
var state: Dictionary
## (readonly)
var chapter: CampaignTypes.ChapterDef
## (readonly)
var sub: CampaignTypes.SubLevelDef
var _hooks: StoryHooks


func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
		p_hooks: StoryHooks) -> void:
	kind = "StoryScene"
	pauses_below = true
	root = Node2D.new()
	game = p_game
	state = p_state
	chapter = p_chapter
	sub = p_sub
	_hooks = p_hooks
	_stage = StoryStage.new(self)
	_control_modes = StoryControls.new(self)
	_effects = StoryEffects.new(self)
	_runner = StoryRunner.new(self, p_hooks)
	hud = StoryHud.new(p_game.input)
	# The showcase's view reads the scene through a weakref (a lambda holding the scene would be a cycle).
	var me: WeakRef = weakref(self)
	var input: SvInput = p_game.input
	var box: DialogueBox = dialogue
	var story_hud: StoryHud = hud
	var left_handed: Callable = func() -> bool: return input.left_handed
	var player_x: Callable = func() -> Variant:
		var s: StoryScene = me.get_ref()
		if s == null:
			return null
		var wd: World = s.world
		var p: Zampano = wd.player if wd != null else null
		return SvProjection.grid_to_screen(p.gx, p.gy).x - (wd.camera.x - s.w / 2) if p != null and wd != null else null
	var dialogue_top: Callable = func() -> Variant: return box.open_top
	var hud_bottom: Callable = func() -> float: return story_hud.bottom
	var notices_bottom_of: Callable = func() -> float:
		var s: StoryScene = me.get_ref()
		return s._notices.upright_bottom if s != null else 0.0
	showcase = Showcase.new(Showcase.ShowcaseView.new(left_handed, player_x, dialogue_top, hud_bottom, notices_bottom_of))
	controls = TouchControls.new(p_game.input)
	_notices = NoticeStack.new(ui_layer, hud)
	root.add_child(stage_layer)
	root.add_child(game_layer)
	root.add_child(ui_layer)
	ui_layer.add_child(screen_overlay)
	ui_layer.add_child(showcase)
	ui_layer.add_child(controls.root)
	ui_layer.add_child(hud.root)
	ui_layer.add_child(dialogue.root)
	ui_layer.add_child(cards.root)
	hud.set_title(p_sub.id, p_sub.title)
	# A speaker's portrait wears what his figure on the stage wears (armour in the dream).
	dialogue.portrait_for = portrait_of
	controls.set_enabled(false)
	controls.configure(false, "BARK")


# ------------------------------------------------------------------ lifecycle

func enter() -> void:
	var steps: Array[Step] = []
	steps.assign(sub.script_fn.call())
	_runner.queue = steps
	# The feeling fades between dream scenes: wonder and weeping have to keep filling it.
	var lost: float = CampaignRules.fade_sentiment(state, float(chapter.number))
	if lost != 0.0 and not is_nan(lost) and not restarted:
		notice("-%s SENTIMENT: THE FEELING FADES" % StoryStage._num(lost), "#9aa4c0", 2.5)
	_next()


func exit() -> void:
	_runner.stop()
	if _hush_t > 0:
		game.audio.set_duck(1)
	# The MENU button belongs to Input (shared): off until the next HUD turns it on.
	hud.set_menu_enabled(false)
	# The FX layers are the scene's, not the world's: freed here (world.destroy skips them).
	var fx_parent: Node = world_fx.get_parent()
	if fx_parent != null:
		fx_parent.remove_child(world_fx)
	popups.destroy()
	# worldFx.destroy({ children: true }): freed with its children at the end of the frame (Godot: the particles too
	# when no stage ever took them into it).
	if particles.get_parent() == null:
		particles.queue_free()
	world_fx.queue_free()
	if pilot != null:
		game.input.override = null
	_stage.destroy()
	# After the stage: the world that carried the bleach is gone (`bleach`'s setter returns early now).
	_effects.destroy()
	# Godot-only: the timers go with the scene (see the header).
	_timers.clear()


func resize(p_w: float, p_h: float) -> void:
	w = p_w
	h = p_h
	hud.layout(p_w, p_h)
	dialogue.layout(p_w, p_h)
	cards.layout(p_w, p_h)
	showcase.layout(p_w, p_h)
	if world != null:
		world.camera.set_view(p_w, p_h)
	# Upright as always; sideways (OPTIONS > LANDSCAPE) in from the edges (ui/touch/touch_layout.gd).
	var touch: TouchLayout.Layout = TouchLayout.story_touch_layout(p_w, p_h)
	controls.set_layout(touch.buttons, touch.view)
	_notices.layout(p_w, p_h)
	# A running mini-game's board, laid out again at once (it is not updated under the pause).
	if current != null:
		current.resize(p_w, p_h, self)


# ------------------------------------------------------------------ steps (engine/runner)

## The running step (null between steps). The scripts read it on the scene (the playtest...).
var current: Step:
	get:
		return _runner.current


func _next() -> void:
	_runner.next()


## True while the running step has asked for a card or another interruption this tick.
var interrupt_pending: bool:
	get:
		return _runner.interrupt_pending


## Runs `steps` after the current update, then resumes the interrupted step.
func interrupt(steps: Array[Step]) -> void:
	_runner.interrupt(steps)


## Inserts steps to run right after the current one.
func insert(steps: Array[Step]) -> void:
	_runner.insert(steps)


# ------------------------------------------------------------------ stage (engine/stage)

var world: World:
	get:
		return _stage.world

var map_key: String:
	get:
		return _stage.map_key

var actors: Dictionary[String, Actor]:
	get:
		return _stage.actors


## Builds the isometric stage from a story map. Zampanò wears his dream costume by default.
func set_stage(key: String, opts: Dictionary = {}) -> World:
	return _stage.set_stage(key, opts)


## Grid center of a marker digit, 'S', 'E', or an explicit [x, y].
func marker(m: Variant) -> SvProjection.Vec2:
	return _stage.marker(m)


## Reports (console error) a spot a script places a character on or sends one to that lies inside
## a wall or a solid prop, with less than `room` of free ground around it (`StoryStage.check_spot`).
func check_spot(p: SvProjection.Vec2, what: String, room: float = Config.STORY.SPOT_ROOM) -> void:
	_stage.check_spot(p, what, room)


## Adds or reuses a visual threshold at a walk's existing goal; gameplay stays marker-driven.
func ensure_exit_landmark(def: Dictionary, at: SvProjection.Vec2) -> float:
	return _stage.ensure_exit_landmark(def, at)


## Places a character. In the dream the cast wear their armour (`dress`), whatever the script
## names: `addActor('jack', 'jack', ...)` in 2.3 is Jack in arms.
func add_actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face: String = "") -> Actor:
	return _stage.add_actor(actor_name, who, at, behavior, face)


func actor(actor_name: String) -> Actor:
	return _stage.actor(actor_name)


func remove_actor(actor_name: String) -> void:
	_stage.remove_actor(actor_name)


var player: Zampano:
	get:
		return _stage.player


## He wears armour (Zampanò's, or the armour of the dog played instead) and has been armed
## (the `knight` ability, 2.3): the SWORD and the SHIELD are his.
var knighted: bool:
	get:
		return _stage.knighted


## Who the player controls (`?as=`): Zampanò by default.
var play_as: String:
	get:
		return _stage.play_as
	set(v):
		_stage.play_as = v


## The skin for one of Zampanò's costumes, for whoever is played.
func costume(key: String) -> String:
	return _stage.costume(key)


## What a script's character wears in this scene: the cast's armour in the dream (levels 2-7).
func dress(who: String) -> String:
	return _stage.dress(who)


## The sprite a speaker's portrait shows: in the dream, Zampanò's is the skin he wears on the
## stage and the cast's is their armour, as their figures are; elsewhere the plain one.
func portrait_of(key: String) -> String:
	return _stage.portrait_of(key)


# ------------------------------------------------------------------ controls (engine/controls)

## Lets the joystick / action button (and RUN, unless walking pace only) drive Zampanò.
## `own`: the scene has its own action (LOOK, VOW...), first among the action button's modes;
## `fight`: start on the SWORD (knights) or BARK. (`opts`: a Dictionary {own?, fight?, keepMode?}.)
func set_controls(on: bool, action: String = "BARK", run: bool = true, opts: Dictionary = {}) -> void:
	_control_modes.set_controls(on, action, run, opts)


## What the last set_controls asked for (the playtest checks it on every frame of a walk).
var controls_wanted: bool:
	get:
		return _control_modes.controls_wanted


## What the action button can do in this walk, and what it does now (the switcher cycles).
var action_modes: Array[String]:
	get:
		return _control_modes.action_modes

var action_mode: String:
	get:
		return _control_modes.action_mode


func set_action_mode(mode: String) -> void:
	_control_modes.set_action_mode(mode)


## The switcher (button, Q / Tab, or a gesture): the action button's next mode.
func cycle_action_mode() -> void:
	_control_modes.cycle_action_mode()


## Pause menu opened: freeze input without forgetting what the step wanted.
func suspend_controls() -> void:
	_control_modes.suspend_controls()


func resume_after_pause() -> void:
	_control_modes.resume_after_pause()


func request_menu() -> void:
	_hooks.on_menu(self)


# ------------------------------------------------------------------ effects & feedback (engine/effects)

## Applies campaign effects to this attempt and shows what changed. They are saved with the
## campaign when the scene is finished (core/flow/storyFlow.ts), never half way through.
func apply(fx: Dictionary) -> void:
	_effects.apply(fx)


## The music lowered a moment so one sound is heard cleanly (the One-Dog Band's first BWOOF).
func hush_music(seconds: float = Config.STORY.BAND.HUSH_SECONDS) -> void:
	_hush_t = seconds
	game.audio.set_duck(Config.STORY.BAND.HUSH)


## Runs `run` `seconds` from now on the scene's clock, whatever step is playing then (a walk that
## ends, a card that cuts in): the time the notices keep. Stopped with the scene (the pause, the
## Book); a restart is a new scene, so nothing carries over.
func later(seconds: float, run: Callable) -> void:
	_timers.push_back(Later.new(time + seconds, run))


func notice(text: String, color: String = Config.C.yellow, delay: float = 0.0) -> void:
	_notices.push(text, color, w, delay)


## Upright, below the notices showing (where the next would go; 0 with none, or sideways): what a
## mini-game's board writes near the top keeps under it (the flying bridge's shout).
var notices_bottom: float:
	get:
		return _notices.upright_bottom


## A text popup above a world position (grid).
func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
	_effects.say(text, at, color, _head_at(at))


## How high the head of whoever stands at `at` is (px over the ground point): an actor there
## (within half a tile) gives his own (a 120 px man, a rider: his box), anyone else the cast's.
func _head_at(at: SvProjection.Vec2) -> float:
	var top: float = StoryEffects.SAY_TOP
	var best: float = 0.25
	for a: Actor in actors.values():
		var dx: float = a.gx - at.x
		var dy: float = a.gy - at.y
		var d2: float = dx * dx + dy * dy
		if d2 < best:
			best = d2
			top = JsMath.max(StoryEffects.SAY_TOP, -a.cull_box.y)
	return top


## A text popup over a character's head, however tall it is (the Professor): its cull box's top.
func say_over(a: Actor, text: String, color: String = Config.C.white) -> void:
	_effects.say(text, SvProjection.Vec2.new(a.gx, a.gy), color, -a.cull_box.y)


func flash(color: float = 0xffffff, alpha: float = 0.9) -> void:
	_effects.flash(color, alpha)


## 1.1's bucket, 2.1's great helm slipping over his eyes (0 = up, STORY.VISOR.MAX = down to a
## slit round him). `visor_style`: what the bands look like (entities/head_gear.gd sets it). Kept
## by the screen overlay, which draws them.
var visor: float:
	get:
		return _effects.visor
	set(v):
		_effects.visor = v

var visor_style: String:
	get:
		return _effects.visor_style
	set(v):
		_effects.visor_style = v

## 7.4: smoke (0 = clear, 1 = only a small circle around Zampanò is visible).
var fog: float:
	get:
		return _effects.fog
	set(v):
		_effects.fog = v

## 6.4: the desert bleaching the drawing (0 = normal colour, 1 = grey; negative = more saturated,
## 7.1's city). The fx layer keeps its colour. (The TS has a setter alone: the getter gives the last value set.)
var bleach: float:
	get:
		return _effects.bleach
	set(v):
		_effects.bleach = v


func shake(amount: float) -> void:
	_effects.shake(amount)


## Godot-only (tests): the effects' helper (the bleach's layers).
var effects: StoryEffects:
	get:
		return _effects


# ------------------------------------------------------------------ loop

## Android Back: the story's pause menu.
func back() -> void:
	request_menu()


func update(dt: float) -> void:
	time += dt
	# Play time (saved with the campaign at the end of the scene, or kept when it is abandoned).
	state["playTime"] = float(state["playTime"]) + dt
	if _hush_t > 0:
		_hush_t -= dt
		if _hush_t <= 0:
			game.audio.set_duck(1)
	if not _timers.is_empty():
		var due: Array[Later] = []
		for t: Later in _timers:
			if t.at <= time:
				due.push_back(t)
		if not due.is_empty():
			var kept: Array[Later] = []
			for t: Later in _timers:
				if t.at > time:
					kept.push_back(t)
			_timers = kept
			StableSort.sort(due, func(a: Later, b: Later) -> float: return a.at - b.at)
			for t: Later in due:
				t.run.call()
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		_hooks.on_menu(self)
		return
	dialogue.cps = Config.STORY.TEXT_CPS[game.settings.text_speed]
	if world != null:
		world.begin_step()
	if pilot != null:
		pilot.begin_step(dt, self)
		if current != null:
			current.pilot(dt, self, pilot)
	var play: String = current.play if current != null else ""
	if play == "walk":
		metrics["walkTime"] = float(metrics["walkTime"]) + dt
	elif play == "mini":
		metrics["miniTime"] = float(metrics["miniTime"]) + dt
	_runner.update(dt)
	if world != null:
		world.player.update_movement(dt, world.map)
		for a: Actor in actors.values():
			a.step(dt, world.map, world.player)
		world.end_step(dt)
	particles.update(dt)
	if world != null:
		# Speech stays readable: inside the view's sides and below the HUD (held sideways the
		# HUD's band is short: just under it, or the lines would crowd the middle; and under the
		# notices while they show, or the two would print over each other).
		var v: Depth.Rect = world.camera.view_rect()
		const K := Config.STORY.SAY_INSET
		var top: float = JsMath.max(JsMath.min(K.TOP, JsMath.round(hud.bottom + 4)), _notices.clear_below + K.LANDSCAPE_NOTICE_GAP) \
			if Display.is_landscape(w, h) else clampf(_notices.upright_bottom, K.TOP, h - 40.0)
		popups.keep_in = Depth.Rect.new(v.x + K.SIDE, v.y + top, v.w - K.SIDE * 2, v.h - top)
	else:
		popups.keep_in = null
	popups.update(dt)
	dialogue.update(dt)
	cards.update(dt)
	showcase.update(dt)
	# Sideways, over a mini-game's board the notices keep beside the meters (and wait for room).
	_notices.board = current != null and current.play == "mini"
	_notices.update(dt)
	screen_overlay.update(dt)


func render(alpha: float, frame_dt: float) -> void:
	if world != null:
		world.render(alpha, frame_dt)
	# Godot-only: the bleached layers follow the camera and the curve (see the header).
	_effects.follow_bleach()
	controls.update(frame_dt)
	if world != null:
		controls.set_energy(player.energy.fraction, player.can_run)
	hud.update(frame_dt, state)
	# The visor's bands, the fog and the flash (each redrawn only when it changes or shows).
	screen_overlay.paint(w, h, player if world != null else null)


## SKIP SCENE (and the playtest's give-up): the attempt is about to be committed as it stands, so
## what the running step holds back is applied to it first (a mini-game's result, held while its
## end shows on the board). The step is stopped later, with the scene.
func settle() -> void:
	if current != null:
		current.settle(self)


## Automation (story smoke test): ends the current step at once and starts the next.
func debug_skip() -> void:
	_runner.debug_skip()


## Godot-only: the FX layers and the pooled effects live outside the root until a stage takes them (and leave it in
## `exit`): a scene dropped without its stage or its `exit` frees them with it (a node is not reference-counted; the
## TS's collector takes them). A node already queued, or in the tree, is left alone.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	StoryScene._free_orphan(world_fx)
	StoryScene._free_orphan(particles)
	StoryScene._free_orphan(popups)


## A node out of the tree, with no parent and not queued, freed (a freed one is skipped: hence a Variant).
static func _free_orphan(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).get_parent() == null and not (n as Node).is_queued_for_deletion() \
			and not (n as Node).is_inside_tree():
		(n as Node).free()


## Debug summary for automation.
func debug_state() -> Dictionary:
	var p: Zampano = world.player if world != null else null
	var forage: Forage = Forage.peek(self)
	var band: Dictionary = state["band"]
	var kit: Dictionary = state["kit"]
	return {
		"sub": sub.id,
		"finished": _runner.finished,
		"time": JsNumber.parse_decimal(JsMath.to_fixed(time, 2)),
		"metrics": metrics,
		"step": current.kind if current != null else null,
		"queue": float(_runner.queue.size()),
		"player": {"gx": JsNumber.parse_decimal(JsMath.to_fixed(p.gx, 2)),
			"gy": JsNumber.parse_decimal(JsMath.to_fixed(p.gy, 2))} if p != null else null,
		"meters": (state["meters"] as Dictionary).duplicate(),
		"band": {"found": (band["found"] as Array).duplicate(), "radiator": band["radiator"]},
		"belly": (state["belly"] as Dictionary).duplicate(),
		"kit": (kit["found"] as Array).duplicate(),
		"forage": forage.debug_state() if forage != null else null,
	}
