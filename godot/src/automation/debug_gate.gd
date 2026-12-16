## New, no TS twin (docs/godot-port/README.md, D13): the way into the DEBUG menu in a debug build of the full game (the
## test APKs and every run from the editor; main.gd adds it only there, never to the Green Zone test edition, whose TS
## has no debug URLs): a finger (or the mouse's left button) held still on the title's lettering for HOLD_SECONDS, or
## the F2 key, while the title is on top and its buttons show, opens the DEBUG menu over the title (Flow.open_debug).
## A development aid, not game UI: it reads the window's own events (the title's input, SvInput, sees the same press as
## an ordinary one: a press on the lettering does nothing there) and counts real time, not the game's steps.
class_name DebugGate
extends Node

## How long the finger must stay on the lettering (s).
const HOLD_SECONDS: float = 2.0
## How far it may wander meanwhile (logical px).
const SLOP: float = 10.0
## The lettering's box grows by this on every side (logical px): an easy target.
const MARGIN: float = 6.0

var _game: Game
var _flow: Flow
## The press being held on the lettering: where it went down (logical px) and for how long, or -1 when none.
var _held: float = -1.0
var _at_x: float = 0.0
var _at_y: float = 0.0


func _init(p_game: Game, p_flow: Flow) -> void:
	_game = p_game
	_flow = p_flow
	name = "DebugGate"


## The title on top with its buttons shown, or null.
func _title() -> TitleScene:
	var top: SvScene = _game.scenes.top
	if top is TitleScene and top.root.visible:
		return top as TitleScene
	return null


## Whether the logical point (x, y) is on the title's lettering (SUPERVILLAINED: the logo's sprite), grown by MARGIN.
## The sprite sits in the lettering's glitch viewport, its position in the title's coordinates (TitleLogo): its box is
## its position plus its own rect (the offset its anchor gives), not its global transform.
static func on_lettering(title: TitleScene, x: float, y: float) -> bool:
	var sprite: Sprite2D = title.logo.title
	if sprite == null or sprite.texture == null:
		return false
	var r: Rect2 = sprite.get_rect()
	var x0: float = sprite.position.x + r.position.x
	var y0: float = sprite.position.y + r.position.y
	return x >= x0 - MARGIN and x <= x0 + r.size.x + MARGIN and y >= y0 - MARGIN and y <= y0 + r.size.y + MARGIN


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.physical_keycode == KEY_F2 and _title() != null:
			_flow.open_debug()
		return
	var down: Variant = null
	var pos: Vector2 = Vector2.ZERO
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.index != 0:
			return
		down = t.pressed
		pos = t.position
	elif event is InputEventMouseButton:
		var m: InputEventMouseButton = event
		if m.button_index != MOUSE_BUTTON_LEFT:
			return
		down = m.pressed
		pos = m.position
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		if _held < 0.0:
			return
		var p: SvProjection.Vec2 = _game.to_logical((event as InputEventFromWindow).position.x,
			(event as InputEventFromWindow).position.y)
		if absf(p.x - _at_x) > SLOP or absf(p.y - _at_y) > SLOP:
			_held = -1.0
		return
	else:
		return
	if not down:
		_held = -1.0
		return
	var title: TitleScene = _title()
	if title == null:
		return
	var at: SvProjection.Vec2 = _game.to_logical(pos.x, pos.y)
	if on_lettering(title, at.x, at.y):
		_held = 0.0
		_at_x = at.x
		_at_y = at.y


func _process(delta: float) -> void:
	if _held < 0.0:
		return
	if _title() == null:
		_held = -1.0
		return
	_held += delta
	if _held >= HOLD_SECONDS:
		_held = -1.0
		_flow.open_debug()
