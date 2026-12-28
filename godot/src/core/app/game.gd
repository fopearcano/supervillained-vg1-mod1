## Port of src/core/app/game.ts
class_name Game
extends Node
## Shared services for all scenes: renderer, logical size, input, scene stack, loop.
##
## Godot (README, D6): the PIXI Application's stage and canvas are `logical_view`, a SubViewport of the logical size
## (nearest, 2D snap; its first child paints the TS app's background colour, then the scene layer and the overlay
## layer), shown by `present`, a TextureRect at an integer scale inside the safe area (the canvas's CSS box). Game is
## a Node made by Boot.boot_game (as bootGame makes `new Game`), not an autoload (autoloads also start under the test
## runner's `-s`): its `_process` drives the loop, `_input` feeds the input (the TS Input.attach's DOM listeners),
## and `_notification` stands for the window's 'resize', 'blur' and 'visibilitychange' and for the Android Back
## button (MainActivity's `svback` event: the signal `back_requested`, which the entry connects to its flow).

## The Android Back button (NOTIFICATION_WM_GO_BACK_REQUEST, with application/config/quit_on_go_back off): the TS
## `svback` window event that main.ts hands to Flow.back.
signal back_requested
## The window lost the focus (the TS window 'blur'): the input has let go of everything already.
signal window_blur
## The app went to the background or came back (the TS document 'visibilitychange', `document.hidden`).
signal visibility_changed(hidden: bool)

## The TS app's background (`background: 0x0c3a10` in bootGame's Application options): what shows where no scene
## draws. The window around the view (the page) is black: project.godot's default clear colour.
const BACKGROUND: Color = Color(0x0c / 255.0, 0x3a / 255.0, 0x10 / 255.0)

## How often the apps look whether the safe area moved (seconds; follow_insets).
const INSETS_EVERY: float = 0.5

## The window size automation imposes (`--size=WxH`; headless Godot reports a 64 x 64 window and ignores
## `--resolution`), standing for the harness's fixed browser window; (0, 0): the platform's own.
static var window_override: Vector2i = Vector2i.ZERO

var input: SvInput = SvInput.new()
var scene_layer: Node2D = Node2D.new()
## Above every scene (transitions, debug).
var overlay_layer: Node2D = Node2D.new()
var scenes: SvScene.SceneManager
var loop: Loop.GameLoop
var transition: ScreenTransition
var settings: Settings = Settings.load_settings()
## Listeners notified when settings change (e.g. audio mute).
var settings_listeners: Array[Callable] = []
var audio: AudioEngine
## OPTIONS > WORLD for this visit: the saved look, or `?world=` (not saved).
var world_look: String
## OPTIONS > DIFFICULTY for this visit: the saved level, or `?difficulty=` (not saved).
var difficulty: String
var view: Display.SvViewport
var time: float = 0.0

## The PIXI renderer's target: the logical view (the TS app.stage and its canvas's pixels).
var logical_view: SubViewport = SubViewport.new()
## The TS app.stage: everything drawn in the logical view.
var stage: Node2D = Node2D.new()
## The canvas element on the page: the logical view shown at its integer scale (the transition's glitch is on it).
var present: TextureRect = TextureRect.new()
var _background: ColorRect = ColorRect.new()
## OPTIONS > LANDSCAPE as the last settings change left it (the TS closure's `let landscape`; GDScript lambdas
## capture by value: godot/CLAUDE.md, rule 7).
var _landscape_setting: bool = false
## The safe area the view is laid out in (resize), and how long since it was last looked at (follow_insets).
var _insets: Display.Insets = Display.Insets.new()
var _insets_clock: float = 0.0
## The page's listeners (_hear_page): a JavaScript callback lives as long as it is held.
var _on_page_hidden: JavaScriptObject = null
var _on_page_cancel: JavaScriptObject = null


