## Port of scripts/godot/story_ui.ts
## DEBUG > STORY UI (README D13: a development scene of the debug builds, not game UI): a short scripted sub-level that
## shows, in turn, every piece of the story's UI, run by the real story engine (StoryScene,
## godot/src/story/engine/story_scene.gd) with the game's own step factories (S, godot/src/story/steps/s.gd). The TS
## game has no such scene; its TS twin, scripts/godot/story_ui.ts, was written first with the TS game's modules, so that
## the screenshots of scripts/godot/ts_shots.mjs (story-ui-<moment>, upright and -landscape) show the same thing as the
## Godot ones (automation/screens.gd, recipe_story_ui; the port's side-by-side sheets). This file is its port, statement for
## statement: the same script, the same VisorStep (kind "VisorStep"), the same chapter and sub-level, the same tables
## (MOMENTS, INPUTS, FINISHED). The DEBUG menu (automation/debug_menu.gd, STORY UI) opens it over itself; the screens
## runner and the tests mount it as the game's only scene (`mount_story_ui`).
##
## Every text is the game's: each line is copied from a sub-level's script (its id in a comment: the fixtures
## godot/tests/fixtures/campaign/text/<id>.json and literals/chN.json list them). No new game text: the HUD's title
## ("UI STORY UI": the sub-level's id and title) is the development scene's name.
##
## The scene: `StoryScene.new(game, CampaignRules.new_campaign(), CHAPTER, SUB, hooks)` (a fresh campaign: Sentiment
## 20, enough for the costly option's 10), the chapter number 1 (the only field of a ChapterDef the scene reads: the
## palette, the costumes, the portraits, the Sentiment fade; level 1 is not the dream, so nothing fades and nobody
## wears armour). Its hooks: on finished and on menu, back to where it came from (the DEBUG menu: `Hooks`, its two
## Callables); mounted alone (`mount_story_ui`), nothing. The script (`story_ui_script`), in order:
##
##  1. stage('neighborhood', [watson at (4.5, 19.4) facing NW], { skin: 'plain', at: (3.5, 18.5), face: 'E' })   1.1
##  2. say('watson', 'OOPS, MAN. THE KIDS LEFT THEIR SAND BUCKET. IT SUITS YOU.')                                    1.1
##  3. say('confusione', 'NOBODY SAYS CRUSADE, BROTHER. IT IS THE HOLY VOYAGE. AND WE ARE PILGRIMS.')               2.3
##     (two period words, OLD_WORDS: THE HOLY VOYAGE and PILGRIMS, in OLD_WORD_COLOR)
##  4. prof('...AND THEN THEY WENT TO SLEEP, YOU UNDERSTAND. EVEN KNIGHTS SLEEP. ESPECIALLY KNIGHTS.')              1.5
##  5. ask('marshal', 'WELL, LITTLE KNIGHT? SAY IT OUT LOUD.', [                                                    5.1
##       { label: 'WE TOOK THE CROSS TO GO TO JERUSALEM.', cost: STORY.COST.SPEAK_UP },                              5.1
##       { label: 'THE HOST FALLS APART UNLESS WE HELP THE DOGE.' },                                                 5.1
##       { label: 'A DRAWING OF THE SHIPS.', locked: 'HE NEVER LOOKED AT THE SHIPS' },                               8.2
##     ]) (no effects, no `then`: the pick inserts say('zampano', <its label>), as every ask does; the costly one
##     spends 10 SENTIMENT with the notice "-10 SENTIMENT")
##  6. card('JERUSALEM', 'STILL OWED TO VENICE: 36,000 MARKS. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.',               5.5
##          { above: 'SOMEONE HAS ALREADY WRITTEN', color: '#f0f0f0' })   (untimed: TAP)
##  7. card('CLONK', 'SOMETHING HAS COME DOWN OVER HIS HEAD', { color: C.yellow, seconds: 1.6, dim: 0.2 })           1.1
##  8. carry('THE MESSAGE')                                                                                         5.1
##  9. objective('CARRY THE MESSAGE TO THE OTHER GROUP')                                    5.1 (its walk's objective)
## 10. fx({ supervillained: 3, standing: -2 })     2.2 (its first option's effects: "+3 SUPERVILLAINED", "-2 STANDING")
## 11. wait(2.5)                                    (the notices' 2 s, the second one 0.25 s late, and gone)
## 12. call(ctx => ctx.showcase.show('staurothekeDetail', 'A RELIQUARY OF THE CROSS'))                              7.9
##     (one of 7.9's things, as the walk shows a pickup's detail: story/walk/walkStep.ts,
##     `ctx.showcase.show(d.detail, d.label ?? '')`; Showcase.show_sprite here)
## 13. wait(STORY.SHOWCASE.SECONDS)
## 14. dropCarried()                                                                                                5.1
## 15. call(ctx => putOnHeadGear(ctx, 'bucket'))                                                                    1.1
## 16. VisorStep(down: true)    ctx.visor raised to STORY.VISOR.MAX at DOWN_RATE (the bucket down, 22 steps)
## 17. wait(1)
## 18. VisorStep(down: false)   ctx.visor lowered to 0 at UP_RATE (the bucket up, 35 steps)
##     (both: 1.1's walk's onUpdate line, `ctx.visor = down ? Math.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) : ...`)
## 19. call(ctx => { ctx.visor = 0; takeOffHeadGear(ctx, 'lift'); })                                               2.1
## 20. wait(STORY.HEAD_GEAR.LIFT.TIME)
## 21. call(ctx => (ctx.fog = STORY.SMOKE))                                                                         7.5
## 22. wait(1.5)
## 23. call(ctx => (ctx.fog = 0))                                                                                   7.5
## 24. wait(1)
## (the end: the queue is empty, the hooks' on_finished.)
##
## The schedule (INPUTS, MOMENTS) is in steps of 1/60 s counted from the mount (the scene pushed: resized, entered, its
## first step started; nothing stepped yet). An input at step N is given after N steps have run, before step N + 1 (the
## runner's input between steps: `push_tap(x, y)`, a press and a tap at once, in logical px; a key is a key down and a
## key up of its KeyboardEvent.code through SvInput.handle_event, the KeyboardDevice: Enter is the action `confirm`). A
## moment's shot is taken after its N steps (ScreensRunner.shot: a render without a step). The runs step from event to
## event (the inputs and the moments, every one of them whichever shot is wanted, in step order) with Runner.step:
## batches of at most 60 steps, one render after each, as harness.mjs's `step(n)` moves the TS page's render clocks. No
## input and no moment share a step. Taps that only continue land in the middle of the view (100, 215 upright; 215, 100
## sideways: `sideways`); the choice's tap is on the costly option's box (upright (8, 216, 184, 36), sideways (15, 78,
## 198, 36): the choices go two by two above the box there).
##
## What happens at each step (measured in the TS, the same upright and sideways; N = after N steps):
##      0  the mount: stage() started (the stage built, Watson placed)
##      1  Watson's line starts typing (45 characters a second, TEXT_CPS.normal: 0.75 a step)
##     40  tap -> 41: the typing finished at once                       (moment `line`: 50)
##     60  tap -> 61: closed; Confusione's line starts, typed by itself at 158   (moment `line-old-word`: 170)
##    180  tap -> 181: closed; the Professor's aside starts
##    200  Enter -> 201: the typing finished                            (moment `prof`: 210)
##    225  Enter -> 226: closed; the marshal's prompt starts, typed at 275; 276 the three options appear (the step
##         after the typing ends); a pick is read from 291 on (STORY.CHOICE_GUARD: a tap before it is swallowed)
##                                                                     (moment `choice`: 300)
##    310  tap on the first option -> 311: picked: -10 SENTIMENT (its red notice, 2 s), Zampano says its label, typed
##         at 360                                                       (moment `choice-picked`: 370)
##    380  tap -> 381: closed; the JERUSALEM card (its TAP blinks from 428: shown while its clock is in [0.8, 1.2) s,
##         ...)                                                         (moment `card`: 440)
##    450  tap -> 451: closed; the CLONK card, 1.6 s: it closes by itself at 548 (97 steps: 96 sixtieths add up to a
##         hair under 1.6)
##    548  carry('THE MESSAGE'); 549 the objective; 550 fx: "+3 SUPERVILLAINED" at once, "-2 STANDING" 0.25 s later
##         (gone at 670 and 685)                                        (moment `notice`: 580)
##    551  wait(2.5) -> 702 (151 steps): the showcase shown (fading in, full from 716; fading from 843, gone at 858)
##                                                                     (moment `showcase`: 760)
##    703  wait(2.6) -> 860 (157 steps): drop_carried; 861 the bucket put on; 862 VisorStep down: the visor 0.04 a step
##         from 863, at STORY.VISOR.MAX (0.86) at 884                   (moment `visor`: 914)
##    884  wait(1) -> 944 (60 steps): VisorStep up: 0.025 a step from 945, 0 at 979: the bucket lifted off (2.1's call)
##    980  wait(0.45) -> 1008 (28 steps): the fog at STORY.SMOKE (0.82)  (moment `fog`: 1050)
##   1009  wait(1.5) -> 1100 (91 steps): the fog cleared; 1101 wait(1) -> 1161 (60 steps): the end (FINISHED)
##
## (Names: the TS module's `storyUiScript`, `STORY_UI_SUB`, `STORY_UI_CHAPTER`, `storyUiScene`, `mountStoryUi`,
## `STORY_UI_MOMENTS`, `STORY_UI_INPUTS`, `STORY_UI_FINISHED` are `story_ui_script`, `SUB`, `CHAPTER`,
## `story_ui_scene`, `mount_story_ui`, `MOMENTS`, `INPUTS`, `FINISHED`; SUB and CHAPTER are static vars (a const holds
## no object made with `new`), SUB's script a lambda calling `story_ui_script` (a static method passed as a value is
## unreliable). The TS StoryUiInput union is a Dictionary {"step", "tap", "sideways"} or {"step", "key"}; the moments a
## Dictionary in step order. Godot-only: `Hooks`, the StoryHooks the DEBUG menu gives (the TS's object literal of two
## arrow functions), calling its two Callables.)
class_name StoryUiScene
extends RefCounted


