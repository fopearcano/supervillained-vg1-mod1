extends TestCase
## Godot-only (no TS test: the recipes' TS twins are scripts/godot/ts_shots.mjs's, in a page): the static helpers of
## the phase 12 screens (godot/src/automation/screens.gd, ScreensRunner), whose mutants the shots let through because
## the shots never reach their bounds:
## - `bridge_state` (mg-bridge's reading of the flying bridge before each step, the twin of ts_shots.mjs's `look`): the
##   game's fields as they are, the crossing as crossT / CROSS_EACH, and `good` (a drop now bites with room to spare) at
##   each of its bounds, written as the TS's `s.lock <= 0 && s.t >= guard && s.axeT > 0.05 && lift >= cfg.CREST + 0.02
##   && k !== s.axe && Math.abs(x - cfg.OPENINGS[k]) < cfg.BITE_X * 0.5`: a still sea (SWING_RATE and SWELL_RATE 0: the
##   end at x 0, lift 0) puts each comparison exactly on its bound;
## - `bridge_line` (the state as both sides print it at the shot): the TS's `${phase}, t ${t.toFixed(6)}, ...` text,
##   the keys in its order, toFixed's -0 and rounding as node writes them;
## - `button_middle` (where tap_button's finger goes: ts_shots.mjs's tapButton, `b.x + b.w / 2, b.y + b.h / 2`).


## The rules of a still sea: the bridge's end at x 0 and lift 0 at any time (sin(0) and (1 + sin(-PI/2)) / 2), the crest
## at -0.02 (so the bound CREST + 0.02 is exactly 0), openings at -0.6, 0 and 0.6, BITE_X 0.2 (half of it exactly 0.1);
## `over` on top.
static func _still(over: Dictionary = {}) -> Dictionary:
	var cfg: Dictionary = FlyingBridge.tuned().merged({
		"SWING_RATE": 0.0, "SWELL_RATE": 0.0, "CREST": -0.02, "OPENINGS": [-0.6, 0.0, 0.6], "BITE_X": 0.2,
	}, true)
	return cfg.merged(over, true)


## A bridge on the drop whose `good` holds with every bound met exactly: the guard over (t is CHOICE_GUARD), the wait
## run out (lock 0), the axe-man a hair past 0.05 s from moving, holding the first opening (the end is against the
## middle one).
static func _ready_to_drop(cfg: Dictionary) -> FlyingBridge.BridgeState:
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.t = Config.STORY.CHOICE_GUARD
	s.lock = 0.0
	s.axe_t = JsNumber.from_bits("d:3fa999999999999b")
	s.axe = 0.0
	return s


func test_bridge_state_reads_the_game_s_fields_and_the_crossing() -> void:
	var cfg: Dictionary = FlyingBridge.tuned()
	var s: FlyingBridge.BridgeState = FlyingBridge.new_bridge(cfg)
	s.phase = "hold"
	s.t = 4.5
	s.lock = 0.25
	s.needle = -0.125
	s.crossed = 2.0
	s.cross_t = 0.85
	s.misses = 3.0
	s.tears = 1.0
	var b: Dictionary = ScreensRunner.bridge_state(s, cfg)
	check_eq(b.keys(), ["phase", "t", "lock", "needle", "crossed", "crossing", "misses", "tears", "good"],
		"the keys, in the TS look's order")
	check_eq(b["phase"], "hold")
	check_bits(b["t"], 4.5, "t")
	check_bits(b["lock"], 0.25, "lock")
	check_bits(b["needle"], -0.125, "needle")
	check_bits(b["crossed"], 2.0, "crossed")
	# STORY.BRIDGE.CROSS_EACH is 1.7: 0.85 of it is half his way.
	check_bits(b["crossing"], 0.85 / float(cfg["CROSS_EACH"]), "crossing")
	check_bits(b["crossing"], 0.5, "crossing: half his way")
	check_bits(b["misses"], 3.0, "misses")
	check_bits(b["tears"], 1.0, "tears")
	check_eq(b["good"], false, "held: the wait runs (lock 0.25)")