func _init() -> void:
	view = Display.compute_viewport(_window_width(), _window_height(), 1.0, landscape_allowed())
	var search: String = JsLocation.search()
	world_look = Settings.world_look_for(settings.world, search)
	difficulty = Settings.difficulty_for(settings.difficulty, search)
	logical_view.disable_3d = true
	logical_view.transparent_bg = false
	logical_view.snap_2d_transforms_to_pixel = true
	logical_view.snap_2d_vertices_to_pixel = true
	logical_view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	logical_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	logical_view.gui_disable_input = true
	_background.color = BACKGROUND
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_background)
	stage.add_child(scene_layer)
	stage.add_child(overlay_layer)
	logical_view.add_child(stage)
	add_child(logical_view)
	present.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	present.stretch_mode = TextureRect.STRETCH_SCALE
	present.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	present.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(present)
	transition = ScreenTransition.new(present)
	audio = AudioEngine.new(settings)
	# Godot: the engine's players play inside the tree, under the Game (AudioEngine).
	add_child(audio)
	settings_listeners.append(func(st: Settings) -> void: audio.apply_settings(st))
	settings_listeners.append(func(st: Settings) -> void: input.apply_controls(st.controls))
	input.apply_controls(settings.controls)
	# OPTIONS > LANDSCAPE: the app may turn with the phone (Android: only while its auto-rotate is
	# on), and the view is laid out again at once when the setting changes.
	_landscape_setting = settings.landscape
	Native.set_auto_rotate(_landscape_setting)
	settings_listeners.append(_on_landscape_setting)
	scenes = SvScene.SceneManager.new(scene_layer, view.width, view.height)
	scenes.on_change = func() -> void: input.clear_pending()
	# The TS listens on the canvas element: a finger or a click on the black bars around the view starts nothing.
	input.attach(to_logical, func(cx: float, cy: float) -> bool: return Rect2(present.position, present.size).has_point(Vector2(cx, cy)))
	loop = Loop.GameLoop.new(_step, _frame)
	resize()


func _ready() -> void:
	# The view's texture exists once the SubViewport is in the tree.
	present.texture = logical_view.get_texture()
	get_tree().root.size_changed.connect(resize)
	_hear_page()
	resize()


## The web page's own events that Godot's web layer does not pass on (4.8), or passes on as something else: the page
## hidden or shown again (another tab, another app, a locked phone) goes down the tree as the apps' PAUSED and RESUMED,
## so the walk pauses and the music stops; a touch the browser takes away (`touchcancel`: a system gesture, an alert)
## reaches Godot as a finger that lifts, so it is let go of just before and no tap comes of it.
func _hear_page() -> void:
	if not OS.has_feature("web"):
		return
	var page: JavaScriptObject = JavaScriptBridge.get_interface("document")
	_on_page_hidden = JavaScriptBridge.create_callback(_page_hidden)
	page.addEventListener("visibilitychange", _on_page_hidden)
	_on_page_cancel = JavaScriptBridge.create_callback(_page_cancel)
	# In the capture phase: before the canvas's own listener, Godot's.
	page.addEventListener("touchcancel", _on_page_cancel, true)


func _page_hidden(_args: Array) -> void:
	var hidden: bool = JavaScriptBridge.get_interface("document").hidden
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED if hidden else NOTIFICATION_APPLICATION_RESUMED)


func _page_cancel(args: Array) -> void:
	var fingers: JavaScriptObject = (args[0] as JavaScriptObject).changedTouches
	for k: int in int(fingers.length):
		# Godot's `index` of a finger is the page's `identifier`.
		input.cancel_touch(int(fingers.item(k).identifier), Time.get_ticks_usec() / 1e6)


func _on_landscape_setting(st: Settings) -> void:
	if st.landscape == _landscape_setting:
		return
	_landscape_setting = st.landscape
	Native.set_auto_rotate(_landscape_setting)
	resize()


var width: float:
	get:
		return view.width


## The view is laid out sideways (OPTIONS > LANDSCAPE, a touch screen held sideways).
var landscape: bool:
	get:
		return view.width > view.height


## OPTIONS > LANDSCAPE applies: the setting is on and this is a phone or a tablet (the app, or a
## touch screen's browser). A desktop window keeps the portrait view, pillarboxed, as before.
func landscape_allowed() -> bool:
	return settings.landscape and (Native.is_native_app() or Display.touch_screen())


var height: float:
	get:
		return view.height


## The one way to change a setting: applies `change` to the settings, saves them and tells the
## listeners (audio volume, input controls) at once.
func update_settings(change: Callable) -> void:
	change.call(settings)
	Settings.save_settings(settings)
	for fn: Callable in settings_listeners:
		fn.call(settings)


## OPTIONS > WORLD: draws the stages in `look` from now on, and saves it.
func set_world_look(look: String) -> void:
	world_look = look
	update_settings(func(st: Settings) -> void: st.world = look)


## OPTIONS > DIFFICULTY: the level the next fight, walk or mini-game starts with, saved.
func set_difficulty(d: String) -> void:
	difficulty = d
	update_settings(func(st: Settings) -> void: st.difficulty = d)


