class_name TestCase
extends RefCounted
## Base of the tests: checks that record failures instead of stopping (run_tests.gd prints them).
##
## Doubles (docs/godot-port/README.md, section 6): `check_bits` for what must be exact (integers, random draws, results
## of + - * /), `check_near` for a double that went through transcendental maths (within 4 ulps, or
## |a - b| <= 1e-12 * max(1, |a|)), `check_abs` for a stated absolute tolerance. In all three any NaN equals any NaN
## (V8 and the platform may give NaNs other bits) and an infinity equals only the same infinity; `check_bits` tells -0
## from 0. Each failure prints both values, their bits and the ulp distance.

var failures: Array[String] = []
var current: String = ""
## The errors logged while the current test runs (the runner's Logger shares this array).
var logged_errors: Array[String] = []

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append("%s: %s" % [current, msg])

func check_eq(a: Variant, b: Variant, msg: String = "") -> void:
	if a != b:
		failures.append("%s: expected %s, got %s %s" % [current, str(b), str(a), msg])

## `a` (got) has exactly the bits of `b` (expected).
func check_bits(a: float, b: float, msg: String = "") -> void:
	if is_nan(a) and is_nan(b):
		return
	if JsNumber.raw(a) != JsNumber.raw(b):
		_fail_double("exactly", a, b, msg)

## `a` (got) equals `b` (expected) within 4 ulps, or within 1e-12 relative to max(1, |a|).
func check_near(a: float, b: float, msg: String = "") -> void:
	if not near(a, b):
		_fail_double("near", a, b, msg)

## `a` (got) is within `eps` of `b` (expected).
func check_abs(a: float, b: float, eps: float, msg: String = "") -> void:
	if is_nan(a) and is_nan(b):
		return
	if is_inf(a) or is_inf(b):
		if a != b:
			_fail_double("within %s" % String.num(eps, 12), a, b, msg)
		return
	if not (absf(a - b) <= eps):
		_fail_double("within %s" % String.num(eps, 12), a, b, msg)

## check_near's rule, for a test that counts or lists the cases instead of failing on each.
static func near(a: float, b: float) -> bool:
	if is_nan(a) or is_nan(b):
		return is_nan(a) and is_nan(b)
	if is_inf(a) or is_inf(b):
		return a == b
	return JsNumber.ulps(a, b) <= 4 or absf(a - b) <= 1e-12 * maxf(1.0, absf(a))

func _fail_double(how: String, a: float, b: float, msg: String) -> void:
	failures.append("%s: expected %s %s (%s), got %s (%s), %d ulps %s" % [current, how, _show(b), JsNumber.bits(b),
		_show(a), JsNumber.bits(a), JsNumber.ulps(a, b), msg])

static func _show(x: float) -> String:
	if is_nan(x) or is_inf(x):
		return str(x)
	return String.num_scientific(x) if absf(x) >= 1e15 or (x != 0.0 and absf(x) < 1e-4) else String.num(x, 17)

## Runs `fn` and checks that it logs exactly `n` errors (a TS `toThrow` becomes push_error plus a
## failure return, godot/CLAUDE.md rule 6); the expected errors are then not counted as failures.
func expect_errors(n: int, fn: Callable, msg: String = "") -> void:
	var before: int = logged_errors.size()
	fn.call()
	var got: int = logged_errors.size() - before
	if got != n:
		failures.append("%s: expected %d logged error(s), got %d %s" % [current, n, got, msg])
	logged_errors.resize(before)