func test_bridge_state_good_at_each_of_its_bounds() -> void:
	var cfg: Dictionary = _still()
	var tip: FlyingBridge.Tip = FlyingBridge.tip_at(Config.STORY.CHOICE_GUARD, cfg)
	check_bits(tip.x, 0.0, "a still sea: the end at x 0")
	check_bits(tip.lift, 0.0, "a still sea: lift 0")
	check_bits(float(cfg["CREST"]) + 0.02, 0.0, "the lift's bound is exactly 0")
	check_bits(float(cfg["BITE_X"]) * 0.5, 0.1, "half of BITE_X is exactly 0.1")
	check_eq(ScreensRunner.bridge_state(_ready_to_drop(cfg), cfg)["good"], true, "every bound met exactly: good")
	var s: FlyingBridge.BridgeState = _ready_to_drop(cfg)
	s.lock = JsNumber.from_bits("d:8000000000000000")
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], true, "lock -0: the wait has run out (<= 0)")
	s = _ready_to_drop(cfg)
	s.lock = JsNumber.from_bits("d:0000000000000001")
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], false, "lock the least above 0: still waiting")
	s = _ready_to_drop(cfg)
	s.t = JsNumber.from_bits("d:3fcfffffffffffff")
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], false, "t a hair under CHOICE_GUARD: the guard holds")
	s = _ready_to_drop(cfg)
	s.axe_t = 0.05
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], false, "axeT exactly 0.05: not over 0.05")
	s = _ready_to_drop(cfg)
	s.axe = 1.0
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], false, "the axe-man holds the opening the end is against")
	s = _ready_to_drop(cfg)
	s.axe = 2.0
	check_eq(ScreensRunner.bridge_state(s, cfg)["good"], true, "the axe-man at another opening")
	var low: Dictionary = _still({"CREST": -0.01})
	check_eq(ScreensRunner.bridge_state(_ready_to_drop(low), low)["good"], false, "lift 0 under CREST + 0.02 (0.01)")
	# The end against the middle opening exactly half of BITE_X from its middle: not within (<), then a hair nearer.
	var edge: Dictionary = _still({"OPENINGS": [-0.6, 0.1, 0.6]})
	check_eq(ScreensRunner.bridge_state(_ready_to_drop(edge), edge)["good"], false, "|x - opening| exactly BITE_X / 2")
	var inside: Dictionary = _still({"OPENINGS": [-0.6, JsNumber.from_bits("d:3fb9999999999999"), 0.6]})
	check_eq(ScreensRunner.bridge_state(_ready_to_drop(inside), inside)["good"], true, "a hair inside BITE_X / 2")
	# The opening read is the nearest one (nearestOpening): the end at 0 is nearer 0.25 than -0.3, and within 0.3 of it
	# (the first, 0.3 off, would not be).
	var near: Dictionary = _still({"OPENINGS": [-0.3, 0.25, 0.6], "BITE_X": 0.6})
	s = _ready_to_drop(near)
	check_eq(ScreensRunner.bridge_state(s, near)["good"], true,
		"within 0.3 of the nearest opening; the axe-man at the first")
	s.axe = 1.0
	check_eq(ScreensRunner.bridge_state(s, near)["good"], false, "the axe-man at the nearest opening")


func test_bridge_line_writes_the_state_as_both_sides_print_it() -> void:
	check_eq(ScreensRunner.bridge_line({}), "no bridge", "no bridge running")
	# The state at the mg-bridge shot (step 248), as ts_shots.mjs printed it.
	var b: Dictionary = {
		"phase": "hold", "t": 265.0 / 60.0, "lock": 0.0, "needle": -0.113064, "crossed": 1.0, "crossing": 23.0 / 51.0,
		"misses": 0.0, "tears": 0.0, "good": false,
	}
	check_eq(ScreensRunner.bridge_line(b), "hold, t 4.416667, lock 0.000000, needle -0.113064, crossed 1.000000, "
		+ "crossing 0.450980, misses 0.000000, tears 0.000000")
	# toFixed(6) as node writes it: -0 has no sign, a negative under the last place keeps it; ties as JS reads the double.
	b = {
		"phase": "drop", "t": 1.0000005, "lock": 2.0000015, "needle": JsNumber.from_bits("d:8000000000000000"),
		"crossed": 0.0, "crossing": 0.5e-6, "misses": -2.0000015, "tears": -1e-9, "good": true,
	}
	check_eq(ScreensRunner.bridge_line(b), "drop, t 1.000001, lock 2.000002, needle 0.000000, crossed 0.000000, "
		+ "crossing 0.000000, misses -2.000002, tears -0.000000")


func test_button_middle_is_where_ts_shots_taps() -> void:
	var at: PackedFloat64Array = ScreensRunner.button_middle(ButtonList.ListButton.new(10.0, 20.0, 11.0, 7.0))
	check_eq(at.size(), 2)
	check_bits(at[0], 15.5, "x + w / 2 (an odd width: a half)")
	check_bits(at[1], 23.5, "y + h / 2 (an odd height: a half)")
	at = ScreensRunner.button_middle(ButtonList.ListButton.new(-3.0, -5.0, 9.0, 13.0))
	check_bits(at[0], 1.5, "x + w / 2 from a negative x")
	check_bits(at[1], 1.5, "y + h / 2 from a negative y")