## The dome the stages are drawn on (World's `curve` option), or null for flat: the look in use
## (the TS also asks for a WebGL renderer, which the curve's shader needs; Godot's Compatibility renderer always
## runs it, so only the look decides: Config.WORLD_CURVE.GLOBE or .CURVED, the class holding RADIUS_X and RADIUS_Y).
func world_curve() -> Variant:
	if world_look == "flat":
		return null
	return Config.WORLD_CURVE.GLOBE if world_look == "globe" else Config.WORLD_CURVE.CURVED


func start(scene: SvScene) -> void:
	scenes.replace_all(scene)
	loop.start()


func _step(dt: float) -> void:
	time += dt
	# Godot: the audio clock is the logic clock (AudioEngine: the TS's AudioContext time).
	audio.update(dt)
	input.update(dt)
	# While a transition is about to change the scene, presses and taps are dropped: they were
	# meant for the scene that is leaving, and a second Enter or tap (or Escape's paired `back`)
	# would run its action again (double QUIT, double CONTINUE, double coins).
	if transition.swapping:
		input.clear_pending()
	scenes.update(dt)
	transition.update(dt)


func _frame(alpha: float, frame_dt: float) -> void:
	scenes.render(alpha, frame_dt)
	# The TS then renders the stage (app.renderer.render): Godot draws the frame after _process.


func resize() -> void:
	var w: float = _window_width()
	var h: float = _window_height()
	# Inside the safe area (notch, rounded corners, home indicator).
	var ins: Display.Insets = Display.safe_area_insets()
	_insets = ins
	var v: Display.SvViewport = Display.compute_viewport(
		maxf(1.0, w - ins.left - ins.right),
		maxf(1.0, h - ins.top - ins.bottom),
		1.0,
		landscape_allowed(),
	)
	v.css_left += ins.left
	v.css_top += ins.top
	view = v
	logical_view.size = Vector2i(int(v.width), int(v.height))
	_background.size = Vector2(v.width, v.height)
	present.position = Vector2(v.css_left, v.css_top)
	present.size = Vector2(v.css_width, v.css_height)
	scenes.resize(v.width, v.height)
	transition.resize(v.width, v.height)


## A window position (px) to the logical view's (the TS clientX, clientY through the canvas's bounding rectangle).
func to_logical(client_x: float, client_y: float) -> SvProjection.Vec2:
	var r: Rect2 = Rect2(present.position, present.size)
	return SvProjection.Vec2.new(
		((client_x - r.position.x) * view.width) / r.size.x,
		((client_y - r.position.y) * view.height) / r.size.y,
	)


## The window's size in device px (the TS reads CSS px times devicePixelRatio; Godot's window is in device px, so
## computeViewport gets a dpr of 1): `window_override` when automation set one; headless, the project's window size.
static func window_size() -> Vector2i:
	if window_override != Vector2i.ZERO:
		return window_override
	if DisplayServer.get_name() == "headless":
		return Vector2i(
			int(ProjectSettings.get_setting("display/window/size/viewport_width")),
			int(ProjectSettings.get_setting("display/window/size/viewport_height")),
		)
	return DisplayServer.window_get_size()


func _window_width() -> float:
	return float(Game.window_size().x)


func _window_height() -> float:
	return float(Game.window_size().y)


func _process(delta: float) -> void:
	loop.tick(delta)
	if Native.is_native_app():
		follow_insets(delta)


## A phone turned end for end (sideways to the other sideways) moves the camera hole to the other side and the window's size
## stays: no size_changed comes, nor Android's change of orientation. So the apps look at the safe area every INSETS_EVERY s,
## and lay the view out again when it moved.
func follow_insets(delta: float) -> void:
	_insets_clock += delta
	if _insets_clock < INSETS_EVERY:
		return
	_insets_clock = 0.0
	var now: Display.Insets = Display.safe_area_insets()
	if now.top != _insets.top or now.right != _insets.right or now.bottom != _insets.bottom or now.left != _insets.left:
		resize()


func _input(event: InputEvent) -> void:
	input.handle_event(event, Time.get_ticks_usec() / 1e6)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back_requested.emit()
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			# The TS Input listens to the window's 'blur': every key and pointer let go. (The web sends the window's alone; where
			# both come, the second changes nothing.)
			input.release_all()
			window_blur.emit()
		NOTIFICATION_APPLICATION_PAUSED:
			visibility_changed.emit(true)
		NOTIFICATION_APPLICATION_RESUMED:
			visibility_changed.emit(false)
