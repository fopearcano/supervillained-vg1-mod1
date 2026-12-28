## Port of src/ui/widgets/overlay.ts
## A full-screen overlay scene over the game (the title's and the walk's menus) and its big title text.
##
## Renamed (GDScript names): `pausesBelow`, `dimAlpha` are `pauses_below` (SvScene's), `dim_alpha`; the module's `big`
## is the static `Overlay.big`, its `scale` `text_scale` and its `extra` a Dictionary of PixelText style keys (snake
## case). `layout()` is a virtual no-op here (the TS's abstract method): every screen overrides it.
class_name Overlay
extends SvScene

## Shared bits for the menu-like overlays.
var dim: SvGraphics = SvGraphics.new()
var w: float = 216
var h: float = 400
var time: float = 0.0
var game: Game
var dim_alpha: float
var _taps: TapGuard = TapGuard.new()

## A menu that a press can open listens to nothing for this long (seconds).
const MENU_GUARD: float = 0.25


## Godot-only: the taps a menu must not read. A row lies where the tap that opened the menu landed, or the tap that closed
## the screen over it (YES over NEW GAME, a setting under BACK or NO), and that tap may be the first of a double tap. So a
## tap picks only if its finger went down later than a double tap's second one can (INPUT.DOUBLE_TAP_TIME) after the menu
## came, or came back, on top. (The TS kept the first taps waiting, and picked with them at 0.25 s.)
class TapGuard:
	extends RefCounted
	## How long the menu has been on top.
	var _on_top: float = 0.0
	## Game.time at its last step: a menu under another screen has none.
	var _last: float = -INF
	## A finger went down since the taps count.
	var _finger: bool = false
	## No row lies where the menu is opened from (the pauses: MENU, a key): it takes a tap at once, until it comes back.
	var _open_at_once: bool

	func _init(p_open_at_once: bool = false) -> void:
		_open_at_once = p_open_at_once

	## Each step before the menu reads its input.
	func update(dt: float, game: Game) -> void:
		if game.time - _last > 0.1:
			var at_once: bool = _open_at_once and _last == -INF
			_on_top = INF if at_once else 0.0
			_finger = at_once
		_last = game.time
		_on_top += dt
		var input: SvInput = game.input
		if _on_top <= Config.INPUT.DOUBLE_TAP_TIME:
			# The presses go, and the taps with them.
			input.consume_presses()
		elif input.peek_presses().size() > 0:
			_finger = true
		elif not _finger:
			input.consume_taps()


func _init(p_game: Game, p_dim_alpha: float) -> void:
	root = Node2D.new()
	pauses_below = true
	game = p_game
	dim_alpha = p_dim_alpha
	root.add_child(dim)


func resize(width: float, height: float) -> void:
	w = width
	h = height
	dim.clear().rect(0, 0, width, height).fill(0x000000, dim_alpha)
	layout()


func layout() -> void:
	pass


func update(dt: float) -> void:
	time += dt


## Whether the menu may read this step's input: not in its first MENU_GUARD s (the keys wait meanwhile), and its first taps
## are dropped (TapGuard).
func menu_listens(dt: float) -> bool:
	_taps.update(dt, game)
	return time > MENU_GUARD


static func big(text: String, color: String, text_scale: float, extra: Dictionary = {}) -> PixelText:
	var style: Dictionary = {"color": color, "scale": text_scale, "outline": "#120818", "glow": "self", "glow_alpha": 0.3}
	style.merge(extra, true)
	return PixelText.new(text, style).set_origin(0.5, 0.5)