## The visor stepped as 1.1's walk steps it (its onUpdate: down at STORY.VISOR.DOWN_RATE while he stands still or
## barks, up at UP_RATE while he walks on), until it gets there: down to STORY.VISOR.MAX (`down`), or up to 0. The one
## step of this module's own (a walk would bring its controls, its goal and its autopilot).
class VisorStep extends Step:
	var _down: bool

	func _init(p_down: bool) -> void:
		kind = "VisorStep"
		_down = p_down

	func start(_ctx: StoryScene) -> void:
		pass

	func update(dt: float, ctx: StoryScene) -> String:
		const V := Config.STORY.VISOR
		ctx.visor = JsMath.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) if _down else JsMath.max(0, ctx.visor - V.UP_RATE * dt)
		return "done" if (ctx.visor >= V.MAX if _down else ctx.visor <= 0) else "running"


## The StoryHooks the DEBUG menu gives the scene (Godot-only: the TS's object literal of two arrow functions): its
## Callables (bound methods of the menu: a bound-method Callable holds no reference) take nothing.
class Hooks extends StoryHooks:
	var _finished: Callable
	var _menu: Callable

	func _init(p_finished: Callable, p_menu: Callable) -> void:
		_finished = p_finished
		_menu = p_menu

	func on_finished(_scene: StoryScene) -> void:
		_finished.call()

	func on_menu(_scene: StoryScene) -> void:
		_menu.call()


## The script (see the header): a fresh list every time, as a sub-level's `script()` builds it.
static func story_ui_script() -> Array[Step]:
	# Step 19's arrow function (two statements: a lambda whose body goes on to the next line inside a list does not
	# parse, so it is made first; making it calls no factory).
	var lift_off: Callable = func(ctx: StoryScene) -> void:
		ctx.visor = 0
		HeadGearSteps.take_off_head_gear(ctx, "lift")
	var steps: Array[Step] = [
		# 1.1: on the park's lawn by the children's sandpit, Watson beside him.
		S.stage("neighborhood", [{"name": "watson", "who": "watson", "at": SvProjection.Vec2.new(4.5, 19.4), "face": "NW"}],
			{"skin": "plain", "at": SvProjection.Vec2.new(3.5, 18.5), "face": "E"}),
		# 1.1
		S.say("watson", "OOPS, MAN. THE KIDS LEFT THEIR SAND BUCKET. IT SUITS YOU."),
		# 2.3: two period words (THE HOLY VOYAGE, PILGRIMS).
		S.say("confusione", "NOBODY SAYS CRUSADE, BROTHER. IT IS THE HOLY VOYAGE. AND WE ARE PILGRIMS."),
		# 1.5
		S.prof("...AND THEN THEY WENT TO SLEEP, YOU UNDERSTAND. EVEN KNIGHTS SLEEP. ESPECIALLY KNIGHTS."),
		# 5.1's prompt and options (the first costly), 8.2's locked option with its reason.
		S.ask("marshal", "WELL, LITTLE KNIGHT? SAY IT OUT LOUD.", [
			{"label": "WE TOOK THE CROSS TO GO TO JERUSALEM.", "cost": Config.STORY.COST.SPEAK_UP},
			{"label": "THE HOST FALLS APART UNLESS WE HELP THE DOGE."},
			{"label": "A DRAWING OF THE SHIPS.", "locked": "HE NEVER LOOKED AT THE SHIPS"},
		]),
		# 5.5: untimed (TAP).
		S.card("JERUSALEM", "STILL OWED TO VENICE: 36,000 MARKS. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.",
			{"above": "SOMEONE HAS ALREADY WRITTEN", "color": "#f0f0f0"}),
		# 1.1: timed.
		S.card("CLONK", "SOMETHING HAS COME DOWN OVER HIS HEAD", {"color": Retro.C.yellow, "seconds": 1.6, "dim": 0.2}),
		# 5.1
		S.carry("THE MESSAGE"),
		# 5.1 (its walk's objective)
		S.objective("CARRY THE MESSAGE TO THE OTHER GROUP"),
		# 2.2: its first option's effects (a + and a -).
		S.fx({"supervillained": 3.0, "standing": -2.0}),
		S.wait(2.5),
		# 7.9: one of the things in the ashes, as the walk shows a pickup's detail (walkStep.ts).
		S.call_fn(func(ctx: StoryScene) -> void: ctx.showcase.show_sprite("staurothekeDetail", "A RELIQUARY OF THE CROSS")),
		S.wait(Config.STORY.SHOWCASE.SECONDS),
		# 5.1
		S.drop_carried(),
		# 1.1: the bucket on his head.
		S.call_fn(func(ctx: StoryScene) -> void: HeadGearSteps.put_on_head_gear(ctx, "bucket")),
		VisorStep.new(true),
		S.wait(1),
		VisorStep.new(false),
		# 2.1: lifted off.
		S.call_fn(lift_off),
		S.wait(Config.STORY.HEAD_GEAR.LIFT.TIME),
		# 7.5: the smoke, and clear again.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.fog = Config.STORY.SMOKE),
		S.wait(1.5),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.fog = 0),
		S.wait(1),
	]
	return steps


