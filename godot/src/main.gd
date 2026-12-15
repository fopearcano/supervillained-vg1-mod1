## Port of src/main.ts: in progress. Until phase 02 ports the entry (and phase 09 completes it), this is the
## hello screen of phase 00 (docs/godot-port/phases/00-bootstrap.md, step D): on black, the title, the phase,
## Godot's version, the renderer, the window size and the safe area, and Zampanò's idle animation, laid out
## inside the safe area at integer scales. Back (NOTIFICATION_WM_GO_BACK_REQUEST) quits.
## User argument `--shot=<absolute path>`: after 10 frames the viewport is saved there as a PNG and the game
## quits (exit 0, or 1 if the file cannot be written; 3 when headless, where nothing is drawn).
extends Node2D

## Zampanò's delivered sheet and its idle animation, as src/core/assets/manifest.ts gives them: 40 x 40
## frames anchored at (20, 36); one row per (anim, dir) in the order of ZAMPANO_ANIMS (idle first) x
## SHEET_DIRS (N, NE, E, SE, S, SW, W, NW), one column per frame; idle is
## timedAnimation([100, 110, 120, 110, 100, 110, 120, 110]): eight frames with these holds, looping
## (src/core/assets/animationTiming.ts, animationFrame). Facing S, the TS CharacterAnimator's default.
const SHEET_PATH: String = "res://art/sprites/zampano.png"
const FRAME_W: int = 40
const FRAME_H: int = 40
const ANCHOR_X: int = 20
const ANCHOR_Y: int = 36
const IDLE_ROW_S: int = 4
const IDLE_HOLDS_MS: Array[float] = [100.0, 110.0, 120.0, 110.0, 100.0, 110.0, 120.0, 110.0]

## Press Start 2P, the game's font, through a Label for now (phase 02 replaces it with the pixel font).
## Its glyphs are 8 units wide: a size of 8 x n draws whole pixels.
const FONT_PATH: String = "res://art-baked/font/PressStart2P.woff2"
const SHOT_FRAMES: int = 10

const YELLOW: Color = Color("ffd84a")
const WHITE: Color = Color("ffffff")
const GREY: Color = Color("9aa3b5")

var _shot_path: String = ""
var _frames: int = 0
var _time: float = 0.0
var _font: FontFile
var _title: Label
var _phase: Label
var _info: Array[Label] = []
var _dog: Sprite2D
var _dog_frame: AtlasTexture


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			_shot_path = arg.substr(7)
	_font = load(FONT_PATH) as FontFile
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.hinting = TextServer.HINTING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_title = _label("SUPERVILLAINED", YELLOW)
	_phase = _label("GODOT PORT - PHASE 00", WHITE)
	for i: int in 4:
		_info.append(_label("", GREY))
	_dog_frame = AtlasTexture.new()
	_dog_frame.atlas = load(SHEET_PATH) as Texture2D
	_dog = Sprite2D.new()
	_dog.texture = _dog_frame
	_dog.centered = false
	_dog.offset = Vector2(-ANCHOR_X, -ANCHOR_Y)
	add_child(_dog)
	_show_frame()
	get_viewport().size_changed.connect(_layout)
	_layout()


