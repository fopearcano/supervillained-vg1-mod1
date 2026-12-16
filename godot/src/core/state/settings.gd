## Port of src/core/state/settings.ts
## Persistent player settings and records (localStorage, guarded).
##
## The TS's `Settings` interface is this class (a RefCounted holding the fields), the module's functions are its
## statics, `ControlSettings` is an inner class. Fields in snake_case (`text_speed`, `new_art`, `run_default_v2`;
## `controls.swipe_up`...); `to_json()` gives the TS object with the TS keys in the TS order, which is what JSON.stringify
## writes (JsJson calls it, as JS calls toJSON). The enumerations stay the TS strings ("slow", "knight", "stick",
## "left"...). A saved value is read as JSON.parse gives it (JsJson: numbers are floats; a bool is not a number), each
## field checked as the TS checks it (typeof, Number.isFinite, includes): a value of another type never reaches a
## comparison (GDScript refuses `"yes" == true`, JS answers false). DEFAULT_CONTROLS is a constant Dictionary (the TS
## object, its keys); `default_controls()` is a fresh ControlSettings holding it. Renamed: the local `controls` of
## loadSettings is `loaded_controls` (the member's name).
class_name Settings
extends RefCounted

## The TS type TextSpeed: 'slow' | 'normal' | 'fast' | 'instant'.
const TEXT_SPEEDS: Array[String] = ["slow", "normal", "fast", "instant"]

## The MUSIC and SOUNDS levels OPTIONS and the walk's pause menu step through (0 is OFF).
const LEVEL_STEPS: Array[float] = [0.0, 0.25, 0.5, 0.7, 1.0]

## The next MUSIC / SOUNDS level: the next step up, and after the loudest, OFF. A level between
## steps (hand-edited storage) goes to the step just above it. Pure (tested).
static func next_level(level: float) -> float:
	var i: int = -1
	for k: int in LEVEL_STEPS.size():
		if LEVEL_STEPS[k] > level + 0.01:
			i = k
			break
	return LEVEL_STEPS[0 if i < 0 else i]

## A saved level, or `fallback` when it is missing or not a number; kept within 0..1.
static func _valid_level(v: Variant, fallback: float) -> float:
	return JsMath.max(0.0, JsMath.min(1.0, float(v))) if _is_number(v) and is_finite(float(v)) else fallback

## OPTIONS > WORLD, a trial: the stages drawn flat (as always), or curved like a dome centred on
## the middle of the screen, gently (CURVED) or strongly (GLOBE). Only the drawing changes
## (core/stage/world_curve.gd); the game plays the same. The TS type WorldLook: 'flat' | 'curved' | 'globe'.
const WORLD_LOOKS: Array[String] = ["flat", "curved", "globe"]

## The next WORLD look (after GLOBE, FLAT). Pure (tested).
static func next_world_look(look: String) -> String:
	return WORLD_LOOKS[(WORLD_LOOKS.find(look) + 1) % WORLD_LOOKS.size()]

## The WORLD look of this visit: `?world=flat|curved|globe` in the page's query (not saved), or
## the saved one. Pure (tested).
static func world_look_for(saved: String, search: String) -> String:
	var v: Variant = JsUrl.search_param(search, "world")
	return v if v is String and WORLD_LOOKS.has(v) else saved

## The next DIFFICULTY in the OPTIONS row (after CRUSADER, SQUIRE). Pure (tested).
static func next_difficulty(d: String) -> String:
	return Config.DIFFICULTIES[(Config.DIFFICULTIES.find(d) + 1) % Config.DIFFICULTIES.size()]

## The DIFFICULTY of this visit: `?difficulty=squire|knight|crusader` in the page's query (not
## saved; the playtest's --difficulty), or the saved one. Pure (tested).
static func difficulty_for(saved: String, search: String) -> String:
	var v: Variant = JsUrl.search_param(search, "difficulty")
	return v if v is String and Config.DIFFICULTIES.has(v) else saved

## The next story text speed (after INSTANT, SLOW). Pure (tested).
static func next_text_speed(speed: String) -> String:
	return TEXT_SPEEDS[(TEXT_SPEEDS.find(speed) + 1) % TEXT_SPEEDS.size()]

## What a gesture does (CONTROLS): the action button, BARK, the SWORD, the SHIELD, the mode switcher, RUN on/off.
## The TS type GestureBinding.
const GESTURE_BINDINGS: Array[String] = ["off", "action", "bark", "sword", "shield", "switch", "run"]

## The next gesture binding in the CONTROLS list. Pure (tested).
static func next_binding(b: String) -> String:
	return GESTURE_BINDINGS[(GESTURE_BINDINGS.find(b) + 1) % GESTURE_BINDINGS.size()]

## The bindings that do something in the Green Zone walk, where he has no SWORD, no SHIELD and no
## switcher (the walk's action button barks): CONTROLS of the walk alone (the test edition).
const WALK_GESTURE_BINDINGS: Array[String] = ["off", "action", "bark", "run"]

