extends SceneTree
## Headless test runner: godot --headless --path godot -s res://tests/run_tests.gd [-- filter]
## Runs every test_*() method of every res://tests/unit/**/test_*.gd (sorted by path); exit 0 when
## all pass, 1 on any failure, 2 if the runner itself never reached its end.
## GDScript has no exceptions: a runtime error aborts only the current function and the caller goes
## on, so a Logger (OS.add_logger, Godot 4.5+) records what is logged while each test runs. Errors
## (push_error, engine errors, script errors such as an index out of bounds, shader errors) fail the
## test unless the test expected them (TestCase.expect_errors); warnings are printed, never counted.

class ErrorCounter extends Logger:
	## Errors logged since the last clear; shared by reference with the running suite.
	var errors: Array[String] = []
	var warnings: Array[String] = []
	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		var text := "%s:%d %s() %s %s" % [file, line, function, rationale, code]
		if error_type == ERROR_TYPE_WARNING:
			warnings.append(text)
		else:
			errors.append(text)
	func _log_message(_message: String, _error: bool) -> void:
		pass

func _test_files(dir: String, out: Array[String]) -> void:
	for d in DirAccess.get_directories_at(dir):
		_test_files(dir.path_join(d), out)
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("test_") and f.ends_with(".gd"):
			out.append(dir.path_join(f))

func _init() -> void:
	# Pessimistic exit first: if a script error aborts _init below, the tree still quits (code 2)
	# instead of idling forever.
	quit(2)
	# No test plays a sound: the audio engine stays locked, as the TS tests' engine has no AudioContext (a test that
	# needs it unlocked sets AudioEngine.locked and puts it back).
	AudioEngine.locked = true
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var args := OS.get_cmdline_user_args()
	var filter: String = args[0] if args.size() > 0 else ""
	var files: Array[String] = []
	_test_files("res://tests/unit", files)
	files.sort()
	var total := 0
	var failed: Array[String] = []
	for path in files:
		if filter != "" and not path.get_file().contains(filter):
			continue
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed.append("%s: failed to load (parse error? run godot --headless --path godot --import first)" % path)
			continue
		var suite: Object = script.new()
		suite.set("logged_errors", counter.errors)
		for m in script.get_script_method_list():
			var name: String = m["name"]
			if not name.begins_with("test_"):
				continue
			total += 1
			suite.set("current", "%s::%s" % [path.get_file(), name])
			var failures: Array[String] = suite.get("failures")
			var before: int = failures.size()
			counter.errors.clear()
			counter.warnings.clear()
			suite.call(name)
			for e in counter.errors:
				failures.append("%s: error logged: %s" % [suite.get("current"), e])
			for w in counter.warnings:
				print("     warning: " + w)
			print(("FAIL " if failures.size() > before else "ok   ") + str(suite.get("current")))
		failed.append_array(suite.get("failures"))
	OS.remove_logger(counter)
	# The first failures in full; a broken fixture table would otherwise print thousands of lines.
	for msg: String in failed.slice(0, 60):
		printerr("  " + msg)
	if failed.size() > 60:
		printerr("  ... and %d more" % (failed.size() - 60))
	print("%d tests, %d failures" % [total, failed.size()])
	quit(1 if failed.size() > 0 or total == 0 else 0)