func _label(text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", _font)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


## The window's safe area (notch, rounded corners) in window coordinates. DisplayServer gives it in screen
## coordinates, and under Xvfb as the whole screen: intersected with the window's rectangle.
func _safe_area() -> Rect2i:
	var window := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area().intersection(window)
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2i(Vector2i.ZERO, window.size)
	return Rect2i(safe.position - window.position, safe.size)


func _version_text() -> String:
	var v: Dictionary = Engine.get_version_info()
	var number: String = "%d.%d" % [v["major"], v["minor"]]
	if int(v["patch"]) > 0:
		number += ".%d" % v["patch"]
	var build_hash: String = str(v["hash"]).substr(0, 9)
	return ("GODOT %s.%s.%s.%s" % [number, v["status"], v["build"], build_hash]).to_upper()


## Puts a line of text at a whole scale (`want`, or less if the line would not fit `room`), centred on `cx`.
## Returns the line's height.
func _place(label: Label, want: int, room: int, cx: int, y: int) -> int:
	var chars: int = maxi(1, label.text.length())
	var fit: int = floori(float(room) / float(chars * 8))
	var s: int = maxi(1, mini(want, fit))
	label.add_theme_font_size_override("font_size", 8 * s)
	label.position = Vector2(cx - floori(float(chars * 8 * s) / 2.0), y)
	return 8 * s


func _layout() -> void:
	var safe: Rect2i = _safe_area()
	var window: Vector2i = DisplayServer.window_get_size()
	_info[0].text = _version_text()
	_info[1].text = ("RENDERER %s" % RenderingServer.get_current_rendering_driver_name()).to_upper()
	_info[2].text = "WINDOW %d X %d" % [window.x, window.y]
	_info[3].text = "SAFE AREA %d,%d %d X %d" % [safe.position.x, safe.position.y, safe.size.x, safe.size.y]
	var short_side: int = mini(safe.size.x, safe.size.y)
	var unit: int = maxi(1, floori(float(short_side) / 200.0))
	var dog_scale: int = maxi(1, floori(float(short_side) / 100.0))
	var room: int = safe.size.x - 8 * unit
	var cx: int = safe.position.x + floori(float(safe.size.x) / 2.0)
	var gap: int = 4 * unit
	# The column's height, then its top: centred in the safe area.
	var heights: int = 0
	heights += 8 * 2 * unit + gap + 8 * unit + 3 * gap + FRAME_H * dog_scale + 3 * gap
	heights += _info.size() * (8 * unit + gap)
	var y: int = safe.position.y + maxi(gap, floori(float(safe.size.y - heights) / 2.0))
	y += _place(_title, 2 * unit, room, cx, y) + gap
	y += _place(_phase, unit, room, cx, y) + 3 * gap
	_dog.scale = Vector2(dog_scale, dog_scale)
	_dog.position = Vector2(cx, y + ANCHOR_Y * dog_scale)
	y += FRAME_H * dog_scale + 3 * gap
	# The info lines share one scale: the largest at which the longest still fits.
	var info_scale: int = unit
	for label: Label in _info:
		info_scale = mini(info_scale, maxi(1, floori(float(room) / float(maxi(1, label.text.length()) * 8))))
	for label: Label in _info:
		y += _place(label, info_scale, room, cx, y) + gap


## The idle frame for a time in seconds: animationFrame of src/core/assets/animationTiming.ts for a looping
## animation with frame holds.
func _idle_frame(seconds: float) -> int:
	var total: float = 0.0
	for hold: float in IDLE_HOLDS_MS:
		total += hold
	var elapsed: float = seconds * 1000.0
	while elapsed >= total:
		elapsed -= total
	for frame: int in IDLE_HOLDS_MS.size() - 1:
		var hold: float = IDLE_HOLDS_MS[frame]
		if elapsed < hold:
			return frame
		elapsed -= hold
	return IDLE_HOLDS_MS.size() - 1


func _show_frame() -> void:
	var frame: int = _idle_frame(_time)
	_dog_frame.region = Rect2(frame * FRAME_W, IDLE_ROW_S * FRAME_H, FRAME_W, FRAME_H)


func _process(delta: float) -> void:
	# The clock stays within one loop of the animation (the screen is kept on: it may run for hours).
	var period: float = 0.0
	for hold: float in IDLE_HOLDS_MS:
		period += hold / 1000.0
	_time += delta
	while _time >= period:
		_time -= period
	_show_frame()
	_frames += 1
	if _shot_path != "" and _frames == SHOT_FRAMES:
		if DisplayServer.get_name() == "headless":
			# The dummy renderer never draws: frame_post_draw would never come.
			printerr("headless: no screenshot (run under xvfb-run with --rendering-driver opengl3)")
			get_tree().quit(3)
			return
		await RenderingServer.frame_post_draw
		var image: Image = get_viewport().get_texture().get_image()
		var err: Error = image.save_png(_shot_path)
		print("screenshot %s %dx%d err=%d" % [_shot_path, image.get_width(), image.get_height(), err])
		get_tree().quit(0 if err == OK else 1)


func _notification(what: int) -> void:
	# Android's Back (application/config/quit_on_go_back is off: the game decides). Here it closes the app.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		get_tree().quit()