## What a binding does in the walk: itself, or nothing (OFF) for the knight's and the switcher's. Pure (tested).
static func walk_binding(b: String) -> String:
	return b if WALK_GESTURE_BINDINGS.has(b) else "off"

## The next binding in the walk's CONTROLS list, after what `b` does there. Pure (tested).
static func next_walk_binding(b: String) -> String:
	var list: Array[String] = WALK_GESTURE_BINDINGS
	return list[(list.find(walk_binding(b)) + 1) % list.size()]

## How he runs (CONTROLS > RUN): 'stick', push the joystick to its rim (INPUT.STICK_RUN_AT; no RUN
## button on screen); 'hold', hold the RUN button; 'toggle', tap RUN to switch running on and off.
## Shift and K run in every mode. The TS type RunMode.

## The RUN modes in the order the CONTROLS row cycles them: PUSH STICK, HOLD, TAP ON/OFF.
const RUN_MODES: Array[String] = ["stick", "hold", "toggle"]

## The next RUN mode in the CONTROLS row (after TAP ON/OFF, PUSH STICK). Pure (tested).
static func next_run_mode(m: String) -> String:
	return RUN_MODES[(RUN_MODES.find(m) + 1) % RUN_MODES.size()]

## The TS interface ControlSettings.
class ControlSettings:
	extends RefCounted
	## Right-hand gestures over the buttons.
	var swipe_up: String = "sword"
	var swipe_down: String = "shield"
	var double_tap: String = "bark"
	## How he runs: a full push of the joystick, the RUN button held, or RUN tapped on and off.
	var run: String = "stick"
	## The small switcher next to the action button (changes what the action button does).
	var switcher: bool = true
	## Which hand the buttons are for: right (joystick on the left) or left (mirrored).
	var hand: String = "right"

	## The TS object, keys in the TS order.
	func to_json() -> Dictionary:
		return {"swipeUp": swipe_up, "swipeDown": swipe_down, "doubleTap": double_tap, "run": run, "switcher": switcher,
			"hand": hand}

	## Object.assign(this, other).
	func assign(other: ControlSettings) -> ControlSettings:
		swipe_up = other.swipe_up
		swipe_down = other.swipe_down
		double_tap = other.double_tap
		run = other.run
		switcher = other.switcher
		hand = other.hand
		return self

	## `{ ...this }`.
	func copy() -> ControlSettings:
		return ControlSettings.new().assign(self)

## The TS's DEFAULT_CONTROLS (its keys).
const DEFAULT_CONTROLS: Dictionary = {
	"swipeUp": "sword",
	"swipeDown": "shield",
	"doubleTap": "bark",
	"run": "stick",
	"switcher": true,
	"hand": "right",
}

## A fresh ControlSettings holding DEFAULT_CONTROLS.
static func default_controls() -> ControlSettings:
	var c: ControlSettings = ControlSettings.new()
	c.swipe_up = DEFAULT_CONTROLS["swipeUp"]
	c.swipe_down = DEFAULT_CONTROLS["swipeDown"]
	c.double_tap = DEFAULT_CONTROLS["doubleTap"]
	c.run = DEFAULT_CONTROLS["run"]
	c.switcher = DEFAULT_CONTROLS["switcher"]
	c.hand = DEFAULT_CONTROLS["hand"]
	return c

## Fills gaps and drops unknown values (old saves, hand-edited storage). Pure (tested).
## `raw` as JSON.parse gives it (a Dictionary with the TS keys), or a ControlSettings.
static func valid_controls(raw: Variant) -> ControlSettings:
	if raw is ControlSettings:
		raw = (raw as ControlSettings).to_json()
	var c: Dictionary = raw if raw is Dictionary else {}
	var binding: Callable = func(v: Variant, d: String) -> String:
		return v if v is String and GESTURE_BINDINGS.has(v) else d
	var out: ControlSettings = ControlSettings.new()
	out.swipe_up = binding.call(c.get("swipeUp"), DEFAULT_CONTROLS["swipeUp"])
	out.swipe_down = binding.call(c.get("swipeDown"), DEFAULT_CONTROLS["swipeDown"])
	out.double_tap = binding.call(c.get("doubleTap"), DEFAULT_CONTROLS["doubleTap"])
	var run_value: Variant = c.get("run")
	out.run = run_value if run_value is String and RUN_MODES.has(run_value) else DEFAULT_CONTROLS["run"]
	var switcher_value: Variant = c.get("switcher")
	out.switcher = switcher_value if switcher_value is bool else DEFAULT_CONTROLS["switcher"]
	var hand_value: Variant = c.get("hand")
	out.hand = "left" if hand_value is String and hand_value == "left" else "right"
	return out

# --- The TS interface Settings ------------------------------------------------------------------------------------

