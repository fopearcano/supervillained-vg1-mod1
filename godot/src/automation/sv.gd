## New, no TS twin: the autoload `Sv`, the automation bridge standing for the TS's `window.__sv` (src/main.ts, the
## hook the Playwright scripts reach: docs/SCRIPT-CONTRACT.md, section 1). The runners (Runner and its subclasses)
## and the tests reach the game through it: `game()`, `top()`, `step(n)`. Scripts reach it by its node, `/root/Sv`
## (`Runner.sv()`), never by the global name `Sv`: Godot's parse check (`--check-only -s`, npm run godot:prepare) does
## not know autoload names. No class_name (it would clash with the autoload's name): its methods are called on the node
## (`Runner.sv().top()`).
##
## Passive: an autoload starts with every run of the project, the unit tests' `-s` runner included, so `_ready` does
## nothing; the entry (main.gd) hands it the Game and the run's options with `attach` (Runner.attach_sv) once the game
## has booted (the TS assigns `__sv` after the first scene starts: a script waiting for `__sv` knows the boot is over).
##
## What the port has of the TS hook: `game`, `flow` (phase 06: the full game's Flow or the edition's GreenZoneFlow),
## `scene()`, `top()`, `step(n)`, `art()` (the environment art from phase 03), `world()`, `face_toward(x, y)` (the TS's
## `faceToward`, phase 05). `storyIds()` comes with the story (phase 07). `current()` is the flow's `current` (the walk's
## scene, or null); with no flow attached (a test's game), the topmost GameScene on the stack.
extends Node

## The options of this run (Args.parse()), null until `attach`.
var args: Args = null

var _game: Game = null
## The flow (`__sv.flow`): Flow, or GreenZoneFlow in the edition; null until `attach` (or when none was given).
var flow: WalkFlow = null


## Called by the entry once the game has booted (the TS's `window.__sv = {...}` at the end of main.ts's boot).
func attach(p_game: Game, p_args: Args, p_flow: WalkFlow = null) -> void:
	_game = p_game
	args = p_args
	if p_flow != null:
		flow = p_flow


## Whether the game has booted and is attached (the scripts' boot signal: `window.__sv && window.__sv.top()`).
func attached() -> bool:
	return _game != null


## The Game (`__sv.game`).
func game() -> Game:
	return _game


## `__sv.scene()`: in the TS `game.scenes.top` when the URL has `?story=` (phase 09), otherwise
## `flow.current ?? game.scenes.top`.
func scene() -> SvScene:
	if _game == null:
		return null
	var walk: GameScene = current()
	return walk if walk != null else _game.scenes.top


## The flow's `current` (WalkFlow: the walk's scene, the title's park too, or null); with no flow (a test's game), the
## topmost GameScene on the stack, or null.
func current() -> GameScene:
	if _game == null:
		return null
	if flow != null:
		return flow.current
	var stack: Array[SvScene] = _game.scenes.all
	for i: int in range(stack.size() - 1, -1, -1):
		if stack[i] is GameScene:
			return stack[i] as GameScene
	return null


## `__sv.faceToward(x, y)`: the walk's Zampano (flow.current's player) faces the grid point (x, y)
## (`dirFromGridVector`, its fallback S); nothing when there is no walk.
func face_toward(x: float, y: float) -> void:
	var s: GameScene = current()
	if s != null:
		s.player.face(SvProjection.dir_from_grid_vector(x - s.player.gx, y - s.player.gy))


## `__sv.top()`: the scene on top of the stack (null before attach or when the stack is empty).
func top() -> SvScene:
	return _game.scenes.top if _game != null else null


## `__sv.step(n)`: `game.loop.stepNow(n)`: n logic steps of LOOP.STEP (1/60 s), then one render; `step(0)` only renders,
## and moves no clock (not even the render's own).
func step(n: int) -> void:
	_game.loop.step_now(n)


## `__sv.art()`: `{ bank, loadedZones, warnings }` of the environment art in use (assets/environment.ts's
## environmentDiagnostics: EnvironmentArt.environment_diagnostics, its keys the TS's).
func art() -> Dictionary:
	return EnvironmentArt.environment_diagnostics()


## `__sv.world()`: `{ look, curved }`: the WORLD look of this visit and whether the stage on screen (the topmost scene
## with a `world`: the walk, the title's park, the stage walk of DEBUG > STAGES) was drawn curved at the last frame.
func world() -> Dictionary:
	var curved: bool = false
	if _game != null:
		var stack: Array[SvScene] = _game.scenes.all
		for i: int in range(stack.size() - 1, -1, -1):
			var w: Variant = stack[i].get("world")
			if w is World:
				curved = (w as World).curve.on
				break
	return {"look": _game.world_look if _game != null else "", "curved": curved}