## The sub-level (the HUD shows "UI STORY UI"; its card is never shown).
static var SUB: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("UI", "STORY UI", "", "",
	func() -> Array[Step]: return StoryUiScene.story_ui_script())

## Its level: 1 (not the dream). The scene reads only `number`.
static var CHAPTER: CampaignTypes.ChapterDef = StoryUiScene._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 1
	chapter.title = "STORY UI"
	chapter.intro = ""
	chapter.cast = ""
	chapter.theme = "greenzone"
	chapter.music = "greenzone"
	chapter.sub_levels = [SUB]
	chapter.professor = {"text": ""}
	return chapter


## The scene on a fresh campaign, with `hooks` (the DEBUG menu's: back to it on finished and on menu).
static func story_ui_scene(game: Game, hooks: StoryHooks) -> StoryScene:
	return StoryScene.new(game, CampaignRules.new_campaign(), CHAPTER, SUB, hooks)


## The scene as the game's only scene (Game.start without the loop, which the runner holds stopped); its hooks do
## nothing.
static func mount_story_ui(game: Game) -> StoryScene:
	var scene: StoryScene = StoryUiScene.story_ui_scene(game, StoryHooks.new())
	game.scenes.replace_all(scene)
	return scene


## A moment's name (the shots story-ui-<name> and story-ui-<name>-landscape) -> the step (after the mount) at which it
## shows settled (see the header), in step order.
const MOMENTS: Dictionary[String, int] = {
	"line": 50,
	"line-old-word": 170,
	"prof": 210,
	"choice": 300,
	"choice-picked": 370,
	"card": 440,
	"notice": 580,
	"showcase": 760,
	"visor": 914,
	"fog": 1050,
}

## A tap that only continues (the middle of the view).
const GO_ON: Array[float] = [100.0, 215.0]
const GO_ON_SIDEWAYS: Array[float] = [215.0, 100.0]

## The inputs, in step order (see the header): {"step", "tap": [x, y] (logical px), "sideways": [x, y] (where it lands
## sideways)} or {"step", "key": a KeyboardEvent.code}.
const INPUTS: Array[Dictionary] = [
	{"step": 40, "tap": GO_ON, "sideways": GO_ON_SIDEWAYS},
	{"step": 60, "tap": GO_ON, "sideways": GO_ON_SIDEWAYS},
	{"step": 180, "tap": GO_ON, "sideways": GO_ON_SIDEWAYS},
	{"step": 200, "key": "Enter"},
	{"step": 225, "key": "Enter"},
	# The costly option (the first): the middle of its box.
	{"step": 310, "tap": [100.0, 234.0], "sideways": [114.0, 96.0]},
	{"step": 380, "tap": GO_ON, "sideways": GO_ON_SIDEWAYS},
	{"step": 450, "tap": GO_ON, "sideways": GO_ON_SIDEWAYS},
]

## The step at which the script is over (the hooks' on_finished): finished after it, not before.
const FINISHED: int = 1161
