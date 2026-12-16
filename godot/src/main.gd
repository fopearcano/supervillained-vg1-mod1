## Port of src/main.ts
## In progress (docs/godot-port/FILES.md: complete in phase 09). Ported in phase 02: the boot (core/app/boot.gd: the
## pixel font, the art builds (stubs until 03), the Game), the options of the run (Args: the page's query on the web,
## as the TS's `new URLSearchParams(location.search)`; the user arguments after "--" elsewhere), the Android Back
## button (Game's `back_requested`, the TS's `svback` window event, handed to what Flow.back does), the automation
## hook (the autoload Sv standing for `window.__sv`, handed the game once the first scene is on) and the game-level
## runners (`--runner=screens|smoke`: automation/runner.gd, set up before the boot as the TS harness prepares its page).
##
## Until the title exists (phase 06) the first scene is the DEBUG menu (automation/debug_menu.gd, README D13): every
## build opens on it, the debug APK, the release APK and the web export alike. The Flow and the debug URLs that need
## the story or the walk (`?skip=game` and `?level=`, `?story=`, `?auto=` with `skill`, `ending`, `choice`, `?as=`) come
## in phases 06 and 09. Phase 03: `?debug=sprites&char=<key>` (`--debug=sprites --char=<key>`): the sprite viewer for
## that character (Zampano when `char` is absent) is the first scene instead (DebugMenuScene.sprite_viewer: its art made
## sure of, then the viewer); a key the manifest lacks is an error and the DEBUG menu opens (the TS's boot fails on it).
extends Node2D


func _ready() -> void:
	# The TS reads its options from the page's address after the boot; here the runners need them before it: a run of
	# its own storage, its window, its touch screen and its seed (Runner.before_boot), as the harness sets up its page
	# before the game's script runs.
	var args: Args = Args.parse()
	Runner.before_boot(args)
	# The app, the font, the textures and the environment art bank, the title's art (core/app/boot.gd, shared with
	# the Green Zone test edition's entry from phase 06).
	var game: Game = Boot.boot_game(self)
	# Android hardware back button (Game's back_requested: MainActivity's `svback` in the TS).
	game.back_requested.connect(func() -> void: _back(game))
	var first: SvScene = null
	if args.debug == "sprites":
		var asked: Variant = args.param("char")
		first = DebugMenuScene.sprite_viewer(game, asked if asked is String else "zampano")
	game.start(first if first != null else DebugMenuScene.new(game))
	# Debug/automation hook (the TS's `window.__sv`, used by the Playwright scripts): the autoload Sv.
	Runner.attach_sv(game, args)
	if args.runner != "":
		# Not awaited: the runner stops the loop, plays its recipe and quits the tree with its exit code.
		Runner.start(game, args)


## Android Back button (src/core/flow/walkFlow.ts, `back`, until the flow is ported in 06): the scene on top decides
## (SvScene.back: close menus and cards, QUIT on the debug menu); scenes without it ignore Back. Ignored while a
## transition is changing the scene.
static func _back(game: Game) -> void:
	if game.transition.swapping:
		return
	var top: SvScene = game.scenes.top
	if top != null:
		top.back()