## SOUND: OFF silences everything; MUSIC and SOUNDS keep their levels for when it is back on.
var muted: bool = false
## The music's level, 0 (OFF) to 1.
var music: float = Config.AUDIO.DEFAULT_VOLUME
## The sound effects' level, 0 (OFF) to 1.
var sounds: float = Config.AUDIO.DEFAULT_VOLUME
## Story dialogue typewriter speed.
var text_speed: String = "normal"
## OPTIONS > DIFFICULTY (the story's fights, sight cones and action mini-games; config/difficulty.ts):
## KNIGHT unless chosen. Read when a fight, walk or mini-game starts.
var difficulty: String = "knight"
## Lives for the Green Zone walk (the title's counter): more lives, less speed.
var lives: float = Config.LIVES.START
## Buttons and gestures (OPTIONS > CONTROLS).
var controls: ControlSettings = default_controls()
## OPTIONS > ART: Vibrant Color Ink by default. The OPTIONS row (Flow.toggle_art) saves
## the player's preference and loads the other bank at once.
var new_art: bool = true
## OPTIONS > WORLD, a trial: FLAT unless chosen. A running stage reads it at every frame.
var world: String = "flat"
## OPTIONS > LANDSCAPE: on a touch screen held sideways (a phone with auto-rotate on), the game
## lays out sideways: wide view, HUD and controls at the sides. OFF keeps it portrait (on Android
## the app stays upright). On by default; desktop browsers stay portrait either way.
var landscape: bool = true
## RUN's default moved from HOLD to PUSH STICK (owner request). A save without this field was made
## while HOLD was the default, so its HOLD is switched to PUSH STICK once (load_settings); from then
## on (this is true, saved with the rest) HOLD is the player's own choice and stays.
var run_default_v2: bool = true

## The TS object, keys in the TS order (what JSON.stringify of the TS settings writes).
func to_json() -> Dictionary:
	return {
		"muted": muted,
		"music": music,
		"sounds": sounds,
		"textSpeed": text_speed,
		"difficulty": difficulty,
		"lives": lives,
		"controls": controls.to_json(),
		"newArt": new_art,
		"world": world,
		"landscape": landscape,
		"runDefaultV2": run_default_v2,
	}

## `{ ...this }` with its own copy of the controls.
func copy() -> Settings:
	var s: Settings = Settings.new()
	s.muted = muted
	s.music = music
	s.sounds = sounds
	s.text_speed = text_speed
	s.difficulty = difficulty
	s.lives = lives
	s.controls = controls.copy()
	s.new_art = new_art
	s.world = world
	s.landscape = landscape
	s.run_default_v2 = run_default_v2
	return s

static func load_settings() -> Settings:
	var raw: Variant = Storage.get_value("settings", {})
	var s: Dictionary = raw if raw is Dictionary else {}
	# Older saves had one VOLUME for everything: both levels start from it, so the player hears
	# what he heard before (the next save drops `volume`).
	var before: float = _valid_level(s.get("volume"), Config.AUDIO.DEFAULT_VOLUME)
	# A save from before PUSH STICK was RUN's default has HOLD because HOLD was the default: it gets
	# the new default once (TAP ON/OFF was chosen, and stays). The next save marks it done.
	var loaded_controls: ControlSettings = valid_controls(s.get("controls"))
	var v2: Variant = s.get("runDefaultV2")
	if not (v2 is bool and v2 == true) and loaded_controls.run == "hold":
		loaded_controls.run = DEFAULT_CONTROLS["run"]
	var out: Settings = Settings.new()
	var muted_value: Variant = s.get("muted")
	out.muted = muted_value if muted_value is bool else false
	out.music = _valid_level(s.get("music"), before)
	out.sounds = _valid_level(s.get("sounds"), before)
	var speed: Variant = s.get("textSpeed")
	out.text_speed = speed if speed is String and TEXT_SPEEDS.has(speed) else "normal"
	var diff: Variant = s.get("difficulty")
	out.difficulty = diff if diff is String and Config.DIFFICULTIES.has(diff) else "knight"
	var lives_value: Variant = s.get("lives")
	out.lives = Lives.clamp_lives(float(lives_value) if _is_number(lives_value) else Config.LIVES.START)
	out.controls = loaded_controls
	var art: Variant = s.get("newArt")
	out.new_art = not (art is bool and art == false)
	var world_value: Variant = s.get("world")
	out.world = world_value if world_value is String and WORLD_LOOKS.has(world_value) else "flat"
	var landscape_value: Variant = s.get("landscape")
	out.landscape = landscape_value if landscape_value is bool else true
	out.run_default_v2 = true
	return out

static func save_settings(s: Settings) -> void:
	Storage.set_value("settings", s)

## `typeof v === 'number'` for a value as JSON.parse gives it (a float; an int from Godot code counts too).
static func _is_number(v: Variant) -> bool:
	return typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT
