## Port of src/ui/touch/gestureHints.ts
## The gesture hints over the buttons (touch only, story walks): what each right-hand gesture does
## now, one row per bound gesture whose action is usable (rows packed), [arrows and dots, three
## words], at alpha 0.55. Redrawn only when the bound actions, what is usable, the hand or the
## layout change.
##
## The module's second class, GestureStreak, is the inner class `GestureHints.GestureStreak`. A Gesture is a String
## ("swipeUp", "swipeDown", "doubleTap"), a GestureAction a String with "" for the TS null (InputTypes); the type
## GestureUsable is a Callable `(action: String) -> bool`. Renamed (GDScript names): the private `hintG`, `hintTexts`,
## `hintKey`, `shown` are `_hint_g`, `_hint_texts`, `_hint_key`, `_shown`; GestureStreak's `streakText` is `streak_text`,
## its private `input`, `streak`, `word`, `streakSeq`, `streakLeft`, `streakFrom`, `streakKind` are `_sv_input`
## (Node has `_input`), `_streak`, `_word`, `_streak_seq`, `_streak_left`, `_streak_from`, `_streak_kind`; the module's
## `drawArrow` is the static `_draw_arrow`; GestureStreak.update's `len` is `length` (GDScript's `len`). A container's
## `alpha` is `modulate.a`.
class_name GestureHints
extends Node2D

## The word a gesture's streak shows.
const GESTURE_WORD: Dictionary[String, String] = {
	"action": "ACTION",
	"bark": "BARK",
	"strike": "SWORD",
	"guard": "SHIELD",
	"switch": "SWITCH",
	"runToggle": "RUN",
	"pee": "PEE",
	"run": "RUN",
	"menu": "MENU",
	"confirm": "OK",
	"back": "BACK",
	"up": "UP",
	"down": "DOWN",
	"left": "LEFT",
	"right": "RIGHT",
}

## Whether a gesture's action does something now (the controls decide: no SWORD before the armour...). (The TS type
## GestureUsable: a Callable `(action: String) -> bool`.)

var _hint_g: SvGraphics = SvGraphics.new()
var _hint_texts: Array[PixelText] = []
var _hint_key: String = ""
## The words of the rows shown, top to bottom (read by tests/touchControls.test.ts).
var _shown: Array[String] = []

func _init() -> void:
	for k: int in 3:
		var t: PixelText = PixelText.new("", {"color": "#ffffff", "shadow": "#000000"}).set_origin(0, 0.5)
		_hint_texts.push_back(t)
		add_child(t)
	add_child(_hint_g)
	move_child(_hint_g, 0)
	modulate.a = 0.55
	visible = false

## The next update redraws the hints (the buttons moved).
func invalidate() -> void:
	_hint_key = ""

## The words of the rows shown now, top to bottom.
var words: Array[String]:
	get:
		return _shown

## Redraws the hints if the gestures' actions, what is usable or the hand changed (or after
## invalidate); `at` is the first row's top-left (touch_layout.gd gesture_hints_at).
func update(input: SvInput, mirrored: bool, at: SvProjection.Vec2, usable: Callable) -> void:
	var ga: Dictionary[String, String] = input.gesture_actions
	var rows: Array[PackedStringArray] = [
		PackedStringArray(["swipeUp", ga["swipeUp"] if usable.call(ga["swipeUp"]) else ""]),
		PackedStringArray(["swipeDown", ga["swipeDown"] if usable.call(ga["swipeDown"]) else ""]),
		PackedStringArray(["doubleTap", ga["doubleTap"] if usable.call(ga["doubleTap"]) else ""]),
	]
	# The TS joins the actions with "|" (null as the empty text) and the hand as "true" / "false".
	var acts: PackedStringArray = PackedStringArray()
	for r: PackedStringArray in rows:
		acts.append(r[1])
	var key: String = "%s|%s" % ["|".join(acts), "true" if mirrored else "false"]
	if key == _hint_key:
		return
	_hint_key = key
	_shown = []
	var x0: float = at.x
	var y0: float = at.y
	var g: SvGraphics = _hint_g
	g.clear()
	var row: int = 0
	for k: int in rows.size():
		var kind: String = rows[k][0]
		var act: String = rows[k][1]
		var t: PixelText = _hint_texts[k]
		t.visible = act != ""
		if act == "":
			continue
		var y: float = y0 + float(row) * 11.0
		row += 1
		if kind == "swipeUp":
			GestureHints._draw_arrow(g, x0 + 3.0, y, -1)
		elif kind == "swipeDown":
			GestureHints._draw_arrow(g, x0 + 3.0, y, 1)
		else:
			g.circle(x0 + 1.0, y, 1.5).fill(0xffffff)
			g.circle(x0 + 5.0, y, 1.5).fill(0xffffff)
		t.set_text(GESTURE_WORD[act])
		t.position = Vector2(x0 + 10.0, y)
		_shown.push_back(GESTURE_WORD[act])

## A short streak and the word where a gesture was made: [streak, word]. It stays at 0, 0 and
## fades out over INPUT.GESTURE_FLASH; only gestures made after it was created, and whose action
## is usable now, show.
class GestureStreak extends Node2D:
	var _streak: SvGraphics = SvGraphics.new()
	var _word: PixelText = PixelText.new("", {"color": "#ffffff", "outline": "#120818"}).set_origin(0.5, 1)
	## The last gesture already dealt with (Input's `seq`): drawn, or made before these controls.
	var _streak_seq: int = 0
	var _streak_left: float = 0.0
	var _streak_from: SvProjection.Vec2 = SvProjection.Vec2.new(0.0, 0.0)
	var _streak_kind: String = "swipeUp"
	var _sv_input: SvInput

	func _init(p_input: SvInput) -> void:
		_sv_input = p_input
		# Input keeps the last gesture across scenes: draw only gestures made after these controls.
		_streak_seq = p_input.last_gesture.seq if p_input.last_gesture != null else 0
		_word.visible = false
		add_child(_streak)
		add_child(_word)

	## The gesture's word: whether it shows (read by tests/touchControls.test.ts).
	var streak_text: PixelText:
		get:
			return _word

	func update(dt: float, usable: Callable) -> void:
		var gst: InputTypes.GestureEvent = _sv_input.last_gesture
		if gst != null and gst.seq != _streak_seq:
			# Dealt with even when nothing is drawn: a gesture that does nothing here leaves no streak.
			_streak_seq = gst.seq
			var act: String = _sv_input.gesture_actions.get(gst.kind, "")
			if act != "" and usable.call(act):
				_streak_left = Config.INPUT.GESTURE_FLASH
				_streak_from = SvProjection.Vec2.new(gst.x, gst.y)
				_streak_kind = gst.kind
				_word.set_text(GestureHints.GESTURE_WORD[act])
		_streak.clear()
		if _streak_left <= 0.0:
			_word.visible = false
			return
		_streak_left -= dt
		var a: float = JsMath.max(0.0, _streak_left / Config.INPUT.GESTURE_FLASH)
		var x: float = _streak_from.x
		var y: float = _streak_from.y
		var color: float = 0xffffff
		if _streak_kind == "doubleTap":
			var r: float = 6.0 + (1.0 - a) * 10.0
			_streak.circle(x, y, r).stroke(1, color, a)
			_streak.circle(x, y, r * 0.55).stroke(1, color, a * 0.7)
		else:
			var s: float = -1.0 if _streak_kind == "swipeUp" else 1.0
			var length: float = 26.0
			_streak.move_to(x, y).line_to(x, y + s * length).stroke(2, color, a)
			(_streak
				.poly(PackedFloat64Array([x, y + s * (length + 5.0), x - 4.0, y + s * (length - 1.0), x + 4.0,
					y + s * (length - 1.0)]))
				.fill(color, a))
		_word.visible = true
		_word.modulate.a = a
		var ty: float = y - 34.0 if _streak_kind == "swipeUp" else (y - 6.0 if _streak_kind == "swipeDown" else y - 16.0)
		_word.position = Vector2(JsMath.round(x), JsMath.round(ty))

## A vertical arrow (dir -1 up, 1 down) centred at (x, y).
static func _draw_arrow(g: SvGraphics, x: float, y: float, dir: float) -> void:
	g.rect(x, y - 3.0, 1, 7).fill(0xffffff)
	g.poly(PackedFloat64Array([x + 0.5, y + dir * 5.0, x - 2.5, y + dir * 1.0, x + 3.5, y + dir * 1.0])).fill(0xffffff)
