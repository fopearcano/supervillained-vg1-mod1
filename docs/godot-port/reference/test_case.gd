class_name TestCase
extends RefCounted
## Base of the tests: checks that record failures instead of stopping (run_tests.gd prints them).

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

func check_near(a: float, b: float, eps: float = 1e-6, msg: String = "") -> void:
	if absf(a - b) > eps:
		failures.append("%s: expected %f ~ %f %s" % [current, b, a, msg])

## Runs `fn` and checks that it logs exactly `n` errors (a TS `toThrow` becomes push_error plus a
## failure return, godot/CLAUDE.md rule 6); the expected errors are then not counted as failures.
func expect_errors(n: int, fn: Callable, msg: String = "") -> void:
	var before: int = logged_errors.size()
	fn.call()
	var got: int = logged_errors.size() - before
	if got != n:
		failures.append("%s: expected %d logged error(s), got %d %s" % [current, n, got, msg])
	logged_errors.resize(before)
